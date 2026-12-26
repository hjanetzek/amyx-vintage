# PicoFaceMD (the `md` plugin's engine)

The monophonic three-oscillator ladder-filter engine of Michi71's PicoVintageSynthCollection,
`instruments/PicoFaceMD`: only the engine (`include/moog/`, `src/moog/`), not the RP2350 firmware
around it (controller, MIDI front end, bridge, IPC).

- Source: https://github.com/Michi71/PicoVintageSynthCollection, commit
  523cf0d3807b00a039381f55cfd3e8a229b8ca28 (v1.26.1; the engine is identical at 26260b2).
- Licence: GPL-3.0-or-later (`LICENSE`, the collection's; every file has its SPDX line). The
  ladder follows the Krajeski/Huovilainen model of BelaMiniMoogEmulation (public domain).

## Changes

Marked at the line: `MDT:` taken over from upstream MicroDexed-touch's VintageSynthCollection copy
(`VintageSynthCollection/upstream/PicoFaceMD`), `amyx:` made here.

(none yet)
