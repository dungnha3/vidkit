import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';

vi.mock('../src/extractors/context.js', () => ({
  createExtractorContext: () => ({
    jobData: { url: 'https://example.com', host: 'example.com' },
    http: { get: vi.fn() },
    cheerio: {},
    runYtdlp: vi.fn(),
    log: vi.fn(),
  }),
}));

vi.mock('../src/extractors/provider.js', () => ({
  getExtractorModule: vi.fn(),
}));

import { runInSandbox } from '../src/extractors/sandbox.js';
import { getExtractorModule } from '../src/extractors/provider.js';

describe('Sandbox', () => {
  beforeEach(() => vi.mocked(getExtractorModule).mockReset());
  afterEach(() => vi.clearAllMocks());

  it('should execute a valid extractor script and return result', async () => {
    const script = Buffer.from(
      `module.exports = { extract: async (url, ctx) => ({ title: 'Works', strategy: 'direct_url', formats: [{ quality: '720p', ext: 'mp4', url: 'https://cdn/v.mp4', isHLS: false }] }) };`,
    ).toString('base64');

    const result = await runInSandbox(script, { url: 'https://example.com', host: 'example.com' });
    expect(result.title).toBe('Works');
    expect(result.formats).toHaveLength(1);
  });

  it('should throw if module does not export an extract function', async () => {
    const badScript = Buffer.from('module.exports = { not_extract: () => {} };').toString('base64');
    await expect(
      runInSandbox(badScript, { url: 'https://example.com', host: 'example.com' }),
    ).rejects.toThrow('Extractor module must export an "extract" function');
  });

  it('should throw if module exports nothing', async () => {
    const emptyScript = Buffer.from('module.exports = {};').toString('base64');
    await expect(
      runInSandbox(emptyScript, { url: 'https://example.com', host: 'example.com' }),
    ).rejects.toThrow('Extractor module must export an "extract" function');
  });

  it('should handle extract function that returns an __error object', async () => {
    const script = Buffer.from(
      `module.exports = { extract: async () => ({ __error: 'Something broke' }) };`,
    ).toString('base64');
    await expect(
      runInSandbox(script, { url: 'https://example.com', host: 'example.com' }),
    ).rejects.toThrow('Something broke');
  });

  it('should handle extract function that throws synchronously', async () => {
    const script = Buffer.from(
      `module.exports = { extract: async () => { throw new Error('Sync error'); } };`,
    ).toString('base64');
    await expect(
      runInSandbox(script, { url: 'https://example.com', host: 'example.com' }),
    ).rejects.toThrow('Sync error');
  });

  it('should handle non-Error throws gracefully', async () => {
    const script = Buffer.from(
      `module.exports = { extract: async () => { throw "string error"; } };`,
    ).toString('base64');
    await expect(
      runInSandbox(script, { url: 'https://example.com', host: 'example.com' }),
    ).rejects.toThrow('string error');
  });

  it('should reject invalid base64 script', async () => {
    await expect(
      runInSandbox('!!!invalid-base64!!!', { url: 'https://example.com', host: 'example.com' }),
    ).rejects.toThrow();
  });

  it('should reject scripts running indefinitely via timeout', async () => {
    const script = Buffer.from(
      `module.exports = { extract: async () => { await new Promise(r => setTimeout(r, 100000)); return { title: 'Never' }; } };`,
    ).toString('base64');
    await expect(
      runInSandbox(script, { url: 'https://example.com', host: 'example.com' }),
    ).rejects.toThrow();
  }, 5000);
});
