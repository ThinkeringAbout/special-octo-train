import { ref } from "vue";
import { defineStore } from "pinia";

const PLAYER_NAME_KEY = 'poker_player_name';

export const useUserStore = defineStore('user', () => {
  const name = ref<string | null>(localStorage.getItem(PLAYER_NAME_KEY));

  const setName = (playerName: string) => {
    const trimmedName = playerName.trim();
    if (trimmedName.length < 1 || trimmedName.length > 32) {
      throw new Error("Имя должно содержать от 1 до 32 символов");
    }

    name.value = trimmedName;
    localStorage.setItem(PLAYER_NAME_KEY, trimmedName);
  };

  const clearUser = () => {
    name.value = null;
    localStorage.removeItem(PLAYER_NAME_KEY);
  };

  const hasUser = () => !!name.value;

  return {
    name,
    setName,
    clearUser,
    hasUser,
  };
});
