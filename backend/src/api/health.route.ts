import type { FastifyPluginAsyncTypebox } from '@fastify/type-provider-typebox';
import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import { env } from '../config/env.js';
import { redis } from '../cache/redis.client.js';
import { extractQueue } from '../queue/extract.queue.js';

const execFileAsync = promisify(execFile);

export const healthRoute: FastifyPluginAsyncTypebox = async (fastify) => {
  fastify.get('/health', async () => {
    const [redisOk, ytdlpOk, counts] = await Promise.all([
      redis
        .ping()
        .then(() => true)
        .catch(() => false),
      execFileAsync(env.YTDLP_PATH, ['--version'], { timeout: 5000 })
        .then(() => true)
        .catch(() => false),
      extractQueue.getJobCounts('waiting', 'active', 'completed', 'failed'),
    ]);

    return {
      status: redisOk ? 'ok' : 'degraded',
      version: env.APP_CURRENT_VERSION,
      queue: {
        waiting: counts.waiting ?? 0,
        active: counts.active ?? 0,
        completed: counts.completed ?? 0,
        failed: counts.failed ?? 0,
      },
      dependencies: {
        redis: redisOk ? 'ok' : 'down',
        ytdlp: ytdlpOk ? 'ok' : 'down',
      },
    };
  });
};
