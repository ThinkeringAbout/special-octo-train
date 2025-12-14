defmodule BackendWeb.RoomChannel do
  use BackendWeb, :channel
  require Logger

  @impl true
  def join("room:" <> room_id, params, socket) do
    Logger.info("Попытка подключения к комнате #{room_id}")

    # Очищаем room_id от кавычек если есть
    clean_room_id = String.trim(room_id, "\"")

    # 1. ПРОВЕРЯЕМ ЧТО КОМНАТА СУЩЕСТВУЕТ
    case Registry.lookup(Backend.Rooms.Registry, clean_room_id) do
      [] ->
        # Комната не найдена в Registry
        Logger.warning("Комната #{clean_room_id} не найдена")
        {:error, %{reason: "room_not_found"}}

      [{_pid, _}] ->
        # Комната существует, продолжаем подключение
        Logger.info("Комната #{clean_room_id} НАЙДЕНА")
        join_existing_room(clean_room_id, params, socket)
    end
  end

  # Приватная функция для подключения к существующей комнате
  defp join_existing_room(room_id, params, socket) do
    # Получаем имя игрока из параметров
    player_name = params["player_name"] || "Guest"

    Logger.info("Добавляем игрока #{player_name} в комнату #{room_id}")

    case Backend.Rooms.RoomServer.add_player(room_id, %{name: player_name}) do
      {:ok, player_id} ->
        # Сохраняем room_id и player_id в socket
        socket = socket
        |> assign(:room_id, room_id)
        |> assign(:player_id, player_id)

        # Отправляем событие для обработки ПОСЛЕ join
        send(self(), {:after_join, room_id, player_id, player_name})

        {:ok, socket}

      {:error, reason} ->
        Logger.error("Ошибка добавления игрока в комнату #{room_id}: #{inspect(reason)}")
        {:error, %{reason: "failed_to_join"}}
    end
  end

  # Обрабатываем событие после join
  @impl true
  def handle_info({:after_join, room_id, player_id, player_name}, socket) do
    Logger.info("Игрок #{player_name} (#{player_id}) подключился к комнате #{room_id}")

    # 1. Получаем состояние комнаты
    room_state = Backend.Rooms.RoomServer.get_state(room_id)

    # 2. Отправляем состояние новому игроку
    push(socket, "room_state", room_state)

    # 3. Уведомляем всех о новом игроке
    broadcast(socket, "player_joined", %{
      player_id: player_id,
      name: player_name,
      state: room_state
    })

    {:noreply, socket}
  end

  # Игрок проголосовал
  @impl true
  def handle_in("submit_vote", %{"value" => vote_value}, socket) do
    room_id = socket.assigns.room_id
    player_id = socket.assigns.player_id

    case Backend.Rooms.RoomServer.submit_vote(room_id, player_id, vote_value) do
      :ok ->
        # Уведомляем всех что игрок проголосовал (но не раскрываем значение!)
        broadcast(socket, "player_voted", %{
          player_id: player_id,
          has_voted: vote_value != nil
        })
        {:reply, :ok, socket}

      {:error, reason} ->
        {:reply, {:error, %{reason: inspect(reason)}}, socket}
    end
  end

  # Раскрыть карты
  @impl true
  def handle_in("reveal_cards", _payload, socket) do
    room_id = socket.assigns.room_id

    case Backend.Rooms.RoomServer.reveal_cards(room_id) do
      :ok ->
        # Получаем обновлённое состояние (со всеми голосами)
        room_state = Backend.Rooms.RoomServer.get_state(room_id)

        # Рассылаем всем раскрытое состояние
        broadcast(socket, "cards_revealed", room_state)
        {:noreply, socket}

      {:error, reason} ->
        {:reply, {:error, %{reason: inspect(reason)}}, socket}
    end
  end

  @impl true
  def handle_in("reset_voting", _payload, socket) do
    room_id = socket.assigns.room_id

    case Backend.Rooms.RoomServer.reset_voting(room_id) do
      :ok ->
        # Получаем ОБНОВЛЁННОЕ состояние комнаты
        room_state = Backend.Rooms.RoomServer.get_state(room_id)

        # Рассылаем ВСЕМ новое состояние
        broadcast(socket, "voting_reset", room_state)
        {:noreply, socket}

      {:error, reason} ->
        {:reply, {:error, %{reason: inspect(reason)}}, socket}
    end
  end

  @impl true
  def terminate(reason, socket) do
    if socket.assigns[:room_id] && socket.assigns[:player_id] do
      room_id = socket.assigns.room_id
      player_id = socket.assigns.player_id

      # Удаляем игрока из RoomServer
      Backend.Rooms.RoomServer.remove_player(room_id, player_id)

      # Уведомляем остальных
      broadcast(socket, "player_left", %{
        player_id: player_id
      })
    end

    Logger.info("Disconnected: #{inspect(reason)}")
    :ok
  end
end
