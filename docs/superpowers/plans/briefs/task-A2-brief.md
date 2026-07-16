# Task A2: Integrate HLS vào Strategy Router

## Mục tiêu
Thêm case `hls_merge` vào strategy router để worker có thể gọi HLS extractor khi cần.

## Files
- Modify: `backend/src/extractors/strategy.router.ts`

## Interfaces
- Consumes: `extractHls` from `./hls.extractor.js`
- Produces: Strategy router handles `hls_merge` strategy

## Chi tiết
1. Thêm import: `import { extractHls } from './hls.extractor.js';`
2. Thêm case trong switch (sau case 'direct_url'):
```typescript
case 'hls_merge':
  return await extractHls(job.url);
```

## Verification
- Chạy: `cd C:/Users/dmluc/VideoDowload/videodowload/backend && npx vitest run --no-color`
- Expected: 91 tests pass (12 files)
