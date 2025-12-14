<script setup lang="ts">
import Button from '@/components/ui/button/Button.vue';
import { Input } from '@/components/ui/input'
import {
  Select,
  SelectContent,
  SelectGroup,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select'
import { ref, type Ref, onMounted } from 'vue';
import { type Preset } from '@/composables/usePresets';
import { usePresets } from '@/composables/usePresets';
import { PresetCreateModal } from '@/components/presetCreateModal';
import axios from 'axios'
import { useRouter } from 'vue-router';

const roomName: Ref<string> = ref('');
const { allPresets } = usePresets();
const router = useRouter();

const chosenPreset: Ref<Preset | undefined> = ref(undefined);

onMounted(async () => {
  chosenPreset.value = { ...allPresets.value?.[0] as Preset };
});

const createRoom = async () => {
  const data = {
    name: chosenPreset.value?.name || 'Some room',
    preset: chosenPreset.value?.value,
    display_name: roomName.value || 'Some room',
  }

  const res = await axios.post('http://localhost:4000/api/rooms', data)

  if (res && res.data) {
    router.push(res.data.invite_url);
  }
}

</script>

<template>
  <div class="w-160 mx-auto flex flex-col gap-4 border-2 border-border p-8 rounded-xl">
    <Input v-model="roomName" placeholder="Название комнаты" />
    <div class="flex gap-4">
      <Select v-model="chosenPreset">
        <SelectTrigger class="w-3/4 overflow-hidden">
          <SelectValue placeholder="Система голосования" />
        </SelectTrigger>
        <SelectContent>
          <SelectGroup>
            <SelectItem v-for="preset in allPresets" :key="preset.id" :value="preset">
              {{ preset.name }}
            </SelectItem>
          </SelectGroup>
        </SelectContent>
        <PresetCreateModal />
      </Select>
    </div>
    <Button @click="createRoom" variant="outline" size="lg">Создать комнату</Button>
  </div>
</template>