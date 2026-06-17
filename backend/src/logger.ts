import { pino } from 'pino';
import { env } from './config/env.js';

/**
 * Pino logger. NEVER log full URLs with query tokens, cookies, authorization
 * headers, or raw response bodies (see CORE_SYSTEM_SPEC.md Observability).
 */
export const logger = pino({
  level: env.NODE_ENV === 'production' ? 'info' : 'debug',
  redact: {
    paths: ['cookie', 'cookies', 'authorization', 'replayHeaders', '*.cookie', '*.authorization'],
    censor: '[redacted]',
  },
});
