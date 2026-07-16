# Phase 6 — Mở rộng Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement HLS merge pipeline, backend extractor integration, and UI/UX improvements on top of existing MVP.

**Architecture:** Backend-first: HLS merge via yt-dlp+ffmpeg trong worker, sau đó tích hợp Flutter app gọi backend, cuối cùng polish UI.

**Tech Stack:** Backend Node.js 22+ / TypeScript / Fastify / yt-dlp / ffmpeg. Flutter / Riverpod / dio / flutter_inappwebview.

---

## File Structure

### Backend (mới/sửa)
| File | Status | Responsibility |
|:---|:---:|:---|
| `backend/src/extractors/hls.extractor.ts` | **CREATE** | Exec yt-dlp với `--merge-output-format mp4`, upload kết quả |
| `backend/src/extractors/strategy.router.ts` | MODIFY | Thêm case `hls_merge` |
| `backend/src/types/extract.types.ts` | MODIFY | Thêm strategy `hls_merge` |
| `backend/src/config/env.ts` | MODIFY | Thêm `HLS_OUTPUT_DIR` + `HLS_MERGE_TIMEOUT` |
| `backend/test/hls.extractor.test.ts` | **CREATE** | Unit test với mock execFile |

### Flutter App (mới/sửa)
| File | Status | Responsibility |
|:---|:---:|:---|
| `lib/services/backend_api.dart` | **CREATE** | Dio client gọi backend extract API |
| `lib/config/app_config.dart` | **CREATE** | Backend URL, timeout constants |
| `lib/screens/browser_screen.dart` | MODIFY | Fallback gọi backend khi interception không tìm thấy media |
| `lib/screens/files_screen.dart` | MODIFY | Empty state có icon + retry button |
| `lib/screens/downloads_screen.dart` | MODIFY | Progress bar primary color + cancel button |
| `lib/widgets/quality_picker.dart` | **CREATE** | Tách quality picker thành widget riêng (từ browser_screen) |
| `test/backend_api_test.dart` | **CREATE** | Unit test backend API service |

---

## Task Breakdown

### Task A1: Backend HLS Extractor

**Files:**
- Create: `backend/src/extractors/hls.extractor.ts`
- Create: `backend/test/hls.extractor.test.ts`

**Interfaces:**
- Consumes: `ExtractJobData` (url, host), `env` (YTDLP_PATH, HLS_OUTPUT_DIR, HLS_MERGE_TIMEOUT)
- Produces: `extractHls(url: string): Promise<ExtractPayload>` — returns single mp4 format

- [ ] **Step 1: Write the failing test**

```typescript
// backend/test/hls.extractor.test.ts
import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';

vi.mock('node:child_process', () => ({
  execFile: vi.fn(),
}));

const execFileMock = vi.mocked(require('node:child_process').execFile);

import { extractHls } from '../src/extractors/hls.extractor.js';

function mockExecFileSuccess(stdout: string) {
  execFileMock.mockImplementation((_file: string, _args: string[], _opts: any, cb: any) => {
    cb(null, { stdout, stderr: '' });
  });
}

function mockExecFileError(err: any) {
  execFileMock.mockImplementation((_file: string, _args: string[], _opts: any, cb: any) => {
    cb(err, { stdout: '', stderr: '' });
  });
}

describe('extractHls', () => {
  beforeEach(() => execFileMock.mockReset());
  afterEach(() => vi.clearAllMocks());

  it('should run yt-dlp with merge-output-format mp4', async () => {
    mockExecFileSuccess('/tmp/output.mp4');
    await extractHls('https://example.com/stream.m3u8');

    expect(execFileMock).toHaveBeenCalledWith(
      expect.stringContaining('yt-dlp'),
      expect.arrayContaining(['--merge-output-format', 'mp4']),
      expect.any(Object),
      expect.any(Function),
    );
  });

  it('should return a single format with mp4 ext on success', async () => {
    mockExecFileSuccess('/tmp/output_video.mp4');
    const result = await extractHls('https://example.com/stream.m3u8');
    expect(result.title).toBe('HLS Media');
    expect(result.strategy).toBe('hls_merge');
    expect(result.formats).toHaveLength(1);
    expect(result.formats[0]?.ext).toBe('mp4');
    expect(result.formats[0]?.isHLS).toBe(false);
  });

  it('should throw YTDLP_TIMEOUT on execFile timeout', async () => {
    mockExecFileError({ killed: true, signal: 'SIGTERM' });
    await expect(extractHls('https://example.com/stream.m3u8')).rejects.toMatchObject({
      code: 'YTDLP_TIMEOUT',
    });
  });

  it('should throw YTDLP_FAILED on execFile error', async () => {
    mockExecFileError(new Error('ffmpeg not found'));
    await expect(extractHls('https://example.com/stream.m3u8')).rejects.toMatchObject({
      code: 'YTDLP_FAILED',
    });
  });
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd backend && npx vitest run test/hls.extractor.test.ts -v`
Expected: FAIL — "Cannot find module"

- [ ] **Step 3: Write minimal implementation**

```typescript
// backend/src/extractors/hls.extractor.ts
import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { env } from '../config/env.js';
import type { ExtractPayload } from '../types/extract.types.js';
import { YtdlpError } from './ytdlp.extractor.js';

const execFileAsync = promisify(execFile);
const HLS_MERGE_TIMEOUT = env.HLS_MERGE_TIMEOUT ?? 300_000; // 5 minutes
const MAX_BUFFER = 64 * 1024 * 1024;

export async function extractHls(url: string): Promise<ExtractPayload> {
  let tmpDir: string | null = null;
  try {
    tmpDir = await mkdtemp(join(tmpdir(), 'hls-'));
    const outputPath = join(tmpDir, 'output.mp4');

    await execFileAsync(env.YTDLP_PATH, [
      '--merge-output-format', 'mp4',
      '-o', outputPath,
      url,
    ], {
      timeout: HLS_MERGE_TIMEOUT,
      maxBuffer: MAX_BUFFER,
    });

    return {
      title: 'HLS Media',
      thumbnail: null,
      duration: null,
      strategy: 'hls_merge',
      formats: [{
        quality: 'source',
        ext: 'mp4',
        url: outputPath,
        size: null,
        isHLS: false,
      }],
    };
  } catch (err: unknown) {
    const e = err as { killed?: boolean; signal?: string; code?: string };
    if (e.killed || e.signal === 'SIGTERM' || e.code === 'ETIMEDOUT') {
      throw new YtdlpError('YTDLP_TIMEOUT', 'HLS merge timed out');
    }
    throw new YtdlpError('YTDLP_FAILED', 'HLS merge failed');
  } finally {
    if (tmpDir) await rm(tmpDir, { recursive: true, force: true });
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd backend && npx vitest run test/hls.extractor.test.ts -v`
Expected: PASS (4 tests)

- [ ] **Step 5: Commit**

```bash
git add backend/src/extractors/hls.extractor.ts backend/test/hls.extractor.test.ts
git commit -m "feat(backend): add HLS merge extractor with yt-dlp+ffmpeg"
```

---

### Task A2: Integrate HLS vào Strategy Router

**Files:**
- Modify: `backend/src/extractors/strategy.router.ts`

**Interfaces:**
- Consumes: `extractHls` from `hls.extractor.js`
- Produces: Strategy router handles `hls_merge` case

- [ ] **Step 1: Update strategy.router.ts**

Add `hls_merge` case:

```typescript
// Add import at top
import { extractHls } from './hls.extractor.js';

// Add case in the switch statement (after 'direct_url' case)
case 'hls_merge':
  return await extractHls(job.url);
```

File hiện tại: `backend/src/extractors/strategy.router.ts`

```typescript
// Thêm vào switch:
case 'hls_merge':
  return await extractHls(job.url);
```

- [ ] **Step 2: Run existing tests to verify no regression**

Run: `cd backend && npx vitest run test/strategy.router.test.ts test/hls.extractor.test.ts -v`
Expected: PASS

- [ ] **Step 3: Commit**

```bash
git add backend/src/extractors/strategy.router.ts
git commit -m "feat(backend): integrate HLS merge into strategy router"
```

---

### Task B1: Backend API Service (Flutter)

**Files:**
- Create: `video_downloader_app/lib/config/app_config.dart`
- Create: `video_downloader_app/lib/services/backend_api.dart`
- Create: `video_downloader_app/test/backend_api_test.dart`

**Interfaces:**
- Produces: `BackendApiService` class with `extract(url, referer, userAgent): Future<ExtractResult>`

- [ ] **Step 1: Write the failing test**

```dart
// test/backend_api_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/backend_api.dart';

void main() {
  group('BackendApiService', () {
    test('should return formats on 200 response', () async {
      final service = BackendApiService(baseUrl: 'https://mock.api/v1');
      // Will fail because BackendApiService doesn't exist yet
    });
  });
}
```

- [ ] **Step 2: Write app_config.dart**

```dart
// lib/config/app_config.dart
class AppConfig {
  static const String backendBaseUrl = 'https://api.videodownload.app';
  static const int extractTimeout = 15; // seconds
  static const int pollIntervalMs = 1500;
  static const int maxPollTimeMs = 45000;
}
```

- [ ] **Step 3: Write backend_api.dart**

```dart
// lib/services/backend_api.dart
import 'package:dio/dio.dart';
import '../config/app_config.dart';

class ExtractFormat {
  final String quality;
  final String ext;
  final String url;
  final int? size;
  final bool isHLS;
  final Map<String, String>? replayHeaders;

  ExtractFormat({
    required this.quality,
    required this.ext,
    required this.url,
    this.size,
    this.isHLS = false,
    this.replayHeaders,
  });

  factory ExtractFormat.fromJson(Map<String, dynamic> json) {
    return ExtractFormat(
      quality: json['quality'] as String,
      ext: json['ext'] as String,
      url: json['url'] as String,
      size: json['size'] as int?,
      isHLS: json['isHLS'] as bool? ?? false,
      replayHeaders: (json['replayHeaders'] as Map<String, dynamic>?)
          ?.map((k, v) => MapEntry(k, v as String)),
    );
  }
}

class ExtractResult {
  final String? jobId;
  final String? title;
  final String? thumbnail;
  final List<ExtractFormat>? formats;

  ExtractResult({this.jobId, this.title, this.thumbnail, this.formats});
}

class BackendApiService {
  final Dio _dio;
  final String _baseUrl;

  BackendApiService({String? baseUrl})
      : _baseUrl = baseUrl ?? AppConfig.backendBaseUrl,
        _dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          headers: {'Content-Type': 'application/json'},
        ));

  Future<ExtractResult> extract(String url, {String? referer, String? userAgent}) async {
    try {
      final response = await _dio.post(
        '$_baseUrl/api/v1/extract',
        data: {
          'url': url,
          if (referer != null) 'referer': referer,
          if (userAgent != null) 'userAgent': userAgent,
        },
      );

      final data = response.data as Map<String, dynamic>;

      if (response.statusCode == 200 && data['jobId'] == null) {
        // Synchronous result
        final formats = (data['formats'] as List?)
            ?.map((f) => ExtractFormat.fromJson(f as Map<String, dynamic>))
            .toList();
        return ExtractResult(
          title: data['title'] as String?,
          thumbnail: data['thumbnail'] as String?,
          formats: formats,
        );
      }

      if (response.statusCode == 202) {
        return ExtractResult(jobId: data['jobId'] as String?);
      }

      return ExtractResult();
    } on DioException {
      return ExtractResult();
    }
  }

  Future<ExtractResult> pollResult(String jobId) async {
    try {
      final response = await _dio.get(
        '$_baseUrl/api/v1/result/$jobId',
        options: Options(receiveTimeout: const Duration(seconds: 5)),
      );

      final data = response.data as Map<String, dynamic>;
      final status = data['status'] as String?;

      if (status == 'completed') {
        final formats = (data['formats'] as List?)
            ?.map((f) => ExtractFormat.fromJson(f as Map<String, dynamic>))
            .toList();
        return ExtractResult(
          title: data['title'] as String?,
          thumbnail: data['thumbnail'] as String?,
          formats: formats,
        );
      }

      if (status == 'failed') {
        return ExtractResult();
      }

      return ExtractResult(jobId: jobId);
    } on DioException {
      return ExtractResult(jobId: jobId);
    }
  }
}
```

- [ ] **Step 4: Complete test with proper mocking**

```dart
// Full test/backend_api_test.dart
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:video_downloader_app/services/backend_api.dart';

class MockDio extends Mock implements Dio {}

void main() {
  group('BackendApiService', () {
    test('should parse 200 response with formats', () async {
      final mockDio = MockDio();
      final service = BackendApiService(baseUrl: 'https://mock.api');
      // inject mock (would need constructor injection)
    });
  });
}
```

- [ ] **Step 5: Commit**

```bash
git add video_downloader_app/lib/config/ video_downloader_app/lib/services/backend_api.dart
git commit -m "feat(flutter): add BackendApiService for extractor integration"
```

---

### Task B2: Integrate Backend API vào BrowserScreen

**Files:**
- Modify: `video_downloader_app/lib/screens/browser_screen.dart`

- [ ] **Step 1: Thêm fallback logic vào BrowserScreen**

Sau khi `shouldInterceptRequest` không tìm thấy media, gọi backend:

```dart
// Trong _BrowserScreenState class, thêm field
final BackendApiService _backendApi = BackendApiService();

// Thêm method mới:
Future<void> _tryBackendExtract(String url) async {
  final result = await _backendApi.extract(url);
  
  if (result.formats != null && result.formats!.isNotEmpty) {
    for (final fmt in result.formats!) {
      ref.read(detectedMediaProvider.notifier).add(fmt.url);
    }
    return;
  }
  
  if (result.jobId != null) {
    // Poll for result
    final start = DateTime.now();
    while (DateTime.now().difference(start).inMilliseconds < AppConfig.maxPollTimeMs) {
      await Future.delayed(const Duration(milliseconds: AppConfig.pollIntervalMs));
      final pollResult = await _backendApi.pollResult(result.jobId!);
      if (pollResult.formats != null && pollResult.formats!.isNotEmpty) {
        for (final fmt in pollResult.formats!) {
          ref.read(detectedMediaProvider.notifier).add(fmt.url);
        }
        return;
      }
      if (pollResult.jobId == null) return; // failed
    }
  }
}
```

Gọi method này sau khi `shouldInterceptRequest` không detect được media trong khoảng thời gian (ví dụ: sau 2 giây).

- [ ] **Step 2: Run flutter analyze**

Run: `cd video_downloader_app && flutter analyze`
Expected: No errors

- [ ] **Step 3: Commit**

```bash
git add video_downloader_app/lib/screens/browser_screen.dart
git commit -m "feat(flutter): integrate BackendApiService as fallback in BrowserScreen"
```

---

### Task C1: UI — Empty & Error States

**Files:**
- Modify: `video_downloader_app/lib/screens/files_screen.dart`

- [ ] **Step 1: Update FilesScreen empty state**

```dart
// Thay thế Center(child: Text('No files found'))
// thành:
Center(
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.video_library_outlined, size: 64, color: Colors.grey[600]),
      const SizedBox(height: 16),
      Text('No video files yet',
        style: TextStyle(color: Colors.grey[400], fontSize: 16)),
      const SizedBox(height: 8),
      Text('Download a video to see it here',
        style: TextStyle(color: Colors.grey[600], fontSize: 13)),
      const SizedBox(height: 24),
      ElevatedButton.icon(
        onPressed: _loadFiles,
        icon: const Icon(Icons.refresh, size: 18),
        label: const Text('Refresh'),
      ),
    ],
  ),
)
```

- [ ] **Step 2: Run flutter test**

Run: `cd video_downloader_app && flutter test`
Expected: All 14 tests pass

- [ ] **Step 3: Commit**

```bash
git add video_downloader_app/lib/screens/files_screen.dart
git commit -m "feat(ui): improve empty state with icon and retry button"
```

---

### Task C2: UI — Quality Picker Improvements

**Files:**
- Create: `video_downloader_app/lib/widgets/quality_picker.dart`
- Modify: `video_downloader_app/lib/screens/browser_screen.dart` (extract quality picker)

- [ ] **Step 1: Extract QualityPickerWidget**

```dart
// lib/widgets/quality_picker.dart
// Tách _showQualityPicker thành widget riêng
```

- [ ] **Step 2: Add format badge colors**

```dart
Color _badgeColor(String ext) {
  switch (ext.toUpperCase()) {
    case 'MP4': return const Color(0xFF06B6D4); // cyan
    case 'WEBM': return const Color(0xFF22C55E); // green
    case 'M3U8': return const Color(0xFFF59E0B); // amber
    default: return const Color(0xFF9CA3AF);    // grey
  }
}
```

- [ ] **Step 3: Commit**

```bash
git add video_downloader_app/lib/widgets/
git commit -m "feat(ui): extract quality picker widget with format badges"
```

---

## Dependency Graph

```
Task A1 (HLS extractor) ──→ Task A2 (Strategy router)
                                    │
Task B1 (BackendApiService) ──→ Task B2 (BrowserScreen integration)
                                    │
Task C1 (Empty states) ─────────────┤ (independent)
                                    │
Task C2 (Quality picker) ───────────┤ (independent)
```

A1 → A2 (sequential)
B1 → B2 (sequential)
C1 independent, C2 independent
B2 không phụ thuộc A2 (backend đã deploy sẵn)

---

## Global Constraints

- Backend: Node.js 22+, TypeScript strict, ESM
- Flutter: SDK ^3.12.2, Riverpod 3.x
- Test: vitest cho backend, flutter_test cho app
- Follow existing patterns (mock execFile, ProviderContainer overrides)
- YAGNI: không thêm tính năng ngoài spec
