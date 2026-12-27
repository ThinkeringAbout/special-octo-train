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
  <div class="w-160 max-w-[calc(100vw-2rem)] mx-auto flex flex-col gap-4 border-2 border-border p-8 rounded-xl">
    <Input v-model="roomName" placeholder="Название комнаты" @keyup.enter="create" />
    <div class="flex gap-4">
      <Select v-model="selectedPresetId">
        <SelectTrigger class="w-3/4 overflow-hidden">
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
    <p v-if="errorMessage || routeError" class="text-sm text-destructive">
      {{ errorMessage || routeError }}
    </p>
    <Button @click="create" variant="outline" size="lg" :disabled="isCreating">
      <span v-if="isCreating">Создание...</span>
      <span v-else>Создать комнату</span>
    </Button>
  </div>
</template>
