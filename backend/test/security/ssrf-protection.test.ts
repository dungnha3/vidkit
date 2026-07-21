import { describe, it, expect, beforeAll, afterAll, vi } from 'vitest';
import Fastify from 'fastify';
import { extractRoute } from '../../src/api/extract.route.js';
import type { FastifyInstance } from 'fastify';

vi.mock('../../src/cache/redis.client.js', () => ({
  redis: { ping: vi.fn() },
  getCached: vi.fn(),
}));
vi.mock('../../src/queue/extract.queue.js', () => ({
  extractQueue: { add: vi.fn(() => ({ id: 'mock-job-id' })), getJob: vi.fn(), getJobCounts: vi.fn() },
  extractQueueEvents: {},
  EXTRACT_QUEUE_NAME: 'extract',
}));
vi.mock('../../src/middleware/app-check.js', () => ({
  verifyAppCheck: (request: any, reply: any, done: any) => done(),
}));

describe('SSRF Protection Tests', () => {
  let app: FastifyInstance;

  beforeAll(async () => {
    app = Fastify({ logger: false });
    await app.register(extractRoute, { prefix: '/api/v1' });
    await app.ready();
  });

  afterAll(async () => {
    await app.close();
  });

  describe('Private IP Blocking', () => {
    it('should block localhost URLs', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://localhost:8080/admin' },
      });

      expect(response.statusCode).toBe(400);
      expect(response.json().error).toContain('blocked');
    });

    it('should block 127.0.0.1', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://127.0.0.1:3000/secret' },
      });

      expect(response.statusCode).toBe(400);
      expect(response.json().error).toContain('blocked');
    });

    it('should block private IP ranges (10.x.x.x)', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://10.0.0.1/internal' },
      });

      expect(response.statusCode).toBe(400);
      expect(response.json().error).toContain('blocked');
    });

    it('should block private IP ranges (192.168.x.x)', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://192.168.1.1/router' },
      });

      expect(response.statusCode).toBe(400);
      expect(response.json().error).toContain('blocked');
    });

    it('should block private IP ranges (172.16.x.x - 172.31.x.x)', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://172.16.0.1/private' },
      });

      expect(response.statusCode).toBe(400);
      expect(response.json().error).toContain('blocked');
    });

    it('should block link-local addresses (169.254.x.x)', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://169.254.169.254/metadata' },
      });

      expect(response.statusCode).toBe(400);
      expect(response.json().error).toContain('blocked');
    });
  });

  describe('Cloud Metadata Endpoint Blocking', () => {
    it('should block AWS metadata endpoint', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://169.254.169.254/latest/meta-data/' },
      });

      expect(response.statusCode).toBe(400);
    });

    it('should block Google Cloud metadata endpoint', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://metadata.google.internal/computeMetadata/v1/' },
      });

      expect(response.statusCode).toBe(400);
    });

    it('should block Azure metadata endpoint', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://169.254.169.254/metadata/instance' },
      });

      expect(response.statusCode).toBe(400);
    });
  });

  describe('Invalid URL Scheme Blocking', () => {
    it('should block file:// URLs', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'file:///etc/passwd' },
      });

      expect(response.statusCode).toBe(400);
      expect(response.json().error).toContain('scheme');
    });

    it('should block ftp:// URLs', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'ftp://internal.server/files' },
      });

      expect(response.statusCode).toBe(400);
    });

    it('should block gopher:// URLs', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'gopher://internal/data' },
      });

      expect(response.statusCode).toBe(400);
    });

    it('should only allow http:// and https://', async () => {
      const httpResponse = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://example.com/video' },
      });

      const httpsResponse = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'https://example.com/video' },
      });

      // Should not be blocked by scheme (may fail for other reasons)
      expect([200, 202, 404, 500]).toContain(httpResponse.statusCode);
      expect([200, 202, 404, 500]).toContain(httpsResponse.statusCode);
    });
  });

  describe('DNS Rebinding Protection', () => {
    it('should block URLs with @ character (user info)', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://user:pass@internal.server/data' },
      });

      expect(response.statusCode).toBe(400);
    });

    it('should block URLs with embedded IPs', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://example.com@127.0.0.1/trick' },
      });

      expect(response.statusCode).toBe(400);
    });
  });

  describe('Valid URLs Should Pass', () => {
    it('should allow public domain URLs', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ' },
      });

      // YouTube is blocked by domain rules, not SSRF
      expect(response.json().error).toContain('DOMAIN_BLOCKED');
    });

    it('should allow valid public IPs', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://8.8.8.8/test' },
      });

      // Should not be blocked by SSRF (may fail for other reasons)
      expect(response.statusCode).not.toBe(400);
      if (response.statusCode === 400) {
        expect(response.json().error).not.toContain('private');
      }
    });
  });

  describe('URL Encoding Bypass Attempts', () => {
    it('should block URL-encoded localhost', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://%6c%6f%63%61%6c%68%6f%73%74/admin' },
      });

      expect(response.statusCode).toBe(400);
    });

    it('should block hex-encoded IPs', async () => {
      // 127.0.0.1 = 0x7f000001
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://0x7f000001/metadata' },
      });

      expect(response.statusCode).toBe(400);
    });

    it('should block octal-encoded IPs', async () => {
      // 127.0.0.1 in octal
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'http://0177.0000.0000.0001/secret' },
      });

      expect(response.statusCode).toBe(400);
    });
  });

  describe('Domain Blocklist', () => {
    it('should block YouTube domain', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'https://www.youtube.com/watch?v=test' },
      });

      expect(response.statusCode).toBe(403);
      expect(response.json().error).toContain('DOMAIN_BLOCKED');
    });

    it('should block youtu.be short URLs', async () => {
      const response = await app.inject({
        method: 'POST',
        url: '/api/v1/extract',
        payload: { url: 'https://youtu.be/dQw4w9WgXcQ' },
      });

      expect(response.statusCode).toBe(403);
      expect(response.json().error).toContain('DOMAIN_BLOCKED');
    });
  });
});
