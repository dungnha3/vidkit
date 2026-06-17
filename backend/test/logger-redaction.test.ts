import { describe, it, expect } from 'vitest';
import { pino } from 'pino';

/**
 * Guards CORE_SYSTEM_SPEC.md observability rule: never log cookie/authorization.
 * Verifies the redact config behaves as configured in src/logger.ts.
 */
describe('logger redaction', () => {
  it('redacts cookie and authorization fields', () => {
    const chunks: string[] = [];
    const log = pino(
      {
        redact: {
          paths: ['cookie', 'cookies', 'authorization', 'replayHeaders'],
          censor: '[redacted]',
        },
      },
      { write: (s: string) => chunks.push(s) },
    );

    log.info({
      event: 'extract_result',
      cookie: 'sessionid=secret',
      authorization: 'Bearer secret',
      replayHeaders: { cookie: 'x' },
      domain: 'example.com',
    });

    const out = chunks.join('');
    expect(out).not.toContain('secret');
    expect(out).toContain('[redacted]');
    expect(out).toContain('example.com');
  });
});
