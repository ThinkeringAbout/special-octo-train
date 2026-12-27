<script setup lang="ts">
import { PokerCard } from "@/components/ui/poker-card";
import { computed } from "vue";

const props = withDefaults(
  defineProps<{
    value?: string | null;
    playerName: string;
    isRevealed?: boolean;
    hasVoted?: boolean;
    online?: boolean;
  }>(),
  {
    online: true,
  },
);

const showPlayerVote = computed(() => {
  return props.isRevealed === true;
});
</script>

<template>
  <div class="flex flex-col gap-2 items-center" :class="{ 'opacity-50': !online }">
    <div class="relative">
      <PokerCard :value="showPlayerVote ? value : ''" />
      <span
        v-if="hasVoted && !showPlayerVote"
        class="absolute -right-1 -top-1 h-3 w-3 rounded-full bg-green-500"
      />
    </div>
    <p
      v-if="playerName"
      class="text-xl text-center flex items-center gap-1"
      :class="{
        'text-chart-2': hasVoted,
      }"
    >
      <span>{{ playerName }}</span>
      <span v-if="!online" class="text-xs text-muted-foreground">offline</span>
    </p>
  </div>
</template>
