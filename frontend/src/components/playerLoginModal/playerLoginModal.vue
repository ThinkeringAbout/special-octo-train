<script setup lang="ts">
import { onMounted, ref, type Ref } from 'vue';
import {
  Dialog,
  DialogClose,
  DialogContent,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog'
import Button from '@/components/ui/button/Button.vue';
import Input from '@/components/ui/input/Input.vue';
import { useUserStore } from '@/state/useUserStore';
import { storeToRefs } from 'pinia';
import { useSocketStore } from '@/state/useSocketStore';

const isOpen = ref(false);
const playerName: Ref<string> = ref('');
const userStore = useUserStore();
const { activeUser } = storeToRefs(userStore);
const { createUser } = userStore;
// const { addPlayerToRoom } = useSocketStore();

const onOpenChange = (state: boolean) => {
  isOpen.value = state;
}

const save = () => {
  if (!playerName.value) {
    return;
  }

  const createdUser = createUser(playerName.value);
  // addPlayerToRoom(createdUser);

  isOpen.value = false;
}

onMounted(() => {
  if (!activeUser.value) {
    isOpen.value = true
  }
})
</script>

<template>
  <Dialog :open="isOpen" @update:open="onOpenChange">
    <DialogContent class="sm:max-w-[400px]">
      <DialogHeader>
        <DialogTitle>Отображаемое имя</DialogTitle>
      </DialogHeader>
      <div class="grid gap-4">
        <Input required v-model="playerName" placeholder="Свин" />
      </div>
      <DialogFooter>
        <DialogClose as-child>
          <Button variant="outline">
            Отмена
          </Button>
        </DialogClose>
        <Button @click="save()" type="button">
          Сохранить
        </Button>
      </DialogFooter>
    </DialogContent>
  </Dialog>
</template>