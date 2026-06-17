import type { FastifyPluginAsyncTypebox } from '@fastify/type-provider-typebox';
import { env } from '../config/env.js';

export const versionRoute: FastifyPluginAsyncTypebox = async (fastify) => {
  // MVP only checks compatibility; no self-update APK in CHPlay builds.
  fastify.get('/app/version', async () => ({
    version: env.APP_CURRENT_VERSION,
    minSupportedVersion: '1.0.0',
    force: false,
    message: null,
  }));
};
