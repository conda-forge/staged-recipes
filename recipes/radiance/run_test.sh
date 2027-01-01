#!/bin/bash
set -euxo pipefail

version="$1"

rtrace -version | grep -F "RADIANCE ${version} "
rtrace -version | grep -F "(${version})"

# RAYPATH must default to the installed auxiliary files
unset RAYPATH || true

work="$(mktemp -d)"
cd "$work"

# a CIE clear sky (uses skybright.cal from the library) over a ground plane and a box
gensky 3 21 12 +s -a 46 -o -11 -m -15 > sky.rad
cat >> sky.rad <<'EOF'
skyfunc glow skyglow
0
0
4 0.9 0.9 1.0 0

skyglow source sky
0
0
4 0 0 1 180

void plastic grey
0
0
5 0.5 0.5 0.5 0 0

grey polygon floor
0
0
12 -10 -10 0  10 -10 0  10 10 0  -10 10 0
EOF
genbox grey box 1 1 1 >> sky.rad
oconv sky.rad > scene.oct

# irradiance on the floor away from the box must be positive
irr=$(echo "5 5 0.01 0 0 1" | rtrace -h -I -ab 1 -ad 256 -as 0 -aa 0 scene.oct | rcalc -e '$1=179*($1*.265+$2*.670+$3*.065)')
awk -v v="$irr" 'BEGIN { exit !(v > 1000) }'

# small rendering, then image tools (C, Perl and csh)
rpict -x 32 -y 32 -ab 0 -vp 5 -6 3 -vd -0.5 1 -0.5 -vh 50 -vv 50 scene.oct > img.hdr
getinfo -d < img.hdr | tr -s ' \t' ' ' | grep -F -- "-Y 32 +X 32"
test "$(pvalue -h -H -b -o img.hdr | wc -l)" -eq 1024
falsecolor -i img.hdr > fc.hdr
getinfo -d < fc.hdr
pgblur -r 4 img.hdr > blur.hdr
getinfo -d < blur.hdr | tr -s ' \t' ' ' | grep -F -- "-Y 32 +X 32"
ra_tiff img.hdr img.tif
test -s img.tif

cd /
rm -rf "$work"
