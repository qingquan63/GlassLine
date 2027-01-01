#!/bin/bash
set -eu
cd "$(dirname "$0")"
dest="${1:-./GlassLine.app}"
mkdir -p "$dest/Contents/MacOS"
cp Info.plist "$dest/Contents/"
mkdir -p "$dest/Contents/Resources"
cp Resources/* "$dest/Contents/Resources/"
swiftc -swift-version 5 -O main.swift Language.swift Drag.swift Styles.swift Mini.swift -o "$dest/Contents/MacOS/GlassLine"
codesign --force --sign - "$dest"
codesign --verify --strict "$dest"
