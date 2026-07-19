import { Type, type Static } from '@sinclair/typebox';

// FIXED: Added URL pattern validation and max length
export const ExtractRequestSchema = Type.Object(
  {
    url: Type.String({ 
      minLength: 1,
      maxLength: 2048,
      pattern: '^https?://', // Only HTTP(S) URLs
    }),
    cookies: Type.Optional(Type.String()),
    referer: Type.Optional(Type.String()),
    userAgent: Type.Optional(Type.String()),
  },
  { additionalProperties: false },
);
export type ExtractRequest = Static<typeof ExtractRequestSchema>;

export const ResultParamsSchema = Type.Object(
  {
    jobId: Type.String({ minLength: 1 }),
  },
  { additionalProperties: false },
);
export type ResultParams = Static<typeof ResultParamsSchema>;

/** Error codes from API_CONTRACT.md / CORE_SYSTEM_SPEC.md error taxonomy. */
export const ERROR_CODES = {
  BAD_REQUEST: { retryable: false },
  DOMAIN_BLOCKED: { retryable: false },
  APP_CHECK_FAILED: { retryable: false },
  RATE_LIMITED: { retryable: true },
  NO_MEDIA_FOUND: { retryable: false },
  YTDLP_TIMEOUT: { retryable: true },
  YTDLP_FAILED: { retryable: true },
  NETWORK_ERROR: { retryable: true },
  PARSE_FAILED: { retryable: false },
  DOWNLOAD_403: { retryable: false },
  STORAGE_LOW: { retryable: false },
  INTERNAL_SERVER_ERROR: { retryable: true },
} as const;

export type ErrorCode = keyof typeof ERROR_CODES;

export interface ErrorResponse {
  status: 'failed';
  code: ErrorCode;
  retryable: boolean;
  message: string;
}

export function errorResponse(code: ErrorCode, message: string): ErrorResponse {
  return {
    status: 'failed',
    code,
    retryable: ERROR_CODES[code].retryable,
    message,
  };
}
