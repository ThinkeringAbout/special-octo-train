<script setup lang="ts">
import { PokerCard } from "@/components/ui/poker-card";

defineProps<{
  value?: string | number | null; // ← добавляем number | null
  playerName: string;
  isRevealed?: boolean;
  hasVoted?: boolean;
}>();
</script>

<template>
  <div class="flex flex-col gap-2">
    <PokerCard :value="value" />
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
