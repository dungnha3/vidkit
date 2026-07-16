import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import axios from 'axios';
import { getExtractorModule } from '../src/extractors/provider';

vi.mock('axios');
const mockedAxios = vi.mocked(axios, true);

const MOCK_BUNDLE = {
  version: '1.0.0',
  createdAt: new Date().toISOString(),
  modules: {
    'default': 'ZGVmYXVsdF9jb250ZW50', // "default_content"
    'tiktok.com': 'dGlrdG9rX2NvbnRlbnQ=', // "tiktok_content"
    'example.com': 'ZXhhbXBsZV9jb250ZW50', // "example_content"
  },
};

describe('Extractor Provider', () => {

  beforeEach(() => {
    // Set env var to ensure provider runs
    process.env.EXTRACTOR_BUNDLE_URL = 'http://mock.bundle/url';
    // Reset mocks before each test
    mockedAxios.get.mockReset();
  });

  afterEach(() => {
    vi.clearAllMocks();
    // Invalidate LRU cache by mocking the implementation
    vi.resetModules();
  });

  it('should return the specific module for a matching domain', async () => {
    mockedAxios.get.mockResolvedValue({ data: MOCK_BUNDLE });
    const provider = await import('../src/extractors/provider');
    const module = await provider.getExtractorModule('tiktok.com');
    expect(module).toBe(MOCK_BUNDLE.modules['tiktok.com']);
    expect(axios.get).toHaveBeenCalledOnce();
  });

  it('should return the default module if no specific domain module exists', async () => {
    mockedAxios.get.mockResolvedValue({ data: MOCK_BUNDLE });
    const provider = await import('../src/extractors/provider');
    const module = await provider.getExtractorModule('some-other-site.com');
    expect(module).toBe(MOCK_BUNDLE.modules['default']);
    expect(axios.get).toHaveBeenCalledOnce();
  });

  it('should return null if no specific or default module exists', async () => {
    const bundleWithoutDefault = { ...MOCK_BUNDLE, modules: { 'tiktok.com': '...' } };
    mockedAxios.get.mockResolvedValue({ data: bundleWithoutDefault });
    const provider = await import('../src/extractors/provider');
    const module = await provider.getExtractorModule('some-other-site.com');
    expect(module).toBeNull();
  });

  it('should return null if the bundle fetch fails', async () => {
    mockedAxios.get.mockRejectedValue(new Error('Network Error'));
    const provider = await import('../src/extractors/provider');
    const module = await provider.getExtractorModule('any-site.com');
    expect(module).toBeNull();
  });

  it('should use cache on subsequent calls', async () => {
    mockedAxios.get.mockResolvedValue({ data: MOCK_BUNDLE });
    const provider = await import('../src/extractors/provider');

    // First call, should fetch
    await provider.getExtractorModule('tiktok.com');
    expect(axios.get).toHaveBeenCalledTimes(1);

    // Second call, should be cached
    await provider.getExtractorModule('example.com');
    expect(axios.get).toHaveBeenCalledTimes(1);
  });
});
