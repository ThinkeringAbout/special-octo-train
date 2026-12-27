defmodule Backend.Rooms.RoomServerTest do
  use ExUnit.Case, async: false

  alias Backend.RoomTestHelpers
  alias Backend.Rooms.RoomServer

  setup do
    on_exit(fn -> RoomTestHelpers.stop_all_rooms() end)
    :ok
  end

  test "joins a new player and returns credentials without leaking the token publicly" do
    {room_id, _} = RoomTestHelpers.start_room()

    assert {:ok, result} = RoomServer.join_player(room_id, %{"player_name" => " Alice "})
    assert result.player_name == "Alice"
    assert is_binary(result.player_id)
    assert is_binary(result.player_token)
    assert String.length(result.player_token) >= 16
    assert result.your_vote == nil
    assert result.reconnected == false

    assert {:ok, public} = RoomServer.get_public_state(room_id)
    assert public.players[result.player_id].name == "Alice"
    assert public.players[result.player_id].vote == nil
    refute inspect(public) =~ result.player_token
  end

  test "rejects invalid player names" do
    {room_id, _} = RoomTestHelpers.start_room()

    assert {:error, :invalid_name} = RoomServer.join_player(room_id, %{"player_name" => "  "})

    assert {:error, :invalid_name} =
             RoomServer.join_player(room_id, %{"player_name" => String.duplicate("a", 33)})
  end

  test "enforces the eight player limit but allows reconnecting existing player" do
    {room_id, _} = RoomTestHelpers.start_room()

    players =
      Enum.map(1..8, fn index ->
        {:ok, result} =
          RoomServer.join_player(room_id, %{"player_name" => "Player #{index}"})

        result
      end)

    assert {:error, :room_full} =
             RoomServer.join_player(room_id, %{"player_name" => "Ninth"})

    existing = hd(players)

    assert {:ok, reconnected} =
             RoomServer.join_player(room_id, %{
               "player_id" => existing.player_id,
               "player_token" => existing.player_token
             })

    assert reconnected.reconnected == true
    assert reconnected.player_id == existing.player_id
    assert {:ok, public} = RoomServer.get_public_state(room_id)
    assert map_size(public.players) == 8
  end

  test "submits, changes and cancels votes and hides them before reveal" do
    {room_id, _} = RoomTestHelpers.start_room()

    {:ok, player} = RoomServer.join_player(room_id, %{"player_name" => "Alice"})

    assert {:ok, %{your_vote: "5"}} = RoomServer.submit_vote(room_id, player.player_id, "5")
    assert {:ok, public} = RoomServer.get_public_state(room_id)
    assert public.players[player.player_id].has_voted == true
    assert public.players[player.player_id].vote == nil

    assert {:error, :invalid_vote} = RoomServer.submit_vote(room_id, player.player_id, "99")

    assert {:ok, %{your_vote: nil}} = RoomServer.submit_vote(room_id, player.player_id, nil)
    assert {:ok, public} = RoomServer.get_public_state(room_id)
    assert public.players[player.player_id].has_voted == false
  end

  test "reveals and resets with state checks" do
    {room_id, _} = RoomTestHelpers.start_room()

    {:ok, player} = RoomServer.join_player(room_id, %{"player_name" => "Alice"})
    assert {:error, :invalid_state} = RoomServer.reset_voting(room_id, player.player_id)
    assert {:error, :player_not_found} = RoomServer.reveal_cards(room_id, "missing")

    assert {:ok, %{your_vote: "5"}} = RoomServer.submit_vote(room_id, player.player_id, "5")
    assert {:ok, revealed} = RoomServer.reveal_cards(room_id, player.player_id)
    assert revealed.players[player.player_id].vote == "5"
    assert {:error, :invalid_state} = RoomServer.reveal_cards(room_id, player.player_id)
    assert {:error, :invalid_state} = RoomServer.submit_vote(room_id, player.player_id, "3")

    assert {:ok, reset} = RoomServer.reset_voting(room_id, player.player_id)
    assert reset.state == :voting
    assert reset.players[player.player_id].vote == nil
    assert reset.players[player.player_id].has_voted == false
  end

  test "reconnects by token, restores vote and rejects invalid token" do
    {room_id, _} = RoomTestHelpers.start_room()
    {:ok, player} = RoomServer.join_player(room_id, %{"player_name" => "Alice"})
    {:ok, _} = RoomServer.submit_vote(room_id, player.player_id, "5")
    {:ok, _} = RoomServer.disconnect(room_id, player.player_id, player.connection_ref)

    assert {:error, :invalid_token} =
             RoomServer.join_player(room_id, %{
               "player_id" => player.player_id,
               "player_token" => "wrong-token"
             })

    assert {:ok, reconnected} =
             RoomServer.join_player(room_id, %{
               "player_id" => player.player_id,
               "player_token" => player.player_token
             })

    assert reconnected.player_id == player.player_id
    assert reconnected.player_token == player.player_token
    assert reconnected.your_vote == "5"
    assert reconnected.reconnected == true

    assert {:ok, public} = RoomServer.get_public_state(room_id)
    assert map_size(public.players) == 1
    assert public.players[player.player_id].online == true
  end

  test "ignores disconnect from a stale channel after reconnect" do
    {room_id, _} = RoomTestHelpers.start_room()
    {:ok, player} = RoomServer.join_player(room_id, %{"player_name" => "Alice"})

    assert {:ok, reconnected} =
             RoomServer.join_player(room_id, %{
               "player_id" => player.player_id,
               "player_token" => player.player_token
             })

    assert {:error, :stale_connection} =
             RoomServer.disconnect(room_id, player.player_id, player.connection_ref)

    assert {:ok, public} = RoomServer.get_public_state(room_id)
    assert public.players[player.player_id].online == true
    assert is_reference(reconnected.connection_ref)
  end

  test "marks player offline and removes after grace period" do
    restore = RoomTestHelpers.put_timer_config(30, 1_800_000)
    on_exit(restore)

    {room_id, _} = RoomTestHelpers.start_room()
    {:ok, player} = RoomServer.join_player(room_id, %{"player_name" => "Alice"})
    Phoenix.PubSub.subscribe(Backend.PubSub, "room:#{room_id}")

    assert {:ok, :disconnected} =
             RoomServer.disconnect(room_id, player.player_id, player.connection_ref)

    assert {:ok, public} = RoomServer.get_public_state(room_id)
    assert public.players[player.player_id].online == false

    assert_receive %Phoenix.Socket.Broadcast{
                     event: "player_left",
                     payload: %{player_id: player_id}
                   },
                   500

    assert player_id == player.player_id
    assert {:ok, public} = RoomServer.get_public_state(room_id)
    assert public.players == %{}
  end

  test "stale grace timer does not remove reconnected player" do
    restore = RoomTestHelpers.put_timer_config(40, 1_800_000)
    on_exit(restore)

    {room_id, _} = RoomTestHelpers.start_room()
    {:ok, player} = RoomServer.join_player(room_id, %{"player_name" => "Alice"})
    Phoenix.PubSub.subscribe(Backend.PubSub, "room:#{room_id}")

    assert {:ok, :disconnected} =
             RoomServer.disconnect(room_id, player.player_id, player.connection_ref)

    assert {:ok, _} =
             RoomServer.join_player(room_id, %{
               "player_id" => player.player_id,
               "player_token" => player.player_token
             })

    refute_receive %Phoenix.Socket.Broadcast{event: "player_left"}, 120

    assert {:ok, public} = RoomServer.get_public_state(room_id)
    assert map_size(public.players) == 1
    assert public.players[player.player_id].online == true
  end

  test "stops an empty room after its TTL" do
    restore = RoomTestHelpers.put_timer_config(60_000, 30)
    on_exit(restore)

    {room_id, _} = RoomTestHelpers.start_room()
    [{pid, _}] = Registry.lookup(Backend.Rooms.Registry, room_id)
    ref = Process.monitor(pid)

    assert_receive {:DOWN, ^ref, :process, ^pid, _}, 500

    assert {:error, :room_not_found} =
             RoomServer.join_player(room_id, %{"player_name" => "Late"})
  end

  test "join cancels empty-room timer" do
    restore = RoomTestHelpers.put_timer_config(60_000, 100)
    on_exit(restore)

    {room_id, _} = RoomTestHelpers.start_room()
    {:ok, _player} = RoomServer.join_player(room_id, %{"player_name" => "Alice"})
    [{pid, _}] = Registry.lookup(Backend.Rooms.Registry, room_id)
    ref = Process.monitor(pid)

    refute_receive {:DOWN, ^ref, :process, ^pid, _}, 220
    assert Process.alive?(pid)
  end
end
