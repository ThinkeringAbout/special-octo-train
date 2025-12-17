<script setup lang="ts">
  import { onMounted, ref } from 'vue';
  import { Dialog, DialogContent, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog'
  import Button from '@/components/ui/button/Button.vue';
  import Input from '@/components/ui/input/Input.vue';
  import { useUserStore } from '@/state/useUserStore';
  
  const isOpen = ref(false);
  const playerName = ref('');
  const userStore = useUserStore();
  
  // Открываем только если пользователя нет
  onMounted(() => {
    if (!userStore.hasUser()) {
      isOpen.value = true;
    }
  });
  
  const save = () => {
    if (!playerName.value.trim()) return;
    
    userStore.createUser(playerName.value.trim());
    isOpen.value = false;
  };
  </script>
  
  <template>
    <Dialog :open="isOpen">
      <DialogContent class="sm:max-w-[400px]">
        <DialogHeader>
          <DialogTitle>Введите ваше имя</DialogTitle>
        </DialogHeader>
        <div class="py-4">
          <Input 
            v-model="playerName" 
            placeholder="Имя игрока"
            @keyup.enter="save"
            autofocus
          />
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