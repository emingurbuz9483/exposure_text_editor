#!/bin/bash
# Headless checks over the editor's document and editing logic.
set -euo pipefail
cd "$(dirname "$0")"

mkdir -p build
SOURCES=$(ls src/*.swift | grep -v 'src/main.swift')

# Swift only allows top-level statements in a file called main.swift, so the
# test harness is compiled under that name.
cp tools/SmokeTest.swift build/main.swift

swiftc -swift-version 5 \
  -module-name ExposureTests \
  -target arm64-apple-macos14.0 \
  -o build/smoketest \
  $SOURCES build/main.swift

./build/smoketest
