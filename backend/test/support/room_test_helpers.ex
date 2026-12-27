defmodule Backend.RoomTestHelpers do
  alias Backend.Rooms.Supervisor

  def start_room(overrides \\ %{}) do
    id = "test#{System.unique_integer([:positive])}"

    room_data =
      Map.merge(
        %{
          id: id,
          display_name: "Test room",
          preset: ["0", "1", "2", "3", "5", "8"]
        },
        overrides
      )

    {:ok, _pid} = Supervisor.start_room(room_data)
    {id, room_data}
  end

  def stop_room(room_id) do
    Supervisor.stop_room(room_id)
    :ok
  end

  def stop_all_rooms do
    Backend.Rooms.Supervisor
    |> DynamicSupervisor.which_children()
    |> Enum.each(fn
      {_, pid, _, _} when is_pid(pid) ->
        DynamicSupervisor.terminate_child(Backend.Rooms.Supervisor, pid)

      _ ->
        :ok
    end)
  end

  def put_timer_config(grace_ms, empty_ttl_ms) do
    old_grace = Application.get_env(:backend, :room_grace_period_ms)
    old_ttl = Application.get_env(:backend, :empty_room_ttl_ms)
    Application.put_env(:backend, :room_grace_period_ms, grace_ms)
    Application.put_env(:backend, :empty_room_ttl_ms, empty_ttl_ms)

    fn ->
      restore_config(:room_grace_period_ms, old_grace)
      restore_config(:empty_room_ttl_ms, old_ttl)
    end
  end

  defp restore_config(key, nil), do: Application.delete_env(:backend, key)
  defp restore_config(key, value), do: Application.put_env(:backend, key, value)
end
