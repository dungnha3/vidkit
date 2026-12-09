\# DESIGN.md



Living source of truth for THIS application's UI/UX.



Design should emerge deliberately from product needs and approved direction,

not accidentally from generated code.



\---



\# 1. STATUS



REQUIRED

LOCKED

PREFERRED

FLEXIBLE

TBD

EXAMPLE



Only explicitly approved global decisions become LOCKED.



\---



\# 2. UX GOAL

Status: LOCKED

Calm, responsive, privacy-first media utility for browsing, downloading,
organizing, playing, and vault-protecting personal media. Clear hierarchy,
predictable persistence, and high legibility across Light and Dark modes.



\---



\# 3. UX PRINCIPLES



Status: REQUIRED



Unless a project-specific requirement justifies otherwise:



\- Optimize for user goals, not screen count.

\- Make primary actions clear.

\- Reduce unnecessary decisions.

\- Avoid dead ends.

\- Provide feedback after meaningful actions.

\- Make loading/waiting understandable.

\- Make errors actionable.

\- Provide recovery from expected failure.

\- Make destructive actions appropriately deliberate.

\- Avoid exposing implementation concepts to normal users.

\- Avoid controls with no meaningful behavior.

\- Keep important state understandable.

\- Prefer consistency over novelty.

\- Do not require users to know internal system behavior.



\---



\# 4. REFERENCE POLICY



Screenshots, apps, videos, mockups, generated designs, and websites are

references unless explicitly approved as requirements.



May extract:

\- hierarchy;

\- composition;

\- spacing rhythm;

\- density;

\- typography hierarchy;

\- navigation patterns;

\- interaction patterns;

\- component proportions;

\- visual character.



Do not automatically copy:

\- branding;

\- assets;

\- exact colors;

\- fonts;

\- exact dimensions;

\- exact layouts;

\- distinctive identity.



Functional reference and visual reference may be different products.



Classify observed behavior:



KEEP

IMPROVE

REJECT

UNKNOWN



Do not preserve bad UX merely because a reference product uses it.



\---



\# 5. VISUAL DIRECTION



\## Overall Direction

Status: LOCKED

Flat Material 3 utility built around deep navy (`#0F1B3D`) and cobalt (`#2F6BFF`) with semantic `ColorScheme` containers, thin `1px` outlines, `>= 48dp` touch targets, and 5 supported locales (`en`, `vi`, `es`, `hi`, `zh`).

\## Theme

Status: LOCKED

Light:
Canvas `#EEF1F7`, surface `#FFFFFF`, soft surface `#F6F8FC`, primary `#2F6BFF`, onSurface `#0B1220`, muted text `#6B7690`, border `#E5E9F2`.

Dark:
Canvas `#0F1B3D` (`VidKitColors.navy`), surface `#152249` (`VidKitColors.navyRaised`), primary `#8EADFF`, onSurface `#FFFFFF`, muted text `#C9D1E3`, outline `#34415F`.

System:
Follows platform brightness automatically via `ThemeMode.system`.

\## Color

Status: LOCKED

Authoritative tokens live in `video_downloader_app/lib/theme/app_theme.dart`.

| Semantic Token | Light / Dark Value | Status |
|---|---|---|
| Background | `#EEF1F7` / `#0F1B3D` | LOCKED |
| Surface | `#FFFFFF` / `#152249` | LOCKED |
| Primary | `#2F6BFF` / `#8EADFF` | LOCKED |
| Secondary | `#0F1B3D` / `#D9A441` | LOCKED |
| Text Primary | `#0B1220` / `#FFFFFF` | LOCKED |
| Text Secondary | `#6B7690` / `#C9D1E3` | LOCKED |
| Success | `#17A673` | LOCKED |
| Pro / Highlight | `#D9A441` / `#C88A2A` | LOCKED |
| Error / Destructive | `#E5484D` / `#FF8F8F` | LOCKED |
| Divider / Border | `#E5E9F2` / `#34415F` | LOCKED |

\## Typography

Status: LOCKED

Font:
Bundled `Inter` (body), `Sora` (display, headline, title, label), and `JetBrains Mono` (counters/hashes), licensed under SIL OFL 1.1.

Hierarchy:
Use `Theme.of(context).textTheme` semantic roles; keep captions legible (`>= 11sp` on controls and metadata).

\## Spacing

Status: LOCKED

`UiSpacing`: `compact=8`, `related=12`, `standard=16`, `content=20`, `section=24`, `spacious=32`.

\## Shape / Radius

Status: LOCKED

`UiRadius`: `small=6`, `control=8`, `card=12`, `overlay=16`, `large=24`, `feature=32`.

\## Elevation / Shadow

Status: LOCKED

Flat surfaces (`elevation: 0`) for AppBars, Cards, and primary buttons; retain layered elevation only for dialogs, bottom sheets, snackbars, and FABs.

\## Icons

Status: LOCKED

Standard Material `Icons` (`outlined` / `rounded`) tinted by `ColorScheme` semantic roles; no non-interactive button mockups.

\## Motion



Status: FLEXIBLE



Use motion for:

\- feedback;

\- continuity;

\- orientation;

\- meaningful state changes.



Avoid decorative animation without product value.



\---



\# 6. INTERACTION STATES



Relevant interactive components should intentionally handle applicable:



\- normal;

\- pressed;

\- focused;

\- selected;

\- disabled;

\- loading;

\- success;

\- warning;

\- error.



Important actions should not require users to guess whether something happened.



Prevent harmful duplicate interaction where relevant.



\---



\# 7. SCREEN STATES



Important screens should intentionally handle states that can realistically

occur:



\- initial;

\- loading;

\- populated;

\- empty;

\- partial;

\- offline;

\- error;

\- permission denied;

\- unavailable;

\- disabled.



Do not create impossible states merely to satisfy a checklist.



Do not ignore realistic states.



\---



\# 8. NAVIGATION / FLOW UX



For important journeys evaluate:



\- Is the next action obvious?

\- Does navigation match the user's mental model?

\- Are unnecessary steps present?

\- Does Back behave naturally?

\- Does Cancel behave naturally?

\- Can the user become trapped?

\- Can the user accidentally lose work?

\- Does retry make sense?

\- Does state survive navigation appropriately?

\- Are consequences clear?

\- Is success recognizable?



A technically valid route graph can still be poor UX.



\---



\# 9. RESPONSIVE LAYOUT



Status: REQUIRED



Consider applicable:

\- supported screen sizes;

\- safe areas;

\- system insets;

\- keyboard;

\- text scaling;

\- long content;

\- orientation;

\- localization expansion;

\- tablets/foldables when supported.



Do not optimize only for the developer's test device.



\---



\# 10. ACCESSIBILITY



Status: REQUIRED



Consider where applicable:

\- readable typography;

\- contrast;

\- touch target size;

\- semantic labels;

\- logical focus/navigation;

\- text scaling;

\- screen readers;

\- not relying solely on color;

\- reduced motion.



Use current official platform guidance for version-sensitive requirements.



\---



\# 11. APPROVED SCREENS



| Screen / Surface | Status | Reference | Notes |

|---|---|---|---|

| Browser, Bookmarks, History & Tabs | APPROVED | `features/browser/` | Theme-aware address bar, search, empty CTAs, active-tab badge |
| Downloads & Queue Item | APPROVED | `features/downloads/downloads_screen.dart` | Status-specific actions menu, Clear Completed, Pro banner |
| Library (Files) & Device Media | APPROVED | `features/downloads/files_screen.dart` | `Image.file` thumbnails, 3-shortcut row, search/sort/multiselect |
| Vault & Vault Settings | APPROVED | `features/security/` | Clean titles (`.enc` hidden), PIN gate, empty Library CTA |
| Settings, Onboarding & Guides | APPROVED | `features/settings/`, `features/onboarding/` | Unified `FlatSetting`, Dark Mode contrast, store review action |



Approved screens may guide related screens.



Do not infer unrelated global decisions from one approved screen.



\---



\# 12. REUSABLE COMPONENTS



| Component | Status | Purpose | Notes |

|---|---|---|---|

| `AppTheme` / `VidKitColors` / `UiSpacing` / `UiRadius` | LOCKED | Global Light & Dark Material 3 tokens | `lib/theme/app_theme.dart` |
| `FlatSetting` / `FlatLabel` | LOCKED | Standardized Settings rows & section labels | `lib/widgets/flat_ui.dart` |
| `BrowserAddressBarView` | APPROVED | Theme-aware URL input with `48dp` clear target | `lib/features/browser/browser_tabs.dart` |
| `DetectedMediaDownloadButton` | APPROVED | Theme-aligned FAB with detected count badge | `lib/features/browser/browser_tabs.dart` |
| `ShareBottomSheet` | APPROVED | Theme-aware sharing sheet for saved media | `lib/services/social_features_service.dart` |



Create reusable components when actual repetition or consistency justifies

them.



Avoid premature giant design systems.



\---



\# 13. VISUAL REVIEW



A passing build does not prove visual quality.



Review important UI for:

\- hierarchy;

\- alignment;

\- spacing;

\- typography;

\- density;

\- consistency;

\- contrast;

\- responsiveness;

\- overflow;

\- content clarity;

\- state clarity;

\- touch usability;

\- accessibility.



Preferred loop when practical:



reference / approved direction

→ implement

→ inspect

→ compare

→ refine

→ approve



Do not endlessly polish low-value screens while critical product behavior

is incomplete.



\---



\# 14. UX JOURNEY REVIEW



Review important flows as a user, not as the code author.



Ask:

\- What is the user's goal?

\- Is the path obvious?

\- Is anything unnecessary?

\- Is anything misleading?

\- What happens when the user changes their mind?

\- What happens when something fails?

\- Can they recover?

\- Are waiting states understandable?

\- Are errors actionable?

\- Can they become trapped?

\- Can data/state become confusing?

\- Does the flow require unreasonable technical knowledge?

\- Does the final state clearly communicate success?



Do not equate individually functional controls with good UX.



\---



\# 15. DESIGN DECISIONS



\## Decision: Shared Material foundation



Status: LOCKED



Decision:

Use the existing navy/blue light and dark palettes through Material
`ColorScheme` semantic roles. Use the established 8/12/16 radius scale for
controls/cards/overlays and the established 8/12/16/24 spacing rhythm. Keep
ordinary app bars, cards, and buttons flat; retain elevation for modal and
floating surfaces where it communicates layering.



Reason:

These values and the flat surface treatment recur throughout the implemented
UI. Centralizing them reduces locally patched styling without inventing a new
visual identity.



Scope:

Shared Material component defaults, main navigation and transient surfaces.
This does not approve a new palette, font, screen redesign, or distinctive
global visual direction.



\---



\# 16. DESIGN DEBT



| Issue | User impact | Priority | Status |

|---|---|---:|---|

| Remaining hard-coded surface colors outside the foundation batch | Resolved across Browser, Downloads, Files, Onboarding, Settings, Share & Guides | P1 | FIXED |
| One-off typography and component styling across screens | Standardized AppBars, Cards, Empty CTAs, Dark contrast & legibility | P1 | FIXED |
| Runtime visual verification across themes, text scaling, locales and narrow layouts | Static/widget tests pass; physical device Light/Dark walkthrough queued | P1 | NEEDS_MANUAL_VERIFICATION |
| Final typography identity, palette refinement and distinctive visual direction | The product language remains functional rather than fully art-directed | P2 | NEEDS_DESIGN_DECISION |



Do not silently normalize poor design merely because it already exists.

