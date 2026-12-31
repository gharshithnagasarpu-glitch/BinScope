#!/bin/zsh
set -eu
cd "$(dirname "$0")"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
app="$stage/BinScope.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources"
swiftc -swift-version 5 -parse-as-library Core.swift Inputs.swift App.swift -o "$app/MacOS/BinScope"
cp Info.plist "$app/"
cp Knowledge.json CaseLessons.json ExpertCards.json "$app/Resources/"
ditto KnowledgeGuides "$app/Resources/KnowledgeGuides"
if [[ -f BinScope.icns ]]; then cp BinScope.icns "$app/Resources/"; fi
xattr -cr "$stage/BinScope.app"
codesign --force --sign - "$stage/BinScope.app"
codesign --verify --deep --strict "$stage/BinScope.app"
ditto -c -k --norsrc --noextattr --keepParent "$stage/BinScope.app" "../BinScope.zip"
ditto -x -k "../BinScope.zip" "$stage/extracted"
codesign --verify --deep --strict "$stage/extracted/BinScope.app"
rm -rf "../BinScope.app"
ditto --noextattr --norsrc "$stage/BinScope.app" "../BinScope.app"
xattr -cr "../BinScope.app" || true
codesign --verify --deep --strict "../BinScope.app" || codesign --verify "../BinScope.app"
shasum -a 256 "../BinScope.zip"
