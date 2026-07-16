import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import axios from 'axios';

vi.mock('axios');
const mockedAxios = vi.mocked(axios, true);

import { extractWithHtml, HtmlParseError } from '../src/extractors/html.extractor.js';

function mockHtmlPage(body: string) {
  mockedAxios.get.mockResolvedValue({
    data: `<!DOCTYPE html><html><head><title>Test Page</title></head><body>${body}</body></html>`,
    status: 200,
  });
}

describe('HtmlParseError', () => {
  it('should create an error with the correct code and message', () => {
    const err = new HtmlParseError('NO_MEDIA_FOUND', 'No media found');
    expect(err).toBeInstanceOf(HtmlParseError);
    expect(err).toBeInstanceOf(Error);
    expect(err.code).toBe('NO_MEDIA_FOUND');
    expect(err.message).toBe('No media found');
    expect(err.name).toBe('HtmlParseError');
  });
});

describe('extractWithHtml', () => {
  beforeEach(() => mockedAxios.get.mockReset());
  afterEach(() => vi.clearAllMocks());

  it('should extract video src from <video> tag', async () => {
    mockHtmlPage('<video src="https://cdn.example.com/video.mp4"></video>');
    const result = await extractWithHtml('https://example.com');
    expect(result.formats).toHaveLength(1);
    expect(result.formats[0]?.url).toBe('https://cdn.example.com/video.mp4');
    expect(result.formats[0]?.ext).toBe('mp4');
    expect(result.formats[0]?.isHLS).toBe(false);
  });

  it('should extract video src from <video><source> tags', async () => {
    mockHtmlPage(`
      <video>
        <source src="https://cdn.example.com/video.mp4" type="video/mp4">
        <source src="https://cdn.example.com/alt.webm" type="video/webm">
      </video>
    `);
    const result = await extractWithHtml('https://example.com');
    expect(result.formats).toHaveLength(2);
    expect(result.formats[0]?.url).toContain('video.mp4');
    expect(result.formats[1]?.url).toContain('alt.webm');
  });

  it('should extract from og:video meta tags', async () => {
    mockHtmlPage('<meta property="og:video" content="https://cdn.example.com/video.mp4">');
    const result = await extractWithHtml('https://example.com');
    expect(result.formats).toHaveLength(1);
    expect(result.formats[0]?.url).toBe('https://cdn.example.com/video.mp4');
  });

  it('should detect HLS (.m3u8) formats', async () => {
    mockHtmlPage('<video src="https://cdn.example.com/stream.m3u8"></video>');
    const result = await extractWithHtml('https://example.com');
    expect(result.formats).toHaveLength(1);
    expect(result.formats[0]?.ext).toBe('m3u8');
    expect(result.formats[0]?.isHLS).toBe(true);
  });

  it('should resolve relative URLs against the page base', async () => {
    mockHtmlPage('<video src="/media/video.mp4"></video>');
    const result = await extractWithHtml('https://example.com/page');
    expect(result.formats[0]?.url).toBe('https://example.com/media/video.mp4');
  });

  it('should extract og:title as fallback title', async () => {
    mockedAxios.get.mockResolvedValue({
      data: '<html><head><meta property="og:title" content="My Video"><meta property="og:video" content="https://cdn/v.mp4"></head></html>',
      status: 200,
    });
    const result = await extractWithHtml('https://example.com');
    expect(result.title).toBe('My Video');
  });

  it('should fallback to <title> when og:title is missing', async () => {
    mockedAxios.get.mockResolvedValue({
      data: '<html><head><title>Page Title</title><meta property="og:video" content="https://cdn/v.mp4"></head></html>',
      status: 200,
    });
    const result = await extractWithHtml('https://example.com');
    expect(result.title).toBe('Page Title');
  });

  it('should return "Untitled" when no title is found', async () => {
    mockedAxios.get.mockResolvedValue({
      data: '<html><body><video src="https://cdn/v.mp4"></video></body></html>',
      status: 200,
    });
    const result = await extractWithHtml('https://example.com');
    expect(result.title).toBe('Untitled');
  });

  it('should extract og:image for thumbnail', async () => {
    mockedAxios.get.mockResolvedValue({
      data: '<html><head><meta property="og:image" content="https://cdn/thumb.jpg"><meta property="og:video" content="https://cdn/v.mp4"></head></html>',
      status: 200,
    });
    const result = await extractWithHtml('https://example.com');
    expect(result.thumbnail).toBe('https://cdn/thumb.jpg');
  });

  it('should set thumbnail to null when no og:image', async () => {
    mockHtmlPage('<video src="https://cdn/v.mp4"></video>');
    const result = await extractWithHtml('https://example.com');
    expect(result.thumbnail).toBeNull();
  });

  it('should use the provided user-agent header', async () => {
    mockedAxios.get.mockResolvedValue({ data: '<html></html>', status: 200 });
    await extractWithHtml('https://example.com', 'CustomAgent/1.0').catch(() => {});
    expect(mockedAxios.get).toHaveBeenCalledWith(
      'https://example.com',
      expect.objectContaining({
        headers: { 'user-agent': 'CustomAgent/1.0' },
      }),
    );
  });

  it('should throw NO_MEDIA_FOUND when page has only unrelated meta tags', async () => {
    mockedAxios.get.mockResolvedValue({
      data: '<html><head><title>Just an article</title><meta property="og:description" content="no video"></head></html>',
      status: 200,
    });
    await expect(extractWithHtml('https://example.com')).rejects.toMatchObject({
      code: 'NO_MEDIA_FOUND',
    });
  });

  it('should throw NO_MEDIA_FOUND when page response is empty', async () => {
    mockedAxios.get.mockResolvedValue({ data: '', status: 200 });
    await expect(extractWithHtml('https://example.com')).rejects.toMatchObject({
      code: 'NO_MEDIA_FOUND',
    });
  });

  it('should handle extremely large HTML gracefully', async () => {
    const largeHtml = '<html><body>' + '<p>content</p>'.repeat(10000) + '</body></html>';
    mockedAxios.get.mockResolvedValue({ data: largeHtml, status: 200 });
    await expect(extractWithHtml('https://example.com')).rejects.toMatchObject({
      code: 'NO_MEDIA_FOUND',
    });
  });

  it('should throw NO_MEDIA_FOUND when no media in page', async () => {
    mockedAxios.get.mockResolvedValue({ data: '<html><body><p>No video here</p></body></html>', status: 200 });
    await expect(extractWithHtml('https://example.com')).rejects.toMatchObject({
      code: 'NO_MEDIA_FOUND',
    });
  });

  it('should handle URLs with query strings correctly for ext detection', async () => {
    mockHtmlPage('<video src="https://cdn.example.com/video.mp4?token=abc&exp=123"></video>');
    const result = await extractWithHtml('https://example.com');
    expect(result.formats[0]?.ext).toBe('mp4');
  });

  it('should handle multiple media sources from mixed tags', async () => {
    mockedAxios.get.mockResolvedValue({
      data: `
        <html><head>
          <meta property="og:video" content="https://cdn.example.com/high.mp4">
          <meta property="og:video:url" content="https://cdn.example.com/med.mp4">
        </head><body>
          <video src="https://cdn.example.com/low.mp4"></video>
        </body></html>
      `,
      status: 200,
    });
    const result = await extractWithHtml('https://example.com');
    // og:video and og:video:url may point to the same media, use Set
    expect(result.formats.length).toBeGreaterThanOrEqual(3);
    const urls = result.formats.map((f) => f.url);
    expect(urls).toContain('https://cdn.example.com/high.mp4');
    expect(urls).toContain('https://cdn.example.com/med.mp4');
    expect(urls).toContain('https://cdn.example.com/low.mp4');
  });

  it('should handle URLs with fragments', async () => {
    mockHtmlPage('<video src="https://cdn.example.com/video.mp4#t=30"></video>');
    const result = await extractWithHtml('https://example.com');
    expect(result.formats[0]?.ext).toBe('mp4');
  });

  it('should return duration as null', async () => {
    mockHtmlPage('<video src="https://cdn.example.com/v.mp4"></video>');
    const result = await extractWithHtml('https://example.com');
    expect(result.duration).toBeNull();
  });

  it('should return strategy as html_parse', async () => {
    mockHtmlPage('<video src="https://cdn.example.com/v.mp4"></video>');
    const result = await extractWithHtml('https://example.com');
    expect(result.strategy).toBe('html_parse');
  });
});
