#!/bin/sh
# Builds the browser version into build/web and gzips the engine: tools/web/package.sh
set -e
cd "$(dirname "$0")/../.."
mkdir -p build/web; touch build/.gdignore; rm -f build/web/*
godot --headless --path . --import >/dev/null 2>&1 || true
godot --headless --path . --export-release Web build/web/index.html
gzip -9 -c build/web/index.wasm > build/web/index.wasm.bin
rm build/web/index.wasm build/web/index.png build/web/index.apple-touch-icon.png
