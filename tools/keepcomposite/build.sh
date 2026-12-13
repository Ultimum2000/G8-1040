#!/bin/bash
# Builds keepcomposite from keepcomposite.swift and signs it ad hoc. Needs the Xcode command line tools.
set -euo pipefail
cd "$(dirname "$0")"
swiftc -O keepcomposite.swift -o keepcomposite
codesign -s - -f -i org.g8hackintosh.keepcomposite keepcomposite
shasum -a 256 keepcomposite
