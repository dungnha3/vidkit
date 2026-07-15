// vitest test for module execution
import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { readFile } from 'node:fs/promises';
import { join } from 'node:path';

// --- Mocking Dependencies ---

// Mock the provider to read from local files instead of fetching from a URL
vi.mock('../src/extractors/provider.js', async () => {
  const actual = await vi.importActual('../src/extractors/provider.js');
  return {
    ...actual,
    getExtractorModule: async (domain: string): Promise<string | null> => {
      const fileName = domain === 'tiktok.com' ? 'tiktok.extractor.js' : 'default.extractor.js';
      const filePath = join(__dirname, '..', 'extractors', fileName);
      try {
        const content = await readFile(filePath, 'utf-8');
        return Buffer.from(content).toString('base64');
      } catch {
        return null;
      }
    },
  };
});

// Mock the ytdlp-runner inside the context to return a predictable payload
vi.mock('../src/extractors/context.js', async () => {
    const actual = await vi.importActual('../src/extractors/context.js');
    return {
        ...actual,
        createExtractorContext: (jobData) => ({
            ...actual.createExtractorContext(jobData),
            runYtdlp: vi.fn().mockResolvedValue({
                title: 'Mocked YTDLP Title',
                strategy: 'ytdlp_mocked',
                formats: [{ quality: '720p', ext: 'mp4', url: 'http://mock.mp4', isHLS: false }],
            }),
        })
    }
});


// --- Test Suite ---

import { runInSandbox } from '../src/extractors/sandbox.js';
import { getExtractorModule } from '../src/extractors/provider.js';
import type { ExtractJobData } from '../src/types/extract.types.js';

describe('Backend Extractor Module Execution POC', () => {
  it('should load and execute the default module for a generic domain', async () => {
    const jobData: ExtractJobData = {
      url: 'http://example.com/video',
      host: 'example.com',
    };

    const moduleScript = await getExtractorModule(jobData.host);
    expect(moduleScript).not.toBeNull();

    // The default extractor uses cheerio, which is a real module.
    // For this POC, we are just confirming it can run without crashing.
    // It will fall through to the mocked yt-dlp runner.
    const result = await runInSandbox(moduleScript!, jobData);

    expect(result.title).toBe('Mocked YTDLP Title');
    expect(result.strategy).toBe('ytdlp_mocked');
  });

  it('should load and execute the specific tiktok module for a tiktok.com domain', async () => {
    const jobData: ExtractJobData = {
      url: 'http://tiktok.com/some/video',
      host: 'tiktok.com',
    };

    const moduleScript = await getExtractorModule(jobData.host);
    expect(moduleScript).not.toBeNull();

    const result = await runInSandbox(moduleScript!, jobData);

    expect(result.title).toBe('Mocked YTDLP Title');
    // The tiktok module should override the strategy
    expect(result.strategy).toBe('ytdlp_tiktok');
    expect(result.formats[0]?.url).toBe('http://mock.mp4');
  });

  it('should throw an error if module does not export an extract function', async () => {
    const jobData: ExtractJobData = { url: 'http://example.com', host: 'example.com' };
    const badScript = Buffer.from('module.exports = { not_extract: () => {} };').toString('base64');

    await expect(runInSandbox(badScript, jobData)).rejects.toThrow(
      'Extractor module must export an "extract" function.'
    );
  });
});
