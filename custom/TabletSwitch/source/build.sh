#!/bin/bash
# Usage: build.sh [release|debug]  (default release). Builds TabletSwitch.kext on macOS with the Xcode command-line SDK. No sudo needed.
set -euo pipefail
cd "$(dirname "$0")"
CFG=${1:-release}; EX=""; [ "$CFG" = debug ] && EX="-DTBSW_DEBUG"
SDK=$(xcrun --sdk macosx --show-sdk-path)
KH="$SDK/System/Library/Frameworks/Kernel.framework/Headers"
OUT=build/TabletSwitch.kext/Contents; rm -rf build; mkdir -p "$OUT/MacOS"
CF="-arch x86_64 -mmacosx-version-min=12.0 -isysroot $SDK -I$KH -mkernel -fapple-kext -nostdinc -DKERNEL -DKERNEL_PRIVATE -DDRIVER_PRIVATE -DAPPLE -DNeXT -O2 -Wall $EX"
xcrun clang $CF -c kmod_info.c -o build/kmod_info.o
xcrun clang++ $CF -std=c++17 -fno-rtti -fno-exceptions -fno-builtin -c TabletSwitch.cpp -o build/TabletSwitch.o
xcrun clang++ -arch x86_64 -mmacosx-version-min=12.0 -isysroot "$SDK" -nostdlib -Xlinker -kext -Xlinker -export_dynamic \
  build/kmod_info.o build/TabletSwitch.o -lkmodc++ -lkmod -lcc_kext -o "$OUT/MacOS/TabletSwitch"
cp Info.plist "$OUT/Info.plist"
plutil -lint "$OUT/Info.plist"
echo "Built ($CFG):"; shasum -a 256 "$OUT/MacOS/TabletSwitch"
