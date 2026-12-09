# PBUX-FLOW-006 Files and Local Media Design

## Goal

Resolve the open PBUX-021–029 findings in the Files library journey while
preserving the verified PBUX-020 no-clobber contract and the already-fixed
PBUX-017 canonical-file action boundary.

## Scope

This flow covers only PBUX-021, PBUX-022, PBUX-023, PBUX-024, PBUX-025,
PBUX-026, PBUX-027, PBUX-028 and PBUX-029. It does not start Flow 007 or
revisit unrelated findings.

## Design

### 1. Explicit library states

Files and Device Media expose distinct loading, populated, genuinely empty,
filtered-empty and error states. Files errors retain Retry plus a location or
Settings action; Device Media errors retain Retry plus Open Settings. A failed
load never becomes an empty library, and loading always settles on success or
failure.

Files filtering remains based on the actual file type. When the unfiltered
library is non-empty but the selected type has no matches, the UI explains that
the selected type has no files and offers an All-filter recovery action.

### 2. Device Media permission and reachability

Device Media requests the minimum existing photo/video permission contract,
renders denial with Retry and Open Settings, and rechecks authorization when
the app resumes. Authorized assets are loaded incrementally with an explicit
page cursor and a load-more boundary; no asset beyond the loaded pages is
silently implied to be unavailable.

### 3. Local-media routing

An already-local `File` is represented as a local-media intent and routes to
Player or local file actions. It never becomes a network `DownloadTask`, never
consumes a download entitlement/pass, and never enters the HTTPS download
engine. Missing local input produces localized, retryable feedback.

### 4. Canonical path propagation

File mutations return a typed result containing old path, new path (if any),
and absence. A single coordinator updates the completed download record and
playlist path references after a successful rename/restore, or removes/marks
references absent after delete/move-to-Vault. Durable writes precede visible
success; failures retain truthful retry state. Vault restore also invalidates
the Files library revision and refreshes dependent views.

### 5. Type-aware actions

Media type is resolved once at the action boundary from the canonical file
metadata/extension contract. Video exposes video playback and valid extraction;
audio exposes audio playback and never self-targets extraction; unsupported
files expose neither media operation. Vault rows use the same classification
and do not offer secure playback for unsupported content.

### 6. Sharing and setup continuation

Copy Link writes the promised clipboard value and confirms it. Share actions
await their result, preserve the sheet until the operation is accepted or
failed, and show localized recovery on missing files or platform failure.
Named-app actions use an explicit platform target when supported and a visible
generic-share fallback otherwise.

Vault entry/move carries a typed continuation intent through first-time PIN
setup. Successful setup resumes the exact requested Vault landing or selected
file move; failed/cancelled setup clears no intent and leaves the user in a
recoverable state.

## Verification contract

Each task has focused unit/widget tests using injected seams, completers and
invocation counters. Tests cover success, failure, retry, cancellation,
permission return, pagination, local routing, path propagation, action
availability and setup continuation. No aggregate or repo-wide suite is run.
Targeted analysis and scoped `git diff --check` are required. Android/iOS
device-only permission, MediaStore and app-switch behavior remains explicitly
manual when it cannot be established in this environment.

## Non-goals

- No Flow 007 player lifecycle work.
- No changes to subscription/entitlement policy beyond preventing local-media
  downloads from consuming a download pass.
- No destination overwrite or weakening of PBUX-020.
- No broad UX audit or unrelated refactor.
