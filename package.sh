#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
./build.sh --universal
mkdir -p dist
stage=$(mktemp -d build/package.XXXXXX)
trap 'rm -rf "$stage"' EXIT
ditto --norsrc --noextattr --noacl build/Risca.app "$stage/Risca.app"
codesign --verify --strict --all-architectures "$stage/Risca.app"
ln -s /Applications "$stage/Applications"
hdiutil create -quiet -ov -volname Risca -srcfolder "$stage" -fs HFS+ -format UDZO dist/Risca.dmg
cd dist
hdiutil verify Risca.dmg
shasum -a 256 Risca.dmg > SHA256SUMS
cat SHA256SUMS
