import type { FastifyPluginAsyncTypebox } from '@fastify/type-provider-typebox';
import { ExtractRequestSchema } from '../types/api.types.js';
import { errorResponse } from '../types/api.types.js';
import { getHostname, isBlockedDomain, resolveStrategy } from '../config/domain-rules.js';
import { getCached } from '../cache/redis.client.js';
import { extractQueue } from '../queue/extract.queue.js';
import { verifyAppCheck } from '../middleware/app-check.js';
import type { ExtractPayload } from '../types/extract.types.js';

export const extractRoute: FastifyPluginAsyncTypebox = async (fastify) => {
  fastify.post(
    '/extract',
    { schema: { body: ExtractRequestSchema }, preHandler: verifyAppCheck },
    async (request, reply) => {
      const { url, cookies, referer, userAgent } = request.body;

      const host = getHostname(url);
      if (!host) {
        return reply.code(400).send(errorResponse('BAD_REQUEST', 'URL không hợp lệ.'));
      }

      if (isBlockedDomain(host)) {
        return reply
          .code(403)
          .send(errorResponse('DOMAIN_BLOCKED', 'Trang này không được hỗ trợ.'));
      }

      // Cache hit -> return completed payload immediately (200).
      const cached = await getCached<ExtractPayload>(url);
      if (cached) {
        return reply.code(200).send({ jobId: null, ...cached });
      }

      const strategy = resolveStrategy(host);
      const job = await extractQueue.add('extract', {
        url,
        host,
        strategy,
        ...(cookies ? { cookies } : {}),
        ...(referer ? { referer } : {}),
        ...(userAgent ? { userAgent } : {}),
      });

      return reply.code(202).send({ jobId: job.id });
    },
  );
};
