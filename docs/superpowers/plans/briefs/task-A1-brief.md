# Task A1: Backend HLS Extractor

## Mục tiêu
Tạo module extract HLS mới trong backend, dùng yt-dlp với `--merge-output-format mp4` để tải và ghép HLS playlist (.m3u8) thành file .mp4 hoàn chỉnh.

## Files
- Create: `backend/src/extractors/hls.extractor.ts`
- Create: `backend/test/hls.extractor.test.ts`

## Interfaces
- Extracts: `extractHls(url: string): Promise<ExtractPayload>`
- Throws: `YtdlpError` với code `YTDLP_TIMEOUT` hoặc `YTDLP_FAILED`
- Các hằng số: `HLS_MERGE_TIMEOUT = 300_000` (5 phút), `MAX_BUFFER = 64MB`

## Chi tiết kỹ thuật

### HLS extractor (`hls.extractor.ts`)
- Import `execFile` từ `node:child_process`, `promisify` từ `node:util`
- Import `mkdtemp`, `rm` từ `node:fs/promises`
- Import `tmpdir` từ `node:os`, `join` từ `node:path`
- Import `env` từ `../config/env.js`
- Import `YtdlpError` từ `./ytdlp.extractor.js`
- Import type `ExtractPayload` từ `../types/extract.types.js`

### Logic
1. Tạo temp directory với `mkdtemp(join(tmpdir(), 'hls-'))`
2. Chạy `execFileAsync(env.YTDLP_PATH, ['--merge-output-format', 'mp4', '-o', outputPath, url], { timeout: HLS_MERGE_TIMEOUT, maxBuffer: MAX_BUFFER })`
3. Return `ExtractPayload` với:
   - title: 'HLS Media'
   - thumbnail: null
   - duration: null
   - strategy: 'hls_merge'
   - formats: single format với quality 'source', ext 'mp4', url là outputPath, isHLS false
4. Error handling: nếu `killed || signal === 'SIGTERM' || code === 'ETIMEDOUT'` → throw `YtdlpError('YTDLP_TIMEOUT', ...)`. Otherwise → throw `YtdlpError('YTDLP_FAILED', ...)`
5. Finally: cleanup temp dir với `rm(tmpDir, { recursive: true, force: true })`

### Test (`hls.extractor.test.ts`)
Mock `node:child_process` execFile:
```typescript
vi.mock('node:child_process', () => ({ execFile: vi.fn() }));
```

4 test cases:
1. `should run yt-dlp with merge-output-format mp4` — verify args contain `--merge-output-format` và `mp4`
2. `should return a single format with mp4 ext on success` — verify payload structure
3. `should throw YTDLP_TIMEOUT on execFile timeout` — mock `{ killed: true, signal: 'SIGTERM' }`
4. `should throw YTDLP_FAILED on execFile error` — mock `new Error('ffmpeg not found')`

## Global Constraints
- Node.js 22+, TypeScript strict, ESM
- Follow pattern `ytdlp.extractor.test.ts` (mock execFile, `respondOnce` pattern)
- Không thêm dependencies mới
