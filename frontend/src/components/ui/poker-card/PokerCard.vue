<script setup lang="ts">

defineProps<{
  value?: string | number | null;
  isActive?: boolean;
  hasVoted?: boolean;
}>();
</script>

<template>
  <div 
    class="poker-card bg-primary h-25 w-16 border-border border-2 rounded-lg flex items-center justify-center shrink-0 transition-all text-accent cursor-pointer"
    :class="{
      'transform -translate-y-2.5 bg-secondary text-accent-foreground': isActive,
      'has-voted': hasVoted,
    }"
  >
    <p class="text-2xl">
      {{ value }}
    </p>
  </div>
</template>

<style>
  .has-voted {
    border: 2px solid red;
  }
</style>