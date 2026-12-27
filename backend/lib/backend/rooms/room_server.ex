defmodule Backend.Rooms.RoomServer do
  use GenServer
  require Logger

  alias Backend.Rooms.RoomState

  @default_grace_period_ms 60_000
  @default_empty_room_ttl_ms 1_800_000

  def child_spec(room_data) do
    %{
      id: {__MODULE__, room_data.id},
      start: {__MODULE__, :start_link, [room_data]},
      restart: :temporary
    }
  end

  def start_link(room_data) do
    GenServer.start_link(__MODULE__, room_data, name: via_tuple(room_data.id))
  end

  def join_player(room_id, params) do
    call(room_id, {:join, params})
  end

  def add_player(room_id, player_data) do
    name = player_data[:name] || player_data["name"]
    join_player(room_id, %{"player_name" => name})
  end

  def get_state(room_id), do: call(room_id, :get_state)
  def get_public_state(room_id), do: call(room_id, :get_public_state)
  def get_revealed_state(room_id), do: call(room_id, :get_revealed_state)

  def submit_vote(room_id, player_id, vote_value) do
    call(room_id, {:submit_vote, player_id, vote_value})
  end

  def reveal_cards(room_id, player_id \\ nil) do
    call(room_id, {:reveal_cards, player_id})
  end

  def reset_voting(room_id, player_id \\ nil) do
    call(room_id, {:reset_voting, player_id})
  end

  def disconnect(room_id, player_id, connection_ref) do
    call(room_id, {:disconnect, player_id, connection_ref})
  end

  def remove_player(room_id, player_id) do
    call(room_id, {:remove_player, player_id})
  end

  defp via_tuple(room_id) do
    Backend.Rooms.Registry.via_tuple(room_id)
  end

  defp call(room_id, message) do
    case Registry.lookup(Backend.Rooms.Registry, room_id) do
      [{pid, _}] ->
        try do
          GenServer.call(pid, message)
        catch
          :exit, _ -> {:error, :room_not_found}
        end

      [] ->
        {:error, :room_not_found}
    end
  end

  @impl true
  def init(room_data) do
    server = %{
      room: RoomState.new(room_data),
      empty_generation: 0,
      empty_timer: nil,
      closing: false
    }

    {:ok, schedule_empty_timer(server)}
  end

  @impl true
  def handle_call(:get_state, _from, server) do
    {:reply, server.room, server}
  end

  def handle_call(:get_public_state, _from, server) do
    {:reply, {:ok, RoomState.public_state(server.room)}, server}
  end

  def handle_call(:get_revealed_state, _from, server) do
    {:reply, {:ok, RoomState.public_state(server.room)}, server}
  end

  def handle_call({:join, _params}, _from, %{closing: true} = server) do
    {:reply, {:error, :room_not_found}, server}
  end

  def handle_call({:join, params}, _from, server) do
    params = params || %{}

    case reconnect_params(params) do
      {:reconnect, player_id, player_token} ->
        handle_reconnect(server, player_id, player_token)

      :new ->
        handle_new_player(server, params["player_name"])

      {:error, reason} ->
        {:reply, {:error, reason}, server}
    end
  end

  def handle_call({:submit_vote, player_id, vote_value}, _from, server) do
    cond do
      server.closing ->
        {:reply, {:error, :room_not_found}, server}

      not Map.has_key?(server.room.players, player_id) ->
        {:reply, {:error, :player_not_found}, server}

      server.room.state != :voting ->
        {:reply, {:error, :invalid_state}, server}

      not (is_nil(vote_value) or vote_value in server.room.preset) ->
        {:reply, {:error, :invalid_vote}, server}

      true ->
        player =
          Map.fetch!(server.room.players, player_id)
          |> Map.put(:vote, vote_value)
          |> Map.put(:has_voted, not is_nil(vote_value))

        room = RoomState.put_player(server.room, player)
        server = %{server | room: room}

        {:reply, {:ok, %{your_vote: vote_value, has_voted: player.has_voted}}, server}
    end
  end

  def handle_call({:reveal_cards, player_id}, _from, server) do
    with :ok <- check_player(server.room, player_id),
         {:ok, room} <- RoomState.reveal(server.room) do
      server = %{server | room: room}
      {:reply, {:ok, RoomState.public_state(room)}, server}
    else
      {:error, reason} -> {:reply, {:error, reason}, server}
    end
  end

  def handle_call({:reset_voting, player_id}, _from, server) do
    with :ok <- check_player(server.room, player_id),
         {:ok, room} <- RoomState.reset_voting(server.room) do
      server = %{server | room: room}
      {:reply, {:ok, RoomState.public_state(room)}, server}
    else
      {:error, reason} -> {:reply, {:error, reason}, server}
    end
  end

  def handle_call({:disconnect, player_id, connection_ref}, _from, server) do
    case Map.get(server.room.players, player_id) do
      %{connection_ref: ^connection_ref} = player ->
        generation = player.grace_generation + 1

        player = %{
          player
          | online: false,
            connection_ref: nil,
            grace_generation: generation
        }

        Process.send_after(
          self(),
          {:grace_expired, player_id, generation},
          grace_period_ms()
        )

        room = RoomState.put_player(server.room, player)
        {:reply, {:ok, :disconnected}, %{server | room: room}}

      _ ->
        {:reply, {:error, :stale_connection}, server}
    end
  end

  def handle_call({:remove_player, player_id}, _from, server) do
    if Map.has_key?(server.room.players, player_id) do
      room = RoomState.remove_player(server.room, player_id)
      server = %{server | room: room}
      server = maybe_schedule_empty_timer(server)
      {:reply, {:ok, :removed}, server}
    else
      {:reply, {:error, :player_not_found}, server}
    end
  end

  @impl true
  def handle_info({:grace_expired, player_id, generation}, server) do
    case Map.get(server.room.players, player_id) do
      %{online: false, grace_generation: ^generation} ->
        room = RoomState.remove_player(server.room, player_id)
        server = %{server | room: room}
        server = maybe_schedule_empty_timer(server)
        broadcast_room(room.id, "player_left", %{player_id: player_id})
        {:noreply, server}

      _ ->
        {:noreply, server}
    end
  end

  def handle_info({:empty_room_expired, generation}, server) do
    if not server.closing and server.empty_generation == generation and
         map_size(server.room.players) == 0 do
      server = %{server | closing: true}
      Task.start(fn -> Backend.Rooms.Supervisor.stop_room(server.room.id) end)
      {:noreply, server}
    else
      {:noreply, server}
    end
  end

  def handle_info(_message, server), do: {:noreply, server}

  defp handle_reconnect(server, player_id, player_token) do
    case Map.get(server.room.players, player_id) do
      nil ->
        {:reply, {:error, :player_not_found}, server}

      player ->
        if secure_token_match?(player.player_token, player_token) do
          connection_ref = make_ref()

          updated = %{
            player
            | online: true,
              connection_ref: connection_ref,
              grace_generation: player.grace_generation + 1
          }

          room = RoomState.put_player(server.room, updated)
          server = cancel_empty_timer(%{server | room: room})

          {:reply,
           {:ok,
            %{
              player_id: updated.id,
              player_name: updated.name,
              player_token: updated.player_token,
              your_vote: updated.vote,
              connection_ref: connection_ref,
              reconnected: true,
              public_state: RoomState.public_state(room)
            }}, server}
        else
          {:reply, {:error, :invalid_token}, server}
        end
    end
  end

  defp handle_new_player(server, player_name) do
    with {:ok, normalized_name} <- RoomState.validate_player_name(player_name),
         :ok <- check_capacity(server.room.players) do
      connection_ref = make_ref()
      player_id = generate_player_id(server.room.players)
      player_token = generate_player_token()

      player = %{
        id: player_id,
        name: normalized_name,
        vote: nil,
        has_voted: false,
        online: true,
        joined_at: DateTime.utc_now(),
        player_token: player_token,
        connection_ref: connection_ref,
        grace_generation: 0
      }

      room = RoomState.put_player(server.room, player)
      server = cancel_empty_timer(%{server | room: room})

      {:reply,
       {:ok,
        %{
          player_id: player_id,
          player_name: normalized_name,
          player_token: player_token,
          your_vote: nil,
          connection_ref: connection_ref,
          reconnected: false,
          public_state: RoomState.public_state(room)
        }}, server}
    else
      {:error, reason} -> {:reply, {:error, reason}, server}
    end
  end

  defp reconnect_params(params) do
    player_id = params["player_id"]
    player_token = params["player_token"]

    cond do
      is_nil(player_id) and is_nil(player_token) ->
        :new

      is_binary(player_id) and player_id != "" and is_binary(player_token) and
          player_token != "" ->
        {:reconnect, player_id, player_token}

      true ->
        {:error, :invalid_token}
    end
  end

  defp check_capacity(players) when map_size(players) >= 8, do: {:error, :room_full}
  defp check_capacity(_players), do: :ok

  defp check_player(_room, nil), do: :ok

  defp check_player(room, player_id) do
    if Map.has_key?(room.players, player_id) do
      :ok
    else
      {:error, :player_not_found}
    end
  end

  defp secure_token_match?(expected, actual)
       when is_binary(expected) and is_binary(actual) and byte_size(expected) == byte_size(actual) do
    Plug.Crypto.secure_compare(expected, actual)
  end

  defp secure_token_match?(_expected, _actual), do: false

  defp generate_player_id(players) do
    id =
      :crypto.strong_rand_bytes(9)
      |> Base.url_encode64(padding: false)

    if Map.has_key?(players, id) do
      generate_player_id(players)
    else
      id
    end
  end

  defp generate_player_token do
    :crypto.strong_rand_bytes(24)
    |> Base.url_encode64(padding: false)
  end

  defp grace_period_ms do
    Application.get_env(:backend, :room_grace_period_ms, @default_grace_period_ms)
  end

  defp empty_room_ttl_ms do
    Application.get_env(:backend, :empty_room_ttl_ms, @default_empty_room_ttl_ms)
  end

  defp cancel_empty_timer(server) do
    if server.empty_timer do
      Process.cancel_timer(server.empty_timer)
    end

    %{server | empty_generation: server.empty_generation + 1, empty_timer: nil}
  end

  defp schedule_empty_timer(server) do
    generation = server.empty_generation + 1
    timer = Process.send_after(self(), {:empty_room_expired, generation}, empty_room_ttl_ms())
    %{server | empty_generation: generation, empty_timer: timer}
  end

  defp maybe_schedule_empty_timer(server) do
    if map_size(server.room.players) == 0 and not server.closing do
      schedule_empty_timer(server)
    else
      server
    end
  end

  defp broadcast_room(room_id, event, payload) do
    BackendWeb.Endpoint.broadcast("room:#{room_id}", event, payload)
  end
end
