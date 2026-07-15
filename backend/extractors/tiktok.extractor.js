// TikTok extractor
// For this example, we'll just wrap the yt-dlp call.
// A more advanced version could call TikTok's internal APIs.

async function extract(url, context) {
  const { runYtdlp } = context;
  const payload = await runYtdlp(url);
  payload.strategy = 'ytdlp_tiktok'; // Be more specific
  return payload;
}

module.exports = { extract };
