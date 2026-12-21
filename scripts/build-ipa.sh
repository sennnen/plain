#!/bin/bash
# Builds an unsigned Plain.ipa. Sideloadly, AltStore and similar re-sign it with your Apple ID when installing.
set -euo pipefail
cd "$(dirname "$0")/.."
xcodegen generate >/dev/null
OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT
xcodebuild -project Plain.xcodeproj -scheme Plain -configuration Release -sdk iphoneos \
  -derivedDataPath "${DERIVED:-$OUT/dd}" CODE_SIGNING_ALLOWED=NO build 2>&1 | grep -E " error: |\*\* BUILD" || true
mkdir "$OUT/Payload"
cp -R "${DERIVED:-$OUT/dd}/Build/Products/Release-iphoneos/Plain.app" "$OUT/Payload/"
rm -f Plain.ipa
(cd "$OUT" && zip -qry "$OLDPWD/Plain.ipa" Payload)
ls -lh Plain.ipa
