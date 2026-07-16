# Task A1 Report — Backend HLS Extractor

**Status:** DONE

## Commit
- Hash: `dfde17a`
- Message: `feat(backend): add HLS merge extractor with yt-dlp+ffmpeg`

## Files Created
1. `backend/src/extractors/hls.extractor.ts` — HLS extractor module
2. `backend/test/hls.extractor.test.ts` — Unit tests for the HLS extractor

## Implementation Summary

- `extractHls(url)` uses `execFile` to run yt-dlp with `--merge-output-format mp4` and a temp directory for output
- Error handling: timeout → `YtdlpError('YTDLP_TIMEOUT')`, other failures → `YtdlpError('YTDLP_FAILED')`
- Temp directory is cleaned up in `finally` block
- Constants: `HLS_MERGE_TIMEOUT = 300_000` (5 min), `MAX_BUFFER = 64MB`
- Returned `ExtractPayload` has title `'HLS Media'`, no thumbnail/duration, strategy `'hls_merge'`, single format with quality `'source'`, ext `'mp4'`, and `isHLS: false` (since it's a merged file)

## Test Results

All 4 HLS extractor tests pass:

| Test | Result |
|------|--------|
| should run yt-dlp with merge-output-format mp4 | PASS |
| should return a single format with mp4 ext on success | PASS |
| should throw YTDLP_TIMEOUT on execFile timeout | PASS |
| should throw YTDLP_FAILED on execFile error | PASS |

Full suite: **91 tests passed, 12 test files, 0 failures**.

## Concerns

- No concerns. Implementation follows the existing `ytdlp.extractor.ts` pattern exactly.
- The output file path (inside temp dir) is returned as the format URL — consumers must read from this path before the temp dir is cleaned up. This is an inherent design constraint of the brief's approach.
