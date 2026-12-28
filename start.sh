#!/usr/bin/env bash
# Build the static game and serve it in the foreground for the worker controller.
set -euo pipefail
PROJECT_DIR="${PROJECT_DIR:-$(cd "$(dirname "$0")" && pwd)}"
cd "$PROJECT_DIR"
PORT="${PORT:-3000}"
DIST_DIR="$PROJECT_DIR/dist"
WEB_DIR="${OPENCODE_WEB_DIR:-/home/runner/work/_temp/omgithub-web}"

# This project is dependency-free static HTML, so there are no packages to install.
/usr/bin/time -p test -f public/index.html
/usr/bin/time -p mkdir -p "$DIST_DIR" "$WEB_DIR"
/usr/bin/time -p rm -rf "$DIST_DIR"/*
/usr/bin/time -p cp -r public/. "$DIST_DIR/"
PROJECT_DIR="$PROJECT_DIR" WEB_DIR="$WEB_DIR" /usr/bin/time -p node -e 'const fs=require("node:fs"); const path=require("node:path"); const project=process.env.PROJECT_DIR; const directory=path.resolve(project,"dist"); fs.writeFileSync(path.join(process.env.WEB_DIR,"deployment-output.json"),JSON.stringify({project,directory},null,2)+"\n")'
/usr/bin/time -p test -s "$DIST_DIR/index.html"
/usr/bin/time -p python3 -m http.server "$PORT" --bind 0.0.0.0 --directory "$DIST_DIR"
