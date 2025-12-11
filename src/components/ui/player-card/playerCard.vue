<script setup lang="ts">
import { PokerCard }from '@/components/ui/poker-card';

defineProps({
  value: {
    type: String,
    default: ''
  },
  playerName: {
    type: String,
    default: ''
  },
})
</script>

<template>
  <div class="flex flex-col gap-2">
    <PokerCard :value="value" />
    <p v-if="playerName" class="text-xl text-center">
      {{ playerName }}
    </p>
  </div>
</template>