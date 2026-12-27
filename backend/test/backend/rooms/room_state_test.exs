defmodule Backend.Rooms.RoomStateTest do
  use ExUnit.Case, async: true

  alias Backend.Rooms.RoomState

  describe "validate_display_name/1" do
    test "trims and accepts a valid name" do
      assert {:ok, "Sprint 42"} = RoomState.validate_display_name("  Sprint 42  ")
    end

    test "rejects empty and too long names" do
      assert {:error, :invalid_display_name} = RoomState.validate_display_name("   ")

      assert {:error, :invalid_display_name} =
               RoomState.validate_display_name(String.duplicate("a", 65))

      assert {:error, :invalid_display_name} = RoomState.validate_display_name(nil)
    end
  end

  describe "validate_player_name/1" do
    test "trims and enforces length" do
      assert {:ok, "Аня"} = RoomState.validate_player_name(" Аня ")
      assert {:error, :invalid_name} = RoomState.validate_player_name("")
      assert {:error, :invalid_name} = RoomState.validate_player_name(String.duplicate("a", 33))
    end
  end

  describe "validate_preset/1" do
    test "trims values and preserves order" do
      assert {:ok, ["0", "1", "8"]} = RoomState.validate_preset([" 0 ", "1", " 8 "])
    end

    test "rejects invalid values and limits" do
      assert {:error, :invalid_preset} = RoomState.validate_preset(["1"])
      assert {:error, :invalid_preset} = RoomState.validate_preset(["1", "2", "1"])
      assert {:error, :invalid_preset} = RoomState.validate_preset(["1", "123456789"])
      assert {:error, :invalid_preset} = RoomState.validate_preset(["1", ""])
      assert {:error, :invalid_preset} = RoomState.validate_preset(["1", 2])

      assert {:error, :invalid_preset} =
               RoomState.validate_preset(Enum.map(1..21, &Integer.to_string/1))
    end
  end

  describe "serialization and transitions" do
    setup do
      room =
        RoomState.new(%{
          id: "room1234",
          display_name: "Room",
          preset: ["0", "1", "5"]
        })

      player = %{
        id: "player1",
        name: "Alice",
        vote: "5",
        has_voted: true,
        online: true,
        joined_at: DateTime.utc_now(),
        player_token: "secret-token",
        connection_ref: nil,
        grace_generation: 0
      }

      {:ok, room: RoomState.put_player(room, player)}
    end

    test "hides votes while voting and never exposes player_token", %{room: room} do
      payload = RoomState.public_state(room)
      player = payload.players["player1"]

      assert player.vote == nil
      assert player.has_voted == true
      refute Map.has_key?(player, :player_token)
      refute inspect(payload) =~ "secret-token"
    end

    test "reveals votes after reveal and clears them on reset", %{room: room} do
      {:ok, revealed} = RoomState.reveal(room)
      assert RoomState.public_state(revealed).players["player1"].vote == "5"
      assert {:error, :invalid_state} = RoomState.reveal(revealed)

      {:ok, reset} = RoomState.reset_voting(revealed)
      assert RoomState.public_state(reset).state == :voting
      assert RoomState.public_state(reset).players["player1"].vote == nil
      assert RoomState.public_state(reset).players["player1"].has_voted == false
      assert {:error, :invalid_state} = RoomState.reset_voting(reset)
    end
  end
end
