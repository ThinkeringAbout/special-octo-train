defmodule BackendWeb.RoomChannelTest do
  use BackendWeb.ChannelCase, async: false

  alias Backend.RoomTestHelpers
  alias Backend.Rooms.RoomServer

  setup do
    on_exit(fn -> RoomTestHelpers.stop_all_rooms() end)
    :ok
  end

  test "joins a room, returns credentials and pushes public room state" do
    {room_id, _} = RoomTestHelpers.start_room()

    assert {:ok, reply, socket} =
             BackendWeb.RoomSocket
             |> socket(nil, %{})
             |> subscribe_and_join(BackendWeb.RoomChannel, "room:#{room_id}", %{
               "player_name" => " Alice "
             })

    assert is_binary(reply.player_id)
    assert is_binary(reply.player_token)
    assert reply.your_vote == nil

    assert_push "room_state", %{id: ^room_id, state: :voting} = state
    assert state.players[reply.player_id].name == "Alice"
    assert state.players[reply.player_id].vote == nil
    refute inspect(state) =~ reply.player_token

    assert_broadcast "player_joined", %{player_id: player_id, name: "Alice", state: joined_state}
    assert player_id == reply.player_id
    assert joined_state.players[reply.player_id].vote == nil
    assert is_reference(socket.assigns.connection_ref)
  end

  test "returns join errors for unknown room and invalid name" do
    assert {:error, %{reason: "room_not_found"}} =
             BackendWeb.RoomSocket
             |> socket(nil, %{})
             |> subscribe_and_join(BackendWeb.RoomChannel, "room:missing")

    {room_id, _} = RoomTestHelpers.start_room()

    assert {:error, %{reason: "invalid_name"}} =
             BackendWeb.RoomSocket
             |> socket(nil, %{})
             |> subscribe_and_join(BackendWeb.RoomChannel, "room:#{room_id}", %{
               "player_name" => "   "
             })
  end

  test "acknowledges voting with your_vote and broadcasts only has_voted" do
    {room_id, _} = RoomTestHelpers.start_room()

    {:ok, reply, socket} =
      BackendWeb.RoomSocket
      |> socket(nil, %{})
      |> subscribe_and_join(BackendWeb.RoomChannel, "room:#{room_id}", %{
        "player_name" => "Alice"
      })

    ref = push(socket, "submit_vote", %{"value" => "5"})
    assert_reply ref, :ok, %{your_vote: "5"}

    assert_broadcast "player_voted", %{player_id: player_id, has_voted: true}
    assert player_id == reply.player_id

    assert {:ok, public} = RoomServer.get_public_state(room_id)
    assert public.players[reply.player_id].vote == nil
    assert public.players[reply.player_id].has_voted == true

    ref = push(socket, "submit_vote", %{"value" => nil})
    assert_reply ref, :ok, %{your_vote: nil}
    assert_broadcast "player_voted", %{player_id: ^player_id, has_voted: false}
  end

  test "returns bad_payload when value is missing and invalid_vote for unknown value" do
    {room_id, _} = RoomTestHelpers.start_room()

    {:ok, _reply, socket} =
      BackendWeb.RoomSocket
      |> socket(nil, %{})
      |> subscribe_and_join(BackendWeb.RoomChannel, "room:#{room_id}", %{
        "player_name" => "Alice"
      })

    ref = push(socket, "submit_vote", %{})
    assert_reply ref, :error, %{reason: "bad_payload"}

    ref = push(socket, "submit_vote", %{"value" => "99"})
    assert_reply ref, :error, %{reason: "invalid_vote"}
  end

  test "reveals and resets voting with ok replies and broadcasts" do
    {room_id, _} = RoomTestHelpers.start_room()

    {:ok, _reply, socket} =
      BackendWeb.RoomSocket
      |> socket(nil, %{})
      |> subscribe_and_join(BackendWeb.RoomChannel, "room:#{room_id}", %{
        "player_name" => "Alice"
      })

    ref = push(socket, "reveal_cards", %{})
    assert_reply ref, :ok
    assert_broadcast "cards_revealed", %{state: :revealed}

    ref = push(socket, "reset_voting", %{})
    assert_reply ref, :ok
    assert_broadcast "voting_reset", %{state: :voting}

    ref = push(socket, "reset_voting", %{})
    assert_reply ref, :error, %{reason: "invalid_state"}
  end

  test "reconnects with token and rejects invalid token" do
    {room_id, _} = RoomTestHelpers.start_room()

    {:ok, first, _socket} =
      BackendWeb.RoomSocket
      |> socket(nil, %{})
      |> subscribe_and_join(BackendWeb.RoomChannel, "room:#{room_id}", %{
        "player_name" => "Alice"
      })

    assert {:error, %{reason: "invalid_token"}} =
             BackendWeb.RoomSocket
             |> socket(nil, %{})
             |> subscribe_and_join(BackendWeb.RoomChannel, "room:#{room_id}", %{
               "player_id" => first.player_id,
               "player_token" => "wrong"
             })

    assert {:ok, reconnected, _socket} =
             BackendWeb.RoomSocket
             |> socket(nil, %{})
             |> subscribe_and_join(BackendWeb.RoomChannel, "room:#{room_id}", %{
               "player_id" => first.player_id,
               "player_token" => first.player_token
             })

    assert reconnected.player_id == first.player_id
    assert reconnected.player_token == first.player_token
    assert_broadcast "player_presence", %{player_id: player_id, online: true}
    assert player_id == first.player_id
  end

  test "rejects a ninth player in the channel" do
    {room_id, _} = RoomTestHelpers.start_room()

    Enum.each(1..8, fn index ->
      assert {:ok, _reply, _socket} =
               BackendWeb.RoomSocket
               |> socket(nil, %{})
               |> subscribe_and_join(BackendWeb.RoomChannel, "room:#{room_id}", %{
                 "player_name" => "Player #{index}"
               })
    end)

    assert {:error, %{reason: "room_full"}} =
             BackendWeb.RoomSocket
             |> socket(nil, %{})
             |> subscribe_and_join(BackendWeb.RoomChannel, "room:#{room_id}", %{
               "player_name" => "Ninth"
             })
  end
end
