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

  const progressPercent = computed(() => {
    if (players.value.length === 0) return 0;
    return Math.round((votedCount.value / players.value.length) * 100);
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
  <div class="w-full max-w-6xl py-2">
    <div class="mb-6 flex flex-col gap-4 sm:mb-8 lg:flex-row lg:items-end lg:justify-between">
      <div class="space-y-2">
        <div class="flex flex-wrap items-center gap-2 text-[10px] font-medium uppercase tracking-[0.16em] text-muted-foreground">
          <span>Комната</span>
          <span
            v-if="currentRoomId"
            class="inline-flex items-center gap-1.5 rounded-full border border-success/20 bg-success/10 px-2.5 py-1 normal-case tracking-normal text-success"
          >
            <span class="size-1.5 rounded-full bg-success" />
            подключено
          </span>
          <span
            v-else
            class="inline-flex items-center gap-1.5 rounded-full border border-warning/25 bg-warning/10 px-2.5 py-1 normal-case tracking-normal text-warning-foreground dark:text-warning"
          >
            <span class="size-1.5 rounded-full bg-warning" />
            не подключено
          </span>
        </div>

        <h1 class="break-words font-display text-3xl leading-tight sm:text-4xl">
          {{ roomDisplayName || '...' }}
        </h1>

        <div class="flex flex-wrap items-center gap-2 text-xs text-muted-foreground sm:text-sm">
          <span class="inline-flex items-center gap-2 rounded-full border border-border/70 bg-card/60 px-3 py-1.5">
            <span class="size-1.5 rounded-full" :class="isVoting ? 'bg-primary' : 'bg-success'" />
            {{ isVoting ? 'Голосование' : 'Результаты' }}
          </span>
          <span class="rounded-full border border-border/70 bg-card/60 px-3 py-1.5">
            Игроков: {{ players.length }}
          </span>
          <span v-if="isVoting" class="rounded-full border border-border/70 bg-card/60 px-3 py-1.5">
            Проголосовало: {{ votedCount }} из {{ players.length }}
          </span>
        </div>
      </div>

      <div class="flex flex-wrap items-center gap-2">
        <div
          v-if="isVoting"
          class="flex items-center gap-2 rounded-full border border-border/70 bg-card/60 px-3 py-1.5 text-xs text-muted-foreground"
        >
          <span class="h-1.5 w-20 overflow-hidden rounded-full bg-muted">
            <span
              class="block h-full rounded-full bg-primary transition-all duration-300"
              :style="{ width: `${progressPercent}%` }"
            />
          </span>
          {{ progressPercent }}%
        </div>
        <Button
          v-if="currentRoomId"
          variant="outline"
          size="sm"
          class="rounded-full"
          @click="copyInviteLink"
        >
          {{ copied ? 'Ссылка скопирована' : 'Скопировать ссылку' }}
        </Button>
      </div>
    </div>

    <div
      v-if="errorMessage || actionError"
      class="mb-5 rounded-xl border border-destructive/20 bg-destructive/10 px-3.5 py-2.5 text-sm text-destructive"
    >
      {{ errorMessage || actionError }}
    </div>

    <div class="relative mx-auto w-full max-w-[820px]">
      <div class="pointer-events-none absolute -inset-3 z-0 rounded-[2.4rem] bg-gradient-to-br from-primary/10 via-transparent to-chart-3/20 blur-2xl" />

      <div
        class="relative z-10 grid h-[560px] w-full grid-cols-[72px_minmax(0,1fr)_minmax(0,1fr)_minmax(0,1fr)_72px] grid-rows-[100px_minmax(0,1fr)_minmax(0,1fr)_minmax(0,1fr)_100px] gap-2 rounded-[2rem] border border-primary/15 bg-gradient-to-br from-secondary/55 via-card/70 to-accent/35 p-3 shadow-[0_35px_90px_-45px_rgba(70,35,20,0.55)] sm:grid-cols-[100px_1fr_1fr_1fr_100px]"
      >
        <template v-for="(player, index) in players" :key="player.id">
          <div class="slot relative z-10" :class="getPositionByIndex(index)">
            <PlayerCard
              :value="player.vote"
              :has-voted="player.has_voted || false"
              :player-name="player.name"
              :is-revealed="isRevealed"
              :online="player.online"
            />
          </div>
        </template>

        <div class="col-start-2 col-end-5 row-start-2 row-end-5 rounded-[1.75rem] border border-border/60 bg-card/55 p-3 shadow-inner backdrop-blur-sm sm:p-5">
          <div class="flex h-full flex-col items-center justify-center gap-4 rounded-[1.35rem] border border-dashed border-primary/20 bg-background/25 p-5 text-center">
            <span class="rounded-full border border-primary/15 bg-primary/10 px-3 py-1 text-[10px] font-medium uppercase tracking-[0.16em] text-primary">
              {{ isVoting ? 'Раунд идёт' : 'Карты раскрыты' }}
            </span>

            <div class="space-y-2">
              <p class="font-display text-2xl sm:text-3xl">
                {{ isVoting ? 'Выберите карту' : 'Результаты' }}
              </p>
              <p class="max-w-xs text-xs leading-relaxed text-muted-foreground sm:text-sm">
                {{ isVoting ? 'Голос виден только вам до раскрытия' : 'Обсудите оценки и начните новый раунд' }}
              </p>
            </div>

            <Button
              @click="handleMainButtonClick"
              size="lg"
              class="min-w-44"
              :disabled="isBusy || !currentRoomId"
            >
              {{ mainButtonText }}
            </Button>

            <div v-if="isJoining" class="text-xs text-muted-foreground">
              Подключаемся к комнате...
            </div>
          </div>
        </div>
      </div>
    </div>

    <div class="mt-7 flex min-h-[9.5rem] flex-col items-center gap-3">
      <p class="text-[10px] font-medium uppercase tracking-[0.16em] text-muted-foreground">
        Ваша карта
      </p>
      <div class="flex flex-wrap justify-center gap-2 sm:gap-3">
        <PokerCard
          v-for="(card, index) in preset"
          :key="`${card}-${index}`"
          :value="card"
          :is-active="index === selectedCardIndex"
          variant="hand"
          size="md"
          :class="
            !isVoting
              ? 'cursor-default opacity-70'
              : isSubmittingVote
                ? 'cursor-wait opacity-60'
                : 'cursor-pointer hover:-translate-y-1.5 hover:border-primary/50 hover:shadow-[0_16px_28px_-16px_rgba(83,49,35,0.6)]'
          "
          @click="chooseCard(card)"
        />
      </div>
    </div>

    <PlayerLoginModal />
  </div>
</template>

<style scoped>
  .slot {
    @apply flex items-center justify-center;
  }
</style>
