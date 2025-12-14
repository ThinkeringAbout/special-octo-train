import { computed, ref } from "vue";
import { defineStore } from "pinia";
import { useUserStore } from "@/state/useUserStore";

// Интерфейсы
export interface RoomPlayer {
  id: string;
  name: string;
  vote: string | number | null; // "vote" вместо "value" для ясности
  has_voted: boolean;  // ← новое поле!
  online: boolean;
}

export interface RoomState {
  id: string;
  name: string;
  preset: (string | number)[];
  state: 'voting' | 'revealed'; // "revealed" вместо "voted"
  players: Record<string, RoomPlayer>; // player_id -> RoomPlayer
  creator: string | null;
  display_name: string;
}

export const useRoomStore = defineStore('room', () => {
  const userStore = useUserStore();
  
  // STATE
  const currentRoomId = ref<string | null>(null);
  const roomState = ref<RoomState | null>(null);
  const myCurrentVote = ref<string | number | null>(null); // Мой текущий голос
  
  // GETTERS (вычисляемые свойства)
  const players = computed(() => {
    if (!roomState.value) return [];
    return Object.values(roomState.value.players);
  });
  
  const me = computed(() => {
    if (!userStore.id || !roomState.value) return null;
    return roomState.value.players[userStore.id];
  });
  
  const preset = computed(() => roomState.value?.preset || []);
  const isVoting = computed(() => roomState.value?.state === 'voting');
  const isRevealed = computed(() => roomState.value?.state === 'revealed');
  const roomName = computed(() => roomState.value?.name);
  const roomDisplayName = computed(() => roomState.value?.display_name);
  
  // ACTIONS
  const setRoomState = (state: RoomState) => {
    roomState.value = state;
    currentRoomId.value = state.id;
    
    // Обновляем мой текущий голос
    if (userStore.id && state.players[userStore.id]) {
      if (!state.players[userStore.id]) {
        return
      }
      myCurrentVote.value = state.players[userStore.id]!.vote;
    }
  };
  
  const setMyVote = (vote: string | number | null) => {
    if (!userStore.id) {
      console.error("Пользователь не авторизован");
      return;
    }
    
    myCurrentVote.value = vote;
    
    // Если есть комната, обновляем локальное состояние
    if (roomState.value && roomState.value.players[userStore.id]) {
      roomState.value.players[userStore.id]!.vote = vote;
    }
  };
  
  const updatePlayer = (playerId: string, updates: Partial<RoomPlayer>) => {
    if (!roomState.value) return;
    
    if (roomState.value.players[playerId]) {
      roomState.value.players[playerId] = {
        ...roomState.value.players[playerId],
        ...updates
      };
      
      // Если это я, обновляю мой голос
      if (playerId === userStore.id && updates.vote !== undefined) {
        myCurrentVote.value = updates.vote;
      }
    }
  };
  
  const addPlayer = (player: RoomPlayer) => {
    if (!roomState.value) return;
    
    roomState.value.players[player.id] = player;
  };
  
  const removePlayer = (playerId: string) => {
    if (!roomState.value) return;
    
    delete roomState.value.players[playerId];
  };
  
  const resetMyVote = () => {
    myCurrentVote.value = null;
    if (userStore.id && roomState.value?.players[userStore.id]) {
      roomState.value.players[userStore.id]!.vote = null;
    }
  };
  
  const clearRoom = () => {
    currentRoomId.value = null;
    roomState.value = null;
    myCurrentVote.value = null;
  };
  
  return {
    // STATE
    currentRoomId,
    roomState,
    myCurrentVote,
    
    // GETTERS (computed)
    players,
    me,
    preset,
    isVoting,
    isRevealed,
    roomName,
    roomDisplayName,
    
    // ACTIONS
    setRoomState,
    setMyVote,
    updatePlayer,
    addPlayer,
    removePlayer,
    resetMyVote,
    clearRoom,
  };
});