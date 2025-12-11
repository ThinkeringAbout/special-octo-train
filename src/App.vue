<script setup lang="ts">
import { RouterView } from 'vue-router';
import { TheHeader } from '@/components/header'
</script>

<template>
  <div class="h-screen bg-background">
    <TheHeader />
    <main class="main flex items-center content-center">
      <RouterView />
    </main>
  </div>
</template>


<style>
  .main {
    min-height: var(--main-height);
  }
</style>