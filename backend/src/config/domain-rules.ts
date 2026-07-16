// This file's `resolveStrategy` logic is now handled by the Extractor Provider.
// The domain blocklist is still valid and used.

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
  const normalizedHost = host.toLowerCase();
  const all = [...DEFAULT_BLOCKED_DOMAINS, ...extra];
  return all.some((d) => d.length > 0 && hostMatches(normalizedHost, d));
}
