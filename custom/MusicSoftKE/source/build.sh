#!/bin/bash
# Usage: build.sh [release|debug] <path to Lilu 1.7.2 SDK dir holding Headers/ and Library/> <output dir>
# The Lilu headers are the same in its RELEASE and DEBUG zips; -DDEBUG is what turns DBGLOG on.
set -euo pipefail
CFG=$1; LILU=$2; OUT=$3; HERE="$(cd "$(dirname "$0")" && pwd)"; EX=(); [ "$CFG" = debug ] && EX=(-DDEBUG=1)
SDK="$(xcrun --sdk macosx --show-sdk-path)"; CXX="$(xcrun -f clang++)"; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
CF=(-arch x86_64 -isysroot "$SDK" -mmacosx-version-min=11.0 -mkernel -nostdinc -fno-builtin -fno-rtti -fno-exceptions
    -fno-stack-protector -D__ACIDANTHERA_MAC_SDK -DPRODUCT_NAME=MusicSoftKE -DMODULE_VERSION=0.1.0 ${EX[@]+"${EX[@]}"}
    -I"$SDK/System/Library/Frameworks/Kernel.framework/Headers" -I"$LILU" -std=c++17 -O2 -Wall -Wno-unused-variable)
"$CXX" "${CF[@]}" -c "$HERE/MusicSoftKE.cpp" -o "$T/MusicSoftKE.o"
"$CXX" "${CF[@]}" -c "$LILU/Library/plugin_start.cpp" -o "$T/plugin_start.o"
K="$OUT/MusicSoftKE.kext/Contents"; mkdir -p "$K/MacOS"
"$CXX" -arch x86_64 -isysroot "$SDK" -mmacosx-version-min=11.0 -Xlinker -kext -nostdlib \
    -Xlinker -undefined -Xlinker dynamic_lookup -o "$K/MacOS/MusicSoftKE" "$T/MusicSoftKE.o" "$T/plugin_start.o"
cp "$HERE/Info.plist" "$K/Info.plist"; plutil -lint "$K/Info.plist"; shasum -a 256 "$K/MacOS/MusicSoftKE"
