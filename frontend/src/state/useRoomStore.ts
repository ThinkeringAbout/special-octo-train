import { computed, ref } from "vue";
import { defineStore } from "pinia";

export interface RoomPlayer {
  id: string;
  name: string;
  vote: string | null;
  has_voted: boolean;
  online: boolean;
  joined_at?: string;
}

export interface RoomState {
  id: string;
  display_name: string;
  preset: string[];
  state: 'voting' | 'revealed';
  players: Record<string, RoomPlayer>;
  created_at?: string;
}

export const useRoomStore = defineStore('room', () => {
  const currentRoomId = ref<string | null>(null);
  const roomState = ref<RoomState | null>(null);
  const playerId = ref<string | null>(null);
  const myCurrentVote = ref<string | null>(null);

  const players = computed(() => {
    if (!roomState.value) return [];
    return Object.values(roomState.value.players);
  });

  const me = computed<RoomPlayer | null>(() => {
    if (!playerId.value || !roomState.value) return null;
    return roomState.value.players[playerId.value] ?? null;
  });

  const preset = computed(() => roomState.value?.preset ?? []);
  const isVoting = computed(() => roomState.value?.state === 'voting');
  const isRevealed = computed(() => roomState.value?.state === 'revealed');
  const roomDisplayName = computed(() => roomState.value?.display_name ?? '');
  const votedCount = computed(() => players.value.filter((player) => player.has_voted).length);

  const setRoomState = (state: RoomState) => {
    roomState.value = state;
    currentRoomId.value = state.id;

    if (state.state === 'revealed' && playerId.value) {
      const currentPlayer = state.players[playerId.value];
      if (currentPlayer) {
        myCurrentVote.value = currentPlayer.vote;
      }
    }
  };

  const setPlayerId = (id: string | null) => {
    playerId.value = id;
  };

  const setMyVote = (vote: string | null) => {
    myCurrentVote.value = vote;
  };

  const updatePlayer = (id: string, updates: Partial<RoomPlayer>) => {
    if (!roomState.value?.players[id]) return;

    roomState.value.players[id] = {
      ...roomState.value.players[id],
      ...updates,
    };
  };

  const removePlayer = (id: string) => {
    if (!roomState.value) return;
    delete roomState.value.players[id];
  };

  const resetMyVote = () => {
    myCurrentVote.value = null;
  };

  const clearRoom = () => {
    currentRoomId.value = null;
    roomState.value = null;
    playerId.value = null;
    myCurrentVote.value = null;
  };

  return {
    currentRoomId,
    roomState,
    playerId,
    myCurrentVote,
    players,
    me,
    preset,
    isVoting,
    isRevealed,
    roomDisplayName,
    votedCount,
    setRoomState,
    setPlayerId,
    setMyVote,
    updatePlayer,
    removePlayer,
    resetMyVote,
    clearRoom,
  };
});
