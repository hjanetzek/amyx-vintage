#!/bin/sh
# check_ttl.sh -- every plugin of plugins/plugins.list has an LV2 bundle with this repository's
# identity (plugins/plugins.cmake): URI <base><id>, doap:name "AMYX ...", the licence URI, the
# maintainer. amyx's lv2_bitexact checks the TTLs' content (presets, defaults); this checks ours.
#   test/check_ttl.sh LV2_DIR      (ctest vintage_ttl)
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu
L=$1
here=$(cd "$(dirname "$0")" && pwd)
BASE=https://github.com/hjanetzek/amyx-vintage/dsp/
LIC=https://github.com/hjanetzek/amyx-vintage/blob/main/LICENSE
fail=0
ids=$(sed -e 's/#.*//' -e 's/[[:space:]].*//' "$here/../plugins/plugins.list" | grep -v '^$')
[ -n "$ids" ] || { echo "  FAIL  no plugins in plugins.list"; exit 1; }
for p in $ids; do
    b=$L/$p.lv2
    bad=""
    [ -f "$b/manifest.ttl" ] && [ -f "$b/$p.so" ] && [ -f "$b/$p.ttl" ] || { echo "  FAIL  $p: no bundle in $b"; fail=1; continue; }
    grep -q "<$BASE$p>" "$b/manifest.ttl" || bad="$bad uri"
    grep -q "<$BASE$p>" "$b/$p.ttl" || bad="$bad uri(ttl)"
    grep -q 'doap:name "AMYX ' "$b/$p.ttl" || bad="$bad name-prefix"
    grep -q "doap:license <$LIC>" "$b/$p.ttl" || bad="$bad license"
    grep -q 'foaf:name "amyx-vintage"' "$b/$p.ttl" || bad="$bad maintainer"
    if [ -n "$bad" ]; then echo "  FAIL  $p:$bad"; fail=1
    else echo "  ok    $p ($(sed -n 's/.*doap:name "\([^"]*\)".*/\1/p' "$b/$p.ttl" | head -1))"; fi
done
exit $fail
