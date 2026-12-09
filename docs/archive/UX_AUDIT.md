# UX audit

Updated: 2026-08-21

## Scope and confidence

This review covers navigation, primary user journeys, button placement,
monetization, feedback states, localization and accessibility. It is based on
the Flutter widget tree, navigation code and state/service behavior. It also
includes a screen-by-screen benchmark of 62 screenshots from two competing
video-downloader applications supplied by the project owner.

No Android emulator or device is currently available, so visual spacing,
keyboard behavior, text scaling and ad rendering still require a device pass.
No tests were run.

## Executive summary

The core feature set is reachable, but the current experience is not ready for
a store release. The main download journey is understandable once learned,
while several labels and calls to action promise behavior different from what
the next screen actually does. The subscription screen is the largest trust and
store-review risk. Localization is structurally complete but most product UI is
still hard-coded in Vietnamese.

Recommended order: fix trust/navigation issues, then download feedback and ads,
then simplify Settings, and finally complete accessibility and device QA.

The competitor review reinforces the same product direction: the opportunity
is not to add more surface area, but to make detection, quality selection,
progress and post-download actions exceptionally clear while avoiding the
permission pressure, mixed languages and intrusive advertising common in the
category.

## Competitor benchmark (62 screenshots)

### Patterns worth adopting

- Offer contextual, screenshot-based guidance for both supported entry paths:
  browsing inside the app and sharing/copying a link from another app.
- Make detected media obvious with a persistent labeled action. Do not rely on
  an unexplained floating download icon.
- Show thumbnail, duration, resolution and estimated size together before the
  user commits to a download.
- Make download state transparent: queued, active, paused, failed and complete;
  show downloaded/total bytes, current speed and direct pause/resume/cancel
  controls.
- Support a visible queue and simultaneous downloads without implying a fixed
  speed multiplier.
- Provide a concise post-download action sheet with Play, Share, Rename, Open
  location, Move to Vault and Delete.
- Put a useful “How to download” action in empty states.
- Keep browser tabs, history, bookmarks and per-site popup controls available
  without crowding the primary download journey.
- Use badges to communicate detected media and active download counts.

### Patterns to reject

- Gambling, sexual or otherwise unsafe advertising, especially ads that cover
  media, surround the player or sit close enough to cause accidental taps.
- Fixed banners that permanently consume important task space.
- Notification, background-execution or default-browser prompts at first
  launch without immediate user need.
- Rating prompts while a download is running or before the user has completed
  several successful tasks.
- Mixed-language screens, mojibake and untranslated navigation labels.
- Unsubstantiated “fast download” or numeric speed-multiplier claims.
- Advertising disguised as a feature or menu item.
- Destructive actions without confirmation and vague permission explanations
  such as “required for the app to work”.
- Long onboarding carousels for simple operations that can be taught in
  context.

### Competitive positioning

The app should compete on trust and task clarity rather than feature count:
clean localization, predictable monetization, transparent progress, a safe
browsing experience and a genuinely private Vault. The intended product
promise is “download and manage media with fewer interruptions,” not “fastest
downloader”.

## Critical findings

### UX-01 — Subscription screen does not represent the purchasable product

Evidence: `subscription_screen.dart` displays a fixed weekly price and features
such as video editing, batch editing and VIP support. The project configuration
defines monthly, yearly and lifetime prices instead. Purchase behavior fetches
offerings and buys `offerings.first`; the user cannot see or select the actual
package being purchased.

Impact: users may pay for a different package or expect unavailable features.
This is a trust, refund and app-store compliance risk.

Recommendation:

- Render packages and localized prices from RevenueCat offerings.
- Let the user explicitly select a package before purchase.
- List only implemented entitlements.
- Add Restore Purchases, Terms and Privacy actions beside the purchase CTA.
- Keep the close action visible and never preselect a misleading trial claim.

## High-priority findings

### UX-02 — The third bottom tab says Vault but opens the public file library

Evidence: `MainShell` uses the localized Vault label and folder icon for index
2, but index 2 builds `FilesScreen`, whose title is “Thư viện”. Vault is a lock
button inside that screen.

Impact: users cannot form a stable mental model of Files versus Vault and may
believe ordinary files are already protected.

Recommendation: label the tab “Files/Thư viện” with a folder icon. Keep Vault
as an explicit lock action in the Files header, or give Vault its own fourth tab
only if usage data justifies permanent navigation space.

### UX-03 — “Download” on the paste-link screen does not start a download

Evidence: `_startDownload` validates the URL, creates a browser tab and returns
to the browser. The button says “TẢI XUỐNG” and the loading state is never set.

Impact: the result violates the button label and makes the app appear broken.

Recommendation: rename the action to “Mở và phát hiện video” and explain the
next step, or perform extraction and show the quality picker on the same screen.
Do not show an unused “Đang phân tích” state. Separate “Choose local video” from
the URL-download journey.

### UX-04 — Completion ads interrupt the moment users need the result

Evidence: download completion requests an interstitial from both `MainShell`
and `DownloadsScreen`. `MainShell` requests the ad before showing the success
snackbar containing Play, Share and Move to Vault actions. The service enforces
a hard-coded five-minute interval although monetization configuration says ten
minutes.

Impact: an ad can cover the completion feedback and delay the user's intended
action. Duplicate triggers make behavior harder to predict.

Recommendation: keep one completion observer. Show the completion result first;
only consider an interstitial after the user leaves that result or begins a new
non-critical action. Use one ten-minute policy source and retain the session cap.
Never show interstitials in Vault or during permission, error or recovery flows.

### UX-05 — Most of the application ignores the selected language

Evidence: many navigation menus, buttons, settings, empty states, dialogs and
snackbars use Vietnamese literals. The onboarding action itself is hard-coded.
`MainShell` also contains visibly corrupted Vietnamese strings, and the English
splash subtitle contains a broken separator.

Impact: Spanish, Hindi, Chinese and English users receive a mixed-language UI;
some Vietnamese users see unreadable completion and clipboard actions.

Recommendation: move every user-visible string to ARB, repair the corrupted
source strings, regenerate localization, and visually inspect all five locales.

### UX-06 — Terms are accepted by default and cannot be opened in onboarding

Evidence: the terms checkbox starts checked. The last onboarding page shows an
agreement sentence but no tappable Terms or Privacy link.

Impact: consent is not meaningfully informed, and users cannot review the
documents before continuing.

Recommendation: start unchecked, provide separate tappable Terms and Privacy
links, keep diagnostics independently optional and default-off, and preserve the
user's selection only after they explicitly continue.

### UX-07 — Destructive Settings actions execute immediately

Evidence: clearing browsing history, cookies and completed-download history
runs directly on tap. “Cannot be undone” is shown for history without a confirm
step.

Impact: accidental taps cause irreversible loss or sign users out of websites.

Recommendation: add concise confirmation sheets showing the exact scope. Use
Undo only where restoration is genuinely possible.

### UX-08 — Controls look interactive but do nothing

Evidence: Search Engine shows a chevron and “Google”, but its `onTap` is null.
The browser home page also exposes a “Compress Video” card that does nothing,
and displays a literal “Banner Quảng Cáo” placeholder instead of a real ad or
content.

Impact: dead controls train users not to trust visual affordances.

Recommendation: implement the action or remove the row/card until it works.
Never ship an ad placeholder; show a real policy-gated ad or collapse the space.

## Medium-priority findings

### UX-09 — Empty-state navigation resets the whole application

Downloads and Files use `pushNamedAndRemoveUntil('/')` to reach the browser.
The root route is the splash entry point, so this is heavier than switching the
selected tab and may discard navigation state.

Recommendation: switch `tabIndexProvider` to Browser and preserve existing tabs.

### UX-10 — Settings is too long and repeats promotion/help content

Settings mixes appearance, subscription, four tutorials, browser controls,
storage, download recovery, security, diagnostics, legal and app information in
one list. Pro promotion appears as both a subscription section and a second
banner.

Recommendation: keep high-frequency toggles on the main page and group the rest
into Browser, Downloads & Storage, Privacy & Security, and Help & About. Use one
subscription entry with current entitlement status.

### UX-11 — A locked quality selection loses context

Choosing a Pro-only audio quality closes the quality sheet and opens the
subscription screen. Returning from the paywall does not restore the selected
format or quality sheet.

Recommendation: keep the sheet underneath the paywall or return a purchase
result and resume the exact selection.

### UX-12 — Clipboard behavior is surprising

Opening the paste-link page automatically reads and inserts clipboard content.
App resume may also show a clipboard prompt when sniffing is enabled.

Recommendation: make the paste button the primary explicit action. If automatic
detection remains, explain and request the setting during onboarding and avoid
repeated prompts for the same clipboard value.

### UX-13 — Accessibility semantics are largely absent

The reviewed feature code contains custom gesture targets but no explicit
`Semantics` widgets. Bottom navigation labels use 10 px text, and several icon
containers are implemented with `GestureDetector` rather than standard buttons.

Recommendation: prefer `NavigationBar`, `IconButton`, `ListTile` and buttons
with tooltips; add semantic labels, selected states and minimum 48×48 targets.
Verify 200% text scaling, TalkBack/VoiceOver order and color contrast.

### UX-14 — Theme behavior is inconsistent

Files and several sheets use fixed dark colors even when light theme is
selected, while other screens read the active theme.

Recommendation: use color-scheme tokens consistently or declare the entire app
dark-only and remove the nonfunctional choice.

### UX-15 — Download and library information architecture overlaps

Downloads includes completed tasks while Files independently lists downloaded
files. Users can play and manage content from both places, but the distinction
is not explained.

Recommendation: define Downloads as transient activity/history and Files as the
canonical library. Provide “Open in Files” after completion and allow clearing a
completed task without implying deletion of the physical file.

## Recommended navigation model

1. **Browser** — search, browse, detected-media action.
2. **Downloads** — queued, active, failed and recently completed tasks.
3. **Files** — completed local media, playlists and explicit Vault entry.

Settings should remain a top-level route reached from a consistent profile/menu
action. History and Bookmarks belong to the Browser menu. Subscription should
open only from a clear Pro entry or a feature gate that names the exact benefit.

## Recommended primary journey

1. User browses, pastes a URL or shares a link into the app.
2. The app explains only when necessary that the page must be opened and the
   video played for detection.
3. A persistent labeled action appears: “Video detected — Choose quality”.
4. The quality sheet shows thumbnail, duration, format, resolution, estimated
   size and Free/Pro status.
5. Copyright confirmation appears once at the last responsible moment.
6. Download starts without an interstitial and offers “View progress” without
   forcing a tab change.
7. Downloads shows queue position, byte progress, speed and direct controls.
8. Completion feedback appears before monetization and offers Play, Open in
   Files and Move to Vault.
9. The completed-file action sheet keeps Play, Share, Rename, Move to Vault and
   Delete prominent; secondary actions live under More.
10. Ads, when eligible, occur only after the result interaction or during a new
    non-critical transition.

## Agreed product and monetization model

- There is no tab limit.
- A rewarded claim grants Pro quality and multi-thread speed to exactly one
  persisted download task. It does not grant global ad-free or batch access.
- Pro may use multi-thread downloading, but product copy must say “Increase
  download speed” or “Multi-thread download; effectiveness depends on the
  server and network.” It must not promise a fixed multiplier such as 8×.
- Vault PIN, biometrics, encryption and restore remain free. Decoy PIN is Pro.
- Vault never contains ads and is never gated by rewarded advertising.
- The paywall must preserve the quality or batch action that caused it to open
  and resume that exact action after a successful purchase.

## Permission, advertising and engagement rules

- Request notification permission when the user first starts a background
  download, after explaining the benefit; do not request it on app launch.
- Request storage/media access only at the operation that requires it and state
  exactly what will be saved or selected.
- Explain background execution only when a long-running download needs it and
  provide a usable decline path.
- Never pressure users to make the app their default browser. If offered, place
  it in Browser settings with a clear “Later” option.
- Never show an interstitial during detection, quality selection, permission,
  error recovery, completion feedback or any Vault flow.
- Keep banners away from primary controls and collapse reserved space when no
  eligible ad is available.
- Consider a rating prompt only after multiple successful downloads and at a
  neutral stopping point. A negative response should open feedback rather than
  the store.
- Browser protection should block popups and known intrusive page ads by
  default, expose the blocked count, and allow a per-site override when a site
  breaks.

## Contextual education model

- Replace long mandatory tutorials with a dismissible three-step guide using
  real app screenshots: open or paste the link, play for detection, then choose
  quality and download.
- Provide a second short guide for the system Share/Copy Link workflow.
- Show education on first relevant use and from empty states or Help; do not
  replay it automatically.
- Keep legal responsibility visible at the final download decision, with Terms
  and Privacy available as real links, rather than burying it in onboarding.

## Recommended implementation priority

1. Correct subscription truth, navigation labels, localization corruption and
   informed consent.
2. Rebuild the detection-to-quality transition and preserve gated-action
   context through the paywall.
3. Consolidate completion observation and enforce the advertising rules above.
4. Improve Downloads with explicit queue/status/speed/control states and make
   Files the canonical completed-media library.
5. Add the post-download action sheet, contextual education and useful empty
   states.
6. Simplify Settings, add destructive confirmations and move browser-specific
   controls into a Browser section.
7. Complete semantics, text scaling, theme consistency and device QA.

## Device verification checklist

- First launch with every consent combination.
- Browser detection on supported public sites.
- Paste/share intent, invalid URL and unsupported media.
- First-use contextual guidance and both browse/share download methods.
- Download start, pause, resume, cancel, failure and completion.
- Queue behavior, simultaneous downloads and truthful speed presentation.
- Low storage, lost network and denied permissions.
- Files, player, Vault lock/resume/decoy flows.
- Free, trial, rewarded unlock and Pro states.
- Rewarded one-task pass reservation, consumption, rollback and restart repair.
- Banner/interstitial timing, blocked-page-ad behavior and per-site overrides.
- Notification/background permission timing and decline paths.
- Five locales, light/dark themes, small screens and 200% text size.
- TalkBack on Android and VoiceOver on iOS.

## Readiness assessment

- Core journey design: **usable but inconsistent**.
- Navigation clarity: **needs correction before release**.
- Monetization UX: **not release-ready**.
- Localization/accessibility: **not release-ready**.
- Runtime visual confidence: **pending device review**.
