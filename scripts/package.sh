#!/bin/zsh
# Makes a release build of SiteForge.app and a zip of it in dist/.
#   scripts/package.sh
# Signing: uses SIGN_IDENTITY, else the first "Developer ID Application" identity, else the first
# "Apple Development" identity, always with the hardened runtime. It never signs ad hoc: the in-app
# updater installs only an app that is signed by the same team as the running one.
# Notarization: only with a Developer ID identity and a notarytool keychain profile in NOTARY_PROFILE
# (xcrun notarytool store-credentials <name>). Otherwise it is skipped, and the script says so.
set -euo pipefail
here=${0:A:h:h}
name=SiteForge
export PATH="$HOME/.blood/bin:$PATH"
source_app="$here/$name.app"
version=$(plutil -extract CFBundleShortVersionString raw "$source_app/Contents/Info.plist")
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT

identity="${SIGN_IDENTITY:-}"
find_identity() { security find-identity -v -p codesigning 2>/dev/null | grep -m1 -o "\"$1: [^\"]*\"" | tr -d '"' || true; }
[[ -n "$identity" ]] || identity=$(find_identity "Developer ID Application")
[[ -n "$identity" ]] || identity=$(find_identity "Apple Development")
[[ -n "$identity" && "$identity" != "-" ]] || { echo "no signing identity: the updater refuses unsigned and ad hoc apps"; exit 1; }

app="$stage/$name.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp -X "$source_app/Contents/Resources/Assets.car" "$source_app/Contents/Resources/AppIcon.icns" "$app/Contents/Resources/"
cp -X "$source_app/Contents/Info.plist" "$app/Contents/Info.plist"
plutil -replace CFBundleVersion -string "$(date +%Y%m%d%H%M)" "$app/Contents/Info.plist"
(cd "$here/blood-engine" && blood build -o "$app/Contents/MacOS/$name")
chmod 755 "$app/Contents/MacOS/$name"
built=$("$app/Contents/MacOS/$name" version)
[[ "$built" == "$version" ]] || { echo "APP_VERSION in update.blood ($built) and Info.plist ($version) differ"; exit 1; }

xattr -cr "$app"
codesign --force --options runtime --timestamp --sign "$identity" "$app"
codesign --verify --deep --strict "$app"

mkdir -p "$here/dist"
zip="$here/dist/$name-$version.zip"
rm -f "$zip"
ditto -c -k --keepParent "$app" "$zip"
echo "signed:    $identity"
echo "packaged:  $zip"

if [[ "$identity" == Developer\ ID\ Application* && -n "${NOTARY_PROFILE:-}" ]]; then
  xcrun notarytool submit "$zip" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$app"
  rm -f "$zip"
  ditto -c -k --keepParent "$app" "$zip"
  spctl --assess --type execute --verbose "$app"
  echo "notarized: yes, stapled, repackaged"
else
  echo "notarized: no (needs a Developer ID Application identity and NOTARY_PROFILE). Other Macs will block this build when it is downloaded in a browser."
fi
