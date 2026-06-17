import { describe, it, expect } from 'vitest';
import { errorResponse, ERROR_CODES, type ErrorCode } from '../src/types/api.types.js';

describe('error taxonomy', () => {
  it('matches retryable flags from API_CONTRACT.md', () => {
    const expected: Record<ErrorCode, boolean> = {
      BAD_REQUEST: false,
      DOMAIN_BLOCKED: false,
      APP_CHECK_FAILED: false,
      RATE_LIMITED: true,
      NO_MEDIA_FOUND: false,
      YTDLP_TIMEOUT: true,
      YTDLP_FAILED: true,
      NETWORK_ERROR: true,
      PARSE_FAILED: false,
      DOWNLOAD_403: false,
      STORAGE_LOW: false,
      INTERNAL_SERVER_ERROR: true,
    };
    for (const [code, retryable] of Object.entries(expected)) {
      expect(ERROR_CODES[code as ErrorCode].retryable).toBe(retryable);
    }
  });

  it('builds a structured error response', () => {
    const res = errorResponse('DOMAIN_BLOCKED', 'Trang này không được hỗ trợ.');
    expect(res).toEqual({
      status: 'failed',
      code: 'DOMAIN_BLOCKED',
      retryable: false,
      message: 'Trang này không được hỗ trợ.',
    });
  });

  it('marks retryable codes correctly in the response', () => {
    expect(errorResponse('YTDLP_TIMEOUT', 'x').retryable).toBe(true);
  });
});
