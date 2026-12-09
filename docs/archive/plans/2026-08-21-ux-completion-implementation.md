# UX Completion Implementation Plan

> Execute in phases and stop for product review after each phase. Automated
> tests are deferred by owner request; use static analysis and focused manual
> inspection until the final QA phase.

**Goal:** Implement the approved UX completion design without changing the
download backend contract or adding speculative features.

**Architecture:** Preserve the current Riverpod feature structure. Correct the
existing screens and providers in place, centralize only policies currently
duplicated, and keep Browser, Downloads and Files as the three navigation
domains. RevenueCat remains the billing source of truth.

**Stack:** Flutter, Dart, Riverpod, RevenueCat Purchases, Google Mobile Ads.

---

## Phase 1 — Trust foundation

### Task 1: Make subscription packages truthful

**Files:**
- Modify: `video_downloader_app/lib/features/settings/subscription_screen.dart`
- Modify: `video_downloader_app/lib/services/purchase_service.dart`
- Modify: `video_downloader_app/lib/features/settings/providers/subscription_provider.dart`
- Modify: `video_downloader_app/lib/l10n/app_*.arb`

Render selectable RevenueCat packages with their localized price and duration,
buy the selected package, list only implemented entitlements, preserve Restore,
Terms and Privacy, and expose loading/error/empty states. Verify with `dart
analyze lib/` and a focused diff inspection; do not run tests.

### Task 2: Correct navigation and paste-link promises

**Files:**
- Modify: `video_downloader_app/lib/main_shell.dart`
- Modify: `video_downloader_app/lib/features/downloads/files_screen.dart`
- Modify: `video_downloader_app/lib/features/downloads/paste_and_download_screen.dart`
- Modify: `video_downloader_app/lib/l10n/app_*.arb`

Label the third destination Files, keep Vault as an explicit locked action,
rename the URL CTA to “Open and detect video,” remove unused loading behavior
and preserve existing browser tabs. Verify that empty-state navigation switches
tabs without rebuilding the splash route.

### Task 3: Repair consent and remaining visible copy

**Files:**
- Modify: `video_downloader_app/lib/features/onboarding/onboarding_screen.dart`
- Modify: `video_downloader_app/lib/main_shell.dart`
- Modify: `video_downloader_app/lib/l10n/app_*.arb`
- Regenerate: `video_downloader_app/lib/l10n/app_localizations*.dart`

Default legal and diagnostics consent to off, make Terms and Privacy tappable,
move new visible strings into ARB and eliminate corrupted or mixed-language
copy in the touched flows. Run localization generation and `dart analyze lib/`.

## Phase 2 — Detection, quality and gated-action continuity

### Task 4: Clarify detected-media action and quality information

**Files:**
- Modify: `video_downloader_app/lib/features/browser/browser_tabs.dart`
- Modify: `video_downloader_app/lib/features/downloads/widgets/quality_picker_sheet.dart`
- Modify: `video_downloader_app/lib/models/extract_format.dart` only if required

Use a labeled detected-media CTA and show available thumbnail, duration,
format, resolution, estimated size and entitlement state. Keep unsupported or
unknown metadata honest rather than fabricating values.

### Task 5: Restore the exact gated action after purchase

**Files:**
- Modify: `video_downloader_app/lib/features/downloads/widgets/quality_picker_sheet.dart`
- Modify: `video_downloader_app/lib/widgets/batch_download_sheet.dart`
- Modify: `video_downloader_app/lib/features/settings/subscription_screen.dart`
- Modify: `video_downloader_app/lib/services/feature_gate.dart`

Return a purchase result and resume the selected quality or batch action. A
cancelled purchase returns to the unchanged selection.

## Phase 3 — Completion and ad policy

### Task 6: Consolidate completion observation

**Files:**
- Modify: `video_downloader_app/lib/main_shell.dart`
- Modify: `video_downloader_app/lib/features/downloads/downloads_screen.dart`
- Modify: `video_downloader_app/lib/services/ad_service.dart`
- Modify: `video_downloader_app/lib/config/monetization_config.dart`

Keep one completion observer, show the success result first and use one policy
source for intervals and caps. Exclude detection, permissions, recovery,
completion feedback and Vault from interstitial eligibility.

### Task 7: Enforce the one-task rewarded pass

**Files:**
- Modify: `video_downloader_app/lib/services/feature_gate.dart`
- Modify: `video_downloader_app/lib/features/settings/providers/subscription_provider.dart`
- Modify: `video_downloader_app/lib/services/ad_service.dart`

Persist at most one earned pass, reserve it durably for the selected task,
refund it if task creation fails, and repair interrupted reservations after
restart. The pass grants that task Pro quality and speed only; it does not grant
global ad-free or batch access.

## Phase 4 — Download and Files ownership

### Task 8: Make task state transparent

**Files:**
- Modify: `video_downloader_app/lib/features/downloads/download_item.dart`
- Modify: `video_downloader_app/lib/features/downloads/downloads_screen.dart`
- Modify: `video_downloader_app/lib/features/downloads/providers/downloads_provider.dart`

Expose queued, active, paused, failed and completed states; display byte
progress and measured speed; keep pause/resume/cancel/retry controls contextual.
Do not claim a fixed speed increase.

### Task 9: Make Files canonical for completed media

**Files:**
- Modify: `video_downloader_app/lib/features/downloads/files_screen.dart`
- Modify: `video_downloader_app/lib/features/downloads/file_actions.dart`
- Modify: `video_downloader_app/lib/features/downloads/downloads_screen.dart`

Offer Open in Files on completion and distinguish clearing a task record from
deleting the physical file. Provide Play, Share, Rename, Move to Vault and
Delete, with confirmation for destructive actions.

## Phase 5 — Education and empty states

### Task 10: Add contextual download guidance

**Files:**
- Modify: `video_downloader_app/lib/widgets/feature_guide_dialog.dart`
- Modify: `video_downloader_app/lib/widgets/feature_guides_data.dart`
- Modify: relevant Browser, Downloads and Files empty states

Create short browse/paste and share-link guides using current app imagery,
display them only on first relevant use or explicit Help/empty-state actions,
and retain a dismiss path.

## Phase 6 — Settings cleanup

### Task 11: Group settings and protect destructive actions

**Files:**
- Modify: `video_downloader_app/lib/features/settings/settings_screen.dart`
- Modify: `video_downloader_app/lib/features/settings/settings_sections.dart`

Use Browser, Downloads & Storage, Privacy & Security and Help & About groups;
keep one Pro entry; remove or hide nonfunctional controls; confirm irreversible
clears with exact scope.

## Phase 7 — Accessibility and final QA

### Task 12: Accessibility and theme pass

**Files:** touched UI files from phases 1–6

Replace custom tap targets with standard controls where practical, add semantic
labels and selected states, enforce 48×48 targets and use color-scheme tokens.
Run localization generation and `dart analyze lib/`. Defer the complete test
suite and device matrix until the owner starts the final test phase.
