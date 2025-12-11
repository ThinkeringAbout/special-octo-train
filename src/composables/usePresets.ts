import { ref, computed } from 'vue';

export const PRESETS: Preset[] = [
  {
    name: 'Фибоначчи - ["0", "1", "2", "3", "5", "8", "13", "21", "34", "55", "89"]',
    id: '0',
    value: ['0', '1', '2', '3', '5', '8', '13', '21', '34', '55', '89']
  },
  {
    name: 'Степени двойки - ["0", "1", "2", "4", "8", "16", "32", "64"]',
    id: '1',
    value: ['0', '1', '2', '4', '8', '16', '32', '64']
  },
] as const;

export type Preset = {
  name: string;
  id: string;
  value: string[];
};

let instance: ReturnType<typeof createPresets> | null = null;

function createPresets(storageKey: string) {
  const load = () => {
    try {
      const data = localStorage.getItem(storageKey);
      return data ? JSON.parse(data) : {};
    } catch {
      return {};
    }
  };

  const customPresets = ref<Record<string, Preset>>(load());

  const allPresets = computed(() => [
    ...PRESETS,
    ...Object.values(customPresets.value),
  ]);

  const saveToLocalStorage = () => {
    localStorage.setItem(storageKey, JSON.stringify(customPresets.value));
  };

  const savePreset = (preset: Preset) => {
    const pr = {
      ...preset,
      name: `${preset.name} - ${JSON.stringify(preset.value)}`
    };

    customPresets.value = {
      ...customPresets.value,
      [preset.id]: pr,
    };

    saveToLocalStorage();
  };

  const deletePreset = (presetId: string) => {
    const updated = { ...customPresets.value };
    delete updated[presetId];
    customPresets.value = updated;
    saveToLocalStorage();
  };

  return {
    allPresets,
    savePreset,
    deletePreset,
  };
}

export function usePresets(storageKey = 'presets') {
  if (!instance) {
    instance = createPresets(storageKey);
  }
  return instance;
}
