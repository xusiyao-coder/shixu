#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p "outputs/拾序.app/Contents/MacOS" "outputs/拾序.app/Contents/Resources" .build/cache
app="outputs/拾序.app"
cp work/Info.plist "$app/Contents/Info.plist"
cp work/read.js work/AppIcon.icns "$app/Contents/Resources/"
xcrun swiftc -sdk "$(xcrun --sdk macosx --show-sdk-path)" -target "$(uname -m)-apple-macosx14.0" -module-cache-path .build/cache work/{Store,UI,Lines,Importer,BatchEditor}.swift -o "$app/Contents/MacOS/Shixu"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
