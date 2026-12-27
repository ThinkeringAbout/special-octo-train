defmodule Backend.Rooms.RoomState do
  @moduledoc """
  Pure room state and serialization helpers.

  Player tokens are stored in player maps for reconnect checks, but are never
  included in public payloads.
  """

  defstruct [
    :id,
    :display_name,
    :preset,
    :state,
    :players,
    :created_at
  ]

  @type state :: :voting | :revealed

  @default_preset ["0", "1", "2", "3", "5", "8", "13", "21", "34", "55", "89"]

  @spec default_preset() :: [String.t()]
  def default_preset, do: @default_preset

  @spec new(map()) :: %__MODULE__{}
  def new(room_data) do
    %__MODULE__{
      id: room_data.id,
      display_name: room_data.display_name,
      preset: room_data.preset,
      state: :voting,
      players: %{},
      created_at: DateTime.utc_now()
    }
  end

  @spec validate_display_name(term()) :: {:ok, String.t()} | {:error, :invalid_display_name}
  def validate_display_name(value) when is_binary(value) do
    trimmed = String.trim(value)

    if String.length(trimmed) in 1..64 do
      {:ok, trimmed}
    else
      {:error, :invalid_display_name}
    end
  end

  def validate_display_name(_value), do: {:error, :invalid_display_name}

  @spec validate_player_name(term()) :: {:ok, String.t()} | {:error, :invalid_name}
  def validate_player_name(value) when is_binary(value) do
    trimmed = String.trim(value)

    if String.length(trimmed) in 1..32 do
      {:ok, trimmed}
    else
      {:error, :invalid_name}
    end
  end

  def validate_player_name(_value), do: {:error, :invalid_name}

  @spec validate_preset(term()) :: {:ok, [String.t()]} | {:error, :invalid_preset}
  def validate_preset(preset) when is_list(preset) do
    if length(preset) in 2..20 do
      with {:ok, trimmed} <- trim_preset(preset),
           :ok <- validate_preset_lengths(trimmed),
           :ok <- validate_preset_unique(trimmed) do
        {:ok, trimmed}
      else
        _ -> {:error, :invalid_preset}
      end
    else
      {:error, :invalid_preset}
    end
  end

  def validate_preset(_preset), do: {:error, :invalid_preset}

  defp trim_preset(preset) do
    Enum.reduce_while(preset, {:ok, []}, fn value, {:ok, acc} ->
      if is_binary(value) do
        trimmed = String.trim(value)

        if trimmed == "" do
          {:halt, {:error, :invalid_preset}}
        else
          {:cont, {:ok, [trimmed | acc]}}
        end
      else
        {:halt, {:error, :invalid_preset}}
      end
    end)
    |> case do
      {:ok, values} -> {:ok, Enum.reverse(values)}
      error -> error
    end
  end

  defp validate_preset_lengths(values) do
    if Enum.all?(values, fn value -> String.length(value) in 1..8 end) do
      :ok
    else
      {:error, :invalid_preset}
    end
  end

  defp validate_preset_unique(values) do
    if length(Enum.uniq(values)) == length(values) do
      :ok
    else
      {:error, :invalid_preset}
    end
  end

  @spec public_state(%__MODULE__{}) :: map()
  def public_state(%__MODULE__{} = room) do
    %{
      id: room.id,
      display_name: room.display_name,
      preset: room.preset,
      state: room.state,
      players: public_players(room.players, room.state),
      created_at: DateTime.to_iso8601(room.created_at)
    }
  end

  @spec public_player(map(), state()) :: map()
  def public_player(player, state) do
    %{
      id: player.id,
      name: player.name,
      vote: if(state == :revealed, do: player.vote, else: nil),
      has_voted: player.has_voted,
      online: player.online,
      joined_at: player.joined_at
    }
  end

  defp public_players(players, state) do
    Map.new(players, fn {id, player} -> {id, public_player(player, state)} end)
  end

  @spec public_player_state(%__MODULE__{}, String.t()) :: map() | nil
  def public_player_state(%__MODULE__{} = room, player_id) do
    case Map.get(room.players, player_id) do
      nil -> nil
      player -> public_player(player, room.state)
    end
  end

  @spec put_player(%__MODULE__{}, map()) :: %__MODULE__{}
  def put_player(%__MODULE__{} = room, player) do
    %{room | players: Map.put(room.players, player.id, player)}
  end

  @spec remove_player(%__MODULE__{}, String.t()) :: %__MODULE__{}
  def remove_player(%__MODULE__{} = room, player_id) do
    %{room | players: Map.delete(room.players, player_id)}
  end

  @spec reveal(%__MODULE__{}) :: {:ok, %__MODULE__{}} | {:error, :invalid_state}
  def reveal(%__MODULE__{state: :voting} = room), do: {:ok, %{room | state: :revealed}}
  def reveal(%__MODULE__{}), do: {:error, :invalid_state}

  @spec reset_voting(%__MODULE__{}) :: {:ok, %__MODULE__{}} | {:error, :invalid_state}
  def reset_voting(%__MODULE__{state: :revealed} = room) do
    players =
      Map.new(room.players, fn {id, player} ->
        {id, %{player | vote: nil, has_voted: false}}
      end)

    {:ok, %{room | state: :voting, players: players}}
  end

  def reset_voting(%__MODULE__{}), do: {:error, :invalid_state}
end
