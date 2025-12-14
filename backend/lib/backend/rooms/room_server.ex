defmodule Backend.Rooms.RoomServer do
  use GenServer
  require Logger

  alias Backend.Rooms.RoomState

  def start_link(room_data) do
    GenServer.start_link(__MODULE__, room_data, name: via_tuple(room_data.id))
  end

  def get_state(room_id) do
    GenServer.call(via_tuple(room_id), :get_state)
  end

  def add_player(room_id, player_data) do
    GenServer.call(via_tuple(room_id), {:add_player, player_data})
  end

  def submit_vote(room_id, player_id, vote_value) do
    GenServer.call(via_tuple(room_id), {:submit_vote, player_id, vote_value})
  end

  def reveal_cards(room_id) do
    GenServer.call(via_tuple(room_id), :reveal_cards)
  end

  def reset_voting(room_id) do
    GenServer.call(via_tuple(room_id), :reset_voting)
  end

  def remove_player(room_id, player_id) do
    GenServer.call(via_tuple(room_id), {:remove_player, player_id})
  end

  def update_player(room_id, player_id, updates) do
    GenServer.call(via_tuple(room_id), {:update_player, player_id, updates})
  end

  defp via_tuple(room_id) do
    Backend.Rooms.Registry.via_tuple(room_id)
  end

  @impl true
  def init(room_data) do
    state = RoomState.new(room_data)

    {:ok, state}
  end

  @impl true
  def handle_call(:get_state, _from, state) do
    {:reply, state, state}
  end

  @impl true
  def handle_call({:add_player, player_data}, _from, state) do
    player_id = generate_player_id()

    new_player = %{
      id: player_id,
      name: player_data.name,
      vote: nil,
      online: true,
      joined_at: DateTime.utc_now()
    }

    new_players = Map.put(state.players, player_id, new_player)

    new_state = %{state | players: new_players}

    {:reply, {:ok, player_id}, new_state}
  end

  @impl true
  def handle_call({:submit_vote, player_id, vote_value}, _from, state) do
    # Проверяем что голосование идёт
    if state.state != :voting do
      {:reply, {:error, :voting_not_active}, state}
    else
      # Проверяем что игрок существует
      if Map.has_key?(state.players, player_id) do
        # Проверяем что значение из пресета
        if vote_value in state.preset or vote_value == nil do
          # Обновляем голос игрока
          updated_players = Map.update!(state.players, player_id, fn player ->
            Map.put(player, :vote, vote_value)
          end)

          new_state = %{state | players: updated_players}
          {:reply, :ok, new_state}
        else
          {:reply, {:error, :invalid_vote}, state}
        end
      else
        {:reply, {:error, :player_not_found}, state}
      end
    end
  end

  @impl true
  def handle_call(:reveal_cards, _from, state) do
    # Меняем состояние на "раскрыто"
    new_state = %{state | state: :revealed}
    Logger.info("Cards revealed in room #{state.id}")
    {:reply, :ok, new_state}
  end

  @impl true
  def handle_call(:reset_voting, _from, state) do
    # Сбрасываем все голоса, возвращаем в состояние голосования
    reset_players = Map.new(state.players, fn {id, player} ->
      {id, Map.put(player, :vote, nil)}
    end)

    new_state = %{state |
      state: :voting,
      players: reset_players
    }

    Logger.info("Voting reset in room #{state.id}")
    {:reply, :ok, new_state}
  end

  @impl true
  def handle_call({:remove_player, player_id}, _from, state) do
    if Map.has_key?(state.players, player_id) do
      # Удаляем игрока
      updated_players = Map.delete(state.players, player_id)
      new_state = %{state | players: updated_players}

      Logger.info("Player #{player_id} removed from room #{state.id}")
      {:reply, :ok, new_state}
    else
      {:reply, {:error, :player_not_found}, state}
    end
  end

  @impl true
  def handle_call({:update_player, player_id, updates}, _from, state) do
    if Map.has_key?(state.players, player_id) do
      updated_players = Map.update!(state.players, player_id, fn player ->
        Map.merge(player, updates)
      end)

      new_state = %{state | players: updated_players}
      {:reply, :ok, new_state}
    else
      {:reply, {:error, :player_not_found}, state}
    end
  end

  defp generate_player_id() do
    :crypto.strong_rand_bytes(4) |> Base.url_encode64()
  end
end
