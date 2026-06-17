# POC — Phase 0 Extraction Evidence

Theo [TASK_SPEC.md](../TASK_SPEC.md) Phase 0 và [CORE_SYSTEM_SPEC.md](../CORE_SYSTEM_SPEC.md) §11.
Không được quảng bá một domain là supported nếu chưa có evidence ở đây.

> Phần này do **developer** điền bằng **link thật + thiết bị thật**.
> Script `scripts/poc/` chỉ là khung chạy; AI không tự đánh giá pass/fail thay developer.

## Exit criteria (Phase 0)

- [ ] Ít nhất 2/3 site mục tiêu (TikTok / Facebook / Instagram) pass bằng link thật.
- [ ] Generic direct MP4 pass.
- [ ] Generic HLS `.m3u8` pass.
- [ ] Client-first direct/replay pass (test ở WebView, ngoài backend).
- [ ] Có danh sách domain blocked đã xác nhận.

## Evidence per domain

Copy block này cho mỗi domain test:

```text
domain:
sample_url_type:        # direct_mp4 | hls | needs_referer | needs_cookie | tiktok | facebook | instagram
needs_cookie:           # yes | no
strategy:               # direct_url | html_parse | ytdlp | ytdlp_with_cookies
extract_time:           # giây
formats_found:          # số format tải được
download_test:          # pass | fail (tải thử file play được?)
known_failure:          # mô tả nếu fail
```

### TikTok

```text
domain: tiktok.com
sample_url_type: tiktok
needs_cookie:
strategy: ytdlp
extract_time:
formats_found:
download_test:
known_failure:
```

### Facebook

```text
domain: facebook.com
sample_url_type: facebook
needs_cookie:
strategy: ytdlp_with_cookies
extract_time:
formats_found:
download_test:
known_failure:
```

### Instagram

```text
domain: instagram.com
sample_url_type: instagram
needs_cookie:
strategy: ytdlp_with_cookies
extract_time:
formats_found:
download_test:
known_failure:
```

## Quyết định sau Phase 0

- [ ] MVP hỗ trợ FB/TikTok/IG ngay, **hoặc**
- [ ] Đổi thành "generic browser downloader + local player" trước (theo Stop Conditions).
