#!/bin/bash
set -eu
cd "$(dirname "$0")"
bundle=${1:-Equalizer.app}
app="$bundle/Contents"
mkdir -p build "$app/MacOS" "$app/Resources"
cp Info.plist "$app/"
export MACOSX_DEPLOYMENT_TARGET=14.2
swift -module-cache-path build/Modules Sources/Icon.swift
mkdir -p build/Icon.iconset
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" build/icon.png --out "build/Icon.iconset/icon_${size}x${size}.png" >/dev/null
    sips -z "$((size*2))" "$((size*2))" build/icon.png --out "build/Icon.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns build/Icon.iconset -o "$app/Resources/Icon.icns"
clang -fobjc-arc -O2 -c Sources/Engine.m -o build/Engine.o
swiftc -module-cache-path build/Modules -parse-as-library -O -import-objc-header Sources/Engine.h Sources/App.swift build/Engine.o -framework CoreAudio -o "$app/MacOS/Equalizer"
codesign --force --sign - "$bundle"
codesign --verify --strict "$bundle"
