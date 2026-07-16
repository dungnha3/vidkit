import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { env } from '../config/env.js';
import { YtdlpError } from './ytdlp.extractor.js';
import type { ExtractPayload } from '../types/extract.types.js';

const execFileAsync = promisify(execFile);

export const HLS_MERGE_TIMEOUT = 300_000; // 5 minutes
const MAX_BUFFER = 64 * 1024 * 1024; // 64 MB

/**
 * Download and merge an HLS stream (.m3u8) into a single MP4 file
 * using yt-dlp with --merge-output-format mp4.
 *
 * Creates a temp directory for the output, cleans it up on completion
 * or error.
 */
export async function extractHls(url: string): Promise<ExtractPayload> {
  const tmpDir = await mkdtemp(join(tmpdir(), 'hls-'));
  const outputPath = join(tmpDir, 'output.mp4');

  try {
    await execFileAsync(env.YTDLP_PATH, [
      '--merge-output-format', 'mp4',
      '-o', outputPath,
      url,
    ], {
      timeout: HLS_MERGE_TIMEOUT,
      maxBuffer: MAX_BUFFER,
    });

    return {
      title: 'HLS Media',
      thumbnail: null,
      duration: null,
      strategy: 'hls_merge',
      formats: [{
        quality: 'source',
        ext: 'mp4',
        url: outputPath,
        isHLS: false,
      }],
    };
  } catch (err: unknown) {
    if (err instanceof YtdlpError) throw err;
    const e = err as { killed?: boolean; signal?: string; code?: string };
    if (e.killed || e.signal === 'SIGTERM' || e.code === 'ETIMEDOUT') {
      throw new YtdlpError('YTDLP_TIMEOUT', 'HLS merge timed out');
    }
    throw new YtdlpError('YTDLP_FAILED', 'HLS merge failed');
  } finally {
    await rm(tmpDir, { recursive: true, force: true });
  }
}
