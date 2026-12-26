# plugins/ (AMYX_EXTRA_PLUGIN_DIRS)

This directory is amyx's out-of-tree plugin dir: the top-level `CMakeLists.txt`, the firmware build
and esp-lint all point `AMYX_EXTRA_PLUGIN_DIRS` here. The rules are amyx's
(`amyx/dsp/extra_plugins.cmake`, amyx README "Out-of-tree plugins"); this file is how amyx-vintage
uses them.

## Per engine

Each engine is two parts: the amyx adapter here, and an upstream copy of the engine in
`third_party/`.

```
plugins/
  plugins.list               the plugin ids, in registry order (add a line per engine)
  plugins.cmake              LV2 URI base, maintainer, name prefix "AMYX", licence URI (all plugins)
  fp_modes.txt               optional: "<id> strict|contract|fast" (default contract)
  profiles/esp32s3_48000_32x4.txt   optional: board cost lines (amyx-dsp profile <id> --write)
  <id>/                      directory name = plugin id = descriptor `amyx_dsp_plugin_<id>`
    <id>.c                   the adapter: descriptor, params (+ param_info), notes, presets, process
    *.c *.cpp *.cc           every source here is compiled (with <id>/ and amyx/dsp/ on the include path)
    <id>.cmake               pulls in the engine: AMYX_PLUGIN_SOURCES, _INCLUDE_DIRS, _DEFINITIONS,
                             _COMPILE_OPTIONS (relative paths: to plugins/<id>/)
  _common/                   optional shared adapter code (not in plugins.list: not a plugin)
third_party/<engine>/        the upstream engine (e.g. PicoFaceMD from Michi71's
                             PicoVintageSynthCollection), as copied, with its LICENSE/README
```

A typical `<id>.cmake` (file names illustrative):

```cmake
set(_e ../../third_party/PicoFaceMD)
list(APPEND AMYX_PLUGIN_SOURCES ${_e}/src/moog.cpp ${_e}/src/moog_voice.cpp)
list(APPEND AMYX_PLUGIN_INCLUDE_DIRS ${_e}/src)
list(APPEND AMYX_PLUGIN_DEFINITIONS MOOG_HOST_BUILD=1)
list(APPEND AMYX_PLUGIN_COMPILE_OPTIONS $<$<COMPILE_LANGUAGE:CXX>:-std=gnu++17> $<$<COMPILE_LANGUAGE:CXX>:-w>)
# AMYX_TARGET is host or esp32s3: e.g. if(AMYX_TARGET STREQUAL "esp32s3") ... endif()
```

The adapter's own C files get amyx's strict host flags (`-std=c99 -Wall -Wextra -Wdouble-promotion
-Wfloat-conversion -Werror`); options from `<id>.cmake` come after them, so an engine's C++ can
relax its warnings without touching the adapter's.

## Changes to the upstream copy

`third_party/<engine>/` stays as close to upstream as possible, so updates diff cleanly. Every change
is marked at the line with a comment naming where it comes from:

- `MDT:` the change made for MicroDexed-touch / VSC (the plan's section 1: `activeVoices()`, the
  delay/reverb removal, voice limits, ...), carried over unchanged;
- `amyx:` a change made here (statics moved into the instance, the sample rate from `init()`, no
  allocation in `process()`, the ROM loader on amyx's host file API, ...).

Each `third_party/<engine>/README.md` names the upstream repository and commit, and lists the
marked changes.

## Rules that matter for the engines

- One image on the board and in MDT: no writable statics (state lives in `mem` / `fast_mem`), engine
  symbols namespaced or prefixed, no two engines defining one global.
- `process()` runs at the host's rate and any block size (up to `max_block`): fixed-block engines need
  a FIFO (and `latency`), 32 / 31.25 kHz engines a resampler.
- ROM data is never committed. ROM engines read the user's files through amyx's host file API (API
  v10, planned) and report a missing ROM instead of failing (see the top-level README).
- No backward compatibility is promised yet: parameter lists, ids and LV2 ports may change.

## The placeholder

`vintage_test/` is a trivial sine instrument that exists only to exercise the pipeline (LV2 bundle,
TTL checks, firmware registry, CI) before the first engine. Delete it, its `plugins.list` line,
`test/lv2_bitexact.sh` (or turn it into the first engine's case) and the `vintage_test` greps in
`.github/workflows/ci.yml` and `scripts/build_firmware.sh` once MD lands.
