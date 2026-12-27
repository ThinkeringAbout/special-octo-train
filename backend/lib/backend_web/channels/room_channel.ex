defmodule BackendWeb.RoomChannel do
  # Never log join/handle_in parameters: they contain player tokens and votes.
  use Phoenix.Channel, log_join: false, log_handle_in: false

  alias Backend.Rooms.RoomServer

  @impl true
  def join("room:" <> room_id, params, socket) do
    clean_room_id = String.trim(room_id, "\"")

    case RoomServer.join_player(clean_room_id, params || %{}) do
      {:ok, result} ->
        socket =
          socket
          |> assign(:room_id, clean_room_id)
          |> assign(:player_id, result.player_id)
          |> assign(:player_name, result.player_name)
          |> assign(:player_token, result.player_token)
          |> assign(:connection_ref, result.connection_ref)
          |> assign(:reconnected, result.reconnected)

        send(self(), {:after_join, result})

        {:ok,
         %{
           player_id: result.player_id,
           player_token: result.player_token,
           your_vote: result.your_vote
         }, socket}

      {:error, reason} ->
        {:error, %{reason: error_code(reason)}}
    end
  end

  @impl true
  def handle_info({:after_join, result}, socket) do
    push(socket, "room_state", result.public_state)

    if result.reconnected do
      broadcast(socket, "player_presence", %{
        player_id: result.player_id,
        online: true
      })
    else
      broadcast(socket, "player_joined", %{
        player_id: result.player_id,
        name: result.player_name,
        state: result.public_state
      })
    end

    {:noreply, socket}
  end

  def handle_info(_message, socket), do: {:noreply, socket}

  @impl true
  def handle_in("submit_vote", %{"value" => vote_value}, socket) do
    with {:ok, result} <-
           RoomServer.submit_vote(
             socket.assigns.room_id,
             socket.assigns.player_id,
             vote_value
           ) do
      broadcast(socket, "player_voted", %{
        player_id: socket.assigns.player_id,
        has_voted: result.has_voted
      })

      {:reply, {:ok, %{your_vote: result.your_vote}}, socket}
    else
      {:error, reason} ->
        {:reply, {:error, %{reason: error_code(reason)}}, socket}
    end
  end

  def handle_in("submit_vote", _payload, socket) do
    {:reply, {:error, %{reason: "bad_payload"}}, socket}
  end

  @impl true
  def handle_in("reveal_cards", _payload, socket) do
    case RoomServer.reveal_cards(socket.assigns.room_id, socket.assigns.player_id) do
      {:ok, state} ->
        broadcast(socket, "cards_revealed", state)
        {:reply, :ok, socket}

      {:error, reason} ->
        {:reply, {:error, %{reason: error_code(reason)}}, socket}
    end
  end

  @impl true
  def handle_in("reset_voting", _payload, socket) do
    case RoomServer.reset_voting(socket.assigns.room_id, socket.assigns.player_id) do
      {:ok, state} ->
        broadcast(socket, "voting_reset", state)
        {:reply, :ok, socket}

      {:error, reason} ->
        {:reply, {:error, %{reason: error_code(reason)}}, socket}
    end
  end

  def handle_in(_event, _payload, socket) do
    {:reply, {:error, %{reason: "bad_event"}}, socket}
  end

  @impl true
  def terminate(_reason, socket) do
    with %{
           room_id: room_id,
           player_id: player_id,
           connection_ref: connection_ref
         } <- socket.assigns,
         {:ok, :disconnected} <- RoomServer.disconnect(room_id, player_id, connection_ref) do
      BackendWeb.Endpoint.broadcast("room:#{room_id}", "player_presence", %{
        player_id: player_id,
        online: false
      })
    end

    :ok
  rescue
    _ -> :ok
  end

  defp error_code(reason) when is_atom(reason), do: Atom.to_string(reason)
  defp error_code(reason) when is_binary(reason), do: reason
  defp error_code(_reason), do: "internal_error"
end
