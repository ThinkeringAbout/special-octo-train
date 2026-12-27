import axios from 'axios';
import { AppError } from '@/lib/errors';

export const BACKEND_URL = (import.meta.env.VITE_BACKEND_URL || 'http://localhost:4000').replace(/\/+$/, '');

export const SOCKET_URL = `${BACKEND_URL.replace(/^http/, 'ws')}/socket`;

export interface CreateRoomPayload {
  display_name: string;
  preset: string[];
}

export interface CreateRoomResponse {
  room_id: string;
  display_name: string;
  preset: string[];
  invite_url: string;
}

export async function createRoom(payload: CreateRoomPayload): Promise<CreateRoomResponse> {
  try {
    const response = await axios.post<CreateRoomResponse>(`${BACKEND_URL}/api/rooms`, payload, {
      timeout: 10_000,
    });
    return response.data;
  } catch (error) {
    if (axios.isAxiosError(error)) {
      const data = error.response?.data as
        | { error?: { code?: unknown } }
        | undefined;
      const code = typeof data?.error?.code === 'string' ? data.error.code : 'network_error';
      throw new AppError(code);
    }

    throw new AppError('network_error');
  }
}
