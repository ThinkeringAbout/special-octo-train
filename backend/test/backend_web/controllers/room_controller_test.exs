defmodule BackendWeb.RoomControllerTest do
  use BackendWeb.ConnCase, async: false

  alias Backend.RoomTestHelpers
  alias Backend.Rooms.RoomServer

  setup %{conn: conn} do
    on_exit(fn -> RoomTestHelpers.stop_all_rooms() end)

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")

    {:ok, conn: conn}
  end

  test "creates a room and returns its snapshot", %{conn: conn} do
    conn =
      post_json(conn, %{
        "display_name" => "  Sprint 42  ",
        "preset" => [" 0 ", "1", " 5 "]
      })

    assert %{
             "room_id" => room_id,
             "display_name" => "Sprint 42",
             "preset" => ["0", "1", "5"],
             "invite_url" => invite_url
           } = json_response(conn, 201)

    assert invite_url == "/room/#{room_id}"
    assert [{pid, _}] = Registry.lookup(Backend.Rooms.Registry, room_id)
    assert is_pid(pid)
    assert {:ok, public} = RoomServer.get_public_state(room_id)
    assert public.display_name == "Sprint 42"
    assert public.preset == ["0", "1", "5"]
  end

  test "uses Fibonacci preset by default", %{conn: conn} do
    conn = post_json(conn, %{"display_name" => "Default preset"})

    assert %{"preset" => preset} = json_response(conn, 201)

    assert preset == [
             "0",
             "1",
             "2",
             "3",
             "5",
             "8",
             "13",
             "21",
             "34",
             "55",
             "89"
           ]
  end

  test "rejects invalid display_name with 422", %{conn: _conn} do
    for display_name <- [nil, "", "   ", String.duplicate("a", 65)] do
      conn = post_json(build_conn_with_json_headers(), %{"display_name" => display_name})

      assert %{
               "error" => %{"code" => "invalid_params", "details" => %{"field" => "display_name"}}
             } =
               json_response(conn, 422)
    end
  end

  test "rejects invalid presets with 422", %{conn: _conn} do
    for preset <- [["1"], ["1", "1"], ["1", "123456789"], ["1", ""], ["1", 2]] do
      conn =
        post_json(build_conn_with_json_headers(), %{"display_name" => "Room", "preset" => preset})

      assert %{"error" => %{"code" => "invalid_params", "details" => %{"field" => "preset"}}} =
               json_response(conn, 422)
    end
  end

  test "returns 400 for malformed JSON", %{conn: conn} do
    conn = post(conn, "/api/rooms", "{not-json")
    assert %{"error" => %{"code" => "invalid_json"}} = json_response(conn, 400)
  end

  defp post_json(conn, params) do
    post(conn, "/api/rooms", Jason.encode!(params))
  end

  defp build_conn_with_json_headers do
    build_conn()
    |> put_req_header("accept", "application/json")
    |> put_req_header("content-type", "application/json")
  end
end
