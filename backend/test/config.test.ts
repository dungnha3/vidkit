import { describe, it, expect } from 'vitest';
import { env as envSchema } from '../src/config/env.js';

describe('Environment Config Schema', () => {
  it('should export env with defaults', () => {
    expect(envSchema).toBeDefined();
    expect(envSchema.PORT).toBeDefined();
    expect(typeof envSchema.PORT).toBe('number');
  });
});

describe('Domain Rules - Additional Edge Cases', () => {
  it('should block all domains defined in DEFAULT_BLOCKED_DOMAINS', async () => {
    const { isBlockedDomain, DEFAULT_BLOCKED_DOMAINS } = await import('../src/config/domain-rules.js');
    for (const domain of DEFAULT_BLOCKED_DOMAINS) {
      expect(isBlockedDomain(domain), `Expected ${domain} to be blocked`).toBe(true);
    }
  });

  it('should not be case-sensitive when matching blocked domains', async () => {
    const { isBlockedDomain } = await import('../src/config/domain-rules.js');
    expect(isBlockedDomain('YOUTUBE.COM')).toBe(true);
    expect(isBlockedDomain('Netflix.COM')).toBe(true);
    expect(isBlockedDomain('DISNEYPLUS.com')).toBe(true);
  });

  it('should not block common video hosting sites', async () => {
    const { isBlockedDomain } = await import('../src/config/domain-rules.js');
    const allowed = ['vimeo.com', 'dailymotion.com', 'facebook.com', 'instagram.com',
      'twitter.com', 'x.com', 'tiktok.com', 'reddit.com', 'ted.com',
      'soundcloud.com', 'bandcamp.com', 'archive.org', 'liveleak.com',
      'rumble.com', 'odysee.com', 'bitchute.com', 'lbry.tv',
      'dropbox.com', 'mediafire.com', 'mega.nz', 'googleapis.com',
      'cloudfront.net', 'akamaihd.net'];

    for (const domain of allowed) {
      expect(isBlockedDomain(domain)).toBe(false);
    }
  });

  it('should handle empty input gracefully', async () => {
    const { getHostname, isBlockedDomain } = await import('../src/config/domain-rules.js');
    expect(getHostname('')).toBeNull();
    expect(getHostname('   ')).toBeNull();
    expect(isBlockedDomain('')).toBe(false);
  });

  it('should handle non-standard URL formats', async () => {
    const { getHostname } = await import('../src/config/domain-rules.js');
    expect(getHostname('HTTPS://WWW.YOUTUBE.COM/WATCH')).toBe('youtube.com');
    expect(getHostname('http://localhost:3000/test')).toBe('localhost');
    expect(getHostname('http://192.168.1.1:8080')).toBe('192.168.1.1');
    expect(getHostname('https://example.com:443/path?q=1#hash')).toBe('example.com');
    expect(getHostname('https://a.b.c.d.example.co.uk/path')).toBe('a.b.c.d.example.co.uk');
  });

  it('should support custom extra blocklist', async () => {
    const { isBlockedDomain } = await import('../src/config/domain-rules.js');
    expect(isBlockedDomain('custom-blocked.com', ['custom-blocked.com'])).toBe(true);
    expect(isBlockedDomain('not-blocked.com', ['custom-blocked.com'])).toBe(false);
    expect(isBlockedDomain('sub.custom-blocked.com', ['custom-blocked.com'])).toBe(true);
  });
});
