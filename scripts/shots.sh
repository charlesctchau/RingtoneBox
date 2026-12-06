#!/bin/bash
# Capture App Store screenshots for RingtoneBox from native-size simulators (no resizing).
# Usage: scripts/shots.sh [lang ...]   (default: zh-Hant en zh-Hans ja ko)
# Output: ~/Desktop/AppStoreShots/RingtoneBox/<lang>/
#   iPhone17Pro_<n>.png      1206 x 2622  (iPhone 17 Pro simulator)
#   iPadPro13inchM5_<n>.png  2064 x 2752  (iPad Pro 13-inch (M5) simulator)
# Uses the DEBUG-only demo mode (-RTB_DEMO / -RTB_SCREEN). Per language the simulator's system
# language and region are switched (with a reboot); original settings are restored at the end.
set -e
cd "$(dirname "$0")/.."
BUNDLE_ID="com.ctchau.RingtoneBox"
OUT="${OUT:-$HOME/Desktop/AppStoreShots/RingtoneBox}"
DEVICES=("iPhone 17 Pro" "iPad Pro 13-inch (M5)")
SCREENS=(home library moment alert install success offline)
if [ $# -gt 0 ]; then LANGS=("$@"); else LANGS=(zh-Hant en zh-Hans ja ko); fi

expected_size() { # $1 file tag -> "WxH"
  case "$1" in
    iPhone*) echo "1206x2622" ;;
    iPad*) echo "2064x2752" ;;
  esac
}

region_for() {
  case "$1" in
    zh-Hant) echo zh_HK ;;
    zh-Hans) echo zh_CN ;;
    en) echo en_US ;;
    ja) echo ja_JP ;;
    ko) echo ko_KR ;;
    *) echo "${1//-/_}" ;;
  esac
}

for LANG_CODE in "${LANGS[@]}"; do
  rm -rf "${OUT:?}/$LANG_CODE" && mkdir -p "$OUT/$LANG_CODE"
done

xcodegen >/dev/null
DERIVED="build/shots"
xcodebuild -project RingtoneBoxSpike.xcodeproj -scheme RingtoneBox -configuration Debug \
  -destination "generic/platform=iOS Simulator" -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO build -quiet
APP="$DERIVED/Build/Products/Debug-iphonesimulator/RingtoneBox.app"
[ -d "$APP" ] || { echo "FAIL: build product not found at $APP"; exit 1; }

# Boot (or reboot) a simulator and re-apply the clean 9:41 status bar, which a reboot clears
boot_clean() {
  xcrun simctl boot "$1" 2>/dev/null || true
  xcrun simctl bootstatus "$1" -b >/dev/null
  xcrun simctl status_bar "$1" override --time "9:41" --batteryState discharging --batteryLevel 100 \
    --wifiBars 3 --cellularMode active --cellularBars 4
}

set_system_language() { # $1 udid, $2 language array (plist syntax), $3 locale
  xcrun simctl spawn "$1" defaults write -g AppleLanguages "$2"
  xcrun simctl spawn "$1" defaults write -g AppleLocale -string "$3"
  xcrun simctl shutdown "$1" 2>/dev/null || true
  boot_clean "$1"
}

for NAME in "${DEVICES[@]}"; do
  UDID=$(xcrun simctl list devices available | grep -F "$NAME (" | head -1 | grep -oE '[0-9A-F-]{36}' || true)
  if [ -z "$UDID" ] && [ "$NAME" = "iPhone 17 Pro" ]; then
    UDID=$(xcrun simctl create "iPhone 17 Pro" com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro)
  fi
  [ -z "$UDID" ] && { echo "FAIL: simulator not found: $NAME"; exit 1; }
  TAG=$(echo "$NAME" | tr -cd '[:alnum:]')
  boot_clean "$UDID"
  xcrun simctl install "$UDID" "$APP"

  ORIG_LANGS=$(xcrun simctl spawn "$UDID" defaults read -g AppleLanguages 2>/dev/null | tr -d '\n' || true)
  ORIG_LOCALE=$(xcrun simctl spawn "$UDID" defaults read -g AppleLocale 2>/dev/null || true)

  # Warm-up: the first launch synthesizes the demo song into Caches
  xcrun simctl launch "$UDID" "$BUNDLE_ID" -RTB_DEMO YES -RTB_SCREEN moment >/dev/null
  sleep 12

  for LANG_CODE in "${LANGS[@]}"; do
    set_system_language "$UDID" "($LANG_CODE)" "$(region_for "$LANG_CODE")"
    n=0
    for SCREEN in "${SCREENS[@]}"; do
      n=$((n + 1))
      file="$OUT/$LANG_CODE/${TAG}_${n}.png"
      xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
      xcrun simctl launch "$UDID" "$BUNDLE_ID" \
        -AppleLanguages "($LANG_CODE)" -AppleLocale "$LANG_CODE" \
        -RTB_DEMO YES -RTB_SCREEN "$SCREEN" >/dev/null
      sleep 6
      xcrun simctl io "$UDID" screenshot "$file" >/dev/null 2>&1
      echo "saved $file ($SCREEN)"
    done
  done

  if [ -n "$ORIG_LANGS" ] && [ -n "$ORIG_LOCALE" ]; then
    set_system_language "$UDID" "$ORIG_LANGS" "$ORIG_LOCALE"
    echo "restored $NAME system language: $ORIG_LANGS $ORIG_LOCALE"
  fi
done

# Verify every file's exact pixel size; fail loudly on any mismatch
BAD=0
for LANG_CODE in "${LANGS[@]}"; do
  for f in "$OUT/$LANG_CODE"/*.png; do
    w=$(sips -g pixelWidth "$f" | awk '/pixelWidth/{print $2}')
    h=$(sips -g pixelHeight "$f" | awk '/pixelHeight/{print $2}')
    want=$(expected_size "$(basename "$f")")
    echo "$(basename "$(dirname "$f")")/$(basename "$f")  ${w}x${h}"
    if [ "${w}x${h}" != "$want" ]; then echo "  !! WRONG SIZE (expected $want)"; BAD=1; fi
  done
done
[ "$BAD" = 0 ] || { echo "SHOTS_FAILED: wrong pixel sizes"; exit 1; }
echo "SHOTS_OK -> $OUT (${LANGS[*]})"
