#!/bin/bash
# Drives a Release build and samples swift-frontend if it hangs.
# Prints a line from the LICM stack frame if the bug is present.
set -u

cd "$(dirname "$0")"
rm -rf .build
rm -rf ~/Library/Developer/Xcode/DerivedData/swift-licm-hang-issue-*

echo "==> starting Release build for iOS (will hang on Xcode 26.4)"
xcodebuild \
    -scheme swift-licm-hang-issue \
    -configuration Release \
    -destination 'generic/platform=iOS' \
    -sdk iphoneos \
    build >/tmp/licm-build.log 2>&1 &
BUILD_PID=$!

echo "==> waiting 60s for LICM pass to enter its infinite loop"
sleep 60

FRONTEND_PID=$(pgrep -f 'swift-frontend.*Repro.swift' | head -1 || true)
if [[ -z "${FRONTEND_PID}" ]]; then
    echo "==> no swift-frontend running — build may have finished"
    wait $BUILD_PID
    exit $?
fi

echo "==> sampling swift-frontend PID ${FRONTEND_PID}"
sample "${FRONTEND_PID}" 3 2>&1 | grep -E 'LoopInvariant|loopInvariant' | head -5 || true

echo "==> killing hung processes"
kill -9 "${FRONTEND_PID}" 2>/dev/null || true
kill -9 "${BUILD_PID}" 2>/dev/null || true
pkill -9 xcodebuild 2>/dev/null || true

echo "==> done"
