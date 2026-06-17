import type { ExtractionStrategy } from '../types/extract.types.js';

/**
 * Default blocked domains per CORE_SYSTEM_SPEC.md policy gate.
 * YouTube and major DRM/streaming services are blocked by default.
 */
export const DEFAULT_BLOCKED_DOMAINS: readonly string[] = [
  'youtube.com',
  'youtu.be',
  'music.youtube.com',
  'netflix.com',
  'disneyplus.com',
  'primevideo.com',
  'spotify.com',
];

/** yt-dlp friendly sites. */
const YTDLP_DOMAINS: readonly string[] = ['tiktok.com', 'twitter.com', 'x.com', 'vimeo.com'];

/** Sites that usually need a WebView session cookie. */
const COOKIE_DOMAINS: readonly string[] = ['instagram.com', 'facebook.com', 'fb.watch'];

/** Extract a normalized lowercase hostname from a URL. Returns null if invalid. */
export function getHostname(rawUrl: string): string | null {
  try {
    const u = new URL(rawUrl);
    if (u.protocol !== 'http:' && u.protocol !== 'https:') return null;
    return u.hostname.toLowerCase().replace(/^www\./, '');
  } catch {
    return null;
  }
}

function hostMatches(host: string, domain: string): boolean {
  return host === domain || host.endsWith(`.${domain}`);
}

/**
 * Returns true if the host is blocked by policy.
 * `extra` is a comma-separated list from Remote Config (blocked_domains_extra).
 */
export function isBlockedDomain(host: string, extra: readonly string[] = []): boolean {
  const all = [...DEFAULT_BLOCKED_DOMAINS, ...extra];
  return all.some((d) => d.length > 0 && hostMatches(host, d));
}

/** Pick a default extraction strategy for a host. */
export function resolveStrategy(host: string, extra: readonly string[] = []): ExtractionStrategy {
  if (isBlockedDomain(host, extra)) return 'blocked';
  if (COOKIE_DOMAINS.some((d) => hostMatches(host, d))) return 'ytdlp_with_cookies';
  if (YTDLP_DOMAINS.some((d) => hostMatches(host, d))) return 'ytdlp';
  return 'html_parse';
}
