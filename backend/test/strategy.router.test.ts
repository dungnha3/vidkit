import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';

// --- Mocks ---

vi.mock('../src/extractors/ytdlp.extractor.js', () => ({
  extractWithYtdlp: vi.fn(),
  YtdlpError: class YtdlpError extends Error {
    constructor(public code: string, message: string) {
      super(message);
      this.name = 'YtdlpError';
    }
  },
}));

vi.mock('../src/extractors/html.extractor.js', () => ({
  extractWithHtml: vi.fn(),
  HtmlParseError: class HtmlParseError extends Error {
    constructor(public code: string, message: string) {
      super(message);
      this.name = 'HtmlParseError';
    }
  },
}));

import { runStrategy, ExtractError } from '../src/extractors/strategy.router.js';
import { extractWithYtdlp } from '../src/extractors/ytdlp.extractor.js';
import { extractWithHtml } from '../src/extractors/html.extractor.js';

const mockPayload = {
  title: 'Test Video',
  thumbnail: null,
  duration: 42,
  strategy: 'ytdlp',
  formats: [{ quality: '720p', ext: 'mp4', url: 'https://cdn/v.mp4', isHLS: false }],
};

describe('Strategy Router', () => {
  beforeEach(() => {
    vi.mocked(extractWithYtdlp).mockReset();
    vi.mocked(extractWithHtml).mockReset();
  });
  afterEach(() => vi.clearAllMocks());

  describe('blocked strategy', () => {
    it('should throw DOMAIN_BLOCKED for blocked strategy', async () => {
      await expect(
        runStrategy({ url: 'https://youtube.com/watch?v=x', host: 'youtube.com', strategy: 'blocked' }),
      ).rejects.toThrow(ExtractError);

      await expect(
        runStrategy({ url: 'https://youtube.com/watch?v=x', host: 'youtube.com', strategy: 'blocked' }),
      ).rejects.toMatchObject({ code: 'DOMAIN_BLOCKED' });
    });
  });

  describe('direct_url strategy', () => {
    it('should return a payload for direct URLs', async () => {
      const result = await runStrategy({
        url: 'https://cdn.example.com/video.mp4',
        host: 'example.com',
        strategy: 'direct_url',
      });
      expect(result.strategy).toBe('direct_url');
      expect(result.formats).toHaveLength(1);
      expect(result.formats[0]?.url).toBe('https://cdn.example.com/video.mp4');
      expect(result.formats[0]?.ext).toBe('mp4');
    });

    it('should detect HLS from direct .m3u8 URLs', async () => {
      const result = await runStrategy({
        url: 'https://cdn.example.com/stream.m3u8',
        host: 'example.com',
        strategy: 'direct_url',
      });
      expect(result.formats[0]?.isHLS).toBe(true);
      expect(result.formats[0]?.ext).toBe('m3u8');
    });

    it('should return title as Untitled for direct URLs', async () => {
      const result = await runStrategy({
        url: 'https://cdn.example.com/video.mp4',
        host: 'example.com',
        strategy: 'direct_url',
      });
      expect(result.title).toBe('Untitled');
    });
  });

  describe('ytdlp strategy', () => {
    it('should delegate to extractWithYtdlp', async () => {
      vi.mocked(extractWithYtdlp).mockResolvedValue(mockPayload);
      const result = await runStrategy({
        url: 'https://example.com/video',
        host: 'example.com',
        strategy: 'ytdlp',
      });
      expect(result).toEqual(mockPayload);
      expect(extractWithYtdlp).toHaveBeenCalledWith('https://example.com/video', 'ytdlp', undefined);
    });

    it('should pass cookies for ytdlp_with_cookies', async () => {
      vi.mocked(extractWithYtdlp).mockResolvedValue(mockPayload);
      await runStrategy({
        url: 'https://example.com/video',
        host: 'example.com',
        strategy: 'ytdlp_with_cookies',
        cookies: 'session=abc',
      });
      expect(extractWithYtdlp).toHaveBeenCalledWith('https://example.com/video', 'ytdlp_with_cookies', 'session=abc');
    });

    it('should wrap YtdlpError into ExtractError', async () => {
      const { YtdlpError } = await import('../src/extractors/ytdlp.extractor.js');
      vi.mocked(extractWithYtdlp).mockRejectedValue(new YtdlpError('YTDLP_TIMEOUT', 'timed out'));
      await expect(
        runStrategy({ url: 'https://example.com/video', host: 'example.com', strategy: 'ytdlp' }),
      ).rejects.toMatchObject({ code: 'YTDLP_TIMEOUT' });
    });
  });

  describe('html_parse strategy (default)', () => {
    it('should try html extraction first, then fallback to ytdlp', async () => {
      vi.mocked(extractWithHtml).mockRejectedValue(
        new (await import('../src/extractors/html.extractor.js')).HtmlParseError('NO_MEDIA_FOUND', 'no media'),
      );
      vi.mocked(extractWithYtdlp).mockResolvedValue(mockPayload);

      const result = await runStrategy({
        url: 'https://example.com/video',
        host: 'example.com',
        strategy: 'html_parse',
      });
      expect(result).toEqual(mockPayload);
      expect(extractWithHtml).toHaveBeenCalledOnce();
      expect(extractWithYtdlp).toHaveBeenCalledOnce();
    });

    it('should propagate NETWORK_ERROR from html extraction without fallback', async () => {
      const { HtmlParseError } = await import('../src/extractors/html.extractor.js');
      vi.mocked(extractWithHtml).mockRejectedValue(new HtmlParseError('NETWORK_ERROR', 'network failed'));

      await expect(
        runStrategy({ url: 'https://example.com/video', host: 'example.com', strategy: 'html_parse' }),
      ).rejects.toMatchObject({ code: 'NETWORK_ERROR' });

      expect(extractWithYtdlp).not.toHaveBeenCalled();
    });

    it('should default to html_parse when no strategy is provided', async () => {
      vi.mocked(extractWithHtml).mockResolvedValue(mockPayload);
      const result = await runStrategy({
        url: 'https://example.com/video',
        host: 'example.com',
      });
      expect(result).toEqual(mockPayload);
      expect(extractWithHtml).toHaveBeenCalled();
    });
  });

  describe('error handling', () => {
    it('should wrap YtdlpError thrown from html_parse fallback correctly', async () => {
      const { HtmlParseError } = await import('../src/extractors/html.extractor.js');
      const { YtdlpError } = await import('../src/extractors/ytdlp.extractor.js');
      vi.mocked(extractWithHtml).mockRejectedValue(new HtmlParseError('NO_MEDIA_FOUND', 'no media'));
      vi.mocked(extractWithYtdlp).mockRejectedValue(new YtdlpError('YTDLP_FAILED', 'yt-dlp failed'));

      await expect(
        runStrategy({ url: 'https://example.com', host: 'example.com', strategy: 'html_parse' }),
      ).rejects.toMatchObject({ code: 'YTDLP_FAILED' });
    });

    it('should wrap unknown errors as INTERNAL_SERVER_ERROR', async () => {
      vi.mocked(extractWithYtdlp).mockRejectedValue(new Error('Something completely unexpected'));

      await expect(
        runStrategy({ url: 'https://example.com/video', host: 'example.com', strategy: 'ytdlp' }),
      ).rejects.toMatchObject({ code: 'INTERNAL_SERVER_ERROR' });
    });
  });
});
