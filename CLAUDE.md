# RingtoneBox repo

B2ND RingtoneBox: offline iOS ringtone maker (BananaTheSecond suite). Design spec lives in the claude.ai Project "B2nd RingtoneBox" (design document v6.2; repo copy in docs/design-v6.2.md).

## Layout
- `RingtoneBox/` — v1 app target (iOS 26.0, bundle com.ctchau.RingtoneBox).
- `RingtoneBoxSpike/` — Milestone 0 real-device spike (single SpikeView.swift). Not production code; reuse its verified snippets.
- `docs/design-v6.2.md` — current design spec. `docs/v1-brief.md` — current implementation task.
- `project.yml` — XcodeGen spec. Info.plist keys are defined here; run `xcodegen` after editing, it regenerates Info.plist and the .xcodeproj.
- `docs/spike-checklist.md` — what to record on each device.
- TestFlight: `SCHEME=RingtoneBox ./scripts/testflight.sh` (default scheme is the spike).

## Rules
- Swift 6, SwiftUI. App target iOS 26.0; spike target iOS 17.0.
- Code comments in English only.
- All audio processing on-device; no network, no analytics SDKs.
- Preview and export must share the same AVMutableComposition + AVMutableAudioMix.
- Build/run happens on the Mac mini (Xcode). Cloud sessions cannot compile; say so when changes are unverified.
