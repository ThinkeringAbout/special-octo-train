<script setup lang="ts">
import { PokerCard } from "@/components/ui/poker-card";
import { useRoomStore } from "@/state/useRoomStore";
import { storeToRefs } from "pinia";
import { computed } from "vue";

const { roomState } = storeToRefs(useRoomStore());

defineProps<{
  value?: string | number | null; // ← добавляем number | null
  playerName: string;
  isRevealed?: boolean;
  hasVoted?: boolean;
}>();

const showPlayerVote = computed(() => {
  return roomState.value?.state === 'revealed'
})
</script>

<template>
  <div class="flex flex-col gap-2 items-center">
    <PokerCard :value="showPlayerVote ? value : ''" />
    <p
      v-if="playerName"
      class="text-xl text-center flex items-center"
      :class="{
        'text-chart-2': hasVoted,
      }"
    >
      {{ playerName }}
    </p>
  </div>
</template>
