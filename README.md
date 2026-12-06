# B2nd RingtoneBox

Turn your own songs and audio clips into iPhone ringtones and text tones, right on the device.
0 ads · 0 subscription · 0 tracking. Part of the BananaTheSecond (B2nd) series, alongside [B2nd PixelBox](https://github.com/charlesctchau/PixelMediaBox).

## Features
- Pick DRM-free songs from your music library, or import M4A / MP3 / WAV from Files or Voice Memos.
- Choose a 30-second ringtone or 3-second text tone on a true-scale waveform, with suggested highlights, ±0.1s / ±1s nudges and fades.
- Installs through iOS 26's native "Use as Ringtone" share action. No computer, no GarageBand.
- Prevents the two silent install failures (duplicate name, over 30 seconds) before sharing.
- Everything runs on-device with AVFoundation. No network, no analytics, no accounts.
- Languages: Traditional Chinese, Simplified Chinese, English, Japanese, Korean.

## Requirements
- iOS / iPadOS 26.0+, Xcode 26+, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

## Build
```
brew install xcodegen
xcodegen
open RingtoneBoxSpike.xcodeproj   # scheme: RingtoneBox
```
Set your own Team in Signing & Capabilities (or `export DEVELOPMENT_TEAM=XXXXXXXXXX` before `xcodegen`).

## Layout
- `RingtoneBox/` — the app (SwiftUI, Swift 6).
- `RingtoneBoxSpike/` — the Milestone 0 real-device spike used to verify iOS ringtone behaviour.
- `docs/` — design spec, spike findings and implementation briefs.
- `scripts/testflight.sh` — archive + upload with an App Store Connect API key (keys are read from `~/.ringtonebox.env`, never from the repo).

## Privacy
See [PRIVACY.md](PRIVACY.md).

## License
Source code: MIT, see [LICENSE](LICENSE). The BananaTheSecond name, mascot and icon are not covered.
