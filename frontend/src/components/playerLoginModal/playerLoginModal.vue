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
    <DialogContent class="rounded-2xl border-border/80 bg-card/95 shadow-2xl sm:max-w-[420px]">
      <DialogHeader>
        <DialogTitle class="font-display text-xl">Введите ваше имя</DialogTitle>
        <p class="text-sm text-muted-foreground">
          Так вас увидят другие игроки в комнате.
        </p>
      </DialogHeader>
      <div class="grid gap-2 py-3">
        <Input
          v-model="playerName"
          placeholder="Имя игрока"
          @keyup.enter="save"
          autofocus
        />
        <p
          v-if="errorMessage"
          class="rounded-xl border border-destructive/20 bg-destructive/10 px-3 py-2 text-sm text-destructive"
        >
          {{ errorMessage }}
        </p>
      </div>
      <DialogFooter>
        <Button
          @click="save"
          class="w-full sm:w-auto"
          :disabled="!playerName.trim()"
        >
          Сохранить
        </Button>
      </DialogFooter>
    </DialogContent>
  </Dialog>
</template>
