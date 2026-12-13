#!/bin/bash
# Builds hotkey-agent from hotkey-agent.swift and signs it ad hoc. Needs the Xcode command line tools.
set -euo pipefail
cd "$(dirname "$0")"
swiftc -O hotkey-agent.swift -o hotkey-agent
codesign -s - -f -i org.g8hackintosh.hotkey-agent hotkey-agent
shasum -a 256 hotkey-agent
