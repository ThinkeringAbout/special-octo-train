<script setup lang="ts">
import { RouterView } from 'vue-router';
import { TheHeader } from '@/components/header'
</script>

<template>
  <div class="relative min-h-screen overflow-x-hidden">
    <div class="pointer-events-none fixed inset-0 z-0 overflow-hidden" aria-hidden="true">
      <div class="absolute -left-28 -top-32 h-[28rem] w-[28rem] rounded-full bg-accent/30 blur-3xl dark:bg-primary/10" />
      <div class="absolute right-[-10rem] top-1/4 h-[32rem] w-[32rem] rounded-full bg-primary/10 blur-3xl dark:bg-primary/10" />
      <div class="absolute bottom-[-12rem] left-1/3 h-[26rem] w-[26rem] rounded-full bg-chart-3/15 blur-3xl" />
    </div>

    <TheHeader />
    <main class="main relative z-10 flex items-center justify-center px-4 py-6 sm:px-6 sm:py-8">
      <RouterView />
    </main>
  </div>
</template>

<style>
  .main {
    min-height: calc(100vh - var(--header-height));
  }
</style>
