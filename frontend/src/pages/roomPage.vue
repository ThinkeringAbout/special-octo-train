<script setup lang="ts">
  import { Button } from '@/components/ui/button';
  import { PlayerCard } from '@/components/ui/player-card';
  import { PokerCard } from '@/components/ui/poker-card';
  import { PlayerLoginModal } from '@/components/playerLoginModal';
  import { computed, ref, onMounted, onUnmounted, watch } from 'vue';
  import { useRoomStore } from '@/state/useRoomStore';
  import { useSocketStore } from '@/state/useSocketStore';
  import { useUserStore } from '@/state/useUserStore';
  import { storeToRefs } from 'pinia';
  import { useRoute } from 'vue-router';
  import { useRouter } from 'vue-router';
  
  const route = useRoute();
  const router = useRouter();
  const roomId = route.params.id as string;
  
  // Сторы
  const socketStore = useSocketStore();
  const roomStore = useRoomStore();
  const userStore = useUserStore();
  
  // Реактивные значения
  const chosenCardIndex = ref<number | undefined>(undefined);
  const isJoining = ref(false);
  const errorMessage = ref<string | null>(null);
  
  // Получаем состояние из roomStore
  const { 
    players, 
    preset, 
    isVoting, 
    isRevealed,
    myCurrentVote,
    currentRoomId,
  } = storeToRefs(roomStore);
  
  // Позиции для игроков
  const slotPositions: Record<number, string> = {
    0: 'col-start-3 row-start-5',
    1: 'col-start-3 row-start-1',
    2: 'col-start-1 row-start-3',
    3: 'col-start-5 row-start-3',
    4: 'col-start-2 row-start-1',
    5: 'col-start-2 row-start-5',
    6: 'col-start-4 row-start-1',
    7: 'col-start-4 row-start-5',
  };
  
  // Подключение к комнате
  const joinRoom = async () => {
    if (!userStore.name) {
      errorMessage.value = 'Сначала введите имя';
      return;
    }
  
    isJoining.value = true;
    errorMessage.value = null;
  
    try {
      await socketStore.joinRoom(roomId, userStore.name);
      console.log('Успешно подключились к комнате');
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    } catch (error: any) {
      errorMessage.value = `Ошибка подключения: ${error.message || error}`;
      router.push('/')
      console.error('Ошибка подключения:', error);
    } finally {
      isJoining.value = false;
    }
  };
  
  // Выбор карты
  const chooseCard = async (index: number, value: string | number) => {
    if (!isVoting.value) {
      console.log('Голосование не активно');
      return;
    }
  
    // Если уже выбрана эта карта - снимаем выбор
    if (index === chosenCardIndex.value) {
      chosenCardIndex.value = undefined;
      roomStore.setMyVote(null);
      
      // Если нужно отправить на сервер отмену голоса
      await socketStore.submitVote(null);
    } else {
      chosenCardIndex.value = index;
      roomStore.setMyVote(value);
      
      // Отправляем голос на сервер
      try {
        await socketStore.submitVote(value);
        console.log('Голос отправлен:', value);
      } catch (error) {
        console.error('Ошибка отправки голоса:', error);
        // Откатываем локальное состояние
        chosenCardIndex.value = undefined;
        roomStore.setMyVote(null);
      }
    }
  };
  
  // Раскрытие карт
  const revealCards = async () => {
    if (!isVoting.value) return;
    
    try {
      await socketStore.revealCards();
      console.log('Запрошено раскрытие карт');
    } catch (error) {
      console.error('Ошибка раскрытия карт:', error);
    }
  };
  
  // Сброс голосования
  const resetVoting = async () => {
    if (!isRevealed.value) return;
    
    try {
      await socketStore.resetVoting();
      console.log('Запрошен сброс голосования');
    } catch (error) {
      console.error('Ошибка сброса голосования:', error);
    }
  };
  
  // Текст кнопки
  const buttonText = computed(() => {
    if (isVoting.value) return 'Показать карты';
    if (isRevealed.value) return 'Новый раунд';
    return 'Ожидание...';
  });
  
  // Действие кнопки
  const handleMainButtonClick = () => {
    if (isVoting.value) {
      revealCards();
    } else if (isRevealed.value) {
      resetVoting();
    }
  };
  
  // Синхронизация выбранной карты с состоянием
  watch(myCurrentVote, (newVote) => {
    if (newVote === null) {
      chosenCardIndex.value = undefined;
      return;
    }
    
    // Находим индекс карты по значению
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    const index = preset.value.findIndex((card: any) => card === newVote);
    if (index !== -1) {
      chosenCardIndex.value = index;
    }
  });
  
  // Автоподключение при создании пользователя
  watch(() => userStore.name, (newName) => {
    if (newName && !currentRoomId.value && !isJoining.value) {
      joinRoom();
    }
  });
  
  // При монтировании
  onMounted(() => {
    // Если пользователь уже создан, подключаемся
    if (userStore.name && !currentRoomId.value) {
      joinRoom();
    }
  });
  
  // При размонтировании
  onUnmounted(() => {
    if (currentRoomId.value) {
      socketStore.leaveRoom();
    }
  });
  
  // Позиция для игрока
  const getPositionByIndex = (index: number) => {
    return slotPositions[index] || '';
  };
  </script>
  
  <template>
    <div class="bg-background p-4">
      <!-- Заголовок и статус -->
      <div class="mx-auto mb-6">
        <h1 class="text-2xl font-bold mb-2">
          Комната: {{ roomStore.roomDisplayName }}
          <span v-if="currentRoomId" class="text-green-600 text-sm">(подключено)</span>
          <span v-else class="text-yellow-600 text-sm">(не подключено)</span>
        </h1>
        
        <div class="flex gap-4 items-center">
          <div class="text-sm">
            Статус: 
            <span v-if="isVoting" class="text-blue-600">Голосование</span>
            <span v-else-if="isRevealed" class="text-green-600">Результаты</span>
            <span v-else class="text-gray-600">Ожидание</span>
          </div>
          
          <div class="text-sm">
            Игроков: {{ players.length }}
          </div>
          
          <div v-if="errorMessage" class="text-red-600 text-sm">
            {{ errorMessage }}
          </div>
        </div>
      </div>
  
      <!-- Основная сетка комнаты -->
      <div
        class="grid mx-auto w-[800px] h-[624px]
                grid-cols-[100px_1fr_1fr_1fr_100px]
                grid-rows-[100px_1fr_1fr_1fr_100px]
                gap-2 relative"
      >
        <!-- Игроки -->
        <template v-for="(player, index) in players" :key="player.id">
          <div class="slot" :class="getPositionByIndex(index)">
            <PlayerCard 
              :value="player.vote"
              :has-voted="player.has_voted || false"
              :player-name="player.name"
              :is-revealed="isRevealed"
            />
          </div>
        </template>
  
        <!-- Центральная область -->
        <div class="col-start-2 col-end-5 row-start-2 row-end-5 rounded-2xl p-8">
          <div class="bg-foreground/5 flex flex-col gap-4 border-2 border-border p-8 rounded-xl items-center justify-center h-full">
            <div class="text-center mb-4">
              <div class="text-lg font-semibold mb-2">
                {{ isVoting ? 'Выберите карту' : 'Результаты голосования' }}
              </div>
            </div>
            
            <Button 
              @click="handleMainButtonClick" 
              size="lg"
              :disabled="isJoining || !currentRoomId"
            >
              <span v-if="isJoining">Подключение...</span>
              <span v-else>{{ buttonText }}</span>
            </Button>
            
            <div v-if="isJoining" class="text-sm text-gray-500">
              Подключаемся к комнате...
            </div>
          </div>
        </div>
      </div>
  
      <!-- Карты для голосования -->
      <div v-if="preset.length > 0 && isVoting" class="flex gap-3 justify-center mt-8 absolute bottom-10">
        <PokerCard 
          v-for="(card, index) in preset"
          :key="index"
          :value="card"
          :is-active="index === chosenCardIndex"
          @click="chooseCard(index, card)"
          class="cursor-pointer transition-transform hover:scale-105"
        />
      </div>
  
      <!-- Модалка логина -->
      <PlayerLoginModal />
    </div>
  </template>
  
  <style scoped>
  .slot {
    @apply flex items-center justify-center;
  }
  </style>