<script setup lang="ts">
import { computed } from 'vue';

const props = withDefaults(
  defineProps<{
    value?: string | number | null;
    isActive?: boolean;
    size?: 'sm' | 'md' | 'lg';
    variant?: 'hand' | 'hidden' | 'revealed';
  }>(),
  {
    size: 'md',
    variant: 'hand',
  },
);

const sizeClass = computed(() => {
  if (props.size === 'sm') return 'h-16 w-11 text-base';
  if (props.size === 'lg') return 'h-28 w-20 text-3xl';
  return 'h-24 w-16 text-2xl';
});

const variantClass = computed(() => {
  if (props.variant === 'hidden') {
    return 'border-primary/25 bg-gradient-to-br from-primary to-primary/80 text-primary-foreground shadow-[0_12px_28px_-16px_rgba(83,49,35,0.6)]';
  }

  if (props.variant === 'revealed') {
    return 'border-primary/35 bg-card text-foreground shadow-[0_12px_28px_-16px_rgba(83,49,35,0.6)]';
  }

  return 'border-border/80 bg-card text-foreground shadow-[0_10px_24px_-14px_rgba(83,49,35,0.55)]';
});
</script>

<template>
  <div
    class="poker-card relative flex shrink-0 select-none items-center justify-center overflow-hidden rounded-2xl border-2 transition-all duration-200"
    :class="[sizeClass, variantClass, isActive ? 'border-primary bg-primary text-primary-foreground shadow-[0_18px_36px_-16px_rgba(182,95,63,0.7)] ring-4 ring-primary/20' : '']"
  >
    <template v-if="variant === 'hidden'">
      <span class="absolute inset-1.5 rounded-xl border border-current/20" aria-hidden="true" />
      <span class="absolute inset-0 bg-[radial-gradient(circle_at_30%_20%,rgba(255,255,255,0.18),transparent_42%)]" aria-hidden="true" />
      <span class="relative font-display text-base opacity-80" aria-hidden="true">♠</span>
    </template>
    <span v-else class="font-display font-semibold leading-none tabular-nums">
      {{ value }}
    </span>
  </div>
</template>
