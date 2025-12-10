<script setup lang="ts">
import { RouterView } from 'vue-router';
import { TheHeader } from '@/components/header'
</script>

<template>
  <div class="h-screen bg-background">
    <TheHeader />
    <main>
      <RouterView />
    </main>
  </div>
</template>
