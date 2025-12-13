import { reactive, type Reactive, type Ref, ref, } from "vue";
import { type Preset } from "../composables/usePresets";
import { defineStore } from "pinia";
import type { Player } from "./useUserStore";
// import { useSocketStore } from "./useSocketStore";

export interface RoomState {
  currentState: 'voting'  | 'voted' | undefined,
  activePreset: Preset | undefined,
}

export const useRoomStore = defineStore('room', () => {
  const roomPlayers: Ref<Player[]> = ref([])
  const roomState: Reactive<RoomState> = reactive({
    currentState: undefined,
    activePreset: undefined,
  })

  // const socketStore = useSocketStore();

  const addPlayerToRoom = (player: Player) => {
    roomPlayers.value.push(player);
  }

  const removePlayerFromRoom = (player: Player) => {
    const idxToRemove = roomPlayers.value.findIndex(p => player.socketId === p.socketId);
    roomPlayers.value.splice(idxToRemove, 1);
  }

  const initPlayers = (players: Player[]) => {
    roomPlayers.value = players;
  }

  const initState = (state: RoomState) => {
    roomState.activePreset = state.activePreset;
    roomState.currentState = state.currentState;
  }

  const changeState = <K extends keyof RoomState>(
    key: K, 
    value: RoomState[K]
  ) => {
    roomState[key] = value;

    if (roomState.currentState === 'voted') {
      // socketStore.emitVotedState();
    }

    if (roomState.currentState === 'voting') {
      // socketStore.emitVotingState();
    }
  };

  const setPlayerValue = ({ id, value }: { id: string; value: string }) => {
    const playerIdx = roomPlayers.value.findIndex(p => p.socketId === id);

    if (playerIdx === -1 || !roomPlayers.value[playerIdx]) {
      return
    }

    roomPlayers.value[playerIdx].value = value;
  }

  return {
    roomPlayers,
    roomState,
    addPlayerToRoom,
    initPlayers,
    removePlayerFromRoom,
    initState,
    changeState,
    setPlayerValue,
  }
})
