# RingtoneBox repo

B2ND RingtoneBox: offline iOS ringtone maker (BananaTheSecond suite). Design spec lives in the claude.ai Project "B2nd RingtoneBox" (design document v6.0).

## Layout
- `RingtoneBoxSpike/` — Milestone 0 real-device spike (single SpikeView.swift). Not production code.
- `project.yml` — XcodeGen spec. Info.plist keys are defined here; run `xcodegen` after editing, it regenerates Info.plist and the .xcodeproj.
- `docs/spike-checklist.md` — what to record on each device.

## Rules
- Swift 6, iOS 17.0 deployment target, SwiftUI.
- Code comments in English only.
- All audio processing on-device; no network, no analytics SDKs.
- Preview and export must share the same AVMutableComposition + AVMutableAudioMix.
- Build/run happens on the Mac mini (Xcode). Cloud sessions cannot compile; say so when changes are unverified.
