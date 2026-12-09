# PBUX-016 Publication Recovery Corrective Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make Android publication journal and custom-directory publication failures recoverable without losing the private source or falsely re-queuing a published download.

**Architecture:** Keep the existing SQLite `publicationPrepared` identity as the provider authority, and make the native/custom publication layer expose an explicit commit-in-progress state. Custom filesystem publication copies into an owned staging file, performs a no-replace install, records the published state, and deletes the private source only after durable publication bookkeeping. Legacy Android journal writes become synchronous and checked so a relaunch cannot observe a missing publication identity after SQLite has committed it.

**Tech Stack:** Flutter/Dart, Riverpod, sqflite, Android Kotlin/SharedPreferences, filesystem no-replace publication, focused Flutter tests.

**Spec:** [`PROJECT.md`](../../../PROJECT.md) PBUX-016 corrective review; historical reopen evidence in [`docs/audits/PBUX_AUDIT_HISTORY.md`](../../audits/PBUX_AUDIT_HISTORY.md).

## Global Constraints

- Modify only PBUX-016 publication/recovery code and its focused tests; do not begin Flow 006.
- Do not infer publication from a normal filename extension or arbitrary path existence.
- Never delete the private source before publication ownership/state is durable.
- A publication collision must preserve the competitor and the private source.
- A failure must leave an explicit non-queued recovery identity or a truthful retryable failure; never silently fall through to ordinary network retry.
- Keep existing PBUX-012/013/014/015/017/018/019 behavior unchanged.
- Use focused tests, targeted analysis and `git diff --check`; do not run aggregate or repo-wide suites.

---

### Task 1: Add failing publication-recovery boundary tests

**Files:**

- Modify: `video_downloader_app/test/services/download_file_store_test.dart`
- Modify: `video_downloader_app/test/features/downloads/providers/pbux_016_completion_ordering_test.dart`

**Interfaces:**

- Consumes: existing `DownloadFileStore` publication protocol and provider recovery identity.
- Produces: regression tests for custom journal-write failure, explicit commit-in-progress inspection, and cleanup of a private source after durable published repair.

- [ ] **Step 1: Add a custom publication journal failure seam test**

Inject a publication-state writer that throws only when asked to write `published`. Prepare a real source file and assert that `commitPublication` fails while the source remains present and the exact publication identity inspects as `published` through the commit-in-progress state. Assert a competitor is never overwritten.

- [ ] **Step 2: Add provider restart-repair cleanup coverage**

Use a task whose `recoveryPhase` is `publicationPrepared`, whose private source still exists, and whose injected publication probe reports `published`. Call `resume(task.id)` and assert the task becomes `completed`, the completed DAO write occurs, the private source is removed only after that write, and no engine start/queued transition occurs.

- [ ] **Step 3: Run only the two focused tests and confirm the new cases fail**

Run:

```powershell
flutter test test/services/download_file_store_test.dart test/features/downloads/providers/pbux_016_completion_ordering_test.dart
```

Expected: the new assertions fail against the current source because custom commit deletes the source before its `published` journal write and provider published-repair returns without cleaning a distinct private source.

### Task 2: Implement durable journal and custom commit protocol

**Files:**

- Modify: `video_downloader_app/lib/services/download_file_store.dart`
- Modify: `video_downloader_app/android/app/src/main/kotlin/com/example/video_downloader_app/MainActivity.kt`

**Interfaces:**

- Consumes: Task 1 failing tests and existing `PreparedDownloadPublication` protocol.
- Produces: checked synchronous legacy journal writes and custom publication states `prepared`, `committing`, and `published` with owned staging inspection.

- [ ] **Step 1: Make the legacy Android journal synchronous and checked**

Replace the `SharedPreferences.edit().apply()` chain in `preparePublication` with one `.commit()` call. If it returns `false`, delete the newly-created staging reservation and throw; return the publication identity only after the journal is durably recorded.

- [ ] **Step 2: Add an injectable custom publication-state writer**

Add a `PublicationStateWriter` constructor seam defaulting to `File.writeAsString(..., flush: true)`. Keep the seam test-only in use; production behavior still uses the default writer.

- [ ] **Step 3: Implement custom commit-in-progress ownership**

For Android custom directories, derive a unique staging path from the reservation identity. Write `committing` before copying, copy the source to staging, install staging at the candidate with `publishFileNoReplace`, then write `published` before deleting the private source. Keep the staging file when a no-replace collision occurs so inspection can distinguish a competitor from an owned completed move.

- [ ] **Step 4: Make inspect and abandon identity-aware**

Interpret `committing` plus an absent owned staging file and a non-empty candidate as the completed owned move; interpret `committing` plus owned staging as still prepared. `abandonPublication` may remove only the reservation and owned staging while the identity is not published, and must never delete a published candidate or a competitor.

- [ ] **Step 5: Run the focused store/protocol tests**

Run:

```powershell
flutter test test/services/download_file_store_test.dart test/services/android_publication_protocol_test.dart
```

Expected: all tests pass, including the new journal-write failure case and the existing no-replace collision cases.

### Task 3: Repair provider cleanup after published inspection

**Files:**

- Modify: `video_downloader_app/lib/features/downloads/providers/downloads_provider.dart`
- Modify: `video_downloader_app/test/features/downloads/providers/pbux_016_completion_ordering_test.dart`

**Interfaces:**

- Consumes: Task 2 `DownloadPublicationProbe.published` recovery result.
- Produces: a provider path that persists completed state first, then removes a distinct private source, for both startup/retry inspection and post-commit error inspection.

- [ ] **Step 1: Add a small distinct-source cleanup helper**

Compare the original source path with the published path. After `_persistCompleted` succeeds, delete the original only when it is distinct from the published path; swallow only cleanup errors after durable completion so a cleanup hiccup cannot regress the completed record.

- [ ] **Step 2: Use the helper in both published-probe branches**

Apply it when `inspectPublication` reports `published` before commit and when a commit throws after the platform has completed publication. Preserve publication identity and the private source when completed persistence fails so a later repair can retry safely.

- [ ] **Step 3: Run the focused PBUX-016 tests and verify green**

Run:

```powershell
flutter test test/features/downloads/providers/pbux_016_completion_ordering_test.dart test/services/download_file_store_test.dart
```

Expected: all tests pass, no engine is started for publication recovery, and no source is deleted before the completed DAO write succeeds.

### Task 4: Focused verification and durable status update

**Files:**

- Modify: `PROJECT.md` PBUX-016/current position only
- Modify: this plan's completion evidence section only

- [ ] **Step 1: Run targeted analysis**

Run `dart analyze` on the changed Dart production/test paths and run the scoped `git diff --check` command. Attempt `:app:compileDebugKotlin` only if a JDK is available; otherwise record the exact environment blocker.

- [ ] **Step 2: Re-run the focused PBUX-016 publication/recovery tests**

Run only the Task 3 command plus `android_publication_protocol_test.dart`; do not run the repository suite.

- [ ] **Step 3: Check the implementation against the reopen reason**

Confirm: legacy journal durability is synchronous/checked; custom commit retains source through journal publication; exact publication identity is the only restart authority; published repair persists completed before private-source cleanup; collisions preserve competitors; ordinary failed tasks still use network retry; no Flow 006 behavior changed.

- [ ] **Step 4: Update status only if all focused evidence passes**

If the checks pass, change PBUX-016 to `FIXED` with a concise corrective-review note and leave Flow 005 implementation status intact. If any required behavior remains unresolved, keep `REOPEN` and record the concrete blocker.

## Completion evidence

- Task 1: new custom journal-write and provider published-repair tests were
  added; the pre-fix run failed at the missing publication-state seam.
- Tasks 2–3: checked synchronous legacy journaling, custom `committing` staging,
  identity-aware inspection/abandon, and post-persistence private-source
  cleanup implemented.
- Focused publication/provider verification: `19/19` tests passed.
- Targeted `dart analyze` over changed Dart production/test paths: no issues
  found.
- Scoped `git diff --check`: exit `0`; only existing LF→CRLF warnings.
- Android Kotlin compile remains `UNVERIFIED` because the environment has no
  `java` executable or `JAVA_HOME`; device-level publication/relaunch checks
  stay in the manual verification queue.
- PBUX-016 is `FIXED`; Flow 005 implementation and focused corrective review
  are complete. No Flow 006 work was started.
