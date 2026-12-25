#!/bin/sh
# Turns build/web into the page that gets published: build/page
set -e
cd "$(dirname "$0")/.."
rm -rf build/page && mkdir -p build/page
cp build/web/index.js build/web/index.audio.worklet.js build/web/index.audio.position.worklet.js build/page/
# Each part is cut at a multiple of three bytes, so it is whole base64 by itself.
half=$(( $(wc -c < build/web/index.pck) / 6 * 3 ))
head -c $half build/web/index.pck | base64 -w 0 > build/page/game-1.txt
tail -c +$((half + 1)) build/web/index.pck | base64 -w 0 > build/page/game-2.txt
split -n 2 -d -a 1 build/web/index.wasm build/page/part
mv build/page/part0 build/page/engine-1.wasm && mv build/page/part1 build/page/engine-2.wasm
sed -e "s/__WASM__/$(wc -c < build/web/index.wasm)/" -e "s/__PCK__/$(wc -c < build/web/index.pck)/" web/index.html > build/page/index.html
