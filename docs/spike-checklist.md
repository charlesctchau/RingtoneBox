# Milestone 0 Spike Checklist

Run on two real devices: iOS 18.x and iOS 26.x. Screen-record every path. After each run, tap "Copy all logs" and paste into the results table.

## Setup per run
1. Set tone name (default `晴天_來電`), purpose, clip length.
2. Source: synthesized 60s tone (440/660 Hz alternating each second), a Files import, or a library track.

## Path A — direct Share Sheet (iOS 26)
| Length | .m4a shows "Use as Ringtone"? | .m4r shows it? | Name kept in Settings (incl. Chinese)? | Auto-jumps to Settings? | Ringtone + Text Tone options? |
|---|---|---|---|---|---|
| 3.0s | | | | | |
| 29.9s | | | | | |
| 30.0s | | | | | |
| 30.1s | | | | | |
| 45.0s | | | | | |

## Path B — Save to Files, then Files -> Share (iOS 26)
Same table as Path A, using B1 (.m4a) and B2 (.m4r). Note whether a system trim prompt appears above 30s.

## Path C — GarageBand (iOS 18)
- Does opening the .m4a in GarageBand create a project automatically?
- Default section length: is a 30s clip truncated at 8 bars (about 16s at 120 BPM)?
- Trailing silence added?
- Name prompt at ringtone export?
- Total taps and time.

## Other checks
- WYSIWYG: preview loop has audible fade-in/out on every loop (AVPlayerLooper keeps audioMix).
- Export log: actual duration vs target (AAC priming may add a few ms).
- Library scan: record Total / Usable / Downloadable / Protected / Other on 3 real phones.
- Library pick: export from an `ipod-library://` assetURL succeeds.
- Voice Memos: Share a memo; does RingtoneBoxSpike appear in the app row? Does the "Inbound openURL" log appear?
- iPad: tone stays local; Split View with Files works.
- `garageband://` detection reports correctly.
