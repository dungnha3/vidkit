import { Queue, QueueEvents, ConnectionOptions } from 'bullmq';
import { redis } from '../cache/redis.client.js';
import type { ExtractJobData } from '../types/extract.types.js';

export const EXTRACT_QUEUE_NAME = 'extract';

export const extractQueue = new Queue<ExtractJobData, unknown, string>(EXTRACT_QUEUE_NAME, {
  connection: redis as unknown as ConnectionOptions,
  defaultJobOptions: {
    attempts: 2,
    backoff: { type: 'exponential', delay: 2000 },
    removeOnComplete: { age: 60 * 60 }, // keep results for 1 hour
    removeOnFail: { age: 60 * 60 },
  },
});

export const extractQueueEvents = new QueueEvents(EXTRACT_QUEUE_NAME, {
  connection: redis as unknown as ConnectionOptions,
});
