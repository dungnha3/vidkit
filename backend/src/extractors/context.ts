import axios from 'axios';
import * as cheerio from 'cheerio';
import { logger } from '../logger.js';
import type { ExtractJobData } from '../types/extract.types.js';
import { extractWithYtdlp as ytdlpRunner } from './ytdlp.extractor.js';

/**
 * Creates a context object with safe tools for extractor modules.
 * Used by the isolated-vm sandbox via Callback wrappers.
 */
export function createExtractorContext(jobData: ExtractJobData) {
  return {
    jobData,
    http: axios.create({ timeout: 15_000 }),
    cheerio,
    runYtdlp: (url: string, cookies?: string) => {
      return ytdlpRunner(url, 'ytdlp', cookies);
    },
    log: (level: 'info' | 'warn' | 'error', message: string, data?: object) => {
      logger[level]({ ...data, source: `extractor_module:${jobData.host}` }, message);
    },
  };
}
