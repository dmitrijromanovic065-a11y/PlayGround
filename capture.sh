#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"
run() { /usr/bin/time -p "$@"; }

: "${CAPTURE_URL:?Set CAPTURE_URL to the exact preview URL.}"
: "${CAPTURE_DIR:?Set CAPTURE_DIR outside the project for screenshot evidence.}"
: "${RUNTIME_DIR:?RUNTIME_DIR must point to the OMGithub runtime scripts.}"
CAPTURE_ABS="$(run realpath -m "$CAPTURE_DIR")"
case "$CAPTURE_ABS/" in
  "$PROJECT_DIR/"*) echo "CAPTURE_DIR must be outside the project source tree." >&2; exit 1 ;;
esac
[[ -f "$RUNTIME_DIR/scripts/default-capture.mjs" ]] || { echo "Missing runtime browser capture helper." >&2; exit 1; }
run mkdir -p "$CAPTURE_ABS"
run bash -n "$PROJECT_DIR/capture.sh"
export CAPTURE_DIR="$CAPTURE_ABS"
export CAPTURE_STRICT=1
run node "$RUNTIME_DIR/scripts/default-capture.mjs"
