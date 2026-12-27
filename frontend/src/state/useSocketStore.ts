/* eslint-disable @typescript-eslint/no-explicit-any */
import { defineStore } from "pinia";
import { ref } from "vue";
import { Socket } from 'phoenix';
import { SOCKET_URL } from "@/lib/backend";
import { AppError, getErrorCode } from "@/lib/errors";
import {
  clearRoomCredentials,
  loadRoomCredentials,
  saveRoomCredentials,
  type RoomCredentials,
} from "@/lib/session";
import { useRoomStore, type RoomState } from "@/state/useRoomStore";

interface JoinReply {
  player_id: string;
  player_token: string;
  your_vote: string | null;
}

const REQUEST_TIMEOUT_MS = 10_000;

function errorCodeFrom(error: unknown): string {
  if (error instanceof AppError) return error.code;
  return getErrorCode(error);
}

function toAppError(error: unknown): AppError {
  if (error instanceof AppError) return error;

  const code = getErrorCode(error);
  if (code !== 'unknown_error') {
    return new AppError(code);
  }

  return new AppError('network_error');
}

export const useSocketStore = defineStore('socket', () => {
  const socket = ref<any>(null);
  const channel = ref<any>(null);
  const isConnected = ref(false);

  const roomStore = useRoomStore();

  const initializeSocket = () => {
    if (socket.value) return;

    socket.value = new Socket(SOCKET_URL, { params: {} });

    socket.value.onOpen(() => {
      isConnected.value = true;
    });

    socket.value.onClose(() => {
      isConnected.value = false;
    });

    socket.value.onError(() => {
      isConnected.value = false;
    });

    socket.value.connect();
  };

  const leaveChannel = () => {
    if (channel.value) {
      channel.value.leave();
      channel.value = null;
    }
  };

  const setupChannelListeners = (ch: any) => {
    ch.on("room_state", (state: RoomState) => {
      roomStore.setRoomState(state);
    });

    ch.on("player_joined", (data: { player_id: string; name: string; state: RoomState }) => {
      if (data.state) {
        roomStore.setRoomState(data.state);
      }
    });

    ch.on("player_voted", (data: { player_id: string; has_voted: boolean }) => {
      if (data.player_id) {
        roomStore.updatePlayer(data.player_id, { has_voted: data.has_voted });
      }
    });

    ch.on("player_presence", (data: { player_id: string; online: boolean }) => {
      if (data.player_id) {
        roomStore.updatePlayer(data.player_id, { online: data.online });
      }
    });

    ch.on("cards_revealed", (state: RoomState) => {
      roomStore.setRoomState(state);
    });

    ch.on("voting_reset", (state: RoomState) => {
      roomStore.resetMyVote();
      roomStore.setRoomState(state);
      roomStore.setMyVote(null);
    });

    ch.on("player_left", (data: { player_id: string }) => {
      if (data.player_id) {
        roomStore.removePlayer(data.player_id);
      }
    });
  };

  const joinWithCredentials = (
    roomId: string,
    playerName: string,
    credentials: RoomCredentials | null,
  ): Promise<JoinReply> => {
    return new Promise((resolve, reject) => {
      if (!socket.value) {
        initializeSocket();
      }

      const params: Record<string, string> = { player_name: playerName };
      if (credentials) {
        params.player_id = credentials.player_id;
        params.player_token = credentials.player_token;
      }

      const nextChannel = socket.value.channel(`room:${roomId}`, params);
      channel.value = nextChannel;
      setupChannelListeners(nextChannel);

      let settled = false;
      const timer = window.setTimeout(() => {
        if (settled) return;
        settled = true;
        nextChannel.leave();
        if (channel.value === nextChannel) {
          channel.value = null;
        }
        reject(new AppError('timeout'));
      }, REQUEST_TIMEOUT_MS);

      const finishError = (error: unknown) => {
        if (settled) return;
        settled = true;
        window.clearTimeout(timer);
        nextChannel.leave();
        if (channel.value === nextChannel) {
          channel.value = null;
        }
        reject(toAppError(error));
      };

      nextChannel
        .join()
        .receive("ok", (reply: JoinReply) => {
          if (settled) return;
          settled = true;
          window.clearTimeout(timer);

          roomStore.setPlayerId(reply.player_id);
          roomStore.setMyVote(reply.your_vote ?? null);
          saveRoomCredentials(roomId, {
            player_id: reply.player_id,
            player_token: reply.player_token,
          });
          isConnected.value = true;
          resolve(reply);
        })
        .receive("error", (error: unknown) => {
          finishError(error);
        })
        .receive("timeout", () => {
          finishError(new AppError('timeout'));
        });
    });
  };

  const joinRoom = async (roomId: string, playerName: string): Promise<JoinReply> => {
    initializeSocket();
    leaveChannel();
    roomStore.clearRoom();

    const credentials = loadRoomCredentials(roomId);

    try {
      return await joinWithCredentials(roomId, playerName, credentials);
    } catch (error) {
      const code = errorCodeFrom(error);

      if (credentials && (code === 'invalid_token' || code === 'player_not_found')) {
        clearRoomCredentials(roomId);
        return joinWithCredentials(roomId, playerName, null);
      }

      throw error;
    }
  };

  const pushWithTimeout = (event: string, payload: Record<string, unknown>): Promise<any> => {
    const currentChannel = channel.value;
    if (!currentChannel) {
      return Promise.reject(new AppError('not_connected'));
    }

    return new Promise((resolve, reject) => {
      let settled = false;
      const timer = window.setTimeout(() => {
        if (settled) return;
        settled = true;
        reject(new AppError('timeout'));
      }, REQUEST_TIMEOUT_MS);

      const finishOk = (reply: unknown) => {
        if (settled) return;
        settled = true;
        window.clearTimeout(timer);
        resolve(reply);
      };

      const finishError = (error: unknown) => {
        if (settled) return;
        settled = true;
        window.clearTimeout(timer);
        reject(toAppError(error));
      };

      currentChannel
        .push(event, payload)
        .receive("ok", finishOk)
        .receive("error", finishError)
        .receive("timeout", () => finishError(new AppError('timeout')));
    });
  };

  const submitVote = async (value: string | null): Promise<void> => {
    const reply = await pushWithTimeout("submit_vote", { value });
    roomStore.setMyVote(reply?.your_vote ?? null);
  };

  const revealCards = async (): Promise<void> => {
    await pushWithTimeout("reveal_cards", {});
  };

  const resetVoting = async (): Promise<void> => {
    await pushWithTimeout("reset_voting", {});
  };

  const leaveRoom = () => {
    leaveChannel();
    isConnected.value = false;
    roomStore.clearRoom();
  };

  const disconnect = () => {
    leaveChannel();
    if (socket.value) {
      socket.value.disconnect();
      socket.value = null;
    }
    isConnected.value = false;
    roomStore.clearRoom();
  };

  return {
    socket,
    channel,
    isConnected,
    initializeSocket,
    joinRoom,
    submitVote,
    revealCards,
    resetVoting,
    leaveRoom,
    disconnect,
  };
});
