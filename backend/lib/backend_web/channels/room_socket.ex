defmodule BackendWeb.RoomSocket do
  use Phoenix.Socket
  require Logger

  channel("room:*", BackendWeb.RoomChannel)

  @impl true
  def connect(_params, socket, _connect_info) do
    Logger.info("Kal-connect")
    {:ok, socket}
  end

  @impl true
  def id(_socket), do: nil
end
