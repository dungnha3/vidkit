// Facebook extractor
// This requires cookies, so we pass them to the yt-dlp runner.

async function extract(url, context) {
  const { runYtdlp, jobData } = context;
  const payload = await runYtdlp(url, jobData.cookies);
  payload.strategy = 'ytdlp_facebook_cookies';
  return payload;
}

module.exports = { extract };
