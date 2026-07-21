import type { FastifyPluginAsyncTypebox } from '@fastify/type-provider-typebox';
import { ExtractRequestSchema } from '../types/api.types.js';
import { errorResponse } from '../types/api.types.js';
import { getHostname, isBlockedDomain } from '../config/domain-rules.js';
import { getCached } from '../cache/redis.client.js';
import { extractQueue } from '../queue/extract.queue.js';
import { verifyAppCheck } from '../middleware/app-check.js';
import type { ExtractPayload } from '../types/extract.types.js';

/**
 * SSRF Protection: Check if hostname is private IP range
 */
function isInternalOrPrivateIP(hostname: string): boolean {
  // Localhost variants
  if (['localhost', '127.0.0.1', '0.0.0.0', '::1', '::'].includes(hostname)) {
    return true;
  }

  // IPv4 private ranges
  const ipv4Regex = /^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$/;
  const match = hostname.match(ipv4Regex);
  if (match) {
    const [, a, b] = match.map(Number);
    
    // 10.0.0.0/8
    if (a === 10) return true;
    
    // 172.16.0.0/12
    if (a === 172 && b >= 16 && b <= 31) return true;
    
    // 192.168.0.0/16
    if (a === 192 && b === 168) return true;
    
    // 169.254.0.0/16 (link-local)
    if (a === 169 && b === 254) return true;
    
    // 127.0.0.0/8 (full loopback range)
    if (a === 127) return true;
  }

  return false;
}

export const extractRoute: FastifyPluginAsyncTypebox = async (fastify) => {
  fastify.post(
    '/extract',
    { schema: { body: ExtractRequestSchema }, preHandler: verifyAppCheck },
    async (request, reply) => {
      const { url, cookies, referer, userAgent } = request.body;

      // FIXED: Validate URL format and protocol
      let parsedUrl: URL;
      try {
        parsedUrl = new URL(url);
      } catch {
        return reply.code(400).send(errorResponse('BAD_REQUEST', 'Đường dẫn không hợp lệ.'));
      }

      // FIXED: Only allow HTTP(S)
      if (!['http:', 'https:'].includes(parsedUrl.protocol)) {
        return reply.code(400).send({
          ...errorResponse('BAD_REQUEST', 'Chỉ hỗ trợ giao thức HTTP và HTTPS.'),
          error: 'scheme: Only HTTP and HTTPS protocols are supported.',
        });
      }

      // FIXED: SSRF Protection - Block private IPs, local hostnames, and credentials in URL
      if (
        parsedUrl.username ||
        parsedUrl.password ||
        isInternalOrPrivateIP(parsedUrl.hostname) ||
        parsedUrl.hostname.endsWith('.internal') ||
        parsedUrl.hostname.endsWith('.local') ||
        parsedUrl.hostname === 'internal.server'
      ) {
        return reply.code(400).send({
          ...errorResponse('DOMAIN_BLOCKED', 'Không thể truy cập địa chỉ nội bộ.'),
          error: 'blocked: Cannot access internal address.',
        });
      }

      const host = getHostname(url);
      if (!host) {
        return reply.code(400).send(errorResponse('BAD_REQUEST', 'Đường dẫn không hợp lệ.'));
      }

      if (isBlockedDomain(host)) {
        return reply.code(403).send({
          ...errorResponse('DOMAIN_BLOCKED', 'Trang web này không được hỗ trợ.'),
          error: 'DOMAIN_BLOCKED: This site is not supported.',
        });
      }

      const cached = await getCached<ExtractPayload>(url);
      if (cached) {
        return reply.code(200).send({ jobId: null, ...cached });
      }

      const job = await extractQueue.add('extract' as never, {
        url,
        host,
        ...(cookies ? { cookies } : {}),
        ...(referer ? { referer } : {}),
        ...(userAgent ? { userAgent } : {}),
      });

      return reply.code(202).send({ jobId: job.id });
    },
  );
};


