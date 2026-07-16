import { describe, it, expect } from 'vitest';
import { getHostname, isBlockedDomain, DEFAULT_BLOCKED_DOMAINS } from '../src/config/domain-rules';

describe('Domain Rules', () => {

  describe('getHostname', () => {
    it('should extract and normalize hostname from various URLs', () => {
      expect(getHostname('https://www.youtube.com/watch?v=...')).toBe('youtube.com');
      expect(getHostname('http://youtu.be/123')).toBe('youtu.be');
      expect(getHostname('https://music.youtube.com')).toBe('music.youtube.com');
      expect(getHostname('http://example.com')).toBe('example.com');
    });

    it('should return null for invalid URLs', () => {
      expect(getHostname('not-a-url')).toBeNull();
      expect(getHostname('ftp://example.com')).toBeNull();
    });

    it('should handle URLs without www prefix', () => {
      expect(getHostname('https://google.com')).toBe('google.com');
    });
  });

  describe('isBlockedDomain', () => {
    it('should return true for default blocked domains', () => {
      expect(isBlockedDomain('youtube.com')).toBe(true);
      expect(isBlockedDomain('netflix.com')).toBe(true);
    });

    it('should return true for subdomains of blocked domains', () => {
      expect(isBlockedDomain('m.youtube.com')).toBe(true);
      expect(isBlockedDomain('www.netflix.com')).toBe(true);
    });

    it('should return true for domains in the extra blocklist', () => {
      expect(isBlockedDomain('extrablocked.com', ['extrablocked.com', 'another.net'])).toBe(true);
    });

    it('should return false for allowed domains', () => {
      expect(isBlockedDomain('vimeo.com')).toBe(false);
      expect(isBlockedDomain('dailymotion.com')).toBe(false);
    });

    it('should be case-insensitive', () => {
      expect(isBlockedDomain('YOUTUBE.COM')).toBe(true);
    });
  });
});
