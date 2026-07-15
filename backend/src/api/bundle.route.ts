import type { FastifyPluginAsyncTypebox } from '@fastify/type-provider-typebox';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = join(fileURLToPath(import.meta.url), '..', '..');

// This serves the bundled extractor modules. In production, this would likely
// be served from a CDN and this endpoint might not be needed, but it's
// useful for local development and testing.
export const bundleRoute: FastifyPluginAsyncTypebox = async (fastify) => {
  // We need to register the static plugin to serve the file
  await fastify.register(import('@fastify/static'), {
    root: join(__dirname, 'dist'),
    prefix: '/public/',
  });

  fastify.get('/app/extractor-bundle/latest', async (_request, reply) => {
    // For simplicity, we redirect to a static file.
    // A more advanced version could query a database for the latest version.
    return reply.redirect('/public/extractor-bundle.json');
  });
};
