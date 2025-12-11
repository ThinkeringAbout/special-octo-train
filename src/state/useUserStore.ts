import { type Ref, ref, useId } from "vue";
import { defineStore } from "pinia";
import { useRoomStore } from "./useRoomStore";

export type Player = {
  id: string,
  name: string,
  value: string,
}

const NAME_KEY = 'saved-player-name';

export const useUserStore = defineStore('user', () => {
  const { addPlayerToRoom } = useRoomStore();
  const activeUser: Ref<Player | undefined> = ref(undefined)

  const lsUser = localStorage.getItem(NAME_KEY)

  if (lsUser) {
    activeUser.value = JSON.parse(lsUser);
    addPlayerToRoom(JSON.parse(lsUser));
  }

  const setActiveUser = (user: Player) => {
    activeUser.value = user;
    localStorage.setItem(NAME_KEY, JSON.stringify(activeUser.value));
  }

  const createUser = (playerName: string) => {
    const playerToAdd: Player = {
      name: playerName,
      id: useId(),
      value: '',
    }
    
    setActiveUser(playerToAdd);

    return playerToAdd;
  }

  return {
    activeUser,
    setActiveUser,
    createUser,
  }
})
