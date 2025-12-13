defmodule Backend.Rooms.RoomState do
  @derive Jason.Encoder
  defstruct [
    :id,
    :name,
    :preset,
    :state,        # :voting | :revealed
    :players,      # %{player_id => %Player{}}
    :creator,
    :created_at
  ]

  def new(room_data) do
    %__MODULE__{
      id: room_data.id,
      name: room_data.name,
      preset: room_data.preset,
      state: :voting,
      players: %{},
      creator: nil,
      created_at: DateTime.utc_now()
    }
  end
end
