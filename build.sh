#!/bin/zsh
# Build ChooseWith.app and install it to ~/Applications.
#
# Signing: uses your "Developer ID Application" certificate if one is in the
# keychain (or SIGN_ID="Developer ID Application: Name (TEAMID)"), otherwise signs
# ad hoc, which only runs on this Mac.
#
# Release: NOTARIZE=1 ./build.sh  also notarizes with Apple, staples the ticket and
# writes dist/ChooseWith.zip. Needs a notarytool keychain profile, created once with:
#   xcrun notarytool store-credentials OpenWithPopup --apple-id you@example.com --team-id TEAMID
# (override the profile name with NOTARY_PROFILE=...).
set -euo pipefail
cd "${0:A:h}"

APP=build/ChooseWith.app
DEST="$HOME/Applications/ChooseWith.app"
# Keychain profile saved with notarytool store-credentials (named before the rename).
NOTARY_PROFILE="${NOTARY_PROFILE:-OpenWithPopup}"

if [[ -z "${SIGN_ID:-}" ]]; then
  SIGN_ID=$(security find-identity -v -p codesigning | sed -n 's/.*"\(Developer ID Application:[^"]*\)".*/\1/p' | head -1)
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Info.plist "$APP/Contents/Info.plist"
# The MIT license ships inside the app, so every copy carries its notice.
cp LICENSE "$APP/Contents/Resources/LICENSE"
# App icon: compiled from the Icon Composer file (Assets.car for macOS 26+, plus
# AppIcon.icns for older systems).
xcrun actool Resources/AppIcon.icon --compile "$APP/Contents/Resources" --platform macosx \
  --minimum-deployment-target 13.0 --app-icon AppIcon \
  --output-partial-info-plist build/icon-partial.plist >/dev/null
swiftc -O -swift-version 5 -target arm64-apple-macos13 -o build/cw-arm64 Sources/*.swift
swiftc -O -swift-version 5 -target x86_64-apple-macos13 -o build/cw-x86_64 Sources/*.swift
lipo -create build/cw-arm64 build/cw-x86_64 -output "$APP/Contents/MacOS/ChooseWith"

if [[ -n "$SIGN_ID" ]]; then
  echo "Signing with: $SIGN_ID"
  codesign --force --options runtime --timestamp --sign "$SIGN_ID" "$APP"
else
  echo "No Developer ID certificate found; signing ad hoc (runs on this Mac only)."
  codesign --force --sign - "$APP"
fi
codesign --verify --strict "$APP"

if [[ "${NOTARIZE:-0}" == 1 ]]; then
  [[ -n "$SIGN_ID" ]] || { echo "Notarizing needs a Developer ID certificate."; exit 1; }
  mkdir -p dist
  ditto -c -k --keepParent "$APP" build/notarize.zip
  xcrun notarytool submit build/notarize.zip --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$APP"
  spctl --assess --type execute --verbose "$APP"
  VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Info.plist)
  ZIP="dist/ChooseWith-$VERSION.zip"
  rm -f "$ZIP"
  ditto -c -k --keepParent "$APP" "$ZIP"
  echo "Release: $ZIP"
  echo "SHA-256: $(shasum -a 256 "$ZIP" | cut -d' ' -f1)"
fi

# The app stays running in the background; quit the old copy before replacing it.
pkill -x ChooseWith || true
pkill -x OpenWithPopup || true
mkdir -p "$HOME/Applications"
rm -rf "$DEST"
cp -R "$APP" "$DEST"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$DEST"

echo "Installed $DEST"
echo "Open it from ~/Applications (or: open \"$DEST\") to add extensions in Settings."
