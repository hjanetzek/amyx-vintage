# amyx-vintage

The engines of Michi71's PicoVintageSynthCollection (Minimoog Model D, Solina, Mellotron, Prophet
VS, later JV-880, M1, D-50, CM-32L) as out-of-tree [amyx](https://github.com/hjanetzek/amyx) DSP
plugins. One source per engine builds as an LV2 plugin (Linux hosts, zynthian), in the Linux
harness `amyx-dsp`, into MicroDexed-touch through its amyx adapter, and, where an engine fits, into
the amyx board firmware (ESP32-S3; a nice-to-have target, not a constraint).

**Status: skeleton.** No engine is ported yet; `vintage_test` is a placeholder sine instrument that
keeps the pipeline (CMake, LV2 bundles, TTL checks, firmware registry, CI) exercised until the first
engine lands. Nothing here is stable yet: plugin ids, parameters and LV2 ports may change.

**Licence:** GPL-3.0-or-later (LICENSE, NOTICE). The engines are GPL-3; amyx itself is MIT.

## Engines

| id | engine | source | ROM data | amyx needs | board | status |
|---|---|---|---|---|---|---|
| `md` | Minimoog Model D | Michi71 (PicoFaceMD) | none | - | probably (33 % est.) | **ported**: 62 params, 25 presets, own FX (delay/reverb switch, off) |
| SM | Solina String Ensemble | Michi71 | none | - | key limit | planned |
| MT | Mellotron | Michi71 | none (tapes built in, CC BY 4.0) | - | a few tapes | planned |
| VS | Prophet VS | Michi71 | optional: the user's .syx banks | v10 for .syx | maybe, few voices | planned |
| JV | Roland JV-880 | VSC's copy | user ROMs | v10, resampler | no | planned |
| M1 | Korg M1 | Michi71 (VSC's FX removal) | user ROMs + ALL DATA .syx | v10, resampler | no | planned |
| D5 | Roland D-50 | VSC's copy | user ROMs | v10, resampler | no | planned |
| CM | Roland CM-32L | VSC's mt32emu | user ROMs | v10, resampler | no | planned |

"v10" is amyx's planned API v10 (host file services, shared read-only data, status text), being
written now.

## Layout

```
amyx/                  git submodule: https://github.com/hjanetzek/amyx (main, pinned)
plugins/               AMYX_EXTRA_PLUGIN_DIRS (see plugins/README.md: the per-engine layout)
  plugins.list         the plugin ids, in order
  plugins.cmake        LV2 URI base https://github.com/hjanetzek/amyx-vintage/dsp/, prefix "AMYX", licence
  vintage_test/        PLACEHOLDER sine instrument (delete once MD lands)
third_party/           the upstream engine copies, one dir per engine (changes marked MDT: / amyx:)
test/check_ttl.sh      every listed plugin's LV2 bundle has our URI, name prefix, licence (ctest vintage_ttl)
test/lv2_bitexact.sh   LV2 bundles vs amyx-dsp, bit-exact (a case of amyx's ctest lv2_bitexact)
test/check_registry.sh every listed plugin is in a firmware build's slot registry
scripts/build_firmware.sh, scripts/esp_lint.sh   the board firmware / esp-lint in espressif/idf:v5.4.1
```

## Build and test

Host harness, LV2 bundles and tests (Debian/Ubuntu: `cmake ninja-build pkg-config g++ libasound2-dev
librtaudio-dev librtmidi-dev lv2-dev liblilv-dev libsndfile1-dev python3`):

```
git submodule update --init
amyx/dsp/mi/fetch.sh               # optional: amyx's MI plugins (their lv2_bitexact cases), as CI does
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release && cmake --build build
ctest --test-dir build             # amyx's tests over our plugins, TTL checks, LV2 bit-exactness
build/amyx/dsp-host/amyx-dsp check vintage_test --calib amyx/host/dsp-host/calib/esp32s3_32x4.txt
ls build/lv2/vintage_test.lv2      # LV2_PATH=$PWD/build/lv2 jalv https://github.com/hjanetzek/amyx-vintage/dsp/vintage_test
```

LV2 bundles only (no rtaudio/rtmidi/lilv needed): `cmake -B build-lv2 -DAMYX_LV2_ONLY=ON && cmake
--build build-lv2` (bundles in `build-lv2/lv2/`; `cmake --install` puts them in `lib/lv2`).

The board firmware with these plugins (via amyx's firmware build):

```
scripts/build_firmware.sh          # docker, espressif/idf:v5.4.1 -> build/fw/amyx.bin
scripts/esp_lint.sh                # amyx's esp-lint over plugins/
# or in an ESP-IDF 5.4 shell:
cd amyx/firmware && idf.py -B ../../build/fw -DSDKCONFIG=../../build/fw/sdkconfig \
    -DAMYX_EXTRA_PLUGIN_DIRS=$PWD/../../plugins build
```

Without the top-level CMake: `cmake -S amyx/host -B build -DAMYX_EXTRA_PLUGIN_DIRS=$PWD/plugins
-DAMYX_LV2_BITEXACT_CASES=$PWD/test/lv2_bitexact.sh`. MicroDexed-touch vendors this repository with
its `port/tools/amyx-import.sh`, as it does amyx-bazzline.

## ROM data (planned)

No ROMs are shipped, here or in any build (NOTICE). The ROM engines will read the user's own dumps
at run time through amyx's host file API (API v10, planned). On Linux / LV2 the files go in

```
${AMYX_DATA_DIR:-${XDG_DATA_HOME:-~/.local/share}/amyx}/<ENGINE>/
```

with `<ENGINE>` the engine's directory name (e.g. `JV880/`, `M1/`, `D50/`, `CM32L/`, `PROPHETVS/`
for .syx banks; the final names come with each engine). `AMYX_DATA_DIR` overrides the base
directory. MicroDexed-touch maps the same API onto its SD card. Files are recognised by content or
checksum where possible, not by name. A plugin whose ROMs are missing still loads, stays silent and
says what is missing in its status text.

## Adding an engine

See plugins/README.md: a `plugins/<id>/` adapter with `<id>.cmake`, the upstream copy in
`third_party/<engine>/`, a line in `plugins/plugins.list`, a case in `test/lv2_bitexact.sh`, a row
update above.
