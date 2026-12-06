# Task brief: App Store screenshots (5 languages, iPhone Pro Max + iPad 13")

Reference implementation: `../PixelMediaBox/shots.sh` (clone https://github.com/charlesctchau/PixelMediaBox if missing). Port it to `scripts/shots.sh` for RingtoneBox.

## Output
App Store Connect (Dec 2026) shows one iPhone slot: "配備動態島的 iPhone（中型顯示器）", accepting 1206 x 2622 or 1179 x 2556 portrait, plus iPad 13" (2064 x 2752). Capture natively, no resizing:
`~/Desktop/AppStoreShots/RingtoneBox/<lang>/` for zh-Hant, en, zh-Hans, ja, ko:
- `iPhone17Pro_<n>.png` — iPhone 17 Pro simulator, must be exactly 1206 x 2622
- `iPadPro13inchM5_<n>.png` — iPad Pro 13-inch (M5) simulator, must be exactly 2064 x 2752
After capture, verify every file's pixel size with `sips -g pixelWidth -g pixelHeight` and fail loudly if any differs (PixelMediaBox's first run produced wrong sizes). Portrait only, max 10 per device per language.
Same flow as PixelMediaBox: set simulator system language + region per language and reboot, 9:41 clean status bar, restore original settings at the end. Build with `xcodegen` + `xcodebuild -scheme RingtoneBox -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO`. Bundle id `com.ctchau.RingtoneBox`.

## Demo mode (DEBUG builds only, `#if DEBUG`)
The simulator has no music library, so add launch arguments that put the app into a deterministic screenshot state:
- `-RTB_DEMO YES`: library scan returns a fixed fake list (12 tracks, invented titles/artists, e.g. "Sunny Morning — Banana Band"; counts "230 of 13506"), and opening any track loads a bundled demo audio.
- Demo audio: generate at first launch into Caches with AVAudioFile (a 3-minute royalty-free synthesized melody with clear loud/quiet sections so the waveform looks musical). Do not ship any copyrighted audio.
- `-RTB_SCREEN <name>`: jump straight to a screen:
  1. `home` — Stage 1 hero with mascot
  2. `library` — song list with search bar and download hint
  3. `moment` — Stage 2, ringtone mode, window on a highlight, play button visible
  4. `alert` — Stage 2, text tone mode
  5. `install` — Stage 3 card with name "Sunny Morning_Ringtone" (localized suffix)
  6. `success` — Check-In success card with mascot
  7. `offline` — OFFLINE explainer sheet over Stage 1
- Disable the splash when `-RTB_SCREEN` is set. Release builds must ignore these arguments.

## Rules
- Use invented song names only (no real artists).
- Do not commit screenshots to the repo (AppStoreShots/ is git-ignored).
- After capture, list the output files and their pixel sizes.
