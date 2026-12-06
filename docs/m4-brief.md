# Task brief: M4 B2ND visual skin

Read `docs/design-v6.2.md` Section 5 first. Visual references: `docs/mockups/` (stage1-home.webp is the latest Stage 1; mockup-a/b show Stage 2 and an obsolete GarageBand Stage 3 — follow the spec, not the mockup, where they differ).

## Assets available
- `AppIcon` — pixel robot banana, full-bleed 1024 (done).
- `MascotHero` — robot banana with transparent background (RGBA PNG). Stage 1 hero card, ~180pt tall; also reuse scaled down (~80pt) for empty states and the Check-In success card. Decorative: `.accessibilityHidden(true)`.

## Theme (create `RingtoneBox/Theme/`)
- `B2NDBackground`: full-screen pastel aurora — `MeshGradient` (iOS 18+) with sky blue `#BFE3FF`, lavender `#E3D5FF`, pink `#FFD6E8`, peach `#FFE3CC`; slow 20s drift animation, disabled when Reduce Motion is on.
- `GlassCard` view modifier: `.ultraThinMaterial` (or iOS 26 `glassEffect` if it reads better), 28pt corner radius, 1pt white 60% stroke, soft shadow. Fallback when `accessibilityReduceTransparency` or `colorSchemeContrast == .increased`: `Color(.secondarySystemBackground)` + 1.5pt `Color.primary.opacity(0.3)` border.
- `Wordmark`: "B2ND RINGTONEBOX" in a monospaced bold font (`.system(.title, design: .monospaced).weight(.heavy)`), linear gradient green `#3CCB7F` → blue `#4A90E2` → purple `#8A5CF6`; solid `Color.primary` in high-contrast mode.
- `OfflineBadge`: capsule, mint fill `#D8F5E1`, green shield SF Symbol `checkmark.shield.fill`, text "OFFLINE".
- `StagePill`: three segments 1. 選歌 / 2. 選片段 / 3. 安裝 in a glass capsule; active segment white fill; read-only indicator (not tappable) except tapping a completed earlier stage goes back.
- Buttons: `PrimaryButtonStyle` (light blue `#A9D8FF` fill, text `#1C1C1E`, 56pt tall, capsule), `SecondaryButtonStyle` (glass fill, text `#1C1C1E`), `ExportButtonStyle` (peach `#FFB088` → coral `#FF7F7F` gradient, text `#1C1C1E`). Verify text contrast ≥ 7:1 against the lightest stop; darken fills if it fails.
- Accent: orange `#FF8A1F` for the Stage 2 selection window, toggles and progress.
- Dark mode: keep the aurora but at 35% opacity over `Color.black`; cards use dark material; text stays system primary.

## Screens
- Header on every stage: Wordmark + subtitle `app.subtitle` (use `·`) left, OfflineBadge right, StagePill below.
- Stage 1: hero GlassCard with MascotHero, title `stage1.hero`, primary + secondary buttons, formats footnote. Song list in a GlassCard. Footer dock GlassCard: `上次製作：<name>` + `square.and.arrow.up`.
- Stage 2: song title + artist; purpose segmented control; waveform card (bars in soft pink `#F4B6C2`, selected bars white on orange window, single center grip pill, time range above, "已選 N 秒" below); large round play/pause (single state); "換一個推薦片段" secondary capsule; silent hint caption; ExportButtonStyle CTA at bottom.
- Stage 3: name GlassCard with "複製名稱"; PrimaryButtonStyle "設為鈴聲"; hint line; alert-mode warning and guide as GlassCards; Check-In buttons stacked, success card shows small mascot.

## Rules
- Keep all existing behaviour; this milestone is visual only.
- Do not hard-code strings; reuse Localizable.xcstrings keys.
- Dynamic Type up to `.accessibility3` must not clip; StagePill may wrap.
- Build cleanly, then `SCHEME=RingtoneBox ./scripts/testflight.sh`.
