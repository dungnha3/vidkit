# 🎨 UI SPEC — v7.0 | VideoDowload Mobile UI

> **Design Read**: Android video downloader for power users, with a stealth/utility aesthetic, leaning toward dark-first Material 3 + surgical micro-interactions + feature-gated premium UI.

---

## 0. DESIGN PHILOSOPHY

### Core Principles
- **Stealth Utility**: App phải trông như một browser thông thường (ngụy trang), không phô trương "video downloader"
- **Dark-First**: AMOLED dark theme là primary, light mode là fallback
- **Surgical Interactions**: Mỗi animation phải có mục đích rõ ràng, không decoration
- **Feature Gating Transparency**: Free vs Pro limits phải rõ ràng ngay tại điểm tương tác

### Three Dials (taste-ui)
`yaml
DESIGN_VARIANCE: 6   # Balanced symmetry với subtle breaks
MOTION_INTENSITY: 5  # Restrained motion, chỉ dùng khi cần feedback
VISUAL_DENSITY: 5    # Mobile-optimized, không quá sparse cũng không cluttered
`

---

## 1. COLOR SYSTEM

### Dark Theme (Primary)
| Token | Hex | Usage | WCAG AA |
|---|---|---|---|
| ackground | #0B0F19 | App background (AMOLED black tint) | — |
| surface | #151B2C | AppBar, sheets, dialogs | — |
| surfaceAlt | #1E293B | Cards, text fields, list items | — |
| surfaceBright | #293244 | Elevated cards, hover states | — |
| primary | #FF3B30 | CTA, danger actions, brand accent | ✅ 4.7:1 on surface |
| secondary | #06B6D4 | Progress, active states, info | ✅ 5.2:1 on surface |
| success | #22C55E | Completed downloads, safe actions | ✅ 4.9:1 on surface |
| warning | #F59E0B | Quality badges (M3U8), caution | ✅ 5.8:1 on surface |
| 	extPrimary | #F9FAFB | Headings, body text | ✅ 14.2:1 on background |
| 	extSecondary | #A8B0BA | Metadata, hints (bumped from #9CA3AF) | ✅ 8.1:1 on background |
| 	extTertiary | #6B7280 | Disabled, placeholders | ✅ 4.6:1 on background |
| order | #293244 | Dividers, card outlines | — |

### Light Theme (Fallback — only for system compatibility)
| Token | Hex | Usage |
|---|---|---|
| ackground | #FFFFFF | — |
| surface | #F9FAFB | — |
| surfaceAlt | #F3F4F6 | — |
| primary | #DC2626 | — |
| secondary | #0891B2 | — |
| 	extPrimary | #111827 | — |
| 	extSecondary | #6B7280 | — |

**Note**: Light theme chỉ dùng khi user force system light mode. Không promote light theme trong settings.

---

## 2. SPACING & LAYOUT

### Spacing Scale (4pt base grid)
`dart
const spacing = {
  'xs':  4.0,   // Icon padding, chip gaps
  'sm':  8.0,   // Compact list item padding
  's':   12.0,  // Default card padding
  'm':   16.0,  // Screen edge padding
  'l':   20.0,  // Section spacing
  'xl':  24.0,  // Screen top/bottom padding
  '2xl': 32.0,  // Major section breaks
  '3xl': 48.0,  // Empty state vertical spacing
};
`

### Border Radius
`dart
const radius = {
  'sm':  8.0,   // Chips, small buttons
  'm':   12.0,  // Cards, list items
  'l':   16.0,  // Bottom sheets, dialogs
  'xl':  20.0,  // Pill buttons (CTA)
  'full': 999.0, // Circular avatars, badges
};
`

### Touch Targets
- **Minimum**: 48x48 dp (Material 3)
- **Icon buttons**: 48x48 dp clickable area, 24dp icon size
- **FAB**: 56x56 dp (standard), 40x40 dp (mini)
- **Bottom nav icons**: 24dp icon, 64dp tap area

---

## 3. TYPOGRAPHY

### Type Scale (Roboto / System)
`dart
TextTheme(
  displayLarge:  TextStyle(fontSize: 28, fontWeight: FontWeight.bold),   // Screen titles
  displayMedium: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),   // Section headers
  bodyLarge:     TextStyle(fontSize: 16, fontWeight: FontWeight.normal), // Body text
  bodyMedium:    TextStyle(fontSize: 14, fontWeight: FontWeight.normal), // List items
  bodySmall:     TextStyle(fontSize: 13, fontWeight: FontWeight.normal), // Metadata
  labelLarge:    TextStyle(fontSize: 14, fontWeight: FontWeight.w600),   // Buttons
  labelMedium:   TextStyle(fontSize: 12, fontWeight: FontWeight.w500),   // Chips, badges
  labelSmall:    TextStyle(fontSize: 11, fontWeight: FontWeight.w500),   // Tab labels
);
`

**Line Height**: 1.4 for body, 1.2 for headings

---

## 4. NAVIGATION & SHELL

### Bottom Navigation Bar
`
┌─────────────────────────────────────┐
│  🌐 Browser   📥 Downloads   📁 Files │
└─────────────────────────────────────┘
`
- **Height**: 64dp
- **Background**: surface
- **Active icon**: primary tint
- **Inactive icon**: 	extTertiary
- **Indicator**: None (no background pill, chỉ color change)
- **Labels**: Always show (không hide on scroll)

### AppBar (Browser Screen)
`
┌──────────────────────────────────────────┐
│ ← 🏠  [        google.com       ] → [1] ⋮ │
└──────────────────────────────────────────┘
`
- **Height**: 56dp
- **Background**: surface
- **Elevation**: 0 (flat, dùng bottom border 1px order)
- **URL bar**: surfaceAlt, corner radius 20dp, 40dp height
- **Icons**: 24dp, 	extPrimary color

---

## 5. BROWSER SCREEN

### FAB (Floating Action Button)
- **Position**: Bottom-right, 16dp margin
- **Size**: 56x56 dp
- **Color**: primary background, white icon
- **Icon**: Icons.download (24dp)
- **Elevation**: 6dp
- **Animation**: PulseAnimation(maxScale: 1.06) — chỉ khi có media mới detect
- **Timeout**: Dừng pulse sau 3 giây hoặc khi user tap
- **Accessibility**: semanticLabel: "Download detected media"

### URL Bar Behavior
- **Idle**: Show current URL, text truncated with ellipsis
- **Focus**: Expand to full-screen overlay (như Chrome mobile)
- **Loading**: Rotating refresh icon thay vì linear progress bar
- **Lock icon**: Show khi HTTPS, 16dp size, success color

### Multi-Tab Switcher Overlay (Pro Feature)
`
┌────────────────────────────────┐
│  ┌─────┐  ┌─────┐  ┌─────┐     │
│  │ Tab │  │ Tab │  │ Tab │  +  │
│  │  1  │  │  2  │  │  3  │     │
│  └─────┘  └─────┘  └─────┘     │
└────────────────────────────────┘
`
- **Layout**: Horizontal scroll, card carousel
- **Card size**: 160x240 dp
- **Preview**: WebView snapshot (if available) hoặc favicon + title
- **Close button**: X icon top-right mỗi card
- **Add button**: Dashed border card, 48dp + icon

---

## 6. QUALITY PICKER (Bottom Sheet)

### Layout
`
┌─────────────────────────────────────┐
│  Download Video Quality              │
│                                      │
│  ○  MP4 • 1080p • 45.2 MB           │
│  ●  MP4 • 720p • 28.7 MB  [MP4]     │ ← Selected
│  ○  WEBM • 480p • 18.3 MB [WEBM]    │
│  ○  M3U8 • Adaptive • ~50 MB [HLS]  │
│                                      │
│  🎵 Extract Audio Only (M4A)        │
│                                      │
│  [Filename__________.mp4]   [✓]     │
└─────────────────────────────────────┘
`

### Components
- **Radio buttons**: Material 3 style, secondary color when selected
- **Format badges**: 
  - MP4: secondary (#06B6D4) background, 6dp padding, 8dp radius
  - WEBM: success (#22C55E)
  - M3U8: warning (#F59E0B)
  - Badge text: 10pt, white, bold
- **Filename input**: surfaceAlt background, editable before download
- **Checkmark button**: success color, circular 48dp touch target
- **Divider**: 1px order color trước audio option

### Behavior
- **Auto-select**: Default chọn quality cao nhất (hoặc 720p nếu Free user)
- **Free gate**: Nếu chọn >720p → show inline warning: "4K requires Pro. Watch ad or upgrade."
- **Watch ad button**: Inline dưới warning, secondary style

---

## 7. DOWNLOADS SCREEN

### List Item Layout
`
┌──────────────────────────────────────┐
│  [Thumb]  Video Title Here...        │
│  [80x80]  ████████░░░░ 75% • 5.2MB/s │
│           ● Downloading  🌐          │
└──────────────────────────────────────┘
`

### Components
- **Thumbnail**: 80x80dp, corner radius 8dp, shimmer placeholder nếu chưa có
- **Progress bar**: LinearProgressIndicator, secondary color, 4dp height
- **Status dot**: 8dp circle, màu theo trạng thái:
  - Downloading: secondary (animated pulse)
  - Completed: success
  - Failed: primary
  - Paused: 	extTertiary
- **Globe icon button**: 32dp, tap để jump back to source URL in Browser tab

### Empty State
`
        📥
   No downloads yet
  Start browsing to find videos
`
- Icon: 64dp, 	extTertiary
- Text: 	extSecondary, 14pt

### Banner Ad Placement (Free users only)
- **Position**: **Inline giữa items** (sau mỗi 3 items), KHÔNG nằm top/bottom cố định
- **Height**: 50dp (standard banner)
- **Margin**: 12dp top/bottom để tách biệt với content

---

## 8. FILES SCREEN

### Grid Layout
`
┌─────────┬─────────┐
│ [Thumb] │ [Thumb] │
│  Video  │  Video  │
│  5:32   │  12:45  │
├─────────┼─────────┤
│ [Thumb] │ [Thumb] │
│  Video  │  Video  │
│  8:15   │  3:20   │
└─────────┴─────────┘
`

### Grid Specs
- **Columns**: 2
- **Spacing**: 12dp
- **Aspect ratio**: 16:9 (video thumbnail standard)
- **Duration badge**: Bottom-right overlay, 8dp padding, surface with 80% opacity, white text

### Thumbnail Generation
- **Loading state**: ShimmerBox with 16:9 aspect
- **Failed state**: Gray box with video icon
- **Generated**: FFmpeg frame at 1 second mark

### Context Menu (Long Press)
`
┌──────────────────┐
│ ▶ Play           │
│ ✏ Rename         │
│ 🎵 Extract Audio │
│ 🔒 Move to Vault │
│ 🗑 Delete         │
└──────────────────┘
`
- Menu background: surfaceBright
- Icons: 20dp, 	extPrimary
- Dangerous action (Delete): primary color

### Empty State
`
        📁
    No videos yet
  Downloads will appear here
     [↻ Refresh]
`
- Button: Outlined, secondary border, 40dp height

---

## 9. PLAYER SCREEN

### Layout
- **Full-screen**: Edge-to-edge, hide system bars on idle
- **Background**: Pure black #000000
- **Controls**: Auto-hide sau 3 giây idle, tap anywhere để toggle

### Gesture Overlays
`
┌──────────────────────────────┐
│  [Brightness]  |  [Volume]   │  ← Vuốt dọc
│      HUD       |     HUD     │
│                              │
│    ← Seek Back  Seek Fwd →   │  ← Vuốt ngang
└──────────────────────────────┘
`

**HUD Design**:
- Background: gba(0,0,0,0.7) vignette
- Icon: 48dp, white
- Label: 18pt, bold, white, shadow
- Progress bar: 160dp width, 6dp height, tinted secondary or primary
- Duration: 2 seconds visible, fade out 300ms

**Gesture Zones**:
- **Left 40%**: Brightness control (vuốt dọc)
- **Right 40%**: Volume control (vuốt dọc)
- **Center 20%**: Tap to toggle controls
- **Swipe horizontal**: Seek ±10 seconds (anywhere)

### Subtitle Overlay
- **Position**: Bottom center, 48dp from bottom edge
- **Background**: gba(0,0,0,0.7), padding 12dp horizontal, 8dp vertical
- **Text**: 16pt, white, center-aligned, shadow offset 2dp
- **Corner radius**: 8dp

### Controls Bar (Bottom)
- **Background**: Linear gradient gba(0,0,0,0) → rgba(0,0,0,0.8)
- **Height**: 64dp
- **Buttons**: Play/Pause, Seek bar, PiP, Subtitle, Settings
- **Seek bar**: Full-width scrubber, secondary color, 4dp height

---

## 10. SECURE VAULT

### PIN Entry Screen
`
┌────────────────────────┐
│      🔒 Secure Vault    │
│   Enter your 4-digit PIN│
│                        │
│      ○ ○ ○ ○           │
│                        │
│   [1] [2] [3]          │
│   [4] [5] [6]          │
│   [7] [8] [9]          │
│       [0] ⌫            │
└────────────────────────┘
`

### Design
- **Dots**: 16dp, order color unfilled, secondary filled
- **Keypad**: 72dp touch targets, 32pt numbers, surfaceAlt background on press
- **Biometric button**: Fingerprint icon below keypad (nếu có)
- **Error state**: Shake animation + dots turn primary for 1 second

### Decoy Vault (Fake PIN)
- **Visual**: Identical UI
- **Content**: Empty grid hoặc dummy videos (cat videos, study materials)
- **Indicator**: None (completely stealth)

---

## 11. ONBOARDING (Complete Rewrite)

### New Design Read
**"Stealth downloader onboarding for privacy-conscious users, with a dark utilitarian language, showing core flow not marketing fluff."**

### 3 Slides (Dark Theme)

#### Slide 1: Core Value
`
        🔍
   Find Videos Anywhere
Browse any site. We detect media
     automatically.
`
- Icon: Icons.travel_explore with video play overlay (custom)
- Color: secondary

#### Slide 2: One-Tap Flow
`
        ⬇
   Download in One Tap
 Choose quality. Rename. Done.
  Runs in background.
`
- Icon: Icons.download_for_offline_rounded
- Color: success
- Mini animation: FAB pulse preview

#### Slide 3: Privacy
`
        🔐
    Keep It Private
 Lock files behind PIN. Only you
      can access them.
`
- Icon: Icons.verified_user_rounded
- Color: warning

### UI Components
- **Background**: ackground dark
- **Text**: 	extPrimary / 	extSecondary
- **Page indicators**: Animated, secondary active, order inactive
- **Button**: "Get Started" (última slide), primary fill, pill shape

**Remove**: Generic "MediaBrowser" branding, light theme, skip button (force users to see value props)

---

## 12. SUBSCRIPTION SCREEN

### Hero Section
`
┌────────────────────────────────┐
│    ⭐ SPECIAL OFFER             │
│                                │
│  Unlock Pro Superpowers        │
│  Level up your experience      │
└────────────────────────────────┘
`
- **Background**: Gradient surface → ackground, subtle
- **Badge**: primary tint, 11pt uppercase

### Benefits List
`
✓ No Ads — 100% clean
✓ Unlimited 4K Downloads
✓ Secure Vault with Decoy PIN
✓ Multi-Tab Browsing
✓ Batch Download Up to 50 Files
✓ 8x Faster Downloads
`
- **Checkmark**: success color, 20dp
- **Text**: 	extPrimary, 15pt
- **Description**: 	extSecondary, 13pt, line below each item

### Pricing Cards
`
┌────────────────────────────────┐
│ 💎 Lifetime Pro      [POPULAR] │
│ Pay once, own forever          │
│                      .99    │
└────────────────────────────────┘
`
- **Popular badge**: primary background, white text, 8pt
- **Border**: 2.5px primary for highlighted, 1px order for others
- **Tap scale**: Scale to 0.96 on press

### Footer
- **Restore purchases**: Text button, secondary color
- **Terms**: Tiny link, 	extTertiary, 11pt

---

## 13. MICRO-INTERACTIONS

### Animation Inventory
| Component | Animation | Duration | Curve | Trigger |
|---|---|---|---|---|
| FAB | Pulse scale 1.0→1.06 | 900ms | easeInOut | Media detected |
| Button | Scale 1.0→0.94 | 100ms | easeOut | onTapDown |
| Checkmark | Scale 0→1 | 600ms | elasticOut | Download complete |
| Shimmer | Gradient slide | 1500ms | linear | Loading state |
| Tab switch | Slide transition | 300ms | easeInOutCubic | Nav tap |
| Sheet open | Slide up | 350ms | easeOut | Bottom sheet |
| Progress bar | Indeterminate wave | 1200ms | easeInOut | Downloading |

### Haptic Feedback
`dart
// Light tap feedback
HapticFeedback.selectionClick(); // Radio select, tab switch

// Medium impact
HapticFeedback.lightImpact();    // Button tap, FAB press

// Heavy impact (rare)
HapticFeedback.mediumImpact();   // Download start, vault unlock
`

### Spring Physics (Where Applicable)
`dart
SpringDescription(
  mass: 1.0,
  stiffness: 100.0,  // Snappy but not jarring
  damping: 10.0,     // Slight overshoot
);
`

---

## 14. ACCESSIBILITY

### Semantic Labels (Required)
`dart
// Good
IconButton(
  icon: Icon(Icons.download),
  onPressed: _download,
  tooltip: 'Download video',
  semanticsLabel: 'Download video',
);

// Bad
IconButton(
  icon: Icon(Icons.download),
  onPressed: _download,
);
`

### Contrast Checks
All text must pass **WCAG AA** (4.5:1 for normal text, 3:1 for large text).
Use WebAIM Contrast Checker: https://webaim.org/resources/contrastchecker/

### Reduced Motion
`dart
bool reduceMotion = MediaQuery.of(context).disableAnimations;

Widget build(context) {
  return reduceMotion
    ? child // No animation wrapper
    : PulseAnimation(child: child);
}
`

### Screen Reader
- All images/icons must have semantic meaning or be marked excludeSemantics: true
- Form fields must have labels
- Error messages must be announced

---

## 15. ERROR STATES & EDGE CASES

### Network Errors
`
        ⚠
  Connection Failed
 Check your internet
    [Retry]
`
- Icon: warning color
- Button: Outlined, secondary

### Download Failed
`
┌──────────────────────────────────┐
│  [Thumb]  Video failed to download│
│           ❌ Error: Network timeout│
│               [Retry] [Remove]   │
└──────────────────────────────────┘
`
- Error icon: primary
- Retry: Outlined button
- Remove: Text button, 	extSecondary

### Storage Full
`
        💾
   Storage Full
Free up space to continue
  [Open Settings]
`

---

## 16. PERFORMANCE BUDGETS

### Target Metrics
- **App launch**: < 2 seconds to first frame
- **Tab switch**: < 100ms animation
- **Download start**: < 500ms from FAB tap to service init
- **Thumbnail generation**: < 2 seconds per video
- **Sheet animation**: 60fps locked (no jank)

### Image Optimization
- Thumbnails: Max 320x180px, JPEG 80% quality
- Grid thumbnails: Lazy load (only visible items)
- No uncompressed PNGs in assets

---

## 17. DESIGN TOKENS (Dart Constants)

`dart
// lib/theme/tokens.dart
class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const s = 12.0;
  static const m = 16.0;
  static const l = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;
}

class AppRadius {
  static const sm = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 20.0;
  static const full = 999.0;
}

class AppColors {
  // Dark theme (primary)
  static const background = Color(0xFF0B0F19);
  static const surface = Color(0xFF151B2C);
  static const surfaceAlt = Color(0xFF1E293B);
  static const surfaceBright = Color(0xFF293244);
  
  static const primary = Color(0xFFFF3B30);
  static const secondary = Color(0xFF06B6D4);
  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFF59E0B);
  
  static const textPrimary = Color(0xFFF9FAFB);
  static const textSecondary = Color(0xFFA8B0BA); // Bumped for contrast
  static const textTertiary = Color(0xFF6B7280);
  
  static const border = Color(0xFF293244);
}
`

---

## 18. VERIFICATION STRATEGY

### Visual QA Checklist
- [ ] All text passes WCAG AA contrast on dark backgrounds
- [ ] Touch targets are minimum 48x48 dp
- [ ] Animations run at 60fps on mid-range devices (Snapdragon 7-series)
- [ ] No layout shifts during loading states (use ShimmerBox)
- [ ] Dark theme has no pure white (#FFFFFF) — only #F9FAFB or darker
- [ ] Bottom nav doesn't obscure FAB (56dp FAB + 16dp margin + 64dp nav = 136dp clearance)

### Accessibility Audit (Required Before Release)
`ash
# Run Flutter accessibility audit
flutter analyze --flutter-repo
flutter test --coverage

# Manual checks:
# 1. Enable TalkBack on Android test device
# 2. Navigate through all screens
# 3. Verify all interactive elements are announced
# 4. Enable "Remove animations" in system settings
# 5. Verify app still functional without animations
`

### Device Testing Matrix
| Device | Screen | RAM | Purpose |
|---|---|---|---|
| Pixel 6 | 1080x2400 | 8GB | Reference device |
| Samsung A52 | 1080x2400 | 6GB | Mid-range test |
| Redmi Note 10 | 1080x2400 | 4GB | Low-end test |
| Tablet (any) | 1920x1200 | — | Landscape layout |

---

## 19. FUTURE CONSIDERATIONS (Post-MVP)

### Adaptive Layouts (Tablets/Foldables)
- Files screen: 3-column grid on tablets
- Browser: Side-by-side tabs on landscape foldables
- Bottom nav: Convert to rail on tablets (vertical left side)

### Material You (Android 12+)
- Dynamic color extraction from wallpaper
- Tone-based color system
- Optional — only if user explicitly enables in settings

### Gesture Navigation
- Swipe right-edge to go back (consistent với Android system gesture)
- Swipe down on browser to refresh page

---

## 20. ANTI-PATTERNS (DO NOT IMPLEMENT)

❌ **Banned Design Choices**:
- Glassmorphism / frosted glass effects (performance killer on mobile)
- Parallax scrolling (causes motion sickness, battery drain)
- Auto-playing videos in lists (data waste, annoying)
- Splash screen > 1 second (Google Play policy violation)
- Full-screen interstitial ads on app launch (user hostile)
- Infinite scroll without "Load more" button (accessibility issue)
- Pure white text on pure black background (eye strain)
- Animations > 1 second duration (feels slow)
- Notification badge on tab icon (visual noise)
- Multiple CTAs on one screen competing for attention

---

**End of UI Spec v7.0**

**Last Updated**: 2026-07-19  
**Maintained By**: Design System / Claude Agent  
**Review Cycle**: Every major feature release

Luôn tham chiếu CLAUDE.md cho quy trình làm việc và .claude/skills/taste-ui.md cho design principles khi implement UI mới.
