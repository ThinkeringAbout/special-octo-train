<script setup lang="ts">
import ModeToggle from '@/components/ModeToggle.vue';
import { useUserStore } from '@/state/useUserStore';
import { storeToRefs } from 'pinia';

const { name } = storeToRefs(useUserStore());
</script>

<template>
  <div class="the-header flex border-b-2 border-border w-full px-10">
    <div class="flex gap-4 items-center ml-auto">
      <div class="flex gap-2 max-w-48">
        <p v-if="name" class="text-xl font-bold truncate">{{ name }}</p>
      </div>
      <ModeToggle />
    </div>
  </div>
</template>

<style scoped>
  .the-header {
    height: var(--header-height);
  }
</style>