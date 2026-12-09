\# PBUX AUDIT HISTORY (PRE-COMPACTION SNAPSHOT)



Living source of truth for THIS application.



Contains project-specific product state, user journeys, architecture,

decisions, implementation state, verification, and release blockers.



Do not fill unknowns by guessing.



\---



\# 1. STATUS VOCABULARY



Decision:

\- REQUIRED

\- LOCKED

\- PREFERRED

\- FLEXIBLE

\- TBD

\- EXAMPLE



Feature:

\- PLANNED

\- UI\_ONLY

\- PARTIAL

\- IMPLEMENTED\_UNVERIFIED

\- TESTED

\- MANUALLY\_VERIFIED

\- BLOCKED

\- DONE



Verification:

\- UNVERIFIED

\- STATIC

\- AUTOMATED

\- MANUAL

\- BOTH

\- NOT\_REQUIRED



Priority:

\- P0 — critical blocker / severe risk

\- P1 — required

\- P2 — important quality

\- P3 — optional



\---



\# 2. PRODUCT DEFINITION



\## Product Name



Status: TBD



TBD



\## Product Goal



Status: REQUIRED



TBD



\## Target Users



Status: TBD



TBD



\## Core User Outcomes



What outcomes make this product useful?



\- TBD



\## MVP



Status: TBD



TBD



\## Out of Scope



Status: TBD



TBD



\---



\# 3. PRODUCT PRINCIPLES



Record only durable project-specific principles.



\- TBD



\---



\# 4. CAPABILITY INVENTORY



| Capability | User value | Priority | Status | Production-sensitive | Notes |

|---|---|---:|---|---|---|

| TBD | TBD | P0/P1/P2/P3 | PLANNED | YES/NO | |



When a capability is added or materially changed, apply the Production

Discovery Rule from AGENTS.md.



\---



\# 5. SCREEN / SURFACE INVENTORY



Track meaningful user-facing surfaces.



| Surface | Purpose | Reachable | Status | Verification | Notes |

|---|---|---|---|---|---|

| TBD | TBD | YES/NO/UNKNOWN | TBD | UNVERIFIED | |



Do not assume existence means reachability.



Do not assume reachability means functionality.



\---



\# 6. CRITICAL USER JOURNEYS



\## Journey: TBD



Priority:

P0/P1/P2/P3



User:

TBD



User goal:

TBD



Entry point:

TBD



Prerequisites:

TBD



Successful outcome:

TBD



Important intermediate states:

\- TBD



Meaningful failure states:

\- TBD



Cancellation:

\- TBD



Retry / recovery:

\- TBD



Interruption / lifecycle:

\- TBD



Duplicate-action concerns:

\- TBD



Data consistency expectations:

\- TBD



User-visible feedback:

\- TBD



Acceptance criteria:

\- \[ ] TBD



Verification strategy:

TBD



Verification:

UNVERIFIED



Status:

PLANNED



\---



\# 7. FEATURE INVENTORY



| Feature | Journey | Priority | Status | Acceptance | Verification | Notes |

|---|---|---:|---|---|---|---|

| TBD | TBD | P0/P1/P2/P3 | PLANNED | TBD | UNVERIFIED | |



UI presence alone does not imply implementation.



\---



\# 8. PRODUCT HEALTH SNAPSHOT



Update during meaningful audits/milestones, not after every tiny edit.



Last updated:

2026-08-31



\## UI Quality Milestone



Status: IN_PROGRESS. The functional P0-P2 milestone remains unchanged; this
milestone does not include feature, production or release work.

STATICALLY_IMPROVED (2026-08-30): the first UI foundation batch centralizes
the existing semantic light/dark palettes, repeated spacing and radius values,
and restrained Material component themes. Main navigation and the clipboard,
download-completion and Vault-move transient surfaces now use theme roles.
`FlatToggle` now uses the keyboard-focusable Material switch contract while
preserving its value callback.

STATICALLY_IMPROVED (2026-08-30): the Downloads queue batch now uses the
shared spacing/radius tokens and semantic theme surfaces for its app bar,
quick actions, empty state, section headers, task cards, progress indicators
and task controls. Fixed quick-action and task-action rows now stack or wrap
for narrow/enlarged-text layouts; the empty state is scroll-safe; filter and
Settings labels follow the active locale. Download callbacks and state
transitions are unchanged.

STATICALLY_IMPROVED (2026-08-30): the Paste Link and quality-selection batch
now uses the shared spacing/radius tokens, theme typography and semantic
surface/content roles. The initial link-entry state scrolls on short screens;
quality rows replace the fixed `ListTile` trailing controls with wrapping,
labelled secondary/primary actions; media metadata can grow; and the modal
surface provides more usable height for enlarged text. Link resolution,
preview, playback, access gating and download callbacks remain unchanged.

STATICALLY_IMPROVED (2026-08-30): the device-media picker now follows the
active theme instead of forcing a separate dark palette, localizes its title
and loading/permission/empty states in all five supported locales, and uses
the shared spacing/radius and typography roles. Empty and denied states are
scroll-safe at enlarged text; the gallery retains three-column phone density
while adding bounded wider-layout columns; and media tiles now expose a
focusable Material action plus explicit button/title/duration semantics. The
existing permission request, settings handoff, file lookup and
`/paste-download` navigation behavior remain unchanged.

STATICALLY_IMPROVED (2026-08-30): the Player controls now keep the video
edge-to-edge while placing interactive chrome inside system safe areas. The
gesture-only center control and undersized custom seek track are replaced by
labelled Material controls with focus, keyboard and slider semantics;
previous/next/position labels are localized in all five supported locales.
Shared spacing, radius and typography roles now cover the control overlay,
gesture/status feedback and playback-speed sheet. Existing playback, seek,
playlist, auto-hide, gesture, picture-in-picture, retry and navigation
callbacks remain unchanged.

STATICALLY_IMPROVED (2026-08-30): the Onboarding family now uses the shared
spacing/radius scale, semantic surface/error roles and conservative theme
typography. The slide area remains independently scrollable while the final
terms, diagnostics and primary-action region gains bounded scrolling for
short screens and enlarged text. The primary CTA uses the established filled
button treatment; page progress is announced and localized in all five
supported locales; and the terms checkbox has an explicit accessible label.
The three-step flow, legal links, diagnostics opt-in, completion callbacks and
navigation behavior remain unchanged.

STATICALLY_IMPROVED (2026-08-30): the Browser navigation/search chrome now
uses shared spacing/radius and theme typography roles for its address surface,
protection count and tab count. Loaded pages below 400dp retain all existing
back, home, tabs and menu actions in a dedicated action row while giving the
address/search surface usable full-row width. The non-editing address surface
is now a focusable, keyboard-activatable Material action; editing, loading,
protection, URL submission and every navigation callback remain unchanged.

STATICALLY_IMPROVED (2026-08-31): the Settings overview and shared-row batch
now uses the established spacing and typography roles for section labels and
rows, inherits AppBar treatment from the shared theme, and uses semantic theme
colors for neutral icons and navigation affordances. `FlatSetting` is now a
focusable, keyboard-activatable Material action that grows with enlarged text.
Default-browser and save-location labels, loading copy and success feedback
are localized in all five supported locales. Existing providers, toggles,
dialogs, file selection, callbacks, routes and navigation remain unchanged.

STATICALLY_IMPROVED (2026-08-31): the Playlists overview, detail and create
dialog now use the shared Material theme, spacing/radius scale and semantic
content/error roles instead of a separate forced-dark treatment. Titles,
empty states, item counts, menu actions and accessibility labels are localized
in all five supported locales. Empty states are scroll-safe with enlarged text,
and create/play/options/remove actions expose clear tooltips while retaining
the existing provider, persistence, player-routing and navigation callbacks.

STATICALLY_IMPROVED (2026-08-31): the Secure Vault main, security-settings and
decoy-screen family now follows the shared Material theme, spacing/radius scale,
semantic content/error roles and settings-row treatment instead of maintaining
a separate forced-dark palette. Locked, empty, busy, file-action, PIN-dialog and
decoy-file surfaces are localized in all five supported locales; locked and
empty states plus PIN dialogs are scroll-safe for narrow/enlarged-text layouts;
and settings/file actions expose clearer Material affordances and tooltips. PIN,
biometric, screenshot-blocking, encryption, file-operation, navigation and
session callbacks remain unchanged.

STATICALLY_IMPROVED (2026-08-31): the Subscription/Pro-access screen now uses
the shared Material theme, spacing/radius scale, semantic content roles and
typography instead of a forced-dark one-off treatment. Benefits wrap safely,
package duration and store price stack without competing for row width, the
purchase CTA uses the established filled-button contract, and package loading,
unavailable/error, active-Pro, rewarded-pass, disclosure and footer actions have
a consistent hierarchy. The close action is labelled and loading is announced;
purchase, restore, subscription-management, rewarded-ad, entitlement, billing
disclosure, result-pop and legal-navigation behavior remain unchanged.

STATICALLY_IMPROVED (2026-08-31): the shared in-app feature-guide dialog used
by Browser, Paste Link, Vault and audio/playlists now inherits the established
Material dialog surface/elevation and filled-button treatment instead of
rebuilding a shadowed 24-radius surface and pill CTA locally. Header, content,
step marker and footer spacing/typography use the shared roles; the requested
height is bounded directly by the viewport; long guide titles can wrap; and the
step marker protects enlarged numerals. Guide catalog/copy, first-time
persistence, PageView/swipe, animation and next/done/close callbacks remain
unchanged.

STATICALLY_IMPROVED (2026-08-31): the Browser batch-media selection sheet now
uses the active Material theme, shared spacing/radius tokens, semantic media
colors and generated localization in all five supported locales instead of a
forced dark palette, arbitrary type colors and English-only copy. Its heading
and select-all action stack on narrow or enlarged-text layouts, the media list
and empty state remain scrollable within short viewports, and filenames may use
two lines before truncation. Pro gating, selection state, item order, dismissal
and the selected-items download callback remain unchanged.

STATICALLY_IMPROVED (2026-08-31): the Browser start-page Tools and Quick links
sections now use the shared spacing/radius scale and theme typography, while
Tool accents use semantic `ColorScheme` roles. Fixed-height/aspect-ratio grids
were replaced with width-responsive wrapping layouts so cards grow with their
localized content; Tool copy is no longer line-clamped and longer site names
may wrap to two lines. Existing site identity colors, start-page content,
Coming-soon state, URLs, semantics and Browse/Paste/Audio callbacks remain
unchanged.

STATICALLY_IMPROVED (2026-08-31): the Browser inline tab strip and tab-manager
sheet now use shared spacing/radius tokens and theme typography for their
navigation hierarchy. The manager heading can wrap instead of being clamped,
and selected tab icons, titles, URLs and close actions consistently use
`onPrimaryContainer`; neutral tabs retain `onSurfaceVariant`. Existing strip
height and horizontal scrolling, manager sizing/list scrolling, selected and
suspended states, animation, tab order and Add/Select/Close callbacks remain
unchanged.

STATICALLY_IMPROVED (2026-08-31): the Browser Download Options sheet now uses
the shared overlay/card/control radii, spacing rhythm and theme typography
instead of a 24-radius modal and locally patched 10/14/20 spacing. Detected
media and alternate download actions now share a bordered semantic surface;
action titles use a conservative title role while metadata remains secondary.
Media preview limits, URL metadata, scrolling, quality selection, Paste Link,
Batch Grabber, semantics and navigation callbacks remain unchanged.

STATICALLY_IMPROVED (2026-08-31): the Browser Bookmarks and History family now
uses the shared spacing/radius scale, conservative typography roles and a
consistent bordered semantic card treatment for saved and visited pages.
History metadata can use two lines on narrow/enlarged-text layouts, while
bookmark action and move sheets use the established overlay radius and allow
long titles to wrap. Bookmark form dialogs inherit the shared dialog surface
instead of overriding it locally. Folder navigation, date grouping, sorting,
open/swipe/remove/clear and create/rename/edit/move/delete callbacks and state
contracts remain unchanged.

STATICALLY_IMPROVED (2026-08-31): the Browser Main menu, Help & Legal and Add
Bookmark command sheets now share the established overlay radius, spacing
rhythm and conservative action typography instead of maintaining parallel
20-radius surfaces and locally patched 20/24 spacing. Main and legal actions
reuse one semantic menu-row treatment, while Add Bookmark inherits the shared
input/button styling and allows long folder names to occupy two lines with
content-driven dropdown height. All six main-menu routes, three legal routes,
form validation, folder selection, cancel/save callbacks and navigation
structure remain unchanged.

STATICALLY_IMPROVED (2026-08-31): Browser continuity feedback now uses the
shared hierarchy for suspended-tab recovery and running-download progress.
The paused-tab state uses established spacing, conservative title weight and
the shared filled primary action instead of rebuilding an elevated button
with local color/padding/radius values. Aggregate download progress now has a
semantic `surfaceContainerHighest` track and Material-default thickness rather
than a transparent 2dp rail. Suspended/running/starting conditions, progress
averaging/clamping, semantics, listeners and reload behavior remain unchanged.

STATICALLY_IMPROVED (2026-08-31): the Browser User Guide sheet now uses the
shared overlay radius and spacing rhythm instead of a separate 24-radius,
20/12/20-padded surface. Header, expansion-section, step and description text
now use conservative theme typography roles with consistent semantic content
colors; inner guide spacing follows the established tokens. Adblock, Vault,
Browse/Paste and queue copy, section order, expansion behavior, scroll
controller and sheet navigation remain unchanged.

STATICALLY_IMPROVED (2026-08-31): the Help screen now uses the shared spacing
rhythm, card radius, semantic container surface and conservative typography
roles instead of maintaining local 20/32 padding, a 14-radius surface,
monospace numbering and heavier one-off text styles. Sequential step numbers,
localized Browser-first/Paste guidance, section order, the secondary Paste
Link action and its existing route callback remain unchanged.

STATICALLY_IMPROVED (2026-08-31): the Settings Feedback dialog now inherits the
shared dialog shape, input decoration and button sizing, and uses established
spacing, control-radius and theme typography roles instead of a separate
20-radius surface, local input treatment, 13/18 font sizes and repeated button
styles. Category selection, description validation, localized mail draft,
submitting lock, cancel, launch failure/retry and successful close behavior
remain unchanged.

STATICALLY_IMPROVED (2026-08-31): the Splash/launch screen now uses SafeArea,
shared spacing and theme typography/semantic colors instead of fixed 27/11px
type, primary-opacity supporting colors and local 28/56 positioning. The
localized title/subtitle are centered and can reflow inside a bounded,
scroll-safe content region; the animated progress track uses Material semantic
roles. Logo, animation timing, onboarding-state decision, fade transition and
destination navigation remain unchanged.

STATICALLY_IMPROVED (2026-08-31): the shared free-user Pro affordance used by
Downloads, Paste Link and Files now uses the established Pro icon and a
theme-aware 48dp Material action instead of a tiny 14px/8px hard-coded red
badge wrapped in `GestureDetector`. Its tooltip/semantic label reuses the
existing localized Upgrade to Pro copy and the control gains standard focus,
hover and keyboard activation. Paid-Pro visibility gating and the existing
Subscription route remain unchanged; no consumer screen structure changed.

STATIC_REVIEW_BOUNDARY (2026-08-31): a targeted follow-up of the remaining
primary-journey surfaces found no further coherent screen family that is both
unresolved and safely actionable from static evidence. Remaining style hits
are inside already completed UI batches, intentional status/accent or guide
mockup treatments, or branding/art-direction choices that require runtime
visual evidence or design direction. Further static edits would be cosmetic
churn. Runtime visual verification is therefore the next UI milestone step;
the milestone remains IN_PROGRESS and is not visually verified or complete.

NEEDS_RUNTIME_VISUAL_VERIFICATION: light/dark rendering, component density,
navigation/transient-surface contrast, Downloads card density and hierarchy,
Paste Link preview/status-card balance, quality-sheet scrolling and action
hierarchy, device-media thumbnail density/scrim contrast/focus visibility,
Player overlay contrast/density and safe-area insets, Player focus visibility
and slider interaction, Onboarding slide/control balance and short-layout
scrolling/focus, Browser address/action-row density and focus visibility,
Settings long-page density, row focus visibility, accent-icon contrast and
Playlists card/action density, empty-state balance and focus visibility,
Vault locked/empty-state balance, file-card/action density, destructive-action
contrast, PIN-dialog scrolling and decoy-screen plausibility, Subscription
package/CTA density, light/dark emphasis, store-price/locale expansion and
rewarded/legal action hierarchy, feature-guide mockup/content balance, page
indicator contrast, compact-height scrolling and focus visibility, batch-media
sheet row density, selected-state contrast, long-filename balance and keyboard
focus, Browser start-page card-height rhythm, shortcut wrapping, site-icon
contrast and keyboard focus, tab-strip compact density, selected-tab contrast,
manager header wrapping and focus visibility, Download Options card density,
border/tonal-button contrast, long host/filename truncation and focus visibility,
Bookmarks/History card density, favicon treatment, long-title/URL balance,
sheet scrolling, swipe-delete contrast and keyboard focus visibility,
Browser command-sheet row density, icon-role contrast, long folder-name
balance, dropdown expansion, keyboard insets and focus visibility,
Browser suspended-state vertical balance, filled-action emphasis and focus,
plus running-progress track contrast against live WebView/start-page content,
Browser User Guide header/accordion density, expanded-content rhythm, divider
contrast, long localized copy balance and keyboard focus visibility,
Help card density, number/title alignment, long localized guidance balance,
outlined Paste Link emphasis and keyboard focus visibility,
Feedback dialog checkbox density, input/action hierarchy, loading/error
contrast, long localized copy and keyboard focus visibility,
Splash logo/type/progress balance, short-screen scroll affordance, locale
expansion and transition continuity,
shared Pro-action discoverability, icon contrast and focus visibility across
the Downloads, Paste Link and Files app bars,
narrow and wide layouts, and enlarged text. No fresh runtime screenshots or
device visual review were available for these batches.

NEEDS_DESIGN_DECISION: final typography identity, palette refinement,
distinctive visual direction and any broad screen-level redesign. The shared
foundation does not decide these items.



\## Features



NEEDS\_MANUAL\_VERIFICATION: Android downloads are staged privately and then
published through MediaStore to `Movies/VidKit` for video or `Music/VidKit`
for MP3 by default; the final public path is persisted and used by Files,
open/share and later file actions. A chosen custom directory still overrides
the defaults. The redundant save-to-gallery control/provider has been removed.
Recent-sites remains removed by explicit product decision. Wi-Fi-only is
enforced at the shared download queue.

NEEDS\_MANUAL\_VERIFICATION: Paused and process-interrupted downloads now keep
their staged bytes, resume with validated HTTP byte ranges through the custom
download engine, and preserve queued progress in persistence. The unrelated
`flutter_downloader` Workmanager recovery callback has been removed.

IMPLEMENTED\_UNVERIFIED: download completion-to-library, onboarding permission
timing, Player platform behavior and paid feature enforcement have static and
automated coverage but still require their recorded device/store evidence.

NEEDS\_MANUAL\_VERIFICATION: Browser media detection is now scoped and filtered
statically but still needs real WebView/tab lifecycle evidence.

IMPLEMENTED\_UNVERIFIED: Paste Link resolver, custom downloader, subscription
purchase/restore plumbing and Vault security architecture; each still needs
the relevant runtime/device/store evidence.

TESTED: P0-P2 controller/provider/service/widget contracts plus the full current
suite are green; the milestone compliance run passes 286/286.

MANUALLY\_VERIFIED: none recorded for this assessment.

BLOCKED: release readiness is blocked by remaining manual device/store evidence
and production identity/ad configuration. The selected
download-path and entitlement P0 implementations no longer have known static
defects, but are not runtime-verified.

DONE: repository-wide static project-health reassessment only; this does not
mean implementation is complete.



\## Critical Journeys



STATIC:

\- Browser -> detect -> select/download: NEEDS\_MANUAL\_VERIFICATION. Detected
media is isolated by tab, cleared for that tab on navigation/close, and only
the active tab's direct-media candidates reach the download UI. HLS manifests
and segmented chunks are rejected before quality selection; real WebView
navigation/detection still needs device evidence.

\- Download -> completion -> Files/open/share: NEEDS\_MANUAL\_VERIFICATION.
STATIC/AUTOMATED implementation now uses one canonical default/custom
directory and filename policy, persists the final `filePath`, refreshes Files
after completion, opens/shares the recorded path, and navigates to valid Files
tab index 2. Real filesystem/player/share behavior remains unverified.

\- Paste Link -> preview -> quality/download: NEEDS\_MANUAL\_VERIFICATION.
Controller states, in-place preview/media detection, quality handoff, confirmed
download-started feedback and related Browser/Downloads/Files/Help guidance are
implemented and targeted. Real TikTok/Facebook extraction, WebView failure/retry
and device download remain unverified.

\- Purchase/restore -> paid benefit: NEEDS\_MANUAL\_VERIFICATION. The approved
matrix is now enforced: browser tabs are unlimited for everyone; paid Pro owns
ad-free, batch, genuine 4K/premium quality and fast downloads; a rewarded claim
grants quality and speed to exactly one persisted download task without global
ad-free or batch access. Store, rewarded-ad and device behavior remain unverified.

\- Vault setup/unlock/store/recover: IMPLEMENTED\_UNVERIFIED with strong static
cryptographic/lifecycle controls; targeted PIN initialization/change
authorization tests pass, while file and device lifecycle behavior remains
unverified.

MANUAL: 0 critical journeys verified in this assessment.



\## Quality



Automated checks:

AUTOMATED (2026-08-31): targeted shared Pro-action analysis reports no issues
and the focused widget suite passes 1/1 at 320dp with 200% text in Spanish dark
theme, covering the localized tooltip, 48dp target, keyboard focus/activation
and existing Subscription-screen route.

AUTOMATED (2026-08-31): targeted Splash analysis reports no issues and the
focused widget suite passes 2/2, covering a 320x480 layout at 200% text without
overflow plus the existing contract that launch never requests notification
permission before the unchanged onboarding/main navigation decision.

AUTOMATED (2026-08-31): targeted Feedback-dialog analysis reports no issues and
the focused widget suite passes 2/2 at 320dp with 200% text, covering the shared
overlay surface, active-theme/localized content, scroll safety, category and
description payload, successful close, launch failure and retained retry draft.

AUTOMATED (2026-08-31): targeted Help analysis reports no issues and the
focused widget suite passes 1/1 at 320dp with 200% text, covering the shared
card-radius contract, Browser-first/Paste guidance ordering, scroll safety and
the existing Paste Link route callback.

AUTOMATED (2026-08-31): targeted Browser User Guide analysis reports no issues
and the focused widget suite passes 3/3 at 400dp with 200% text, covering the
shared overlay/theme surface, localized Adblock/Vault content, scrollable
expansion behavior and the established Browser/Paste/queue guidance contract.

AUTOMATED (2026-08-31): targeted Browser continuity-feedback analysis reports
no issues and the focused widget suites pass 4/4, covering 200% text and
Spanish localization for suspended recovery, the shared filled action and
reload callback, plus semantic aggregate progress, theme colors, listener
updates and out-of-range clamping.

AUTOMATED (2026-08-31): targeted Browser command-sheet analysis reports no
issues and the focused widget suites pass 4/4 at 320dp with 200% text,
covering shared overlay surfaces, active theme/locale content, long folder
labels, scrolling, validation and existing Main/Legal/Add Bookmark callbacks.

AUTOMATED (2026-08-31): targeted Browser Bookmarks/History widget suites pass
13/13, covering shared card/overlay contracts, 320dp layouts with 200% text,
localized loading/error/empty and destructive states, sorting/grouping,
scrolling, validation/retry behavior and existing open/create/rename/edit/
move/delete/remove/clear callbacks.

AUTOMATED (2026-08-31): targeted Browser Download Options analysis reports no
issues and the focused widget suite passes 1/1 at 320dp with 200% text,
covering active-locale content, shared overlay radius, scrolling and existing
Detected-quality/Paste/Batch callbacks.

AUTOMATED (2026-08-31): targeted Browser tab-navigation analysis reports no
issues and the focused strip/manager widget suites pass 3/3 at 200% text,
covering localization, theme surfaces, selected-action contrast, unclamped
manager heading, empty recovery and existing Add/Select/Close callbacks.

AUTOMATED (2026-08-31): targeted Browser start-page discovery-card analysis
reports no issues and the focused Tools/Quick links widget suites pass 2/2 at
320dp with 200% text, covering active-locale content, theme surfaces, untruncated
Tool labels, two-line shortcut labels, semantics and existing route callbacks.

AUTOMATED (2026-08-31): targeted Browser batch-media sheet analysis reports no
issues and the focused widget suite passes 7/7, covering item/selection state,
empty state, Pro gating and selected-item callback behavior, plus Spanish copy
at 320x500 with 200% text and no layout exception.

AUTOMATED (2026-08-31): targeted shared feature-guide analysis reports no
issues and the focused widget suite passes 4/4, covering active-locale guide
content, page advancement, close behavior and a 320x400 compact viewport at
200% text with the shared filled primary action and no layout exception.

AUTOMATED (2026-08-31): targeted Subscription/Pro-access analysis reports no
issues and the focused widget suite passes 2/2, covering semantic theme use,
the labelled close action, package selection and enabled primary CTA, plus a
long store price at 320dp with 200% text without layout exceptions.

AUTOMATED (2026-08-31): targeted Secure Vault analysis reports no issues and
the focused widget suite passes 3/3 across the main, settings and decoy
surfaces, covering English localization, theme-aware decoy cards and 320dp
layouts at 200% text.

AUTOMATED (2026-08-31): targeted Playlists analysis reports no issues and the
focused widget tests pass 3/3, covering five-locale generated contracts,
semantic theme roles, localized counts/actions and a scroll-safe 320dp empty
state at 200% text.

AUTOMATED (2026-08-31): targeted Settings overview/shared-row analysis reports
no issues and the focused Settings widget suites pass 24/24, including
keyboard row activation, active-locale labels, theme-derived AppBar content,
and scrolling/layout contracts at 200% text.

AUTOMATED (2026-08-30): targeted Browser navigation/search chrome analysis
reports no issues and the focused address-bar widget suite passes 3/3,
covering locale/theme/touch contracts, all loaded-page actions and usable
address width at 320dp with 200% text, plus keyboard activation.

AUTOMATED (2026-08-30): targeted Onboarding analysis reports no issues and the
focused widget suite passes 5/5, covering the three-step flow, legal-consent
and diagnostics contracts, localized step semantics, and the final consent
layout at 320dp with 200% text.

AUTOMATED (2026-08-30): targeted Player analysis reports no issues and the
focused Player widget/math suite passes 7/7, covering the playback-speed and
retry contracts, labelled play action, seek semantics, and a 320dp layout at
200% text.

AUTOMATED (2026-08-30): targeted device-media analysis reports no issues and
the focused widget tests pass 2/2, covering localized empty/permission states,
semantic theme roles and a 320dp short layout at 200% text.

AUTOMATED (2026-08-30): targeted Paste Link/quality-selection analysis reports
no issues and the focused widget tests pass 3/3, covering active-locale labels
plus scroll/reflow at 320dp with 200% text for link entry and quality actions.

AUTOMATED (2026-08-30): targeted Downloads UI analysis reports no issues and
the Downloads widget suite passes 7/7, including active-locale filter labels,
the existing status/action contracts, and 320dp layouts at 200% text for both
completed and empty states.

AUTOMATED (2026-08-30): targeted analysis of the UI foundation files reports
no issues. Theme, shared-setting and Settings consumer widget tests pass 23/23,
including semantic palette/component contracts, restrained elevation, 48dp
toggle targeting, keyboard activation and Settings integration.

AUTOMATED (2026-08-28): `flutter analyze lib` reports no issues after removing
the unused `flutter_inappwebview` import from `lib/app.dart`.
AUTOMATED (2026-08-28): full `flutter test` ended `+119 -13` and failed. Seen
failures include stale/invalid feature-gate, onboarding, subscription, Vault,
provider, downloads, batch-sheet and guide tests.
AUTOMATED (2026-08-30): the previously reported failure groups pass 61/61;
the two remaining failures were stale AdService expectations that predated
consent-gated ad requests. After replacing them with the current fail-closed
privacy contract, full `flutter test` passes 278/278.
AUTOMATED (2026-08-30): the P0-P2 milestone compliance run supersedes the prior
suite count: `dart analyze lib` reports no issues, `flutter gen-l10n` succeeds,
and full `flutter test` passes 286/286 after adding guide-catalog, Download
Options and download-item localization regression coverage.
AUTOMATED (2026-08-28): the expanded Paste Link controller suite passes (9/9),
the localized Help flow widget test and Downloads empty-state target pass,
targeted analysis reports no issues, and `flutter gen-l10n` succeeds.
AUTOMATED (2026-08-28): Browser detected-media scoping/filtering and tab
lifecycle tests pass (24/24); targeted analysis of the Browser batch reports
no issues.
AUTOMATED (2026-08-28): the Downloads screen widget-test cluster passes (3/3)
after replacing a stale exact-icon assertion with the visible completed-state
contract.
AUTOMATED (2026-08-28): the Onboarding widget-test cluster passes (3/3) against
the current three-step, terms-gated and diagnostics-opt-in contract; slide
content now scrolls instead of overflowing when vertical space is constrained.
AUTOMATED (2026-08-28): the Feature Guide dialog widget-test cluster passes
(2/2) using the same localized browser-guide contract as production.
AUTOMATED (2026-08-28): the Batch Download sheet widget-test cluster passes
(6/6), including paid-Pro success and Free-to-paywall behavior; the paywall
body scrolls instead of overflowing when vertical space is constrained.
AUTOMATED (2026-08-28): the download-provider queue/state test cluster passes
(22/22), including five Wi-Fi-only policy, connectivity-change and lifecycle
contracts.
AUTOMATED (2026-08-28): the Vault PIN initialization/change authorization test
cluster passes (5/5), including locked-state rejection and preservation of the
existing credential.
AUTOMATED (2026-08-28): the Settings screen contract tests cover the removed
recent-sites/chameleon controls and the restored Wi-Fi-only control. Download
provider tests cover waiting on mobile data, pausing on Wi-Fi loss, automatic
continuation when Wi-Fi returns, disabling the restriction, and rechecking on
app resume. The download-card contract verifies that the localized Wi-Fi wait
reason is shown instead of the generic concurrency message.
AUTOMATED (2026-08-28): canonical download directory/filename/recorded-path
tests pass (6/6); targeted analysis of the changed download/files scope reports
no issues.
AUTOMATED (2026-08-28): resumable download contracts pass for single-thread
Range append, multi-part missing-range requests, cancellation byte retention,
persisted resume progress and startup requeue; the targeted provider/engine
suite passes (28/28) and targeted analysis reports no issues.
AUTOMATED (2026-08-28): the Files browsing and ordinary file-action surfaces
use all five generated locales, active theme colors, labeled controls and
scroll-safe layouts; English/menu/action/destructive-target and
320px-at-200%-text widget contracts pass (4/4).
AUTOMATED (2026-08-28): entitlement matrix, one-video pass migration/reservation
and download-task persistence tests pass (13/13); targeted analysis of the
entitlement scope reports no issues; `flutter gen-l10n` succeeds.
AUTOMATED (2026-08-28): iOS AdMob release-configuration contract test passes
(1/1), its targeted analysis is clean, and `Info.plist` parses as XML.
STATIC: Release now injects `GADApplicationIdentifier` from
`ADMOB_APP_ID_IOS` and rejects missing, malformed or Google test app IDs.
AUTOMATED: prior project evidence records Android Kotlin compilation success;
it was not rerun during this assessment.
STATIC: route declarations exist in `lib/app.dart` for settings, subscription,
history, bookmarks, vault, help, plus generated routes for paste-download and
player; runtime reachability is not established here.
STATIC: the incrementally refreshed code-review graph reports medium structural
risk (0.55); its capped structural-gap list is targeting evidence only and is
not proof of runtime behavior.



Manual verification pending:

MANUAL / UNVERIFIED: real Browser/Paste Link downloads, completion-to-Files,
pause/network recovery, file naming/playback/share, onboarding and permission
timing, locale/theme/text scaling, accessibility, Vault lifecycle, iOS build
and device matrix, signed Android/iOS candidates, sandbox purchase/refund/
revocation/management, rewarded claim/one-task consumption and recovery,
consent/ads and production store configuration.



P0 blockers:

\- Download completion implementation is NEEDS\_MANUAL\_VERIFICATION on a real
device; no remaining static defect from the selected P0 finding is known.

\- Paid product representation is NEEDS\_MANUAL\_VERIFICATION: the approved
matrix is implemented and covered by targeted tests, but sandbox purchase/
restore/revoke plus rewarded-ad and real download evidence is still required.

\- Android/iOS application identifiers are BLOCKED: they remain
`com.example...` because no final production IDs are approved; Firebase files
must be regenerated for those IDs.

\- iOS AdMob release configuration is NEEDS\_MANUAL\_VERIFICATION: Release is
fail-closed and no longer embeds the test app ID, but a real ID and macOS/Xcode
archive evidence are unavailable.



P1 blockers:

\- Full test suite: FIXED on 2026-08-30 (278/278). Full analyzer status was not
rechecked by this batch.

\- Browser media results can leak across pages/tabs; HLS manifests are treated
as directly downloadable video.

\- Settings expose several controls that do not affect behavior.

\- Localization, theme consistency, accessibility and contextual help are
incomplete across major screens.

\- Notification permission is requested before onboarding/first relevant use.



\## Release Confidence



LOW



Reason:

NOT RELEASE READY. The core download completion and paid-benefit implementations
need manual device/store verification; production identity remains a P0 blocker;
the full automated suite is not green; store and signing evidence remains
UNVERIFIED.



This snapshot summarizes evidence.



It must not manufacture confidence from code existence alone.



\---



\# 9. KNOWN PRODUCT / FLOW PROBLEMS



| Journey / Area | Problem | User impact | Severity | Confidence | Evidence | Status |

|---|---|---|---:|---|---|---|

| Download completion -> Files | Canonical path, persisted final `filePath`, library refresh and valid Files navigation are implemented | Must still prove real-device filesystem visibility and navigation | P0 | HIGH | `download_file_store.dart`, `downloads_provider.dart`, `files_screen.dart`, `download_item.dart`; 6 targeted tests | NEEDS_MANUAL_VERIFICATION |
| Open/share downloaded file | Uses recorded `filePath`, with canonical fallback for legacy records | Player/share plugins still need device evidence | P1 | HIGH | `download_file_store.dart`, `download_item.dart`; targeted recorded-path test | NEEDS_MANUAL_VERIFICATION |
| Paid benefits | Approved matrix is implemented; sandbox store/ad/device behavior is not yet proven | Runtime purchase, restore, claim and one-task consumption could still diverge on device | P0 | HIGH | `feature_gate.dart`, `browser_tabs.dart`, quality/paywall UI, subscription state, task codec; 13 targeted tests | NEEDS_MANUAL_VERIFICATION |
| Browser media detection | Media is isolated per tab, cleared on navigation/close and read only for the active tab | Real WebView lifecycle and tab switching still need device evidence | P1 | HIGH | `browser_screen.dart`, `browser_tabs.dart`, detected-media/tabs providers; targeted tests | NEEDS_MANUAL_VERIFICATION |
| HLS detection | HLS manifests and segmented chunks are rejected before the plain-file download flow | Known manifest/chunk inputs no longer produce invalid download choices | P1 | HIGH | detected-media provider; targeted filtering tests | FIXED |
| Pause/recovery | Custom downloads preserve partial bytes, resume only missing validated ranges and requeue interrupted records through the same engine; the mismatched Workmanager callback is removed | Real servers, app process death and device storage still require runtime evidence | P1 | HIGH | `download_engine.dart`, `downloads_provider.dart`, `main.dart`; 6 focused recovery contracts within 28 targeted tests | NEEDS_MANUAL_VERIFICATION |
| Settings | Wi-Fi-only is implemented at the shared queue; recent-sites remains removed by product decision; Android defaults now publish video to `Movies/VidKit` and MP3 to `Music/VidKit`, custom location remains supported, and the redundant save-to-gallery toggle is removed | Device network transitions plus real MediaStore/default/custom directory behavior still need device evidence | P1 | HIGH | settings/download providers, `download_file_store.dart`, Android MediaStore channel, Files integration; 11 targeted tests and Kotlin compile | NEEDS_MANUAL_VERIFICATION |
| Localization/theme/accessibility | Files browsing, ordinary actions, rename/delete confirmations, audio feedback, and all Files Vault surfaces now use generated localization and active theme colors. PIN/destructive/move dialogs remain usable at 200% text; Vault move explicitly states that encryption removes the public copy, Cancel and denied authorization cannot invoke the mover, progress cannot be dismissed mid-operation, and success/failure always replaces progress. Browser suspended-tab recovery now uses generated localization, active theme colors, a 48dp Reload action with an explicit semantic label, and a scroll-safe 200% text layout; Reload remains wired to `restoreTab`. The detected-media download action keeps its existing download-options behavior while exposing a localized tooltip and explicit semantic label in all five locales. The Browser address bar localizes its hint, Back/Home/Tabs/Menu actions and address semantics, uses active `ColorScheme` surfaces/content colors, keeps navigation callbacks intact, and provides at least 48dp touch targets without overflow at 200% text. The multi-tab strip localizes paused/Add/Close labels, uses theme surfaces/content colors, keeps Select/Close/Add routing intact, scrolls long tab sets, and preserves 48dp inner touch targets at 200% text. The placeholder tab manager is replaced by a localized, theme-aware, scrollable sheet with current/paused states, empty recovery, live Select/Close/Add provider updates, 48dp actions, and 200% text support. Browser Quick links localizes its heading, uses theme surfaces/content colors, exposes semantic site buttons, preserves URL routing, and adapts from four to three columns for narrow/large-text layouts. Browser Tools now localizes all labels and Coming-soon state, uses theme surfaces/content colors, preserves Browse/Paste/Audio routing, exposes enabled/disabled semantics, and collapses to one column for narrow or 200% text layouts. Browser Download Options now localizes the sheet, detected-media metadata, quality action, Batch Grabber and scan feedback; it uses active theme surfaces, scrolls safely at 200% text, and preserves Paste/Batch/Detected-quality routing. Browser search suggestions now localize empty and action semantics, use active theme colors, preserve exact suggestion selection/navigation, and remain usable at 200% text. The Browser main menu now localizes all six actions, uses active theme colors, exposes explicit action semantics, preserves History/Add bookmark/Manage bookmarks/Settings/Guide/Legal routing, and scrolls safely at 200% text. Browser Add Bookmark now localizes the form and success feedback, uses active theme colors, remains scroll-safe at 200% text, preserves folder selection/provider persistence/cancel, and keeps the sheet open with explicit validation when the name is empty. The main Browser Bookmarks surface now localizes titles/actions/loading/error/empty states, uses active theme colors and explicit semantics, preserves folder-first sorting plus folder/bookmark/options routing, remains usable at 200% text, and safely falls back when a stored URL cannot supply a favicon host. Browser Create Folder now localizes its form, actions, validation, and success feedback, follows the active theme, remains scroll-safe at 200% text, preserves current-folder/provider persistence, and keeps blank input open with explicit guidance. Browser Rename now localizes its action, form, validation, and success feedback, follows the active theme, preserves provider persistence for folders and bookmarks, keeps blank input open, trims saved names, and remains usable at 200% text. Browser Edit URL now localizes its entry, form, validation, and success feedback, follows the active theme, rejects empty/non-HTTP(S) input without closing, normalizes scheme-less domains to HTTPS, preserves provider persistence, and remains usable at 200% text. Browser Move now localizes its action, destinations, current-location state, and success feedback, follows the active theme, remains scrollable at 200% text, preserves provider persistence for root and folder destinations, and excludes the moved folder plus every descendant to prevent hierarchy cycles. Browser Delete now localizes its action, confirmation, descendant-removal disclosure, and success feedback, follows the active theme, remains usable at 200% text, requires explicit confirmation, awaits verified provider persistence, blocks duplicate submission and dismissal while persistence is pending, treats rejected storage writes as failures, and keeps the dialog open with retry feedback when persistence fails. The Bookmark action sheet now follows the active ColorScheme for its surface, handle, dividers, title, and destructive action while preserving Rename/Edit URL/Move/Delete routing, and it scrolls without overflow at 200% text. Browser History now localizes its title, clear/remove actions, today/yesterday grouping, loading/error/empty states, destructive confirmation, and success feedback; follows the active ColorScheme; remains usable at 200% text; preserves open-item routing; safely handles invalid favicon URLs; awaits clear/remove persistence; retains in-memory state when storage rejects a write; and keeps failed clear available for retry. The remaining Browser and Settings runtime-only checks are tracked by their dedicated `NEEDS_MANUAL_VERIFICATION` rows; Player is a separate P2 finding and is outside this batch | All actionable P1 localization/theme/accessibility implementation recorded by the approved audit is complete; device-only evidence remains explicitly queued in the dedicated findings | P1 | HIGH | Files sources and five ARB locales; Browser and Settings sources; the recorded Files/Vault, Browser, Settings, persistence, provider, entitlement/config, and accessibility tests; Quick links and Tools execution passed in the later Browser start-page batch, superseding the former Smart App Control note | FIXED |
| Browser Help & Legal | Menu and its copyright/terms/privacy dialogs use generated localized labels, active theme colors, scroll safely at 200% text, expose 48dp semantic actions, and preserve all three legal-service routes | Legal document body copy remains the approved authoritative English text; no legal meaning or consent behavior changed | P1 | HIGH | `browser_tabs.dart`, `legal_compliance_service.dart`; 2 focused widget tests | FIXED |
| Help/guidance | Browser, Help, first-run guides, and the legacy guide catalog now teach the Browser-first flow: open the page, let VidKit detect real media, then review formats/quality and download. Paste Link is consistently secondary and requires URL paste, page preview, optional playback/detection, then download; obsolete instant-download and colored-FAB promises are removed while the verified three-download queue guidance is preserved in all five locales | Users are no longer taught actions or entry points the app does not perform | P1 | HIGH | `browser_tabs.dart`, `help_screen.dart`, `feature_guides_data.dart`, five ARB locales; 5 targeted widget tests | FIXED |
| Browser User guide sheet | The sheet title, AdBlock, Vault, and download guidance use generated localization in all five locales, active theme colors, a scroll-safe 200% text layout, and descriptive semantics. The stale claim that the address-bar shield toggles protection per site is replaced with its actual status/count behavior; Vault copy now accurately describes encrypted move and public-copy removal | The guide remains readable across themes/locales and no longer teaches unavailable or overstated behavior | P1 | HIGH | `browser_tabs.dart`, five ARB locales; focused user-guide widget tests | FIXED |
| Browser running-download progress | The existing aggregate progress indicator is preserved and completed: it still tracks only starting/running tasks and reacts to live task progress, now clamps malformed progress values, follows the active `ColorScheme`, and exposes a localized five-locale screen-reader label with the active-download count plus numeric percentage semantics | Completed tasks cannot distort the aggregate, out-of-range provider values cannot produce an invalid indicator value, and progress is no longer communicated by color alone | P1 | HIGH | `running_downloads_progress_bar.dart`, five ARB locales and generated l10n; 2 focused widget/semantics tests | FIXED |
| Browser start page theme, scaling, and banner | The start page now follows the active `ColorScheme`, keeps the approved Quick links and Tools capabilities usable at 200% text, and replaces the fake Vietnamese ad placeholder with the existing consent-aware AdMob banner flow. Banner requests remain gated by `FeatureGate`, consent generation, and current entitlement; Pro, no-fill, failure, or unauthorized states reserve no fake ad space. Loaded banners are released when entitlement changes or the screen is disposed, and the tab listener now uses Riverpod's valid manual-listener lifecycle while disposing replaced controllers | Real UMP authorization changes, AdMob load/no-fill, Free-to-Pro transitions, and banner disposal still require device evidence. This batch's successful Quick links and Tools execution supersedes the earlier pending-execution note in the umbrella localization row | P1 | HIGH | `browser_screen.dart`, `browser_tabs.dart`, existing `AdService`/`FeatureGate`; 5 focused Browser widget/semantics tests, 7 entitlement/config tests, and targeted analysis | NEEDS_MANUAL_VERIFICATION |
| Settings theme selector | The selector uses generated labels in all five locales, active `ColorScheme` surfaces/content/borders, explicit selected-button semantics and at least 48dp actions. It switches from three columns to a stacked layout for narrow or enlarged text while preserving `themeModeProvider` persistence for System/Light/Dark | Theme selection remains readable and operable at 200% text instead of overflowing or presenting Vietnamese-only controls | P1 | HIGH | `settings_sections.dart`, five ARB locales; focused 200%-text widget test | FIXED |
| Settings language selector | The language row and selection sheet use generated labels for all five supported locales, display the active locale, follow the active `ColorScheme`, expose selected semantics with a check mark, and use a bounded scrollable layout at 200% text. Selecting an entry still persists through `localeProvider` and closes the sheet | Language choice is readable and operable across locales and enlarged text without the prior hardcoded mixed-language branches or sheet overflow risk | P1 | HIGH | `settings_screen.dart`, `settings_sections.dart`, five ARB locales; focused 200%-text widget test | FIXED |
| Settings top chrome | The page title and Help/About section heading use generated localization in all five locales. The AppBar now derives foreground content from the active `ColorScheme`, gives Back its localized Material tooltip and an explicit 48dp target, preserves `Navigator.pop`, and remains overflow-free at 200% text | The Settings entry is readable in light and dark themes and no longer presents Vietnamese-only chrome in other locales | P1 | HIGH | `settings_screen.dart`, five ARB locales; focused full-screen 200%-text widget test | FIXED |
| Settings Pro status/upgrade card | Free and Pro states use generated localization in all five locales, accurate approved benefit copy, explicit action/status semantics, contrast-safe content colors, and a stacked 200%-text layout. The card still derives status only from `subscription.isPro`: Free routes to `/subscription`, while active Pro remains non-interactive | Users see a readable, accurate entitlement state without mixed-language copy or an accidental upgrade action for active Pro | P1 | HIGH | `settings_sections.dart`, existing subscription state; focused Free/Pro widget tests and scoped purchase-compliance check | FIXED |
| Settings row foundation | Shared Settings rows now preserve their configured subtitles and icon colors, derive text and toggle colors from the active theme, grow instead of clipping or overflowing at 200% text, expose action/toggle semantics, and provide at least 48dp toggle targets while preserving every existing callback | Remaining Settings surfaces can be localized incrementally without hiding explanatory copy or inheriting the previous fixed-height accessibility defect | P1 | HIGH | `flat_ui.dart`, `settings_sections.dart`; focused row/toggle and Settings screen widget tests | FIXED |
| Settings app information | App-version loading/title and open-source-license title/description use generated localization in all five locales, the license affordance follows the active theme, and the rows remain usable at 200% text. The displayed version still comes from `PackageInfo`, and the license action still opens Flutter's `LicensePage` with the localized app name and resolved version | App metadata is readable outside Vietnamese without weakening or replacing the existing license disclosure capability | P1 | HIGH | `settings_screen.dart`, five ARB locales and generated l10n; focused English 200%-text/version/license-route widget test | FIXED |
| Settings feature guides | Browse, Vault, Audio and Paste Link entries now build locale-aware guide data; Vault and Audio titles, descriptions and steps are generated in all five locales, while localized guides also reuse existing localized labels inside their instructional mockups. The dialog follows the active `ColorScheme`, provides a localized 48dp Close action, scrolls each step safely at 200% text, and preserves guide IDs plus Next/Done/Close behavior | Settings no longer opens Vietnamese-only Vault/Audio guidance in other locales, and enlarged text or dark theme no longer makes the instructional capability unreadable | P1 | HIGH | `settings_screen.dart`, `feature_guides_data.dart`, `feature_guide_dialog.dart`, five ARB locales; focused Settings flow and guide-dialog widget tests | FIXED |
| Settings feedback | The Settings entry and feedback form use generated localization in all five locales and active theme colors, remain scroll-safe at 200% text, and preserve cancellation/retry. The former simulated success is replaced by a reviewable `mailto:` draft addressed to the approved support channel with selected issue types and optional details; the dialog closes only when the platform accepts the launch and otherwise retains the draft with explicit retry feedback | Widget contracts verify the encoded recipient/subject/body plus launch-failure recovery; opening a real device email client still requires platform evidence | P1 | HIGH | `feedback_dialog.dart`, `settings_screen.dart`, five ARB locales and generated l10n; 10 focused Settings/feedback widget tests | NEEDS_MANUAL_VERIFICATION |
| Settings Browser switches | The Browser section, clipboard-link detection and Adblocker rows use generated localization in all five locales with accurate explanatory copy, active theme styling, 48dp toggle targets and a 200%-text-safe layout. Both switches remain wired to their persisted providers and existing consumers; provider hydration now cannot overwrite a newer user selection when an initial storage read completes late | Clipboard copy accurately states that checking is local and occurs when returning to VidKit rather than promising an automatic download; Adblock copy matches its browser-wide ad/tracker filtering behavior | P1 | HIGH | `settings_screen.dart`, browser settings/adblock providers, five ARB locales and generated l10n; 10 focused Settings/provider tests | FIXED |
| Settings browser-cache cleanup | Cache cleanup now clears the WebView cache and the application temporary directory through a testable service instead of deleting only app temp data while claiming browser cleanup. The localized five-locale confirmation accurately preserves cookies, history, bookmarks and downloads; the theme-aware flow blocks dismissal during work and reports distinct localized success/failure outcomes | Service and Settings contracts cover WebView/temp cleanup, failure propagation, confirmation scope and both user-visible outcomes; real platform WebView cache removal still requires device evidence | P1 | HIGH | `browser_cache_service.dart`, `settings_screen.dart`, `settings_sections.dart`, five ARB locales and generated l10n; 12 focused Settings/cache tests | NEEDS_MANUAL_VERIFICATION |
| Settings browser-history cleanup | The Settings row now uses generated five-locale copy and the same theme-aware, 200%-text-safe destructive flow as Browser History. Confirmation explicitly limits deletion to local browsing-history entries while preserving bookmarks and downloaded files; Cancel performs no write, persistence failure retains data and keeps the dialog open for retry, duplicate submission/dismissal is blocked while clearing, and success is shown only after verified storage persistence | The shared History confirmation and action label remain consistent across both Settings and Browser History, with 48dp actions and no Vietnamese-only branch | P1 | HIGH | `settings_screen.dart`, `history_screen.dart`, history provider, five ARB locales and generated l10n; 13 focused Settings/History/persistence tests | FIXED |
| Settings browser-cookie cleanup | Cookie cleanup now invokes the platform WebView cookie store through a testable service and uses a localized five-locale, theme-aware, 200%-text-safe destructive dialog. Confirmation warns that website sessions will be signed out while history, bookmarks, and downloaded files remain; Cancel performs no operation, pending work blocks duplicate submission and dismissal, failure keeps the dialog open for retry, and success is shown only after the platform operation completes | Service and Settings contracts cover platform invocation, failure propagation, stated data scope, cancellation, retry, success feedback, and 48dp actions; actual WebView cookie removal and resulting website sign-out still require device evidence | P1 | HIGH | `browser_cookie_service.dart`, `settings_screen.dart`, `settings_sections.dart`, five ARB locales and generated l10n; 14 focused Settings/cookie tests | NEEDS_MANUAL_VERIFICATION |
| Settings download notifications | The Downloads & storage section and notification row now use generated five-locale copy, active theme styling, the shared accessible toggle target, and a 200%-text-safe layout. The enabled choice defaults to on, persists across provider recreation without late hydration overwriting a newer selection, controls both progress and completion/failure notifications, and immediately cancels an existing persistent progress notification when switched off. Download notification calls now use an injectable service boundary while preserving the existing platform implementation | Provider, queue and Settings contracts cover persistence, immediate cancellation, accurate copy, and enlarged-text rendering; Android permission state plus real progress/completion display and cancellation still require device evidence | P1 | HIGH | `settings_service.dart`, app-settings and downloads providers, `notification_service.dart`, `settings_screen.dart`, five ARB locales and generated l10n; 41 targeted tests | NEEDS_MANUAL_VERIFICATION |
| Settings background-download reliability | The existing battery-optimization capability is preserved in Settings and the large-download prompt, but now follows Android's general battery-settings path instead of directly requesting power-management exemption. Both surfaces use accurate optional copy, disclose possible battery cost, check whether VidKit is already exempt, separate notification permission, handle unsupported/open-failure outcomes, block duplicate Settings actions, follow the active theme, localize all five locales, and remain usable at 200% text. The large-download prompt now retains a live Navigator context after its sheet closes and no longer promises unlimited/x8 keep-alive or reports success before user action | Android native code checks the real PowerManager state and opens `ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS`; the direct-exemption manifest permission is removed in line with current Android guidance for ordinary apps. Service/UI contracts and Kotlin compilation pass; actual OEM settings routing, exemption-state reflection and long-download behavior still require device evidence | P1 | HIGH | `battery_optimization_service.dart`, `settings_screen.dart`, `quality_picker_sheet.dart`, Android manifest/MainActivity, five ARB locales and generated l10n; 18 focused tests, targeted analysis and `:app:compileDebugKotlin` | NEEDS_MANUAL_VERIFICATION |
| Settings retry failed downloads | The existing retry-all capability is preserved and completed: Settings now localizes the row and progress/result feedback in all five locales, blocks duplicate taps while pending, distinguishes no work, full success, partial success and failure, and remains usable at 200% text. The queue provider now awaits each persistence write, changes a task to queued only after that write succeeds, retains the prior failed state/error when storage rejects a write, starts the queue only when at least one retry succeeded, and returns verified counts for accurate UI feedback | No failed task is falsely reported as requeued, and one storage failure no longer prevents other failed tasks from being retried | P1 | HIGH | `downloads_provider.dart`, `settings_screen.dart`, five ARB locales and generated l10n; focused provider and Settings widget tests | FIXED |
| Settings clear completed download records | The existing cleanup capability is preserved and completed as record-only deletion: the localized five-locale row and theme-aware confirmation explicitly state that downloaded files remain on the device, Cancel performs no write, the action blocks duplicate submission while pending, and feedback distinguishes no work, full success, partial success and failure at 200% text. The provider now awaits each DAO deletion before removing that record from state, retains records rejected by storage, continues processing independent records, and returns verified counts for accurate feedback | The selected destructive boundary is limited to completed download metadata; no file-store deletion path is invoked, and storage failure cannot silently remove the corresponding in-memory record | P1 | HIGH | `downloads_provider.dart`, `settings_screen.dart`, `settings_sections.dart`, five ARB locales and generated l10n; focused provider and Settings destructive-flow tests | FIXED |
| Settings diagnostic sharing | The existing opt-in capability is preserved and completed: native Analytics and Crashlytics collection remains disabled by default on Android and iOS; Settings localizes the Privacy & security section and accurately explains optional Firebase app/device, usage-event and crash-detail sharing in all five locales, blocks duplicate changes while pending, and reports failure without falsely flipping the toggle. Consent changes now use an awaited injectable service boundary. Revocation disables both collectors, resets local Analytics data and deletes unsent crash reports; enabling first deletes reports retained while opted out, and denied/unknown startup repeats cleanup. Onboarding remains explicit opt-in, existing privacy disclosure remains consistent, and environment diagnostics output no longer claims Crashlytics is always enabled | Automated contracts cover cleanup ordering, best-effort revocation after partial SDK failure, provider state rollback, Settings copy/action at 200% text, and onboarding opt-in. Real Firebase collection state, persisted consent and on-device unsent-report deletion still require device evidence | P1 | HIGH | `analytics_service.dart`, app-settings provider, `settings_screen.dart`, `env_config.dart`, Android manifest, iOS Info.plist, five ARB locales and generated l10n; 28 focused service/provider/Settings/onboarding tests and targeted analysis | NEEDS_MANUAL_VERIFICATION |
| Player | The existing More action now opens a localized, theme-aware, scrollable playback-speed sheet and applies 0.5×/1×/1.5×/2× through the active media player. Buffering and playback errors now have localized live-region overlays; errors replace loading, explain recovery, and retry the same file or playlist. Brightness/volume gestures now use total displacement from the gesture origin, seek target and displayed offset share one clamped calculation, and every new player label is generated in all five locales. Back, PiP, and More retain their behavior with explicit 48dp localized actions | Widget tests prove More/rate selection plus loading/error/retry precedence and callbacks; unit tests prove cumulative/clamped brightness-volume and seek math. Real codecs/files, platform brightness-volume controls, PiP, and touch gestures still require device evidence | P2 | MEDIUM | `player_screen.dart`, `player_gesture_math.dart`, five ARB locales and generated l10n; 5 focused tests and targeted analysis | NEEDS_MANUAL_VERIFICATION |



Include:

\- dead ends;

\- misleading actions;

\- UI-only behavior;

\- confusing flow;

\- missing states;

\- incorrect recovery;

\- technically working but poor UX;

\- inconsistent behavior;

\- unverified critical functionality.



\---



\# 10. ARCHITECTURE SNAPSHOT



Record what the project ACTUALLY uses.



\## Flutter / Dart



Flutter:

TBD



Dart:

TBD



Platforms:

TBD



\## State Management



Status: TBD



TBD



\## Navigation



Status: TBD



TBD



\## Networking



Status: TBD



TBD



\## Persistence



Status: TBD



TBD



\## Backend / Cloud



Status: TBD



TBD



\## Authentication



Status: TBD



TBD



\## Platform Integrations



Status: TBD



TBD



\## Monetization



Status: TBD



TBD



\## Observability



Status: TBD



TBD



\## CI/CD



Status: TBD



TBD



\## Other Major Infrastructure



TBD



\---



\# 11. APPROVED ARCHITECTURE / PRODUCT DECISIONS



\## Decision: TBD



Status: LOCKED



Context:

TBD



Decision:

TBD



Why:

TBD



Consequences:

TBD



\---



\# 12. OPEN DECISIONS



| Decision | Impact | Status | Options / Notes |

|---|---|---|---|

| TBD | LOW/MEDIUM/HIGH | TBD | TBD |



Only record decisions worth preserving.



\---



\# 13. CURRENT MILESTONE



Name:

P0-P2 implementation milestone compliance review



Goal:

Confirm that completed P0-P2 behavior remains coherent across UX, implementation
layers, automated contracts, and dependent supporting surfaces.



Exit criteria:

\- \[x] Review affected UX journeys and recovery paths without launching the app.

\- \[x] Trace applicable UI -> state/provider -> service -> persistence/platform
boundaries for Browser/Paste Link, downloads/Files, settings, entitlements and
Player.

\- \[x] Establish broad automated-suite health and fix confirmed in-scope
regressions or stale supporting behavior.

\- \[ ] Complete the existing Android/iOS, store, ad, external-site and real-file
manual verification queues.



Status:

COMPLIANT_WITH_GAPS (2026-08-30).

STATIC — UX/FLOW CONSISTENCY: CONSISTENT after fixing three confirmed milestone
drifts. Download Options and download task status/actions now use generated
localization instead of Vietnamese/English literals; the guide catalog now
returns the current localized Browser-first and Paste-Link-secondary guides;
and old tab-cap, timed rewarded/ad-free/batch and fixed-8x claims were removed
or reconciled with the approved one-task reward contract.

STATIC — IMPLEMENTATION COMPLETENESS: CONSISTENT for the reviewed P0-P2 source
paths. Browser/Paste entries reach detected-media/quality selection; selected
downloads reach the shared queue/engine, DAO and final file-store/platform
boundary; Files actions use persisted paths; settings reach their providers and
services; purchase/reward state reaches task-scoped entitlement persistence;
and Player controls reach the active media controller. No UI-only, placeholder,
disconnected or contradictory implementation was confirmed in reviewed scope.

AUTOMATED — `dart analyze lib` reports no issues and full `flutter test` passes
286/286 after the compliance fixes. The newly protected guide catalog, Download
Options locale, and download status/action locale contracts pass 13/13 with
their directly affected Browser guide and Downloads screen tests. There are no
current suite failures to classify as regression, stale test, harness failure,
or pre-existing failure.

MANUAL / UNVERIFIED — No app/device run was performed by design. Existing
`NEEDS_MANUAL_VERIFICATION` and `BLOCKED` rows remain authoritative for real
WebView sites, MediaStore/custom files, pause/recovery, notifications, ads,
sandbox entitlement, Player/platform gestures and Android/iOS lifecycle.



\---



\# 14. PRIORITY QUEUE



Tasks should normally fit one focused agent session.



\## P0 — Critical / Blocking



\- \[x] Restore the canonical download completion journey
(`NEEDS_MANUAL_VERIFICATION`): use one configured
save/library path, preserve a usable filename/extension and recorded `filePath`,
and navigate completion actions only to valid shell destinations.

\- \[x] Reconcile the approved monetization model with every paywall claim and
runtime gate (`NEEDS_MANUAL_VERIFICATION`): Free tabs are unlimited; paid Pro
retains persistent ad-free, batch, genuine 4K/premium quality and fast-download
benefits; one rewarded claim grants Pro quality/speed to one persisted task only.

\- \[ ] Replace example application identities and test-only iOS ad
configuration (`PARTIAL`): iOS AdMob Release is now fail-closed and
`NEEDS_MANUAL_VERIFICATION`; final Android/iOS identifiers remain `BLOCKED`
until approved IDs and matching Firebase configuration are supplied.



\## P1 — Required



\- \[x] **First priority — Complete Paste Link flow**
(`NEEDS_MANUAL_VERIFICATION`): resolve a
pasted TikTok/Facebook or supported video URL in place, show truthful source
information plus thumbnail/playable preview when available, and present a
clear Download action leading to quality selection. Do not merely redirect the
user to Browser.

  Scope includes the complete related experience:

  \- Align Paste Link entry points from clipboard detection, Share Intent,
  Browser shortcuts, Downloads/Files empty states and Help.
  \- Update the first-use guide, Settings help entry, labels, CTA copy and
  localization so they describe the actual preview-and-download flow.
  \- Handle initial, resolving/loading, preview-ready, unsupported/no-media,
  invalid-link, network-error, retry, cancel/back and download-started states.
  \- Keep Browser as the primary product flow; Paste Link remains a dedicated
  secondary resolver for URLs the user already has.

  Controller transitions, late-error protection, no-media and download-started
  states are `AUTOMATED`; core screen wiring, cancel/back behavior, successful
  quality-sheet handoff and aligned Browser/Downloads/Files/Help entry points
  are `STATIC`. All five locales describe the same preview-and-download flow.
  Real TikTok/Facebook extraction, playable preview, failure/retry and an actual
  device download remain `UNVERIFIED` pending device verification.

\- \[x] Scope detected media to the active page/tab, clear it on navigation,
and do not offer HLS as a completed video unless an HLS-capable pipeline exists
(`NEEDS_MANUAL_VERIFICATION`; HLS filtering is `FIXED`, while real WebView
navigation/tab lifecycle remains device-unverified).

\- \[x] Bring the full automated suite back to a compiling, meaningful green
state for the current product contracts (`FIXED`): `dart analyze lib` is clean
and the P0-P2 milestone compliance run passes 286/286 tests.

\- \[x] Remove, disable or implement settings that currently have no effect
(`PARTIAL`): recent-sites is `FIXED` by approved removal for browsing privacy.
Wi-Fi-only is `NEEDS_MANUAL_VERIFICATION`: its control and persistence are
restored, the shared queue waits on mobile/no network, active tasks return to
the queue on Wi-Fi loss, waiting tasks continue on Wi-Fi return or when the
restriction is disabled, and connectivity is rechecked on app resume. The
storage portion is `NEEDS_MANUAL_VERIFICATION`: default Android downloads now
publish with MediaStore into `Movies/VidKit` for video and `Music/VidKit` for
MP3, persist the final public path, expose both folders in Files, preserve the
custom-directory override and report publish failures instead of falsely
marking downloads complete. The now-redundant save-to-gallery toggle/provider
is removed. Chameleon remains removed from the earlier batch and needs a
separate product decision before being considered resolved under the current
project rules.

\- \[x] Complete localization, theme behavior, accessibility/responsiveness and
current contextual guidance across the actual critical journeys. Milestone
review additionally fixed the localized guide catalog, Download Options, and
download item status/action copy across all five locales.

\- \[x] Move notification permission to an explained, just-in-time point and
verify consent/ad behavior on device.



\## P2 — Quality



\- \[x] Complete Player controls, state/recovery feedback and gesture math
(`NEEDS_MANUAL_VERIFICATION` for real codecs, PiP and platform gestures).



\## P3 — Optional



\- \[ ] TBD



For meaningful tasks capture when useful:



Goal:

Scope:

Acceptance:

Risk:

Verification:



\---



\# 15. TESTING MAP



Do not create tests mechanically per feature.



\## Stable Logic Worth Protecting



| Area | Risk protected | Test level | Status |

|---|---|---|---|

| File path/directory resolution | Downloaded output remains discoverable/openable under custom/default paths | UNIT | PASS (6 targeted tests); device integration UNVERIFIED |
| Feature gates vs paid claims | Free/Pro/one-video-pass behavior cannot drift from the paywall | UNIT | PASS (13 targeted entitlement/persistence tests); device/store integration UNVERIFIED |
| Media detection lifecycle | Media from one page/tab cannot leak into another | UNIT/WIDGET | TODO |
| Paste Link state machine | Resolver error/filter/retry transitions | UNIT | PASS (targeted) |
| Vault authorization/lifecycle | Locked operations and sensitive-data lifecycle | UNIT/INTEGRATION | PASS (5 targeted PIN authorization tests); file/lifecycle integration UNVERIFIED |



\## Critical Journey Coverage



| Journey | Risk protected | Automated | Manual | Status |

|---|---|---|---|---|

| Browser -> download -> Files/open/share | Protect the primary user outcome | Per-tab media/filtering, tab lifecycle and directory/filename/path contracts tested | UNVERIFIED | NEEDS_MANUAL_VERIFICATION |
| Paste Link -> preview -> download | Protect the secondary link resolver | Controller states plus Help and Downloads entry-point targets | UNVERIFIED | NEEDS_MANUAL_VERIFICATION |
| Pause -> resume / relaunch -> recovery | Preserve already-downloaded bytes and continue through the same engine | Range append, multi-part resume, cancellation retention, DB queue persistence and startup requeue tested | UNVERIFIED | NEEDS_MANUAL_VERIFICATION |
| Purchase/restore -> entitlement | Protect payment truth and restoration | Entitlement matrix, pass reservation/recovery and task persistence tested | UNVERIFIED | NEEDS_MANUAL_VERIFICATION |
| Vault setup/unlock/store/recover | Protect private files and lifecycle | PIN initialization/change authorization covered; file/lifecycle integration unverified | UNVERIFIED | PARTIAL |



\## Regression Protection



| Bug / Risk | Why recurrence matters | Test | Status |

|---|---|---|---|

| TBD | TBD | TBD | TODO |



\## Intentionally Deferred Tests



| Area | Why deferred | Trigger to add |

|---|---|---|

| TBD | Behavior still unstable | TBD |



\---



\# 16. MANUAL VERIFICATION QUEUE



Batch expensive real-device/app runs.



| Scenario | Why manual/device evidence is needed | Priority | Ready | Result |

|---|---|---:|---|---|

| Download a direct video and MP3 to the default `Movies/VidKit` / `Music/VidKit` folders and a custom location; finish, open Files, play and share the exact output | Requires MediaStore/filesystem/platform/player evidence | P0 | YES | NEEDS_MANUAL_VERIFICATION |
| Browser navigation across two tabs followed by media detection/download | Requires WebView and page-lifecycle evidence | P1 | YES | NEEDS_MANUAL_VERIFICATION |
| Browser start page banner after consent authorization, no-fill/failure, and Free-to-Pro-to-Free entitlement changes | Requires live UMP/AdMob and widget disposal evidence | P1 | YES | NEEDS_MANUAL_VERIFICATION |
| First download and Settings notification enable on Android/iOS: rationale, grant, deny/permanent deny, progress, completion/failure, and re-enable | Requires live OS permission and notification-delivery evidence | P1 | YES | NEEDS_MANUAL_VERIFICATION |
| Paste real TikTok/Facebook URLs; preview, retry and download | Extraction depends on live sites/network/device codecs | P1 | YES | NEEDS_MANUAL_VERIFICATION |
| Buy, restore, revoke and manage subscription; claim one-video pass, cancel before queueing, consume once, restart/retry, and verify ads/batch remain Free | Requires sandbox store, rewarded-ad and device entitlement evidence | P0 | YES | NEEDS_MANUAL_VERIFICATION |
| Pause, kill/relaunch, lose/regain network and recover a download | Requires OS/background lifecycle evidence | P1 | NO (semantics need repair) | UNVERIFIED |
| Onboarding, notification consent and ad display/absence for Free/Rewarded/Pro | Requires permission and ad SDK behavior | P1 | NO (timing/config issues first) | UNVERIFIED |
| Switch every locale/theme; 200% text; screen reader navigation | Requires rendered/device accessibility evidence | P1 | NO (static gaps first) | UNVERIFIED |
| Vault setup, failed unlock, background/return, export/delete/recover | Requires secure storage/filesystem/lifecycle evidence | P1 | NO (tests stale first) | UNVERIFIED |



For ready scenarios record:



Starting state:

TBD



Actions:

TBD



Expected outcome:

TBD



Failure indicators:

TBD



Do not manually test what cheaper evidence already proves unless regression

risk justifies it.



\---



\# 17. DISCOVERY COVERAGE



Use during broad audits.



Audit:

Whole-project lightweight product-health reassessment, 2026-08-28.



Reviewed:

\- Reachable routes/screens and main navigation.

\- Browser, Paste Link, download queue/completion, Files/player, subscription,
Vault, onboarding, Settings/help/legal journeys.

\- Direct feature-gate, permission, ad, storage/path and persistence call sites.

\- Current analyzer and full Flutter test evidence.



Partially reviewed:

\- Platform/store behavior and runtime rendering were assessed only through
source/config evidence.

\- Security/privacy controls were considered where they directly affect these
journeys; this was not a dedicated exhaustive security audit.



Not reviewed:

\- Real Android/iOS behavior, live site extraction, background execution,
filesystem/gallery behavior, purchases, consent/ads, signing and store review.



Unable to verify without runtime/device:

\- Generated/plugin internals, backend/service availability and store-console
state were not reviewed.

\- Dirty working-tree changes are authoritative; historical documents may not
match current source. `docs/PROJECT_STATUS.md` is stale where it claims a clean
analyzer and implementation-complete state.



Known blind spots:

\- No app launch, screenshot/render comparison, device test, signed build or
store-console inspection was performed by design.

\- Live third-party site behavior can change independently of this source.



Do not claim exhaustive coverage while meaningful areas remain unreviewed.



\---



\# 18. PRODUCTION FINDINGS



Detailed generic requirements belong in PRODUCTION.md.



Only project-specific findings belong here.



| Finding | Domain | Priority | Evidence | Status | Next action |

|---|---|---:|---|---|---|

| Android/iOS bundle identifiers remain `com.example...` | Release identity | P0 | Android/iOS project and Firebase config | BLOCKED | Supply approved final IDs, then update native identifiers and regenerate matching Firebase config |
| iOS AdMob production app ID | Ads/store | P0 | Variable-backed `Info.plist`, Release validator, production xcconfig and passing targeted test | NEEDS_MANUAL_VERIFICATION | Supply the real ID in `Production.xcconfig` and verify a Release archive on macOS/Xcode |
| Notification permission is explained and requested just in time | Privacy/permissions | P1 | Startup initializes notifications without prompting; individual and batch download actions use a localized 200%-text-safe rationale before the OS request, decline/SDK failure never blocks download and disables the persisted notification choice, Settings requests before enabling, and Android/iOS initialization avoids implicit permission prompts; 4 focused permission/Splash tests plus 54 affected Settings/provider/onboarding tests pass | NEEDS_MANUAL_VERIFICATION | Verify first-run Android/iOS timing, grant/deny/permanent-denial behavior, Settings re-enable, and real progress/completion notifications on device |
| Paid benefit claims and gates | Payments/entitlements | P0 | Paywall, gates, pass reservation/recovery, task persistence; 13 targeted tests | NEEDS_MANUAL_VERIFICATION | Sandbox-verify paid Pro and one-video rewarded behavior |
| Broad/possibly unused Android permissions and lock-screen flags lack demonstrated need | Platform/store | P1 | Manifest now retains broad Android media access only for video, which is required by the reachable device-video library and is requested with `RequestType.video`; unused image/audio/media-projection permissions and lock-screen wake/show flags were removed while download `dataSync`, audio `mediaPlayback`, PiP, biometrics, wake/Wi-Fi lock, and legacy-storage capabilities remain; manifest contract test passes and the Gradle-merged debug manifest confirms the minimized result | FIXED | Runtime Android 13+ video-only permission prompt remains UNVERIFIED; batch with device permission checks |
| Release signing fails closed without local key configuration | Signing | P1 | Android Gradle now fails before build when `key.properties` is absent, any required signing value is blank, or `storeFile` does not resolve to a real keystore; Debug configuration remains independent; ignored `key.properties` plus the committed placeholder-only example preserve secret hygiene. Gradle behavior was exercised for missing file, missing field, missing keystore, and successful Debug manifest processing | BLOCKED | Project owner must securely create/provide the real upload keystore and `android/key.properties`, set the production Android AdMob ID, then build and verify a signed Release app bundle; never commit the credentials or keystore |



\---



\# 19. RELEASE BLOCKERS



| Blocker | Priority | Status | Evidence / Required action |

|---|---:|---|---|

| Core download completion real-device journey | P0 | NEEDS_MANUAL_VERIFICATION | Test default/custom locations, Files refresh/navigation, play and share exact output |
| Paid product entitlement behavior | P0 | NEEDS_MANUAL_VERIFICATION | Approved matrix is implemented/tested; sandbox-verify purchase/restore/revoke, rewarded claim and one-task download |
| Production app identity | P0 | BLOCKED | Final Android/iOS IDs and matching Firebase configuration have not been supplied |
| iOS AdMob Release configuration | P0 | NEEDS_MANUAL_VERIFICATION | Fail-closed statically; supply real app ID and verify a Release archive on macOS/Xcode |
| Automated suite health | P1 | FIXED | The P0-P2 milestone compliance run reports clean `dart analyze lib` and 286/286 passing tests, including new regression coverage for localized guides, Download Options and download task status/actions |
| No manual evidence for critical Android/iOS journeys | P1 | BLOCKED | The current host exposes only Windows desktop and Edge; `flutter devices` reports no Android/iOS target and `flutter emulators` reports no available emulator. Connect a physical Android device or provision an Android emulator for the Android queue, and use a macOS/Xcode host with an iOS device/simulator for the iOS queue; desktop/web runs are not substitutes for mobile platform evidence |



\---



\# 20. PRODUCT / UX QUESTIONS



| Question | User impact | Status | Decision |

|---|---|---|---|

| Are free browser tabs unlimited (previous approved direction) or capped at three (current helper/paywall)? | HIGH | DECIDED | Free tabs are unlimited; no tab entitlement or paywall claim |
| Is 4K Pro-only, and what source formats can the app truthfully resolve/download? | HIGH | DECIDED | Genuine 4K-class formats are paid Pro; one rewarded claim may unlock quality/speed for exactly one download task |
| Should completion interstitials remain after the success feedback, or be moved to a less disruptive boundary? | MEDIUM | OPEN | Current behavior is rate-limited but still interrupts completion |



Use only when implementation exposes a real product question.



\---



\# 21. TECHNICAL DEBT



Only record debt with real future cost.



| Item | Impact | Priority | Trigger for fixing |

|---|---|---:|---|

| TBD | TBD | P2/P3 | TBD |



Do not use technical debt as permission for opportunistic refactoring.



\---



\# 22. DURABLE NOTES



Store only project-specific knowledge future sessions genuinely need.



Do not paste tutorials or general SDK documentation here.



TBD



\---



\# 23. PRODUCT BEHAVIOR / UX FLOW AUDIT



Audit mode: DISCOVERY only. The approved Figma migration and its separate
`NEEDS_MANUAL_VERIFICATION` visual/device parity queue are outside this audit.



\## Flow PBUX-FLOW-001 — App launch and first-run onboarding



STATUS: AUDITED



Journey traced: app process start -> Splash -> persisted onboarding decision ->
three onboarding steps / Skip -> Terms and Privacy links -> required terms
consent plus optional diagnostics consent -> completion persistence -> Main
shell. The existing successful-path widget contracts were reviewed only as
supporting evidence; this audit did not repeat the completed Figma migration.



ID: PBUX-001

SEVERITY: P1

TYPE: WRONG_NAVIGATION_DESTINATION / INITIALIZATION_STATE_RACE

FLOW: App launch and first-run onboarding

ENTRY_POINT: Cold app launch through `MyApp.home` -> `SplashScreenWidget`

ROOT_CAUSE: `OnboardingCompletedNotifier` initialized synchronously to `false` and loaded asynchronously in the background without exposing an `AsyncValue` state. `SplashScreenWidget` only waited a fixed 1.8-second timer before synchronously reading the provisional Boolean; if the file read was slow or failed with an exception, Splash treated the user as un-onboarded and routed to `OnboardingScreen`.

IMPLEMENTATION: Migrated `OnboardingCompletedNotifier` to an `AsyncNotifier<bool>` with `reload()` support. Re-architected `SplashScreenWidget` into a reactive consumer using `ref.listenManual` and `ref.watch`: Splash requires both the 1800ms minimum display time and a resolved `AsyncData` value before routing (`MainShell` if `true`, `OnboardingScreen` if `false`). If storage hydration fails (`AsyncError`), Splash does not navigate and instead presents an explicit recoverable state with `l10n.contentLoadFailed` and a localized Retry button that reloads the provider.

FOCUSED_REGRESSION_EVIDENCE: `test/screens/splash_notification_permission_test.dart` passes 5/5 tests (including new tests for delayed hydration navigation hold and storage read exception error/retry recovery).

AFFECTED_FILES: `video_downloader_app/lib/features/onboarding/splash_screen.dart`; `video_downloader_app/lib/features/settings/providers/app_settings_provider.dart`; `video_downloader_app/test/screens/splash_notification_permission_test.dart`

STATUS: FIXED



ID: PBUX-002

SEVERITY: P1

TYPE: ERROR_RECOVERY / DUPLICATE_ACTION / STATE_PERSISTENCE

FLOW: App launch and first-run onboarding

ENTRY_POINT: Final onboarding step -> accept Terms -> optional diagnostics choice -> `Start`

ROOT_CAUSE: `OnboardingScreen` had no atomic pending guard or error handling around `_completeOnboarding()`, allowing duplicate submissions and unhandled exceptions. Additionally, `OnboardingCompletedNotifier.setCompleted()` mutated in-memory state before awaiting durable file persistence, creating state desynchronization if disk writes failed.

IMPLEMENTATION: Added `_isSubmitting` guard to `_OnboardingScreenState` to enforce atomic execution, disable controls (`FilledButton`, `Checkbox`, `SwitchListTile`, `Skip`), and show a circular progress indicator on the Start button during submission. Wrapped completion in `try/catch`: on failure, the user remains on the final step, truthful state is preserved, and an actionable error SnackBar with a Retry action (`l10n.operationFailed` + `l10n.pasteRetryAction`) is displayed. Updated `OnboardingCompletedNotifier.setCompleted(bool)` to await durable persistence via `SettingsService.setOnboardingCompleted()` *before* updating in-memory state to `AsyncData(value)`, ensuring in-memory and disk states remain consistent.

FOCUSED_REGRESSION_EVIDENCE: `test/screens/onboarding_screen_test.dart` passes 9/9 tests (including new tests for atomic pending state, persistence write failure recovery with retry, and diagnostics consent failure handling). Combined targeted test suite passes 14/14 tests.

AFFECTED_FILES: `video_downloader_app/lib/features/onboarding/onboarding_screen.dart`; `video_downloader_app/lib/features/settings/providers/app_settings_provider.dart`; `video_downloader_app/test/screens/onboarding_screen_test.dart`

STATUS: FIXED



\## Flow PBUX-FLOW-002 — Main-shell primary navigation



STATUS: AUDITED



Journey traced: `MainShell` entry -> Browser / Downloads / Files bottom
navigation -> tab-state preservation and system Back -> Browser menu and Tools
destinations -> Downloads Settings/Paste destinations -> Files Settings,
subscription, Paste Link, playback and Vault destinations -> Vault authorization
success, denial and return. Root-context clipboard/share Paste Link entry was
compared with the equivalent tab-context entry points. This audit did not
revisit visual migration or device-parity work.



ID: PBUX-003

SEVERITY: P0

TYPE: WRONG_NAVIGATION_DESTINATION / MEDIA_ROUTING / INCONSISTENT_ENTRY_POINTS

PROBLEM: Named routes launched from tab descendants resolved against nested
navigators that rebuilt the tab root, so History, Bookmarks, Settings, Paste
Link, subscription, Vault, and Player entry points could open the wrong screen.

RESOLUTION: `onGenerateAppRoute` now owns shared route generation; each nested
tab navigator delegates non-root routes to it, and tab-descendant entry points
push through the root navigator. This preserves tab stacks while making the
equivalent shell and tab entry points consistent.

VERIFICATION: Static review confirmed the shared route table, root-navigator
callers, argument forwarding, and nested route delegation. Targeted evidence is
recorded in `test/navigation_pbux_003_test.dart` (route resolution, nested
delegation, root push and pop). The fresh combined P0 test run attempted during
this review stalled before producing output and was stopped; prior recorded
results remain 3/3 targeted and 21/21 dependent tests.

AFFECTED: `lib/app.dart`, `lib/main_shell.dart`, Browser/Downloads/Files route
entry points, `device_media_screen.dart`, `help_screen.dart`, and
`test/navigation_pbux_003_test.dart`.

STATUS: VERIFIED_FIXED




ID: PBUX-004

SEVERITY: P1

TYPE: INCORRECT_CANCEL_BACK_BEHAVIOR / STATE_LOSS

FLOW: Main-shell primary navigation

ENTRY_POINT: Files -> Vault -> cancel, deny, or fail Vault list authorization

ROOT_CAUSE: `_VaultRouteGuardState._returnToFiles()` called `Navigator.pushAndRemoveUntil` with a new `MainShell(initialTabIndex: 2)` instance and cleared the route history whenever authorization was denied or failed. This destroyed all 3 nested navigator stacks, reset in-memory state across tabs (Browser tabs, Downloads queue, Files filter/search/scroll state), and triggered Riverpod assertion errors by mutating `tabIndexProvider` synchronously inside `MainShell.initState()`.

IMPLEMENTATION: Updated `_VaultRouteGuardState._returnToFiles()` to check `Navigator.canPop()`: if true, it cleanly calls `Navigator.pop()`, returning directly to the existing `MainShell` and `FilesScreen` without re-instantiating the shell or destroying nested tab navigators and screen states. If `canPop()` is false (root route fallback), it executes `pushReplacement`. Deferred `tabIndexProvider` mutation in `MainShell.initState()` to `Future.microtask()`, and ensured the bottom navigation tab item fits within constraints.

FOCUSED_REGRESSION_EVIDENCE: `test/navigation_pbux_004_test.dart` passes 4/4 tests (resolves `/vault` route settings, pops `/vault` route cleanly preserving existing screen state upon denial, handles root fallback via replacement, and allows standard back button pop from `VaultScreen`). Combined targeted navigation suite passes 7/7 tests; combined PBUX 001-004 suite passes 21/21 tests.

AFFECTED_FILES: `video_downloader_app/lib/main_shell.dart`; `video_downloader_app/test/navigation_pbux_004_test.dart`

STATUS: FIXED



\## Flow PBUX-FLOW-003 — Browser navigation and detected-media handoff



STATUS: AUDITED



Journey traced: Browser start page -> quick link or address/search submission ->
URL normalization and WebView navigation -> progress, title, history, Back and
Home -> legal/network/ad-block rejection and load failure -> add/select/close
tab plus memory-pressure suspension -> active-tab detected-media lifecycle ->
detected-media button -> download-options sheet -> detected-media quality-sheet
handoff. Existing WebView/device parity items remain separate and were not
treated as unfinished migration work.



ID: PBUX-005

SEVERITY: P1

TYPE: STALE_CONTENT / INCORRECT_STATE_PROPAGATION / CAPABILITY_DEGRADATION

FLOW: Browser navigation and detected-media handoff / Browser history lifecycle /
Bookmark save and reopen lifecycle

ENTRY_POINT: Browser -> add at least two loaded tabs -> switch between them;
or add a blank tab after viewing a page -> History/Bookmarks -> reopen a URL

EXPECTED: Each tab retains and restores its own page, WebView navigation/back
history, scroll/session state, controller and detected-media context. Selecting
a tab shows content that matches that tab's URL/title and does not mutate a
different tab. Reopening a history item or bookmark must target the current tab and a live
controller owned by that tab, not the last controller that happened to be stored.

ACTUAL: `BrowserScreen` renders only one unkeyed `BrowserView` for whichever tab
is active rather than retaining one keyed WebView per tab. `_switchTab()` only
changes the active ID and assigns the target's stored controller; it neither
loads the target URL nor swaps an independently retained WebView. The single
`BrowserView` State is therefore reused when two loaded tabs are exchanged at
the same tree position, while `initialUrlRequest` is only creation input for
the installed WebView widget. No WebView keep-alive object is supplied. Tab
records can consequently reference stale/shared controllers and the visible
platform page/back stack cannot represent independent live tab state, materially
degrading the advertised multi-tab capability. History reopening also reads the
global `webViewControllerProvider` rather than resolving the active tab's live
controller. Adding a blank tab does not synchronize that global reference; a
non-null controller from the previous tab bypasses History's URL-update fallback.
The action can therefore target the old/disposed WebView and pop History while
the selected blank tab remains unchanged. Bookmark reopening uses the same
global-controller branch and inherits this failure; it does not resolve the
active tab's controller or update its URL when that global reference is non-null.

EVIDENCE: `browser_tabs.dart` renders only the active tab's one unkeyed
`BrowserView` at lines 2377-2402, switches only provider/controller references
at lines 2636-2641, and creates tabs as metadata at lines 2625-2627.
`browser_screen.dart` gives `InAppWebView` an `initialUrlRequest` and stores its
controller for the then-current tab at lines 258-323, with no key, keep-alive,
or `didUpdateWidget` navigation. `tabs_provider.dart` retains mutable controller
references per tab (lines 30-38 and 116-120) even though inactive WebViews are
not retained in the widget tree. The installed `flutter_inappwebview` 6.0.0
implementation exposes `initialUrlRequest` in platform creation parameters and
its widget State has no update-time navigation contract. Existing tab tests
exercise provider metadata only and do not mount multiple real BrowserViews.
`history_screen.dart` lines 294-312 loads through the global controller whenever
non-null, without updating the active tab's URL in that branch or checking
controller ownership. `browser_tabs.dart` lines 2625-2627 adds a blank tab,
whereas only explicit `_switchTab()` at lines 2636-2641 synchronizes the global
controller. `tabs_provider.dart` lines 11-15 activates the new tab without that
synchronization; `browser_screen.dart` lines 132-135 does not clear the global
reference on disposal. Platform handling of calls to a disposed controller
remains unverified; the incorrect controller-selection path is static evidence.
`bookmarks_screen.dart` lines 993-1006 repeats this selection/load/pop path for
saved bookmarks, including the URL-update fallback bypass.

ROOT_CAUSE: `BrowserScreen` rendered only a single unkeyed `BrowserView` for the active tab, destroying or reusing state across tab switches. `_switchTab()` only changed provider references without retaining independent WebViews in the tree. `didUpdateWidget` was not implemented to handle URL updates on retained views. History and Bookmarks reopen actions read the global `webViewControllerProvider` rather than resolving the active tab's controller, mutating stale background WebViews. Adding a blank tab left the global controller pointing to the previous tab.

IMPLEMENTATION:
1. Replaced single `BrowserView` in `browser_tabs.dart` with an `IndexedStack` that retains keyed `BrowserView(key: ValueKey(tab.id))` instances for all open, non-empty tabs, preserving page DOM, back/forward history, scroll position, and JS state.
2. In `browser_screen.dart`, implemented `didUpdateWidget` in `_BrowserViewState` to navigate via `loadUrl` when a retained tab's URL updates, and updated `dispose` to reset controller references and clear `webViewControllerProvider`.
3. In `tabs_provider.dart`, updated `addTab`, `closeTab`, and `setActiveTab` to keep `webViewControllerProvider` strictly synchronized to the active tab, and added `clearController`.
4. In `history_screen.dart` and `bookmarks_screen.dart`, updated item reopen taps to resolve the active tab's own controller and update its URL in `tabsProvider`, eliminating the stale global controller detour.

FOCUSED_REGRESSION_EVIDENCE: `test/features/browser/browser_multi_tab_retention_pbux_005_test.dart` passes 6/6 tests (IndexedStack retention of onstage active and offstage background tabs with ValueKeys, addTab controller reset, closeTab controller synchronization to remaining tab, setActiveTab controller synchronization, clearController tab cleanup, and history/bookmark active tab URL updates). Combined Flow PBUX-FLOW-003 suite passes 35/35 tests (`browser_multi_tab_retention_pbux_005_test.dart`, `browser_navigation_pbux_006_test.dart`, `browser_address_bar_test.dart`, `tabs_provider_test.dart`). `flutter analyze lib/features/browser/` reported 0 issues.

AFFECTED_FILES: `video_downloader_app/lib/features/browser/browser_tabs.dart`;
`video_downloader_app/lib/features/browser/browser_screen.dart`;
`video_downloader_app/lib/features/browser/history_screen.dart`;
`video_downloader_app/lib/features/browser/bookmarks_screen.dart`;
`video_downloader_app/lib/features/browser/providers/browser_providers.dart`;
`video_downloader_app/lib/features/browser/providers/tabs_provider.dart`;
`video_downloader_app/lib/models/tab_instance.dart`;
`video_downloader_app/test/tabs_provider_test.dart`;
`video_downloader_app/test/features/browser/browser_multi_tab_retention_pbux_005_test.dart`

DEPENDENCIES: `flutter_inappwebview` platform-view lifecycle; tab controller
ownership; Browser Back handling in `MainShell`; detected-media and active-tab
providers; memory-pressure suspension; History/Bookmark reopen and global-controller
synchronization; PBUX-003 blocks the ordinary named History/Bookmarks entries independently.

STATUS: FIXED



ID: PBUX-006

SEVERITY: P1

TYPE: ERROR_LOADING_RECOVERY / STALE_NAVIGATION_STATE

FLOW: Browser navigation and detected-media handoff

ENTRY_POINT: Address/search, quick-link, Back, or in-page navigation that is
invalid, blocked by network/legal/ad-block policy, or fails to load

EXPECTED: A rejected navigation keeps the prior page URL/title/media state
coherent and explains why it was blocked. A failed main-frame load ends all
loading indicators and presents an actionable error/retry path. A blocked
navigation must not leave the address bar describing content that is not shown.

ACTUAL: `_navigateToUrl()` writes the normalized destination into tab state
before the WebView validates or loads it. `shouldOverrideUrlLoading` cancels
invalid/private, restricted, and ad-blocked destinations without restoring the
prior URL or providing feedback for network/ad-block rejection. If a restricted
navigation reaches `onLoadStart`, the callback first clears detected media,
writes the blocked URL, and marks the tab loading, then stops the WebView without
resetting that state. General `onReceivedError` clears only the BrowserView's
local progress overlay; it does not clear `TabInstance.isPageLoading` used by
the address bar and provides no error or retry surface. These paths can leave
the old page paired with a new address, stale loading chrome, or cleared media
with no recovery action.

EVIDENCE: Eager tab URL mutation occurs at `browser_tabs.dart` lines 2584-2600.
`browser_screen.dart` begins navigation by clearing media, updating URL and
setting provider loading at lines 327-337; restricted-domain stop occurs only
after those mutations at lines 339-344. Policy cancellations return `CANCEL`
without rollback at lines 418-440. `onReceivedError` changes only `_isLoading`
at lines 415-417, while the address bar reads provider-backed
`activeTab.isLoading` at `browser_tabs.dart` lines 2446-2454. No Browser error
or retry widget is wired for these callbacks.

ROOT_CAUSE: `_navigateToUrl()` eagerly mutated tab URL in tabsProvider before validation. `shouldOverrideUrlLoading` cancelled invalid destinations, restricted domains, and ad-blocked navigation without restoring truthful tab state or providing feedback. In `onLoadStart`, restricted domains were stopped only after `beginNavigation` wiped detected media and mutated the tab URL and loading state. In `onReceivedError`, `tabsProvider.notifier.setLoading(widget.tabId, false)` was never called, leaving `activeTab.isLoading` spinning indefinitely in the address bar with no error or retry path.

IMPLEMENTATION:
1. Updated `_navigateToUrl()` in `browser_tabs.dart` to handle `about:blank` cleanly, pre-validate URLs against `NetworkDestinationPolicy.isSyntacticallyAllowed` (showing feedback on failure without mutating tab URL), and check `LegalComplianceService.instance.shouldBlockNavigation` (displaying the YouTube blocked dialog without mutating tab URL).
2. Added `_rollbackNavigation()` in `browser_screen.dart` to query controller URL, reset tab loading state, clear local loading and progress indicators, and restore the previous valid URL.
3. Updated `onLoadStart` to check `shouldBlockNavigation` before clearing media or updating tab state, rolling back immediately if blocked.
4. Updated `shouldOverrideUrlLoading` to invoke `_rollbackNavigation()` and provide feedback SnackBars / dialogs across all cancellation branches (invalid destination, private address exception, restricted domain, and ad blocker).
5. Updated `onReceivedError` to reset provider loading (`tabsProvider.setLoading(widget.tabId, false)`) for main frame errors and set `_mainFrameError`.
6. Created `BrowserErrorOverlay` with reload callback, error icon, localized browsing issue title, error message details, and reload action button matching the app theme.

FOCUSED_REGRESSION_EVIDENCE: `test/features/browser/browser_navigation_pbux_006_test.dart` passes 6/6 tests covering BrowserErrorOverlay rendering and tap callback in English and Vietnamese locales, TabsNotifier loading recovery on error, TabsNotifier rollback state preservation, NetworkDestinationPolicy syntactic validation, and LegalComplianceService restricted domain blocking. Combined targeted suite (`browser_navigation_pbux_006_test.dart`, `browser_address_bar_test.dart`, `tabs_provider_test.dart`) passes 29/29 tests. `flutter analyze lib/features/browser/ test/features/browser/browser_navigation_pbux_006_test.dart` reported 0 issues.

AFFECTED_FILES: `video_downloader_app/lib/features/browser/browser_tabs.dart`;
`video_downloader_app/lib/features/browser/browser_screen.dart`;
`video_downloader_app/lib/features/browser/providers/tabs_provider.dart`;
`video_downloader_app/lib/models/tab_instance.dart`;
`video_downloader_app/lib/core/security/network_destination_policy.dart`;
`video_downloader_app/lib/services/legal_compliance_service.dart`;
`video_downloader_app/test/features/browser/browser_navigation_pbux_006_test.dart`

DEPENDENCIES: WebView callback ordering; network-destination policy; restricted
site policy; AdBlock navigation policy; tab URL/loading state; history and
detected-media state.

STATUS: FIXED



ID: PBUX-007

SEVERITY: P2

TYPE: INCORRECT_CLOSE_BEHAVIOR / MISLEADING_UX_DETOUR

FLOW: Browser navigation and detected-media handoff

ENTRY_POINT: Detected-media floating action -> Download Options -> detected
media row

EXPECTED: Selecting detected media closes or replaces Download Options and
hands the user to one quality-selection surface. Cancelling or completing that
surface returns directly to the Browser journey.

ACTUAL: The detected-media row invokes `_showQualityPickerForDetected()` without
dismissing the Download Options modal. A second modal bottom sheet is pushed on
top. Cancelling or successfully popping Quality Picker reveals the still-open
Download Options sheet, requiring another dismissal and making Back/close
behavior differ from the Paste Link and Batch actions, which explicitly close
Download Options first.

EVIDENCE: Detected rows call `onDetectedMedia` directly at
`browser_tabs.dart` lines 843-867. `_showDownloadOptions()` maps that callback
straight to `_showQualityPickerForDetected` at lines 2653-2678, whereas Paste
Link and Batch explicitly `Navigator.pop(sheetContext)` at lines 2679-2685.
The quality picker is then presented with a separate `showModalBottomSheet` at
lines 2739-2769 and pops only itself on cancel/completion.

AFFECTED_FILES: `video_downloader_app/lib/features/browser/browser_tabs.dart`;
`video_downloader_app/lib/features/downloads/widgets/quality_picker_sheet.dart`;
`video_downloader_app/test/features/browser/browser_download_options_sheet_test.dart`

DEPENDENCIES: Nested modal Navigator stack; Quality Picker cancel/completion;
download-start success feedback.

STATUS: OPEN



\## Flow PBUX-FLOW-004 — Detected-media quality selection and download start



STATUS: CLOSED

CORRECTIVE_REVIEW: COMPLETE



Journey traced: detected-media Quality Picker -> video or generated MP3 choice
-> quality classification -> Free/paid-Pro/one-video-pass access -> paywall or
rewarded acquisition -> copyright consent -> notification permission rationale
and preference update -> task-scoped pass reservation -> DAO insertion -> queue
start -> failure or started feedback -> View progress tab handoff. Cancellation,
duplicate taps and persistence failures were included. Store/ad/device behavior
already queued as `NEEDS_MANUAL_VERIFICATION` was not reclassified as migration
work.



ID: PBUX-008

SEVERITY: P0

TYPE: INCORRECT_PRO_GATING / ENTITLEMENT_BYPASS

FLOW: Detected-media quality selection and download start / Paste Link preview
and download handoff

ENTRY_POINT: Browser detected-media row or Paste Link detected-media action ->
detected stream -> Video Download

EXPECTED: A genuine 4K/2160p/UHD stream requires paid Pro or one task-scoped
rewarded pass, consistent with the approved entitlement matrix. Unknown
metadata must not silently classify premium source quality as Free.

ACTUAL: Every intercepted media URL is converted to a single `ExtractFormat`
whose extension and quality are both the literal `unknown`. Quality Picker
therefore labels it as an included detected stream. `FeatureGate` classifies
`unknown` as non-Pro, so `_ensureDownloadAccess()` and the later reservation
check permit the task for a Free user even when that direct URL carries a real
4K stream. The detected-media path has no resolution probe or conservative gate
before queue insertion. Paste Link likewise constructs every detected format
with `quality: 'unknown'` and feeds the same picker/gates, exposing the same
premium-quality bypass through its independent resolver.

EVIDENCE: `_showQualityPickerForDetected()` constructs the only video format
with `ext: 'unknown'` and `quality: 'unknown'` at `browser_tabs.dart` lines
2739-2767. `quality_picker_sheet.dart` bases both UI and access exclusively on
`FeatureGate.isProVideoQuality(fmt.quality)` at lines 256-288 and
`_ensureDownloadAccess` at lines 180-197. `feature_gate.dart` recognizes only
4K/UHD, >=2160p, or 4K-class dimensions as premium and deliberately returns
Free access for `unknown`; its focused test also lists `unknown` as non-Pro.
`paste_link_controller.dart` lines 120-133 assigns unknown quality to every
format; `paste_and_download_screen.dart` lines 489-503 passes those formats to
the same Quality Picker without resolving video dimensions.

AFFECTED_FILES: `video_downloader_app/lib/features/browser/browser_tabs.dart`;
`video_downloader_app/lib/features/downloads/paste_link_controller.dart`;
`video_downloader_app/lib/features/downloads/paste_and_download_screen.dart`;
`video_downloader_app/lib/features/downloads/widgets/quality_picker_sheet.dart`;
`video_downloader_app/lib/services/feature_gate.dart`;
`video_downloader_app/test/feature_gate_test.dart`;
`video_downloader_app/test/features/downloads/quality_picker_sheet_localization_test.dart`

DEPENDENCIES: Browser media interception metadata; approved 4K entitlement;
one-video rewarded pass; download engine source URL and resulting output
resolution.

STATUS: VERIFIED_FIXED

IMPLEMENTATION_EVIDENCE:
- Decoupled user-facing display hints from authoritative entitlement evidence in `ExtractFormat` (`video_downloader_app/lib/models/extract_format.dart`) by adding `isAuthoritative: bool` (default `true` for extractor responses) and `displayHint: String?`.
- Updated `FeatureGate.isProVideoQuality` in `video_downloader_app/lib/services/feature_gate.dart` with `isAuthoritative: bool = true`, failing closed (returning `true`, requiring Pro or rewarded pass) whenever `isAuthoritative == false`, preventing unverified streams from being classified as Free.
- Added `FeatureGate.isProVideoFormat` and `FeatureGate.canUseVideoFormat` in `feature_gate.dart` for type-safe format gating.
- Updated `PasteLinkController.formats` (`video_downloader_app/lib/features/downloads/paste_link_controller.dart`) and `_showQualityPickerForDetected` (`video_downloader_app/lib/features/browser/browser_tabs.dart`) to treat `inferQualityFromUrl` strictly as an unprobed `displayHint` (`isAuthoritative: false`), ensuring intercepted streams cannot bypass Pro gating through misleading URL substrings.
- Updated `QualityPickerSheet` (`video_downloader_app/lib/features/downloads/widgets/quality_picker_sheet.dart`) to check format entitlement via `FeatureGate.isProVideoFormat` and `FeatureGate.canUseVideoFormat`, while using `fmt.displayHint ?? fmt.quality` for user-facing resolution text.

VERIFICATION_EVIDENCE:
- Added targeted unit tests in `video_downloader_app/test/feature_gate_test.dart`:
  1. Regression test: URL text suggesting Free tier (`video_1080p.mp4`) requires Pro access when authoritative stream probing establishes 4K (`2160p`) dimensions.
  2. Regression test: Unprobed stream is conservatively gated as Pro even when URL text suggests Free tier.
  3. Probed authoritative Free stream (`1080p`) correctly permits Free access.
  4. Standard 4K/2160p and premium audio (256k, 320k) require Pro access or one-video rewarded pass.
- Added targeted widget test in `video_downloader_app/test/features/downloads/quality_picker_sheet_localization_test.dart`:
  1. Proves `QualityPickerSheet` requires Pro access when URL suggests 1080p but format is unprobed (`isAuthoritative: false`).
- All 15/15 tests in `test/features/downloads/quality_picker_sheet_localization_test.dart` and `test/feature_gate_test.dart` passed cleanly (`flutter test`).
- Static analysis clean: `dart analyze lib/models/extract_format.dart lib/services/feature_gate.dart lib/features/browser/browser_tabs.dart lib/features/downloads/paste_link_controller.dart lib/features/downloads/widgets/quality_picker_sheet.dart test/feature_gate_test.dart test/features/downloads/quality_picker_sheet_localization_test.dart` reported "No issues found!".

CORRECTIVE_REVIEW_EVIDENCE:
- Static production inspection confirmed that Browser interception and Paste Link mark every URL-derived quality as `displayHint` with `isAuthoritative: false`; `QualityPickerSheet` uses format-aware gating for both initial access and task-scoped pass reservation, so deceptive URL text cannot grant Free access.
- Authoritative extractor formats retain `isAuthoritative: true`; known 1080p-and-lower formats remain Free, while 4K/unknown authoritative formats require Pro or the existing one-video rewarded pass. Production search found no remaining quality-only video entitlement caller outside `FeatureGate` itself.
- The focused tests cover deceptive/unprobed URLs, authoritative Free and 4K tiers, and rewarded access. A fresh corrective-suite run was attempted during this review but stalled before output and was stopped, so this classification is STATIC and does not claim a new test pass.



ID: PBUX-009

SEVERITY: P1

TYPE: INCORRECT_PRO_GATING / INITIALIZATION_STATE_RACE

FLOW: Detected-media quality selection and download start / Subscription and
rewarded-access acquisition lifecycle

ENTRY_POINT: Open Quality Picker and select a premium video/audio option, or
open Subscription from Settings/a Pro affordance, while persisted rewarded
access or paid entitlement reconciliation is still loading

EXPECTED: Gating and the acquisition screen wait for authoritative paid
entitlement and persisted one-video-pass state before labelling access or
offering purchase/reward actions. An already entitled user is not shown a
paywall/reward detour or a provisional Free acquisition state.

ACTUAL: `SubscriptionNotifier.build()` starts asynchronous local hydration and
immediately exposes a Free/no-pass state. Paid RevenueCat reconciliation is also
started without awaiting it before `runApp`. Quality Picker synchronously reads
that provisional state for labels and `_ensureDownloadAccess`; unlike reserve
and mutation methods, the access check does not await notifier initialization.
Subscription itself watches the same provisional state and conditionally shows
Free-only rewarded acquisition instead of active-Pro status/management. A paid
user or a user with a stored pass can therefore see `Requires Pro or a one-video
pass`, be sent to the paywall, and temporarily receive the wrong acquisition
options before their entitlement is available.

EVIDENCE: `subscription_provider.dart` lines 107-121 initialize asynchronously
while returning `const SubscriptionState()`, and local state is applied later at
lines 235-250. `main.dart` starts purchase-service initialization unawaited at
lines 106-113. Quality Picker reads `subscriptionProvider` synchronously for
display at lines 235-288 and again in `_ensureDownloadAccess` at lines 180-197;
only `reserveVideoProPass` subsequently awaits `_ensureInitialized`.
`subscription_screen.dart` watches that same state at lines 174-184 and uses it
to choose active-Pro/management versus rewarded-acquisition content at lines
307-376, with no initialization/loading state.

AFFECTED_FILES: `video_downloader_app/lib/main.dart`;
`video_downloader_app/lib/features/settings/providers/subscription_provider.dart`;
`video_downloader_app/lib/services/purchase_service.dart`;
`video_downloader_app/lib/features/downloads/widgets/quality_picker_sheet.dart`;
`video_downloader_app/lib/features/settings/subscription_screen.dart`

DEPENDENCIES: SharedPreferences pass hydration; RevenueCat startup/customer-info
refresh; Subscription screen status/actions; rewarded acquisition; quality
option rendering.

STATUS: OPEN



ID: PBUX-010

SEVERITY: P1

TYPE: DUPLICATE_ACTION / DATA_INTEGRITY

FLOW: Detected-media quality selection and download start

ENTRY_POINT: Quality Picker -> rapidly tap Download more than once for a Free
quality or while paid Pro is active

EXPECTED: One visible selection creates at most one task. Download is disabled
or visibly pending while entitlement, consent, permission preparation and DAO
persistence are in flight.

ACTUAL: Every quality row keeps an always-enabled Download callback and the
sheet has no submitting flag or operation guard. Each tap starts an independent
asynchronous `_startDownload` chain. Free-quality and paid-Pro paths can both
reach DAO insertion and create duplicate downloads; task IDs are generated only
from millisecond timestamps, so same-millisecond attempts can additionally
collide at persistence. Consent or notification dialogs may also overlap when
their state has not yet been persisted.

EVIDENCE: `quality_picker_sheet.dart` lines 35-40 contain no pending/submission
state; Download remains wired directly to `_startDownload` at lines 353-369.
The method performs several awaited operations before generating a timestamp ID
and inserting the task at lines 91-149, with no guard around the sequence.
`DownloadsListNotifier.add` inserts every supplied task and appends it to state
at `downloads_provider.dart` lines 224-229 without deduplicating the source or
active request.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/widgets/quality_picker_sheet.dart`;
`video_downloader_app/lib/features/downloads/providers/downloads_provider.dart`;
`video_downloader_app/lib/services/download_dao.dart`

DEPENDENCIES: Entitlement acquisition; copyright dialog; notification dialog;
timestamp task IDs; DAO uniqueness; queue concurrency and bandwidth/storage
STATUS: VERIFIED_FIXED

RESOLUTION:
- Task ID Generator: Introduced centralized `TaskIdGenerator` (`lib/services/task_id_generator.dart`) combining microsecond epoch timestamps with a process-scoped monotonic integer counter (`_counter++`), with `generateId()` and `generateBatchIds(count)`. Both QualityPickerSheet and batch download pipelines (`browser_screen.dart`, `browser_tabs.dart`) use this unified collision-resistant scheme.
- SQLite Conflict Policy: Updated `DownloadDao.insert` in `download_dao.dart` to use `ConflictAlgorithm.abort` instead of `ConflictAlgorithm.replace`, rejecting primary key collisions and preventing destructive database overwrites.
- In-memory Task Identity Invariant: Updated `DownloadsListNotifier.add` in `downloads_provider.dart` to check `if (state.any((t) => t.id == task.id)) throw StateError(...)`, preserving existing in-memory state and tasks unchanged.
- Batch Download Async Ownership: Updated `BatchDownloadSheet.onDownload` signature to `Future<void> Function(List<MediaItem>)`. In `_downloadSelected`, awaited `widget.onDownload(selected)` before `Navigator.pop()`, retaining `_isSubmitting` and disabling the button while downstream queue and consent operations are pending. Updated caller `_queueBatchDownloads` in `browser_tabs.dart` and `browser_screen.dart` to return a `Future` and rethrow errors so sheet stays open for retry on failure.
- Play Lifetime & Callback-Level Re-entry Fix:
  - Root Cause: `_playDirectly` previously ran synchronously, setting `_isPlaying = true`, invoking `Navigator.pop` and unawaited `Navigator.push`, and immediately resetting `_isPlaying = false` in a synchronous `finally`. The guard was released before the Play operation actually reached its downstream completion boundary, allowing rapid concurrent callbacks to initiate duplicate navigations.
  - Fix: Made `_playDirectly` return `Future<void>` and await the downstream operation (`await widget.onPlay!(context, fmt)` when injected, or `await navigator.push(...)` in production) before clearing `_isPlaying` in `finally`. Made `QualityPickerSheetState` public and added `@visibleForTesting bool get isPlayingForTesting` and `@visibleForTesting Future<void> playDirectlyForTesting(ExtractFormat fmt)` to directly assert and test method/pipeline-level re-entry independently of route hit-testing. Added `@visibleForTesting final Future<void> Function(BuildContext context, ExtractFormat format)? onPlay` seam to `QualityPickerSheet` for controllable downstream completion.

VERIFICATION_EVIDENCE:
- `test/features/downloads/quality_picker_pbux_010_011_test.dart` (10/10 PASSED):
  1. `PBUX-010: Play operation maintains in-flight state and rejects direct callback re-entry until downstream completes` PASSED (verifies: Play initiated with controllable pending Future; second direct invocation of `playDirectlyForTesting` while pending is rejected; downstream operation called exactly once; completing Future releases `_isPlaying`; subsequent direct Play invocation succeeds and calls downstream operation a second time; no reliance on route hit-testing or sleep timers)
  2. `PBUX-010: rapid repeated taps on Play trigger only one player navigation` PASSED
  3. `PBUX-010: rapid repeated taps on Download create only one task and disable button while in-flight` PASSED
  4. `PBUX-010: BatchDownloadSheet retains in-flight submitting state until downstream async work completes` PASSED
  5. `PBUX-010: Task identity invariant: duplicate task ID is rejected and original task survives unchanged` PASSED
  6. `PBUX-010: TaskIdGenerator generates unique, non-colliding IDs across rapid successive single and batch calls` PASSED
  7. `PBUX-011: delayed asynchronous copyright consent read is properly awaited without premature download start` PASSED
  8. `PBUX-011: consent read I/O failure surfaces error feedback with retry action and does not queue download` PASSED
  9. `PBUX-011: missing or malformed stored consent prompts user for copyright consent dialog` PASSED
  10. `PBUX-011: optional notification preference write failure does not block download` PASSED
- `test/batch_download_sheet_test.dart`: 7/7 tests PASSED
- `test/feature_gate_test.dart`: 11/11 tests PASSED
- `test/features/downloads/quality_picker_sheet_localization_test.dart`: 4/4 tests PASSED
- `flutter analyze` on touched files: 0 issues
- `git diff --check`: clean

CORRECTIVE_REVIEW_RESULT: VERIFIED_FIXED

CORRECTIVE_REVIEW_EVIDENCE:
- `_playDirectly` sets `_isPlaying` before invoking either downstream path and rejects any second direct invocation while that state is true. It awaits the injected `onPlay` Future in the deterministic test path and the real `Navigator.push` Future in production, releasing the guard in `finally` only when the downstream operation completes or throws.
- Production dismisses the picker before pushing the player. Awaiting `Navigator.push` therefore retains the guard for the player-session lifetime without blocking an interactive picker; normal player pop/cancel completes the Future, while navigation errors also execute `finally`. If the picker has already been disposed, no stale interactive state remains to reset.
- The `onPlay`, `isPlayingForTesting`, and `playDirectlyForTesting` seam delegates to the same `_playDirectly` pipeline. Repository search confirms `onPlay` is supplied only by the focused test, so production continues through the normal player-route construction path.
- The callback-level regression uses a controllable `Completer`, directly invokes `playDirectlyForTesting` during the first pending operation, proves the downstream callback remains at one call, then completes the Future and proves a subsequent operation is accepted. It does not depend on route overlays, hit testing, widget disposal, sleeps, or arbitrary delayed pumps.
- Static inspection found no Play-change regression to centralized task IDs, abort-on-collision DAO insertion, notifier collision rejection, Download re-entry protection, batch async ownership, or format-aware entitlement behavior.
- Fresh focused verification: `flutter test test/features/downloads/quality_picker_pbux_010_011_test.dart` passed 10/10; targeted `dart analyze lib/features/downloads/widgets/quality_picker_sheet.dart test/features/downloads/quality_picker_pbux_010_011_test.dart` reported no issues; focused `git diff --check` was clean.



ID: PBUX-011

SEVERITY: P1

TYPE: MISSING_ERROR_RECOVERY / INCORRECT_FAILURE_STATE

FLOW: Detected-media quality selection and download start / Batch media download

ENTRY_POINT: Download -> copyright-consent storage failure, or notification
permission denial/SDK failure followed by notification-preference write failure;
Batch Download selected -> the same consent/notification preparation

EXPECTED: Required consent persistence failure is explained with retry. Optional
notification permission or notification-setting failure never blocks the
download; the queue action either continues without alerts or reports a clear,
recoverable queue failure.

ACTUAL: `_startDownload()` awaits copyright and notification preparation outside
its only `try/catch`. Copyright-state reads/writes can throw with no feedback.
Notification SDK failures are converted to `false`, but `prepareForDownload()`
then awaits `persistentNotificationEnabledProvider.toggle(false)`; that notifier
mutates memory before an unhandled file write. If the preference write throws,
the exception escapes and the download is never queued even though notifications
are optional. No pending/error state is shown and the sheet remains actionable
for another blind retry.
Batch uses the same unguarded preparation after dismissing its selection sheet,
so failure also discards the selected batch before any items are queued.

EVIDENCE: The guarded `try/catch` in `quality_picker_sheet.dart` begins only at
task insertion (lines 111-149), after copyright and notification awaits at lines
91-101. `legal_compliance_service.dart` lines 190-237 directly await copyright
file reads/writes. `download_notification_permission_prompt.dart` lines 48-61
await preference disable after any declined/failed permission request.
`app_settings_provider.dart` lines 71-74 set state then await the settings-file
write without absorbing failure. Existing permission tests replace that
notifier with an in-memory toggle that cannot fail, so they do not cover this
path.
`browser_tabs.dart` lines 2716-2723 awaits both preparation calls without a
catch; `batch_download_sheet.dart` lines 64-76 dismisses before invoking it.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/widgets/quality_picker_sheet.dart`;
`video_downloader_app/lib/features/browser/browser_tabs.dart`;
`video_downloader_app/lib/widgets/batch_download_sheet.dart`;
`video_downloader_app/lib/services/legal_compliance_service.dart`;
`video_downloader_app/lib/widgets/download_notification_permission_prompt.dart`;
`video_downloader_app/lib/features/settings/providers/app_settings_provider.dart`;
`video_downloader_app/lib/services/settings_service.dart`;
`video_downloader_app/test/widgets/download_notification_permission_prompt_test.dart`

DEPENDENCIES: Application-documents storage; copyright-consent marker;
STATUS: VERIFIED_FIXED

RESOLUTION:
- Non-blocking Asynchronous File I/O: Replaced `existsSync()` and `readAsStringSync()` in `SettingsService.isCopyrightAccepted` (`lib/services/settings_service.dart`) with non-blocking awaited `readAsString()`, preventing UI isolate thread freezing during file read operations.
- Eliminated TOCTOU: Removed check-then-read sequence (`existsSync()` followed by `readAsStringSync()`). Read directly via `file.readAsString()` and handle `PathNotFoundException` and `FileSystemException` (errno 2) by returning `false` (prompting consent), while genuine I/O errors rethrow to be caught by the caller.
- Non-blocking Test Overrides: Added `@visibleForTesting static Future<String> Function(String filename)? testReadOverride` and `testWriteOverride` to `SettingsService` for direct non-blocking test mocking.
- Error Handling and Retry: Maintained caller-level error catching in `QualityPickerSheet._startDownload` and `BrowserTabs._queueBatchDownloads` presenting localized `operationFailed` SnackBar with `pasteRetryAction` on storage/IO failures while resetting submitting flags.
- Optional Notification Safety: Maintained error absorption in `DownloadNotificationPermissionPrompt.prepareForDownload` so notification preference persistence failure never blocks downloading.

VERIFICATION_EVIDENCE:
- `test/features/downloads/quality_picker_pbux_010_011_test.dart`:
  1. `PBUX-011: delayed asynchronous copyright consent read is properly awaited without premature download start` PASSED
  2. `PBUX-011: consent read I/O failure surfaces error feedback with retry action and does not queue download` PASSED
  3. `PBUX-011: missing or malformed stored consent prompts user for copyright consent dialog` PASSED
  4. `PBUX-011: optional notification preference write failure does not block download` PASSED
- `test/widgets/download_notification_permission_prompt_test.dart`: 4/4 tests PASSED
- `test/features/downloads/quality_picker_sheet_localization_test.dart`: 4/4 tests PASSED
- `flutter analyze` on touched files: 0 issues
- `git diff --check`: clean

CORRECTIVE_REVIEW_RESULT: VERIFIED_FIXED

CORRECTIVE_REVIEW_EVIDENCE:
- `SettingsService.isCopyrightAccepted` now performs one awaited `readAsString` without a preceding existence check. Missing-file cases return `false`; other I/O failures propagate to the existing caller-level error and Retry surface. Consent writes remain awaited and propagate through the same boundary.
- Quality Picker and batch paths keep required consent failures visible and recoverable, while `DownloadNotificationPermissionPrompt.prepareForDownload` absorbs only optional notification preparation/persistence failures and allows a legitimate queue action to continue.
- Fresh focused verification passed: `quality_picker_pbux_010_011_test.dart` 9/9, including delayed consent read and read-failure recovery; `download_notification_permission_prompt_test.dart` 4/4; `feature_gate_test.dart` 11/11; `quality_picker_sheet_localization_test.dart` 4/4. Targeted `dart analyze` reported no issues.
- Static inspection confirms PBUX-008 remains intact: URL-derived hints stay non-authoritative, unknown/unprobed video formats fail closed, authoritative Free formats remain usable, and both initial access and task-scoped rewarded reservation use the format-aware entitlement path.



\## Flow PBUX-FLOW-005 — Active download lifecycle



STATUS: AUDITED



Journey traced: persisted queued task -> Wi-Fi policy and concurrency start ->
progress and persistent notification -> pause/resume/cancel -> network loss and
recovery -> failure/retry -> process relaunch recovery -> video/audio completion
and publication -> completion notification actions. Partial-file retention,
queue/DAO consistency, filter routing and equivalent completion actions were
included. Existing runtime/device verification rows were treated as separate
evidence and were not reclassified as unfinished migration work.



ID: PBUX-012

SEVERITY: P1

TYPE: MISSING_DESTRUCTIVE_CONFIRMATION / ORPHANED_PARTIAL_DATA /
PERSISTENCE_FAILURE

FLOW: Active download lifecycle

ENTRY_POINT: Downloads -> swipe any active/paused/failed task, Paused -> Cancel,
or Failed -> Delete

EXPECTED: Cancelling or deleting an incomplete task clearly states that the
task and its resumable staged bytes will be discarded, requires confirmation,
and removes the task only after record/file cleanup succeeds. A persistence
failure keeps a recoverable task visible and reports the failure.

ACTUAL: Swipe, Cancel and Delete call `remove()` immediately with no
confirmation. `remove()` cancels the engine, removes the task from memory, and
fires the DAO deletion without awaiting it. User cancellation deliberately
preserves `.download`/`.part*` staging files for resume, but deleting the only
task record does not remove those files. The user therefore loses the resume
path while partial bytes remain orphaned; if the DAO deletion fails, the task
also disappears for the current session and returns after relaunch with no
error feedback.

EVIDENCE: `download_item.dart` lines 270-297 wire Dismissible directly to
`remove`, and lines 475-515 wire paused Cancel and failed Delete to the same
method without `confirmDismiss` or a dialog. `downloads_provider.dart` lines
594-605 removes in-memory state before an unawaited DAO delete. The engine
returns from user cancellation without `_cleanupDownloadFiles` at
`download_engine.dart` lines 141-152; staged files use `.download` at lines
221-226 and `_cleanupDownloadFiles` is the only code that removes that file and
multi-part staging files at lines 550-565.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/download_item.dart`;
`video_downloader_app/lib/features/downloads/providers/downloads_provider.dart`;
`video_downloader_app/lib/features/downloads/services/download_engine.dart`;
`video_downloader_app/lib/services/download_dao.dart`

DEPENDENCIES: Resumable single/multi-part staging; task-record persistence;
Dismissible semantics; retry/relaunch recovery; device storage cleanup.

STATUS: OPEN



ID: PBUX-013

SEVERITY: P1

TYPE: INCORRECT_STATE_PROPAGATION / MISSING_ERROR_RECOVERY

FLOW: Active download lifecycle

ENTRY_POINT: Downloads -> Pause/Resume, Pause All, or Resume All while the task
record write fails

EXPECTED: Pause and resume change the visible task state only when persistence
succeeds, or roll back and show actionable failure feedback. Bulk operations
continue independent tasks and report partial failure accurately.

ACTUAL: Pause, resume, Pause All and Resume All mutate live task status before
awaiting DAO persistence. Their UI callbacks do not await or handle the returned
Future. A failed pause leaves the engine cancelled and the task visibly paused
while its stored state remains running; a failed resume leaves it visibly queued
but never calls `_processQueue`; and a bulk write failure aborts the remaining
loop. No path restores the prior status or tells the user which tasks actually
changed, so navigation/relaunch can expose different states.

EVIDENCE: `downloads_provider.dart` lines 568-632 cancels/mutates before each
await and has no rollback or per-task failure handling. The Downloads quick
action invokes `pauseAll()`/`resumeAll()` without awaiting at
`downloads_screen.dart` lines 240-253, and individual card callbacks likewise
discard pause/resume Futures in `download_item.dart`. Startup converts stored
running/starting/converting records to queued at `downloads_provider.dart`
lines 195-217, making a failed pause write resume after relaunch despite the
paused UI seen before exit.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/providers/downloads_provider.dart`;
`video_downloader_app/lib/features/downloads/downloads_screen.dart`;
`video_downloader_app/lib/features/downloads/download_item.dart`;
`video_downloader_app/lib/services/download_dao.dart`

DEPENDENCIES: Engine cancellation; SQLite task state; queue scheduler; bulk
operation feedback; process-relaunch recovery.

STATUS: OPEN



ID: PBUX-014

SEVERITY: P1

TYPE: ACTION_PERFORMS_WRONG_OPERATION / INCONSISTENT_EQUIVALENT_ENTRY_POINTS

FLOW: Active download lifecycle

ENTRY_POINT: Downloads quick action -> Resume All when no task is currently
running/starting/queued and at least one failed task exists

EXPECTED: Resume All resumes paused tasks. Failed tasks remain failed until the
user explicitly chooses Retry, matching the individual Failed -> Retry action
and the separate Settings -> Retry failed downloads capability.

ACTUAL: The quick action is labelled Resume All, but `resumeAll()` changes both
paused and failed tasks to queued and clears every affected error. Tapping it to
resume paused work therefore also retries all failed downloads without telling
the user, and a failed-only queue presents Resume All as the route to retry.

EVIDENCE: `downloads_screen.dart` lines 130-137 and 240-253 choose only between
Pause All and Resume All and call `resumeAll()`. `downloads_provider.dart` lines
623-632 explicitly includes both paused and failed states. Individual failed
cards label the operation Retry at `download_item.dart` lines 493-515, while
Settings exposes a separately labelled and result-reporting `retryAllFailed()`
flow at `settings_screen.dart` lines 223-244 and 655.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/downloads_screen.dart`;
`video_downloader_app/lib/features/downloads/download_item.dart`;
`video_downloader_app/lib/features/downloads/providers/downloads_provider.dart`;
`video_downloader_app/lib/features/settings/settings_screen.dart`

DEPENDENCIES: Paused and failed task classification; bulk queue operations;
localized action copy; network/storage retry side effects.

STATUS: FIXED

CORRECTIVE_SCOPE: `downloads_provider.dart` `resumeAll()` — removed
`|| s == DownloadStatus.failed` from the loop predicate (line 632). The
method now only transitions `paused → queued`; failed tasks require an
explicit Retry action (individual card or Settings → Retry failed downloads).

VERIFICATION: `test/features/downloads/providers/pbux_014_resume_all_test.dart`
3/3 tests pass. `flutter analyze lib/.../downloads_provider.dart`: no issues.



ID: PBUX-015

SEVERITY: P2

TYPE: INCORRECT_PROGRESS_STATE / MATERIALLY_DEGRADED_NOTIFICATION

FLOW: Active download lifecycle

ENTRY_POINT: Enable download notifications -> start one or more downloads ->
view the persistent Android notification

EXPECTED: The persistent notification identifies active files and exposes
truthful progress or processing state so background users can understand what
is happening.

ACTUAL: The provider discards every task title and progress value. Each ordinary
active task is rendered as the literal ` (%)`, while converting tasks are the
titleless literal ` (Đang xử lý)`. The notification service joins those strings
after `Đang tải:`, so its central progress content consists of meaningless
placeholders even though the live task data is available.

EVIDENCE: `_updateNotification()` maps active tasks only to ` (%)` or
` (Đang xử lý)` at `downloads_provider.dart` lines 231-257.
`notification_service.dart` lines 95-111 joins those strings directly into the
persistent notification body.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/providers/downloads_provider.dart`;
`video_downloader_app/lib/services/notification_service.dart`

DEPENDENCIES: Persistent-notification preference; Android notification
delivery; task title, progress and conversion state.

STATUS: OPEN



ID: PBUX-016

SEVERITY: P1

TYPE: INCORRECT_COMPLETION_STATE / DATA_INTEGRITY /
STALE_RELAUNCH_RECOVERY

FLOW: Active download lifecycle

ENTRY_POINT: Download reaches file publication or MP3 conversion completion
while the final completed-record DAO update fails

EXPECTED: Completion is surfaced only after the final path and completed state
are durably stored. Persistence failure keeps the task recoverable, reports a
failure, and never causes a published output to be queued for download again.

ACTUAL: After publishing the file, the provider sets in-memory status to
completed and emits completion notifications before awaiting the final DAO
update. MainShell observes that status synchronously and offers completion
actions. If the DAO write then throws, the completion handler has no catch: the
library revision and queue continuation are skipped, while storage retains the
prior running or converting state. On relaunch, `_loadFromDb()` converts that
record to queued and starts the resumable engine again, despite an already
published output having been announced as complete.

EVIDENCE: `downloads_provider.dart` lines 477-505 publishes the file, changes
status and emits notification before the awaited completed update; lines
506-512 perform library refresh and queue continuation only afterward.
`main_shell.dart` lines 193-214 reacts immediately to the ValueNotifier
completed transition. The engine callback invokes `_handleDownloadCompletion`
without awaiting it at `downloads_provider.dart` lines 411-413. Startup requeues
stored running/starting/converting records at lines 195-217.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/providers/downloads_provider.dart`;
`video_downloader_app/lib/main_shell.dart`;
`video_downloader_app/lib/services/download_dao.dart`;
`video_downloader_app/lib/services/download_file_store.dart`

DEPENDENCIES: MediaStore/custom-directory publication; audio conversion;
SQLite durability; MainShell completion listener; library revision refresh;
startup requeue and resumable staging.

STATUS: REOPEN

ROOT_CAUSE (original): `_handleDownloadCompletion` set `task.status.value = completed`
and emitted the notification BEFORE the `await _dao.update('completed')` write,
so MainShell could surface Play/Share before the record was durable. On DAO
failure there was no catch, leaving the stored status as running/converting.

REOPEN_DEFECTS (corrected in this pass):
1. `_failCompletedFile()` also had no try/catch around its DAO write, so a
   double storage failure (both 'completed' and 'failed' writes fail) propagated
   an unhandled exception and left in-memory state inconsistent.
2. The original fix comment claimed "retry is DAO-only re-persist" — incorrect.
   `resume()` unconditionally sets status to queued and starts the download
   engine, re-downloading the already-published file.

CORRECTIVE_SCOPE:
1. `_handleDownloadCompletion()`: DAO write moved before in-memory status (unchanged
   from prior pass).
2. `_failCompletedFile()`: wrapped DAO write in try/catch. On double failure the
   in-memory task stays failed; relaunch recovery is handled by _loadFromDb.
3. `resume()`: before setting queued, checks whether `task.filePath` points to an
   existing file with a non-staging extension (not `.download`, `.source`,
   `.part<N>`). If so, performs DAO-only completed-retry and sets in-memory
   completed without touching the engine or re-downloading.
4. `_isPublishedPath()`: static helper distinguishing final paths from staging paths.
5. `_loadFromDb()` requeue loop: before converting running/starting/converting to
   queued, checks if `task.filePath` is a published path that exists on disk. If
   so, writes 'completed' to DAO instead — preventing re-download of an
   already-published file on process relaunch after double DAO failure.

VERIFICATION:
- `test/features/downloads/providers/pbux_016_completion_ordering_test.dart`:
  8/8 tests pass (original 5 + double-failure no-throw + resume DAO-only retry +
  staging-path false-positive guard).
- PBUX-014 regression: 3/3 tests in `pbux_014_resume_all_test.dart` pass.
- `flutter analyze lib/.../downloads_provider.dart`: no issues.
- `git diff --check`: pre-existing LF→CRLF warnings only.

SECOND_CORRECTIVE_REVIEW_RESULT: REOPEN

REMAINING_DEFECT:
- Relaunch recovery cannot reliably reconstruct a completed Android publication after both DAO writes fail. Before publication, the database contains the app-private `.pending` target path. Android MediaStore publication copies to a different public path and deletes that source. If neither the `completed` nor fallback `failed` update persists, relaunch still reads the deleted old path, fails the existence check, and requeues the already-published download.
- `_isPublishedPath` treats every existing path not ending in `.download`, `.source`, or `.part<N>` as published. Production stores the final-extension target (for example `.pending/video.mp4`) in `task.filePath` when the engine starts; `.download`, `.merging`, and `.part<N>` are sibling implementation artifacts, not the recorded task path. Extension plus existence is therefore not authoritative publication evidence and can falsely complete an active/failed task whose intended target already exists.
- `retryAllFailed` remains unchanged and converts every failed task to `queued`. A post-publication persistence failure recovered through bulk Retry still starts the download engine again, bypassing the new single-task `resume` branch.

CONCRETE_EVIDENCE:
- `DownloadFileStore.destinationFor` records an app-private target with its normal media extension, and `_startNativeDownload` persists that path at `starting`; the engine alone uses `$savePath.download`, `$savePath.merging`, and `$savePath.part<N>` siblings.
- Android `MainActivity.publishMedia` copies the completed source to a unique public MediaStore/legacy destination, deletes the source, and returns the new path. That returned path exists only in memory until the final DAO update succeeds.
- `_loadFromDb` checks the stale persisted path with `_isPublishedPath` and `existsSync`; on a miss it writes `queued`. Its completed-recovery write failure also explicitly falls back to `queued`, contradicting the requirement that an already-published output never be queued again.
- `DownloadsListNotifier.retryAllFailed` has no published-recovery branch and persists `queued` for every failed task.
- The new staging false-positive test supplies `.download` as `task.filePath`, which is not the production video task path stored by `_startNativeDownload`; no test exercises Android path replacement/deletion, `_loadFromDb` after double failure, an existing normal-extension target before completion, or bulk Retry.
- Fresh focused test run passed 8/8, demonstrating the implemented branches but not the production recovery boundary above. Targeted analysis still reports two warnings in the focused test (unused import and unused notification-count variable).

AFFECTED_BEHAVIOR: Android relaunch after persistent completion-state failure can redownload an already-published item; unrelated or incomplete normal-extension files can be surfaced as completed; bulk Retry can re-run the engine for a published output.

MINIMUM_CORRECTIVE_SCOPE:
- Replace filename-extension inference with an explicit durable publication lifecycle/provenance state. Persist a non-requeueable `publishing`/`published_pending_commit` state before irreversible publication and retain enough stable identity to reconcile the public result after restart; do not expose completion until the final path/status is durable.
- Ensure startup never converts that explicit post-download publication state to ordinary queued download work, including when recovery persistence remains unavailable.
- Route both single and bulk Retry for explicit post-publication persistence failures through completion-record repair only; ordinary failed/staging tasks must retain normal resume behavior.
- Add focused Android-equivalent tests covering source-path replacement/deletion, restart after both DAO writes fail, persistent failure during startup reconciliation, normal-extension false positives, and bulk Retry without engine restart.





ID: PBUX-017

SEVERITY: P2

TYPE: INCONSISTENT_EQUIVALENT_ENTRY_POINTS / MISSING_FILE_RECOVERY

FLOW: Active download lifecycle / Files library journey

ENTRY_POINT: MainShell download-completed notice -> Play or Share, or Files ->
file row/action sheet -> Play or Share, after the output becomes null, stale,
moved or externally deleted

EXPECTED: Every Play and Share entry point resolves the canonical output,
verifies that it exists, and explains a missing-file state, consistent with
Play/Share on the completed Downloads card.

ACTUAL: The completion notice dismisses itself, clears the completion queue and
routes directly from a non-null `task.filePath`; Play opens Player and Share
invokes the share service without checking that the file exists or trying the
file-store fallback. A null path silently does nothing. Files likewise routes a
cached `File.path` directly to Player/share without a last existence check. The
equivalent completed-card actions resolve `fileFor()`, verify existence, and
show localized missing-file feedback.

EVIDENCE: `main_shell.dart` lines 522-553 checks only for non-null and supplies
the raw path to Player/share. `download_item.dart` lines 173-213 resolves the
canonical/fallback file, awaits `exists()`, and reports separate playback/share
missing-file states. The completion notice's Secure action also performs an
existence check at `main_shell.dart` lines 556-566, confirming the inconsistency
within the same notice. `files_screen.dart` lines 1106-1197 uses cached file
objects and routes their paths without checking existence; `file_actions.dart`
lines 71-120 does the same for action-sheet Play/Share.

AFFECTED_FILES: `video_downloader_app/lib/main_shell.dart`;
`video_downloader_app/lib/features/downloads/download_item.dart`;
`video_downloader_app/lib/features/downloads/files_screen.dart`;
`video_downloader_app/lib/features/downloads/file_actions.dart`;
`video_downloader_app/lib/services/download_file_store.dart`;
`video_downloader_app/lib/services/social_features_service.dart`;
`video_downloader_app/lib/features/player/player_screen.dart`

DEPENDENCIES: Final persisted path; external file deletion/move; Player file
opening; platform share sheet; completion queue dismissal.

STATUS: OPEN



ID: PBUX-018

SEVERITY: P2

TYPE: MEDIA_TYPE_ROUTING / INCORRECT_FILTER_STATE

FLOW: Active download lifecycle

ENTRY_POINT: Queue an audio-only download -> Downloads -> Audio or Video filter
before MP3 conversion completes

EXPECTED: An audio-only task appears under Audio for its entire queued,
downloading, converting, failed and completed lifecycle, and never appears under
Video merely because its temporary source file is not yet MP3.

ACTUAL: Downloads ignores the persisted `isAudioOnly` task field and decides
type only from `.mp3` in the URL or current file path. Audio-only destinations
are deliberately staged with a `.source` suffix, so these tasks appear under
Video and are hidden from Audio until successful conversion replaces the path
with MP3. A failed conversion remains misclassified.

EVIDENCE: `downloads_screen.dart` lines 116-123 derives `isAudio` only from URL
or `filePath` extension. `DownloadTask.isAudioOnly` is available at
`downloads_provider.dart` lines 101-138 and is persisted by `download_dao.dart`.
`download_file_store.dart` lines 174-193 names audio-only staging output
`<title>.source`; conversion assigns the resulting MP3 path only at
`downloads_provider.dart` lines 441-475.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/downloads_screen.dart`;
`video_downloader_app/lib/features/downloads/providers/downloads_provider.dart`;
`video_downloader_app/lib/services/download_file_store.dart`;
`video_downloader_app/lib/services/download_dao.dart`

DEPENDENCIES: Audio-only task metadata; staged source naming; MP3 conversion;
failed/converting state; Downloads filter visibility.

STATUS: OPEN



ID: PBUX-019

SEVERITY: P1

TYPE: BROKEN_WIFI_POLICY / START_CANCELLATION_RACE

FLOW: Active download lifecycle

ENTRY_POINT: Wi-Fi-only enabled -> queued task begins startup -> connectivity
changes away from Wi-Fi before the download engine registers its cancellation
token

EXPECTED: Losing Wi-Fi at any point before or during start prevents network
download work from continuing on mobile data. A starting task remains queued
until Wi-Fi returns.

ACTUAL: Queue processing marks the task starting and invokes the async starter
without awaiting it. The starter performs permission, destination, DAO and
foreground-service work before calling the engine. If Wi-Fi is lost in that
window, policy calls `engine.cancel(id)` and marks the task queued, but the
engine has no token yet, so cancel is a no-op. The still-running starter never
rechecks Wi-Fi or task status and proceeds to register a fresh token and start
the network download on the now-disallowed connection; its progress callbacks
then change the task back to running.

EVIDENCE: `_processQueue()` starts work unawaited at `downloads_provider.dart`
lines 259-284. `_applyWifiPolicy()` cancels starting tasks and marks them queued
at lines 300-318. `_startNativeDownload()` performs awaited work at lines
338-383 and calls the engine only at lines 385-430, with no policy/status
recheck. The engine creates its first task token inside `startDownload()` at
`download_engine.dart` lines 76-86, while `cancel()` only addresses an existing
map entry at lines 207-209.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/providers/downloads_provider.dart`;
`video_downloader_app/lib/features/downloads/services/download_engine.dart`

DEPENDENCIES: Connectivity callback timing; Wi-Fi-only setting; permission and
destination setup latency; engine cancellation-token registration; mobile-data
usage.

STATUS: OPEN



\## Flow PBUX-FLOW-006 — Files library journey



STATUS: AUDITED



Journey traced: download-completion revision -> default video/audio or custom
directory discovery -> loading/error/empty/populated and All/Video/Audio filter
states -> direct playback and action sheet -> share, rename, delete and audio
extraction -> Vault gating/setup/authentication/encryption -> refresh and
dependent Downloads-record state. The Device Media shortcut was traced through
permission, loading, pagination and tile selection. Existing PBUX-003 covers
nested named-route reachability, PBUX-009 covers provisional subscription-state
gating, and PBUX-017 was extended with Files missing-file evidence instead of
creating duplicate findings.



ID: PBUX-020

SEVERITY: P0

TYPE: SILENT_DESTINATION_COLLISION / IRREVERSIBLE_DATA_LOSS

FLOW: Files library journey / Secure Vault protected-file management

ENTRY_POINT: Files -> Rename to another existing filename in the same folder;
Files -> Move to Vault when an encrypted file with the same filename exists; or
Vault -> Restore to Library when the restore directory already contains that
filename

EXPECTED: A destination collision never destroys an existing public or Vault
file silently. The operation either rejects the duplicate, creates a unique
name, or requests explicit overwrite confirmation that identifies the file
which will be replaced.

ACTUAL: Rename constructs the requested destination and calls `renameSync`
without checking whether it exists; Dart's file contract removes an existing
file or link at the destination before renaming. Vault move derives a fixed
`<filename>.enc` destination and explicitly deletes any existing encrypted file
before renaming the new staging file. Neither confirmation discloses or asks
about replacement. Vault restore likewise deletes an existing plaintext
destination before installing the restored file and has no confirmation at all.
A routine naming collision therefore irreversibly destroys a different
downloaded, public or protected file.

EVIDENCE: `files_screen.dart` lines 619-657 accepts any non-empty name and calls
`file.renameSync(newPath)` with no collision branch. The bundled Dart SDK
`lib/io/file.dart` lines 281-311 documents that `renameSync` removes an existing
file/link at `newPath` first. `vault_service.dart` lines 443-471 creates the
fixed encrypted destination and unconditionally deletes it when present. The
Vault confirmation at `files_screen.dart` lines 1286-1331 describes moving and
public-copy removal but receives no filename/collision state.
`vault_service.dart` lines 502-540 derives the fixed restore destination and
explicitly deletes it at line 534; `vault_screen.dart` lines 160-181 invokes
restore directly from the menu without a collision check or confirmation.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/files_screen.dart`;
`video_downloader_app/lib/services/vault_service.dart`

DEPENDENCIES: Dart file rename semantics; custom/default download directory;
Vault filename derivation; encrypted-file storage; destructive confirmation
copy; restore destination; collision policy.

STATUS: VERIFIED_FIXED

IMPLEMENTATION_EVIDENCE:
- Added `services/atomic_file_publisher.dart` with native no-replace publication:
  `MoveFileExW` without `MOVEFILE_REPLACE_EXISTING` on Windows,
  `renameat2(RENAME_NOREPLACE)` on Linux/Android,
  `renamex_np(RENAME_EXCL)` on Apple platforms, and a safe POSIX hard-link/unlink
  fallback when an exclusive rename entry point is unavailable. A failed native
  operation is retryable only when the destination actually exists; other
  filesystem failures surface without a clobber-prone fallback.
- `VaultService.installFileNoClobber` and `renameNoClobber` now publish the
  already-complete source in one OS operation. The final path has no reservation,
  token, partial-copy phase, check/reopen window, or replacement rename. A
  competing path advances install to the next numbered slot or makes explicit
  rename fail while preserving both files.
- Vault move/restore continue through the no-clobber installer; explicit
  `overwrite: true` remains a separate deliberate path. Files rename continues
  through `renameNoClobber`, and collision confirmation remains user-visible.
- `restoreToLibrary` now tracks and removes its destination-side decrypted
  staging file in `finally`, while preserving the encrypted Vault file when
  publication fails.
- Added direct `ffi` dependency for the native bindings and updated the focused
  interleaving hooks/tests to run immediately before atomic publication.

VERIFICATION_EVIDENCE:
- TDD RED: the two new no-placeholder tests both failed against the token
  implementation with `Expected: false`, `Actual: true`, proving that install
  and rename exposed a mutable final path before commit.
- TDD RED: the new restore failure test found a residual plaintext
  `.vault_restore_*` file while the protected Vault source remained intact.
- GREEN: `flutter test test/services/destination_collision_pbux_020_test.dart`
  passed 17/17 focused collision, interleaving, cleanup, move, restore,
  deliberate-overwrite and confirmation cases.
- REGRESSION: the combined PBUX-020/PBUX-041 command passed 38/38 tests.
- STATIC: targeted `dart analyze` covering the publisher, Vault service and both
  focused test files reported `No issues found!`; `git diff --check` reported no
  whitespace errors.

FOCUSED_CORRECTIVE_REVIEW — 2026-09-04 (latest): VERIFIED_FIXED

REVIEW_EVIDENCE: Static inspection confirms that the final-path token protocol
and `_streamCopySync` publication path were removed. `installFileNoClobber` and
`renameNoClobber` now delegate their single commit point to
`publishFileNoReplace`; collision handling never deletes or opens the competing
destination. Complete source bytes are moved/published atomically, so a copy
failure cannot expose a partial final path. Directly dependent Vault move,
restore and Files rename paths retain the deliberate overwrite distinction. The
new deterministic tests cover a competitor claiming the final path immediately
before publication, zero-byte competitors, absence of pre-publication
placeholders, source preservation, and plaintext staging cleanup on failure.



ID: PBUX-021

SEVERITY: P1

TYPE: INCORRECT_LOADING_EMPTY_ERROR_STATE / MISSING_RECOVERY

FLOW: Files library journey

ENTRY_POINT: Open or refresh Files when a configured directory is unavailable,
permission is revoked, listing/stat/thumbnail generation fails, or open Device
Media when its asset query fails

EXPECTED: A library access failure is distinguished from a genuinely empty
library, explains the problem, and offers a retry or relevant settings/location
recovery. Loading always terminates.

ACTUAL: Main Files catches every directory/list/stat/thumbnail exception,
replaces its data with an empty list, and shows the ordinary `No downloaded
files yet` state. A revoked custom-directory path is especially reachable
because `directories()` does not use the fallback implemented by `directory()`.
Device Media has no error handling around asset-path or page loading, so an
exception escapes after `_isLoading` is set true and can leave the screen on an
indefinite spinner. Neither surface retains or presents the cause.

EVIDENCE: `_loadFiles()` performs all directory, synchronous list/stat and
thumbnail work inside one catch that clears data at `files_screen.dart` lines
139-181; the UI maps any resulting empty list to `filesEmpty` at lines 983-1105.
`download_file_store.dart` lines 70-96 catches an invalid custom directory only
for single-directory resolution, while `directories()` directly ensures it.
`device_media_screen.dart` lines 48-71 sets loading then awaits both PhotoManager
queries without `try/catch` or `finally`; lines 87-105 has no error state.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/files_screen.dart`;
`video_downloader_app/lib/features/downloads/device_media_screen.dart`;
`video_downloader_app/lib/services/download_file_store.dart`;
`video_downloader_app/lib/services/thumbnail_service.dart`

DEPENDENCIES: Custom directory persistence and access; Android public
directories; synchronous file metadata; thumbnail generation; PhotoManager
platform queries; error/retry UI.

STATUS: OPEN



ID: PBUX-022

SEVERITY: P1

TYPE: BROKEN_PERMISSION_RECOVERY / UNNECESSARY_UX_DETOUR

FLOW: Files library journey

ENTRY_POINT: Files -> Device Media -> deny video-library permission, then grant
it from the settings page opened by the app and return

EXPECTED: Denial leaves the user in an explanatory state with explicit Retry
and Open Settings actions. Returning after granting permission rechecks access
and loads the library without requiring the screen to be closed and reopened.

ACTUAL: Any non-authorized result immediately calls `PhotoManager.openSetting()`
without a user-selected recovery action. The denied state contains only an icon
and message. The screen neither observes app lifecycle nor provides a retry
callback, so granting access in Settings and returning leaves `_hasPermission`
false and the library inaccessible until the user navigates away and reopens
Device Media.

EVIDENCE: `device_media_screen.dart` lines 27-45 opens settings automatically
on denial and stores false locally. Lines 81-105 render a message-only denied
state; `_DeviceMediaState` accepts no action at lines 194-236. The State does
not implement `WidgetsBindingObserver` or re-run the request on resume, and its
only call to `_requestPermissionAndLoad()` is from `initState` at lines 21-25.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/device_media_screen.dart`

DEPENDENCIES: PhotoManager authorization states; Android/iOS app settings;
application lifecycle; video-library permission copy and actions.

STATUS: OPEN



ID: PBUX-023

SEVERITY: P1

TYPE: WRONG_NAVIGATION_DESTINATION / ACTION_PERFORMS_WRONG_OPERATION /
MEDIA_ROUTING

FLOW: Files library journey / Paste Link preview and download handoff

ENTRY_POINT: Files -> Device Media -> tap a video tile labelled as a play action;
Paste Link -> Choose a video from this device; or share a local video into VidKit

EXPECTED: Selecting an existing device video opens it in Player, or presents
file actions explicitly intended for an already-local asset. The picker/share
entry must not offer a network download or network-first audio conversion for
an input that is already local; unavailable local input needs visible feedback.

ACTUAL: The tile obtains the local file and routes it to Paste & Download. That
screen wraps the path as a Quality Picker source; Download then inserts a new
network download task whose URL is the local filesystem path. The download
engine accepts HTTPS only, so the journey attempts to re-download an existing
file and ends in failure instead of playing it. Audio extraction selected from
that picker follows the same rejected download path before conversion. Paste
Link's own file-picker action and absolute-path share input use this identical
handler, so neither can complete the offered download/extraction. The picker
can even reserve a one-video pass for the doomed task. A missing local file
returns silently, leaving the user without any explanation or recovery state.

EVIDENCE: Device-media semantics use `filesActionPlayVideo`, but tile tap pushes
`/paste-download` with `file.path` at `device_media_screen.dart` lines 123-178.
`paste_and_download_screen.dart` lines 52-84 recognizes the path only by opening
Quality Picker. `quality_picker_sheet.dart` lines 91-127 inserts `fmt.url`
unchanged as a `DownloadTask`. `download_engine.dart` lines 76-94 sends it to
`NetworkDestinationPolicy`, whose allowed schemes are HTTPS only at
`network_destination_policy.dart` lines 15-25.
`paste_and_download_screen.dart` lines 75-90 sends the file-picker result through
the same `_processLocalFile()` method and returns without feedback when the
file is missing. `main_shell.dart` lines 127-159 forwards the first shared path
unchanged; the Paste screen recognizes absolute paths at lines 52-54.
`quality_picker_sheet.dart` lines 104-132 and 200-215 reserves any available
one-video pass and commits it once this task exists, without waiting for a
successful download or refunding the later HTTPS rejection.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/device_media_screen.dart`;
`video_downloader_app/lib/main_shell.dart`;
`video_downloader_app/lib/features/downloads/paste_and_download_screen.dart`;
`video_downloader_app/lib/features/downloads/widgets/quality_picker_sheet.dart`;
`video_downloader_app/lib/features/downloads/providers/downloads_provider.dart`;
`video_downloader_app/lib/features/downloads/services/download_engine.dart`;
`video_downloader_app/lib/core/security/network_destination_policy.dart`

DEPENDENCIES: PhotoManager and FilePicker local-file access; share-intent path;
Paste Link local-file handoff; Quality Picker; queue insertion and one-video
pass consumption; HTTPS destination policy; Player routing; missing-file feedback.

STATUS: OPEN



ID: PBUX-024

SEVERITY: P1

TYPE: HIDDEN_UNREACHABLE_CONTENT / MISSING_PAGINATION

FLOW: Files library journey

ENTRY_POINT: Files -> Device Media on a device containing more than 100 videos

EXPECTED: The device-video library can reach all authorized videos through
pagination, incremental loading or an explicit bounded/recent-only contract.

ACTUAL: Device Media fetches only page zero with a fixed size of 100 and exposes
no load-more, paging, search, album selection or recent-only explanation. Every
older authorized video beyond the first page is silently unreachable through
this production capability.

EVIDENCE: `device_media_screen.dart` lines 48-71 selects only `paths.first` and
calls `getAssetListPaged(page: 0, size: 100)`. The populated UI at lines 106-189
renders only `_videos` and has no scroll-end/page request or alternative content
navigation. PROJECT.md identifies this shortcut as the reachable device-video
library when justifying its retained video permission.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/device_media_screen.dart`

DEPENDENCIES: PhotoManager album ordering and pagination; device library size;
permission scope; grid loading state.

STATUS: OPEN



ID: PBUX-025

SEVERITY: P1

TYPE: INCORRECT_STATE_PROPAGATION / STALE_DEPENDENT_RECORD

FLOW: Files library journey / Playlist management journey / Secure Vault
protected-file management

ENTRY_POINT: Files -> Rename, Delete, or Move to Vault for a file represented by
a completed Downloads task or playlist entry, or Vault -> Restore that file;
then return to Downloads -> Play/Share/Secure, Files, or Playlists

EXPECTED: A file mutation updates or removes its dependent completed-task and
playlist records so every equivalent entry point reflects the new path or
truthful absence. Moving to Vault must not leave public-file actions or
playlist entries attached to a path that encryption removed, and Restore must
propagate its new public path and refresh the Files library.

ACTUAL: Rename and Delete mutate only the filesystem; Move to Vault encrypts and
deletes the public source; all three then reload only Files. None locates or
updates the corresponding DownloadTask/DAO record or persisted playlist path.
Downloads therefore continues to show the old task as completed with a stale
`filePath`, while Playlists retains a missing, struck-through entry. Later
actions target a file the user renamed, deleted or secured. Restore removes the
encrypted item and reloads only the Vault list; it neither refreshes the
underlying Files screen nor updates task/playlist paths to the restored file.

EVIDENCE: `files_screen.dart` lines 543-573, 619-705 calls only Vault/file
operations plus `_loadFiles()`. There is no downloads-provider or DAO mutation
and no playlist-provider mutation in those methods or `file_actions.dart`.
Completed-card actions derive their target from the recorded task through
`downloadFileStore.fileFor()` at `download_item.dart` lines 173-213. Playlists
persist raw paths in `playlist_provider.dart` lines 67-90 and render missing
paths as stale entries in `playlist_screen.dart` lines 212-283.
`VaultService.moveToVault()` deletes the public source at `vault_service.dart`
lines 449-473. `vault_screen.dart` lines 160-181 restores and calls only
`_loadVaultFiles()`. It has no Files revision, downloads-provider/DAO or
playlist-provider mutation; `files_screen.dart` lines 69-75 and 801-807 reloads
only at initialization or a download-library revision, which restore does not
increment.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/files_screen.dart`;
`video_downloader_app/lib/features/downloads/file_actions.dart`;
`video_downloader_app/lib/features/downloads/download_item.dart`;
`video_downloader_app/lib/features/downloads/providers/downloads_provider.dart`;
`video_downloader_app/lib/services/download_dao.dart`;
`video_downloader_app/lib/services/vault_service.dart`;
`video_downloader_app/lib/features/security/vault_screen.dart`;
`video_downloader_app/lib/features/player/providers/playlist_provider.dart`;
`video_downloader_app/lib/features/player/playlist_screen.dart`

DEPENDENCIES: Canonical completed `filePath`; Files refresh; Downloads history;
Player/share/Secure actions; Vault public-copy deletion; persistent task state;
playlist persistence and missing-file handling; restore destination and library
revision propagation.

STATUS: OPEN



ID: PBUX-026

SEVERITY: P1

TYPE: MEDIA_FILE_TYPE_ROUTING / ACTION_PERFORMS_WRONG_OPERATION

FLOW: Files library journey / Secure Vault protected-file management

ENTRY_POINT: Files -> options for an audio or unsupported/non-media file -> Play
video or Extract audio; or move an unsupported file to Vault -> Play securely

EXPECTED: Actions are constrained and labelled by actual file type: playable
audio uses an audio-appropriate Play action, video may expose audio extraction,
and unsupported files do not offer media operations that cannot complete.

ACTUAL: The action sheet receives no media-type information and always exposes
`Play video` and `Extract audio (M4A)` for every file. This includes arbitrary
files that the All filter intentionally lists and audio outputs already in M4A.
For an M4A input, `AudioExtractor.outputPathFor()` returns the exact input path,
so Android is asked to open the same file as both extractor source and muxer
destination. The user-visible extraction action therefore routes valid audio
into a self-targeting or unsupported operation rather than omitting it. Vault
then exposes Play securely and a video-thumbnail path for every encrypted item,
including unsupported files, with no media-type constraint before Player.

EVIDENCE: `files_screen.dart` lines 708-725 computes video/audio type, but
`file_actions.dart` lines 3-141 ignores it and unconditionally builds both
actions. `audio_extractor.dart` lines 11-18 replaces an existing extension with
`m4a`; lines 28-74 passes those paths to Android. `MainActivity.kt` lines
292-340 calls `MediaExtractor.setDataSource(inputPath)` and constructs
`MediaMuxer(outputPath)` with no same-path guard. `vault_screen.dart` lines
464-530 renders every encrypted file with `isAudio: false` and unconditionally
offers `_playFile`; lines 126-145 decrypts and routes it to Player without file
type validation.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/files_screen.dart`;
`video_downloader_app/lib/features/downloads/file_actions.dart`;
`video_downloader_app/lib/features/security/vault_screen.dart`;
`video_downloader_app/lib/services/audio_extractor.dart`;
`video_downloader_app/android/app/src/main/kotlin/com/example/video_downloader_app/MainActivity.kt`

DEPENDENCIES: File-extension classification; Player codec support; Android
MediaExtractor/MediaMuxer; extracted-audio naming; Vault encrypted filenames;
action-sheet and secure-play copy.

STATUS: OPEN



ID: PBUX-027

SEVERITY: P1

TYPE: VISUALLY_PRESENT_ACTION_UNWIRED / MISLEADING_SHARE_ROUTING

FLOW: Files library journey

ENTRY_POINT: Files -> file options -> Share -> Copy Link, WhatsApp, or Telegram

EXPECTED: Copy Link places the promised shareable value on the clipboard and
confirms success. App-specific actions route to the named installed app or
clearly fall back; failures remain visible and recoverable.

ACTUAL: Copy Link only closes the sheet and performs no clipboard operation.
WhatsApp and Telegram both close the sheet and invoke the same generic platform
file-share operation as Share; neither targets or verifies the named app. All
returned success/failure values are discarded, so a missing file or platform
share failure produces no feedback.

EVIDENCE: `social_features_service.dart` lines 248-284 wires Copy Link to an
empty comment and WhatsApp/Telegram to wrappers. Those wrappers at lines
157-173 call `shareVideo()` generically; `shareVideo()` returns false on failure
at lines 71-90, but the callbacks neither await nor inspect that result. Files
opens this sheet from `file_actions.dart` lines 114-120 and 196-203.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/file_actions.dart`;
`video_downloader_app/lib/services/social_features_service.dart`

DEPENDENCIES: Clipboard service; share_plus platform sheet; installed target
apps; missing-file validation; action result feedback.

STATUS: OPEN



ID: PBUX-028

SEVERITY: P2

TYPE: MISSING_ACTION_CONTINUATION / MISLEADING_UX_DETOUR

FLOW: Files library journey / Secure Vault access lifecycle

ENTRY_POINT: Files -> Vault shortcut, or file options -> Move to Vault, when no
Vault PIN exists -> successfully create a PIN

EXPECTED: After required Vault setup succeeds, the app continues the action the
user initiated: the Vault shortcut opens the authenticated Vault landing, while
Move to Vault resumes the selected-file move or explicitly offers a Continue
moving action for that file.

ACTUAL: Both entry points use the same general Vault access dialog. Successful
setup only marks local PIN state and shows a PIN-created snackbar. It neither
opens the Vault requested by the shortcut nor restores the
confirmation/authentication/move sequence or selected file. Shortcut users must
tap Vault again; move users must find the file again, reopen its action sheet
and invoke Move to Vault a second time.

EVIDENCE: The Vault shortcut calls `_openSecureVault()` directly at
`files_screen.dart` lines 877-882. `_moveToVault()` calls the same method and
returns at lines 487-504. The setup branch at lines 335-355 initializes the PIN
and reports success only; it has no Vault navigation or continuation result.
The actual move confirmation and operation begin later at lines 506-573, with
no continuation callback from setup.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/files_screen.dart`;
`video_downloader_app/lib/features/security/services/vault_access_controller.dart`;
`video_downloader_app/lib/services/vault_service.dart`

DEPENDENCIES: First-time Vault PIN setup; Vault shortcut navigation; selected
File lifetime; entitlement contract; move confirmation and operation
authentication.

STATUS: OPEN



ID: PBUX-029

SEVERITY: P2

TYPE: INCORRECT_FILTER_EMPTY_STATE

FLOW: Files library journey

ENTRY_POINT: Files contains one media type -> select the other Video or Audio
filter

EXPECTED: A zero-result filter explains that no files match the selected media
type and keeps the distinction from a genuinely empty download library.

ACTUAL: Any zero-result filter renders the same `No downloaded files yet`
message and Browser/Paste acquisition detour used when the entire library is
empty. Users with existing downloads are incorrectly told they have none, with
no selected-type context or direct All-filter recovery action.

EVIDENCE: `files_screen.dart` lines 801-813 computes `filteredFiles`, then lines
983-1105 branches solely on `filteredFiles.isEmpty` and always renders
`filesEmpty`. English localization defines that message as `No downloaded files
yet`; the state does not check whether `_files` itself is populated.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/files_screen.dart`;
`video_downloader_app/lib/l10n/app_en.arb`; generated localization files and the
other locale ARBs

DEPENDENCIES: All/Video/Audio filter selection; empty-state actions; localized
media-type copy.

STATUS: OPEN



\## Flow PBUX-FLOW-007 — Player playback journey



STATUS: AUDITED



Journey traced: completed Downloads card, Files row/action sheet, direct-stream
preview, Vault-decrypted file and playlist entry -> Player initialization ->
buffering/error/retry -> play/pause/seek/gesture/speed controls -> current-item
and previous/next playlist transitions -> PiP -> app background, Vault
concealment and Back/route disposal. Existing PBUX-003 and PBUX-017 remain the
records for nested named-route reachability and stale/missing direct-file
validation; the pre-existing real-codec/platform-gesture/PiP manual row was not
treated as unfinished migration work.



ID: PBUX-030

SEVERITY: P0

TYPE: MISSING_REQUIRED_ACTION / FUNDAMENTALLY_UNUSABLE_CAPABILITY

PROBLEM: Users could create playlists but no production surface called the
provider's add-file capability, leaving new playlists impossible to populate or
play.

RESOLUTION: Files now offers Add to playlist and create-and-add flows;
Playlist detail offers Add files from both the app bar and empty state; provider
state prevents duplicate paths and enables playback once populated.

VERIFICATION: Static review confirmed both Files and Playlist-detail production
entry points, immediate create-and-add behavior, localized copy, and Player
handoff. Targeted evidence remains in
`test/features/player/playlist_pbux_030_test.dart` and
`playlist_screen_ui_test.dart` (previously recorded 2/2 and 3/3). The fresh
combined P0 run stalled before output and was stopped.

AFFECTED: playlist provider/detail, Files actions and selection flow,
localization, and targeted playlist tests. PBUX-038 still depends on the restored
add-file capability but its separate destructive-action contract remains OPEN.

STATUS: VERIFIED_FIXED



ID: PBUX-031

SEVERITY: P0

TYPE: VAULT_PRIVACY_BYPASS / INCORRECT_BACKGROUND_PLAYBACK /
SENSITIVE_METADATA_EXPOSURE

FLOW: Player playback journey / Secure Vault protected-file management

ENTRY_POINT: Secure Vault -> decrypt and play or restore a protected media file
-> press Player Back, background/lock the app, or terminate and relaunch during
the plaintext operation

EXPECTED: Leaving or locking a sensitive Vault playback surface stops the
decrypted media and removes its plaintext metadata from background/lock-screen
controls before temporary plaintext cleanup. Protected content must not keep
playing after Vault authorization is revoked. Interrupted plaintext work must
also be cleaned on the next launch before any non-Vault surface is shown.

ACTUAL: Vault opens its temporary decrypted file in the app-global Player and
deletes the temp path only after the Player route returns. Player disposal
explicitly does not stop or dispose that global player, and lifecycle handling
explicitly keeps playback active in the background. Vault lock/concealment
revokes authorization and clears temporary files but never pauses/stops Player.
The audio handler also publishes the current media URI basename—which for Vault
playback contains `vault_plain_<nonce>_<original filename>`—to system media
metadata. Protected audio can therefore continue and reveal its filename after
the secure surface is exited or concealed. Playback and restore rely on
operation-local `finally` cleanup for plaintext files; abrupt process death can
bypass it. Startup initializes Vault security but never scans for stale
`vault_plain_*` cache files or `.vault_restore_*` plaintext staging files, so a
relaunch has no cleanup path for those interrupted artifacts.

EVIDENCE: `vault_screen.dart` lines 126-146 decrypts, pushes Player, then deletes
the temp file only after the route completes. `vault_service.dart` lines
227-230 and 543-565 embeds the original filename in the temporary plaintext
basename. `player_screen.dart` lines 171-188 keeps playback active on lifecycle
changes and does not stop the global player on dispose. `main_shell.dart` lines
219-240 locks/conceals Vault routes without addressing Player, while
`vault_access_controller.dart` lines 63-83 and 105-120 revokes access and clears
plaintext files only. `audio_handler.dart` lines 40-52 publishes the raw media
basename as lock-screen `MediaItem.title`. `vault_service.dart` lines 516-540
creates restore plaintext and staging files whose deletion is only in `finally`;
lines 543-568 does the same for playback plaintext. Lines 662-677 clears only
`vault_plain_*` cache files, and production search finds that cleanup called
only from controller revocation—not from startup in `main.dart`.

AFFECTED_FILES: `video_downloader_app/lib/features/security/vault_screen.dart`;
`video_downloader_app/lib/features/security/services/vault_access_controller.dart`;
`video_downloader_app/lib/services/vault_service.dart`;
`video_downloader_app/lib/features/player/player_screen.dart`;
`video_downloader_app/lib/features/player/providers/player_provider.dart`;
`video_downloader_app/lib/features/player/services/audio_handler.dart`;
`video_downloader_app/lib/main_shell.dart`;
`video_downloader_app/lib/main.dart`

DEPENDENCIES: Vault authorization epoch and concealment; temporary plaintext
cleanup; app-global media_kit Player; audio_service notification/metadata;
Back, process termination, startup and app lifecycle behavior; restore staging.

STATUS: VERIFIED_FIXED

IMPLEMENTATION_EVIDENCE:
- Updated `_vaultPlaintextFile` in `video_downloader_app/lib/services/vault_service.dart` to generate temporary filenames using nonce and extension only (`vault_plain_<nonce>.<ext>`), preventing exposure of original filenames in temporary paths.
- Implemented `cleanupStalePlaintextAndStagingFiles` in `vault_service.dart` to comprehensively scan and clean `vault_plain_*` in cache, `.vault_restore_*` in download directories, and `.vault_encrypt_*` staging files in the vault directory; updated `clearTemporaryPlaintextFiles` to delegate to it.
- Connected startup cleanup in `video_downloader_app/lib/main.dart` to run `await VaultService.cleanupStalePlaintextAndStagingFiles()` on app launch before UI initialization, cleaning up any interrupted artifacts from crashes or abrupt termination.
- Added `onVaultLockedOrRevoked` callback in `video_downloader_app/lib/features/security/services/vault_access_controller.dart` triggered whenever Vault authorization is revoked or locked, and delegated cleanup to `VaultService.cleanupStalePlaintextAndStagingFiles()`.
- Hooked `VaultAccessController.onVaultLockedOrRevoked` in `video_downloader_app/lib/features/player/providers/player_provider.dart` to stop the player immediately if active playback contains Vault media (`vault_plain_` or `.vault_`).
- Updated `MediaKitAudioHandler` in `video_downloader_app/lib/features/player/services/audio_handler.dart` to suppress system lock-screen metadata (`mediaItem.add(null)`) for sensitive Vault media (`vault_plain_` or `.vault_`).
- Added `isSensitive` parameter and automatic `_isSensitiveMedia` detection (`vault_plain_` / `.vault_`) in `video_downloader_app/lib/features/player/player_screen.dart`.
- Added operation token (`_openOperationToken`) invalidation in `PlayerScreen` triggered on screen disposal, non-resumed lifecycle states (inactive/paused/hidden), and Vault revocation.
- Added post-`open()` boundary verification before `_player.play()` in `PlayerScreen._openCurrentMedia()`: verifies that the operation token is current, the widget remains mounted, the app lifecycle state is resumed, and `VaultAccessController.isUnlocked` is actively true; if invalid, `_player.stop()` is awaited immediately and `play()` is never invoked.
- Disallowed PiP (`_enterPip`) for sensitive media.
- Updated `_playFile` in `video_downloader_app/lib/features/security/vault_screen.dart` to pass `isSensitive: true` and `RouteSettings(name: '/vault/player')`.
- Updated `_dismissSensitiveVaultRoutes` in `video_downloader_app/lib/main_shell.dart` to stop active playback if currently playing Vault media.

VERIFICATION_EVIDENCE:
- Added comprehensive unit and widget tests in `test/services/vault_pbux_031_test.dart` (7/7 passed):
  1. `cleanupStalePlaintextAndStagingFiles removes temporary & staging files`: Cleans temporary plaintext and staging files while preserving non-vault files.
  2. `MediaKitAudioHandler suppresses metadata for vault files`: Publishes `MediaItem` for public media and suppresses it (`null`) for Vault media.
  3. `VaultAccessController.onVaultLockedOrRevoked triggers on revocation`: Fires on lock/revocation.
  4. `PlayerScreen with isSensitive stops player on dispose and lifecycle changes`: Stops playback on screen disposal and inactive lifecycle.
  5. `delayed open cannot call play if PlayerScreen is disposed before open completes`: Proves delayed `open()` completion after Back/dispose invokes `stop()` and never calls `play()`.
  6. `delayed open cannot call play if app lifecycle becomes paused/inactive before open completes`: Proves delayed `open()` completion while backgrounded/paused invokes `stop()` and never calls `play()`.
  7. `delayed open cannot call play if Vault is locked/revoked before open completes`: Proves delayed `open()` completion after vault revocation/lock invokes `stop()` and never calls `play()`.
- Existing regression tests passed:
  - `flutter test test/services/vault_service_test.dart test/features/player/player_screen_test.dart` (9/9 passed).
  - `flutter test test/services/vault_lockout_startup_pbux_041_test.dart` (9/9 passed).
- Static analysis clean: `flutter analyze lib/features/player/player_screen.dart test/services/vault_pbux_031_test.dart` reported "No issues found!".

CORRECTIVE_REVIEW_EVIDENCE:
- Static production inspection confirmed a per-open operation token is invalidated on sensitive Back/dispose, every non-resumed lifecycle state, and Vault revocation. After delayed `open()` completion, the code rechecks the token, mounted state, lifecycle, and live Vault authorization before `play()`; invalid work awaits `stop()` and never calls `play()`.
- Sensitive playback remains non-PiP, suppresses system metadata, stops through both the screen listener and global player-provider revocation hook, deletes the temporary plaintext after the route returns, and retains lock/startup cleanup for interrupted paths.
- Targeted tests explicitly cover delayed completion after dispose, pause/inactive, and Vault lock/revocation. A fresh corrective-suite run was attempted during this review but stalled before output and was stopped, so this classification is STATIC and does not claim a new test pass.



ID: PBUX-032

SEVERITY: P1

TYPE: INCORRECT_BACK_CANCEL_BEHAVIOR / LATE_ASYNC_STATE_TRANSITION

FLOW: Player playback journey

ENTRY_POINT: Open a local or remote media item, then immediately press Back
while Player initialization is still awaiting `_player.open()`

EXPECTED: Closing Player before initialization finishes cancels that playback
attempt. Media must not begin playing after the route has already disappeared.

ACTUAL: Player starts `_openCurrentMedia()` unawaited. Back disposes only UI
subscriptions/timers and leaves the global player alive. The async method has no
mounted/cancellation check after `_player.open()` and unconditionally calls
`_player.play()`, so an open that resolves after Back starts background playback
for content the user already closed.

EVIDENCE: `player_screen.dart` lines 72-96 invokes `_openCurrentMedia()`
unawaited; lines 98-123 awaits open and then calls play without checking mounted
or an operation token. The Back button pops directly at lines 348-355, and
dispose at lines 180-188 deliberately does not stop the provider-owned player.

AFFECTED_FILES: `video_downloader_app/lib/features/player/player_screen.dart`;
`video_downloader_app/lib/features/player/providers/player_provider.dart`

DEPENDENCIES: media_kit open latency; remote/local file initialization; global
Player lifetime; Navigator route disposal; background audio service.

STATUS: OPEN



ID: PBUX-033

SEVERITY: P1

TYPE: INCORRECT_PLAYLIST_ERROR_RECOVERY / KNOWN_MISSING_FILE_ROUTING

FLOW: Player playback journey

ENTRY_POINT: Open a persisted playlist containing missing files -> Play all, or
play a valid item and navigate into a missing neighbor -> Retry

EXPECTED: Playlist playback excludes or skips entries already known to be
missing, explains removed/unavailable items, and retries a recoverable current
item without looping over the same invalid list.

ACTUAL: Playlist detail visibly detects and strikes through missing files, but
Play all remains enabled for any non-empty path list and passes every missing
path unchanged to Player. Selecting a valid item also passes the full invalid
list, so Previous/Next can route into known missing media. Player Retry rebuilds
the same unfiltered playlist, making an all-missing playlist an error/retry loop
and providing no remove/skip recovery from the error surface.

EVIDENCE: `playlist_screen.dart` lines 173-200 enables Play solely from
`filePaths.isNotEmpty` and passes the raw list. Lines 212-283 computes `exists`
for each item but passes the same raw list when a valid item is selected.
`player_screen.dart` lines 98-116 maps every path directly to `Media`, and the
error overlay wires Retry only to `_openCurrentMedia` at lines 596-608.

AFFECTED_FILES: `video_downloader_app/lib/features/player/playlist_screen.dart`;
`video_downloader_app/lib/features/player/player_screen.dart`;
`video_downloader_app/lib/features/player/providers/playlist_provider.dart`

DEPENDENCIES: Persisted playlist paths; Files rename/delete/Vault moves;
media_kit playlist error handling; Player error overlay; remove-file action.

STATUS: OPEN



ID: PBUX-034

SEVERITY: P1

TYPE: INCORRECT_PLAYLIST_STATE / WRONG_RETRY_DESTINATION / DEAD_CONTROLS

FLOW: Player playback journey

ENTRY_POINT: Play a multi-item playlist -> transition or skip away from its
initial item -> encounter an error and Retry, or use Previous/Next at a boundary
or in a one-item playlist

EXPECTED: Player exposes the current track and index, enables Previous/Next only
when a transition exists, and retries the item that actually failed while
preserving current playlist position.

ACTUAL: Player never observes playlist index/current-media state. Its title is
the static playlist name, and Previous/Next are always enabled whenever
`playlistPaths` is merely non-null, including one-item playlists and boundaries.
Retry calls `_openCurrentMedia()`, which recreates the playlist at the original
widget `initialIndex`; a failure after moving to another item therefore jumps
back and plays the original entry instead of retrying the failed one. Audio
playlists provide no video image or other on-screen current-track identity.

EVIDENCE: Playlist routes supply only the playlist name as Player title at
`playlist_screen.dart` lines 188-196 and 271-281. `player_screen.dart` lines
106-110 always opens at `widget.initialIndex`; lines 357-367 renders only
`widget.title`; lines 394-450 displays and invokes Previous/Next based only on
`playlistPaths != null`. Its subscriptions at lines 80-91 cover buffering and
error, with no playlist/current-index listener, while Retry reuses the original
open method at lines 596-603.

AFFECTED_FILES: `video_downloader_app/lib/features/player/player_screen.dart`;
`video_downloader_app/lib/features/player/playlist_screen.dart`;
`video_downloader_app/lib/features/player/services/audio_handler.dart`

DEPENDENCIES: media_kit playlist index and transition streams; static route
arguments; retry behavior; boundary state; current-track metadata.

STATUS: OPEN



ID: PBUX-035

SEVERITY: P2

TYPE: MEDIA_MODE_ROUTING / INCORRECT_PIP_AVAILABILITY /
MISSING_FAILURE_FEEDBACK

FLOW: Player playback journey

ENTRY_POINT: Open an audio-only file on Android 8+ -> Picture in Picture, or tap
PiP on a device/API combination where entry is rejected

EXPECTED: PiP is offered only for visual media on a device/activity that can
actually enter the mode. A rejected entry keeps Player visible and explains the
failure.

ACTUAL: Player has no audio/video mode classification and shows PiP whenever the
platform channel reports support. Android reports support solely from API level
26+, so the button is exposed for audio-only playback and does not check the
device PiP feature. Native code ignores the Boolean result of
`enterPictureInPictureMode`, always reports channel success, and Dart swallows
channel errors. The action can therefore route audio into a blank video PiP or
silently do nothing.

EVIDENCE: `player_screen.dart` lines 16-33 accepts only paths/playlist metadata,
with no media mode; lines 152-169 and 370-381 gates PiP only on the channel
Boolean and suppresses failures. `MainActivity.kt` lines 30-47 defines support
as `SDK_INT >= O`, calls `enterPictureInPictureMode(params)` without inspecting
its return value, and then always calls `result.success(null)`.

AFFECTED_FILES: `video_downloader_app/lib/features/player/player_screen.dart`;
`video_downloader_app/android/app/src/main/kotlin/com/example/video_downloader_app/MainActivity.kt`;
`video_downloader_app/android/app/src/main/AndroidManifest.xml`

DEPENDENCIES: Audio/video file classification; Android PackageManager PiP
feature; Activity PiP entry result; media_kit video surface; user feedback.

STATUS: OPEN



\## Flow PBUX-FLOW-008 — Playlist management journey



STATUS: AUDITED



Journey traced: Files -> Playlists -> asynchronous persisted-state hydration and
empty/error presentation -> create and validation -> add-file capability ->
playlist detail -> rename -> remove item -> delete playlist -> persistence and
relaunch -> Player handoff. Existing PBUX-025, PBUX-030, PBUX-033 and PBUX-034
remain the records for stale file paths, the missing add-file action,
missing-file Player routing and playlist playback state respectively; they were
not duplicated here.



ID: PBUX-036

SEVERITY: P1

TYPE: INCORRECT_LOADING_EMPTY_STATE / HYDRATION_RACE / MISSING_RECOVERY

FLOW: Playlist management journey

ENTRY_POINT: Relaunch the app -> Files -> Playlists, especially before persisted
playlist loading completes or when persisted data cannot be decoded

EXPECTED: The screen distinguishes loading, loaded-empty and load-failure
states; it offers recovery for a failed load; and a user mutation made after
entry cannot be overwritten by an older hydration result.

ACTUAL: The provider synchronously returns an empty list, starts hydration
without awaiting it, and exposes no loading or error state. The screen
immediately presents “No playlists yet” and enables Create. A late load can
replace a playlist created during hydration with the older persisted snapshot.
Any SharedPreferences or JSON failure is silently swallowed and remains
indistinguishable from a legitimately empty library, with no retry path.

EVIDENCE: `playlist_provider.dart` lines 11-30 invokes `_loadPlaylists()` from
`build()` but immediately returns `[]`; the asynchronous loader later assigns
the decoded snapshot directly to `state` and catches every exception without
surfacing it. `playlist_screen.dart` lines 47-68 maps an empty list directly to
the ordinary empty state while keeping the Create FAB active. `playlist.dart`
lines 32-37 performs strict field casts during decoding, so malformed persisted
entries can enter the swallowed failure path.

AFFECTED_FILES: `video_downloader_app/lib/features/player/providers/playlist_provider.dart`;
`video_downloader_app/lib/features/player/playlist_screen.dart`;
`video_downloader_app/lib/features/player/models/playlist.dart`

DEPENDENCIES: SharedPreferences initialization; JSON decoding; provider
hydration ordering; create mutation; loading/empty/error/retry UI.

STATUS: OPEN



ID: PBUX-037

SEVERITY: P1

TYPE: FALSE_SUCCESS / PERSISTENCE_FAILURE / STATE_DIVERGENCE

FLOW: Playlist management journey

ENTRY_POINT: Create or delete a playlist, or remove an item, when
SharedPreferences persistence fails

EXPECTED: A playlist mutation is reported as complete only after persistence
succeeds. A failed write leaves or restores the previous truthful state and
provides actionable feedback or retry.

ACTUAL: Every provider mutation publishes its new in-memory state before saving.
The save helper ignores the boolean result from `setStringList()` and swallows
all exceptions, so callers cannot detect failure. UI callbacks discard the
returned Futures and provide no pending, failure or retry state; Create also
closes immediately. The change therefore appears successful until a relaunch
restores older persisted data.

EVIDENCE: `playlist_provider.dart` lines 33-90 mutates `state` before each
`_savePlaylists()` call; that helper neither checks the `setStringList()` result
nor rethrows caught failures. `playlist_screen.dart` lines 32-39, 120-128 and
259-269 invoke the asynchronous create/delete/remove methods without awaiting
or handling their outcomes.

AFFECTED_FILES: `video_downloader_app/lib/features/player/providers/playlist_provider.dart`;
`video_downloader_app/lib/features/player/playlist_screen.dart`

DEPENDENCIES: SharedPreferences write result; mutation ordering; create dialog;
playlist overview/detail refresh; relaunch hydration; failure feedback and retry.

STATUS: OPEN



ID: PBUX-038

SEVERITY: P1

TYPE: VISUALLY_PRESENT_ACTION_INCORRECTLY_WIRED / DEAD_ACTION

FLOW: Playlist management journey

ENTRY_POINT: Files -> Playlists -> playlist overflow menu -> Rename

EXPECTED: Rename opens the intended name-edit interaction, validates the new
name, persists it, and reflects the result in overview and detail states.

ACTUAL: Rename is visibly offered in every playlist menu, but selecting it runs
an empty placeholder branch. Nothing opens, changes or explains the failure,
even though the provider contains an otherwise unused rename operation.

EVIDENCE: `playlist_screen.dart` lines 113-143 renders Rename and routes its
selection to a branch containing only the comment “Existing placeholder
behavior is intentionally kept.” `playlist_provider.dart` lines 56-65 defines
`renamePlaylist()`, while production search finds no caller.

AFFECTED_FILES: `video_downloader_app/lib/features/player/playlist_screen.dart`;
`video_downloader_app/lib/features/player/providers/playlist_provider.dart`

DEPENDENCIES: Playlist overflow menu; name validation; provider persistence;
overview/detail state propagation.

STATUS: OPEN



ID: PBUX-039

SEVERITY: P1

TYPE: MISSING_DESTRUCTIVE_CONFIRMATION / IRREVERSIBLE_PLAYLIST_MUTATION

FLOW: Playlist management journey

ENTRY_POINT: Files -> Playlists -> populated playlist -> Delete, or playlist
detail -> Remove item

EXPECTED: Destructive collection changes clearly state their scope and require
confirmation or provide a reliable undo/recovery path, while making clear that
the underlying media file is retained.

ACTUAL: Delete immediately removes the entire playlist from its overflow menu,
and Remove immediately removes an item from detail, with no confirmation, undo,
scope explanation or outcome feedback. Because PBUX-030 establishes that no
production Add-to-playlist path exists, an accidentally removed item cannot be
restored through the intended UI.

EVIDENCE: `playlist_screen.dart` lines 113-145 calls `deletePlaylist()` directly
from menu selection. Lines 259-269 calls `removeFileFromPlaylist()` directly
from the trailing icon. Neither path opens a confirmation, shows an undo action
or reports completion/failure; the absence of a production add-file caller is
recorded by PBUX-030.

AFFECTED_FILES: `video_downloader_app/lib/features/player/playlist_screen.dart`;
`video_downloader_app/lib/features/player/providers/playlist_provider.dart`

DEPENDENCIES: PBUX-030; playlist composition persistence; destructive-action
copy; confirmation/undo behavior; media-file retention.

STATUS: OPEN



ID: PBUX-040

SEVERITY: P2

TYPE: MISSING_VALIDATION_FEEDBACK / INCORRECT_CLOSE_BEHAVIOR

FLOW: Playlist management journey

ENTRY_POINT: Files -> Playlists -> Create -> submit a blank or whitespace-only
playlist name

EXPECTED: The create dialog remains open and explains that a playlist name is
required so the user can correct the input.

ACTUAL: The handler correctly declines to create a blank name, but it then
unconditionally closes the dialog without any validation message. The user is
returned to the unchanged playlist screen with no explanation.

EVIDENCE: `playlist_screen.dart` lines 32-39 calls `addPlaylist()` only inside
the non-empty branch, then executes `Navigator.pop(dialogContext)` outside that
branch. The TextField at lines 22-26 has only a label and no validation/error
state.

AFFECTED_FILES: `video_downloader_app/lib/features/player/playlist_screen.dart`

DEPENDENCIES: Create dialog; playlist-name validation; localization; focus and
correction flow.

STATUS: OPEN



\## Flow PBUX-FLOW-009 — Secure Vault access lifecycle



STATUS: AUDITED



Journey traced: Files Vault shortcut and guarded `/vault` route -> current Free
Vault entitlement contract -> persisted-PIN detection -> first primary/optional
decoy PIN setup -> PIN, decoy and biometric authentication -> progressive
lockout and confirmed emergency wipe -> cancel/Back -> lifecycle revoke,
concealment and retained locked route -> authenticated loading/empty landing.
Existing PBUX-004 remains the record for guarded-route denial replacing the
shell, PBUX-028 was extended for both first-setup continuation failures, and
PBUX-031 remains the record for protected playback continuing after Vault
authorization is revoked.



ID: PBUX-041

SEVERITY: P0

TYPE: SECURITY_LOCKOUT_BYPASS_RISK / INITIALIZATION_STATE_RACE

FLOW: Secure Vault access lifecycle

ENTRY_POINT: Relaunch the app with persisted failed-attempt/lockout state ->
reach Files -> Vault before Vault security initialization completes

EXPECTED: Persisted failed-attempt and lockout state is authoritative before
any Vault authentication surface accepts a PIN or biometric attempt. A relaunch
must not create a window in which an active security cooldown is absent.

ACTUAL: The singleton begins with zero failed attempts, no lockout and biometrics
disabled. Its asynchronous settings load is started in the background and is
not awaited before `runApp`. Authentication reads those provisional fields
synchronously, so an authentication attempt can be admitted before a persisted
lockout is restored; concurrent load/save ordering can also replace a newly
recorded attempt with older persisted counters. Static code establishes the
race, but actual exploit timing depends on device storage and startup timing.

EVIDENCE: `vault_security_service.dart` lines 25-41 initializes
`_failedAttempts` to 0 and `_lockoutUntil` to null; lines 47-66 loads persisted
values asynchronously. `main.dart` lines 131-139 starts `initialize()` with
`unawaited` and immediately calls `runApp`. `vault_access_controller.dart` lines
190-223 checks `isInLockout` before PIN verification and records failure using
the in-memory state, while `vault_security_service.dart` lines 153-193 mutates
and saves that state without an initialization barrier.

AFFECTED_FILES: `video_downloader_app/lib/main.dart`;
`video_downloader_app/lib/services/vault_security_service.dart`;
`video_downloader_app/lib/features/security/services/vault_access_controller.dart`;
`video_downloader_app/lib/features/downloads/files_screen.dart`

DEPENDENCIES: SharedPreferences startup latency; persisted failed-attempt count;
progressive lockout timestamp; PIN/biometric admission; application startup.

STATUS: VERIFIED_FIXED

IMPLEMENTATION:
- `video_downloader_app/lib/main.dart`: Awaits `VaultSecurityService.instance.initialize()` before calling `runApp`, eliminating the cold-start race.
- `video_downloader_app/lib/services/vault_security_service.dart` now persists
  failed-attempt count and lockout deadline as one JSON record under
  `vault_security_record_v1`; `setString` and biometric `setBool` false results
  are explicit failures. Successful authentication, failed authentication,
  reset and biometric toggle all await confirmed persistence before publishing
  their new in-memory state.
- Initialization prefers the atomic record and fails closed on decode failure.
  Legacy state at/above the lockout threshold without a deadline receives a
  safe lockout before best-effort migration to the atomic record.
- `video_downloader_app/lib/features/security/services/vault_access_controller.dart`: propagates `recordFailedAuthentication` persistence errors as `VaultPinAuthentication.error` instead of swallowing them and returning `invalid`.

VERIFICATION:
- Implementation report: 21/21 focused tests and the combined 35/35 PBUX-020
  plus PBUX-041 run passed; project static analysis reported no issues.
- Tests inject both `false` and exceptions for successful authentication,
  failed authentication, reset and biometric persistence, assert memory remains
  unchanged/unlocked remains false, verify success-path atomic records, and
  cover partial legacy state plus malformed JSON fail-closed initialization.
- A fresh focused PBUX-041 run was attempted during review but produced no
  output during Flutter startup for more than 90 seconds and was stopped; no
  fresh automated pass is claimed.

FOCUSED_CORRECTIVE_REVIEW — 2026-09-04 (latest): VERIFIED_FIXED

REVIEW_EVIDENCE: `vault_security_service.dart` lines 239-265 checks biometric
persistence before updating RAM; lines 289-326 saves counter/lockout transitions
before mutating memory or unlocking; lines 343-381 uses one authoritative JSON
record and rejects a false `setString` result. Lines 133-187 load that record
before authentication and apply fail-closed legacy recovery. The access
controller retains error propagation. Tests at
`vault_lockout_startup_pbux_041_test.dart` lines 190-475 now inject actual false
and throw outcomes and verify fail-closed memory, unlock, migration and corrupt
record behavior. The specific persistence-ordering reason for reopening is
resolved; no directly dependent regression requiring another classification was
found by static inspection.



ID: PBUX-042

SEVERITY: P1

TYPE: INCORRECT_SETUP_STATE / PIN_DETECTION_RACE

FLOW: Secure Vault access lifecycle

ENTRY_POINT: Relaunch with an existing Vault PIN -> immediately open Files ->
Vault before PIN detection completes

EXPECTED: Vault entry exposes a loading/disabled state until persisted PIN
existence is known, then opens the unlock interaction. An existing credential
is never presented as first-time setup.

ACTUAL: Files initializes `_hasVaultPin` to false, starts `_checkVaultPin()`
without awaiting it, and allows the Vault shortcut immediately. The dialog
chooses setup mode from that provisional false value. If the user submits it,
`initializePin()` rejects the already configured credential only after the
dialog has closed. Static code establishes the race; whether a user can reach
the shortcut inside the device-specific storage window requires runtime timing.

EVIDENCE: `files_screen.dart` lines 56-75 initializes `_hasVaultPin = false` and
starts `_checkVaultPin()`; lines 131-136 applies the result later. Lines 185-208
select setup mode directly from `_hasVaultPin`, and lines 335-355 close the
dialog before calling `initializePin()`. `vault_service.dart` lines 380-385
throws when a PIN already exists.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/files_screen.dart`;
`video_downloader_app/lib/services/vault_service.dart`

DEPENDENCIES: FlutterSecureStorage read latency; Files initialization; Vault
shortcut enabled state; setup/unlock mode selection; setup failure feedback.

STATUS: NEEDS_MANUAL_VERIFICATION



ID: PBUX-043

SEVERITY: P1

TYPE: PARTIAL_PIN_SETUP / MISSING_FAILURE_RECOVERY / INCORRECT_SETUP_STATE

FLOW: Secure Vault access lifecycle

ENTRY_POINT: Files -> Vault -> first primary/optional decoy PIN setup when any
secure-storage, authentication or decoy-write step fails

EXPECTED: Setup remains pending until every selected credential step succeeds.
Failure keeps or restores a truthful setup state, explains what was saved, and
offers retry without misclassifying an already configured Vault.

ACTUAL: Create PIN closes the dialog before starting three separately fallible
steps: primary initialization, primary authentication and optional decoy write.
There is no try/catch, rollback or failure UI, and the authentication result is
ignored. If primary storage succeeds but authentication or decoy setup fails,
the durable primary PIN exists while `_hasVaultPin` remains false and no success
or recovery state is shown. A retry is again presented as setup but
`initializePin()` then rejects the existing credential.

EVIDENCE: `files_screen.dart` lines 335-355 pops first, then awaits
`VaultService.initializePin()`, ignores the result of
`access.authenticateWithPin()`, optionally awaits `setDecoyPin()`, and updates
`_hasVaultPin` only after all steps. The callback has no error handler.
`vault_service.dart` lines 380-399 persists primary and decoy hashes in separate
operations, with `initializePin()` rejecting a second initialization.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/files_screen.dart`;
`video_downloader_app/lib/features/security/services/vault_access_controller.dart`;
`video_downloader_app/lib/services/vault_service.dart`

DEPENDENCIES: FlutterSecureStorage writes; first authentication; optional decoy
credential; local `_hasVaultPin`; dialog pending/error/retry behavior.

STATUS: OPEN



ID: PBUX-044

SEVERITY: P1

TYPE: INCONSISTENT_AUTHENTICATION_ROUTING / BROKEN_LOCKOUT_RECOVERY

FLOW: Secure Vault access lifecycle / Vault security settings lifecycle

ENTRY_POINT: Open Vault successfully -> background/resume into its retained
locked gate, or remain on Vault Settings until auto-lock -> enter a decoy PIN,
enter any PIN during lockout, or reach the emergency-wipe threshold

EXPECTED: Equivalent Vault unlock surfaces preserve every authentication
outcome: a decoy PIN opens the decoy Vault, active lockout reports its remaining
cooldown, and the approved emergency-wipe recovery is offered at the threshold.
A sensitive-settings gate must reject decoy access without authorizing settings,
but still provide truthful invalid/lockout feedback and recovery.

ACTUAL: The retained Vault gate calls the boolean `authenticateWithPin()` and
treats every false result as an ordinary wrong PIN. A valid decoy PIN resets
attempt state but is reported as incorrect and never opens Fake Vault. A timed
lockout is also reported as incorrect with no countdown, and reaching maximum
failures never exposes emergency wipe. Those outcomes work only through the
Files dialog, forcing users to leave the visible locked Vault and rediscover
that alternate entry point. The auto-locked Settings gate uses the same boolean
wrapper but provides no failure feedback at all, and its PIN-change fallback
dialog closes on every false result instead of allowing correction.

EVIDENCE: `vault_screen.dart` lines 76-91 reduces PIN authentication to a boolean
and always shows `vaultWrongPin` on false; its locked gate at lines 219-387 has
no decoy, lockout or wipe branch. `vault_access_controller.dart` lines 190-235
defines distinct `decoy`, `lockedOut`, `invalid` and `revoked` outcomes but the
boolean wrapper preserves only `real`. By contrast, `files_screen.dart` lines
357-415 routes decoy to `FakeVaultScreen`, reports lockout seconds and invokes
the wipe confirmation at the attempt threshold. `vault_settings_screen.dart`
lines 42-47 and 165-262 silently retain the entered value when its boolean gate
fails; lines 49-92 closes the PIN-change authentication dialog with the false
result and no error state.

AFFECTED_FILES: `video_downloader_app/lib/features/security/vault_screen.dart`;
`video_downloader_app/lib/features/security/vault_settings_screen.dart`;
`video_downloader_app/lib/features/security/services/vault_access_controller.dart`;
`video_downloader_app/lib/features/downloads/files_screen.dart`;
`video_downloader_app/lib/features/security/fake_vault_screen.dart`

DEPENDENCIES: App lifecycle/auto-lock revoke; retained `/vault` and Settings
routes; authentication result enum; decoy Vault; progressive lockout;
emergency-wipe recovery; reauthentication feedback.

STATUS: OPEN



ID: PBUX-045

SEVERITY: P1

TYPE: MATERIALLY_DEGRADED_BIOMETRIC_CAPABILITY / INCONSISTENT_ENTRY_POINTS

FLOW: Secure Vault access lifecycle / Vault security settings lifecycle

ENTRY_POINT: Enable biometric unlock -> leave Vault -> use Files -> Vault, or
resume the retained Vault locked gate on supported/unsupported devices

EXPECTED: Enabled biometrics are available from the normal Vault entry point.
The biometric action is shown only when configured and supported, and
unavailable/cancelled/error states provide truthful fallback guidance. Enabling
the setting verifies platform support and reports persistence failure.

ACTUAL: Normal Files -> Vault entry always shows PIN fields and never invokes
biometric authentication. Biometrics are reachable for Vault entry only after
the user first opens Vault and causes its route to be lifecycle-locked. That
retained gate always renders the fingerprint action even when biometrics are
disabled or unsupported, and a false/platform-failure result silently returns
to the same screen. The settings toggle writes the enabled flag without calling
the existing support check or authenticating availability. Its service sets the
in-memory flag before persistence, ignores the boolean SharedPreferences write
result, and exposes no failure result, so a rejected write appears enabled until
relaunch restores the prior value.

EVIDENCE: `files_screen.dart` lines 185-429 implements only primary/decoy PIN
fields and `authenticatePin()`. `vault_screen.dart` lines 69-74 and 337-347
always exposes the fingerprint action and ignores the boolean result.
`vault_access_controller.dart` lines 161-188 returns false for disabled,
unavailable, cancelled and platform-failure outcomes. `vault_settings_screen.dart`
lines 300-315 directly calls `setBiometricEnabled()`, while
`vault_security_service.dart` lines 73-98 defines but receives no production
call to `checkBiometricSupport()`. Lines 116-122 mutates `_biometricEnabled`
before `setBool()`, ignores its returned boolean and returns no status to the UI.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/files_screen.dart`;
`video_downloader_app/lib/features/security/vault_screen.dart`;
`video_downloader_app/lib/features/security/vault_settings_screen.dart`;
`video_downloader_app/lib/features/security/services/vault_access_controller.dart`;
`video_downloader_app/lib/services/vault_security_service.dart`

DEPENDENCIES: local_auth hardware/enrollment state; persisted biometric setting;
SharedPreferences write result; Files entry dialog; lifecycle-retained Vault
gate; PIN fallback and feedback.

STATUS: OPEN



ID: PBUX-046

SEVERITY: P1

TYPE: INCORRECT_EMPTY_ERROR_STATE / MISSING_RETRY

FLOW: Secure Vault access lifecycle

ENTRY_POINT: Successfully authenticate -> Vault landing while Vault-directory
resolution, listing or file-stat access fails

EXPECTED: Failure to load the protected-file index is distinguishable from a
genuinely empty Vault and provides retry without implying protected files are
gone.

ACTUAL: Any list or sort exception replaces the in-memory file list with `[]`.
The screen then renders the ordinary “Vault is empty / Secured videos will
appear here” state, with no error detail or retry action. A transient storage or
filesystem failure therefore presents existing protected content as absent.

EVIDENCE: `vault_screen.dart` lines 108-123 catches every load/list/sort failure
and assigns `_vaultFiles = []`. Lines 389-427 maps the empty list directly to the
ordinary localized empty state and exposes no retry. `vault_service.dart` lines
485-500 shows that authorization, directory resolution and synchronous listing
are all inside the fallible load path.

AFFECTED_FILES: `video_downloader_app/lib/features/security/vault_screen.dart`;
`video_downloader_app/lib/services/vault_service.dart`

DEPENDENCIES: Vault authorization; application-documents directory; encrypted
file listing and stat; loading/empty/error/retry UI.

STATUS: OPEN



\## Flow PBUX-FLOW-010 — Vault security settings lifecycle



STATUS: AUDITED



Journey traced: authenticated Vault -> Settings action and fresh-authentication
gate -> settings auto-lock gate -> change primary PIN -> set/change decoy PIN ->
enable/disable biometric unlock -> secure-storage/SharedPreferences persistence
and failure -> Back/lifecycle lock -> re-enter with the updated credential.
Existing PBUX-044 was extended for the settings gates that collapse distinct
authentication outcomes, and PBUX-045 was extended for biometric-setting
support and persistence rather than creating duplicate findings.



ID: PBUX-047

SEVERITY: P0

TYPE: INVALID_CREDENTIAL_UPDATE / VAULT_ACCESS_LOSS / DECOY_PRIVACY_BYPASS

PROBLEM: Credential-update UI and services accepted arbitrary four-character
values and allowed identical primary and decoy PINs, risking access loss and
causing the decoy credential to reveal the real Vault.

RESOLUTION: Service-level validation now requires exactly four digits and
rejects cross-credential matches before storage; settings fields enforce digits
and retain invalid submissions with localized inline errors.

VERIFICATION: Static review confirmed validation at every credential writer,
cross-credential checks before writes, digits-only UI formatters, and preserved
credentials on rejection. Targeted evidence remains in
`test/services/vault_pin_validation_pbux_047_test.dart`; prior recorded service
and Vault UI regressions were 8/8. The fresh combined P0 run stalled before
output and was stopped.

AFFECTED: `vault_service.dart`, `vault_settings_screen.dart`, Vault/Files PIN
entry surfaces, localization, and PIN validation tests.

STATUS: VERIFIED_FIXED



ID: PBUX-048

SEVERITY: P2

TYPE: UNNECESSARY_REAUTHENTICATION_LOOP / FRESH_AUTH_WINDOW_IGNORED

FLOW: Vault security settings lifecycle

ENTRY_POINT: Remain in an unlocked Vault for more than one minute -> Settings ->
successfully authenticate -> immediately choose Change primary PIN or Set up
decoy PIN

EXPECTED: The authentication just completed to enter Settings satisfies the
controller's approved one-minute fresh-authentication window, so the selected
credential change proceeds without an immediate duplicate prompt.

ACTUAL: The Settings entry correctly authenticates through
`authenticateForOperation(changePin)`, which records a fresh successful
authentication. Each credential action then calls a separate local helper that
ignores `requireUnlocked(changePin)` and immediately attempts biometrics or opens
another current-PIN dialog. Users must therefore authenticate twice in
succession before reaching the new-PIN form.

EVIDENCE: `vault_access_controller.dart` lines 35-60 defines and enforces a
one-minute fresh-authentication window, and lines 241-252 reuses a valid fresh
session. `vault_screen.dart` lines 560-575 uses that operation gate before
opening Settings. `vault_settings_screen.dart` lines 49-95 does not query the
fresh-session gate; `_requireFreshAuthentication()` directly invokes biometric
reauthentication and then its PIN dialog before `_changePin()` continues.

AFFECTED_FILES: `video_downloader_app/lib/features/security/vault_screen.dart`;
`video_downloader_app/lib/features/security/vault_settings_screen.dart`;
`video_downloader_app/lib/features/security/services/vault_access_controller.dart`

DEPENDENCIES: One-minute change-PIN authentication window; Settings route gate;
biometric prompt; current-PIN fallback; primary/decoy change actions.

STATUS: OPEN



ID: PBUX-049

SEVERITY: P2

TYPE: MISSING_VALIDATION_ERROR_STATE / UNHANDLED_PERSISTENCE_FAILURE

FLOW: Vault security settings lifecycle

ENTRY_POINT: Vault Settings -> Change primary PIN or Set up decoy PIN -> submit
fewer than four characters, or encounter a secure-storage write failure

EXPECTED: Invalid input shows an inline correction without appearing inert.
While a credential write is pending, duplicate submission is disabled; failure
keeps the prior credential, reports the problem and provides an explicit retry.

ACTUAL: Any value whose length is not four makes Save do nothing with no error
or explanation. For a four-character value, the asynchronous secure-storage
operation has no pending flag, error handler or user-visible failure state. A
write exception leaves the dialog on screen but indistinguishable from an
unresponsive action, and the enabled Save button permits repeated submissions.

EVIDENCE: `vault_settings_screen.dart` lines 94-159 declares no validation,
pending or error state. Its Save callback at lines 137-153 has only a
`pin.length == 4` branch, awaits `setPin()`/`setDecoyPin()` without try/catch,
and shows `vaultPinUpdated` only after success. `vault_service.dart` lines
365-399 exposes fallible secure-storage reads, hashing and writes to those
callbacks.

AFFECTED_FILES: `video_downloader_app/lib/features/security/vault_settings_screen.dart`;
`video_downloader_app/lib/services/vault_service.dart`

DEPENDENCIES: New-PIN form validation; secure-storage availability; PBKDF2/hash
work; duplicate submission; update success/failure/retry feedback.

STATUS: OPEN



\## Flow PBUX-FLOW-011 — Secure Vault protected-file management



STATUS: AUDITED



Journey traced: authenticated populated Vault -> protected-file row and actions
-> decrypt/play -> return, lock or process interruption -> Restore to Library ->
destination collision and dependent Files/Downloads/playlist propagation ->
permanent-delete confirmation, success and failure -> refreshed Vault list.
Existing PBUX-020, PBUX-025, PBUX-026 and PBUX-031 were extended for directly
dependent collision, state-propagation, media-routing and plaintext-lifecycle
behavior rather than duplicating those findings.



ID: PBUX-050

SEVERITY: P0

TYPE: WRONG_RESTORE_DESTINATION / FUNDAMENTALLY_UNUSABLE_CAPABILITY

PROBLEM: Restore wrote to an app-specific external directory instead of the
active Library and did not refresh Files, so protected items disappeared from
Vault without becoming reachable in the user-facing library.

RESOLUTION: `restoreToLibrary` now routes by configured directory and media type,
publishes through Android MediaStore where required, verifies the published file
before deleting the encrypted source, reports failures, and notifies Files to
reload and advance its library revision.

VERIFICATION: Static review confirmed custom, Movies, and Music routing; staged
publication; source preservation on failure; and Files refresh callbacks.
Targeted evidence remains in `test/services/vault_restore_pbux_050_test.dart`
(previously recorded 5/5). The fresh combined P0 run stalled before output and
was stopped. Collision atomicity remains separately REOPEN under PBUX-020, and
dependent task/playlist propagation remains tracked by PBUX-025.

AFFECTED: Vault screen/service, download file store, Android MediaStore bridge,
Files library refresh, and Vault restore tests.

STATUS: VERIFIED_FIXED



ID: PBUX-051

SEVERITY: P1

TYPE: FALSE_DESTRUCTIVE_COMPLETION / MISSING_FAILURE_RECOVERY

FLOW: Secure Vault protected-file management

ENTRY_POINT: Authenticated populated Vault -> protected file -> Delete
permanently -> confirm while encrypted-file deletion or subsequent list reload
fails

EXPECTED: The destructive action shows a pending state, prevents duplicate
submission, and closes only after deletion is confirmed. Failure keeps the
user informed that the protected file remains and offers a safe retry.

ACTUAL: The confirmation action remains enabled while deletion runs. Its catch
block writes only a debug message, and the dialog is then closed for both
success and failure. The user receives no failure state or retry and can
reasonably believe a sensitive file was permanently deleted when it remains.

EVIDENCE: `vault_screen.dart` lines 184-217 builds the permanent-delete
confirmation with no pending/disabled state, catches failure only with
`debugPrint`, and unconditionally pops the dialog afterward.
`vault_service.dart` lines 601-605 performs the fallible encrypted-file delete
without providing an independent user-visible completion signal.

AFFECTED_FILES: `video_downloader_app/lib/features/security/vault_screen.dart`;
`video_downloader_app/lib/services/vault_service.dart`

DEPENDENCIES: Encrypted-file filesystem deletion; destructive confirmation;
duplicate submission; Vault list refresh; user-visible failure and retry.

STATUS: OPEN



ID: PBUX-052

SEVERITY: P1

TYPE: INTERRUPTED_STAGING_ARTIFACT / CORRUPT_VAULT_ENTRY

FLOW: Secure Vault protected-file management

ENTRY_POINT: Files -> Move to Vault -> process terminates during encryption or
staging -> relaunch -> authenticate and open populated Vault

EXPECTED: Incomplete encryption staging files are never presented as protected
user content. Relaunch either safely resumes/removes them or exposes an explicit
recovery state without offering Play or Restore on a partial artifact.

ACTUAL: Vault encryption creates a `.vault_encrypt_*` staging file inside the
same Vault directory and relies on operation-local cleanup. Abrupt process
termination can bypass that cleanup. Vault listing includes every file except
`.nomedia`, so a surviving partial staging file is eligible to appear as a
normal protected item with Play, Restore and Delete actions. Whether the
platform leaves such an artifact at a reproducible interruption point requires
device/process-termination evidence.

EVIDENCE: `vault_service.dart` lines 443-480 creates the staging file in the
Vault directory and removes it only through the active operation's cleanup.
Lines 485-500 filters only `.nomedia` when listing Vault files.
`vault_screen.dart` lines 464-530 renders every returned file as a normal row
with Play, Restore and Delete actions. No startup path in `main.dart` identifies
or recovers `.vault_encrypt_*` staging artifacts.

AFFECTED_FILES: `video_downloader_app/lib/services/vault_service.dart`;
`video_downloader_app/lib/features/security/vault_screen.dart`;
`video_downloader_app/lib/main.dart`

DEPENDENCIES: Process termination timing; filesystem flush/rename behavior;
Vault staging cleanup; startup recovery; Vault listing and action routing.

STATUS: NEEDS_MANUAL_VERIFICATION



\## Flow PBUX-FLOW-012 — Subscription and rewarded-access acquisition lifecycle



STATUS: AUDITED



Journey traced: Settings Pro status card, shared Pro affordance and gated
quality/batch action -> Subscription loading, unavailable, error and retry ->
package selection and billing disclosure -> purchase success, cancellation and
failure -> restore success/no-purchase/failure -> rewarded-ad availability,
dismissal, grant and persisted one-video pass -> entitlement propagation back
to the initiating action -> active recurring/lifetime status and management ->
close/Back, startup and relaunch reconciliation. Existing PBUX-009 was extended
for the acquisition screen's provisional entitlement state. The existing paid
benefits `NEEDS_MANUAL_VERIFICATION` store/ad/device row remains the record for
sandbox purchase, refund/revocation, management and rewarded-ad runtime evidence
and was not duplicated as a new finding.



ID: PBUX-053

SEVERITY: P1

TYPE: HIDDEN_PRODUCTION_CAPABILITY / UNREACHABLE_SUBSCRIPTION_MANAGEMENT

FLOW: Subscription and rewarded-access acquisition lifecycle

ENTRY_POINT: Active recurring Pro subscriber -> Settings -> Pro member card ->
attempt to view status or manage/cancel the subscription

EXPECTED: The active-Pro status card remains an entry point to subscription
details and the store-management action. A recurring subscriber can reach
Manage subscription after purchase and on later app sessions.

ACTUAL: Settings marks the Pro member card non-button, disabled and untappable.
Other shared Pro affordances are hidden once `isPro` is true, and purchase
success immediately closes Subscription. The only production Manage
subscription control exists inside Subscription and renders only for an active
recurring subscriber, leaving that control unreachable precisely when it is
applicable.

EVIDENCE: `settings_sections.dart` lines 195-321 sets the card's semantic
`button` and `enabled` flags to `!isPro`, assigns `onTap: isPro ? null :
onUpgrade`, and routes only Free users to `/subscription`. `no_ads_button.dart`
lines 11-20 removes the shared Pro action for paid users.
`subscription_screen.dart` lines 64-82 pops immediately after purchase, while
lines 307-329 is the only production UI that conditionally exposes Manage
subscription for `hasActiveRecurringSubscription`. Production search finds no
other caller of `_manageSubscription()` or `openSubscriptionManagement()`.

AFFECTED_FILES: `video_downloader_app/lib/features/settings/settings_sections.dart`;
`video_downloader_app/lib/features/settings/subscription_screen.dart`;
`video_downloader_app/lib/widgets/no_ads_button.dart`;
`video_downloader_app/lib/services/purchase_service.dart`

DEPENDENCIES: Paid entitlement propagation; Settings Pro card; recurring versus
lifetime access type; RevenueCat management URL; external store application;
post-purchase navigation.

STATUS: OPEN



ID: PBUX-054

SEVERITY: P1

TYPE: DEAD_RETRY / UNRECOVERABLE_INITIALIZATION_FAILURE

FLOW: Subscription and rewarded-access acquisition lifecycle

ENTRY_POINT: Cold launch -> RevenueCat configuration or initial customer-info
request throws -> later open Subscription -> package error -> Retry

EXPECTED: A transient billing initialization failure produces a recoverable
error. Retry starts a fresh initialization/customer-info/offerings attempt so
purchase and restore can recover without requiring an app restart.

ACTUAL: `PurchaseService` stores initialization in one final Future. If that
Future completes with an error, every later offerings, purchase, restore and
management call awaits the same permanently failed Future. Subscription's
visible Retry calls `getOfferings()` on the same provider instance, so it can
only reproduce the failure; the entire paid acquisition lifecycle remains
unavailable until process restart.

EVIDENCE: `purchase_service.dart` lines 12-19 creates the single final
`_initialization` Future. `_init()` at lines 48-62 has no recovery/reset path,
and `getOfferings()`, management, purchase and restore all await that same Future
at lines 69-130. `main.dart` lines 105-112 retains the provider container and
only logs startup initialization failure. `subscription_screen.dart` lines
36-47 wires both initial load and `_StatusMessage` Retry back to
`getOfferings()` without recreating or reinitializing the service.

AFFECTED_FILES: `video_downloader_app/lib/services/purchase_service.dart`;
`video_downloader_app/lib/features/settings/subscription_screen.dart`;
`video_downloader_app/lib/features/settings/providers/settings_providers.dart`;
`video_downloader_app/lib/main.dart`

DEPENDENCIES: RevenueCat SDK configuration and customer-info request; transient
network/store failures; provider lifetime; package loading; purchase, restore
and management operations; app process restart.

STATUS: OPEN



ID: PBUX-055

SEVERITY: P2

TYPE: INCORRECT_FAILURE_CLOSE_BEHAVIOR / MISSING_ACTIONABLE_RETRY

FLOW: Subscription and rewarded-access acquisition lifecycle

ENTRY_POINT: Subscription -> selected package -> Continue when purchase fails,
or Restore purchases when restore throws

EXPECTED: A purchase or restore failure keeps the acquisition screen and
selection available, explains the failure, and provides an immediate retry or
alternative action. User cancellation remains a clean cancellation outcome.

ACTUAL: Purchase cancellation and all purchase failures collapse to `false`.
Subscription shows the same not-completed message and then always pops with
`false`. Restore likewise shows its result/failure snackbar and always pops,
including after an exception. Genuine failures therefore discard the selected
package and all on-screen recovery actions; retry requires finding and entering
Subscription again, while cancellation is not represented separately.

EVIDENCE: `purchase_service.dart` lines 109-121 distinguishes cancellation only
for logging but returns `false` for both cancellation and other platform
failures. `subscription_screen.dart` lines 51-83 maps every false/exception to
one failure branch and pops after the snackbar. Lines 86-104 always pops after
restore whether it succeeded, found nothing or caught a failure. Required UX
principles in `DESIGN.md` lines 89-93 require actionable errors, recovery from
expected failure and deliberate meaningful-action feedback.

AFFECTED_FILES: `video_downloader_app/lib/services/purchase_service.dart`;
`video_downloader_app/lib/features/settings/subscription_screen.dart`;
`video_downloader_app/lib/l10n/app_en.arb`

DEPENDENCIES: RevenueCat cancellation/error classification; selected package;
route result to Settings, Quality Picker or Batch Download; snackbar lifetime;
purchase/restore retry.

STATUS: OPEN



\## Flow PBUX-FLOW-013 — Theme and language preference lifecycle



STATUS: AUDITED



Journey traced: Settings entry -> System/Light/Dark selector or language sheet
with the five supported locales -> selection callbacks -> shared providers ->
MaterialApp theme/locale and Intl locale propagation -> sheet dismissal,
Back/reopen Settings -> saved preference hydration on relaunch -> storage
failure and overlapping theme operations. The existing PBUX-003 remains the
record for named Settings entry points resolving through the wrong nested
navigator. No additional production preference writer was found. System mode
is passed directly to MaterialApp; the language sheet's Back/barrier dismissal
does not invoke a preference write. These are STATIC observations, not device
verification. Existing visual/theme/locale parity items were not re-audited.



ID: PBUX-056

SEVERITY: P2

TYPE: SILENT_PREFERENCE_STORAGE_FAILURE / INCORRECT_SAVED_STATE / MISSING_RECOVERY

FLOW: Theme and language preference lifecycle

ENTRY_POINT: Settings -> choose a theme or language while preference storage
rejects/fails a write; or relaunch when saved preference loading fails

EXPECTED: Selected preferences persist across relaunch as described by the
Settings theme/language contracts. Storage failure is distinguishable from a
successful saved selection and offers retry without silently abandoning the
user's choice. Failed restoration does not silently masquerade as the saved
preference.

ACTUAL: Theme changes publish their new state before the file write, with no
rollback, catch or failure feedback; the selector discards the returned Future.
A failed save therefore appears applied but is not durably saved. Language
selection closes its sheet immediately without awaiting the save. The provider
ignores the boolean result from `setString()`, so a rejected write still changes
both locale state and Intl's default locale. A thrown language-storage error
instead leaves the previous language after closing, with no explanation or
retry in the sheet. Both startup loaders also expose defaults immediately and
have no error handling/retry state for a failed read, leaving System theme or
Vietnamese in place without explaining why the saved preference was not loaded.

EVIDENCE: `theme_provider.dart` lines 10-27 launches the unhandled asynchronous
read and initially returns System; lines 30-41 publishes `state` before awaiting
the write. `settings_service.dart` lines 122-131 directly performs fallible
path/file reads and writes. `settings_sections.dart` lines 449-454 passes
`setMode()` through a void change callback with no pending/error UI.
`locale_provider.dart` lines 18-34 launches a detached, unhandled load with a
Vietnamese default; lines 37-41 awaits `setString()` but ignores its boolean
result and then changes Intl/state. `settings_screen.dart` lines 396-410 calls
`setLocale()` without awaiting it and immediately pops the sheet.
`app.dart` lines 45-55 applies both provider values globally. The PROJECT.md
Settings theme/language rows describe persistence, and DESIGN.md's required UX
principles require actionable errors, recovery and understandable state.

AFFECTED_FILES: `video_downloader_app/lib/core/providers/theme_provider.dart`;
`video_downloader_app/lib/core/providers/locale_provider.dart`;
`video_downloader_app/lib/services/settings_service.dart`;
`video_downloader_app/lib/features/settings/settings_sections.dart`;
`video_downloader_app/lib/features/settings/settings_screen.dart`;
`video_downloader_app/lib/app.dart`

DEPENDENCIES: Application-documents `.theme_mode` file; SharedPreferences
`app_locale`; preference read/write results; Intl default locale; MaterialApp
theme and localization; selection feedback, sheet dismissal and relaunch.

STATUS: OPEN



ID: PBUX-057

SEVERITY: P2

TYPE: PREFERENCE_OPERATION_ORDERING_RISK / STALE_THEME_STATE

FLOW: Theme and language preference lifecycle

ENTRY_POINT: Choose a theme before a slow initial theme read finishes, or
rapidly select different themes while earlier saves are still in flight ->
reopen Settings or relaunch

EXPECTED: The latest explicit theme choice wins over older hydration and save
operations. The selected theme and the value restored on relaunch remain
consistent.

ACTUAL: The startup loader assigns its resolved theme whenever the notifier is
mounted, without checking whether the user has already selected a newer value.
Theme changes also launch independent writes to the same `.theme_mode` file;
the selector remains enabled and there is no sequencing or latest-operation
guard. A late read can overwrite the current selection, and overlapping saves
can leave a persisted value that does not represent the last tap. Static code
establishes the unguarded ordering, but the actual visible reversal or saved
value depends on filesystem/startup timing and requires runtime evidence.

EVIDENCE: `theme_provider.dart` lines 10-27 starts `_load()` without awaiting it
and checks only `_isMounted` before applying the result. Lines 30-41 immediately
sets each new theme and independently awaits its write, with no revision or
serialization. `settings_service.dart` lines 128-131 resolves and writes the
same file for every invocation. `settings_sections.dart` lines 449-454 discards
the Future, and lines 632-634 keeps every theme option tappable during saves.

AFFECTED_FILES: `video_downloader_app/lib/core/providers/theme_provider.dart`;
`video_downloader_app/lib/services/settings_service.dart`;
`video_downloader_app/lib/features/settings/settings_sections.dart`

DEPENDENCIES: Initial preference-read latency; repeated theme selections;
asynchronous file-write ordering; shared theme state and relaunch hydration.
Manual check: delay initial theme loading and change the selection, then try
rapid alternating selections with slow storage and compare the final selected
theme with the theme restored after relaunch.

STATUS: NEEDS_MANUAL_VERIFICATION



\## Flow PBUX-FLOW-014 — Paste Link preview and download handoff



STATUS: AUDITED



Journey traced: ordinary Paste Link, root clipboard/share and supplied URL/path
entry -> clipboard fill or local picker -> HTTPS/DNS/legal validation -> keyed
WebView preview -> DOM/request media detection -> page metadata and navigation
-> loading, error, retry, no-media and Change Link -> preview/direct playback
and Quality Picker -> queue-start result and View progress -> Back/cancel and
late callbacks. Existing PBUX-003 covers nested named-route entry failures;
PBUX-008 was extended for Paste Link's unknown-quality gating, and PBUX-023 for
the picker/share variants of the already-known local-to-network routing defect.
Existing quality, permission, queue and playback findings remain dependencies,
not re-audited flows. The approved PROJECT.md P1 Paste Link contract explicitly
requires truthful source information and invalid/network/retry/cancel states.
Real-site extraction and playable-preview/device checks already queued remain
separate; no Figma or visual-parity re-audit was performed.



ID: PBUX-058

SEVERITY: P1

TYPE: INVISIBLE_VALIDATION_ERROR / UNHANDLED_NETWORK_FAILURE

FLOW: Paste Link preview and download handoff

ENTRY_POINT: Paste Link -> submit empty, malformed or disallowed input, or a
valid-looking HTTPS URL while DNS resolution fails/offline

EXPECTED: Invalid input produces visible correction feedback at the entry
field. Network validation exposes a pending state, ends with an actionable
error and allows retry or cancellation, as required by the approved Paste Link
flow. The action must not appear inert.

ACTUAL: The policy-error catch updates only `_resolution`; `_resolvedUrl` stays
null, and that branch renders only link entry, never the resolution/error card.
The field has no validation-error binding, so the recorded error is invisible.
DNS lookup exceptions are not NetworkDestinationException and escape the only
catch. Loading state is set only after validation succeeds, leaving the entry
and Resolve button active with no progress or cancel control during lookup.

EVIDENCE: `paste_and_download_screen.dart` lines 102-131 awaits destination
validation, catches only NetworkDestinationException, and sets `_resolvedUrl`
only on success. Lines 269-311 provides no error binding; lines 330-332 renders
only link entry when `_resolvedUrl == null`. `_buildResolutionCard()` is mounted
only in the preview branch (line 444). `network_destination_policy.dart` lines
24-47 performs `InternetAddress.lookup()` without translating SocketException
into the exception type the screen catches.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/paste_and_download_screen.dart`;
`video_downloader_app/lib/features/downloads/paste_link_controller.dart`;
`video_downloader_app/lib/core/security/network_destination_policy.dart`

DEPENDENCIES: URL entry; HTTPS/public-destination policy; DNS lookup; controller
versus widget visibility state; loading, validation, cancellation and retry UI.

STATUS: OPEN



ID: PBUX-059

SEVERITY: P1

TYPE: STALE_MEDIA_CONTEXT / WRONG_DOWNLOAD_SOURCE / INCORRECT_RETRY_STATE

FLOW: Paste Link preview and download handoff

ENTRY_POINT: Resolve page A and detect media -> follow an in-preview link or
redirect to page B -> inspect source, retry, or choose Download

EXPECTED: Displayed source, title, thumbnail and downloadable media refer to
the currently previewed page. Navigation clears prior-page candidates and
success/error state; retry targets the same page whose context the UI displays.

ACTUAL: The preview has no navigation-start or visited-URL state handler. The
allowed-navigation callback does not update the resolution; onLoadStop ignores
its URL and only merges metadata. The controller retains the initial pageUrl
and appends media across page changes. Page B can therefore show A's source
host/Referer and old candidate URLs alongside B's metadata, permitting a
download of the wrong page's media. Retry restarts the controller using A's
pageUrl but reloads the WebView's current page B. A prior downloadStarted or
error status is also retained by pageLoaded; after success, addMediaUrl rejects
new candidates until the user explicitly changes the link.

EVIDENCE: `paste_and_download_screen.dart` lines 388-433 handles load-stop and
allowed navigation without resetting/updating pageUrl or media; no onLoadStart
or onUpdateVisitedHistory callback is provided. Lines 209-215 resets state to
its stored URL but calls `reload()` on the current WebView. `paste_link_controller.dart`
lines 40-80 retains pageUrl/media, preserves error/downloadStarted on metadata
load and ignores media after downloadStarted. Lines 120-133 derives all formats
and Referer from that accumulated state. The Download action consumes it at
`paste_and_download_screen.dart` lines 489-503.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/paste_and_download_screen.dart`;
`video_downloader_app/lib/features/downloads/paste_link_controller.dart`

DEPENDENCIES: In-preview navigation/redirects; current WebView URL; page-scoped
candidate lifecycle; source host and replay Referer; retry and success state.

STATUS: OPEN



ID: PBUX-060

SEVERITY: P1

TYPE: LATE_ASYNC_STATE_TRANSITION / CANCELLED_REQUEST_CONTAMINATION

FLOW: Paste Link preview and download handoff

ENTRY_POINT: Start resolution or media inspection with delayed DNS/metadata ->
submit another URL, Change Link, cancel, or leave the Paste Link route

EXPECTED: Only the latest active resolution may publish a preview, metadata or
media candidates. Cancel/Change Link invalidates outstanding work, and leaving
the route prevents later state changes against disposed objects.

ACTUAL: No resolution generation or active-controller identity is captured.
`_resolveLink()` publishes its original URL after validation without a mounted
or latest-request check on the success path. Candidate inspection and metadata
capture check only mounted, so older work may mutate a different resolution
while the screen remains open. Change Link resets visible state but does not
invalidate outstanding futures; cancel waits for stopLoading and then resets
without checking whether a newer operation began. Late results can replace a
new selection, attach old media to it, or attempt updates after Back. The
unguarded paths are static evidence; reproducible visible timing needs runtime
verification rather than assuming a particular DNS/WebView schedule.

EVIDENCE: `paste_and_download_screen.dart` lines 102-131 lacks an operation token
and post-validation mounted check before success mutation. Lines 134-179 awaits
DNS/title/JavaScript then applies results based only on mounted. Lines 217-225
stop/reset without invalidating pending operations. Lines 68-72 disposes the
notifiers while those futures can remain outstanding. The controller mutation
methods accept no source URL/generation to reject obsolete callbacks.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/paste_and_download_screen.dart`;
`video_downloader_app/lib/features/downloads/paste_link_controller.dart`

DEPENDENCIES: DNS and WebView callback timing; multiple submissions; notifier
disposal; controller ownership; Change Link/cancel/Back. Manual check: delay
validation or media inspection, replace/close the resolution, then release the
old result and verify neither the new page nor disposed state is mutated.

STATUS: NEEDS_MANUAL_VERIFICATION



ID: PBUX-061

SEVERITY: P2

TYPE: INCORRECT_HTTP_ERROR_STATE / MISLEADING_PREVIEW_READY

FLOW: Paste Link preview and download handoff

ENTRY_POINT: Resolve a public HTTPS page that returns an HTTP error such as
403, 404 or 500 with a rendered response body

EXPECTED: A failed main-frame HTTP response is presented as a page-load error
with retry/change-link recovery, not a successful playable preview or an
unsupported-media result.

ACTUAL: The preview registers onReceivedError but no HTTP-response-error
handler. Its onLoadStop path unconditionally captures metadata and calls
pageLoaded(), which promotes a media-empty resolution to previewReady. A
rendered HTTP error page can consequently tell the user to play a preview or
report no media instead of explaining the load failure. Confirm the installed
WebView's main-frame error/load-stop callback behavior on Android/iOS before
calling this a device-verified failure.

EVIDENCE: `paste_and_download_screen.dart` lines 388-403 handles ordinary
main-frame load errors and unconditional load-stop metadata capture, with no
onReceivedHttpError callback anywhere in the preview configuration. Lines
162-179 forwards metadata without response status. `paste_link_controller.dart`
lines 40-55 maps media-empty pageLoaded to previewReady; the preview UI at
`paste_and_download_screen.dart` lines 545-568 instructs playback/detection.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/paste_and_download_screen.dart`;
`video_downloader_app/lib/features/downloads/paste_link_controller.dart`

DEPENDENCIES: Main-frame HTTP status; platform WebView error/load-stop callbacks;
previewReady/no-media classification. Manual check: open known 403/404/500 pages
with HTML bodies and inspect the resolution status and retry feedback.

STATUS: NEEDS_MANUAL_VERIFICATION



ID: PBUX-062

SEVERITY: P1

TYPE: WRONG_NAVIGATION_DESTINATION / INCONSISTENT_PROGRESS_HANDOFF

FLOW: Paste Link preview and download handoff

ENTRY_POINT: Root clipboard/share entry -> Paste Link preview -> Quality Picker
-> enqueue download -> View progress in the started snackbar

EXPECTED: View progress reveals the Downloads screen containing the new task,
including when the originating Paste Link screen is above the main shell.

ACTUAL: Queue success pops only the quality sheet. Paste Link stays pushed
above MainShell and changes its card to downloadStarted. The snackbar action
only sets the shell tab index to Downloads; it never pops/replaces the root
Paste Link route. Changing a tab underneath that route cannot reveal Downloads,
so the promised destination remains covered until the user independently goes
Back. The callback also retains the quality sheet's WidgetRef after its pop;
its lifetime does not provide a reliable navigation owner for the later action.

EVIDENCE: `main_shell.dart` lines 127-159 and 260-272 pushes Paste Link from the
root-shell context; `app.dart` lines 69-73 creates a separate MaterialPageRoute.
`quality_picker_sheet.dart` lines 151-175 pops only itself and wires View progress
only to `ref.read(tabIndexProvider.notifier).setIndex(1)`. `main_shell.dart`
lines 420-443 applies that index inside the shell's IndexedStack.
`paste_and_download_screen.dart` lines 228-244 only updates the resolution after
the sheet returns; its started card at lines 530-545 offers Change Link without
leaving the covering route.

AFFECTED_FILES: `video_downloader_app/lib/features/downloads/widgets/quality_picker_sheet.dart`;
`video_downloader_app/lib/features/downloads/paste_and_download_screen.dart`;
`video_downloader_app/lib/main_shell.dart`;
`video_downloader_app/lib/app.dart`

DEPENDENCIES: Root versus nested navigator ownership; quality-sheet disposal;
snackbar action lifetime; shell tab index; post-enqueue feedback.

STATUS: OPEN



\## Flow PBUX-FLOW-015 — Browser history lifecycle



STATUS: AUDITED



Journey traced: Browser page-load recording -> persisted history hydration ->
Browser History entry -> loading/error/empty/populated list and visit context ->
reopen a URL in the active tab -> swipe/remove -> clear-all confirmation,
Cancel/Back, pending, persistence failure/retry and success -> reopen/relaunch.
Settings -> Clear browsing history uses the same HistoryClearDialog and
historyProvider.clear(), so its destructive scope and failure behavior were
compared directly. Successful writes precede published deletion state; both
clear dialogs block duplicate submission/dismissal while pending and retain
failure for retry. PBUX-003 remains the ordinary named-route entry blocker;
PBUX-005 was extended for History's stale-controller reopen dependency. The
audited history store is `browser_history_v1`, not the separate download-history
store in HistoryBookmarksService. This was STATIC inspection only; no tests,
runtime launch, Figma inspection or visual-parity re-audit was performed.



ID: PBUX-063

SEVERITY: P1

TYPE: HISTORY_HYDRATION_LOSS / SILENT_PERSISTED_DATA_REPLACEMENT

FLOW: Browser history lifecycle

ENTRY_POINT: Relaunch with saved browsing history -> visit a page before opening
History or otherwise initializing historyProvider

EXPECTED: The first new visit is added to the hydrated saved history. Loading
must not be treated as an empty collection or overwrite prior visits.

ACTUAL: Browser's page-load callback obtains the history notifier and immediately
calls add(). The notifier's build is asynchronous, but add() reads
`state.value ?? []` synchronously without awaiting hydration. On this first-use
path the snapshot is empty, so it constructs and persists a list containing
only the new visit, replacing the previously saved history. A later completion
of the loader cannot repair the list already captured for that write; its
timing may additionally make the current screen differ from persisted state.

EVIDENCE: `browser_screen.dart` lines 400-409 reads the notifier and invokes
add directly after page load. `history_provider.dart` lines 39-49 loads saved
history asynchronously; lines 63-93 constructs the new list from the currently
available value with no initialization barrier. `_save()` at lines 51-60 writes
that full list to `browser_history_v1`. Production historyProvider references
are limited to Browser's add callback, History and Settings clear; app startup
does not preload it before this first visit.

AFFECTED_FILES: `video_downloader_app/lib/features/browser/providers/history_provider.dart`;
`video_downloader_app/lib/features/browser/browser_screen.dart`

DEPENDENCIES: AsyncNotifier first-use hydration; SharedPreferences
`browser_history_v1`; Browser page-load callback; full-list persistence; relaunch.

STATUS: OPEN



ID: PBUX-064

SEVERITY: P1

TYPE: CONCURRENT_HISTORY_MUTATION / DELETED_ENTRY_RESURRECTION

FLOW: Browser history lifecycle

ENTRY_POINT: Remove two different history entries while a save is pending, or
clear history from either entry point while a Browser visit save is in flight

EXPECTED: Each successful mutation is applied to the latest committed history.
After deletion is confirmed, another in-flight operation must not restore the
removed old entries or silently discard an unrelated visit/removal.

ACTUAL: add() and remove() independently snapshot the current state; state is
not updated until the asynchronous full-list save completes. There is no shared
mutation queue or revision check, and row actions remain enabled. Two removals
can both start from [A, B] and save [B] and [A], restoring one deleted entry.
An add snapshot taken before clear can likewise save old entries after the
clear-success message. Dialog-local pending state does not serialize these
provider operations or background page-load recording. The risk is established
statically; actual storage/callback interleaving needs manual verification.

EVIDENCE: `history_provider.dart` lines 51-60 awaits persistence before publishing
state, while lines 63-103 independently computes and saves each mutation.
`history_screen.dart` lines 243-244 and 287-292 keeps per-row remove callbacks
available with no shared pending guard. `browser_screen.dart` lines 406-409
invokes add without awaiting completion. History clear (lines 124-140) and
Settings clear (`settings_screen.dart` lines 153-170) await only their own clear
operation, not other mutations.

AFFECTED_FILES: `video_downloader_app/lib/features/browser/providers/history_provider.dart`;
`video_downloader_app/lib/features/browser/history_screen.dart`;
`video_downloader_app/lib/features/browser/browser_screen.dart`;
`video_downloader_app/lib/features/settings/settings_screen.dart`

DEPENDENCIES: Full-list snapshot/write ordering; SharedPreferences latency;
cross-row actions; Browser page-load callbacks; clear-history success feedback.
Manual check: delay writes, remove different rows or overlap add with clear,
then inspect both the current list and its value after relaunch.

STATUS: NEEDS_MANUAL_VERIFICATION



ID: PBUX-065

SEVERITY: P2

TYPE: FALSE_EMPTY_HISTORY / MISSING_LOAD_RECOVERY

FLOW: Browser history lifecycle

ENTRY_POINT: Open History with malformed saved JSON or one invalid history
record; alternatively encounter a preference-loading error

EXPECTED: Unreadable history is distinguishable from a genuinely empty list.
One invalid record must not silently hide all valid visits or make a later
ordinary visit overwrite the unreadable store without a recovery decision.

ACTUAL: Any JSON/list/record/date parse error causes build() to return an empty
successful list. History displays its ordinary empty message; the original
stored bytes remain until a later add saves a replacement list. No error or
recovery state explains that existing visits could not be loaded. Errors that
escape before parsing have only a text error surface, with no user-selected
reload action in History.

EVIDENCE: `history_provider.dart` lines 25-30 requires valid fields and a parseable
visitedAt; lines 43-48 catches failure anywhere in the full conversion and
returns []. Lines 51-60 and 63-93 subsequently saves a full replacement list.
`history_screen.dart` lines 180-209 shows only a text error or the normal empty
message, with no retry/recovery action. This differs from the stored-data and
actionable error expectations in PROJECT.md and DESIGN.md.

AFFECTED_FILES: `video_downloader_app/lib/features/browser/providers/history_provider.dart`;
`video_downloader_app/lib/features/browser/history_screen.dart`

DEPENDENCIES: Saved history schema; JSON and DateTime parsing; load error versus
empty state; full-list replacement; explicit history reload/recovery.

STATUS: OPEN



ID: PBUX-066

SEVERITY: P2

TYPE: MISSING_VISIT_CONTEXT / APPROVED_HISTORY_BEHAVIOR_MISMATCH

FLOW: Browser history lifecycle

ENTRY_POINT: Open populated History containing visits from different days,
including repeated visits to the same title/URL

EXPECTED: The approved Today/Yesterday/date grouping exposes when entries were
visited, allowing the user to locate a prior visit before reopening or removing
it.

ACTUAL: History renders one flat list containing only title and URL. It never
reads visitedAt, renders a date, or builds the recorded date groups. Repeated
visits on different days are indistinguishable except by position, materially
reducing the temporal context promised by the history capability. This is a
missing information/behavior finding, not a visual-style parity finding.

EVIDENCE: PROJECT.md's Browser/History state records explicitly preserve date
grouping and Today/Yesterday labels. `history_provider.dart` lines 5-30 stores
visitedAt, but `history_screen.dart` lines 211-318 renders a flat ListView with
only title/URL at lines 250-269; no visitedAt or date-group reference exists in
that screen. `app_en.arb` lines 159-160 defines Today and Yesterday labels that
the production History screen does not consume.

AFFECTED_FILES: `video_downloader_app/lib/features/browser/history_screen.dart`;
`video_downloader_app/lib/features/browser/providers/history_provider.dart`;
`video_downloader_app/lib/l10n/app_en.arb`

DEPENDENCIES: Persisted visitedAt; chronological visit context; localized date
group labels; identification of entries for reopen/remove.

STATUS: OPEN



\## Flow PBUX-FLOW-016 — Bookmark save and reopen lifecycle

STATUS: AUDITED

Journey traced: current Browser tab -> menu -> Add bookmark -> initial title,
blank-name validation, root/existing-folder selection -> Cancel/Back or Save ->
service duplicate check and bookmarks_v2 persistence -> provider refresh ->
Bookmarks root/folder loading/error/empty/populated list -> folder navigation ->
open saved URL in Browser and dismiss Bookmarks. Successful unique saves await
storage in the notifier before refreshing its shared list; titles are trimmed,
blank titles keep the sheet open, and Cancel performs no write. The list filters
by parentId and sorts folders first then titles. No permission, Pro/reward or
download/media conversion gate belongs to this URL-bookmark operation.

PBUX-003 already covers the broken ordinary Manage bookmarks named-route entry;
the downstream real Bookmarks route was inspected without claiming it is
reachable through that entry. PBUX-005 was extended for the identical stale
global-controller reopen path. Browser page-load failures remain PBUX-006.
Folder creation and existing bookmark/folder mutation actions were not audited
beyond their role as existing destinations. STATIC inspection only; no tests,
runtime launch, Figma inspection or visual/device-parity re-audit. The records
below concern product behavior, not unfinished UI migration work.

ID: PBUX-067

SEVERITY: P1

TYPE: PREMATURE_SUCCESS / SAVE_FAILURE_RECOVERY

FLOW: Bookmark save and reopen lifecycle / Bookmark folder lifecycle

ENTRY_POINT: Browser -> Add bookmark -> enter title/select folder -> Save;
Bookmarks -> Create folder -> Create; folder/bookmark options -> Rename -> Save;
bookmark options -> Edit URL -> Save

EXPECTED: Saved feedback represents a persisted bookmark. A failed save retains
the user's input and offers understandable retry instead of claiming success.
The same persistence-before-success contract applies to creating/renaming folders.

ACTUAL: The callback discards the addBookmark Future, immediately closes the
sheet and displays Saved. The service can reject persistence, but neither the
callback nor notifier catches and presents that failure. The bookmark can be
absent despite success feedback, with the form/input already dismissed and no
save-failure retry state. There is no pending-save state or submission guard.
Folder Create and Rename repeat this pattern: they discard the mutation Future,
close the input dialog and announce Created/Name updated even if persistence
fails. The resulting folder can be missing or retain its old name.
Bookmark Rename and Edit URL use the same unawaited update pattern, including
URL updated feedback even if the stored URL was not changed.

EVIDENCE: `browser_tabs.dart` lines 624, 649-651 and 2804-2818 uses a void save
callback and unawaited notifier call followed by pop/SnackBar.
`bookmarks_provider.dart` lines 10-13 awaits service persistence before publishing
the refreshed list. `history_bookmarks_service.dart` lines 201-207 throws when
setString rejects the write. This proves the failure-handling mismatch, not that
a device storage failure was reproduced.
`bookmarks_screen.dart` lines 513-570 and 573-637 validates/trims form input but
uses void callbacks without pending/error states. Lines 753-772 and 889-904
discard addBookmark/updateBookmark Futures before closing and showing success;
`bookmarks_provider.dart` lines 20-23 awaits the update write before list refresh.
`bookmarks_screen.dart` lines 909-925 discards the URL update Future, closes and
announces success; lines 640-725 provides validation but no pending/error state.

AFFECTED_FILES: `video_downloader_app/lib/features/browser/browser_tabs.dart`;
`video_downloader_app/lib/features/browser/bookmarks_screen.dart`;
`video_downloader_app/lib/features/browser/providers/bookmarks_provider.dart`;
`video_downloader_app/lib/services/history_bookmarks_service.dart`

DEPENDENCIES: SharedPreferences write result; shared bookmarksProvider refresh;
localized save/create/rename feedback; bookmark and folder form/input lifetime.

STATUS: OPEN

ID: PBUX-068

SEVERITY: P2

TYPE: LOADING_STATE_AS_EMPTY / MISSING_SAVE_DESTINATIONS

FLOW: Bookmark save and reopen lifecycle

ENTRY_POINT: Relaunch with existing bookmark folders -> first Add bookmark

EXPECTED: Existing folders become selectable when loading completes; loading or
failure must not silently present them as nonexistent.

ACTUAL: Opening the sheet reads bookmarksProvider once. AsyncLoading/AsyncError
is converted into an empty folder list, captured by the sheet. The provider's
first build is asynchronous and Browser does not preload/watch it. On first
use, the sheet therefore offers only root even when folders are saved; it does
not update after hydration. Cancel and reopen is required to obtain the loaded
destinations, with no guidance explaining that detour.

EVIDENCE: `browser_tabs.dart` lines 2777-2787 snapshots only AsyncData and otherwise
uses an empty list; lines 2798-2803 supplies that snapshot. Lines 631-636 and
712-736 store only selectedFolderId and render widget.folders with no provider
subscription/loading/retry. `bookmarks_provider.dart` lines 4-8 initializes
asynchronously. Targeted production references show its only UI consumers are
this read and BookmarksScreen's watch at `bookmarks_screen.dart` line 977.

AFFECTED_FILES: `video_downloader_app/lib/features/browser/browser_tabs.dart`;
`video_downloader_app/lib/features/browser/providers/bookmarks_provider.dart`

DEPENDENCIES: Saved folder hydration; existing folder selection; sheet lifetime.

STATUS: OPEN

ID: PBUX-069

SEVERITY: P2

TYPE: SILENT_NO_OP / MISLEADING_SUCCESS

FLOW: Bookmark save and reopen lifecycle

ENTRY_POINT: Revisit a saved URL -> Add bookmark -> choose a different title or
folder -> Save

EXPECTED: Duplicate handling explains the existing bookmark and whether the
requested title/location was applied; it must not claim an ignored save succeeded.
This does not prescribe allowing duplicates or automatically moving old items.

ACTUAL: Exact matching URLs are silently ignored across all folders. The sheet
still closes and reports Saved although neither the entered title nor selected
destination is applied. The user cannot find the supposedly saved item in the
chosen folder when it was already bookmarked elsewhere.

EVIDENCE: `history_bookmarks_service.dart` lines 122-133 returns without mutation
for any non-folder matching URL, without returning a duplicate outcome.
`bookmarks_provider.dart` lines 10-13 simply reloads the unchanged collection;
`browser_tabs.dart` lines 2804-2818 always dismisses and reports Saved.

AFFECTED_FILES: `video_downloader_app/lib/services/history_bookmarks_service.dart`;
`video_downloader_app/lib/features/browser/providers/bookmarks_provider.dart`;
`video_downloader_app/lib/features/browser/browser_tabs.dart`

DEPENDENCIES: Global URL deduplication; existing bookmark title/parentId; selected
save destination; distinct from PBUX-067's asynchronous storage failure.

STATUS: OPEN

ID: PBUX-070

SEVERITY: P1

TYPE: LOAD_FAILURE_AS_EMPTY / UNSAFE_RECOVERY_WRITE

FLOW: Bookmark save and reopen lifecycle

ENTRY_POINT: Load bookmarks_v2 containing an invalid record -> Bookmarks or Add
bookmark -> save a new URL

EXPECTED: A failed decode must not masquerade as a genuinely empty library or
permit a subsequent ordinary save to replace recoverable existing bookmarks.
Loading failures need an actionable recovery state.

ACTUAL: A decode/type/date error in any one record makes getBookmarks return []
for the entire collection, hiding valid sibling bookmarks and folders behind the
empty state. addBookmark uses that same loader, inserts the new item into [],
then overwrites bookmarks_v2 with that reduced list. Errors outside the parsing
catch instead reach a text-only error view without retry; the non-autoDispose
provider is not invalidated by simply reopening the screen.

EVIDENCE: `history_bookmarks_service.dart` lines 147-162 catches the whole map/
toList and returns []; lines 377-391 requires parsing createdAt and typed
metadata; lines 122-133 and 201-207 reads then replaces the whole stored list.
`bookmarks_provider.dart` lines 4-13, 26 has no load-error recovery.
`bookmarks_screen.dart` lines 300-317 renders errors as text only and lines
320-349 renders the returned [] as empty. No malformed on-device store was
observed; the stated conditional read/write behavior is established statically.

AFFECTED_FILES: `video_downloader_app/lib/services/history_bookmarks_service.dart`;
`video_downloader_app/lib/features/browser/providers/bookmarks_provider.dart`;
`video_downloader_app/lib/features/browser/bookmarks_screen.dart`

DEPENDENCIES: bookmarks_v2 decoding; BookmarkItem schema; whole-list save;
provider error lifetime. Separate store/root implementation from PBUX-065's
browser_history_v1 parser, with an additional destructive next-save consequence.

STATUS: OPEN

ID: PBUX-071

SEVERITY: P2

TYPE: INCONSISTENT_BACK_NAVIGATION

FLOW: Bookmark save and reopen lifecycle

ENTRY_POINT: Actual Bookmarks route -> existing folder -> nested folder ->
system Back versus app-bar Back

EXPECTED: Back through the displayed folder journey restores the parent before
leaving Bookmarks, consistently with the screen's own Back action.

ACTUAL: Folder navigation changes only local folderStack/currentFolderId. The
app-bar Back removes one folder level, but the screen has no route-pop handler
connected to that stack. System Back is therefore at risk of exiting the entire
Bookmarks route, losing the browsing location instead of returning to its parent.
Confirm actual Android back/gesture behavior on device; it was not executed here.

EVIDENCE: `bookmarks_screen.dart` lines 270-278 binds the app-bar arrow to
onBackFolder; lines 734-751 mutates the local stack without pushing folder routes;
lines 975-1009 returns BookmarksScreenView directly with no PopScope. The only
PopScope in this file is inside BookmarkDeleteDialog (line 53), not the browsing
screen. `app.dart` line 64 registers Bookmarks as a single route.

AFFECTED_FILES: `video_downloader_app/lib/features/browser/bookmarks_screen.dart`

DEPENDENCIES: Navigator/system Back dispatch; local folder stack; PBUX-003's
ordinary entry blocker. Manual check: open the real route with a nested folder,
compare toolbar Back and system Back, and confirm root Back returns to Browser.

STATUS: NEEDS_MANUAL_VERIFICATION

\## Flow PBUX-FLOW-017 — Bookmark folder lifecycle

STATUS: AUDITED

Journey traced: Bookmarks root/existing folder -> Create folder -> blank-name
validation, trimmed name, Cancel/Back and persistence -> parent-filtered list ->
enter new folder -> folder options Rename/Move/Delete -> name validation,
destination selection, pending/error/retry, descendant-delete confirmation and
resulting hierarchy/list state. Scope is the recorded folder lifecycle only;
individual bookmark Rename/Edit URL/Move/Delete remains the next flow.

Creation uses currentFolderId, and entering a folder records its ID in the local
navigation stack. Folder menus expose Rename/Move/Delete, not Edit URL. Rename
preserves ID/parentId/children; a successful move reconstructs the item with the
selected parentId (including null for root), retains other fields, and refreshes
the provider after persistence. Children stay attached by folder ID. Move excludes
the item and all descendant folders, disables the current destination and further
taps while pending, and offers failure feedback/retry while the sheet remains
mounted. Deletion explicitly warns that the folder and everything inside it are
permanently deleted, recursively collects descendants, then persists the removal.
The delete dialog blocks barrier dismissal, pending Back and repeat submission;
Cancel does not mutate, and errors retain the dialog for retry. The cache-related
failure in PBUX-074 qualifies this otherwise awaited delete path.

Dependencies retained without duplicate findings: PBUX-003 covers the ordinary
Manage bookmarks route blocker; PBUX-067 is extended for folder Create/Rename's
premature success; PBUX-070 covers shared load-error/empty-state risks; PBUX-071
covers folder system-Back handling. No permission, Pro/rewarded gate, media
conversion or physical-file deletion is part of folder organization: descendant
deletion removes bookmark records, not downloaded files. Evidence is STATIC
inspection of production callbacks, models, provider/service and the installed
preferences dependency. No tests, app/device launch, Figma inspection or migration
re-audit was performed. Existing visual/device parity items remain separate.

ID: PBUX-072

SEVERITY: P2

TYPE: AMBIGUOUS_DESTINATION / DEGRADED_FOLDER_ORGANIZATION

FLOW: Bookmark folder lifecycle

ENTRY_POINT: Create Work/Videos and Personal/Videos -> another folder's options
-> Move -> choose one of the Videos destinations

EXPECTED: The user can distinguish the destination branches and deliberately
select the intended folder. Nested folders with equal names are valid inputs;
their location must remain identifiable in the move journey.

ACTUAL: Move flattens all eligible folders into one alphabetized list showing
only their titles and identical folder icons. Distinct Videos folders therefore
appear as indistinguishable choices, with no parent path or drill-down before
selection. Each row immediately moves to a different hidden parentId. The user
cannot reliably choose Work/Videos versus Personal/Videos from this UI and must
inspect the hierarchy afterward to discover where the folder went.

EVIDENCE: `bookmarks_screen.dart` lines 539-562 validates only a nonempty trimmed
name; lines 753-767 records the selected currentFolderId without requiring globally
unique titles. `history_bookmarks_service.dart` lines 125-130 deduplicates URLs
only for non-folders. `BookmarkMoveSheet` at lines 154-181 renders only title/icon
and current-location state; lines 188-192 flattens/sorts folders and lines 229-234
passes folder.title and folder.id without ancestor context. This is an ambiguity
in a supported journey, not a requirement to forbid duplicate folder names.

AFFECTED_FILES: `video_downloader_app/lib/features/browser/bookmarks_screen.dart`

DEPENDENCIES: Nested folder creation; parentId hierarchy; same-named valid
destinations; immediate move-on-selection. Current/descendant exclusions remain
functional but do not distinguish other equal-title destinations.

STATUS: OPEN

ID: PBUX-073

SEVERITY: P2

TYPE: PENDING_DISMISSAL / LOST_OPERATION_OUTCOME

FLOW: Bookmark folder lifecycle

ENTRY_POINT: Folder options -> Move -> select destination -> dismiss the sheet
while persistence is pending -> storage completes or rejects the move

EXPECTED: Leaving pending work must not silently discard its eventual failure
or imply cancellation while the mutation continues. The user needs a dependable
completion/failure outcome and a way to recover if the folder was not moved.

ACTUAL: _isMoving disables destination taps but does not protect the route from
Back, drag or barrier dismissal. The awaited operation continues after dismissal;
the success callback returns when its sheet context is unmounted, and the error
handler also returns if unmounted. There is no retained operation/error state in
the provider. A dismissed pending move can therefore finish without its outcome
being communicated; a failed move loses the sheet's retry feedback entirely.

EVIDENCE: `bookmarks_screen.dart` lines 119-130 catches errors only while mounted;
lines 168-179 disables rows and line 218 shows pending progress, but lines 184-242
has no PopScope. `_showMoveDialog` at lines 932-971 uses the dismissible/draggable
modal defaults without pending-aware controls, awaits updateBookmark then returns
at line 962 if the sheet has unmounted. `bookmarks_provider.dart` lines 20-23 only
refreshes list data on success, with no retained pending/failure outcome.

AFFECTED_FILES: `video_downloader_app/lib/features/browser/bookmarks_screen.dart`;
`video_downloader_app/lib/features/browser/providers/bookmarks_provider.dart`

DEPENDENCIES: Modal route disposal/animation; persistence completion timing;
BookmarkMoveSheet lifecycle. Manual check: with a delayed move, dismiss via Back,
drag and barrier; check success/failure feedback and actual parentId after return.
The risky control flow is static; the observable device timing was not executed.

STATUS: NEEDS_MANUAL_VERIFICATION

ID: PBUX-074

SEVERITY: P1

TYPE: FALSE_DESTRUCTIVE_SUCCESS / PERSISTENCE_RETRY_BYPASS

FLOW: Bookmark folder lifecycle

ENTRY_POINT: Folder options -> Delete -> confirm -> storage rejects the write
-> error remains in dialog -> retry Delete

EXPECTED: Retrying a failed destructive write performs or verifies durable
removal before announcing success. A failed write's speculative cache must not
be treated as proof that the folder and descendants are already deleted.

ACTUAL: The installed legacy SharedPreferences implementation changes its Dart
cache before awaiting the platform write, with no rollback when that write fails.
The service throws on rejection, retaining the old provider list and showing
the delete error, but the preferences cache already lacks the removed subtree.
Retry reads that cache, sees no matching folder, and returns without another
write. The notifier then publishes the cached reduced list; the dialog closes
and reports Deleted even though retry never persisted anything. If the rejected
write did not reach durable storage, the folder/subtree returns on a fresh load.

EVIDENCE: Installed `shared_preferences` 2.5.5, `lib/src/shared_preferences_legacy.dart`
lines 129, 163-186 reads getString from _preferenceCache and updates that cache
before returning _store.setValue, with no failure rollback. The installed version
is resolved by `.dart_tool/package_config.json`. App
`history_bookmarks_service.dart` lines 147-149 reads that cached value, lines
165-170 returns successfully when the item is absent, lines 172-192 removes the
subtree, and lines 201-207 writes/throws without cache reload or reconciliation.
`bookmarks_provider.dart` lines 15-18 then publishes a fresh cached read;
`bookmarks_screen.dart` lines 31-46 permits retry after failure and lines 876-883
unconditionally closes/reports Deleted after the no-op retry returns. The
conditional cache/retry bug is statically established; no on-device write failure
or actual resurrection incident was claimed or reproduced.

AFFECTED_FILES: `video_downloader_app/lib/services/history_bookmarks_service.dart`;
`video_downloader_app/lib/features/browser/providers/bookmarks_provider.dart`;
`video_downloader_app/lib/features/browser/bookmarks_screen.dart`

DEPENDENCIES: Legacy SharedPreferences cache versus durable platform storage;
absent-item short circuit; awaited delete retry; descendant records. This is
distinct from PBUX-067's unawaited saves and PBUX-070's malformed-data loader.

STATUS: OPEN

\## Bookmark parent-journey coverage addendum (Flows 016–017)

STATUS: AUDITED

Under the revised major-journey boundary, the former proposed Flow 018 for
bookmark CRUD is withdrawn, not left as unaudited work. This supersedes the
earlier references to a later standalone bookmark-management flow. Existing
bookmark actions belong to the audited bookmark capability and share its state,
provider and storage boundary; the historical Flow 017 record is retained.

Already gathered STATIC evidence completes that dependent action trace: options
exposes Rename/Edit URL/Move/Delete for bookmarks; blank names/URLs remain open,
names are trimmed, and scheme-less domains gain HTTPS. Edit URL rejects empty
hosts and non-HTTP(S) schemes (`bookmarks_screen.dart` 640-725). Rename/URL edit
preserves item ID/parentId using copyWith; updates replace by ID and refresh the
shared list after storage. PBUX-067 now includes their unawaited success handling.
Reopening uses the updated row URL through the previously audited PBUX-005 path.
HTTP URLs accepted by the edit form remain subject to the HTTPS-only Browser
policy and PBUX-006's rejected-navigation recovery defect; no policy relaxation
is implied. Bookmark Move uses the same destination sheet/pending lifecycle as
folders (PBUX-072/073), with root represented explicitly by null parentId. Delete
uses the same confirmation/error/retry machinery (PBUX-074), but the non-folder
service branch removes only the selected ID, not siblings or downloaded files.
Cancel/Back before submission performs no mutation. No duplicate finding IDs or
independent CRUD flow are introduced for these shared paths.

\## Flow PBUX-FLOW-018 — Batch media discovery, selection and download

STATUS: AUDITED

Selected major journey: Browser page -> Download Options -> Batch Grabber ->
DOM scan -> empty/results -> individual/select-all/deselect-all selection ->
paid-Pro purchase/restore or cancel -> copyright/notification preparation ->
multiple persisted queue tasks -> existing Downloads/Files completion outcome.
This qualifies independently because it delivers a multi-item outcome with a
paid-only gate and partial-queue failure boundary, not another single-download
button. Browser/controller (003/005/006), individual download/queue/Files
(004–006) and acquisition (012) are already audited prerequisites and were
reused, not re-audited.

STATIC trace: scan collects video/audio/source/img elements, removes duplicate
URLs, blob/data and syntactically disallowed destinations. Results start
unselected; empty results disable select-all/download. A selected subset is
preserved when paid acquisition is cancelled. canUseBatchGrab requires isPro;
requestPurchase uses the paid-acquisition route, not the one-video-pass route.
Existing PBUX-009/054/055 cover entitlement initialization and acquisition
recovery. PBUX-011 now includes unguarded batch consent/notification preparation.
Consent cancellation queues nothing, although the selection sheet has already
closed. Accepted tasks use the existing queue's Wi-Fi/concurrency, progress,
pause/retry, final publication and library revision lifecycle; existing queue
findings continue to apply. No tests, runtime launch or Figma work was performed.

ID: PBUX-075

SEVERITY: P1

TYPE: MEDIA_TYPE_LOSS / WRONG_PUBLICATION_DESTINATION

FLOW: Batch media discovery, selection and download

ENTRY_POINT: Batch results -> select an audio or image item -> Download selected

EXPECTED: Each selected type retains appropriate file/publication handling;
an audio/image selection must not become a video task merely at queue handoff.

ACTUAL: The sheet displays audio/image icons from MediaItem.type, but queueing
discards type and creates every DownloadTask with default isAudioOnly=false.
Android default publication therefore selects MediaStore.Video and Movies/VidKit
for these audio/images too. Recognized extensions such as MP3/JPG can survive
naming, but do not change the publication collection; extensionless items also
default to MP4. Actual platform acceptance/rejection of mismatched MIME/collection
requires device evidence; the wrong type/collection selection is static.

EVIDENCE: `batch_grabber.dart` 4-8 and 79-91 defines classified media;
`batch_download_sheet.dart` 40-47 displays it. `browser_tabs.dart` 2725-2737
passes only id/url/title. `downloads_provider.dart` 101-114 defaults the flag and
481-484 passes it to finalizeDownload. `download_file_store.dart` 174-196 handles
naming; `android_media_store_service.dart` 22-27 passes the flag to the platform;
`MainActivity.kt` 208-217 selects Video/Movies whenever the flag is false.

AFFECTED_FILES: `video_downloader_app/lib/features/browser/browser_tabs.dart`;
`video_downloader_app/lib/features/downloads/providers/downloads_provider.dart`;
`video_downloader_app/lib/services/download_file_store.dart`;
`video_downloader_app/lib/services/android_media_store_service.dart`;
`video_downloader_app/android/app/src/main/kotlin/com/example/video_downloader_app/MainActivity.kt`

DEPENDENCIES: MediaItem classification; persisted task representation; default
versus custom destination; Android MediaStore; downstream Files/open behavior.
Distinct from PBUX-018's filter bug for correctly flagged audio-conversion tasks.

STATUS: OPEN

ID: PBUX-076

SEVERITY: P1

TYPE: LOST_BATCH_OUTCOME / PARTIAL_FAILURE_WITHOUT_RECOVERY

FLOW: Batch media discovery, selection and download

ENTRY_POINT: Download selected -> preparation succeeds -> queue insertion for
one or more selected items fails

EXPECTED: The user learns which selected items were queued, which failed, and
can retry failures without blindly submitting already accepted items again.

ACTUAL: The sheet closes before a void callback invokes async queueing. The loop
discards each add Future, never aggregates results and provides no batch success,
partial-failure or retry surface. An insertion failure escapes without a task
appearing in Downloads; other insertions can still succeed. Even success has no
batch summary or View progress handoff, leaving users to inspect the queue manually.

EVIDENCE: `batch_download_sheet.dart` 17, 64-76 uses a void callback and pop-before-
invocation. `browser_tabs.dart` 2716-2738 starts add calls without await/catch or
result feedback; `downloads_provider.dart` 224-228 awaits DAO insertion before
publishing a task. This is separate from PBUX-011's pre-queue preparation failure.

AFFECTED_FILES: `video_downloader_app/lib/widgets/batch_download_sheet.dart`;
`video_downloader_app/lib/features/browser/browser_tabs.dart`;
`video_downloader_app/lib/features/downloads/providers/downloads_provider.dart`

DEPENDENCIES: Per-item SQLite insertion; selected batch lifetime; partial queue
acceptance; independent task progress and retry visibility.

STATUS: OPEN

ID: PBUX-077

SEVERITY: P2

TYPE: SCAN_ERROR_WITHOUT_RECOVERY

FLOW: Batch media discovery, selection and download

ENTRY_POINT: Browser -> Batch Grabber -> WebView scan fails or no controller exists

EXPECTED: Scanning ends in understandable results/empty/error state; inability
to scan explains how to recover rather than silently doing nothing.

ACTUAL: A missing controller returns after Download Options has closed with no
feedback. For an available controller, only a transient scanning snackbar is
shown; evaluateJavascript is awaited without catch. A platform exception produces
neither results nor an error/retry surface. A non-list response becomes ordinary
empty results, with no distinct scan-failure signal.

EVIDENCE: `browser_tabs.dart` 2683-2705 closes options, returns on null and awaits
scan without error handling; `batch_grabber.dart` 51-60 propagates evaluation
exceptions and returns [] for non-list responses.

AFFECTED_FILES: `video_downloader_app/lib/features/browser/browser_tabs.dart`;
`video_downloader_app/lib/services/batch_grabber.dart`

DEPENDENCIES: Active WebView availability; JavaScript evaluation response;
scanning feedback. No actual platform exception was reproduced.

STATUS: OPEN

ID: PBUX-078

SEVERITY: P2

TYPE: STALE_SCAN_RESULTS / LATE_MODAL_NAVIGATION

FLOW: Batch media discovery, selection and download

ENTRY_POINT: Start a batch scan -> navigate/switch page or leave Browser before
the evaluation Future completes

EXPECTED: Results remain associated with the page the user requested; leaving
or superseding that scan must not present an unexplained old-page selection.

ACTUAL: The scan captures a controller but not a page generation/URL. On return,
it checks only mounted before opening an unlabelled results sheet. It neither
compares the current tab/page nor cancels/discards a superseded scan; repeated
invocations also have no in-flight guard. A late result can surface stale media
or overlapping sheets. Actual timing and visibility across navigation require
device evidence; this is not a claimed reproduced incident.

EVIDENCE: `browser_tabs.dart` 2691-2713 has only an active-ID read before awaiting
and mounted check afterward. `batch_download_sheet.dart` accepts only items and
callback (10-17), with no source-page identity in its result heading (127-145).

AFFECTED_FILES: `video_downloader_app/lib/features/browser/browser_tabs.dart`;
`video_downloader_app/lib/widgets/batch_download_sheet.dart`

DEPENDENCIES: WebView evaluation latency; retained Browser state; navigation and
modal stack. Manual check: delay scan, change page/tab or navigate away, then
finish scan; also repeat the action before the first result arrives. Distinct
from PBUX-005: this missing scan-generation check also exists with a correct controller.

STATUS: NEEDS_MANUAL_VERIFICATION

ID: PBUX-079

SEVERITY: P1

TYPE: UNSUPPORTED_MEDIA_ROUTING / FALSE_PLAYABLE_OUTPUT

FLOW: Batch media discovery, selection and download

ENTRY_POINT: Page video/source points at an HTTPS .m3u8 playlist -> Batch -> select
that item -> download

EXPECTED: A stream manifest is not treated as a directly playable downloaded
video. Approved Browser candidate rules already reject HLS manifests/segments.

ACTUAL: Batch accepts any syntactically allowed URL from a video/source element,
including .m3u8, without the ordinary detected-media filter. Queueing sends that
manifest to the byte downloader as a video task. No playlist/segment assembly is
performed; naming appends MP4 when the extension is unrecognized. A successful
manifest response can therefore complete as a file containing playlist text,
not the selected video. This does not assert support for new streaming formats.

EVIDENCE: `batch_grabber.dart` 27-30 and 59-76 collects/parses these URLs without
manifest exclusion, unlike `browser_providers.dart` 72-86. `browser_tabs.dart`
2725-2737 queues them directly. `download_file_store.dart` 47-71, 174-196 excludes
m3u8 from recognized extensions and defaults to mp4. `download_engine.dart`
320-335 checks received size, renames the downloaded bytes and marks completion,
not media decoding/manifest assembly. PROJECT's Critical Journeys records HLS
manifest/segment rejection as the existing Browser behavior contract.

AFFECTED_FILES: `video_downloader_app/lib/services/batch_grabber.dart`;
`video_downloader_app/lib/features/browser/browser_tabs.dart`;
`video_downloader_app/lib/services/download_file_store.dart`;
`video_downloader_app/lib/features/downloads/services/download_engine.dart`

DEPENDENCIES: DOM source URLs; ordinary candidate filtering; byte downloader;
MP4 filename fallback; playback. Platform playback failure was not executed.

STATUS: OPEN

ID: PBUX-080

SEVERITY: P2

TYPE: VALID_FILENAME_CRASH / BROKEN_RESULT_SELECTION

FLOW: Batch media discovery, selection and download

ENTRY_POINT: Scan a valid URL with a literal percent in its encoded filename,
for example https://example.com/100%25.mp4 -> render batch results

EXPECTED: Valid encoded filenames render safely and remain selectable.

ACTUAL: fileName decodes the final path segment twice. Uri.pathSegments already
decodes %25 to %, then decodeComponent tries to decode the resulting bare percent
again and throws. The uncaught getter is used while building a result tile, so
this accepted URL cannot render its ordinary selectable row; filenames with
double-encoded escapes can also be silently changed.

EVIDENCE: `batch_grabber.dart` 12-17 calls decodeComponent on pathSegments.last;
parseResults (59-76) accepts the syntactically valid HTTPS URL. The installed Dart
SDK `D:/flutter/bin/cache/dart-sdk/lib/core/uri.dart` 532-540 explicitly documents
decoded path segments; its URI decoder rejects malformed percent encodings.
`batch_download_sheet.dart` renders item.fileName in its CheckboxListTile without
error handling. Exact error-widget presentation was not run or claimed.

AFFECTED_FILES: `video_downloader_app/lib/services/batch_grabber.dart`;
`video_downloader_app/lib/widgets/batch_download_sheet.dart`

DEPENDENCIES: URI decoding contract; arbitrary website filenames; result-tile
construction and queue title. Evidence is static, not an executed test.

STATUS: OPEN

\## Major-journey coverage closure

The narrow closure check compared the existing flow ledger with documented
capabilities, not a fresh implementation audit. Sections 4–6 remain placeholder
inventory templates; the concrete Features/Critical Journeys, approved behavior
records and existing audit ledger supply the usable inventory. Coverage maps as
follows: launch/onboarding and shell (001–002); browsing/detection, single and batch
downloads, Paste Link/import and queue-to-library (003–006, 014, 018); local/device
media actions and extraction (006); playback and playlists (007–008); Vault access,
security and protected-file handling (009–011); paid/rewarded acquisition (012);
preferences (013); history and bookmarks including their dependent management
actions (015–017 and the parent addendum). No additional qualifying major journey
is identified in that documented inventory. Minor Settings rows, Help/legal
entry variants and remaining CRUD/dialog variants are not new numbered flows.

AUDIT_COMPLETE

This closes the requested major-capability inspection ledger, not implementation
or release verification. OPEN/BLOCKED findings and credible runtime/device/store
verification items remain unresolved; existing visual parity items stay separate.


## P0 implementation review and audit-history compaction — 2026-09-04

P0_REVIEW_COMPLETE

- VERIFIED_FIXED (4): PBUX-003, PBUX-030, PBUX-047, PBUX-050.
- REOPEN (4): PBUX-008, PBUX-020, PBUX-031, PBUX-041.
- NEEDS_MANUAL_VERIFICATION (0): none.

Compaction note: The four reviewed VERIFIED_FIXED P0 findings were reduced to
durable problem, resolution, verification, affected-subsystem, and dependency
records. REOPEN findings retain their complete EXPECTED/ACTUAL/EVIDENCE,
AFFECTED_FILES, and DEPENDENCIES plus the review evidence and minimum corrective
scope. Existing OPEN and NEEDS_MANUAL_VERIFICATION findings and the audited-flow
ledger remain detailed; no unresolved dependency prevented compaction because
PBUX-020/PBUX-025 dependency context remains in PBUX-050 and PBUX-038 retains its
PBUX-030 dependency. Approximate line count: 5,873 before, 5,758 after.

Verification note: Review evidence is STATIC. A single focused run of the nine
P0-specific test files was attempted, produced no output for several minutes,
and was stopped; no fresh automated pass is claimed. No production code was
changed and no P1 implementation was started.


## Focused P0 corrective implementation review — 2026-09-04

P0_CORRECTIVE_REVIEW_COMPLETE

- VERIFIED_FIXED (4): PBUX-008, PBUX-020, PBUX-031, PBUX-041.
- REOPEN (0): none.
- NEEDS_MANUAL_VERIFICATION (0): none.

P0_IMPLEMENTATION_CLOSED

This pass reviewed only the four previously reopened P0 findings; the latest
follow-up re-review was limited to the new PBUX-020 and PBUX-041 corrective
implementations. PBUX-008 and PBUX-031 remain VERIFIED_FIXED; PBUX-041 is now
VERIFIED_FIXED, and the final PBUX-020 implementation is VERIFIED_FIXED by the
durable evidence recorded in its finding record. The latest implementation pass
used TDD and fresh focused automated plus static verification. All four focused
P0 findings are closed. No P1 implementation was started.

