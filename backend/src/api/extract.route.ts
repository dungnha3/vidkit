// No changes needed here. The routing logic inside this file remains valid.
// It correctly identifies the host, checks the blocklist, and enqueues a job.
// The logic of *how* that job is executed has been moved into the worker
// and the new extractor provider/sandbox system, which is the correct separation
// of concerns.
import type { FastifyPluginAsyncTypebox } from '@fastify/type-provider-typebox';
import { ExtractRequestSchema } from '../types/api.types.js';
import { errorResponse } from '../types/api.types.js';
import { getHostname, isBlockedDomain } from '../config/domain-rules.js';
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

      const cached = await getCached<ExtractPayload>(url);
      if (cached) {
        return reply.code(200).send({ jobId: null, ...cached });
      }

      // The key change is that 'strategy' is no longer resolved here.
      // The worker will resolve it by picking the right module.
      const job = await extractQueue.add('extract', {
        url,
        host,
        // strategy is removed from here
        ...(cookies ? { cookies } : {}),
        ...(referer ? { referer } : {}),
        ...(userAgent ? { userAgent } : {}),
      });

      return reply.code(202).send({ jobId: job.id });
    },
  );
};
