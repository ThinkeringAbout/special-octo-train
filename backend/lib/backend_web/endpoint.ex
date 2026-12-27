defmodule BackendWeb.Endpoint do
  use Phoenix.Endpoint, otp_app: :backend

  plug CORSPlug,
    origin: &__MODULE__.cors_origins/0,
    methods: ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    headers: ["Content-Type", "Authorization"]

  def cors_origins do
    Application.get_env(:backend, :cors_origins, [
      "http://localhost:5173",
      "http://127.0.0.1:5173"
    ])
  end

  socket "/socket", BackendWeb.RoomSocket,
    websocket: true,
    longpoll: false

  if code_reloading? do
    plug Phoenix.CodeReloader
  end

  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  plug BackendWeb.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    pass: ["*/*"],
    json_decoder: Phoenix.json_library()

  plug BackendWeb.Router
end
