import type { FastifyPluginAsyncTypebox } from '@fastify/type-provider-typebox';
import { ResultParamsSchema, errorResponse, type ErrorCode } from '../types/api.types.js';
import { extractQueue } from '../queue/extract.queue.js';
import { verifyAppCheck } from '../middleware/app-check.js';
import type { ExtractPayload } from '../types/extract.types.js';

export const resultRoute: FastifyPluginAsyncTypebox = async (fastify) => {
  fastify.get(
    '/result/:jobId',
    { schema: { params: ResultParamsSchema }, preHandler: verifyAppCheck },
    async (request, reply) => {
      const { jobId } = request.params;
      const job = await extractQueue.getJob(jobId);

      if (!job) {
        return reply
          .code(404)
          .send(errorResponse('BAD_REQUEST', 'Job không tồn tại hoặc đã hết hạn.'));
      }

      const state = await job.getState();

      switch (state) {
        case 'completed': {
          const payload = job.returnvalue as ExtractPayload;
          return reply.code(200).send({ status: 'completed', ...payload });
        }
        case 'failed': {
          const reason = job.failedReason ?? '';
          const code = extractCode(reason);
          return reply.code(200).send(errorResponse(code, mapMessage(code)));
        }
        case 'active':
          return reply.code(200).send({ status: 'active' });
        default:
          return reply.code(200).send({ status: 'waiting' });
      }
    },
  );
};

function extractCode(reason: string): ErrorCode {
  const codes: ErrorCode[] = [
    'DOMAIN_BLOCKED',
    'NO_MEDIA_FOUND',
    'YTDLP_TIMEOUT',
    'YTDLP_FAILED',
    'NETWORK_ERROR',
    'PARSE_FAILED',
  ];
  for (const c of codes) {
    if (reason.includes(c)) return c;
  }
  return 'INTERNAL_SERVER_ERROR';
}

function mapMessage(code: ErrorCode): string {
  switch (code) {
    case 'DOMAIN_BLOCKED':
      return 'Trang này không được hỗ trợ.';
    case 'NO_MEDIA_FOUND':
      return 'Không tìm thấy video có thể tải trên trang này.';
    case 'YTDLP_TIMEOUT':
      return 'Máy chủ phân tích quá thời gian.';
    case 'NETWORK_ERROR':
      return 'Kết nối mạng không ổn định.';
    default:
      return 'Đã xảy ra lỗi. Vui lòng thử lại.';
  }
}
