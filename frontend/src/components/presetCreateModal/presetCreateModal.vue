<script setup lang="ts">
import { computed, ref, type ComputedRef, type Ref } from 'vue';
import {
  Dialog,
  DialogClose,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from '@/components/ui/dialog'
import {
  normalizePresetInput,
  usePresets,
  validatePresetValues,
  type Preset,
} from '@/composables/usePresets';
import PokerCard from '@/components/ui/poker-card/PokerCard.vue';
import Button from '@/components/ui/button/Button.vue';
import Input from '@/components/ui/input/Input.vue';

const { savePreset } = usePresets();

const isOpen = ref(false);
const draftId = ref('');
const customPresetModel: Ref<string> = ref('');
const customPresetName: Ref<string> = ref('');

const customPresetValue: ComputedRef<Preset | null> = computed(() => {
  const values = normalizePresetInput(customPresetModel.value);
  if (!values.length) {
    return null;
  }

  return {
    name: customPresetName.value.trim() || values.join(', '),
    id: draftId.value || 'preview',
    value: values,
  };
});

const presetError = computed(() => {
  if (!customPresetModel.value.trim()) {
    return null;
  }

  return validatePresetValues(customPresetValue.value?.value ?? []);
});

const open = () => {
  draftId.value = crypto.randomUUID();
  isOpen.value = true;
};

const save = () => {
  const preset = customPresetValue.value;
  if (!preset) return;

  const error = validatePresetValues(preset.value);
  if (error) return;

  savePreset(preset);
  isOpen.value = false;
  customPresetModel.value = '';
  customPresetName.value = '';
  draftId.value = '';
};

const onOpenChange = (state: boolean) => {
  isOpen.value = state;
  if (state && !draftId.value) {
    draftId.value = crypto.randomUUID();
  }
};
</script>

<template>
  <Dialog :open="isOpen" @update:open="onOpenChange">
    <DialogTrigger class="grow shrink-0" as-child>
      <Button @click="open" variant="outline">
        Создать свой пресет
      </Button>
    </DialogTrigger>
    <DialogContent class="rounded-2xl border-border/80 bg-card/95 shadow-2xl sm:max-w-[760px]">
      <DialogHeader>
        <DialogTitle class="font-display text-xl">Новый пресет</DialogTitle>
        <DialogDescription>
          От 2 до 20 значений через запятую, каждое до 8 символов
        </DialogDescription>
      </DialogHeader>
      <div class="grid gap-4">
        <label class="grid gap-2">
          <span class="text-sm font-medium">Название</span>
          <Input required v-model="customPresetName" placeholder="Например, «Моя колода»" />
        </label>
        <label class="grid gap-2">
          <span class="text-sm font-medium">Значения карт</span>
          <Input required v-model="customPresetModel" placeholder="1, 2, 3, 5, 8, 13" />
        </label>
        <p
          v-if="presetError"
          class="rounded-xl border border-destructive/20 bg-destructive/10 px-3 py-2 text-sm text-destructive"
        >
          {{ presetError }}
        </p>
        <div class="rounded-2xl border border-border/60 bg-background/40 p-4">
          <p class="mb-3 text-[10px] font-medium uppercase tracking-[0.16em] text-muted-foreground">
            Превью карточек
          </p>
          <div v-if="customPresetValue && customPresetValue.value.length" class="flex flex-wrap gap-2">
            <template v-for="card in customPresetValue.value" :key="card">
              <PokerCard :value="card" size="sm" class="pointer-events-none" />
            </template>
          </div>
          <p v-else class="text-sm text-muted-foreground">
            Введите значения, чтобы увидеть карты.
          </p>
        </div>
      </div>
      <DialogFooter>
        <DialogClose as-child>
          <Button variant="outline">
            Отмена
          </Button>
        </DialogClose>
        <Button @click="save" type="button" :disabled="!customPresetValue || !!presetError">
          Сохранить
        </Button>
      </DialogFooter>
    </DialogContent>
  </Dialog>
</template>
