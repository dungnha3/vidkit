import axios from 'axios';
import * as cheerio from 'cheerio';
import type { ExtractFormat, ExtractPayload } from '../types/extract.types.js';

const REQUEST_TIMEOUT_MS = 15_000;
const MAX_CONTENT_LENGTH = 8 * 1024 * 1024;

export class HtmlParseError extends Error {
  constructor(
    public readonly code: 'NO_MEDIA_FOUND' | 'PARSE_FAILED' | 'NETWORK_ERROR',
    message: string,
  ) {
    super(message);
    this.name = 'HtmlParseError';
  }
}

function resolveUrl(base: string, candidate: string): string | null {
  try {
    return new URL(candidate, base).toString();
  } catch {
    return null;
  }
}

function extToFormat(url: string): ExtractFormat | null {
  // Strip query string and fragment before extension detection
  const lower = url.split('?')[0]?.split('#')[0]?.toLowerCase() ?? '';
  const isHLS = lower.endsWith('.m3u8');
  const ext = isHLS ? 'm3u8' : (lower.split('.').pop() ?? 'mp4');
  return { quality: 'source', ext, url, size: null, isHLS };
}

/**
 * Server-side generic HTML parse: read <video>/<source> and og:video meta.
 * Used as a fallback for generic pages before yt-dlp.
 */
export async function extractWithHtml(url: string, userAgent?: string): Promise<ExtractPayload> {
  let html: string;
  try {
    const res = await axios.get<string>(url, {
      timeout: REQUEST_TIMEOUT_MS,
      maxContentLength: MAX_CONTENT_LENGTH,
      responseType: 'text',
      ...(userAgent ? { headers: { 'user-agent': userAgent } } : {}),
      validateStatus: (s) => s >= 200 && s < 400,
    });
    html = res.data;
  } catch {
    throw new HtmlParseError('NETWORK_ERROR', 'Failed to fetch target page');
  }

  let $: cheerio.CheerioAPI;
  try {
    $ = cheerio.load(html);
  } catch {
    throw new HtmlParseError('PARSE_FAILED', 'Failed to parse HTML');
  }

  const candidates = new Set<string>();
  $('video[src]').each((_, el) => {
    const src = $(el).attr('src');
    if (src) candidates.add(src);
  });
  $('video source[src], source[src]').each((_, el) => {
    const src = $(el).attr('src');
    if (src) candidates.add(src);
  });
  $('meta[property="og:video"], meta[property="og:video:url"], meta[property="og:video:secure_url"]').each(
    (_, el) => {
      const c = $(el).attr('content');
      if (c) candidates.add(c);
    },
  );

  const formats: ExtractFormat[] = [];
  for (const c of candidates) {
    const abs = resolveUrl(url, c);
    if (!abs) continue;
    const fmt = extToFormat(abs);
    if (fmt) formats.push(fmt);
  }

  if (formats.length === 0) {
    throw new HtmlParseError('NO_MEDIA_FOUND', 'No media found in page HTML');
  }

  const title = $('meta[property="og:title"]').attr('content') ?? $('title').first().text() ?? 'Untitled';
  const thumbnail = $('meta[property="og:image"]').attr('content') ?? null;

  return {
    title: title.trim() || 'Untitled',
    thumbnail,
    duration: null,
    strategy: 'html_parse',
    formats,
  };
}
