import { describe, it, expect } from 'vitest';
import {
  getHostname,
  isBlockedDomain,
  resolveStrategy,
  DEFAULT_BLOCKED_DOMAINS,
} from '../src/config/domain-rules.js';

describe('getHostname', () => {
  it('strips www and lowercases', () => {
    expect(getHostname('https://WWW.Example.com/path?a=1')).toBe('example.com');
  });

  it('rejects non-http(s) protocols', () => {
    expect(getHostname('ftp://example.com')).toBeNull();
    expect(getHostname('javascript:alert(1)')).toBeNull();
  });

  it('returns null for invalid urls', () => {
    expect(getHostname('not a url')).toBeNull();
  });
});

describe('isBlockedDomain', () => {
  it('blocks all default blacklisted domains', () => {
    for (const d of DEFAULT_BLOCKED_DOMAINS) {
      expect(isBlockedDomain(d)).toBe(true);
    }
  });

  it('blocks subdomains of blacklisted domains', () => {
    expect(isBlockedDomain('m.youtube.com')).toBe(true);
    expect(isBlockedDomain('open.spotify.com')).toBe(true);
  });

  it('does not block allowed domains', () => {
    expect(isBlockedDomain('tiktok.com')).toBe(false);
    expect(isBlockedDomain('example.com')).toBe(false);
  });

  it('honours extra blocked domains from remote config', () => {
    expect(isBlockedDomain('blocked.test', ['blocked.test'])).toBe(true);
  });

  it('ignores empty extra entries', () => {
    expect(isBlockedDomain('example.com', [''])).toBe(false);
  });
});

describe('resolveStrategy', () => {
  it('returns blocked for blacklisted domains', () => {
    expect(resolveStrategy('youtube.com')).toBe('blocked');
  });

  it('uses cookies for instagram/facebook', () => {
    expect(resolveStrategy('instagram.com')).toBe('ytdlp_with_cookies');
    expect(resolveStrategy('facebook.com')).toBe('ytdlp_with_cookies');
  });

  it('uses ytdlp for tiktok/vimeo/twitter', () => {
    expect(resolveStrategy('tiktok.com')).toBe('ytdlp');
    expect(resolveStrategy('vimeo.com')).toBe('ytdlp');
    expect(resolveStrategy('x.com')).toBe('ytdlp');
  });

  it('defaults generic pages to html_parse', () => {
    expect(resolveStrategy('example.com')).toBe('html_parse');
  });
});
