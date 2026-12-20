#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ "$(uname -s)" != Darwin ]] || ! xcrun --find swiftc >/dev/null 2>&1; then
    echo "Use macOS with Apple Command Line Tools. Run xcode-select --install to install them." >&2
    exit 1
fi
case "${1:-}" in
    "") targets=("$(uname -m)") ;;
    --universal) targets=(arm64 x86_64) ;;
    *) echo "Usage: ./build.sh [--universal]" >&2; exit 1 ;;
esac
mkdir -p build
scratch=$(mktemp -d build/compile.XXXXXX)
trap 'rm -rf "$scratch"' EXIT
app="$scratch/Risca.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
swift Icon.swift
iconutil -c icns build/AppIcon.iconset -o "$app/Contents/Resources/AppIcon.icns"
slices=()
for arch in "${targets[@]}"; do
    echo "Building for ${arch}..."
    swiftc -O -target "$arch-apple-macosx14.0" Drawing.swift Editor.swift Keys.swift Risca.swift -o "$scratch/$arch"
    slices+=("$scratch/$arch")
done
lipo -create "${slices[@]}" -output "$app/Contents/MacOS/Risca"
architectures=$(lipo -archs "$app/Contents/MacOS/Risca")
for arch in "${targets[@]}"; do
    [[ " $architectures " == *" $arch "* ]] || exit 1
done
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.risca.capture</string>
<key>CFBundleExecutable</key><string>Risca</string>
<key>CFBundleName</key><string>Risca</string>
<key>CFBundleIconFile</key><string>AppIcon.icns</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSScreenCaptureUsageDescription</key><string>O Risca captura uma imagem do monitor que você escolher para recortar e anotar localmente.</string>
</dict></plist>
PLIST
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict --all-architectures "$app"
if [[ -e build/Risca.app ]]; then
    mv build/Risca.app "$scratch/previous.app"
fi
mv "$app" build/Risca.app
echo "Built: build/Risca.app"
