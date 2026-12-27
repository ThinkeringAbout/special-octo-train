export interface RoomCredentials {
  player_id: string;
  player_token: string;
}

const ROOM_CREDENTIALS_PREFIX = 'poker_room_';

export function roomCredentialsKey(roomId: string): string {
  return `${ROOM_CREDENTIALS_PREFIX}${roomId}`;
}

export function loadRoomCredentials(roomId: string): RoomCredentials | null {
  try {
    const raw = localStorage.getItem(roomCredentialsKey(roomId));
    if (!raw) return null;

    const parsed: unknown = JSON.parse(raw);
    if (!parsed || typeof parsed !== 'object') return null;

    const credentials = parsed as Partial<RoomCredentials>;
    if (
      typeof credentials.player_id !== 'string' ||
      typeof credentials.player_token !== 'string' ||
      !credentials.player_id ||
      !credentials.player_token
    ) {
      return null;
    }

    return {
      player_id: credentials.player_id,
      player_token: credentials.player_token,
    };
  } catch {
    return null;
  }
}

export function saveRoomCredentials(roomId: string, credentials: RoomCredentials): void {
  localStorage.setItem(roomCredentialsKey(roomId), JSON.stringify(credentials));
}

export function clearRoomCredentials(roomId: string): void {
  localStorage.removeItem(roomCredentialsKey(roomId));
}
