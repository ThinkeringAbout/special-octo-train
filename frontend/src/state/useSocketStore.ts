/* eslint-disable @typescript-eslint/no-explicit-any */
import { defineStore } from "pinia";
import { ref } from "vue";
import { Socket } from 'phoenix';
import { useRoomStore, type RoomState } from "@/state/useRoomStore";
import { useRouter } from "vue-router";

export const useSocketStore = defineStore('socket', () => {
  const socket = ref<any>(null);
  const channel = ref<any>(null);
  const isConnected = ref(false);
  const router = useRouter();
  
  const roomStore = useRoomStore();

  // Инициализация WebSocket
  const initializeSocket = () => {
    if (socket.value) return;
    
    socket.value = new Socket('http://localhost:4000/socket');
    socket.value.connect();
    
    // Обработчики глобальных событий сокета
    socket.value.onOpen(() => {
      console.log("WebSocket соединение открыто");
    });
    
    socket.value.onClose(() => {
      console.log("WebSocket соединение закрыто");
      isConnected.value = false;
    });
    
    socket.value.onError((error: any) => {
      router.push('/');
      console.error("WebSocket ошибка:", error);
    });
  };

  // Подключение к комнате
  const joinRoom = async (roomId: string, playerName: string): Promise<any> => {
    initializeSocket();
    
    // Выходим из предыдущей комнаты если есть
    if (channel.value) {
      channel.value.leave();
      channel.value = null;
    }
    
    // Создаем канал с передачей имени игрока
    channel.value = socket.value.channel(`room:${roomId}`, {
      player_name: playerName
    });
    
    // Настраиваем обработчики событий канала
    setupChannelListeners(channel.value);
    
    // Подключаемся и ждем ответа
    return new Promise((resolve, reject) => {
      channel.value.join()
        .receive("ok", () => {
          console.log("Успешно подключились к комнате:", roomId);
          isConnected.value = true;
          resolve(channel.value);
        })
        .receive("error", (error: any) => {
          console.error("Ошибка подключения к комнате:", error);
          channel.value.leave();
          isConnected.value = false;
          reject(error);
        });
    });
  };

  // Настройка обработчиков событий комнаты
  const setupChannelListeners = (ch: any) => {
    // Полное состояние комнаты
    ch.on("room_state", (state: any) => {
      console.log("Получено состояние комнаты:", state);
      roomStore.setRoomState(state);
    });
    
    // Новый игрок присоединился
    ch.on("player_joined", (data: any) => {
      console.log("Новый игрок присоединился:", data);
      roomStore.setRoomState({ ...roomStore.roomState, players: data.state.players } as RoomState);
    });
    
    // Игрок проголосовал
    ch.on("player_voted", (data: any) => {
      console.log("Игрок проголосовал:", data);
      if (data.player_id) {
        roomStore.updatePlayer(data.player_id, { has_voted: data.has_voted });
      }
    });
    
    // Карты раскрыты
    ch.on("cards_revealed", (state: any) => {
      console.log("Карты раскрыты", state);
      roomStore.setRoomState(state);
    });
    
    // Голосование сброшено
    ch.on("voting_reset", (roomState: any) => {
      console.log("📢 Получено обновлённое состояние после reset:", roomState);
      roomStore.resetMyVote();
      roomStore.setRoomState(roomState); // ← ОБНОВЛЯЕМ ВСЁ СОСТОЯНИЕ
    });
    
    // Игрок вышел
    ch.on("player_left", (data: any) => {
      console.log("Игрок вышел:", data);
      if (data.player_id) {
        roomStore.removePlayer(data.player_id);
      }
    });
  };

  // Отправка голоса
  const submitVote = (value: string | number | null): Promise<any> => {
    if (!channel.value) {
      return Promise.reject("Канал не подключен");
    }
    
    return new Promise((resolve, reject) => {
      channel.value.push("submit_vote", { value })
        .receive("ok", resolve)
        .receive("error", reject)
        .receive("timeout", () => reject("Таймаут"));
    });
  };

  // Запрос на раскрытие карт
  const revealCards = (): Promise<any> => {
    if (!channel.value) {
      return Promise.reject("Канал не подключен");
    }
    
    return new Promise((resolve, reject) => {
      channel.value.push("reveal_cards", {})
        .receive("ok", resolve)
        .receive("error", reject);
    });
  };

  // Сброс голосования
  const resetVoting = (): Promise<any> => {
    if (!channel.value) {
      return Promise.reject("Канал не подключен");
    }
    
    return new Promise((resolve, reject) => {
      channel.value.push("reset_voting", {})
        .receive("ok", resolve)
        .receive("error", reject);
    });
  };

  // Выход из комнаты
  const leaveRoom = () => {
    if (channel.value) {
      channel.value.leave();
      channel.value = null;
      isConnected.value = false;
      roomStore.clearRoom();
      console.log("Покинули комнату");
    }
  };

  // Отключение сокета
  const disconnect = () => {
    if (socket.value) {
      socket.value.disconnect();
      socket.value = null;
      channel.value = null;
      isConnected.value = false;
      roomStore.clearRoom();
      console.log("WebSocket отключен");
    }
  };

  return {
    // Refs
    socket,
    channel,
    isConnected,
    
    // Actions
    initializeSocket,
    joinRoom,
    submitVote,
    revealCards,
    resetVoting,
    leaveRoom,
    disconnect,
  };
});