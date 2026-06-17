import { Worker } from 'bullmq';
import { redis } from '../cache/redis.client.js';
import { EXTRACT_QUEUE_NAME } from './extract.queue.js';
import { runStrategy, ExtractError } from '../extractors/strategy.router.js';
import { setCached } from '../cache/redis.client.js';
import { logger } from '../logger.js';
import type { ExtractJobData } from '../types/extract.types.js';

const HARD_CONCURRENCY = 3; // hard cap on concurrent extract workers

export const extractWorker = new Worker<ExtractJobData>(
  EXTRACT_QUEUE_NAME,
  async (job) => {
    const start = Date.now();
    try {
      const payload = await runStrategy(job.data);
      await setCached(job.data.url, payload);
      logger.info({
        event: 'extract_result',
        domain: job.data.host,
        strategy: payload.strategy,
        success: true,
        latencyMs: Date.now() - start,
        formatCount: payload.formats.length,
        errorCode: null,
      });
      return payload;
    } catch (err) {
      const code = err instanceof ExtractError ? err.code : 'INTERNAL_SERVER_ERROR';
      logger.warn({
        event: 'extract_result',
        domain: job.data.host,
        strategy: job.data.strategy,
        success: false,
        latencyMs: Date.now() - start,
        formatCount: 0,
        errorCode: code,
      });
      throw err;
    }
  },
  { connection: redis, concurrency: HARD_CONCURRENCY },
);

extractWorker.on('error', (err) => {
  logger.error({ event: 'worker_error', message: err.message });
});

logger.info({ event: 'worker_started', queue: EXTRACT_QUEUE_NAME });
