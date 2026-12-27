<script setup lang="ts">
import { computed } from 'vue';
import { RouterLink } from 'vue-router';
import ModeToggle from '@/components/ModeToggle.vue';
import { useUserStore } from '@/state/useUserStore';
import { storeToRefs } from 'pinia';

const { name } = storeToRefs(useUserStore());
const initial = computed(() => name.value?.trim().charAt(0).toUpperCase() ?? '');
</script>

<template>
  <header class="sticky top-0 z-40 border-b border-border/70 bg-background/75 backdrop-blur-xl">
    <div class="the-header mx-auto flex w-full max-w-6xl items-center justify-between px-4 sm:px-6">
      <RouterLink to="/" class="group flex items-center gap-3">
        <span class="grid size-10 place-items-center rounded-2xl bg-primary font-display text-lg text-primary-foreground shadow-lg shadow-primary/20 transition-transform duration-200 group-hover:-rotate-3 group-hover:scale-105">
          ♠
        </span>
        <span class="flex flex-col leading-none">
          <span class="font-display text-sm font-semibold tracking-tight sm:text-base">Poker Vue</span>
          <span class="mt-1 hidden text-[10px] font-medium uppercase tracking-[0.18em] text-muted-foreground sm:block">
            planning poker
          </span>
        </span>
      </RouterLink>

      <div class="flex items-center gap-2 sm:gap-3">
        <div
          v-if="name"
          class="flex items-center gap-2 rounded-full border border-border/70 bg-card/70 px-2 py-1.5 pr-3 text-sm shadow-sm"
        >
          <span class="grid size-6 place-items-center rounded-full bg-accent text-[11px] font-semibold text-accent-foreground">
            {{ initial }}
          </span>
          <span class="max-w-24 truncate font-medium sm:max-w-36">{{ name }}</span>
        </div>
        <ModeToggle />
      </div>
    </div>
  </header>
</template>

<style scoped>
  .the-header {
    height: var(--header-height);
  }
</style>
