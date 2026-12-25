#!/bin/sh
# Turns build/web into the page that gets published: build/page
set -e
cd "$(dirname "$0")/.."
rm -rf build/page && mkdir -p build/page
cp build/web/index.js build/web/index.audio.worklet.js build/web/index.audio.position.worklet.js build/page/
base64 -w 0 build/web/index.pck > build/page/game.txt
split -n 2 -d -a 1 build/web/index.wasm build/page/part
mv build/page/part0 build/page/engine-1.wasm && mv build/page/part1 build/page/engine-2.wasm
sed -e "s/__WASM__/$(wc -c < build/web/index.wasm)/" -e "s/__PCK__/$(wc -c < build/web/index.pck)/" web/index.html > build/page/index.html
