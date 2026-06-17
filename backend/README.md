# VideoDowload Backend

Fallback media extractor service. Per `MVP_SPEC.md`, the client (WebView) is the
primary download path; this backend is only called when the client cannot resolve
a media URL or needs to refresh an expired signed URL.

## Stack

- Node.js LTS, TypeScript strict, ESM
- Fastify v5 + TypeBox schema validation
- BullMQ + ioredis
- yt-dlp (via `execFile`) + cheerio html parse
- Firebase App Check verification

## Run locally

```bash
cp .env.example .env
npm install
# start Redis (docker compose up -d redis) then:
npm run dev      # API server
npm run worker   # BullMQ extract worker
```

## API

See `../API_CONTRACT.md`. Base path `/api/v1`.

- `POST /api/v1/extract`
- `GET  /api/v1/result/:jobId`
- `GET  /api/v1/health`
- `GET  /app/version`

## Security rules (enforced)

- Never log full URL, cookie, token or authorization headers.
- Blocked domains (YouTube, DRM/streaming) return `DOMAIN_BLOCKED`.
- yt-dlp invoked with `execFile`, never a shell string.
- Temp cookie files are removed after each job.
