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
    <DialogContent class="sm:max-w-[800px]">
      <DialogHeader>
        <DialogTitle>Новый пресет</DialogTitle>
        <DialogDescription>
          От 2 до 20 значений через запятую, каждое до 8 символов
        </DialogDescription>
      </DialogHeader>
      <div class="grid gap-4">
        <Input required v-model="customPresetName" placeholder="Название пресета" />
        <Input required v-model="customPresetModel" placeholder="1,2,3,4,5..." />
        <p v-if="presetError" class="text-sm text-destructive">{{ presetError }}</p>
        <p class="text-xl">Превью карточек</p>
        <div class="overflow-auto">
          <div v-if="customPresetValue && customPresetValue.value.length" class="flex gap-2 pb-4">
            <template v-for="card in customPresetValue.value" :key="card">
              <PokerCard :value="card" />
            </template>
          </div>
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
