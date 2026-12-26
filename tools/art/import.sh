#!/bin/sh
# Sets the import options that the sheets need. Run after build.py.
cd "$(dirname "$0")/../.."; godot --headless --import >/dev/null 2>&1
for f in $(find assets/art -name '*.import'); do
 sed -i 's/detect_3d\/compress_to=1/detect_3d\/compress_to=0/' $f
 case $f in */map_*|*/plots_*|*/campaign_*|*/low_countries_*|*/bohemia_*map*|*/bohemia_land*) ;; *) sed -i 's/mipmaps\/generate=false/mipmaps\/generate=true/' $f;; esac
 case $f in */map_*|*/plots_*|*/lines_*|*/*_land*) sed -i 's/fix_alpha_border=true/fix_alpha_border=false/' $f;; esac
done
sed -i "s/compress\/mode=0/compress\/mode=1/; s/compress\/lossy_quality=.*/compress\/lossy_quality=0.82/" $(ls assets/art/*.import | grep -v -E '/((map|plots|lines)_|[a-z_]*_land)')
godot --headless --import 2>&1 | grep -E -A3 'ERROR|SCRIPT' | head -40
