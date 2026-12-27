<script setup lang="ts">
  import { onMounted, ref } from 'vue';
  import { Dialog, DialogContent, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog'
  import Button from '@/components/ui/button/Button.vue';
  import Input from '@/components/ui/input/Input.vue';
  import { useUserStore } from '@/state/useUserStore';

  const isOpen = ref(false);
  const playerName = ref('');
  const errorMessage = ref<string | null>(null);
  const userStore = useUserStore();

  onMounted(() => {
    if (!userStore.hasUser()) {
      isOpen.value = true;
    }
  });

  const save = () => {
    const trimmed = playerName.value.trim();
    if (trimmed.length < 1 || trimmed.length > 32) {
      errorMessage.value = 'Имя должно содержать от 1 до 32 символов';
      return;
    }

    try {
      userStore.setName(trimmed);
      errorMessage.value = null;
      isOpen.value = false;
    } catch (error) {
      errorMessage.value = error instanceof Error ? error.message : 'Не удалось сохранить имя';
    }
  };
</script>

<template>
  <Dialog :open="isOpen">
    <DialogContent class="sm:max-w-[400px]">
      <DialogHeader>
        <DialogTitle>Введите ваше имя</DialogTitle>
      </DialogHeader>
      <div class="py-4 grid gap-2">
        <Input
          v-model="playerName"
          placeholder="Имя игрока"
          @keyup.enter="save"
          autofocus
        />
        <p v-if="errorMessage" class="text-sm text-destructive">{{ errorMessage }}</p>
      </div>
      <DialogFooter>
        <Button
          @click="save"
          :disabled="!playerName.trim()"
        >
          Сохранить
        </Button>
      </DialogFooter>
    </DialogContent>
  </Dialog>
</template>
