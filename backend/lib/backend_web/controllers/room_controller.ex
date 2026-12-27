defmodule BackendWeb.RoomController do
  use BackendWeb, :controller

  alias Backend.Rooms.RoomState

  def create(conn, params) do
    with {:ok, display_name} <- validate_display_name(params["display_name"]),
         {:ok, preset} <- validate_preset(params) do
      room_id = generate_room_id()

      room_data = %{
        id: room_id,
        display_name: display_name,
        preset: preset
      }

      case Backend.Rooms.Supervisor.start_room(room_data) do
        {:ok, _pid} ->
          conn
          |> put_status(:created)
          |> json(%{
            room_id: room_id,
            display_name: display_name,
            preset: preset,
            invite_url: "/room/#{room_id}"
          })

        {:error, _reason} ->
          error(conn, :internal_server_error, "internal_error", "Failed to create room")
      end
    else
      {:error, :invalid_display_name} ->
        error(
          conn,
          :unprocessable_entity,
          "invalid_params",
          "display_name must be a string from 1 to 64 characters",
          %{field: "display_name"}
        )

      {:error, :invalid_preset} ->
        error(
          conn,
          :unprocessable_entity,
          "invalid_params",
          "preset must contain 2 to 20 unique strings from 1 to 8 characters",
          %{field: "preset"}
        )
    end
  end

  defp validate_display_name(value) do
    case RoomState.validate_display_name(value) do
      {:ok, name} -> {:ok, name}
      {:error, _} -> {:error, :invalid_display_name}
    end
  end

  defp validate_preset(%{"preset" => preset}) do
    case RoomState.validate_preset(preset) do
      {:ok, values} -> {:ok, values}
      {:error, _} -> {:error, :invalid_preset}
    end
  end

  defp validate_preset(_params), do: {:ok, RoomState.default_preset()}

  defp error(conn, status, code, message, details \\ nil) do
    payload = %{code: code, message: message}

    payload =
      if is_nil(details) do
        payload
      else
        Map.put(payload, :details, details)
      end

    conn
    |> put_status(status)
    |> json(%{error: payload})
  end

  defp generate_room_id do
    id =
      :crypto.strong_rand_bytes(6)
      |> Base.url_encode64(padding: false)
      |> binary_part(0, 8)

    case Registry.lookup(Backend.Rooms.Registry, id) do
      [] -> id
      _ -> generate_room_id()
    end
  end
end
