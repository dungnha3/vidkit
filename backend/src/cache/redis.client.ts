import { Redis } from 'ioredis';
import { env } from '../config/env.js';

/**
 * Shared ioredis connection. BullMQ requires maxRetriesPerRequest=null.
 */
export const redis = new Redis(env.REDIS_URL, {
  maxRetriesPerRequest: null,
  enableReadyCheck: true,
});

const CACHE_PREFIX = 'extract:cache:';
export const CACHE_TTL_SECONDS = 60 * 60; // 1 hour per API_CONTRACT.md

export function cacheKey(url: string): string {
  // Hash to avoid storing full URLs with tokens as Redis keys.
  let hash = 0;
  for (let i = 0; i < url.length; i += 1) {
    hash = (hash * 31 + url.charCodeAt(i)) | 0;
  }
  return `${CACHE_PREFIX}${hash >>> 0}`;
}

export async function getCached<T>(url: string): Promise<T | null> {
  const raw = await redis.get(cacheKey(url));
  return raw ? (JSON.parse(raw) as T) : null;
}

export async function setCached(url: string, value: unknown): Promise<void> {
  await redis.set(cacheKey(url), JSON.stringify(value), 'EX', CACHE_TTL_SECONDS);
}
