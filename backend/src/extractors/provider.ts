import axios from 'axios';
import { LRUCache } from 'lru-cache';
import { env } from '../config/env.js';
import { logger } from '../logger.js';

interface ExtractorBundle {
  version: string;
  createdAt: string;
  modules: Record<string, string>; // name -> base64 content
}

const cache = new LRUCache<string, ExtractorBundle>({
  max: 5, // Keep the last 5 bundles in memory
  ttl: 1000 * 60 * 15, // 15 minutes
});

const BUNDLE_URL = env.EXTRACTOR_BUNDLE_URL;

async function fetchLatestBundle(): Promise<ExtractorBundle | null> {
  if (!BUNDLE_URL) {
    logger.warn({ event: 'extractor_provider_skip', reason: 'BUNDLE_URL not set' });
    return null;
  }

  try {
    const { data } = await axios.get<ExtractorBundle>(BUNDLE_URL, { timeout: 10_000 });
    if (typeof data.version !== 'string' || !data.modules) {
      throw new Error('Invalid bundle format');
    }
    logger.info({ event: 'extractor_bundle_fetched', version: data.version });
    cache.set('latest', data);
    return data;
  } catch (err) {
    logger.error({ event: 'extractor_bundle_fetch_failed', message: (err as Error).message });
    return null;
  }
}

// Fetch bundle on startup and then periodically.
void fetchLatestBundle();
setInterval(fetchLatestBundle, 1000 * 60 * 5); // every 5 minutes

export async function getExtractorModule(domain: string): Promise<string | null> {
  let bundle = cache.get('latest');
  if (!bundle) {
    bundle = (await fetchLatestBundle()) ?? undefined;
  }
  if (!bundle) return null;

  // Return specific module if it exists, otherwise the default.
  return bundle.modules[domain] ?? bundle.modules['default'] ?? null;
}
