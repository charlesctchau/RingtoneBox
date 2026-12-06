# Task brief: Splash + About screens cloned from PixelMediaBox

Source: https://github.com/charlesctchau/PixelMediaBox (public, MIT, same author). Clone it read-only next to this repo:
`git clone --depth 1 https://github.com/charlesctchau/PixelMediaBox ../PixelMediaBox`
Port the code, do not add it as a dependency. Keep the same look and motion so both B2ND apps feel like one series.

## Assets (already copied into RingtoneBox/Assets.xcassets)
- `PixelBanana`, `PixelBananaWave`, `PixelBananaBlink` — 27x32 animated brand sprite frames.
- `LaunchPixel` (189x224) and `LaunchWhite` colour — static launch screen.

## 1. Launch screen
- Add to the RingtoneBox target Info properties in `project.yml`:
  `UILaunchScreen: { UIColorName: LaunchWhite, UIImageName: LaunchPixel, UIImageRespectsSafeAreaInsets: true }`
  (replace the current empty `UILaunchScreen: {}`), then `xcodegen`.

## 2. Splash (port from `Sources/PixelMediaBoxApp.swift`)
- Port `SplashView`, `PixelParticleField`, `AnimatedBrandTitle` into `RingtoneBox/Brand/Splash.swift`.
- Root: ZStack of the app content + SplashView overlay, hidden after 1.6s with a 0.4s ease-out fade, exactly as PixelMediaBox does.
- Texts: `BANANATHESECOND` (animated title), second line `RINGTONE` (instead of `PIXEL`), third line `0 ADS • 0 SUBSCRIPTION • 0 TRACKING`.
- Keep logo frame width 189 so launch -> splash has no jump.
- Reduce Motion: skip particles and letter pop; show static title.

## 3. About / Support (port from `Sources/SupportView.swift`)
- Port `AppLinks`, `SupportPrompt`, `SuccessTracker` + `trackSuccess(_:)`, `SupportView`, `SNSLink` into `RingtoneBox/Brand/About.swift`.
- Port helpers they need: `PixelMascotView` (Sources/PreviewViews.swift), `PixelSpriteView` (Sources/PixelArtEngine.swift), `SquashStretch` / `squashStretch` (Sources/PixelIconAnimations.swift). Map `iosGlass(cornerRadius:tint:)` to the existing RingtoneBox `GlassCard` modifier (add a tint parameter if missing) and `MeshBackdropView` to the RingtoneBox aurora background.
- `AppLinks` for RingtoneBox:
  - brand `BananaTheSecond`, youtube / website / instagram / facebook / x unchanged.
  - `github`: `https://github.com/charlesctchau` (RingtoneBox repo is not public); `isOpenSource = false`.
  - `appStoreReview`: `https://apps.apple.com/app/id<APPLE_ID>?action=write-review` — `<APPLE_ID>` is the numeric Apple ID shown in App Store Connect > RingtoneBox > App Information. Leave a TODO constant if unknown.
- `SupportPrompt` keys: prefix `rtb.` instead of `pmb.`.
- Success event for `trackSuccess`: increment when the user taps "設定成功了！" in Check-In.
- Entry point: small `info.circle` / pixel button in the shared header (next to OFFLINE badge) opens `SupportView` as a sheet.
- Strings: PixelMediaBox uses `L("中文")`; convert each to Localizable.xcstrings keys (`about.title`, `about.free_note`, `about.rate`, `about.footer`, `about.milestone_card`, `common.close`) with zh-Hant + en.

## 4. Mascot use across RingtoneBox
- Use `PixelMascotView` (animated sprite) for the About page, empty states and the Check-In success card, for series consistency.
- Keep `MascotPixel` (large, detailed pixel banana) for the Stage 1 hero card.

## Rules
- Code comments in English only. No network calls except opening the external links via `openURL`.
- Update `PrivacyInfo.xcprivacy` only if a new required-reason API is used (StoreKit `requestReview` does not need one).
- Build, commit, push, then `SCHEME=RingtoneBox ./scripts/testflight.sh`.
