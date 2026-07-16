import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';

// Mock env so no real yt-dlp path is required.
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

import { extractHls } from '../src/extractors/hls.extractor.js';
import { YtdlpError } from '../src/extractors/ytdlp.extractor.js';

function respondOnce(
  handler: () => { err?: unknown; stdout?: string },
) {
  execFileMock.mockImplementationOnce(
    (
      _f: string,
      _a: string[],
      _o: unknown,
      cb: (err: unknown, res: { stdout: string; stderr: string }) => void,
    ) => {
      const { err, stdout } = handler();
      cb(err ?? null, { stdout: stdout ?? '', stderr: '' });
    },
  );
}

describe('extractHls', () => {
  beforeEach(() => execFileMock.mockReset());
  afterEach(() => vi.clearAllMocks());

  it('should run yt-dlp with merge-output-format mp4', async () => {
    respondOnce(() => ({}));

    const url = 'https://example.com/hls/playlist.m3u8';
    await extractHls(url);

    expect(execFileMock).toHaveBeenCalledOnce();
    const args = execFileMock.mock.calls[0][1] as string[];
    expect(args).toContain('--merge-output-format');
    const idx = args.indexOf('--merge-output-format');
    expect(args[idx + 1]).toBe('mp4');
    expect(args).toContain(url);
  });

  it('should return a single format with mp4 ext on success', async () => {
    respondOnce(() => ({}));

    const payload = await extractHls('https://example.com/hls/playlist.m3u8');

    expect(payload.title).toBe('HLS Media');
    expect(payload.thumbnail).toBeNull();
    expect(payload.duration).toBeNull();
    expect(payload.strategy).toBe('hls_merge');
    expect(payload.formats).toHaveLength(1);
    expect(payload.formats[0]?.quality).toBe('source');
    expect(payload.formats[0]?.ext).toBe('mp4');
    expect(payload.formats[0]?.isHLS).toBe(false);
  });

  it('should throw YTDLP_TIMEOUT on execFile timeout', async () => {
    respondOnce(() => ({ err: { killed: true, signal: 'SIGTERM' } }));

    await expect(
      extractHls('https://example.com/hls/playlist.m3u8'),
    ).rejects.toMatchObject({ code: 'YTDLP_TIMEOUT' });
  });

  it('should throw YTDLP_FAILED on execFile error', async () => {
    respondOnce(() => ({ err: new Error('ffmpeg not found') }));

    const err = await extractHls('https://example.com/hls/playlist.m3u8').catch(
      (e) => e,
    );
    expect(err).toBeInstanceOf(YtdlpError);
    expect((err as YtdlpError).code).toBe('YTDLP_FAILED');
  });
});
