<script setup lang="ts">
import { Button } from '@/components/ui/button';
import { PlayerCard }from '@/components/ui/player-card';
import { PokerCard } from '@/components/ui/poker-card';
import { PlayerLoginModal } from '@/components/playerLoginModal';
import { computed, ref, type Ref } from 'vue';
import { useRoomStore } from '@/state/useRoomStore';
import { useSocketStore } from '@/state/useSocketStore';
import { useUserStore } from '@/state/useUserStore';
import { storeToRefs } from 'pinia';
import { useRoute } from 'vue-router';

const roomStore = useRoomStore();
const socketStore = useSocketStore();
const { params } = useRoute();
const { roomPlayers, roomState } = storeToRefs(roomStore);
const { setActiveUserCardValue } = useUserStore();
const chosenCardIndex: Ref<number | undefined> = ref(undefined);

socketStore.connectToChannel(params.id as string);

const slotPositions: Record<number, string> = {
  0: 'col-start-3 row-start-5',
  1: 'col-start-3 row-start-1',
  2: 'col-start-1 row-start-3',
  3: 'col-start-5 row-start-3',
  4: 'col-start-2 row-start-1',
  5: 'col-start-2 row-start-5',
  6: 'col-start-4 row-start-1',
  7: 'col-start-4 row-start-5',
}

const getPositionByIndex = (index: number) => {
  return slotPositions[index]
}

const choseCardByIndex = (index: number, value: string) => {
  if (index === chosenCardIndex.value) {
    chosenCardIndex.value = undefined;
    setActiveUserCardValue('')
  } else {
    chosenCardIndex.value = index;
    setActiveUserCardValue(value);
  }
}

const revealClick = () => {
  // changeRoomState();
}

const buttonText = computed(() => {
  if (!roomState.value.currentState) {
    return 'Показать'
  }

  return {
    'voting': 'Показать',
    'voted': 'Голосовать'
  }[roomState.value.currentState]
})
</script>

<template>
  <div
    class="grid mx-auto w-[800px] h-[624px]
            grid-cols-[100px_1fr_1fr_1fr_100px]
            grid-rows-[100px_1fr_1fr_1fr_100px]
            gap-2 relative"
  >
    <template v-for="(player, index) in roomPlayers" :key="`${index}-${player.name}`">
      <div class="slot" :class="getPositionByIndex(index)">
        <PlayerCard :value="player.value" :player-name="player.name" />
      </div>
    </template>

    <div class="col-start-2 col-end-5 row-start-2 row-end-5 rounded-2xl p-8">
      <div class="bg-foreground flex gap-4 border-2 border-border p-8 rounded-xl items-center justify-center h-full">
        <Button @click="revealClick" size="lg">{{ buttonText }}</Button>
      </div>
    </div>
  </div>
  <div v-if="roomState.activePreset" class="flex gap-2 absolute bottom-8 w-full items-center justify-center">
    <PokerCard 
      v-for="(card, index) in roomState.activePreset.value"
      :value="card"
      :key="index"
      :is-active="index === chosenCardIndex"
      @click="choseCardByIndex(index, card)"
    />
  </div>
  <PlayerLoginModal />
</template>
  
<style>
  .slot {
    @apply flex items-center justify-center;
  }
</style>
  