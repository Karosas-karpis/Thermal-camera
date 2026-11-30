# Thermal Fusion – Recommendations

Target: Basys3 (XC7A35T), design in `fusion_v/`.

## Current resource use (Vivado report)

| Resource | Used | Available | % |
|---|---|---|---|
| LUT | 1,807 | 20,800 | 8.7 |
| FF | 1,704 | 41,600 | 4.1 |
| BRAM (36 Kb) | 31 | 50 | 62.0 |
| DSP | 5 | 90 | 5.6 |
| I/O | 88 | 106 | 83.0 |
| BUFG | 4 | 32 | 12.5 |
| MMCM | 1 | 5 | 20.0 |

BRAM breakdown (estimate from RTL, matches the report): optical frame ~24, thermal frame ~5,
uart_dump ~3, Sobel line buffers 0-1. ~19 BRAM36 (~684 Kb) free.

## Thermal filter (`thermal_filter.v`)

Already implements a recursive filter `y += (x-y)/4` (k=2), a motion threshold (2 K / 5 K via
`motion_wide`), and `seed` bypass. Values are deci-Kelvin (0.1 K/LSB), 16-bit.

Ranked improvements:
1. **Measure first.** Capture ~100 static frames via `uart_dump`, filter bypassed vs. on. If noise
   is fixed-pattern or already low (MI48 has its own temporal filter, `TEMPORAL_STRENGTH=50`),
   further averaging won't help.
2. **Motion-adaptive k per pixel** (best gain): k=4 when |d| small, k=3 medium, k=2 larger,
   bypass above threshold. Strong smoothing on static areas without ghosting.
3. **Widen stored word to 20 bits** (4 fractional bits) - required for k>=3, otherwise |d| < 4 (k=3)
   or < 8 (k=4) rounds to a zero step and the output stalls. Cost ~+1 BRAM36.
4. **Light 3x3 spatial blur** before upscale (switchable) - cuts noise, softens edges. ~1 BRAM18/LUTRAM.
5. **Per-pixel flat-field offset** - only if step 1 shows fixed-pattern noise. ~5 BRAM36.
6. Raising MI48 `TEMPORAL_STRENGTH` is a free test, but stacks with the FPGA filter (128 ghosted badly).

## OV7670 resolution

Sensor max is VGA 640x480, but a frame at 8 bpp is 2.46 Mb > 1.8 Mb total BRAM - not possible.

| Resolution | 8-bit size | Est. BRAM36 | Fits? |
|---|---|---|---|
| 320x240 (now) | 614 Kb | ~24 | yes |
| 352x288 (CIF) | 811 Kb | ~25-30 | yes |
| 400x300 | 960 Kb | ~30 | yes |
| 480x360 | 1,382 Kb | ~42 | too tight |
| 640x480 | 2,458 Kb | ~67 | no |

Gain is small (thermal is only 80x62). Going up also needs: OV7670 window/scaler regs
(`ov7670_reg.v`), `WIDTH`/`PIXELS`/addr width (`ov7670.v`, `optical_sobel.v`,
`optical_frame_ram.v`), read mapping in `fusion_view.v`, and recalibration of
`fusion_cal.v` (OFF_X/OFF_Y/SCALE) - fusion is only semi-aligned now. Not recommended unless needed.

## OV7670 color / format

Currently QVGA RGB565 (COM7=0x14, COM15=0xD0; RGB555 via switch). Only `{Y[7:2], E[1:0]}`
(8 bits/pixel) is stored; chroma is discarded.

Grayscale/YUV422 does **not** save memory (still 8 bpp) but would:
- drop the RGB-to-luma logic in `optical_sobel` (maybe free some DSPs/LUTs),
- give a true 8-bit sensor Y instead of an approximated luma from RGB565,
- simplify capture (take only the Y byte).

Change: COM7 -> YUV (0x10), TSLB bit 3 for byte order, keep Y byte only.

To actually save BRAM: store 6-bit Y and compute edges at display time (~-6 BRAM36), or 4-bit Y
(~12 BRAM36, visibly posterized). Not needed while ~19 BRAM36 are free.

## Frame-rate matching (thermal vs. OV7670)

Today: thermal runs ~12.5 FPS (`FRAME_RATE_DIV = 2` in `top_fusion.v`; MI48 base ~25 FPS; DIV 1
made the MI48 stop releasing frames, so 12.5 is the practical max). The OV7670 free-runs at its
own rate (~30 FPS at QVGA, `CLKRC = 0x80`, no prescaler), so the optical frame is rewritten 2-3x
per thermal frame and the single-buffered `optical_frame_ram` can tear.

Two steps, use both:
1. **Slow the sensor** - set the CLKRC prescaler (`ov7670_reg.v` step 3: `0x11`, bits [5:0] =
   divide-1). /2 -> ~15 FPS, /3 -> ~10 FPS. Side benefits: longer max exposure in low light,
   slower PCLK on the jumper wires (fewer glitches), less BRAM write traffic. The OV7670 has no
   frame-sync input, so this alone can only get close, not lock, and it drifts.
2. **Lock by gating capture** (the actual lock): the `ov7670` module already has an `enable`
   input. Arm it from the thermal side - after each thermal `frame_done`, let exactly one OV
   frame through (enable at the next VSYNC rise, drop it after the last row), then hold. Result:
   one optical frame per thermal frame, no drift, and the optical RAM is static between captures,
   so no tearing while the display reads it. Costs a few FFs plus a CDC (pclk <-> 100 MHz) for the
   arm/done handshake, 2-FF synchronizers are enough.

Expected result: both at ~12.5 FPS, paired frames, the 1-frame latency between them constant.
Remaining mismatch is the up-to-one-OV-frame (~65-100 ms) phase offset; fine for a static or
slow scene, and fusion alignment already assumes that.

## Single config file (recommended)

Yes, easy. Create `fusion_v/src/fusion_config.vh` with `` `define `` / `localparam` values and
`` `include "fusion_config.vh" `` it from the modules. One place for everything you tune:

| Group | Values to move into the file |
|---|---|
| Thermal | `FRAME_RATE_DIV`, `SPI_SCLK_HALF`, `SPI_LEAD_WORDS`, `TEMPORAL_STRENGTH`, filter k range, motion thresholds (2 K / 5 K) |
| OV7670 | `CLKRC` divider, RGB565/555 default, YUV vs RGB, output window (HSTART/HSTOP/VSTART/VSTOP), `WIDTH`/`HEIGHT` |
| Fusion | `OFF_X_INIT`, `OFF_Y_INIT`, `SCALE_INIT`, `THR_INIT`, `HOT_LEVEL`, `OPT_DELAY` |
| Markers | marker on/off, size, colour, show-min |
| Sync | gated-capture on/off |

Notes: Vivado needs the file added with type *Verilog Header* and the folder on the include path
(add it in `scripts/create_project.tcl`); a change then needs a re-synthesis, not a source edit
in six files. Compile-time values only - run-time tweaks (k, thresholds) stay on switches, but
the file can hold their defaults. `OV7670` register values that are *derived* from the config
(e.g. window/resolution) are best computed in the header with expressions so they can't go out
of sync with `WIDTH`/`HEIGHT`.

## Hot-spot marker

Currently `frame_min`/`frame_max` are tracked (`thermal_filter.v`, range 230-800 K) and feed the
palette scaling (`t_max` in `fusion_view`), but the **location** of the max is not kept.

Plan:
1. In `thermal_filter.v`, when `next_w > run_max` also latch `addr_w` into `run_max_addr`
   (13 bits); latch to `max_addr` on `frame_done` next to `frame_max`. Optionally the same for the
   min (cold marker). ~30 FFs, no BRAM.
2. Convert address -> (x, y): `x = addr % 80`, `y = addr / 80` (computed once per frame; a small
   counter or a divide-by-multiply, not timing critical).
3. In `fusion_view.v`, draw a crosshair or small box at the matching display position. Thermal
   views scale 80x62 to 640x480 (8x). Optical+hot views must apply the same offset/scale as
   `fusion_cal` (`OFF_X`, `OFF_Y`, `SCALE`) so the marker lands on the hot object in the optical
   picture. Draw it as a last-stage overwrite on the pixel colour (inverse/white with a dark
   outline so it shows on any palette).
4. Stabilise it: the max of noisy data jumps between pixels frame to frame. Fixes: use the filtered
   value (already the case), require the new max to beat the old position by a hysteresis
   (e.g. > 0.3 K) before moving, or take the peak of a 3x3 mean. Without this the marker flickers.
5. Optional: print the max temperature as numbers (needs a small font ROM, ~1 BRAM18 or LUT ROM,
   and digit logic) or show it on the 7-segment display - the cheapest option on the Basys3.
   `uart_dump` could also send `max_addr` / `frame_max` for logging.

## Status
- **Done (untested on hardware, not synthesized - no Vivado here):** `fusion_v/src/fusion_config.vh`
  holds the frame-rate, SPI, filter, camera, alignment and colour-range constants; modules read
  them via `` `include "fusion_config.vh" ``; `create_project.tcl` adds it as a Verilog Header.
- **Done (same caveat):** both cameras at 12.5 FPS. Thermal = `CFG_FRAME_RATE_DIV 2` (unchanged).
  Optical = CLKRC /2 (~15.6 FPS, `CFG_CAM_CLKRC_DIV`) + `CFG_CAM_FRAME_LOCK 1`, which captures exactly
  one optical frame per accepted thermal frame (`ov7670.v`, request toggle from `top_fusion.v`).
  Set `CFG_CAM_FRAME_LOCK 0` to go back to free-running capture.
- Alternative not used: XCLK 10 MHz with no prescaler gives 12.5 FPS directly, but needs the
  `cam_xclk` clock IP regenerated and 10 MHz is the OV7670's minimum XCLK.
- **Marker: still to do** (section above).

## Suggested order
1. Noise measurement via `uart_dump`.
2. ~~`fusion_config.vh`~~ done.
3. Hot-spot marker (location latch + overlay, with hysteresis).
4. ~~Frame-rate lock~~ done (verify on the board: both LEDs/frames steady, no tearing).
5. Adaptive k + 20-bit words in `thermal_filter.v` / `thermal_frame_ram.v`.
6. (Optional) YUV capture for cleaner luma.
7. (Optional) CIF 352x288 + recalibration.
