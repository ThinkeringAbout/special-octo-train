defmodule Backend.Rooms.Supervisor do
  use DynamicSupervisor

  @name __MODULE__

  def start_link(_opts) do
    DynamicSupervisor.start_link(__MODULE__, [], name: @name)
  end

  @impl true
  def init(_opts) do
    DynamicSupervisor.init(strategy: :one_for_one)
  end

  def start_room(room_data) do
    child_spec = {Backend.Rooms.RoomServer, room_data}

    DynamicSupervisor.start_child(@name, child_spec)
  end

  def stop_room(room_id) do
    case Registry.lookup(Backend.Rooms.Registry, room_id) do
      [{pid, _}] ->
        DynamicSupervisor.terminate_child(@name, pid)

      [] ->
        {:error, :room_not_found}
    end
  end
end
