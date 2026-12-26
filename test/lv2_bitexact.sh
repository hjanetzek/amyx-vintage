#!/bin/sh
# lv2_bitexact.sh -- this repo's LV2 bundles vs `amyx-dsp offline -n 32`: bit-identical output for
# several host periods, at 48 and 44.1 kHz (after amyx/host/lv2/test_bitexact.sh). One case per
# plugin; for now only the placeholder vintage_test (notes, a bend, parameter changes on 1024-frame
# boundaries). Each engine adds its own case here (or replaces this one when vintage_test goes).
#   test/lv2_bitexact.sh AMYX_DSP LV2_OFFLINE LV2_DIR WORKDIR   (an AMYX_LV2_BITEXACT_CASES script: ctest
#                                                               lv2_bitexact runs it)
#   test/lv2_bitexact.sh BUILD_DIR                              (by hand, on the top-level build)
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu
if [ $# -ge 4 ]; then
    D=$1 H=$2 L=$3 W=$4
else
    B=$(cd "$1" && pwd)
    D=$B/amyx/dsp-host/amyx-dsp H=$B/amyx/dsp-host/lv2_offline L=$B/lv2 W=$B/lv2_bitexact_vintage
fi
BASE=https://github.com/hjanetzek/amyx-vintage/dsp/
export LV2_PATH="$L${LV2_PATH:+:$LV2_PATH}"
mkdir -p "$W"
cd "$W"
fail=0
check() {
    label=$1
    shift
    if out=$("$H" "$@" 2>&1); then printf '  ok    %s\n' "$label"
    else printf '  FAIL  %s: %s\n' "$label" "$(echo "$out" | tail -1)"; fail=1; fi
}

# vintage_test (PLACEHOLDER: remove with the plugin)
p=vintage_test
for sr in 48000 44100; do
    awk -v sr=$sr 'function t(k) { return k * 1024 / sr - 1e-8 }
        BEGIN { printf "%.10f set 0.attack 20\n%.10f set 0.release 300\n", t(0), t(0);
                printf "0.0503 note 60 100 0.4\n0.1011 note 64 90 0.5\n0.2011 note 67 127 0.3\n";
                printf "%.10f set 0.level -6\n0.4007 midi e0 00 50\n", t(20);
                printf "0.6001 note 72 80 0.6\n%.10f set 0.release 50\n1.2002 midi e0 00 40\n", t(40) }' > ${p}_$sr.txt
    "$H" --gen sil_$sr.wav $sr silence
    "$D" offline -i sil_$sr.wav -o ref_$sr.wav -p $p --rate $sr -n 32 --script ${p}_$sr.txt >/dev/null
    for m in "-n 32" "-n 256" "-n 1024 --max-block 1024" "-n 64 --max-block 64"; do
        check "$p $sr $m" "$BASE$p" --rate $sr --seconds 2.5 -o o.wav --quant 1 $m --script ${p}_$sr.txt --ref ref_$sr.wav
    done
    grep -v ' set ' ${p}_$sr.txt > ${p}n_$sr.txt   # events only: any period
    "$D" offline -i sil_$sr.wav -o refn_$sr.wav -p $p --rate $sr -n 32 --script ${p}n_$sr.txt >/dev/null
    for m in "-n 7" "-n 300 --var"; do
        check "$p $sr $m (events only)" "$BASE$p" --rate $sr --seconds 2.5 -o o.wav --quant 1 $m --script ${p}n_$sr.txt --ref refn_$sr.wav
    done
done
# md: legato notes with glide, the chorus, pitch bend, the mod wheel and cutoff by CC, a program
# change (Shine On: delay + reverb), delay_reverb switched on, a release into silence (is_silent)
p=md
for sr in 48000 44100; do
    awk -v sr=$sr 'function t(k) { return k * 1024 / sr - 1e-8 }
        BEGIN { printf "%.10f set 0.glide_on 1\n%.10f set 0.fx_slot_a 1\n", t(0), t(0);
                printf "0.0503 note 48 100 0.30\n0.3011 note 55 90 0.30\n0.4507 midi e0 00 60\n";
                printf "0.5003 midi b0 01 50\n0.5501 midi b0 4a 20\n0.6007 midi e0 00 40\n";
                printf "0.7001 midi c0 18\n%.10f set 0.delay_reverb 1\n", t(40);
                printf "0.9013 note 60 100 0.25\n1.1003 note 67 80 0.20\n";
                printf "%.10f set 0.cutoff 1.5\n1.6007 note 36 127 0.10\n", t(60) }' > ${p}_$sr.txt
    "$H" --gen sil_$sr.wav $sr silence
    "$D" offline -i sil_$sr.wav -o ref_$sr.wav -p $p --rate $sr -n 32 --script ${p}_$sr.txt >/dev/null
    for m in "-n 32" "-n 256" "-n 1024 --max-block 1024" "-n 64 --max-block 64"; do
        check "$p $sr $m" "$BASE$p" --rate $sr --seconds 2.5 -o o.wav --quant 1 $m --script ${p}_$sr.txt --ref ref_$sr.wav
    done
    grep -v ' set ' ${p}_$sr.txt > ${p}n_$sr.txt   # events only: any period
    "$D" offline -i sil_$sr.wav -o refn_$sr.wav -p $p --rate $sr -n 32 --script ${p}n_$sr.txt >/dev/null
    for m in "-n 7" "-n 300 --var"; do
        check "$p $sr $m (events only)" "$BASE$p" --rate $sr --seconds 2.5 -o o.wav --quant 1 $m --script ${p}n_$sr.txt --ref refn_$sr.wav
    done
done
exit $fail
