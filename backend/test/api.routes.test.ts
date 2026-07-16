import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';

// Mock dependencies
vi.mock('../src/cache/redis.client.js', () => ({
  redis: { ping: vi.fn() },
  getCached: vi.fn(),
}));
vi.mock('../src/queue/extract.queue.js', () => ({
  extractQueue: { add: vi.fn(), getJob: vi.fn(), getJobCounts: vi.fn() },
  extractQueueEvents: {},
  EXTRACT_QUEUE_NAME: 'extract',
}));
vi.mock('../src/middleware/app-check.js', () => ({
  verifyAppCheck: vi.fn(),
}));

import Fastify from 'fastify';
import { extractRoute } from '../src/api/extract.route.js';
import { resultRoute } from '../src/api/result.route.js';
import { healthRoute } from '../src/api/health.route.js';
import { versionRoute } from '../src/api/version.route.js';
import { extractQueue } from '../src/queue/extract.queue.js';
import { getCached, redis } from '../src/cache/redis.client.js';
import { verifyAppCheck } from '../src/middleware/app-check.js';

async function buildApp() {
  const app = Fastify({ logger: false });
  await app.register(extractRoute, { prefix: '/api/v1' });
  await app.register(resultRoute, { prefix: '/api/v1' });
  await app.register(healthRoute, { prefix: '/api/v1' });
  await app.register(versionRoute, { prefix: '' });
  return app;
}

describe('Extract Route', () => {
  let app: ReturnType<typeof Fastify>;

  beforeEach(async () => {
    vi.mocked(verifyAppCheck).mockImplementation(async (_req: any, _reply: any) => {});
    vi.mocked(getCached).mockReset();
    vi.mocked(extractQueue.add).mockReset();
    vi.mocked(extractQueue.add).mockResolvedValue({ id: 'job_test123' } as any);
    app = await buildApp();
  });

  afterEach(async () => {
    vi.clearAllMocks();
    await app.close();
  });

  it('POST /api/v1/extract should return 400 for invalid URL', async () => {
    const res = await app.inject({
      method: 'POST',
      url: '/api/v1/extract',
      payload: { url: 'not-a-url' },
    });
    expect(res.statusCode).toBe(400);
    expect(res.json().code).toBe('BAD_REQUEST');
  });

  it('POST /api/v1/extract should return 403 for blocked domain', async () => {
    const res = await app.inject({
      method: 'POST',
      url: '/api/v1/extract',
      payload: { url: 'https://youtube.com/watch?v=123' },
    });
    expect(res.statusCode).toBe(403);
    expect(res.json().code).toBe('DOMAIN_BLOCKED');
  });

  it('POST /api/v1/extract should return 202 and queue job for valid URL', async () => {
    const res = await app.inject({
      method: 'POST',
      url: '/api/v1/extract',
      payload: { url: 'https://vimeo.com/12345' },
    });
    expect(res.statusCode).toBe(202);
    expect(res.json().jobId).toBe('job_test123');
    expect(extractQueue.add).toHaveBeenCalledOnce();
  });

  it('POST /api/v1/extract should return 200 from cache hit', async () => {
    vi.mocked(getCached).mockResolvedValue({
      title: 'Cached Video',
      strategy: 'direct_url',
      formats: [{ quality: '720p', ext: 'mp4', url: 'https://cdn/v.mp4', isHLS: false }],
    });
    const res = await app.inject({
      method: 'POST',
      url: '/api/v1/extract',
      payload: { url: 'https://vimeo.com/12345' },
    });
    expect(res.statusCode).toBe(200);
    expect(res.json().title).toBe('Cached Video');
    expect(res.json().jobId).toBeNull();
    expect(extractQueue.add).not.toHaveBeenCalled();
  });

  it('POST /api/v1/extract should pass optional fields', async () => {
    const res = await app.inject({
      method: 'POST',
      url: '/api/v1/extract',
      payload: {
        url: 'https://vimeo.com/12345',
        cookies: 'session=abc',
        referer: 'https://vimeo.com/',
        userAgent: 'Mozilla/5.0',
      },
    });
    expect(res.statusCode).toBe(202);
    expect(extractQueue.add).toHaveBeenCalledWith('extract', expect.objectContaining({
      url: 'https://vimeo.com/12345',
      cookies: 'session=abc',
      referer: 'https://vimeo.com/',
      userAgent: 'Mozilla/5.0',
    }));
  });

  it('POST /api/v1/extract should reject non-http URLs', async () => {
    const res = await app.inject({
      method: 'POST',
      url: '/api/v1/extract',
      payload: { url: 'ftp://files.example.com/video.mp4' },
    });
    expect(res.statusCode).toBe(400);
  });
});

describe('Result Route', () => {
  let app: ReturnType<typeof Fastify>;

  beforeEach(async () => {
    vi.mocked(verifyAppCheck).mockImplementation(async (_req: any, _reply: any) => {});
    vi.mocked(extractQueue.getJob).mockReset();
    app = await buildApp();
  });

  afterEach(async () => {
    vi.clearAllMocks();
    await app.close();
  });

  it('GET /api/v1/result/:jobId should return 404 for unknown job', async () => {
    vi.mocked(extractQueue.getJob).mockResolvedValue(null);
    const res = await app.inject({ method: 'GET', url: '/api/v1/result/unknown_job' });
    expect(res.statusCode).toBe(404);
    expect(res.json().code).toBe('BAD_REQUEST');
  });

  it('GET /api/v1/result/:jobId should return completed result', async () => {
    vi.mocked(extractQueue.getJob).mockResolvedValue({
      getState: () => 'completed',
      returnvalue: { title: 'Test', strategy: 'ytdlp', formats: [] },
    } as any);
    const res = await app.inject({ method: 'GET', url: '/api/v1/result/job_abc' });
    expect(res.statusCode).toBe(200);
    expect(res.json().status).toBe('completed');
    expect(res.json().title).toBe('Test');
  });

  it('GET /api/v1/result/:jobId should return waiting status', async () => {
    vi.mocked(extractQueue.getJob).mockResolvedValue({
      getState: () => 'waiting',
    } as any);
    const res = await app.inject({ method: 'GET', url: '/api/v1/result/job_abc' });
    expect(res.statusCode).toBe(200);
    expect(res.json().status).toBe('waiting');
  });

  it('GET /api/v1/result/:jobId should return active status', async () => {
    vi.mocked(extractQueue.getJob).mockResolvedValue({
      getState: () => 'active',
    } as any);
    const res = await app.inject({ method: 'GET', url: '/api/v1/result/job_abc' });
    expect(res.statusCode).toBe(200);
    expect(res.json().status).toBe('active');
  });

  it('GET /api/v1/result/:jobId should map failed job to error', async () => {
    vi.mocked(extractQueue.getJob).mockResolvedValue({
      getState: () => 'failed',
      failedReason: 'YTDLP_TIMEOUT: yt-dlp timed out',
    } as any);
    const res = await app.inject({ method: 'GET', url: '/api/v1/result/job_abc' });
    expect(res.statusCode).toBe(200);
    expect(res.json().status).toBe('failed');
    expect(res.json().code).toBe('YTDLP_TIMEOUT');
  });

  it('GET /api/v1/result/:jobId should default to INTERNAL_SERVER_ERROR on unknown error code', async () => {
    vi.mocked(extractQueue.getJob).mockResolvedValue({
      getState: () => 'failed',
      failedReason: 'SOME_UNKNOWN_ERROR',
    } as any);
    const res = await app.inject({ method: 'GET', url: '/api/v1/result/job_abc' });
    expect(res.json().code).toBe('INTERNAL_SERVER_ERROR');
  });
});

describe('Health Route', () => {
  let app: ReturnType<typeof Fastify>;

  beforeEach(async () => {
    vi.mocked(redis.ping).mockResolvedValue('PONG');
    vi.mocked(extractQueue.getJobCounts).mockResolvedValue({
      waiting: 5, active: 1, completed: 100, failed: 2,
    } as any);
    app = await buildApp();
  });

  afterEach(async () => {
    vi.clearAllMocks();
    await app.close();
  });

  it('GET /api/v1/health should return ok status', async () => {
    const res = await app.inject({ method: 'GET', url: '/api/v1/health' });
    expect(res.statusCode).toBe(200);
    expect(res.json().status).toBe('ok');
    expect(res.json().queue.waiting).toBe(5);
    expect(res.json().dependencies.redis).toBe('ok');
  });

  it('GET /api/v1/health should degrade when redis is down', async () => {
    vi.mocked(redis.ping).mockRejectedValue(new Error('Connection refused'));
    // Mock ytdlp check to also fail
    const res = await app.inject({ method: 'GET', url: '/api/v1/health' });
    expect(res.json().status).toBe('degraded');
    expect(res.json().dependencies.redis).toBe('down');
  });
});

describe('Version Route', () => {
  let app: ReturnType<typeof Fastify>;

  beforeEach(async () => {
    app = await buildApp();
  });

  afterEach(async () => {
    await app.close();
  });

  it('GET /app/version should return version info', async () => {
    const res = await app.inject({ method: 'GET', url: '/app/version' });
    expect(res.statusCode).toBe(200);
    expect(res.json().version).toBeDefined();
    expect(res.json().minSupportedVersion).toBe('1.0.0');
    expect(res.json().force).toBe(false);
  });
});
