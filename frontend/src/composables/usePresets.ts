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

export const PRESET_MIN_VALUES = 2;
export const PRESET_MAX_VALUES = 20;
export const PRESET_MAX_VALUE_LENGTH = 8;

export function normalizePresetInput(raw: string): string[] {
  const values = raw
    .split(',')
    .map((value) => value.trim())
    .filter((value) => value.length > 0);

  return Array.from(new Set(values));
}

export function validatePresetValues(values: string[]): string | null {
  if (values.length < PRESET_MIN_VALUES || values.length > PRESET_MAX_VALUES) {
    return `В пресете должно быть от ${PRESET_MIN_VALUES} до ${PRESET_MAX_VALUES} значений`;
  }

  if (values.some((value) => value.length < 1 || value.length > PRESET_MAX_VALUE_LENGTH)) {
    return `Каждое значение должно быть длиной от 1 до ${PRESET_MAX_VALUE_LENGTH} символов`;
  }

  return null;
}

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
    const name = preset.name.trim() || preset.value.join(', ');
    const saved = { ...preset, name };

    customPresets.value = {
      ...customPresets.value,
      [preset.id]: saved,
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
