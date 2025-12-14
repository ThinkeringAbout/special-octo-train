defmodule BackendWeb.RoomController do
  use BackendWeb, :controller

  def create(conn, params) do
    room_id = generate_room_id()

    room_data = %{
      id: room_id,
      name: params["name"],
      display_name: params["display_name"],
      preset: params["preset"] || [1, 2, 3, 5, 8, 13]
    }

    case Backend.Rooms.Supervisor.start_room(room_data) do
      {:ok, _pid} ->
        # Комната успешно создана и запущена
        conn
        |> put_status(:created)
        |> json(%{
          room_id: room_id,
          name: room_data.name,
          display_name: room_data.display_name,
          preset: room_data.preset,
          invite_url: "/room/#{room_id}"
        })

      {:error, reason} ->
        # Ошибка при создании комнаты
        IO.inspect(reason, label: "Room creation error")
        conn
        |> put_status(:internal_server_error)
        |> json(%{error: "Failed to create room"})
    end
  end

  # Вспомогательная функция для генерации ID
  defp generate_room_id() do
    :crypto.strong_rand_bytes(6)
    |> Base.url_encode64()
    |> binary_part(0, 8)
  end
end
