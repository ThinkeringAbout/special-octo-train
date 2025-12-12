<script setup lang="ts">
defineProps({
  value: {
    type: String,
    default: ''
  },
  isActive: {
    type: Boolean,
    default: false,
  }
})
</script>

<template>
  <div 
    class="poker-card bg-primary h-25 w-16 border-border border-2 rounded-lg flex items-center justify-center shrink-0 transition-all text-accent cursor-pointer"
    :class="{
      'transform -translate-y-2.5 bg-secondary text-accent-foreground': isActive,
    }"
  >
    <p class="text-2xl">
      {{ value }}
    </p>
  </div>
</template>