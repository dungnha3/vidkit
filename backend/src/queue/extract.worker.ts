import { Worker } from 'bullmq';
import { redis } from '../cache/redis.client.js';
import { EXTRACT_QUEUE_NAME } from './extract.queue.js';
import { getExtractorModule } from '../extractors/provider.js';
import { runInSandbox } from '../extractors/sandbox.js';
import { setCached } from '../cache/redis.client.js';
import { logger } from '../logger.js';
import type { ExtractJobData } from '../types/extract.types.js';

const HARD_CONCURRENCY = 3;

export const extractWorker = new Worker<ExtractJobData>(
  EXTRACT_QUEUE_NAME,
  async (job) => {
    const start = Date.now();
    try {
      const moduleScript = await getExtractorModule(job.data.host);
      if (!moduleScript) {
        throw new Error(`No extractor module found for domain: ${job.data.host}`);
      }

      const payload = await runInSandbox(moduleScript, job.data);

      // The sandbox doesn't have access to the cache, so we set it here.
      await setCached(job.data.url, payload); // This should be re-enabled after testing

      logger.info({
        event: 'extract_result',
        domain: job.data.host,
        strategy: payload.strategy, // Strategy is now reported by the module itself
        success: true,
        latencyMs: Date.now() - start,
        formatCount: payload.formats.length,
        errorCode: null,
      });
      return payload;
    } catch (err) {
      logger.warn({
        event: 'extract_result',
        domain: job.data.host,
        strategy: 'module_execution_failed',
        success: false,
        latencyMs: Date.now() - start,
        formatCount: 0,
        errorCode: 'INTERNAL_SERVER_ERROR',
        errorMessage: (err as Error).message,
      });
      throw err;
    }
  },
  { connection: redis as never, concurrency: HARD_CONCURRENCY },
);

extractWorker.on('error', (err) => {
  logger.error({ event: 'worker_error', message: err.message });
});

logger.info({ event: 'worker_started', queue: EXTRACT_QUEUE_NAME });

