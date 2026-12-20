#!/usr/bin/env bash
#
# Builds the WireGuard Go backend (libwg-go.a) for iOS arm64 from the pinned
# wireguard-apple checkout and installs it into Vendor/WireGuardGo/, where the
# Xcode project expects it (`LIBRARY_SEARCH_PATHS`).
#
# Requires: Xcode command line tools (xcrun, clang, lipo, rsync, patch), Go 1.27.x, git.
# Must run on macOS.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_URL="https://github.com/WireGuard/wireguard-apple.git"
# Same revision as the vendored WireGuardKit sources in Vendor/WireGuardKit.
REVISION="2fec12a6e1f6e3460b6ee483aa00ad29cddadab1"
SRC_DIR="$ROOT/Vendor/wireguard-apple-src"
OUT_DIR="$ROOT/Vendor/WireGuardGo"
TMP_DIR="$ROOT/build/wireguard-go"
IOS_MIN="17.0"

if [ ! -d "$SRC_DIR/.git" ]; then
  mkdir -p "$SRC_DIR"
  git -C "$SRC_DIR" init -q
  git -C "$SRC_DIR" remote add origin "$REPO_URL"
fi
git -C "$SRC_DIR" fetch --depth 1 origin "$REVISION"
git -C "$SRC_DIR" checkout --detach -q FETCH_HEAD

SDKROOT="$(xcrun --sdk iphoneos --show-sdk-path)"
mkdir -p "$OUT_DIR" "$TMP_DIR"

echo "==> Building libwg-go.a with the upstream Makefile (Go $(go version))"
set +e
make -C "$SRC_DIR/Sources/WireGuardKitGo" \
  PLATFORM_NAME=iphoneos \
  ARCHS=arm64 \
  IPHONEOS_DEPLOYMENT_TARGET="$IOS_MIN" \
  DEPLOYMENT_TARGET_CLANG_FLAG_NAME=mios-version-min \
  DEPLOYMENT_TARGET_CLANG_ENV_NAME=IPHONEOS_DEPLOYMENT_TARGET \
  SDKROOT="$SDKROOT" \
  DESTDIR="$OUT_DIR" \
  CONFIGURATION_BUILD_DIR="$OUT_DIR" \
  CONFIGURATION_TEMP_DIR="$TMP_DIR" \
  build
MAKE_STATUS=$?
set -e

if [ "$MAKE_STATUS" -ne 0 ] || [ ! -f "$OUT_DIR/libwg-go.a" ]; then
  # The upstream Makefile patches GOROOT (boottime-over-monotonic runtime diff).
  # With Go 1.27.x the arm64 hunks still match, but the amd64 assembly hunk no
  # longer applies, which makes `patch` exit non-zero. Fall back to a plain
  # c-archive build without the runtime patch; the WireGuard device itself is
  # unaffected, only the monotonic clock source stays Go's default.
  echo "==> Makefile build failed (status $MAKE_STATUS); falling back to a direct go build" >&2
  rm -f "$OUT_DIR/libwg-go.a" "$OUT_DIR/libwg-go.h"
  (
    cd "$SRC_DIR/Sources/WireGuardKitGo"
    CGO_ENABLED=1 \
    GOOS=ios \
    GOARCH=arm64 \
    GOFLAGS="-mod=mod" \
    CC="$(xcrun --sdk iphoneos --find clang)" \
    CGO_CFLAGS="-isysroot $SDKROOT -arch arm64 -miphoneos-version-min=$IOS_MIN" \
    CGO_LDFLAGS="-isysroot $SDKROOT -arch arm64 -miphoneos-version-min=$IOS_MIN" \
    go build -ldflags="-w" -trimpath -o "$OUT_DIR/libwg-go.a" -buildmode=c-archive
  )
  rm -f "$OUT_DIR/libwg-go.h"
fi

test -f "$OUT_DIR/libwg-go.a"
rm -f "$OUT_DIR/libwg-go.h"
ls -lh "$OUT_DIR/libwg-go.a"
lipo -info "$OUT_DIR/libwg-go.a"
echo "==> WireGuard Go backend is ready"
