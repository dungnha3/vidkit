# UX Completion Design

Date: 2026-08-21
Status: Approved direction, pending implementation
Source: `docs/UX_AUDIT.md` and benchmark of 62 competitor screenshots

## Goal

Make the downloader release-ready from the user's perspective: every primary
action must produce the result its label promises, downloads must remain clear
and controllable, monetization must not interrupt critical moments, and Files
and Vault must have an unambiguous relationship.

## Information architecture

The bottom navigation contains Browser, Downloads and Files. Browser owns tabs,
history, bookmarks and media detection. Downloads owns queued, active, failed
and recently completed tasks. Files is the canonical library for completed
local media and contains an explicit locked entry to Vault.

Settings remains a separate route. Its main page contains only high-frequency
options and links to Browser, Downloads & Storage, Privacy & Security, and Help
& About sections.

## Primary download flow

Users enter through the browser, pasted URL or Android/iOS share target. Opening
a URL is labeled “Open and detect video”; it must not claim to download yet.
When media is found, the app exposes a persistent labeled “Video detected —
Choose quality” action. The quality sheet displays thumbnail, duration, format,
resolution, estimated size and Free/Pro state. Copyright confirmation occurs at
the final download decision.

Starting a download never triggers an interstitial. Downloads shows queue
position, downloaded and total bytes, current speed, status and pause, resume or
cancel controls. Completion feedback appears before monetization and offers
Play, Open in Files and Move to Vault. Completed media actions are Play, Share,
Rename, Move to Vault and Delete, with secondary actions under More.

## Monetization

There is no tab limit. A rewarded claim grants Pro quality and multi-thread
speed to exactly one persisted download task; ads and batch download remain
locked. Persistent Pro can enable multi-thread download, described only as
increased download speed whose result depends on the server and network; no
fixed multiplier is advertised.

The paywall renders real RevenueCat packages and localized prices, lists only
implemented benefits and preserves the exact gated action. On successful
purchase, the app resumes that action. Vault PIN, biometrics, encryption and
restore are free; Decoy PIN is Pro. Vault never displays advertising.

## Ads, permissions and engagement

One completion observer controls eligible ads. Interstitials cannot appear
during detection, quality selection, permissions, recovery, completion feedback
or Vault. Notification permission is requested only when the first background
download needs it. Background execution is explained at the same contextual
moment. Default-browser promotion is optional and belongs in Browser settings.

Rating is requested only after multiple successful downloads at a neutral
stopping point. Browser protection blocks intrusive page ads and popups by
default and supports a per-site override.

## Education, localization and accessibility

Mandatory long tutorials are replaced by dismissible contextual guidance using
real app imagery: open or paste a link, play for detection, choose quality and
download. A separate short guide covers sharing or copying a link from another
app. Empty states link to the relevant guide.

All visible copy uses localization resources. Consent starts unchecked and
Terms and Privacy are tappable. Standard Material controls, semantic labels,
48×48 minimum targets, logical focus order, color contrast and 200% text scale
are required.

## Error and recovery behavior

Invalid URLs remain editable. Unsupported media explains the next useful step.
Network loss and interrupted downloads expose Retry or Resume without creating
duplicate tasks. Low storage identifies the required space. Destructive actions
state their exact scope and require confirmation when they cannot be undone.

## Delivery phases

1. Trust foundation: paywall truth, navigation labels, consent, localization.
2. Detection and quality flow, including gated-action restoration.
3. Completion feedback and advertising policy consolidation.
4. Download queue, progress states and Files ownership.
5. Post-download actions, contextual help and useful empty states.
6. Settings and destructive-action cleanup.
7. Accessibility, theme consistency and device QA.

## Acceptance criteria

- Every primary CTA accurately describes the immediate next result.
- Browser, Downloads, Files and Vault have distinct user-visible roles.
- No ad or permission dialog interrupts a critical task result.
- Free, rewarded and Pro benefits match actual behavior and billing data.
- A user can start, monitor, recover, finish and manage a download without
  losing context.
- All supported locales show complete, uncorrupted copy.
- The primary flows remain operable with screen readers and 200% text scaling.
