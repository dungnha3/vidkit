// Default extractor for generic pages.
// It attempts to parse HTML for video tags, falling back to a generic yt-dlp call.

async function extract(url, context) {
  const { http, runYtdlp, cheerio } = context;

  // 1. Try simple HTML parsing first
  try {
    const page = await http.get(url);
    const $ = cheerio.load(page.data);
    const videoSrc = $('video').first().attr('src') || $('meta[property="og:video"]').attr('content');

    if (videoSrc) {
      const title = $('title').first().text() || 'Untitled';
      return {
        title,
        strategy: 'html_parse',
        formats: [{ quality: 'source', ext: 'mp4', url: videoSrc, isHLS: videoSrc.includes('.m3u8') }]
      };
    }
  } catch (err) {
    // Ignore HTML parse errors and fall through to yt-dlp
  }

  // 2. Fallback to generic yt-dlp
  return runYtdlp(url);
}

module.exports = { extract };
