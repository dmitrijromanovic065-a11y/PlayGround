#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"
PORT="${PORT:-3000}"
OUTPUT_DIR="$PROJECT_DIR/dist"

run() { /usr/bin/time -p "$@"; }

[[ "$PORT" =~ ^[0-9]+$ ]] && (( PORT > 0 && PORT < 65536 )) || { echo "PORT must be between 1 and 65535." >&2; exit 1; }
run mkdir -p "$OUTPUT_DIR"

if [[ -f "$PROJECT_DIR/package.json" ]]; then
  if [[ ! -d "$PROJECT_DIR/node_modules" ]]; then
    if [[ -f "$PROJECT_DIR/package-lock.json" ]]; then
      run npm ci --no-audit --no-fund
    else
      run npm install --no-audit --no-fund
    fi
  fi
  if run node -e 'const p=require(process.argv[1]); process.exit(p.scripts?.build ? 0 : 1)' "$PROJECT_DIR/package.json"; then
    run npm run build
  fi
  if [[ ! -f "$OUTPUT_DIR/index.html" ]]; then
    for candidate in build out; do
      if [[ -f "$PROJECT_DIR/$candidate/index.html" ]]; then
        run cp -a "$PROJECT_DIR/$candidate/." "$OUTPUT_DIR/"
        break
      fi
    done
  fi
fi

if [[ ! -f "$OUTPUT_DIR/index.html" && -f "$PROJECT_DIR/index.html" ]]; then
  run cp "$PROJECT_DIR/index.html" "$OUTPUT_DIR/index.html"
  for asset_dir in assets public static; do
    if [[ -d "$PROJECT_DIR/$asset_dir" && "$PROJECT_DIR/$asset_dir" != "$OUTPUT_DIR" ]]; then
      run cp -a "$PROJECT_DIR/$asset_dir" "$OUTPUT_DIR/"
    fi
  done
fi

# Keep an empty starter repository previewable without inventing app source files.
if [[ ! -f "$OUTPUT_DIR/index.html" ]]; then
  run tee "$OUTPUT_DIR/index.html" >/dev/null <<'HTML'
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="theme-color" content="#101510">
  <title>PlayGround · Preview</title>
  <style>
    *{box-sizing:border-box}body{margin:0;min-height:100vh;display:grid;place-items:center;background:radial-gradient(ellipse at 50% 35%,#263529 0,#151d17 48%,#101510 100%);color:#eff5e9;font:16px/1.5 system-ui,sans-serif;padding:24px}.card{width:min(680px,100%);padding:clamp(28px,7vw,64px);border:1px solid #53634e;border-radius:20px;background:#172119e8;box-shadow:0 24px 80px #0008}.tag{color:#b4d870;font-size:12px;font-weight:800;letter-spacing:.18em;text-transform:uppercase}.mark{font-size:48px;margin:12px 0}.card h1{font-size:clamp(32px,7vw,54px);line-height:1.04;letter-spacing:-.04em;margin:0 0 16px}.card p{color:#c4cdbf;max-width:48ch;margin:0}.status{display:inline-flex;align-items:center;gap:9px;margin-top:30px;padding:9px 13px;border:1px solid #455740;border-radius:999px;color:#cfe89e;font-size:13px}.dot{width:8px;height:8px;border-radius:50%;background:#a7d45f;box-shadow:0 0 12px #a7d45f}
  </style>
</head>
<body><main class="card"><div class="tag">PlayGround · local preview</div><div class="mark" aria-hidden="true">▦</div><h1>Your playground is ready.</h1><p>The static preview server is running. Add the project’s app source and build output to replace this starter screen.</p><div class="status"><span class="dot"></span>Preview online</div></main></body>
</html>
HTML
fi

if [[ ! -f "$OUTPUT_DIR/index.html" ]]; then
  echo "Build did not produce $OUTPUT_DIR/index.html." >&2
  exit 1
fi

if [[ -n "${OPENCODE_WEB_DIR:-}" ]]; then
  run mkdir -p "$OPENCODE_WEB_DIR"
  run node -e 'const fs=require("node:fs");fs.writeFileSync(process.argv[1],JSON.stringify({project:process.argv[2],directory:process.argv[3]}))' \
    "$OPENCODE_WEB_DIR/deployment-output.json" "$PROJECT_DIR" "$OUTPUT_DIR"
fi

# The server intentionally remains in the foreground for the controller's tmux session.
exec /usr/bin/time -p python3 -m http.server "$PORT" --bind 0.0.0.0 --directory "$OUTPUT_DIR"
