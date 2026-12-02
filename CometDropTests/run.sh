#!/bin/sh
# Compiles the Comet Secret Drop's Foundation-only files with the tests and runs them on this Mac.
set -e
cd "$(dirname "$0")/.."
OUT="${TMPDIR:-/tmp}/cometdrop-tests"
xcrun swiftc -swift-version 5 \
  MyApp/CometDropConfig.swift MyApp/CometDropSchedule.swift MyApp/CometDropService.swift MyApp/CometDropAnalytics.swift \
  CometDropTests/main.swift -o "$OUT"
"$OUT"
