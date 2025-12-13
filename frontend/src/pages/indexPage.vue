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

const roomName: Ref<string> = ref('');
const { allPresets } = usePresets();

const chosenPreset: Ref<Preset | undefined> = ref(undefined);

onMounted(async () => {
  chosenPreset.value = { ...allPresets.value?.[0] as Preset };

  // const data = {
  //   name: 'Room 1',
  //   preset: [1,2,3,4],
  // }
  // const res = await fetch('http://localhost:4000/api/rooms', {
  //   method: 'POST',
  //   headers: {
  //     'Content-Type': 'application/json',
  //   },
  //   body: JSON.stringify(data),
  // })

  // const resData = await res.json();

  // console.log('resData is ', resData)

  // const socket = new Socket('http://localhost:4000/socket');
  // socket.connect();
  // const channel = socket.channel('room:123');
  // channel.join();

  // channel.push('ping', {name: 'DEbil'})
  //   .receive("ok", (msg: unknown) => console.log('msg: ', msg))
  //   .receive("error", (errors: unknown) => console.log('errors: ', errors))
  //   .receive("timeout", () => console.log('network error'))
  // console.log('socket::', socket);
  // console.log('channel::', channel);
});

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
    <Button variant="outline" size="lg">Создать комнату</Button>
  </div>
</template>