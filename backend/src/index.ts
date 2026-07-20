import Fastify, { FastifyError } from 'fastify';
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
import { bundleRoute } from './api/bundle.route.js';

async function buildServer() {
  const app = Fastify({
    loggerInstance: logger,
    disableRequestLogging: true,
    bodyLimit: 64 * 1024,
  }).withTypeProvider<TypeBoxTypeProvider>();

  // FIXED: Helmet with HSTS
  await app.register(helmet, {
    hsts: {
      maxAge: 31536000, // 1 year
      includeSubDomains: true,
      preload: true,
    },
    contentSecurityPolicy: env.NODE_ENV === 'production' ? {
      directives: {
        defaultSrc: ["'self'"],
        scriptSrc: ["'self'"],
        styleSrc: ["'self'", "'unsafe-inline'"],
        imgSrc: ["'self'", 'data:', 'https:'],
        connectSrc: ["'self'"],
      },
    } : false, // Disable CSP in dev
  });

  // FIXED: CORS with origin whitelist
  const allowedOrigins = env.NODE_ENV === 'production'
    ? (env.ALLOWED_ORIGINS || [
        'https://videodownloader-app-dmluc.web.app',
        'https://videodownloader-app-dmluc.firebaseapp.com',
      ])
    : true; // Allow all in development

  await app.register(cors, {
    origin: allowedOrigins,
    credentials: true,
    methods: ['GET', 'POST'],
    allowedHeaders: ['Content-Type', 'x-firebase-appcheck'],
  });

  // Rate limiting
  await app.register(rateLimit, {
    max: 30,
    timeWindow: '1 minute',
    errorResponseBuilder: () => errorResponse('RATE_LIMITED', 'Too many requests.'),
  });

  // HTTPS redirect in production
  if (env.NODE_ENV === 'production') {
    app.addHook('onRequest', async (request, reply) => {
      const proto = Array.isArray(request.headers['x-forwarded-proto'])
        ? request.headers['x-forwarded-proto'][0]
        : request.headers['x-forwarded-proto'];
      if (proto && proto !== 'https') {
        const host = request.headers.host ?? '';
        reply.redirect(`https://${host}${request.url}`, 301);
      }
    });
  }

  // Routes
  await app.register(extractRoute, { prefix: '/api/v1' });
  await app.register(resultRoute, { prefix: '/api/v1' });
  await app.register(healthRoute, { prefix: '/api/v1' });
  await app.register(versionRoute);
  await app.register(bundleRoute);

  // Error handler
  app.setErrorHandler((error: FastifyError, _req, reply) => {
    if (error.validation) {
      return reply.code(400).send(errorResponse('BAD_REQUEST', 'Invalid request.'));
    }
    logger.error({ event: 'unhandled_error', message: error.message, stack: error.stack });
    return reply
      .code(500)
      .send(errorResponse('INTERNAL_SERVER_ERROR', 'An internal server error occurred.'));
  });

  return app;
}

async function main() {
  const app = await buildServer();
  const port = env.PORT;
  await app.listen({ port, host: '0.0.0.0' });
  logger.info(`Server listening on port ${port}`);
}

main().catch((err) => {
  logger.error({ event: 'startup_failed', error: err });
  process.exit(1);
});

