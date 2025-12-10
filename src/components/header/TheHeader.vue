<script setup lang="ts">
import { Button } from '@/components/ui/button';
import ModeToggle from '@/components/ModeToggle.vue';
</script>

<template>
  <div class="h-20 flex border-b-2 border-slate-200">
    <div class="flex gap-4">
      <Button variant="outline">Создать комнату</Button>
      <ModeToggle />
    </div>
  </div>
</template>