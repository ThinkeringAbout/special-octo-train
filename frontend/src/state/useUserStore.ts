import { ref } from "vue";
import { defineStore } from "pinia";

// Ключи для localStorage
const PLAYER_ID_KEY = 'poker_player_id';
const PLAYER_NAME_KEY = 'poker_player_name';

export const useUserStore = defineStore('user', () => {
  const id = ref<string | null>(localStorage.getItem(PLAYER_ID_KEY));
  const name = ref<string | null>(localStorage.getItem(PLAYER_NAME_KEY));

  const setUser = (playerId: string, playerName: string) => {
    id.value = playerId;
    name.value = playerName;
    
    localStorage.setItem(PLAYER_ID_KEY, playerId);
    localStorage.setItem(PLAYER_NAME_KEY, playerName);
  };

  const createUser = (playerName: string): string => {
    const trimmedName = playerName.trim();
    if (!trimmedName) {
      throw new Error("Имя не может быть пустым");
    }
    
    const playerId = `player_${Date.now()}`;
    
    setUser(playerId, trimmedName);
    return playerId;
  };

  const clearUser = () => {
    id.value = null;
    name.value = null;
    localStorage.removeItem(PLAYER_ID_KEY);
    localStorage.removeItem(PLAYER_NAME_KEY);
  };

  // Простая проверка
  const hasUser = () => !!id.value && !!name.value;

  return {
    // STATE
    id,
    name,
    
    // ACTIONS
    setUser,
    createUser,
    clearUser,
    hasUser,
  };
});