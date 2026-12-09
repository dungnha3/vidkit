# VidKit production P0/P1 task plan

**Date:** 2026-09-09  
**Scope:** release-readiness blockers from the production audit only  
**Companion audit:** [`2026-09-09-production-readiness-audit.md`](../audits/2026-09-09-production-readiness-audit.md)

This plan deliberately does not fix code, change identifiers, invent store
configuration, or modify `PROJECT.md`. It turns the audit findings into small,
executable tasks for the owner/release implementer. P0 is reserved for the
placeholder production identity and the two critical release-journey evidence
holds; PR-006/007/008 and configuration/signing/privacy/device work are P1.
Unverified evidence is not silently treated as a defect.

## Priority and ordering

Owner update (2026-09-10): Android is the current release target; iOS-only
PR-007/PR-009 and iOS evidence are deferred with code retained. Package IDs,
Firebase/store setup and account inputs await owner research; do not let those
inputs block independent Android/shared-code corrections. Work on PR-008 then
PR-006 first. Historical ordering below describes release dependencies, not a
requirement to stop all development. Luna max replaces Luna xhigh only when
delegation is demonstrably cheaper/more effective than direct work.

1. Supply final identity and production ownership inputs (PR-001).
2. Repair the confirmed release defects (PR-006, PR-007, PR-008); PR-008 is the
   cheapest prerequisite for a trustworthy automated gate.
3. Close production configuration, signing, privacy/store, and iOS lane gaps
   (PR-004, PR-005, PR-009).
4. Run the critical Android/iOS release-device matrix (PR-002, PR-003, PR-010)
   and only then decide rollout/rollback readiness.

## Focused task index

| ID | Priority | Task | Current finding | Owner/evidence needed | Stop condition |
|---|---:|---|---|---|---|
| PR-001 | P0 | Replace placeholder Android/iOS application identity and align Firebase/store resources | `com.example.video_downloader_app` and `com.example.videoDownloaderApp` remain in native projects | Product owner supplies final IDs; release owner regenerates/validates matching Firebase and store configuration | Do not edit or guess IDs until supplied; no release submission while any production ID is placeholder. |
| PR-002 | P0 evidence | Verify the core download-to-library journey on release artifacts | Existing functional contracts are not mobile-runtime proof | Android supported device/emulator and iOS device/simulator; test direct video/audio, default/custom destination, publish, Files refresh, play/share, restart/interruption | Record artifact version, device/OS, outcome and logs; any data loss, duplicate publication, or inaccessible output reopens a P0 investigation. |
| PR-003 | P0 evidence | Verify paid entitlement and rewarded-pass journey in store sandboxes | Existing gate code is not store/account proof; purchase path also depends on PR-006 | Google Play/App Store sandbox accounts; purchase, cancel, restore, revoke/expire, manage, one-video pass claim/consume/retry and Free/Pro ad/batch behavior | Record product IDs, entitlement state transitions, receipt/store result, and one-task consumption. Do not call a client-only cached state proof of entitlement. |
| PR-004 | P1 | Complete Android signing and release artifact verification | Release Gradle fails closed without real signing properties; account/keystore unavailable | Secure upload keystore/key properties outside Git, production Android AdMob ID, CI secret permissions; run signed APK/AAB and `apksigner` verification | No credentials/keystore committed. Stop if certificate, application ID, artifact hash, or production config does not match the owner-approved release record. |
| PR-005 | P1 | Complete privacy, legal, and store declaration package | Actual clipboard/browser/Vault/Firebase/AdMob/RevenueCat data flows need provider/store declarations and review | Product/legal owner reviews `PRIVACY_POLICY.md`, Terms, copyright confirmation, Google Play Data Safety, Apple privacy, ads/target audience, deletion/retention/backup statements; confirm explicit user authorization language for third-party media | Do not claim compliance from in-app copy alone. Stop on unresolved ownership, licensing, policy, or jurisdiction uncertainty and escalate for professional review. |
| PR-006 | P1 | FIXED | `release.yaml` passes Android key via `--dart-define`; `PurchaseService` reads dotenv only and throws in release | Implementer chooses one tested source (or an explicit precedence) shared by `EnvConfig` and `PurchaseService`; cover Android and iOS release defines with focused tests | Release startup/purchase initialization obtains the intended platform key without `.env`; missing production key still fails closed; no key value appears in source/logs. |
| PR-007 | P1 | Add compatible iOS native visual media support | `media_kit_video` is resolved but only Android native libs package is declared; iOS pod falls back to stub | Implementer selects a maintained package/version compatible with resolved media-kit, updates lockfile/pods, and verifies iOS archive | On a supported iOS device/simulator, a known local visual file renders, controls work, Back/interrupt stops playback, and audio-only/PiP behavior remains truthful. |
| PR-008 | P1 | FIXED | `dart analyze lib/ test/` has an invalid fake override plus two unused diagnostics | Update the lifecycle fake signature to match `DownloadFileStore.destinationFor` (`bool?` and `DownloadMediaType?`), remove unused import/local, and keep production behavior unchanged | `dart analyze lib/ test/` exits 0; `flutter test --coverage` exits 0; `.github/workflows/pr_checks.yaml` dry-run build remains green. Distinguish any unrelated failure rather than weakening analysis. |
| PR-009 | P1 | Complete iOS production configuration and release lane | Blank `ADMOB_APP_ID_IOS`; validator fails closed; release workflow covers Android only | Supply real iOS AdMob app ID and RevenueCat iOS key through protected release configuration; add/document a macOS/Xcode archive lane, signing, Firebase, pods, and artifact verification | Production xcconfig validation passes only with approved values; archive installs; no test IDs or placeholder IDs are present in the release artifact. |
| PR-010 | P1 | Run the supported-device/platform compatibility matrix | Mobile devices, macOS/Xcode, lifecycle, permissions, MediaStore, notifications, 16 KB, and native media evidence unavailable | Android API 35/36 representative device(s), iOS/iPadOS 26 target, and release-like artifacts; exercise permissions, background/termination/resume, storage pressure, notifications, PiP, WebView, Vault, localization/text scaling, and 16 KB native artifact checks | Record each check as PASS/FAIL/UNVERIFIED with device/OS/artifact. Do not substitute Windows/web for mobile evidence; escalate any data-loss/security/entitlement bypass as P0. |

## PR-006 implementation notes

PR-008 update (2026-09-10): all three recorded static defects corrected in test
files only; affected tests18/18 passed, full `dart analyze lib/ test/` clean,
scoped diff check passed. Remaining full CI/coverage/build evidence is UNVERIFIED.

The current sources expose two incompatible configuration paths:

1. `EnvConfig.getRevenueCatApiKey()` already checks platform-specific
   `String.fromEnvironment` values before its generic fallback.
2. `PurchaseService._revenueCatApiKey` checks `dotenv.maybeGet()` only and
   throws in `kReleaseMode` when the dotenv value is absent.

The implementation should retain fail-closed release behavior and avoid putting
privileged credentials in the client. RevenueCat public SDK keys are still
production configuration and must be selected by platform; they are not a
server secret, but release values must not be accidentally mixed across stores.

## PR-007 dependency constraint

The declared FFmpeg package is `ffmpeg_kit_flutter_new` 4.5.2. It is a forked
dependency and must not be replaced with the retired upstream package merely to
solve the media-kit issue. Evaluate iOS media-kit native support independently,
record the selected maintained package/version, and verify its license/native
artifacts before updating the lockfile.

## External requirements to recheck at execution time

- [Google Play target API requirements](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en)
- [Google Play Billing deprecation FAQ](https://developer.android.com/google/play/billing/deprecation-faq)
- [Android 16 KB page-size guidance](https://developer.android.com/guide/practices/page-sizes)
- [Apple iOS/iPadOS 26 SDK requirement](https://developer.apple.com/news/?id=ueeok6yw)
- [Apple App Review Guidelines, including 5.2.3](https://developer.apple.com/app-store/review/guidelines/)
- [AdMob UMP privacy guidance for Flutter](https://developers.google.com/admob/flutter/privacy)

## Definition of production-ready for this plan

Do not mark this plan complete until:

- PR-001 is resolved with owner-approved final IDs and matching services;
- PR-006, PR-007, and PR-008 have targeted evidence and no known regression;
- PR-004, PR-005, and PR-009 have protected production config, signing, and
  privacy/store evidence;
- PR-002, PR-003, and PR-010 have release-artifact/device records for both
  supported mobile platforms, or an explicitly documented product decision
  narrows the supported release scope;
- current store/platform requirements have been rechecked immediately before
  submission; and
- no new P0 security, privacy, data-integrity, or entitlement bypass is found.

Until then, the release status remains **FAIL / BLOCKED**, with unknown runtime
behavior recorded as **UNVERIFIED** rather than inferred PASS.
