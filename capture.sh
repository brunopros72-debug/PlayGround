#!/usr/bin/env bash
# Capture desktop and mobile previews using the worker's isolated Playwright browser.
set -euo pipefail
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$PROJECT_DIR"
: "${RUNTIME_DIR:?RUNTIME_DIR must point to the worker runtime}"
: "${CAPTURE_URL:?CAPTURE_URL must be the exact preview URL}"
: "${CAPTURE_DIR:?CAPTURE_DIR must point to the evidence directory}"
/usr/bin/time -p mkdir -p "$CAPTURE_DIR"
# The canvas is the game's rendered surface; default-capture waits for it, fonts,
# and the first rendered frame before writing each screenshot.
export CAPTURE_READY_SELECTOR="${CAPTURE_READY_SELECTOR:-#game}"
export CAPTURE_STRICT=1
/usr/bin/time -p node "$RUNTIME_DIR/scripts/default-capture.mjs"
/usr/bin/time -p test -s "$CAPTURE_DIR/final-desktop.png"
/usr/bin/time -p test -s "$CAPTURE_DIR/final-mobile.png"
