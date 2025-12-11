import { reactive, type Reactive, type Ref, ref, } from "vue";
import { PRESETS, type Preset } from "../composables/usePresets";
import { defineStore } from "pinia";
import type { Player } from "./useUserStore";

interface RoomState {
  currentState: 'voting'  | 'voted',
  activePreset: Preset,
}

export const useRoomStore = defineStore('room', () => {
  const roomPlayers: Ref<Player[]> = ref([])
  const roomState: Reactive<RoomState> = reactive({
    currentState: 'voting',
    activePreset: { ...PRESETS[0] as Preset },
  })

  const addPlayerToRoom = (player: Player) => {
    roomPlayers.value.push(player);
  }

  const changeRoomState = () => {
    if (roomState.currentState === 'voting') {
      roomState.currentState = 'voted';
      return;
    }

    if (roomState.currentState === 'voted') {
      roomState.currentState = 'voting';
      return;
    }
  }

  return {
    roomPlayers,
    roomState,
    addPlayerToRoom,
    changeRoomState,
  }
})
