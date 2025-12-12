import { type Ref, ref, useId } from "vue";
import { defineStore } from "pinia";
import { useSocketStore } from "./useSocketStore";

export type Player = {
  id: string,
  name: string,
  value: string,
  socketId?: string,
}

const NAME_KEY = 'saved-player-name';

export const useUserStore = defineStore('user', () => {
  const { addPlayerToRoom } = useSocketStore();
  const activeUser: Ref<Player | undefined> = ref(undefined)
  const activeUserCardValue = ref('');

  const lsUser = localStorage.getItem(NAME_KEY)

  if (lsUser) {
    activeUser.value = JSON.parse(lsUser);
    addPlayerToRoom(JSON.parse(lsUser))
  }

  const setActiveUser = (user: Player) => {
    activeUser.value = user;
    localStorage.setItem(NAME_KEY, JSON.stringify(activeUser.value));
  }

  const setActiveUserCardValue = (value: string) => {
    activeUserCardValue.value = value;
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
    activeUserCardValue,
    setActiveUser,
    setActiveUserCardValue,
    createUser,
  }
})
