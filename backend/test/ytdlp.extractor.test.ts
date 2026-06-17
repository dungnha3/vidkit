import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';

// Mock env so no real Redis/yt-dlp paths are required.
vi.mock('../src/config/env.js', () => ({
  env: {
    PORT: 3000,
    NODE_ENV: 'test',
    REDIS_URL: 'redis://localhost:6379',
    YTDLP_PATH: '/usr/local/bin/yt-dlp',
    FFMPEG_PATH: '/usr/bin/ffmpeg',
    APP_CURRENT_VERSION: '1.0.0',
    APP_CHECK_DISABLED: true,
  },
}));

const execFileMock = vi.fn();
vi.mock('node:child_process', () => ({
  execFile: (
    _file: string,
    _args: string[],
    _opts: unknown,
    cb: (err: unknown, res: { stdout: string; stderr: string }) => void,
  ) => execFileMock(_file, _args, _opts, cb),
}));

import { extractWithYtdlp, YtdlpError } from '../src/extractors/ytdlp.extractor.js';

function respondOnce(handler: () => { err?: unknown; stdout?: string }) {
  execFileMock.mockImplementationOnce(
    (_f: string, _a: string[], _o: unknown, cb: (err: unknown, res: { stdout: string; stderr: string }) => void) => {
      const { err, stdout } = handler();
      cb(err ?? null, { stdout: stdout ?? '', stderr: '' });
    },
  );
}

describe('extractWithYtdlp', () => {
  beforeEach(() => execFileMock.mockReset());
  afterEach(() => vi.clearAllMocks());

  it('normalizes formats from yt-dlp json', async () => {
    respondOnce(() => ({
      stdout: JSON.stringify({
        title: 'Sample',
        thumbnail: 'https://example.com/t.jpg',
        duration: 42,
        formats: [
          { format_id: '1', ext: 'mp4', url: 'https://cdn/v.mp4', height: 720, filesize: 1000 },
          { format_id: '2', ext: 'm3u8', url: 'https://cdn/v.m3u8', protocol: 'm3u8_native' },
        ],
      }),
    }));

    const payload = await extractWithYtdlp('https://tiktok.com/x', 'ytdlp');
    expect(payload.title).toBe('Sample');
    expect(payload.formats).toHaveLength(2);
    expect(payload.formats[0]?.quality).toBe('720p');
    expect(payload.formats[1]?.isHLS).toBe(true);
  });

  it('throws NO_MEDIA_FOUND when no usable formats', async () => {
    respondOnce(() => ({ stdout: JSON.stringify({ title: 'x', formats: [] }) }));
    await expect(extractWithYtdlp('https://tiktok.com/x', 'ytdlp')).rejects.toMatchObject({
      code: 'NO_MEDIA_FOUND',
    });
  });

  it('maps timeout errors to YTDLP_TIMEOUT', async () => {
    respondOnce(() => ({ err: { killed: true, signal: 'SIGTERM' } }));
    await expect(extractWithYtdlp('https://tiktok.com/x', 'ytdlp')).rejects.toMatchObject({
      code: 'YTDLP_TIMEOUT',
    });
  });

  it('maps generic failures to YTDLP_FAILED', async () => {
    respondOnce(() => ({ err: { code: 'EXIT', message: 'boom' } }));
    const err = await extractWithYtdlp('https://tiktok.com/x', 'ytdlp').catch((e) => e);
    expect(err).toBeInstanceOf(YtdlpError);
    expect((err as YtdlpError).code).toBe('YTDLP_FAILED');
  });
});
