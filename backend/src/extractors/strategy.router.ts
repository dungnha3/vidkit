import type { ExtractPayload } from '../types/extract.types.js';
import type { ExtractJobData } from '../types/extract.types.js';
import { extractWithYtdlp, YtdlpError } from './ytdlp.extractor.js';
import { extractHls } from './hls.extractor.js';
import { extractWithHtml, HtmlParseError } from './html.extractor.js';
import type { ErrorCode } from '../types/api.types.js';

export class ExtractError extends Error {
  constructor(
    public readonly code: ErrorCode,
    message: string,
  ) {
    super(message);
    this.name = 'ExtractError';
  }
}

/**
 * Route an extraction job to the correct strategy.
 * `html_parse` falls back to `ytdlp` if no media is found in the page HTML.
 */
export async function runStrategy(job: ExtractJobData): Promise<ExtractPayload> {
  try {
    switch (job.strategy) {
      case 'blocked':
        throw new ExtractError('DOMAIN_BLOCKED', 'Domain blocked by policy');

      case 'ytdlp':
      case 'ytdlp_with_cookies':
        return await extractWithYtdlp(job.url, job.strategy, job.cookies);

      case 'direct_url':
        return {
          title: 'Untitled',
          thumbnail: null,
          duration: null,
          strategy: 'direct_url',
          formats: [
            {
              quality: 'source',
              ext: job.url.toLowerCase().includes('.m3u8') ? 'm3u8' : 'mp4',
              url: job.url,
              size: null,
              isHLS: job.url.toLowerCase().includes('.m3u8'),
            },
          ],
        };

      case 'hls_merge':
        return await extractHls(job.url);

      case 'html_parse':
      default:
        try {
          return await extractWithHtml(job.url, job.userAgent);
        } catch (htmlErr) {
          if (htmlErr instanceof HtmlParseError && htmlErr.code === 'NETWORK_ERROR') {
            throw new ExtractError('NETWORK_ERROR', htmlErr.message);
          }
          // Fall back to yt-dlp for generic pages.
          return await extractWithYtdlp(job.url, 'ytdlp', job.cookies);
        }
    }
  } catch (err) {
    if (err instanceof ExtractError) throw err;
    if (err instanceof YtdlpError) throw new ExtractError(err.code, err.message);
    if (err instanceof HtmlParseError) throw new ExtractError(err.code, err.message);
    throw new ExtractError('INTERNAL_SERVER_ERROR', 'Unexpected extraction failure');
  }
}
