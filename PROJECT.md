# PROJECT.md

Living source of truth for VidKit. Keep this file compact: current product
truth, durable constraints, milestone state, and the active work queue belong
here. Detailed historical evidence belongs in
[`docs/audits/PBUX_AUDIT_HISTORY.md`](docs/audits/PBUX_AUDIT_HISTORY.md); search
that file by PBUX ID.

Last reconciled: 2026-11-27

## 1. Status vocabulary

- `OPEN`: confirmed defect; no accepted implementation yet.
- `FIXED`: implementation and focused verification reported; independent review
  is not implied.
- `REOPEN`: a review found a concrete remaining defect.
- `VERIFIED_FIXED`: focused review confirmed the required behavior.
- `NEEDS_MANUAL_VERIFICATION`: static/automated evidence is insufficient; do
  not implement unless runtime evidence establishes a defect.
- Verification evidence is labelled `STATIC`, `AUTOMATED`, `MANUAL`, or
  `UNVERIFIED` when the distinction matters.

## 2. Product baseline

- Product: VidKit, a client-only Flutter media utility for Android and iOS.
- No application backend is required or present.
- Core outcomes: browse or paste supported public media pages; queue and resume
  lawful downloads; manage, play, share and organize downloaded media; protect
  selected local media in Vault; acquire Pro or task-scoped rewarded access.
- Current release target: Android. iOS release is deferred by the owner; retain
  iOS code and capabilities without claiming release readiness. Desktop/web
  folders may exist for tooling but are not release targets.
- Completion means a truthful, durable and recoverable user outcome, not merely
  a rendered screen or successful callback.

## 3. Durable constraints

- Security, entitlement, persistence and file-integrity decisions fail closed.
- Authoritative metadata/state must not be replaced by URL, filename or
  existence heuristics.
- Persist state before exposing success when a restart could otherwise disagree.
- Destructive work requires clear consequences and must not silently lose data.
- Temporary decrypted Vault media must stop and be removed when authorization
  is revoked.
- Download task IDs and destination claims must reject collisions.
- Wi-Fi-only policy applies throughout startup and transfer, not only at queue
  admission.
- All user-facing strings are localized; generated localization files follow
  ARB sources.
- Follow [`DESIGN.md`](DESIGN.md) for user-facing interaction decisions and
  [`PRODUCTION.md`](PRODUCTION.md) for directly relevant security, storage,
  permission, notification, purchase and release risks.
- Preserve unrelated user changes in the dirty worktree. Never run broad or
  destructive cleanup to implement a PBUX task.

## 4. Planning and implementation workflow

1. Sol High selects one coherent flow or one high-risk corrective finding.
2. Sol reads the compact ledger, the matching historical record, current source
   and only directly applicable design/production constraints.
3. Sol writes a deterministic task plan: chosen interfaces/state transitions,
   exact files, failure behavior, focused tests, regressions and stop condition.
4. Luna Max implements 100% of that plan and performs its required targeted
   verification. Luna does not expand into the next flow.
5. Luna records only concise changed-file and verification evidence here;
   verbose implementation narration stays in the task plan/result.
6. Normal-risk work may remain `FIXED` after Luna verification. High-risk or
   repeatedly reopened work requires an explicitly requested focused review
   before `VERIFIED_FIXED`.
7. Plan just in time. Do not create one long-lived plan for all remaining work;
   later plans must observe code changed by earlier flows.

## 5. Current position

- Owner decision (2026-09-10): Android (`com.nltdstudio.vidkit`) is the active
  target; iOS release blockers PR-007/PR-009 and iOS device evidence are
  deferred without deleting features.
- Repository baseline (`2026-11-26`): HEAD `1e750be` (`feat: integrate Phase 1
  production hardening`) plus uncommitted Batch 2 edits in the worktree.
  `com.nltdstudio.vidkit` replaced most `com.example...` identifiers, and
  PR-006 (RevenueCat `--dart-define` vs dotenv) is resolved in
  `lib/services/purchase_service.dart`.
- **Current production status (`2026-11-27`):**
  - `TASK-PR-02`..`TASK-PR-14` (Android P0/P1 code, UI/l10n, foreground-service stop/timeout, Android backup lockdown, `Pictures/VidKit/` + MediaStore Vault delete, release logging redaction & telemetry sanitization, Firebase/Crashlytics/R8 ProGuard + CI workflows, strict analyzer + `flutter_lints`, isolate PBKDF2 / background `MediaExtractor`, dead downloader dep removal + `com.nltdstudio.vidkit/*` channels, `MIXED_CONTENT_NEVER_ALLOW` + `ACTION_SEND` validation, bundled font SIL OFL licenses, LGPL `ffmpeg_kit_flutter_new_audio`): **`FIXED`**.
  - **UI/UX, logic, Dark Mode, l10n & dead-code audit cleanup (`2026-11-27`):** **`FIXED`** (local `Image.file` Library thumbnails + `DownloadFileStore` sync + Search/Sort/Multi-select + 3-shortcut row; `_DownloadItem` contextual menu + Pause/Resume/Retry/Share/Open/Image preview + `Clear completed`; HTTP/HTTPS-only clipboard filter & resume dedupe; Start Page bookmark guard; active-tab media badge; safe temp-cache clear preserving `.pending`/`vault`/`.partial`; DeviceMedia album/empty CTA; Vault `.enc` hidden + empty CTA; retryable `ReviewService` + Settings rate row; Dark Mode contrast fixes in address bar/onboarding/ShareBottomSheet/Guides/Downloads/MainShell; full l10n across 5 ARB locales; removed orphan code, temp `.txt`/`.py` junk, unused ARB keys & archived 2026-08/09 docs).
  - `TASK-PR-01` (**`NEEDS_MANUAL_VERIFICATION`**): `purchases_flutter` `11.0.4` (Play Billing `9.1.0`) + FlutterFire `5.2.0` (`google-services 4.6.0`, `firebase-crashlytics 3.0.8`), pending JDK/SDK Gradle & live Play purchase verification (`TASK-PR-15`/`16`).
  - Remaining release gates: JDK/Android SDK signed `.apk`/`.aab` + `16 KB` `zipalign` + R8 check (`TASK-PR-15`), Store/Firebase/AdMob UMP/RevenueCat consoles (`TASK-PR-16`), and physical Android `## 8` QA (`TASK-PR-17`).
- **Next action:** Execute [`docs/plans/2026-11-26-production-p0-p1-tasks.md`](docs/plans/2026-11-26-production-p0-p1-tasks.md) Phase C (`TASK-PR-15`..`TASK-PR-17`) and `## 8` manual checks with Android SDK, Play/Firebase/RevenueCat/AdMob consoles, and physical hardware.

## 6. PBUX finding ledger

Counts: 10 `VERIFIED_FIXED`, 59 `FIXED`, 2 `OPEN`, 0 `REOPEN`, and 9
`NEEDS_MANUAL_VERIFICATION` (80 total).

| ID | Sev | Status | Flow | Durable outcome / current truth |
|---|---:|---|---|---|
| PBUX-001 | P1 | FIXED | 001 Launch/onboarding | Splash waits for authoritative onboarding hydration; load failure remains recoverable. |
| PBUX-002 | P1 | FIXED | 001 Launch/onboarding | Onboarding completion is single-flight and persistence-before-memory with visible retry. |
| PBUX-003 | P0 | VERIFIED_FIXED | 002 Main navigation | Shared routes resolve through the root navigator without destroying tab stacks. |
| PBUX-004 | P1 | FIXED | 002 Main navigation | Vault denial returns to the existing Files journey without rebuilding MainShell. |
| PBUX-005 | P1 | FIXED | 003 Browser tabs | Each tab owns its WebView, navigation/session state and detected-media context. |
| PBUX-006 | P1 | FIXED | 003 Browser navigation | Rejected/failed navigation retains coherent displayed state and offers recovery. |
| PBUX-007 | P2 | FIXED | 003 Browser handoff | Detected-media selection uses one quality surface and returns directly to Browser. |
| PBUX-008 | P0 | VERIFIED_FIXED | 004 Quality/entitlement | Premium gating uses authoritative media metadata; unknown URL quality is presentation-only. |
| PBUX-009 | P1 | FIXED | 004 Quality/subscription | Paywall/reward UI waits for authoritative entitlement and pass hydration. |
| PBUX-010 | P1 | VERIFIED_FIXED | 004 Download start | One selection creates at most one task; Play/Download remain guarded for the real async lifetime. |
| PBUX-011 | P1 | VERIFIED_FIXED | 004 Consent/permission | Required consent is awaited and recoverable; optional notification failure never blocks queueing. |
| PBUX-012 | P1 | FIXED | 005 Download lifecycle | Confirmed discard persists deleting first, settles and cleans owned staging safely, and retains truthful retry state on failure. |
| PBUX-013 | P1 | FIXED | 005 Download lifecycle | Pause/resume persist state before engine/UI transitions; bulk operations continue and report partial failures. |
| PBUX-014 | P1 | FIXED | 005 Download lifecycle | Resume All touches paused tasks only; failed tasks require explicit Retry. |
| PBUX-015 | P2 | FIXED | 005 Notifications | Persistent notification identifies each active title and reports progress or processing state. |
| PBUX-016 | P1 | FIXED | 005 Publication/relaunch | v5 publication identity, synchronous legacy journaling, commit-in-progress custom staging and post-persistence source cleanup prevent stranded publication recovery or ordinary re-download. |
| PBUX-017 | P2 | FIXED | 005/006 Media actions | Play/Share entry points validate the canonical file at action time and explain absence. |
| PBUX-018 | P2 | FIXED | 005 Download filters | Persisted `isAudioOnly` controls Audio/Video classification for the entire lifecycle. |
| PBUX-019 | P1 | FIXED | 005 Wi-Fi policy | Startup generation and final pre-engine checks cancel stale starts when Wi-Fi is lost. |
| PBUX-020 | P0 | VERIFIED_FIXED | 006 Files/Vault | Rename, move and restore use owned no-clobber destination claims and safe cleanup. |
| PBUX-021 | P1 | FIXED | 006 Files | Load failures stay distinct from empty and offer retry/settings without discarding last good files. |
| PBUX-022 | P1 | FIXED | 006 Device media | Permission denial offers Retry/Settings and rechecks on app resume; device permission behavior remains queued for manual verification. |
| PBUX-023 | P1 | FIXED | 006 Local media | Existing local media routes directly to Player/local actions and never enters network queue or entitlement flow. |
| PBUX-024 | P1 | FIXED | 006 Device media | Authorized media loads incrementally with an explicit bounded end state; device MediaStore behavior remains queued for manual verification. |
| PBUX-025 | P1 | FIXED | 006 Files/dependencies | Private SQLite journal replays confirmed filesystem outcomes into task/playlist metadata after failure or restart, without repeating filesystem work. Interrupted unconfirmed outcomes remain explicitly pending, never guessed. |
| PBUX-026 | P1 | FIXED | 006 File actions | Shared extension classifier labels audio/video actions accurately, hides unsupported media actions and guards same-path extraction. |
| PBUX-027 | P1 | FIXED | 006 Sharing | Copy Link writes canonical path with confirmation; named targets are attempted with visible generic fallback and retryable failure. Android/iOS app-switch behavior remains queued for manual verification. |
| PBUX-028 | P2 | FIXED | 006/009 Vault setup | Typed open/move intent survives setup cancel/failure and resumes exactly after successful PIN setup. |
| PBUX-029 | P2 | FIXED | 006 Filters | Filtered-empty state is distinct and offers return to All. |
| PBUX-030 | P0 | VERIFIED_FIXED | 007 Playlists | Production UI can add media to playlists and play populated playlists. |
| PBUX-031 | P0 | VERIFIED_FIXED | 007/009 Vault playback | Authorization loss stops protected playback and cleans temporary plaintext. |
| PBUX-032 | P1 | FIXED | 007 Player | Tokenized open cancellation prevents late playback after Back, lifecycle cancellation or disposal. |
| PBUX-033 | P1 | FIXED | 007 Playlist playback | Async path resolution filters missing entries, explains all-missing lists and avoids retry loops. |
| PBUX-034 | P1 | FIXED | 007 Player controls | Live media-kit playlist state drives current item/index, boundary controls and retry target. |
| PBUX-035 | P2 | FIXED | 007 PiP | Dart/native PiP gating requires visual media and actual platform support; rejection remains visible. |
| PBUX-036 | P1 | FIXED | 008 Playlists | Explicit loading/ready/error state; retry and generation guards prevent false empty or stale hydration. |
| PBUX-037 | P1 | FIXED | 008 Playlists | FIFO mutations persist before publishing and retain the last committed state on failure. |
| PBUX-038 | P1 | FIXED | 008 Playlist rename | Shared name dialog validates, awaits persistence and updates overview/detail consistently. |
| PBUX-039 | P1 | FIXED | 008 Playlist delete | Confirmation/retry changes membership only; underlying media files are retained. |
| PBUX-040 | P2 | FIXED | 008 Playlist create | Shared dialog rejects blank names inline and creates optional initial membership atomically. |
| PBUX-041 | P0 | VERIFIED_FIXED | 009 Vault security | Authentication waits for authoritative persisted lockout/security state and fails closed. |
| PBUX-042 | P1 | NEEDS_MANUAL_VERIFICATION | 009 Vault entry | PIN-existence loading must never present existing Vault as first-time setup. |
| PBUX-043 | P1 | FIXED | 009 Vault setup | Transactional selected credentials, truthful partial recovery and operation-lifetime setup UI. |
| PBUX-044 | P1 | FIXED | 009/010 Vault auth | Files, retained Vault and Settings gates preserve typed decoy, lockout, wipe-threshold and persistence-failure outcomes without disclosing decoy access. |
| PBUX-045 | P1 | FIXED | 009/010 Biometrics | Normal, retained-entry and Settings flows are support-aware, lifecycle-owned and keep PIN fallback on cancellation/error. |
| PBUX-046 | P1 | FIXED | 009 Vault list | Protected-index loading, ready-empty, error and retry are explicit and generation-guarded. |
| PBUX-047 | P0 | VERIFIED_FIXED | 010 Vault credentials | PIN writers require four digits and reject primary/decoy equality before persistence. |
| PBUX-048 | P2 | FIXED | 010 Fresh auth | The approved one-minute fresh-authentication window is reused exactly once across Settings entry and immediate credential action. |
| PBUX-049 | P2 | FIXED | 010 Credential update | Primary/decoy replacement is rollback-capable; invalid, pending, failure and retry states preserve the prior credential. |
| PBUX-050 | P0 | VERIFIED_FIXED | 011 Vault restore | Restore reaches the active library, preserves source on failure and refreshes Files. |
| PBUX-051 | P1 | FIXED | 011 Vault deletion | Permanent delete is authorized, single-flight, absence-confirmed and retains a localized retryable failure. |
| PBUX-052 | P1 | NEEDS_MANUAL_VERIFICATION | 011 Vault staging | Encryption staging is never shown as protected user media and is recoverable after restart. |
| PBUX-053 | P1 | FIXED | 012 Subscription | Active subscribers can reach subscription details and store management. |
| PBUX-054 | P1 | FIXED | 012 Billing startup | Transient billing initialization can retry without app restart. |
| PBUX-055 | P2 | FIXED | 012 Purchase/restore | Failure retains selection and offers retry; cancellation remains clean. |
| PBUX-056 | P2 | FIXED | 013 Preferences | Theme/language persistence failure is visible and does not publish false success. |
| PBUX-057 | P2 | NEEDS_MANUAL_VERIFICATION | 013 Theme race | Latest explicit theme wins over older hydration/save completion. |
| PBUX-058 | P1 | FIXED | 014 Paste Link | Invalid/network input has pending, actionable error, retry and cancellation states. |
| PBUX-059 | P1 | FIXED | 014 Preview context | Displayed source/metadata/media always belong to the current preview page. |
| PBUX-060 | P1 | NEEDS_MANUAL_VERIFICATION | 014 Resolution race | Only the latest active resolution can publish state after cancel/change/dispose. |
| PBUX-061 | P2 | NEEDS_MANUAL_VERIFICATION | 014 HTTP errors | Main-frame HTTP failure is an actionable load error, not successful preview. |
| PBUX-062 | P1 | FIXED | 014 Download handoff | View progress reveals Downloads containing the queued task from every entry stack. |
| PBUX-063 | P1 | FIXED | 015 History hydration | First new visit merges with authoritative saved history instead of replacing it. |
| PBUX-064 | P1 | NEEDS_MANUAL_VERIFICATION | 015 History mutations | Concurrent mutations apply to latest committed state without restoring removed entries. |
| PBUX-065 | P2 | FIXED | 015 History recovery | Decode failure differs from empty and cannot be overwritten by an ordinary visit. |
| PBUX-066 | P2 | FIXED | 015 History grouping | History exposes approved Today/Yesterday/date grouping. |
| PBUX-067 | P1 | FIXED | 016/017 Bookmark persistence | Save/folder success follows persistence; failure retains input and retry. |
| PBUX-068 | P2 | FIXED | 016 Bookmark folders | Loading/error cannot masquerade as no selectable folders. |
| PBUX-069 | P2 | FIXED | 016 Bookmark duplicates | Duplicate handling explains the existing item and actual applied change. |
| PBUX-070 | P1 | FIXED | 016 Bookmark recovery | Decode failure differs from empty and cannot be overwritten by normal save. |
| PBUX-071 | P2 | NEEDS_MANUAL_VERIFICATION | 016 Bookmark Back | System/app Back restores parent folder before leaving Bookmarks. |
| PBUX-072 | P2 | FIXED | 017 Folder move | Nested equal-name destinations remain distinguishable. |
| PBUX-073 | P2 | NEEDS_MANUAL_VERIFICATION | 017 Pending move | Leaving pending mutation cannot hide its eventual result or failure recovery. |
| PBUX-074 | P1 | FIXED | 017 Folder delete | Retry verifies durable deletion; speculative cache is not proof of success. |
| PBUX-075 | P1 | FIXED | 018 Batch media type | `DownloadMediaType` survives queue/DAO v6 and routes audio, image and video publication correctly. |
| PBUX-076 | P1 | FIXED | 018 Batch result | Coordinator continues after per-item failure; sheet reports partial outcomes and retries failures only. |
| PBUX-077 | P2 | FIXED | 018 Batch scan | Scan settles as populated, empty/rescan or actionable error with retry. |
| PBUX-078 | P2 | NEEDS_MANUAL_VERIFICATION | 018 Scan ownership | Results remain owned by the requested page; superseded scans cannot surface stale data. |
| PBUX-079 | P1 | FIXED | 018 Manifest handling | Shared direct-media policy rejects HLS manifests/segments before queueing. |
| PBUX-080 | P2 | FIXED | 018 Filename decoding | Batch filenames use decoded URI path segments exactly once. |

## 7. Milestone implementation notes

### PBUX-FLOW-005 — Download lifecycle

Flow 005 implementation and focused corrective review are complete.
PBUX-012/013/014/015/016/017/018/019 are `FIXED`. PBUX-014 remains a required
regression contract.

The implementation and focused verification steps are complete in the active
plan. Do not begin Flow 006 without a new plan derived from this reconciled
state; no Flow 006 implementation is included in Flow 005.

### PBUX-FLOW-006 — Files and local media

Implementation and focused verification are complete for PBUX-021–029. Focused
totals: 2/2 (Files states), 3/3 (Device Media), 2/2 (local routing), 8/8 (file
mutation propagation), 3/3 (media-type actions), 5/5 (sharing), and 3/3 (Vault
setup continuation). Targeted Flutter analysis found no issues and scoped
`git diff --check` exited 0. Android compile was not run because no JDK is
installed; device-only permission, MediaStore and app-switch checks remain in
the manual queue.

### Remaining-flow corrective audit checkpoint — 2026-09-08

IN PROGRESS, not a completed audit of all remaining flows. Corrected Device
Media stale permission/query/page completions with generation ownership, and
serialized playlist reloads with mutations so an old read cannot overwrite a
committed rename. Both regressions failed before correction. Focused Device
Media, playlist management and Player regression tests passed 24/24.

At this checkpoint PBUX-025 was REOPEN (resolved below): filesystem-first mutation followed by DAO/playlist failure
has no retained recovery intent; rerunning rename/delete/move against a removed
source cannot repair references. Current tests mock away actual source removal
and assert only that the error is thrown. Do not remove file-management
capability to resolve this. Finish Flow 006–008 review, then 012–015; prior
009–011 and 016–018 audit work is not to be repeated. See `.codex/HANDOFF.md`.
Device permissions, native PiP and app-switch verification remain manual.

### PBUX-025 durable recovery correction — 2026-09-09

Implemented the approved prepared/committed private SQLite journal for rename,
delete, move-to-Vault and restore. Confirmed outcomes retry DAO/playlist writes
only; journal removal follows durable metadata and in-memory synchronization.
Startup replays pending metadata before UI; a localized shell banner offers
single-flight Retry and refreshes Library. Unconfirmed interrupted outcomes keep
their records and warnings; unrelated file operations remain usable.

AUTOMATED: 50 focused journal/coordinator/playlist/no-clobber/navigation tests
passed, followed by 19 final journal/coordinator/banner tests (overlapping runs).
Restart tests close/reopen the real SQLite journal. One scoped independent STATIC
review found no significant issue. Device process termination between filesystem
commit and journal acknowledgement remains MANUAL/UNVERIFIED; that uncertain
state is covered by a fail-closed automated test, not claimed recovered. This
closes PBUX-025, not the rest of the remaining-flow audit.

### PBUX-FLOW-007 — Player playback journey

Implementation and focused verification are complete for PBUX-032–035. The
focused Flow 007 suite passed 6/6 tests; direct regressions passed 13/13 across
Player, playlist add/play and Vault playback. Targeted Flutter analysis found
no issues and `git diff --check` exited 0. Android native PiP compilation and
device behavior remain in the manual queue because this environment has no
JDK.

### PBUX-FLOW-008 — Playlist management

Implementation and focused verification are complete for PBUX-036–040. The
focused Flow 008 suite passed 13/13 tests; direct playlist/player/Files
regressions passed 16/16. Targeted Flutter analysis found no issues and
`git diff --check` reported no whitespace errors (only existing LF→CRLF
normalization warnings). No Flow 009 work is included in this Flow 008 note.

### PBUX-FLOW-009 — Secure Vault access lifecycle

Implementation and focused verification are complete for PBUX-043, the Flow
009 portions of PBUX-044/PBUX-045, and PBUX-046. Credential setup now commits
selected secure-storage values transactionally with truthful recovery; Files
and the retained Vault gate preserve typed PIN/biometric outcomes and one
continuation boundary; protected-index loading has explicit loading/ready/error
states with retry and authorization-generation guards.

Changed surfaces: Vault service/security and access controller, Files and
retained Vault screens, shared wipe dialog, ARB/generated localization, and
the four focused setup/entry/index test files.

Focused verification passed: 21 setup/service/controller/entry/index tests, 31 setup-continuation,
Vault UI, PBUX-041 and PBUX-047 tests, and 12 PBUX-031/PBUX-050 tests (64 total).
Targeted Flutter analysis found no issues; `git diff --check` exited 0 with existing
LF-to-CRLF normalization warnings only. Flow 009 scope is complete; Settings
completion is recorded in the Flow 010 note below.

### PBUX-FLOW-010 — Vault Security Settings Lifecycle

Implementation and focused verification are complete for PBUX-044, PBUX-045,
PBUX-048 and PBUX-049. Settings gates now preserve typed authentication outcomes,
reuse the one-minute fresh-auth window, support lifecycle-safe biometric
enrollment with PIN fallback, and keep credential/biometric persistence
truthful with rollback or retry on failure.

Focused verification passed 49/49 tests across the three new Settings/credential
suites and the PBUX-041, PBUX-043/045, PBUX-047 regression suites. Targeted
Flutter analysis found no issues; `git diff --check` exited 0 with existing
LF-to-CRLF normalization warnings only. Flow 011 is next; Flow 012 was not
started.

### PBUX-FLOW-011 — Secure Vault Protected-File Management

Implementation and focused verification are complete for PBUX-051. Permanent
Vault deletion retains the service authorization boundary, awaits and confirms
filesystem absence (including idempotent missing and delete-then-error cases),
and uses a dialog-owned single-flight confirmation with localized retryable
failure. Confirmation closes only after deletion; Vault-index reload errors use
the existing index error state. PBUX-050 remains `VERIFIED_FIXED` and PBUX-052
remains `NEEDS_MANUAL_VERIFICATION` pending physical Android/iOS interruption
evidence. Startup still awaits stale Vault plaintext/staging cleanup before
`runApp`; cleanup/recovery after process termination remains device-unverified.

Focused verification passed 52 tests (26 + 26) across deletion service/UI,
Vault index, restore, privacy cleanup, and PBUX-020/PBUX-025 regressions.
Targeted Flutter analysis found no issues; `git diff --check` exited 0 with
existing LF-to-CRLF normalization warnings only. Flow 012 followed this
milestone and is recorded below.

### Flow 009–011 corrective audit — 2026-09-06

Corrected fail-open empty-PIN verification when the primary credential is
missing; late unlock after revocation during authentication persistence or
first-time setup; overlapping primary/decoy updates; unverified setup rollback;
and pending Settings authentication/credential/biometric work surviving disposal
or revocation. Credential and biometric mutations are single-flight; revoked
biometric persistence restores the prior setting before reporting failure.

Regression cases failed before correction. Focused runs passed 81 security,
setup, index, entry, restore and plaintext-cleanup tests; 16 final controller/
Settings tests; and 6 deletion UI tests using real temporary-file deletion,
including revoke-before-completion cases (runs overlap). PBUX-042/PBUX-052 and
real device biometrics/secure-storage/lifecycle verification remain manual;
no plan checkbox or manual status was promoted by this audit.

### PBUX-FLOW-012 — Subscription acquisition and management

Implementation and focused verification are complete for PBUX-053–055. Billing
initialization is retryable and single-flight with configuration/listener
ownership; purchase and restore expose typed outcomes while preserving
RevenueCat-authoritative entitlements; cancellation/failure retain the
acquisition screen and selected package; active recurring users can reach
validated store management.

Focused verification passed 32 tests across the new service/UI suites and
direct subscription, settings-card, subscription-state and entitlement
regressions. Targeted Flutter analysis found no issues; scoped `git diff --check`
exited 0 (only existing LF-to-CRLF normalization warnings). Store sandbox
purchase, cancellation, restore, management URL, refund/revocation and relaunch
reconciliation remain `UNVERIFIED` pending supported-device verification.

### PBUX-FLOW-013 — Theme and language preference lifecycle

Implementation and focused verification are complete for PBUX-056. Theme and
locale persistence now uses typed loading/saving state, injectable stores,
hydration epochs and FIFO writes; failed saves retain the attempted choice
without publishing it, while locale and `Intl.defaultLocale` change only after
authoritative persistence. Settings exposes localized pending/load/save retry
feedback and keeps language selection open until success.

Focused verification passed 26 tests across preference lifecycle, theme,
language and Settings regressions. Targeted Flutter analysis found no issues;
scoped `git diff --check` exited 0 (only existing LF-to-CRLF normalization
warnings). PBUX-057 remains `NEEDS_MANUAL_VERIFICATION` for delayed
hydration/save behavior across relaunch and device timing.

### PBUX-FLOW-014 — Paste Link preview and download handoff

Implementation and focused verification are complete for PBUX-058, PBUX-059 and
PBUX-062. Paste Link now exposes pending/actionable validation failures with
retry/cancel, keeps preview metadata/media/Referer owned by the current page
session, and delegates View progress to reveal Downloads while removing only
the covering Paste Link route. Local media routing, quality-picker re-entry,
navigation and entitlement regressions remain intact.

Focused verification passed 44 tests across controller/entry ownership and the
listed direct regressions; targeted Flutter analysis found no issues and scoped
`git diff --check` reported no whitespace errors (only existing LF-to-CRLF
normalization warnings). PBUX-060 (resolution cancellation/supersession timing)
and PBUX-061 (production WebView main-frame HTTP errors) remain
`NEEDS_MANUAL_VERIFICATION` with their existing device steps.

### PBUX-FLOW-015 — Browser History lifecycle

Implementation and focused verification are complete for PBUX-063, PBUX-065 and
PBUX-066. History now hydrates from the dedicated `browser_history_v1` store
before any mutation, treats malformed records as a recoverable load error
without overwriting raw bytes, provides explicit retry, and renders immutable
local-calendar Today/Yesterday/date groups while preserving each item's actions.

Focused verification passed 32 tests across hydration/persistence/recovery,
History UI and browser/settings regressions; targeted Flutter analysis found no
issues and scoped `git diff --check` reported no whitespace errors (only
existing LF-to-CRLF normalization warnings). PBUX-064 remains
`NEEDS_MANUAL_VERIFICATION` for concurrent mutation ordering and relaunch.

### PBUX-FLOW-016 — Bookmark save and reopen lifecycle

Implementation and focused verification are complete for PBUX-068, PBUX-069,
PBUX-070 and the bookmark add/Rename/Edit URL portion of PBUX-067. Bookmark
storage now decodes strictly through an injectable `bookmarks_v2` store, keeps
load failures non-destructive with explicit reload, exposes live folder loading
and retry in the Add bookmark sheet, returns truthful duplicate/missing
outcomes, and keeps async form input open and retryable until persistence
success. Folder Create/Rename and durable delete remain in Flow 017, so PBUX-067
stays `OPEN`; PBUX-071 remains `NEEDS_MANUAL_VERIFICATION`.

Focused verification passed 26 tests across strict service/provider, add-folder
UI, Rename/Edit URL, bookmark view/action and browser-tab regressions; targeted
Flutter analysis found no issues. Device system-Back behavior remains queued
under PBUX-071.

### PBUX-FLOW-017 — Bookmark folder lifecycle

Implementation and focused verification are complete for PBUX-067, PBUX-072 and
PBUX-074. Folder Create/Rename now await typed persistence outcomes; move
destinations use cycle-safe ancestor paths so equal names remain distinguishable;
and record-only deletion reloads and verifies durable subtree absence, including
false/throw write reconciliation and already-absent retries. PBUX-073 remains
`NEEDS_MANUAL_VERIFICATION` for leaving a slow move through Back/drag/barrier.

Focused verification passed 27 tests across bookmark persistence, folder forms,
path/move, delete, view/action and browser-tab regressions; targeted Flutter
analysis found no issues and scoped `git diff --check` reported no whitespace
errors (only existing LF-to-CRLF normalization warnings).

### PBUX-FLOW-018 — Batch media discovery, selection and download

Implementation and focused verification are complete for PBUX-075, PBUX-076,
PBUX-077, PBUX-079 and PBUX-080. `DownloadMediaType` is persisted through DAO
schema v6 with v5 audio-bit migration; typed publication routes image/audio/
video to the matching library surface; batch queueing returns immutable
accepted/failure results and retries only failures; scan failures/empty results
are actionable and stale page results are discarded; HLS manifests/segments are
rejected and encoded filenames decode once. The image path hides Play and direct
audio avoids unnecessary conversion while preserving the existing conversion
fallback for single media.

Focused Flow 018 verification passed 64 tests across parser/direct-media policy,
queue/coordinator, sheet partial results, DAO codec/migration, file-store and
Android publication protocol, PBUX-016/PBUX-017/Paste Link regressions and the
entitlement matrix. Targeted Flutter analysis found no issues and scoped
`git diff --check` found no whitespace errors (only existing LF-to-CRLF
normalization warnings). PBUX-078 remains `NEEDS_MANUAL_VERIFICATION` for a
delayed real-WebView scan while changing page/tab or leaving Browser; Android
MediaStore image/audio/video publication remains device/manual evidence.

### Remaining implementation plan index

Planning is complete for the remaining audited milestones. Execute these plans
sequentially; their creation does not change any finding status:

- [`PBUX-FLOW-012`](docs/superpowers/plans/2026-09-06-pbux-flow-012.md)
- [`PBUX-FLOW-013`](docs/superpowers/plans/2026-09-06-pbux-flow-013.md)
- [`PBUX-FLOW-014`](docs/superpowers/plans/2026-09-06-pbux-flow-014.md)
- [`PBUX-FLOW-015`](docs/superpowers/plans/2026-09-06-pbux-flow-015.md)
- [`PBUX-FLOW-016`](docs/superpowers/plans/2026-09-06-pbux-flow-016.md)
- [`PBUX-FLOW-017`](docs/superpowers/plans/2026-09-06-pbux-flow-017.md)
- [`PBUX-FLOW-018`](docs/superpowers/plans/2026-09-06-pbux-flow-018.md)

### PBUX-016 corrective review result

- Classification: `FIXED` after focused corrective implementation.
- Durable corrections: `MainActivity.kt:328-345` now uses checked synchronous
  legacy journal persistence; `download_file_store.dart` tracks `committing`,
  copies through owned staging, and writes `published` before deleting source;
  provider repair deletes a distinct private source only after completed DAO
  persistence.
- Evidence: focused publication/provider tests pass; targeted Dart analysis is
  clean; scoped diff check exits `0`. Android build/device execution remains in
  the manual verification queue because this environment has no JDK.

### Production readiness audit — 2026-09-09

Full production discovery is recorded in
[`docs/audits/2026-09-09-production-readiness-audit.md`](docs/audits/2026-09-09-production-readiness-audit.md)
with all 58 `PRODUCTION.md` domains mapped. Current release verdict:
`FAIL / BLOCKED`. Confirmed P1 failures are PR-006 (RevenueCat release
`--dart-define`/dotenv mismatch), PR-007 (iOS media-kit video resolves to a
stub without an iOS native library), and PR-008 (CI `dart analyze lib/ test/`
is red). P0 release holds are placeholder Android/iOS identities and missing
core paid-journey release evidence; these require owner/store/device inputs,
not guessed code changes.

Current official requirements were checked 2026-09-09: Google Play API 36 for
new apps/updates from 2026-08-31, Billing Library 7 deadline 2026-08-31 with
extension to 2026-11-01, Android 16 KB update enforcement 2027-02-01, and
Apple iOS/iPadOS 26 SDK submissions from 2026-04-28. Android target/compile SDK
36 is `PASS (static only)`; artifact, device, signing, store, iOS archive,
privacy/legal and native 16 KB evidence remain `BLOCKED`/`UNVERIFIED`.

Executable P0/P1 work is listed in
[`docs/plans/2026-09-09-production-p0-p1-tasks.md`](docs/plans/2026-09-09-production-p0-p1-tasks.md).
No production code was changed by this discovery audit.

### Production readiness audit — 2026-11-26

Updated discovery audit is recorded in
[`docs/audits/2026-11-26-production-readiness-audit.md`](docs/audits/2026-11-26-production-readiness-audit.md)
across all 58 `PRODUCTION.md` domains (`TASK-PR-01`..`TASK-PR-14` plus `PBUX-007`,
`PBUX-009`, unused `mipmap-*/ic_launcher.png` removal, and `ffmpeg_kit_flutter_new_audio`
LGPL 3.0 migration completed locally). Android verification ran via local Android
Studio JBR 21 and Android SDK 36 (`Kotlin 2.4.21`, `:app:dependencies --configuration
releaseRuntimeClasspath` -> `billing:9.1.0` / `firebase-bom:35.2.0`,
`flutter build apk --debug --no-pub` exit `0`, `zipalign -c -P 16` exit `0`, and
`llvm-readelf` 16 KB alignment verified on all `33` `arm64-v8a`/`x86_64` `.so`
libraries). Signed release AAB/R8 build, Play/Firebase/UMP/RevenueCat consoles,
and device QA (`TASK-PR-15`..`TASK-PR-17` & `## 8`) remain external/hardware gates.
Official cutoffs re-verified `2026-11-26`: API 36 (`2026-08-31`), Billing 7 cutoff
(`2026-11-01`), 16 KB (`2027-02-01`), Xcode 26 / iOS 26 (`2026-04-28`).
See [`docs/plans/2026-11-26-production-p0-p1-tasks.md`](docs/plans/2026-11-26-production-p0-p1-tasks.md).

## 8. Manual verification queue

### PR-008 targeted correction — 2026-09-10

The three recorded analyzer defects are resolved: lifecycle fake now accepts
the current nullable media-type/audio arguments; unused history import removed;
preference fake throws its matched error. No production behavior changed.
AUTOMATED: the three directly affected test files passed 18/18;
`dart analyze lib/ test/` reports no issues; scoped diff check passes.
Full CI/coverage run and signed build remain UNVERIFIED, not implied by these
targeted checks. Next independent production-code correction: PR-006 RevenueCat
configuration mismatch; do not wait on owner-deferred registration inputs.

Do not translate these directly into implementation work:

- PBUX-042 — cold-start Vault entry during delayed PIN-existence load.
- Flow 009/010 biometric device check — on supported enrolled Android/iOS,
  verify biometric entry and Settings enablement, cancellation/error PIN
  fallback, persistence across relaunch, unsupported-device disabling, and
  rejection of late success after background/revoke.
- PBUX-052 — real-device restart with interrupted Vault encryption staging.
- PBUX-057 — theme hydration/save race across relaunch.
- PBUX-060 — Paste Link cancellation/supersession/disposal timing.
- PBUX-061 — main-frame HTTP error callback behavior in the production WebView.
- PBUX-064 — concurrent history mutation ordering with actual persistence.
- PBUX-071 — Android/iOS system Back through nested bookmark folders.
- PBUX-073 — leave the move sheet during slow/failing persistence.
- PBUX-078 — change page/leave during a delayed batch scan.
- PBUX-022/PBUX-024 — Android permission return, Settings handoff, and
  MediaStore/device pagination on supported physical devices.
- PBUX-027 — Android/iOS named-app share availability and generic fallback
  after returning from the external share target.
- PBUX-028 — first-time PIN setup and intent continuation with real secure
  storage/authentication on supported devices.
- PBUX-035 — on an Android API 26+ device/emulator, verify that known audio
  hides PiP, supported visual media enters PiP, and a native false/error result
  keeps Player visible with the localized failure message.
- Flow 005 Android publication — verify MediaStore and legacy publication,
  restart reconciliation after interrupted commit, and notification behavior
  on supported devices.

Each manual record's exact existing evidence and steps remain in the audit
archive. Batch device checks at a milestone unless later work depends on the
uncertainty.

## 9. Release readiness

Verdict as of `2026-11-26`: **`NEEDS_MANUAL_VERIFICATION`** (local Dart,
LGPL `ffmpeg_kit_flutter_new_audio`, Kotlin/Gradle debug APK, Billing `9.1.0`
classpath, and 16 KB `.so` ELF alignment verified locally; remaining gates
require release keystore/secrets, CI R8/signed AAB build, Play/Firebase/AdMob/
RevenueCat consoles, and physical-device QA). Before cutting an Android release:

- execute signed release `TASK-PR-15` in CI (`app-release.apk`/`.aab`,
  `apksigner verify --print-certs`, R8 shrink + Crashlytics symbol upload);
- execute `TASK-PR-16` in Play / Firebase / AdMob UMP / RevenueCat consoles
  (hosted privacy policy/terms URLs, Data Safety, `READ_MEDIA_VIDEO` &
  `FOREGROUND_SERVICE` declarations, RevenueCat Non-Consumable/Restore Behavior,
  App Check Play Integrity, and live Play purchase/base-plan/restore);
- execute `TASK-PR-17` and the deduplicated `## 8` manual queue on physical
  Android devices;
- keep iOS release gated/deferred until iOS verification is explicitly resumed.

## 10. Evidence and maintenance

- Full pre-compaction audit, original problems, historical line evidence,
  implementation reports, reopen reasons and focused reviews:
  [`docs/audits/PBUX_AUDIT_HISTORY.md`](docs/audits/PBUX_AUDIT_HISTORY.md).
- Documentation structure decision:
  [`docs/archive/superpowers/specs/2026-09-05-project-source-of-truth-compaction-design.md`](docs/archive/superpowers/specs/2026-09-05-project-source-of-truth-compaction-design.md).
- Older project snapshot: [`docs/archive/PROJECT_STATUS.md`](docs/archive/PROJECT_STATUS.md).

Maintenance rules:

- Update a ledger row only when durable state changes.
- Add at most a concise implementation/verification note to the active plan;
  do not paste walkthroughs or command transcripts into this file.
- Preserve previous evidence in the audit archive instead of rewriting history.
- When a review reopens a finding, record the exact defect and minimum scope in
  a dated audit entry, then change the compact ledger status.
- Keep `PROJECT.md` below roughly 600 lines unless additional current product
  truth genuinely requires more.
