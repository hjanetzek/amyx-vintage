#!/bin/sh
# check_registry.sh -- every plugin of plugins/plugins.list is in a firmware build's slot registry.
#   test/check_registry.sh BUILD_FW_DIR     (e.g. build/fw: reads amyx_dsp_gen/amyx_dsp_registry.c)
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu
R=$1/amyx_dsp_gen/amyx_dsp_registry.c
here=$(cd "$(dirname "$0")" && pwd)
fail=0
for p in $(sed -e 's/#.*//' -e 's/[[:space:]].*//' "$here/../plugins/plugins.list" | grep -v '^$'); do
    if grep -q "amyx_dsp_plugin_$p\b" "$R"; then echo "  ok    $p"; else echo "  FAIL  $p: not in $R"; fail=1; fi
done
exit $fail
