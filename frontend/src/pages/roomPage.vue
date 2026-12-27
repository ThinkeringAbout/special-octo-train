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
  import { useRoute, useRouter } from 'vue-router';
  import { getErrorCode, getErrorMessage } from '@/lib/errors';

  const route = useRoute();
  const router = useRouter();

  const socketStore = useSocketStore();
  const roomStore = useRoomStore();
  const userStore = useUserStore();

  const {
    players,
    preset,
    isVoting,
    isRevealed,
    myCurrentVote,
    currentRoomId,
    roomDisplayName,
    votedCount,
  } = storeToRefs(roomStore);

  const roomId = computed(() => {
    const id = route.params.id;
    return Array.isArray(id) ? id[0] : id;
  });

  const errorMessage = ref<string | null>(null);
  const actionError = ref<string | null>(null);
  const isJoining = ref(false);
  const isSubmittingVote = ref(false);
  const isRevealing = ref(false);
  const isResetting = ref(false);
  const copied = ref(false);
  let joinAttempt = 0;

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

  const isBusy = computed(() => {
    return isJoining.value || isSubmittingVote.value || isRevealing.value || isResetting.value;
  });

  const selectedCardIndex = computed(() => {
    if (myCurrentVote.value === null) return -1;
    return preset.value.findIndex((value) => value === myCurrentVote.value);
  });

  const mainButtonText = computed(() => {
    if (isJoining.value) return 'Подключение...';
    if (isRevealing.value) return 'Показываем...';
    if (isResetting.value) return 'Сброс...';
    if (isVoting.value) return 'Показать карты';
    if (isRevealed.value) return 'Новый раунд';
    return 'Ожидание...';
  });

  const runJoin = async () => {
    const id = roomId.value;
    const playerName = userStore.name;
    if (!id || !playerName) return;

    const attempt = ++joinAttempt;
    isJoining.value = true;
    errorMessage.value = null;
    actionError.value = null;

    try {
      await socketStore.joinRoom(id, playerName);
    } catch (error) {
      if (attempt !== joinAttempt) return;

      const code = getErrorCode(error);
      const message = getErrorMessage(error, 'Не удалось подключиться к комнате');
      errorMessage.value = message;

      if (code !== 'invalid_name') {
        await router.replace({ path: '/', query: { error: code } });
      }
    } finally {
      if (attempt === joinAttempt) {
        isJoining.value = false;
      }
    }
  };

  const chooseCard = async (value: string) => {
    if (!isVoting.value || isSubmittingVote.value) return;

    const previousVote = myCurrentVote.value;
    const nextVote = previousVote === value ? null : value;

    actionError.value = null;
    isSubmittingVote.value = true;
    roomStore.setMyVote(nextVote);

    try {
      await socketStore.submitVote(nextVote);
    } catch (error) {
      roomStore.setMyVote(previousVote);
      actionError.value = getErrorMessage(error, 'Не удалось отправить голос');
    } finally {
      isSubmittingVote.value = false;
    }
  };

  const revealCards = async () => {
    if (!isVoting.value || isRevealing.value) return;

    actionError.value = null;
    isRevealing.value = true;

    try {
      await socketStore.revealCards();
    } catch (error) {
      actionError.value = getErrorMessage(error, 'Не удалось раскрыть карты');
    } finally {
      isRevealing.value = false;
    }
  };

  const resetVoting = async () => {
    if (!isRevealed.value || isResetting.value) return;

    actionError.value = null;
    isResetting.value = true;

    try {
      await socketStore.resetVoting();
    } catch (error) {
      actionError.value = getErrorMessage(error, 'Не удалось начать новый раунд');
    } finally {
      isResetting.value = false;
    }
  };

  const handleMainButtonClick = () => {
    if (isVoting.value) {
      void revealCards();
    } else if (isRevealed.value) {
      void resetVoting();
    }
  };

  const copyInviteLink = async () => {
    if (!roomId.value) return;

    try {
      await navigator.clipboard.writeText(`${window.location.origin}/room/${roomId.value}`);
      copied.value = true;
      window.setTimeout(() => {
        copied.value = false;
      }, 2000);
    } catch {
      actionError.value = 'Не удалось скопировать ссылку';
    }
  };

  watch(roomId, (newId, oldId) => {
    if (!newId || newId === oldId) return;
    socketStore.leaveRoom();
    if (userStore.name) {
      void runJoin();
    }
  });

  watch(() => userStore.name, (newName) => {
    if (newName && !roomStore.currentRoomId && !isJoining.value) {
      void runJoin();
    }
  });

  onMounted(() => {
    if (userStore.name) {
      void runJoin();
    }
  });

  onUnmounted(() => {
    joinAttempt++;
    socketStore.leaveRoom();
  });

  const getPositionByIndex = (index: number) => {
    return slotPositions[index] || '';
  };
</script>

<template>
  <div class="bg-background p-4">
    <div class="mx-auto mb-6">
      <h1 class="text-2xl font-bold mb-2">
        Комната: {{ roomDisplayName || '...' }}
        <span v-if="currentRoomId" class="text-green-600 text-sm">(подключено)</span>
        <span v-else class="text-yellow-600 text-sm">(не подключено)</span>
      </h1>

      <div class="flex flex-wrap gap-4 items-center">
        <div class="text-sm">
          Статус:
          <span v-if="isVoting" class="text-blue-600">Голосование</span>
          <span v-else-if="isRevealed" class="text-green-600">Результаты</span>
          <span v-else class="text-gray-600">Ожидание</span>
        </div>

        <div class="text-sm">
          Игроков: {{ players.length }}
        </div>

        <div v-if="isVoting" class="text-sm">
          Проголосовало: {{ votedCount }} из {{ players.length }}
        </div>

        <Button
          v-if="currentRoomId"
          variant="outline"
          size="sm"
          @click="copyInviteLink"
        >
          {{ copied ? 'Ссылка скопирована' : 'Скопировать ссылку' }}
        </Button>

        <div v-if="errorMessage" class="text-red-600 text-sm">
          {{ errorMessage }}
        </div>
        <div v-if="actionError" class="text-red-600 text-sm">
          {{ actionError }}
        </div>
      </div>
    </div>

    <div
      class="grid mx-auto w-[800px] max-w-full h-[624px]
              grid-cols-[100px_1fr_1fr_1fr_100px]
              grid-rows-[100px_1fr_1fr_1fr_100px]
              gap-2 relative"
    >
      <template v-for="(player, index) in players" :key="player.id">
        <div class="slot" :class="getPositionByIndex(index)">
          <PlayerCard
            :value="player.vote"
            :has-voted="player.has_voted || false"
            :player-name="player.name"
            :is-revealed="isRevealed"
            :online="player.online"
          />
        </div>
      </template>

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
            :disabled="isBusy || !currentRoomId"
          >
            {{ mainButtonText }}
          </Button>

          <div v-if="isJoining" class="text-sm text-gray-500">
            Подключаемся к комнате...
          </div>
        </div>
      </div>
    </div>

    <div v-if="preset.length > 0 && isVoting" class="flex flex-wrap gap-3 justify-center mt-8">
      <PokerCard
        v-for="(card, index) in preset"
        :key="`${card}-${index}`"
        :value="card"
        :is-active="index === selectedCardIndex"
        :class="{ 'opacity-60': isSubmittingVote }"
        @click="chooseCard(card)"
        class="cursor-pointer transition-transform hover:scale-105"
      />
    </div>

    <PlayerLoginModal />
  </div>
</template>

<style scoped>
  .slot {
    @apply flex items-center justify-center;
  }
</style>
