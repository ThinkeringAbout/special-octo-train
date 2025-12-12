import { defineStore } from "pinia";
import { io } from "socket.io-client";
import { ref } from "vue";
import { useRoomStore, type RoomState } from "./useRoomStore";
import { useUserStore, type Player } from "./useUserStore";

export const useSocketStore = defineStore('socket', () => {
  const roomStore = useRoomStore();
  const userStore = useUserStore();

  const socket = ref(io('http://localhost:3000', {
    withCredentials: true,
    transports: ['websocket', 'polling']
  }))

  socket.value.on('new_player_connected', (player: Player) => {
    roomStore.addPlayerToRoom(player);
  })

  socket.value.on('player_disconnected', (player: Player) => {
    roomStore.removePlayerFromRoom(player);
  })

  socket.value.on('active_connected_players', (activePlayers: Player[]) => {
    if (!activePlayers || !activePlayers.length) {
      return;
    }

    roomStore.initPlayers(activePlayers);
  })

  socket.value.on('active_room_state', (roomState: RoomState) => {
    if (!roomState) {
      return;
    }

    roomStore.initState(roomState);
  })

  socket.value.on('change_room_current_state', (roomCurrentState: RoomState['currentState']) => {
    if (!roomCurrentState) {
      return;
    }

    roomStore.changeState('currentState', roomCurrentState);
  })

  socket.value.on('on_voted_state', () => {
    socket.value.emit('player_voted_value', userStore.activeUserCardValue);
  })

  socket.value.on('on_voting_state', () => {
    socket.value.emit('player_voting_value', userStore.activeUserCardValue);
  })

  socket.value.on('change_player_voted_value', ({ id, value }: { id: string; value: string }) => {
    roomStore.setPlayerValue({id, value});
  })

  socket.value.on('active_player_value', ({ id, value }: { id: string; value: string }) => {
    roomStore.setPlayerValue({id, value});
  })

  const addPlayerToRoom = (player: Player) => {
    socket.value.emit('player_connected', player);
  }

  const changeRoomState = () => {
    socket.value.emit('change_room_state');
  }

  const emitVotedState = () => {
    socket.value.emit('on_voted_state');
  }

  const emitVotingState = () => {
    socket.value.emit('on_voting_state');
  }

  return {
    socket,
    addPlayerToRoom,
    changeRoomState,
    emitVotedState,
    emitVotingState,
  }
})