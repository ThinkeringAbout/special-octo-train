import { defineStore } from "pinia";
import { ref } from "vue";
import { useRoomStore, type RoomState } from "./useRoomStore";
import { useUserStore, type Player } from "./useUserStore";
import { Socket } from 'phoenix';

export const useSocketStore = defineStore('socket', () => {
  const roomStore = useRoomStore();
  const userStore = useUserStore();

  const socket = ref(new Socket('http://localhost:4000/socket'));
  const channel = ref(null);
  socket.value.connect();

  const connectToChannel = (id: string) => {
    if (channel.value) {
      // eslint-disable-next-line @typescript-eslint/no-explicit-any
      (channel.value as any).leave();
    }

    channel.value = socket.value.channel(`room:${id}`);
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    (channel.value as any).join();
  }

  const addPlayerToRoom = (player: Player) => {
    if (!channel.value) {
      return
    }

    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    (channel.value as any).push('add_player', player)
      .receive("ok", (msg: unknown) => console.log('msg: ', msg))
      .receive("error", (errors: unknown) => console.log('errors: ', errors))
      .receive("timeout", () => console.log('network error'))
  }

  return {
    socket,
    channel,
    connectToChannel,
    addPlayerToRoom,
  }
})