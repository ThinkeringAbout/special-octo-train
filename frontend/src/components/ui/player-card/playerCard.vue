<script setup lang="ts">
import { PokerCard } from "@/components/ui/poker-card";

const props = withDefaults(
  defineProps<{
    value?: string | null;
    playerName: string;
    isRevealed?: boolean;
    hasVoted?: boolean;
    online?: boolean;
  }>(),
  {
    online: true,
  },
);
</script>

<template>
  <div class="flex flex-col items-center gap-2 transition-opacity" :class="{ 'opacity-55': !props.online }">
    <div class="relative">
      <PokerCard
        :value="props.value"
        :variant="props.isRevealed ? 'revealed' : 'hidden'"
        size="md"
      />
      <span
        v-if="props.hasVoted && !props.isRevealed"
        class="absolute -right-1.5 -top-1.5 grid size-5 place-items-center rounded-full border-2 border-background bg-success text-[10px] font-bold text-success-foreground shadow-sm"
        aria-label="Голос учтён"
      >
        ✓
      </span>
      <span
        v-if="!props.online"
        class="absolute -bottom-1.5 left-1/2 -translate-x-1/2 whitespace-nowrap rounded-full border border-border/70 bg-card/95 px-2 py-0.5 text-[10px] font-medium text-muted-foreground shadow-sm"
      >
        offline
      </span>
    </div>

    <div class="flex max-w-28 items-center gap-1.5 rounded-full border border-border/70 bg-card/75 px-2.5 py-1 shadow-sm backdrop-blur-sm">
      <span
        class="size-1.5 shrink-0 rounded-full"
        :class="props.online ? 'bg-success' : 'bg-muted-foreground/50'"
        aria-hidden="true"
      />
      <span class="truncate text-xs font-medium sm:text-sm">{{ props.playerName }}</span>
    </div>
  </div>
</template>
