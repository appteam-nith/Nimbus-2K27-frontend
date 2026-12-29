# 02 — Design System

Values below were read from the Figma file. Where a value says "verify", read it from the Figma frame.
All colours live in `lib/core/theme/` (token classes); widgets read them from `Theme`, never from literals.

## 1. Canvas

- Design size: **390 x 844** logical px. Build with `MediaQuery`/`LayoutBuilder` so it scales to other phone
  sizes: horizontal padding stays at 20–32 px, content width fills. Receipt paper is 368 wide on a 390 screen
  (11 px margin each side).
- Portrait only. Lock orientation in `main()`.
- Safe area: honour the real OS status bar and home indicator. The Figma home-bar pill (120 x 4 at the bottom)
  is mock-up chrome. Do not draw it.

## 2. Colour tokens

### PAPER (light)
| Token | Hex | Use |
|---|---|---|
| `bg` | `#E9E6DF` | Screen background (warm grey) |
| `paper` | `#FFFFFF` | Receipt paper fill (all receipts, light theme) |
| `ink` | `#161616` | Primary text, strokes, bars, primary button fill |
| `inkMuted` | `#4E4E4E` | Secondary text |
| `accent` | `#2F3CCB` | Accent blue: links, active states, 1st-place points, focus stroke |
| `hairline` | `#BDBDBD` | 1 px dividers, dashed lines, field borders |
| `skeleton` | `#DCD8CD` | Shimmer base |
| `skeletonAlt` | `#E6E2D7` | Shimmer alternate |
| `success` | `#1E7A48` | "attended", positive |
| `warning` | `#B26A00` | amber: pending, offline |
| `danger` | `#C62828` (alt `#C4261A`) | errors, rejected, end/cancel |
| `cameraBg` | `#161616` | Scanner / QR screens (always dark) |

### CARBON (dark)
| Token | Hex | Use |
|---|---|---|
| `bg` | `#111111` | Screen background |
| `paper` | `#1D1D1F` | Receipt paper fill |
| `paperBorder` | `#6B6B70` | 1 px stroke around the jagged paper outline |
| `ink` | `#EDEDED` | Primary text |
| `inkMuted` | `#A7A7A7` | Secondary text |
| `accent` | `#8C95FF` | Accent |
| `hairline` | `#4A4A4C` | Dividers |
| `skeleton` | `#2C2C2E` | Shimmer base |
| `skeletonAlt` | `#232325` | Shimmer alternate |
| `success` | `#4CD08A` | |
| `warning` | `#FFB800` | |
| `danger` | `#FF6B63` | |
| `card` | `#2C2C2E` | Banners, pass cards, offline banner |
| `qrBacking` | `#FFFFFF` | QR code backing stays white in both themes |
| `barcode` | `#FFFFFF` | Profile barcode is white in dark theme |

Theme mapping rule: every light value has exactly one dark counterpart in this table. No other colours exist
except the medal colours (section 8) and the camera/QR screens.

## 3. Typography

One family: **Courier Prime** (Regular 400, Bold 700). Bundle `CourierPrime-Regular.ttf` and
`CourierPrime-Bold.ttf` (SIL OFL, from Google Fonts) in `assets/fonts/`, declare in `pubspec.yaml`.

Sizes used in the file (px = Flutter logical px), with usage counts as a guide:

| Style | Weight / size | Use |
|---|---|---|
| `display64` | Bold 64 | Splash/hero numerals (verify) |
| `display48` / `display40` | Bold 48 / 40 | Big headline numerals (verify) |
| `title36` | Bold 36 | Screen titles: EVENTS, PROFILE, LEADERBOARD, DESK |
| `title32` | Bold 32 | Large stat numerals, sign-in headline (verify) |
| `numeral28` | Bold 28 | Podium rank numerals, stat values |
| `h18` / `h16` | Bold 18 / 16 | Event titles, card headings |
| `body14b` | Bold 14 | Row titles, names, buttons |
| `body14` | Regular 14 | Descriptions |
| `small12b` | Bold 12 | Labels, metadata emphasis |
| `small12` | Regular 12 | Metadata, captions, times |
| `label12` | Bold 12, letter-spacing 1–1.5 % | ALL-CAPS section labels, tab labels, chips |

Rules: ALL-CAPS for labels, buttons, status words and section headers (as drawn). Sentence case for body copy.
Line heights as in Figma (verify per frame; default 1.25–1.35). Dotted leaders are literal characters in the
design (e.g. `EVERY EVENT ................. +10 PTS`); build them as a `LeaderLine` widget that fills with dots
to the available width, not hard-coded dots.

## 4. Spacing, stroke, radius

- Page horizontal inset inside paper: **32** (paper left edge at x=11, content at x=32 → 21 px inside paper).
- Section rhythm: 8 / 12 / 16 / 24 / 32. Row pitch in lists: 38 (leaderboard), event rows ~64 (verify).
- Strokes: **1** (hairlines), **1.5**, **1.75**, **2** (button and card borders, ink colour). Focus/typing field:
  accent colour stroke, 1.75–2.
- Radius: **0** (square) by default. Avatars are circles; club pictures are squares.
  Tiny radii (1–3) appear only on small badges (verify). Do not round buttons.
- Dashed divider: dash 4, gap 3, `hairline` colour, 1 px (`DashedDivider` widget).

## 5. Receipt paper (signature component) — `ReceiptPaper`

A white (light) / `#1D1D1F` (dark) sheet inset on the page, containing most screen content.

- Geometry: x=11, y=44, width 368 (screen width − 22), height varies per screen (e.g. Events 722, Event details 756,
  New event 560, Profile 910 and scrolling).
- **Jagged edge**: top AND bottom edges are a sawtooth. Tooth depth **5 px**, pitch about **11 px**
  (count = round(width/11), distribute evenly so teeth are symmetrical at both corners). Left and right edges straight.
- Implementation: `CustomClipper<Path>` for the fill plus a `CustomPainter` (or `ShapeDecoration` with a custom
  `ShapeBorder`) for the outline. Use one path generator for both so the border follows the teeth exactly.
- **Dark theme outline**: 1 px stroke `#6B6B70` along the full jagged path. Light theme: no heavy outline
  (the white paper contrasts with the warm bg; verify for any hairline).
- **Bottom sheets use a straight (not jagged) edge**: scanner failure sheets, Log out confirmation, Already checked
  in, QR panel. `ReceiptPaper(jaggedBottom: false, jaggedTop: false)`.
- Long content (Events many, Profile): the paper grows and the screen scrolls vertically. Add a bottom spacer
  (~130 px) so the last element scrolls clear of the fixed tab bar.
- Receipt "voice": footer lines such as `*** THANKS FOR SHOWING UP ***`, `TXN 0042`, `*** KEEP THIS SLIP ***`,
  `ITEMISED BILL · SEM 5`, `NO. 0000 / SAT 20 DEC / 10:42 AM`. Copy exactly as in Figma.

## 6. Components (build these first, with golden tests in both themes)

| Component | Notes |
|---|---|
| `ReceiptPaper` | Section 5 |
| `NimbusLogo` | Asset widget, proportional scale only, fill recolour via `ColorFilter`; never redraw |
| `PrimaryButton` | Solid `ink` fill, `paper` text, bold 14 caps, 2 px stroke, height ~52 (verify), full width. Pressed: opacity .85 |
| `SecondaryButton` | Transparent, 2 px `ink` stroke, ink text |
| `GoogleButton` | "Continue with Google" with the Google G, aligned to the Figma logo alignment |
| `TextLinkButton` | e.g. `SAVE DRAFT`, `CLOSE`, `CANCEL`, bold caps, underline optional per Figma |
| `Chip/Sticker` | `ADMIN`, `LIVE`, `PENDING`, `PUBLISHED`, `DRAFT`, `YOU`: small bordered caps badge; colour by status |
| `DayStrip` | MON..SUN with date numerals; selected day inverted (ink fill) |
| `EventRow` | time left, title bold 14, venue/club 12 muted, trailing `+10`/`MARK ATTENDANCE`/`ATTENDED` |
| `StatBlock` | big numeral + caps label (POINTS 380 / RANK #12 / ATTENDED 38) |
| `TabBar` | 390 x 74 fixed, three tabs EVENTS / LEADERBOARD / PROFILE with icons; active = ink, inactive = muted; hairline top. Admin variant has its own labels (verify in `C10 / Admin / Desk`) |
| `Banner` | offline / info bar (`card` colour in dark, `#F0EEE6` in light) |
| `Skeleton` | rectangles that animate between `skeleton` and `skeletonAlt` (section 7) |
| `LeaderLine` | label + dotted leader + value |
| `DashedDivider` | section 4 |
| `InputField` | label caps 12, value 14, 1 px `hairline` border; **focused**: accent border + caret; `⌄` dropdown glyph for venue |
| `ConfirmSheet` | straight-edge bottom sheet receipt for log out / end event / cancel event / failures |
| `Avatar` | circle with one of the 24 pictures in `assets/avatars/`, picked from the account id, so it never changes |
| `ClubLogo` | square with the picture of the club, or its first letter without one |
| `PodiumBar` | Section 8 |
| `QrView` | white backing, black modules, quiet zone; use `qr_flutter` |
| `ScannerOverlay` | viewfinder frame 280 x 300 region with corner brackets, scan line |

## 7. Loading skeletons

Each screen has `loading 1` and `loading 2` frames: same layout built from grey blocks, where block colours swap
between `skeleton` and `skeletonAlt`. In the prototype they alternate every **0.7 s, linear** (Smart Animate), then the
real content appears. In Flutter: a single `ShimmerController` (700 ms, repeat, reverse) tweening
`skeleton ↔ skeletonAlt`, no gradient sweep. Skeleton shapes must match the real layout so there is no jump.
Skeleton blocks exist for: Events list, Event details, Student leaderboard (podium + rows), Club leaderboard (podium + rows),
Attendance history, Sign-in (progress bar line `[#####-----] CHECKING @NITH.AC.IN`), Admin events, Admin attendees.

## 8. Leaderboard medal bars (pixel-cartoon medal look)

The 1st/2nd/3rd podium bars look like cartoon pixel medals: flat body colour, a light diagonal stripe highlight,
and a darker rim. Podium order on screen is **2 – 1 – 3** (left to right). Bars sit on a common baseline.

Per bar: rectangle, square corners, 3 px **inside** rim, a hard-stop diagonal linear gradient (no blending between
stops), rank numeral centred in the bar, name and points ABOVE the bar.

Gradient: direction runs from top-left towards bottom-right at roughly 37° off vertical
(Figma gradient transform `[[0.8, 0.6, -0.15], [-0.6, 0.8, 0.4]]`). Stops (position → colour), hard transitions:

| Rank | rim | 0–0.26 base | 0.26–0.38 highlight | 0.38–0.46 base | 0.46–0.52 highlight 2 | 0.52–1 body |
|---|---|---|---|---|---|---|
| 1 Gold | `#E4700F` | `#FFD24A` | `#FFF1A6` | `#FFD24A` | `#FFF8CF` | `#F6AE1A` → `#F29A0E` |
| 2 Silver | `#CDD6E2` | `#9AA8BC` | `#EEF3F9` | `#9AA8BC` | `#DDE5EF` | `#7F8DA4` → `#74829A` |
| 3 Bronze | `#4E2711` | `#B8683A` | `#D99A66` | `#B8683A` | `#CF8654` | `#8E4A26` → `#7F4122` |

Numeral colour on all medals: `#2A1A08`, Bold 28.
Implement with `LinearGradient(stops: [...])` using duplicated stop positions to get hard edges, wrapped in
`CustomPaint` or `DecoratedBox` with a `Border.all(width: 3)` drawn inside. Same medal colours in both themes.

Heights:
- **Students**: bar height = `round(96 * points / 560)` px (560 → 96, 545 → 93, 530 → 91), baseline y = 354.
  Name (12 px) and points (14 px, 1st place in `accent`, others `inkMuted`) centred above the bar with a tight gap.
- **Clubs** (no points): fixed heights **1st = 104, 2nd = 80, 3rd = 58**; name above bar.

Below the podium: ranked list rows from rank 4. Each row (pitch 38): rank 12 px muted, avatar with initial,
name 14 px, points right-aligned (students only), dashed divider, and on the student list a 4 px solid `ink`
progress bar of width `220 * points / 560`.

Screen title text is `LEADERBOARD` (never "BOARDS"), also the tab label.
