import Fastify from 'fastify';
import cors from '@fastify/cors';
import helmet from '@fastify/helmet';
import rateLimit from '@fastify/rate-limit';
import { TypeBoxTypeProvider } from '@fastify/type-provider-typebox';
import { env } from './config/env.js';
import { logger } from './logger.js';
import { errorResponse } from './types/api.types.js';
import { extractRoute } from './api/extract.route.js';
import { resultRoute } from './api/result.route.js';
import { healthRoute } from './api/health.route.js';
import { versionRoute } from './api/version.route.js';
import { bundleRoute } from './api/bundle.route.js'; // Import the new route

async function buildServer() {
  const app = Fastify({
    logger,
    disableRequestLogging: true,
    bodyLimit: 64 * 1024,
  }).withTypeProvider<TypeBoxTypeProvider>();

  await app.register(helmet);
  await app.register(cors, { origin: true });
  await app.register(rateLimit, {
    max: 30,
    timeWindow: '1 minute',
    errorResponseBuilder: () => errorResponse('RATE_LIMITED', 'Quá giới hạn request.'),
  });

  await app.register(extractRoute, { prefix: '/api/v1' });
  await app.register(resultRoute, { prefix: '/api/v1' });
  await app.register(healthRoute, { prefix: '/api/v1' });
  await app.register(versionRoute);
  await app.register(bundleRoute); // Register the new bundle route

  app.setErrorHandler((error, _req, reply) => {
    if (error.validation) {
      return reply.code(400).send(errorResponse('BAD_REQUEST', 'Yêu cầu không hợp lệ.'));
    }
    logger.error({ event: 'unhandled_error', message: error.message, stack: error.stack });
    return reply
      .code(500)
      .send(errorResponse('INTERNAL_SERVER_ERROR', 'Đã xảy ra lỗi máy chủ.'));
  });

  return app;
}

async function main() {
  const app = await buildServer();
  try {
    await app.listen({ port: env.PORT, host: '0.0.0.0' });
    logger.info({ event: 'server_started', port: env.PORT });
  } catch (err) {
    logger.error({ event: 'server_start_failed', message: (err as Error).message });
    process.exit(1);
  }
}

void main();
