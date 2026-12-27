export class AppError extends Error {
  code: string;

  constructor(code: string, message?: string) {
    super(message ?? ERROR_MESSAGES[code] ?? ERROR_MESSAGES.unknown_error);
    this.name = 'AppError';
    this.code = code;
  }
}

const ERROR_MESSAGES: Record<string, string> = {
  room_not_found: 'Комната не найдена',
  room_full: 'В комнате уже 8 игроков',
  invalid_name: 'Имя должно содержать от 1 до 32 символов',
  invalid_token: 'Сессия истекла. Войдите в комнату снова',
  player_not_found: 'Игрок не найден',
  invalid_vote: 'Это значение недоступно для голосования',
  invalid_state: 'Это действие сейчас недоступно',
  bad_payload: 'Некорректный запрос',
  bad_event: 'Неизвестное действие',
  timeout: 'Сервер не ответил вовремя',
  network_error: 'Не удалось подключиться к серверу',
  not_connected: 'Нет соединения с комнатой',
  invalid_params: 'Проверьте введённые данные',
  invalid_json: 'Некорректный формат запроса',
  unknown_error: 'Произошла ошибка',
};

export function getErrorCode(error: unknown): string {
  if (error instanceof AppError) {
    return error.code;
  }

  if (typeof error === 'string') {
    return error;
  }

  if (error && typeof error === 'object') {
    const value = error as { code?: unknown; reason?: unknown };
    if (typeof value.code === 'string') {
      return value.code;
    }
    if (typeof value.reason === 'string') {
      return value.reason;
    }
  }

  return 'unknown_error';
}

export function getErrorMessage(error: unknown, fallback = 'Произошла ошибка'): string {
  const code = getErrorCode(error);
  return ERROR_MESSAGES[code] ?? fallback;
}
