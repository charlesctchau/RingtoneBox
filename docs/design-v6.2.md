# Design Document v6.2: B2ND RingtoneBox (iOS 26-Only v1.0)

Canonical copy lives in the claude.ai Project "B2nd RingtoneBox" (`claude/b2nd_ringtonebox_design_document_v6_2.md`). This repo copy is for Claude Code on the Mac mini. If they differ, the Project copy wins.

**Platform:** iOS 26.0+ / iPadOS 26.0+ (Swift 6, SwiftUI, AVFoundation, MediaPlayer)
**Privacy:** 100% on-device · zero ads · zero subscriptions · zero tracking

## 1. Design Locks
1. Native install only: one "設為鈴聲" button opens the Share Sheet; user taps "Use as Ringtone"; iOS installs, assigns to primary line, opens Settings > Ringtone.
2. Prevent, don't detect: iOS reports `completed=true` even when install fails (duplicate name, over 30s). Block both before sharing.
3. WYSIWYG audio: preview and export share one `AVMutableComposition` + one `AVMutableAudioMix` (linear ramps).
4. Three stages: 選歌 → 選片段 → 安裝.
5. zh-Hant + en; Reduce Transparency / Increase Contrast fallbacks; VoiceOver labels.

## 2. Verified iOS 26 behaviour (spike)
- Action appears for `.m4a` file URLs; activity type `com.apple.ToneLibrary.CustomRingtoneAction`.
- Filename (without extension, Chinese OK) becomes the tone name.
- Auto-assigns primary-line ringtone only; secondary SIM unchanged.
- No Text Tone option in the action; installed tones are listed in Text Tone too.
- Duplicate name (name-based, not content): alert "Duplicate Ringtone", nothing installed.
- Over 30s: alert "File Too Large", no trim, nothing installed. Exactly 30.000s installs.
- `completionWithItemsHandler`: `completed=true`, `error=nil` even on failure.
- `ipod-library://` export (.m4a, .mp3) works; duration ±0.001s.
- Library buckets: un-downloaded Apple Music items report `hasProtectedAsset == false`, `isCloudItem == true`.

## 3. Flow
```
Stage 1 Pick Song
  ├─ "選擇我的歌曲" -> music permission -> buckets -> 4 states -> song list
  ├─ "從「檔案」或語音備忘錄匯入" (fileImporter) and inbound onOpenURL
  └─ footer "上次製作：<name>" + share icon (re-share last .m4a)
Stage 2 Choose Moment
  ├─ header: title + artist; segmented 來電鈴聲 (30s) / 簡訊提示音 (3s)
  ├─ waveform, true-scale fixed window, single center grabber
  ├─ play/pause loop preview, 換一個推薦片段, silent hint, Advanced sheet
  └─ "製作鈴聲並前往安裝"
Name Check -> Stage 3 Install -> Check-In
```

## 4. Specs
### 4.1 Stage 1
Buckets in order: Protected `hasProtectedAsset`; Usable `assetURL != nil`; In Cloud `assetURL == nil && isCloudItem`; Other.
States: 1 empty (`total == 0`, Files import primary); 2 none usable + some in cloud ("%d 首歌曲在雲端，下載後才能確認是否可用"); 3 all protected; 4 mixed ("你的 %1$d 首歌曲中有 %2$d 首可用", search, sort 最近加入 / 歌曲名稱, Usable only by default).
Denied permission: card + button opening `UIApplication.openSettingsURLString` + Files fallback.
Files import: copy to `Application Support/WorkingAudio/` after `startAccessingSecurityScopedResource()`.

### 4.2 Stage 2
- `windowLength`: ringtone `min(30.0, duration)`, alert `min(3.0, duration)`; never above 30.000s.
- `windowWidthRatio = min(1, windowLength / duration)`; min 44pt hit target; single center grip; time range above, "已選 N 秒" below.
- `initialStart = min(max(0, duration - windowLength), min(15, duration * 0.15))`.
- Candidates ("換一個推薦片段"): top RMS windows with `|t_i - t_j| >= windowLength`; cycle.
- Waveform: RMS bins computed off main actor with `AVAssetReader` (mono float), ~200 bins; render progressively.
- Fades: ringtone 0.50s in / 1.00s out; alert 0.10s / 0.20s; short clips `in = min(0.50, 0.033L)`, `out = min(1.00, 0.067L)`. Advanced sheet: fade sliders 0–2s, start nudge ±0.1s.
- Preview: `AVPlayerItem(asset: composition)`, `item.audioMix = mix`, `AVQueuePlayer` + `AVPlayerLooper`; audio session `.playback`.
- Export: `AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetAppleM4A)`, `audioMix = mix`, `try await export(to:as: .m4a)`.
- Play/Pause shows only current state ("播放試聽" / "暫停"); largest control.

### 4.3 Name Check
- Default `<title>_來電` / `<title>_提示音`; strip `/ \ : ? % * | " < >`; trim; max 40 chars.
- Registry `installedToneNames: [String]` in UserDefaults; append only on "設定成功了！".
- Collision: append " 2", " 3", ... and show "已有同名鈴聲，已自動改名"; name editable.
- Duration guard: load exported duration; if > 30.000s re-export with window shortened by overshoot + 0.01s.
- Output file: `Application Support/Exports/<name>.m4a` (overwrite).

### 4.4 Stage 3
- Ringtone mode card: name + "複製名稱" + primary "設為鈴聲" + hint "在選單中點選「設為鈴聲」".
- Alert mode: warning card first ("iOS 會同時把電話鈴聲換成這段提示音，安裝後需要手動改回原本的鈴聲。" + "我知道了，繼續"); after return show 2-step guide (簡訊提示音 → 選「name」; 電話鈴聲 → 改回原本的鈴聲) with Copy Name.
- Present `UIActivityViewController([fileURL])` from the top-most view controller; iPad popover anchored to the button.
- On completion: if `activityType` raw value == `com.apple.ToneLibrary.CustomRingtoneAction`, show Check-In when the app becomes active again; otherwise stay.
- Check-In: "設定成功了！" (save name; optional second-SIM and single-contact guides), "出現「鈴聲重複」" (rename field prefilled with next suffix; copy file to new name; re-share), "遇到其他問題" (troubleshooting text + copy local summary: iOS version, mode, activity type, duration).

## 5. Visual
v1 TestFlight uses plain native SwiftUI (List / Form / buttons, system colours). B2ND skin (pastel aurora glass, pixel robot-banana mascot, OFFLINE badge, gradient wordmark) is Milestone 4 and out of scope for the first build.

## 6. Strings
Build `Localizable.xcstrings` with zh-Hant (development language) and en. Use positional `%1$d` / `%2$d` where order differs. Key list: see the Project doc Section 6.

## 7. Config
- Info.plist: `NSAppleMusicUsageDescription`, `LSSupportsOpeningDocumentsInPlace = false`, `ITSAppUsesNonExemptEncryption = false`, `CFBundleDocumentTypes` (public.audio, public.mp3, public.mpeg-4-audio, com.apple.m4a-audio, public.aiff-audio, com.microsoft.waveform-audio).
- `PrivacyInfo.xcprivacy`: no tracking, no collected data, UserDefaults reason `CA92.1`.
