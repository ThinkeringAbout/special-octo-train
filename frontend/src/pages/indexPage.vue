<script setup lang="ts">
import Button from '@/components/ui/button/Button.vue';
import { Input } from '@/components/ui/input'
import {
  Select,
  SelectContent,
  SelectGroup,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select'
import PokerCard from '@/components/ui/poker-card/PokerCard.vue';
import { ref, type Ref, onMounted, computed } from 'vue';
import { type Preset } from '@/composables/usePresets';
import { usePresets } from '@/composables/usePresets';
import { PresetCreateModal } from '@/components/presetCreateModal';
import { createRoom } from '@/lib/backend';
import { getErrorMessage } from '@/lib/errors';
import { useRoute, useRouter } from 'vue-router';

const roomName: Ref<string> = ref('');
const { allPresets } = usePresets();
const router = useRouter();
const route = useRoute();

const selectedPresetId = ref('');
const isCreating = ref(false);
const errorMessage = ref<string | null>(null);

const chosenPreset = computed<Preset | undefined>(() => {
  return allPresets.value.find((preset) => preset.id === selectedPresetId.value) ?? allPresets.value[0];
});

const previewCards = computed(() => chosenPreset.value?.value.slice(0, 9) ?? []);

const routeError = computed(() => {
  const code = route.query.error;
  return typeof code === 'string' && code ? getErrorMessage(code) : null;
});

onMounted(() => {
  selectedPresetId.value = allPresets.value[0]?.id ?? '';
});

const create = async () => {
  const displayName = roomName.value.trim();
  if (displayName.length < 1 || displayName.length > 64) {
    errorMessage.value = 'Название комнаты должно содержать от 1 до 64 символов';
    return;
  }

  if (!chosenPreset.value) {
    errorMessage.value = 'Выберите пресет';
    return;
  }

  isCreating.value = true;
  errorMessage.value = null;

  try {
    const room = await createRoom({
      display_name: displayName,
      preset: [...chosenPreset.value.value],
    });
    await router.push(room.invite_url);
  } catch (error) {
    errorMessage.value = getErrorMessage(error, 'Не удалось создать комнату');
  } finally {
    isCreating.value = false;
  }
};
</script>

<template>
  <section class="w-full max-w-6xl py-4 sm:py-8">
    <div class="grid items-center gap-10 lg:grid-cols-[minmax(0,1.05fr)_minmax(0,0.95fr)] lg:gap-16">
      <div class="min-w-0 space-y-7">
        <div class="inline-flex items-center gap-2 rounded-full border border-primary/15 bg-primary/10 px-3 py-1.5 text-xs font-medium uppercase tracking-[0.16em] text-primary">
          <span class="size-1.5 rounded-full bg-primary" />
          Planning poker
        </div>

        <div class="space-y-4">
          <h1 class="font-display text-4xl leading-[1.08] sm:text-5xl lg:text-6xl">
            Соберите команду
            <span class="text-primary">за одним столом</span>
          </h1>
          <p class="max-w-xl text-base leading-relaxed text-muted-foreground sm:text-lg">
            Оценивайте задачи картами, не раскрывая голоса раньше времени.
            Без регистрации — только ссылка на комнату.
          </p>
        </div>

        <div class="flex flex-wrap gap-2 text-xs font-medium text-muted-foreground">
          <span class="rounded-full border border-border/70 bg-card/60 px-3 py-1.5">До 8 игроков</span>
          <span class="rounded-full border border-border/70 bg-card/60 px-3 py-1.5">Без регистрации</span>
          <span class="rounded-full border border-border/70 bg-card/60 px-3 py-1.5">Свои пресеты</span>
        </div>
      </div>

      <div class="relative min-w-0">
        <div class="absolute -inset-2 z-0 rounded-[2.25rem] bg-gradient-to-br from-primary/10 via-transparent to-chart-3/20 blur-2xl" />

        <div class="relative z-10 w-full min-w-0 rounded-[2rem] border border-border/80 bg-card/85 p-6 shadow-[0_32px_80px_-42px_rgba(70,35,20,0.5)] backdrop-blur-xl sm:p-8">
          <div class="mb-6 flex items-start justify-between gap-4">
            <div>
              <h2 class="font-display text-xl sm:text-2xl">Новая комната</h2>
              <p class="mt-1.5 text-sm text-muted-foreground">
                Название и колода — всё, что нужно для старта.
              </p>
            </div>
            <span class="grid size-11 shrink-0 place-items-center rounded-2xl bg-accent text-xl text-accent-foreground shadow-sm">
              ♠
            </span>
          </div>

          <form class="space-y-5" @submit.prevent="create">
            <label class="block space-y-2">
              <span class="text-sm font-medium">Название комнаты</span>
              <Input v-model="roomName" placeholder="Например, «Спринт 42»" />
            </label>

            <div class="space-y-2">
              <span class="text-sm font-medium">Система голосования</span>
              <div class="flex flex-col gap-2 sm:flex-row">
                <Select v-model="selectedPresetId">
                  <SelectTrigger class="w-full min-w-0 flex-1 overflow-hidden *:data-[slot=select-value]:min-w-0 *:data-[slot=select-value]:overflow-hidden *:data-[slot=select-value]:text-ellipsis">
                    <SelectValue placeholder="Система голосования" />
                  </SelectTrigger>
                  <SelectContent>
                    <SelectGroup>
                      <SelectItem v-for="preset in allPresets" :key="preset.id" :value="preset.id">
                        {{ preset.name }}
                      </SelectItem>
                    </SelectGroup>
                  </SelectContent>
                </Select>
                <PresetCreateModal />
              </div>
            </div>

            <div v-if="chosenPreset" class="rounded-2xl border border-border/60 bg-background/40 p-4">
              <p class="mb-3 text-[10px] font-medium uppercase tracking-[0.16em] text-muted-foreground">
                Превью карт
              </p>
              <div class="flex flex-wrap gap-2">
                <PokerCard
                  v-for="(card, index) in previewCards"
                  :key="`${card}-${index}`"
                  :value="card"
                  size="sm"
                  class="pointer-events-none"
                />
              </div>
            </div>

            <p
              v-if="errorMessage || routeError"
              class="rounded-xl border border-destructive/20 bg-destructive/10 px-3.5 py-2.5 text-sm text-destructive"
            >
              {{ errorMessage || routeError }}
            </p>

            <Button type="submit" size="lg" class="w-full" :disabled="isCreating">
              <span v-if="isCreating">Создание...</span>
              <span v-else>Создать комнату</span>
            </Button>
          </form>
        </div>
      </div>
    </div>
  </section>
</template>
