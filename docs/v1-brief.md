# Task brief: RingtoneBox v1 first TestFlight build

Read `docs/design-v6.2.md` first. Spike code in `RingtoneBoxSpike/SpikeView.swift` has working, device-verified snippets (composition + audio mix, export, share sheet presentation, library scan, file import) — reuse them.

## Goal
An end-to-end usable app on iOS 26 with plain native SwiftUI UI: pick a song (library or Files), choose a 30s / 3s moment with preview, export, install via "Use as Ringtone", Check-In. Uploaded to TestFlight.

## Target setup (already in project.yml)
- Target `RingtoneBox`, bundle `com.ctchau.RingtoneBox`, iOS 26.0, Swift 6, iPhone + iPad.
- Sources in `RingtoneBox/`. Info.plist keys are defined in `project.yml`; run `xcodegen` after any change.

## Suggested structure
```
RingtoneBox/
  App/RingtoneBoxApp.swift            app entry, onOpenURL intake
  App/AppModel.swift                  @Observable stage router + shared state
  Library/LibraryScanner.swift        permission, buckets, LibraryTrack
  Library/FileImporter.swift          security-scoped copy into WorkingAudio/
  Audio/ToneComposer.swift            composition + mix builder (single source)
  Audio/TonePreview.swift             AVQueuePlayer + AVPlayerLooper
  Audio/ToneExporter.swift            export, duration guard
  Audio/WaveformAnalyzer.swift        RMS bins + candidate windows (off main actor)
  Install/ToneNameRegistry.swift      default name, sanitize, collision suffix
  Install/ShareSheet.swift            UIActivityViewController presenter
  Views/Stage1PickView.swift
  Views/Stage2MomentView.swift
  Views/WaveformWindowView.swift
  Views/Stage3InstallView.swift
  Views/CheckInView.swift
  Resources/Localizable.xcstrings
  Resources/PrivacyInfo.xcprivacy
  Resources/Assets.xcassets            copy AppIcon from RingtoneBoxSpike
```

## Rules
- Code comments in English only.
- No network calls, no third-party packages.
- Swift 6 strict concurrency: UI types `@MainActor`; heavy audio work in `nonisolated` async functions or actors.
- Keep each file focused and under ~300 lines.
- Do not modify `RingtoneBoxSpike/` except to keep it building.

## Acceptance checklist (verify on device via TestFlight)
1. Library permission prompt, denied card, 4 states render correctly.
2. Files import of .mp3 / .m4a / .wav opens Stage 2.
3. Share a Voice Memo to RingtoneBox -> opens Stage 2.
4. Window is true scale; drag moves it; cannot exceed 30.000s; alert mode = 3s.
5. Preview loops with audible fades; play button single state.
6. Exported file duration <= 30.000s; name defaults to `<title>_來電`.
7. Second install of the same name is auto-suffixed (" 2").
8. "設為鈴聲" -> Use as Ringtone installs and opens Settings; Check-In appears on return.
9. Alert mode shows warning before sharing and the 2-step guide after.
10. Footer re-share works after relaunch.

## Build & upload
```
xcodegen
xcodebuild -project RingtoneBoxSpike.xcodeproj -scheme RingtoneBox -destination 'generic/platform=iOS' build
SCHEME=RingtoneBox ./scripts/testflight.sh
```
Fix all compile errors and warnings before uploading. Commit in small steps on branch `app/v1` and push.
