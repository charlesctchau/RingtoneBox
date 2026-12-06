#!/bin/zsh
# Archive and upload RingtoneBoxSpike to TestFlight over SSH.
# Required env vars (put them in ~/.ringtonebox.env):
#   DEVELOPMENT_TEAM   Apple Developer Team ID (10 chars)
#   ASC_KEY_ID         App Store Connect API key ID
#   ASC_ISSUER_ID      App Store Connect API issuer ID
#   ASC_KEY_PATH       Absolute path to AuthKey_<KEY_ID>.p8
set -euo pipefail
cd "$(dirname "$0")/.."

[[ -f ~/.ringtonebox.env ]] && source ~/.ringtonebox.env
: "${DEVELOPMENT_TEAM:?}" "${ASC_KEY_ID:?}" "${ASC_ISSUER_ID:?}" "${ASC_KEY_PATH:?}"
export DEVELOPMENT_TEAM

# Codesign over SSH needs the login keychain unlocked.
# Skip the prompt when it is already unlocked so non-interactive runs do not hang.
KEYCHAIN=~/Library/Keychains/login.keychain-db
if ! security show-keychain-info "$KEYCHAIN" >/dev/null 2>&1; then
  if [[ -t 0 ]]; then
    security unlock-keychain "$KEYCHAIN"
  else
    echo "Login keychain is locked and no terminal is attached."
    echo "Run: security unlock-keychain $KEYCHAIN   then rerun this script."
    exit 1
  fi
fi

# Use a timestamp build number so every upload is unique
BUILD_NUMBER=$(date +%Y%m%d%H%M)
SCHEME="${SCHEME:-RingtoneBoxSpike}"
BUILD_DIR="build/$SCHEME"
rm -rf "$BUILD_DIR"

xcodegen

AUTH=(-allowProvisioningUpdates
      -authenticationKeyPath "$ASC_KEY_PATH"
      -authenticationKeyID "$ASC_KEY_ID"
      -authenticationKeyIssuerID "$ASC_ISSUER_ID")

xcodebuild archive \
  -project RingtoneBoxSpike.xcodeproj \
  -scheme "$SCHEME" \
  -destination 'generic/platform=iOS' \
  -archivePath "$BUILD_DIR/$SCHEME.xcarchive" \
  CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" \
  "${AUTH[@]}"

cat > "$BUILD_DIR/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>teamID</key><string>${DEVELOPMENT_TEAM}</string>
  <key>signingStyle</key><string>automatic</string>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
PLIST

xcodebuild -exportArchive \
  -archivePath "$BUILD_DIR/$SCHEME.xcarchive" \
  -exportOptionsPlist "$BUILD_DIR/ExportOptions.plist" \
  -exportPath "$BUILD_DIR/export" \
  "${AUTH[@]}"

echo "Uploaded $SCHEME build $BUILD_NUMBER. Check App Store Connect > TestFlight in ~10-20 min."
