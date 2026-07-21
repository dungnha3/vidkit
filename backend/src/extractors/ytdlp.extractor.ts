import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import { mkdtemp, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { env } from '../config/env.js';
import type { ExtractFormat, ExtractPayload, ExtractionStrategy } from '../types/extract.types.js';

const execFileAsync = promisify(execFile);

const YTDLP_TIMEOUT_MS = 30_000; // per CORE_SYSTEM_SPEC.md
const MAX_BUFFER = 16 * 1024 * 1024; // bounded maxBuffer

export class YtdlpError extends Error {
  constructor(
    public readonly code: 'YTDLP_TIMEOUT' | 'YTDLP_FAILED' | 'NO_MEDIA_FOUND',
    message: string,
  ) {
    super(message);
    this.name = 'YtdlpError';
  }
}

interface YtdlpFormat {
  format_id?: string;
  ext?: string;
  url?: string;
  filesize?: number | null;
  filesize_approx?: number | null;
  protocol?: string;
  height?: number | null;
  format_note?: string;
  vcodec?: string;
  acodec?: string;
}

interface YtdlpJson {
  title?: string;
  thumbnail?: string;
  duration?: number;
  url?: string;
  ext?: string;
  formats?: YtdlpFormat[];
}

function normalizeFormat(f: YtdlpFormat): ExtractFormat | null {
  if (!f.url) return null;
  const isHLS = f.protocol === 'm3u8' || f.protocol === 'm3u8_native' || f.ext === 'm3u8';
  const quality = f.format_note ?? (f.height ? `${f.height}p` : (f.format_id ?? 'unknown'));
  return {
    quality,
    ext: f.ext ?? (isHLS ? 'm3u8' : 'mp4'),
    url: f.url,
    size: f.filesize ?? f.filesize_approx ?? null,
    isHLS,
  };
}

/**
 * Run yt-dlp --dump-json with execFile (never a shell string).
 * When cookies are provided they are written to a temp file removed after the job.
 */
export async function extractWithYtdlp(
  url: string,
  strategy: ExtractionStrategy,
  cookies?: string,
): Promise<ExtractPayload> {
  let cookieDir: string | null = null;
  const args = ['--dump-json', '--no-warnings', '--no-playlist'];

  try {
    if (strategy === 'ytdlp_with_cookies' && cookies) {
      cookieDir = await mkdtemp(join(tmpdir(), 'ytdlp-'));
      const cookieFile = join(cookieDir, 'cookies.txt');
      await writeFile(cookieFile, toNetscapeCookies(url, cookies), 'utf8');
      args.push('--cookies', cookieFile);
    }
    args.push(url);

    const { stdout } = await execFileAsync(env.YTDLP_PATH, args, {
      timeout: YTDLP_TIMEOUT_MS,
      maxBuffer: MAX_BUFFER,
    });

    const json = JSON.parse(stdout) as YtdlpJson;
    const formats: ExtractFormat[] = [];

    if (Array.isArray(json.formats)) {
      for (const f of json.formats) {
        const nf = normalizeFormat(f);
        if (nf) formats.push(nf);
      }
    } else if (json.url) {
      const single = normalizeFormat({ url: json.url, ...(json.ext ? { ext: json.ext } : {}) });
      if (single) formats.push(single);
    }

    if (formats.length === 0) {
      throw new YtdlpError('NO_MEDIA_FOUND', 'yt-dlp returned no downloadable formats');
    }

    return {
      title: json.title ?? 'Untitled',
      thumbnail: json.thumbnail ?? null,
      duration: json.duration ?? null,
      strategy,
      formats,
    };
  } catch (err: unknown) {
    if (err instanceof YtdlpError) throw err;
    const e = err as { killed?: boolean; signal?: string; code?: string };
    if (e.killed || e.signal === 'SIGTERM' || e.code === 'ETIMEDOUT') {
      throw new YtdlpError('YTDLP_TIMEOUT', 'yt-dlp timed out');
    }
    throw new YtdlpError('YTDLP_FAILED', 'yt-dlp failed to extract media');
  } finally {
    if (cookieDir) {
      await rm(cookieDir, { recursive: true, force: true });
    }
  }
}

/** Convert a raw "k=v; k2=v2" cookie header into Netscape cookie file format. */
function toNetscapeCookies(url: string, cookieHeader: string): string {
  let domain = '';
  try {
    domain = new URL(url).hostname;
  } catch {
    domain = '';
  }
  const lines = ['# Netscape HTTP Cookie File'];
  for (const part of cookieHeader.split(';')) {
    const idx = part.indexOf('=');
    if (idx <= 0) continue;
    const name = part.slice(0, idx).trim();
    const value = part.slice(idx + 1).trim();
    if (!name) continue;
    lines.push([`.${domain}`, 'TRUE', '/', 'TRUE', '0', name, value].join('\t'));
  }
  return `${lines.join('\n')}\n`;
}
