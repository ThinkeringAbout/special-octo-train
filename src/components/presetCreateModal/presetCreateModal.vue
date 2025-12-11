<script setup lang="ts">
import { computed, ref, useId, type ComputedRef, type Ref } from 'vue';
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
import { usePresets, type Preset } from '@/composables/usePresets';
import PokerCard from '@/components/ui/poker-card/PokerCard.vue';
import Button from '@/components/ui/button/Button.vue';
import Input from '@/components/ui/input/Input.vue';

const { savePreset } = usePresets();

const isOpen = ref(false);
const customPresetModel: Ref<string> = ref('');
const customPresetName: Ref<string> = ref('');

const customPresetValue: ComputedRef<Preset | null> = computed(() => {
  if (!customPresetModel.value) {
    return null;
  }

  return {
    name: customPresetName.value.length ? customPresetName.value : customPresetModel.value.slice(0, 5).replace(',', ''),
    id: useId(),
    value: customPresetModel.value.split(',').map(v => v && v.slice(0, 3))
  }
})

const save = (preset: Preset | null) => {
  if (!preset) {
    return;
  }

  savePreset(preset);
  isOpen.value = false;

  customPresetModel.value = '';
  customPresetName.value = '';
}

const onOpenChange = (state: boolean) => {
  isOpen.value = state;
}

</script>

<template>
  <Dialog :open="isOpen" @update:open="onOpenChange">
    <DialogTrigger class="grow shrink-0" as-child>
      <Button @click="isOpen = true" variant="outline">
        Создать свой пресет
      </Button>
    </DialogTrigger>
    <DialogContent class="sm:max-w-[800px]">
      <DialogHeader>
        <DialogTitle>Новый пресет</DialogTitle>
        <DialogDescription>
          До 3 символов для карточки через запятую
        </DialogDescription>
      </DialogHeader>
      <div class="grid gap-4">
        <Input required v-model="customPresetName" placeholder="Название пресета" />
        <Input required v-model="customPresetModel" placeholder="1,2,3,4,5..." />
        <p class="text-xl">Превью карточек</p>
        <div class="overflow-auto">
          <div v-if="customPresetValue && customPresetValue.value.length" class="flex gap-2 pb-4">
            <template v-for="card in customPresetValue.value" :key="`${useId()}-${card}`">
              <PokerCard v-if="card" :value="card" />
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
        <Button @click="save(customPresetValue)" type="button">
          Сохранить
        </Button>
      </DialogFooter>
    </DialogContent>
  </Dialog>
</template>