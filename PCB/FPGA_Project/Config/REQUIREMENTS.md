# Custom PCB: requirements

Board-level decisions for the thermal + optical camera board. Last updated 2026-11-26.

## 1. FPGA resource use (measured on the Basys3)

Vivado 2024.2, `xc7a35tcpg236-1`, after place and route (2026-11-23).

| Resource | clean_v | Test_v | fusion_v | XC7A35T | XC7S25 |
|---|---|---|---|---|---|
| Slice LUTs | 1,807 | 2,187 | 1,820 | 20,800 | 14,600 |
| of which LUT as memory (SRL) | 15 | 27 | 15 | 9,600 | - |
| Flip-flops | 1,704 | 1,904 | 1,710 | 41,600 | 29,200 |
| Block RAM tiles (36 Kb) | 31 | 37 (36 RAMB36 + 2 RAMB18) | 31 | 50 | 45 |
| DSP48E1 | 5 | 6 | 5 | 90 | 80 |
| MMCM | 1 | 1 | 1 | 5 | 3 |
| BUFG | 4 | 4 | 4 | 32 | 32 |
| Pins used (with Basys3 UI) | 88 | 89 | 88 | 106 | 100 (FTGB196) |
| WNS at 100 MHz | +0.462 ns | +0.545 ns | +0.704 ns | | |
| Power (Vivado estimate) | 0.294 W | 0.304 W | 0.294 W | | |

Test_v has the most features, so it is the reference. Block RAM is what limits the choice of chip; logic use is under 15 % on either part. On an XC7S25, Test_v would use 37 of 45 BRAM (82 %).

### Test_v block RAM by module

| Module | RAMB36 | RAMB18 | Contents | Can it shrink? |
|---|---|---|---|---|
| `optical_frame_ram` | 24 | 0 | 76,800 x 8 | Vivado builds it as 3 x 32K x 1-bit columns. Hand-split into 4K x 9 blocks it would take about 19. |
| `thermal_frame_ram` | 8 | 0 | 9,920 x 16 | 5 is the minimum with 2K x 18 blocks (one power-of-2 region per bank, or `ram_style`/cascade constraints). |
| `uart_dump` | 4 | 0 | 8,192 x 16 copy of the raw frame | Debug only. Remove it or read from `thermal_frame_ram`: saves 4. |
| `optical_sobel` line buffers | 0 | 2 | 2 x 320 x 8 | |
| Total | 36 | 2 (1 tile) | 37 tiles | About 27 possible |

### Raw memory

| Buffer | Size | Bits |
|---|---|---|
| Optical frame (320x240, 6-bit luma + 2-bit edge) | 76,800 x 8 | 614,400 |
| Thermal frames, double buffered (80x62) | 2 x 4,960 x 16 | 158,720 |
| Sobel line buffers | 2 x 320 x 8 | 5,120 |
| Total | | about 778 kbit |

76,800 is not a power of two, so the optical buffer takes more blocks than its bits need. With the 131 kbit UART dump copy, Test_v needs about 910 kbit. A chip with fewer than about 37 RAMB36 (27 after trimming) needs external RAM or a smaller optical buffer.

## 2. FPGA choice

Chosen 2026-11-23: Efinix Trion T20Q144, plus one HyperRAM (section 2b). Reasons: cheap, free tools, no BGA, external memory is fine.

| | |
|---|---|
| Part | T20Q144C3 (C4, I3, I4 have the same pinout) |
| Package | LQFP-144, 0.5 mm pitch, 20x20 mm, 97 I/O. Hand solderable, pins can be inspected and reworked. |
| Resources | 19,728 LE, 1,044 kbit RAM (204 x 5 Kb), multipliers, PLLs |
| Price | about €10.3 at DigiKey (5,421 in stock), about $10.6-10.9 at brokers. Not at Lemona; LCSC lists only the T8Q144. |
| Software | Efinity (free licence after registering). Synthesis, P&R, timing, Interface Designer for I/O and PLL, logic analyser. Verilog carries over. |
| Fit | With the optical frame in external RAM: 60-80 of 204 blocks. Without it, about 190/204 once `uart_dump` is removed. |
| FPGA + RAM cost | about €12-13 (XC7A35T-1FTG256C alone is €43) |
| PCB | 4 layers (solid ground under the QFP, 100 MHz clock). JLC 0.127 mm trace/space is enough. |
| Board notes | VCC 1.2 V, VCCIO 3.3 V. VCC and VCCA first, then VCCIO. Config flash on the config bank at the same voltage (3.3 V). `clk` on a PLLIN pin, `pclk` on a global clock pin. See section 5, the Trion Hardware Design Checklist and AN006. |
| Porting | Trion PLL instead of the `cam_xclk` MMCM, pins in Interface Designer instead of the XDC, drop `ram_style`, add the HyperRAM controller, re-check timing. |

### EU-made alternative: Cologne Chip GateMate A1 (looked at 2026-11-23)

| | |
|---|---|
| Part | CCGM1A1-BGA324 (Cologne Chip, made at GlobalFoundries Dresden) |
| Resources | 20,480 CPE, 1,310 kbit RAM (Test_v fits without external RAM), 162 I/O |
| Price | DigiKey DE €23.18 ex VAT (about €28 with 21 % PVM); LCSC/JLC from about $14 (C5567851) |
| Tools | yosys + nextpnr + openFPGALoader, or Cologne Chip's own P&R |
| Problem 1 | No 3.3 V I/O: VDDIO 1.1-2.7 V recommended, 2.75 V abs max (DS1001). The cameras, RAM and flash would need 2.5 V parts or level shifters (e.g. 74LVC245 at 2.5 V), and the VGA DAC resistors would change. |
| Problem 2 | BGA-324, 0.8 mm pitch |
| Rails | 0.9-1.1 V core, 1.8 or 2.5 V VDD_CLK, 2.5 V VDDIO, plus 3.3 V for peripherals |
| Verdict | Works, but about 2x the price, BGA and level shifters. Only worth it if EU origin is required. (NanoXplore, the other EU maker, only sells space-grade parts.) |

### Earlier choice (Vivado), kept as fallback

| | |
|---|---|
| Fallback | XC7A35T-1FTG256C, €43 at Lemona incl. PVM. Same chip as the Basys3, 1.0 mm BGA, 50 BRAM, no porting, no external RAM. |
| Earlier pick | XC7S25-1CSGA225C (0.8 mm, 45 BRAM): out of stock at Lemona, -2 version €53.75. |
| 1.0 mm options | XC7S25-1FTGB196C: 15x15 mm, 100 I/O, about $37-45. XC7A35T-1FTG256C: 17x17 mm, 170 I/O, about $31 at LCSC (one snapshot) or $43-47 elsewhere, DigiKey lead time 52 weeks. XC7S50-1FTGB196C: 75 BRAM, $36-66, often out of stock. |
| Stock strategy | If going Xilinx, lay out for FTG256: it takes XC7A35T/50T/75T/100T. XC7A50T-1FTG256I was about $19-20 at LCSC (62 pcs). C vs I and -1 vs -2 don't matter here. |
| Others with enough BRAM | XC7A25T-1CSG325C (45 BRAM, 0.8 mm, about $12 LCSC, 3 pcs); XC7S50-1CSGA324C (about $69 DigiKey); XC7A35T-1CSG324C (about $28 LCSC, out of stock) |
| Rejected | XC7S15 / XC7A15T: 10 / 25 BRAM, too few |
| Rejected | Zynq XC7Z010-1CLG225C: $58-67, and the ARM side only makes sense with DDR3 and SD/QSPI boot |
| Considered | XC7A12T-1CPG238I: 20 BRAM, only fits with external RAM. 0.5 mm pitch needs filled via-in-pad on 4 layers. Not cheaper than the XC7S25. |

### Non-BGA options

Every Spartan-7 and Artix-7 is BGA. Spartan-6 had TQFP-144 but needs ISE 14.7 and has too little BRAM.

| Chip (package) | Tool | Logic | RAM | I/O | Price | Fit for Test_v |
|---|---|---|---|---|---|---|
| Efinix Trion T20Q144 (LQFP-144) | Efinity | 19,728 LE | 1,044 kbit | 97 | $13-15 | Tight without external RAM, easy with it. Chosen. |
| Intel Cyclone IV EP4CE22E22 (EQFP-144) | Quartus Lite | 22,320 LE | 594 kbit | 79 | $47-55 | Needs external RAM, expensive |
| Gowin GW2AR-18 (QN88 / LQFP-144) | Gowin EDA | 20,736 LUT | 828 kbit + 64 Mbit SDRAM | | about $50 | Needs an SDRAM controller, expensive |
| Lattice iCE40HX8K (TQ144) | yosys/nextpnr | 7,680 LC | 128 kbit | | cheap | Too little RAM |

### Chinese FPGAs (not chosen)

| Chip | BRAM | Price | Notes |
|---|---|---|---|
| Gowin GW2AR-18 (QN88) | 828 kbit + 64 Mbit SDRAM | about $50 | Only advantage is the QFN package |
| Gowin GW5A-25 | 1,008 kbit | about $45 (uncertain) | 0.5 mm MG121 package |
| Anlogic EG4S20 | 64 x 9 Kb + 16 x 32 Kb + 64 Mbit SDRAM | ? | Tools and docs mostly in Chinese |

No saving at single quantities, plus porting time.

### Suppliers (Lithuania, checked 2026-11-23)

| Supplier | Notes |
|---|---|
| Mouser (mouser.lt) | Authorised, DDP to the EU. XC7A35T-1FTG256C seen in stock (old snapshot), XC7A50T-1FTG256I $61-67. |
| DigiKey | Authorised, DDP to the EU. Main supplier for this board. |
| Farnell / TME | EU stock, check availability |
| LCSC / JLCPCB | Cheapest (XC7A50T-1FTG256I about $19). Check import VAT/duty at checkout. |
| Lemona (lemona.lt, Kaunas) | Prices incl. PVM, 2026-11-23: XC7A35T-1FTG256C €43, XC7A12T-1CPG238C €39.40, XC7A12T-1CPG238I €45.40, XC7A25T-1CPG238C €50.55, XC7S25-2CSGA225C €53.75, XC7S25-1CSGA225I €56.15, XC7A12T-1CSG325C €53.90, XC7A35T-1CSG324C €66.05, XC7A50T-1FTG256I €90.25. Probably sourced from Farnell. |
| Eltechnika (anodas.lt, Vilnius) | Some Xilinx parts |
| ocean-components.lt, components-mart.lt, yic-electronics.lt, xicgd | Not authorised distributors. Don't buy FPGAs there (remarked/recycled parts). |

### Cheaper than the XC7A35T (€43), checked 2026-11-23

| Part | Price | Tool | RAM | I/O, package | Fit |
|---|---|---|---|---|---|
| Efinix T20Q144C3 | DigiKey about €10.3 | Efinity | 1,044 kbit | 97, LQFP-144 | Chosen |
| Lattice LFE5U-25F-6BG256I (ECP5) | Lemona €30.25, Mouser about $24, LCSC $5-6 (low stock) | yosys/nextpnr or Diamond | 1,008 kbit | 197, 0.8 mm BGA | Fits; rails 1.1 / 2.5 / 3.3 V |
| XC7S15-2FTGB196C | Lemona €31.70 | Vivado | 10 BRAM | 100 | Too tight |
| XC7S6-1FTGB196C | Lemona €23.45 | Vivado | 5 BRAM | 100 | No |
| iCE40UP5K-SG48I | Lemona €15.50 | open source | 1 Mbit SPRAM | 39, QFN-48 | Too few I/O |

## 2a. Memory on the board

| Memory | Part | Use |
|---|---|---|
| FPGA RAM | 204 x 5 Kb | Thermal double buffer, Sobel line buffers, HyperRAM FIFOs |
| HyperRAM | 1x Winbond W956A8MBYA5I (64 Mbit, 3.0 V, TFBGA-24 1.0 mm), see 2b | Optical frame buffers, 640x480 RGB565 |
| Config flash | Winbond W25Q32JVSNIM (32 Mbit, 3 V, SOIC-8 150 mil) | Bitstream (SPI Active, address 0), room for a fallback image |

Configuration (Efinix AN006 v6.6; pin list in connections.md section 2):
- Any 3 V SPI NOR flash with 3-byte addressing (up to 128 Mbit) and Fast Read 0Bh works. The FPGA reads with 0Bh (x1), 3Bh (x2) or 6Bh (x4) from address 0.
- Boot mode comes from pull-ups sampled when CRESET_N rises: SS_N = 1 (SPI Active), CBUS[2:0] = 111 (x1), TEST_N = 1, CSI = 1. CBSEL is only for multi-image. 10 k for all of them, as AN006 suggests.
- Start in x1. x4 needs the flash's QE bit set. CDI2/CDI3 are wired so x4 can be tried later by changing the CBUS resistors.
- Flash supply = VCCIO of bank 1A = 3.3 V.
- CRESET_N comes from an APX811-31UG-7 supervisor; the reset button and the programmer go to its MR input.
- Programming: Efinity Programmer with an FT2232H. SPI (channel A) writes the flash, JTAG (channel B) loads the FPGA directly and is used by the Efinity Debugger. AN006 advises against the C232HM-DDHSL-0 cable for JTAG.
- Don't drive FPGA pins before VCCIO is up (e.g. a programmer on an unpowered board). AN006: the FPGA can get stuck in configuration mode.

## 2b. External memory: HyperRAM

Selected 2026-11-26: one 3.0 V HyperRAM, W956A8MBYA5I, replacing the earlier 2x QSPI PSRAM plan. 8-bit DDR bus, 12 FPGA pins, 50 MHz CK to start (100 MHz system clock / 2).

Target: 640x480 RGB565, camera 30 fps, VGA 60 Hz.

| Mode | Needed | At 50 MHz CK (~85 MB/s usable) | At 100 MHz CK (~170 MB/s usable) |
|---|---|---|---|
| 320x240 8-bit (current design) | ~7 MB/s | OK | OK |
| 640x480 8-bit | ~28 MB/s | OK, ~33 % load | OK |
| 640x480 RGB565 | ~55 MB/s | OK, ~65 % load | OK, ~32 % load |

"Usable" assumes ~15 CK overhead per burst and one 640-1280 B line per burst.

Why HyperRAM: DDR on 8 lines gives 2 bytes per clock from one chip. The two-chip PSRAM bus topped out at ~46 MB/s, not enough for RGB565 at 640x480.

Order the A part (3.0 V, 2.7-3.6 V). W956D8MBYA is the 1.8 V version. Suffix 5 = 200 MHz, 6 = 166 MHz, both far above what is used. 3 V alternatives with HyperBus: ISSI IS66WVH8M8DBLL, Infineon S27KL0642 (check the ball map).

BGA exception: TFBGA-24, 1.0 mm pitch, 6x8 mm, 0.40 mm balls. OK with hot air. ENIG finish (HASL is not flat enough), NSMD pads 0.35-0.40 mm, no vias in pads. Inner balls escape on 4 layers with one trace between pads. Joints can't be inspected, so the first bring-up test is a full memory test.

From the datasheet (W956x8MBYA rev A01-003):
- tCSM = 4 µs max CS# low. Refresh only happens between transactions, so longer bursts lose data. That is ~400 B at 50 MHz, ~800 B at 100 MHz. One 640x480 RGB565 line (1,280 B) = 4 bursts at 50 MHz.
- tVCS = 150 µs after power-up before the first access. CS# held high by a 10 k pull-up.
- Clock is single-ended by default (CR1[6] = 1): drive CK, leave CK# open.
- RESET# has a weak internal pull-up. Still wired to the FPGA so a hung chip can be reset.
- RWDS during command/address signals 1x or 2x latency. With fixed latency (CR0[3]) every access is 2x and that phase can be ignored. Use the lowest initial latency allowed for the CK used (CR0[7:4]).
- Read data and RWDS come out edge-aligned. Capture needs a delayed RWDS or a phase-shifted clock.
- Commands and addresses travel on DQ7-0, so DQ order is fixed. Swap FPGA pins, never RAM balls.

The Efinix HyperRAM controller core does not support Trion (UG v4.4: Titanium and Topaz only; Trion support was removed in v3.2). Its normal mode needs the Titanium PLL's dynamic phase shift. So the controller is written in-house.

Other notes:
- Camera (30 fps) and VGA (60 Hz) are not synchronised: one shared bus with an arbiter, separate frame buffer regions, VGA reads first.
- Random access is slow (~15-20 CK each). Access by lines; do rotation/scaling before writing or in BRAM line buffers.
- For fusion, the thermal palette goes over grayscale optical + edges. Colour optical is a separate view mode.

### HyperRAM controller (own Verilog)

- DDIO registers set up in Interface Designer. The RTL only sees `OUT_HI/OUT_LO` and `IN_HI/IN_LO` per pin, so it simulates without vendor primitives.
- Writes run on the 100 MHz system clock: a DDIO step is 5 ns = 90° of a 50 MHz CK, which gives centre-aligned write data.
- Reads: DQ and RWDS captured by DDIO inputs on a second 100 MHz PLL output with a fixed phase. RWDS toggles in the sample stream pick the DQ sample. The phase is found once at bring-up: rebuild with each phase, run the memtest, use the middle of the passing window.
- Fixed latency (CR0[3]), bursts limited by tCSM.
- Bring-up at 25 MHz CK (4 samples per byte, ~43 MB/s, enough for 640x480 8-bit), then 50 MHz.
- valid/ready request interface, so a DDR controller could replace it later. Frame buffer side works as a burst DMA ("write N bytes from this FIFO to address X").
- SDC I/O constraints (`set_input_delay` / `set_output_delay`).

Files (new folder, e.g. `fusion_t20/hyperram/`):
1. `hyperram_phy.v`: DDIO handling, CK generation, read sampler, clock domain crossing (2-stage or small FIFO).
2. `hyperram_ctrl.v`: 150 µs wait, CR0 write, command/address, burst splitting, request interface.
3. `hyperram_memtest.v`: walking 1, address-in-data, random patterns; pass/fail and error count over UART or the Efinity Debugger. Doubles as the BGA solder test.
4. Testbench with a simple HyperRAM model (adjustable delay and DQ/RWDS skew) to sweep the capture phase; later check against the Infineon S27KL0641 model. Simulator: Icarus or Vivado xsim, not decided.

Accepted limits:
- Phase calibrated once at bring-up, not tracked at run time. Drift (a few hundred ps) is small against the ~10 ns byte window at 50 MHz. Re-run the memtest on each new board and when warm.
- Max 50 MHz CK; 100 MHz would need one exactly placed sample per byte.
- Fixed latency costs ~5 % bandwidth; burst splitting keeps efficiency around 90 %.
- Not used: wrapped bursts, sleep modes, differential CK, partial refresh, two chips, full AXI.

### Later: real DDR

This board covers strobe capture, read training (phase sweep), refresh limits, bandwidth budgets, arbitration, BGA and length matching. Not covered: vendor DDR PHY/controller with byte-lane pin rules, banks/rows, SSTL (VREF, VTT, ODT), fly-by routing and write leveling, impedance control (usually 6 layers), HDMI / MIPI CSI-2. Possible next board: small BGA FPGA + DDR3 + HDMI.

### Earlier PSRAM plan (replaced 2026-11-26)

2x ESP-PSRAM64H (SOIC-8, Adafruit 4677 at DigiKey, €1.55) on one 8-bit QSPI bus at 50 MHz, ~46 MB/s. Enough for 640x480 8-bit, not RGB565. Fallback if the BGA fails: it can reuse FPGA pins 109-119.

### Options considered

The current 320x240 design needs about 7 MB/s (2.3 MB/s write at 30 fps, 4.6 MB/s read for VGA).

| Option | Size | Pins | Cost | Difficulty | Notes |
|---|---|---|---|---|---|
| QSPI PSRAM, 1 chip | 4-8 MB | 6 | $2-5 | Easy | ~23 MB/s at 50 MHz |
| QSPI PSRAM, 2 chips | 8-16 MB | 10 | $4-10 | Easy | ~46 MB/s, fallback |
| HyperRAM W956A8MBYA5I | 8 MB | 12 | $3-4 | Medium | ~85 MB/s at 50 MHz, BGA-24. Chosen. |
| Async SRAM IS61WV51216 | 1 MB | ~40 | $4-6 | Easiest | Full-speed random access, but uses the expansion pins. TSOP-II-44. |
| SDR SDRAM W9825G6KH | 32 MB | ~39 | $1-2 | Hard | 120-150 MB/s, refresh, banks. TSOP-54. Overkill. |
| DDR3 | 128 MB+ | ~50 | $3 | Hard | VTT/VREF, length matching, 6 layers. Overkill. |

Porting checklist (T20):
- [ ] Register at efinixinc.com, get the Efinity licence
- [ ] Efinity project with the Test_v sources (no Xilinx IP)
- [ ] Trion PLL for `cam_xclk`: 100 MHz in, 25 MHz XCLK out
- [ ] Pins and I/O standards in Interface Designer
- [ ] Remove `ram_style`, check RAM inference
- [ ] HyperRAM controller, move `optical_frame_ram` into it
- [ ] SDC: 100 MHz `clk`, 25 MHz `pclk` asynchronous
- [ ] Remove or shrink `uart_dump`

## 3. I/O

### Needed on the PCB (50 pins of 97)

| Group | Signals | Pins | Notes |
|---|---|---|---|
| System clock | `clk` | 1 | Oscillator on a PLL reference pin (GPIOL_74_PLLIN0, GPIOL_75_PLLIN1, GPIOR_76/77_PLLIN or GPIOB_CLKP0) |
| Thermal-44 / MI48 | sclk, mosi, miso, cs_n, scl, sda, rst_n, drdy | 8 | SPI 8.33 MHz + I2C with pull-ups |
| OV7670 | xclk, pclk, vsync, href, d[7:0], sioc, siod, reset, pwdn | 16 | pclk on a global clock pin (check which GCLK pins exist on Q144). SCCB pull-ups. On the Basys3 it needed `CLOCK_DEDICATED_ROUTE FALSE`. |
| HyperRAM | ck, cs#, rwds, reset#, dq[7:0] | 12 | Pins 106 and 109-119, chip next to the FPGA (connections.md section 4) |
| VGA | hsync, vsync, R/G/B[3:0] | 14 | Resistor DAC like the Basys3 |
| UART | tx (+ rx) | 1-2 | 921,600 baud frame dump; 3-pin header for an external USB-UART |

The flash uses the configuration pins (SS_N, CCK, CDI0-3 on bank 1A, not counted). They become normal GPIO after configuration. Strap pins: CBUS0-2, TEST_N, CSI.

### Basys3 UI (49 pins): what to keep

| Group | Pins | Plan |
|---|---|---|
| Buttons (C/U/D/L/R) | 5 | Keep, needed for alignment |
| Switches sw[15:0] | 16 | TBD: DIP switch or UART commands |
| LEDs led[15:0] | 16 | TBD: 4-8 LEDs or test points |
| 7-segment | 12 | TBD: probably drop, use UART |

## 4. Clocks

| Clock | Frequency | Source |
|---|---|---|
| System | 100 MHz | Oscillator |
| OV7670 XCLK | 25 MHz | Trion PLL |
| HyperRAM CK | 50 MHz to start | PLL clock through a DDIO output, any GPIO. Read capture on a phase-shifted PLL clock. |
| OV7670 PCLK | 25 MHz (input) | From the camera, asynchronous |
| VGA pixel | 25 MHz | From the system clock |
| MI48 SPI | 8.33 MHz | From the system clock |

## 5. Board level

From the T20 datasheet (Tables 66 and 69, power-up section) and AN006 v6.6.

Power:
- Two rails:
  - 1.2 V (1.15-1.25 V): VCC core and VCCA (PLL supply, each pin through its own ferrite bead + caps).
  - 3.3 V: all VCCIO banks, HyperRAM (VCC and VCCQ), flash, cameras, oscillator.
- Order: VCC and VCCA first, then all VCCIO (any order between banks), then CRESET_N held low for tCRESET_N. The APX811 supervisor watches 3.3 V, the last rail.
- Ramp rate: VCCIO/10 V/ms to 10 V/ms.
- Core inrush is about 35 mA max. Running current: use Efinity's Power Estimator; the FPGA should be well under 0.5 W.

Power supply (decided 2026-11-26):
- Input: USB-C, power only, no PD. 5.1 k from CC1 and from CC2 to GND (one resistor each). This only allows the default USB current (500 mA from a USB 2 port), which is enough.
- Estimated load: 1.2 V at up to 150 mA, 3.3 V at about 350 mA (Thermal-44 current still unknown, 100 mA assumed). About 0.3 A from 5 V with switching regulators.
- Two TI TLV62569PDDCR bucks (SOT-23-6, 2 A, 1.5 MHz) from 5 V. LDOs would burn about 1.2 W, too much for USB and too much heat next to the thermal sensor.
  - U1, 1.2 V: R1/R2 = 100 k / 100 k, EN to 5 V through 10 k.
  - U2, 3.3 V: R1/R2 = 453 k / 100 k, EN on U1's PG (net `PG_+1V2`), so 3.3 V starts only after 1.2 V is above 95 %. It also shuts off if 1.2 V drops below 90 %.
  - `PG_+1V2` needs 100 k to 5 V and 220 k to GND (open-drain PG; keeps the pin under its 5.5 V limit).
  - Both: 2.2 µH shielded inductor (Isat at least 1.5 A), 10 µF in, 10 µF out, 6.8 pF across R1. Soft start about 0.9 ms.
  - V_OUT = 0.6 V x (1 + R1/R2). FB tolerance is ±2 %, so with 1 % resistors 1.2 V lands within ±3 %. Measure it at bring-up.
- Input protection: PTC fuse, 5 V TVS, 22-47 µF electrolytic at the connector. The regulators are rated 6 V max, and plugging in a cable can ring the 5 V line well above that; the electrolytic's ESR damps it.
- Camera headers on a separate +3V3 branch through a ferrite bead + 10 µF.
- Regulators on the opposite board edge from the Thermal-44.
- Bring-up: 0 Ω jumpers between each regulator and its rail. FB must be taken on the regulator side, or an open jumper lets the output run up to 5 V.
- Series resistors (100-220 Ω) on the programming header lines: a programmer plugged in while the board is off would otherwise power 3.3 V through the I/O protection diodes, without 1.2 V.

Configuration: SPI Active x1 from the W25Q32JVSNIM, strap pull-ups, CRESET_N from the APX811 (button and programmer on MR), CDONE pull-up and LED, NSTATUS pull-up and test point. Details in connections.md section 2.

Connectors:
- Programming: one 2x7 shrouded 2.54 mm header with SPI + JTAG (pinout in connections.md). The programmer itself is still open, see section 7.
- UART: 3-pin header (GND, TX, RX).
- Cameras: Thermal-44 and OV7670 headers. Short OV7670 data/pclk traces of similar length.

### Layout and design notes

1. Mount the cameras rigidly on the PCB, side by side, close together, facing the same way. Keyed headers and mounting holes. Keeps the fusion alignment the same between boards; the loose OV7670 caused most of the alignment work.
2. Keep the Thermal-44 away from heat sources: far edge from the regulators and FPGA, cut back the ground copper around it. Board heat shifts the MI48 readings.
3. Store the alignment settings in a 24C02 I2C EEPROM (about €0.10) on the MI48 bus at 0x50 (check the MI48 address doesn't clash).
4. No on-board FTDI chip (out of stock): 2x7 programming header and 3-pin UART header, external modules. See section 7.
5. Oscillator: 25 MHz + PLL might be better than 100 MHz (cheaper, less EMI). Check the PLL input range.
6. Trim the UI: no 7-segment, no 16 switches. Keep 5 buttons, 4-6 LEDs including CDONE and power-good. At least 20 spare GPIOs on a Pmod-style header.
7. Signal integrity:
   - 22-33 Ω series resistors at the source on XCLK, PCLK and HyperRAM CK. Long clock lines to modules ring and can double-clock.
   - SCCB pull-ups on the board; many OV7670 modules have none.
   - 10 k pull-ups on HyperRAM CS# and flash CS.
8. Few distinct passive values (10 k pull-ups, 1 k for LEDs), 0603.
9. Test points: 1.2 V, 3.3 V, 5 V, CDONE, CRESET_N, PCLK, HyperRAM CK.
10. 4 layers with an unbroken ground layer under the QFP.

### BOM sketch

| Part | Qty | Note |
|---|---|---|
| Efinix T20Q144 (C3 or I4) | 1 | about €10 |
| W956A8MBYA5I HyperRAM | 1 | check DigiKey stock |
| W25Q32JVSNIM flash | 1 | under €1 |
| APX811-31UG-7 supervisor | 1 | drives CRESET_N |
| 100 MHz (or 25 MHz) 3.3 V oscillator | 1 | to a PLLIN pin |
| TLV62569PDDCR buck | 2 | 1.2 V and 3.3 V |
| 2.2 µH shielded inductor | 2 | |
| Ferrite beads 0603, ~600 Ω at 100 MHz | 4 | 3 for VCCA, 1 for the camera supply |
| USB-C receptacle, power only | 1 | + 2x 5.1 k |
| PTC fuse, 5 V TVS, 22-47 µF electrolytic | 1 each | input protection |
| 3-pin UART header | 1 | |
| 2x7 shrouded programming header | 1 | |
| Reset button | 1 | to the supervisor MR |
| 24C02 EEPROM | 1 | alignment settings |
| Camera headers, VGA connector + resistor DAC | 3 | |
| Pmod-style header | 1 | spare GPIO |
| Buttons, LEDs, decoupling, pull-ups, series resistors, test points | ~60 | 0603 |

Parts from DigiKey. No Analog Devices / Maxim / Linear parts.

## 6. Open questions

- [x] FPGA: Efinix T20Q144, any standard grade (2026-11-23). Check what an "L4" suffix means before ordering one.
- [x] External memory: one W956A8MBYA5I HyperRAM, own controller (2026-11-26)
- [x] Config flash: W25Q32JVSNIM
- [x] CRESET_N supervisor: APX811-31UG-7
- [x] Power sequencing: 1.2 V before 3.3 V (AN006 v6.6)
- [x] Input power: USB-C, no PD, two TLV62569PDDCR (2026-11-26)
- [x] Assembly: by hand, 0603 passives
- [x] Alignment settings in a 24C02 EEPROM
- [ ] HyperRAM: DigiKey stock
- [ ] Simulator for the controller: Icarus or Vivado xsim
- [ ] REF_RES value and tCRESET_N (T20 datasheet)
- [ ] Bank 4 accepts 3.3 V VCCIO
- [ ] Thermal-44 supply current and voltage
- [ ] 1.2 V current from the Efinity Power Estimator
- [ ] Which UI parts stay (proposal: 5 buttons, 4-6 LEDs, optional 4-way DIP)
- [ ] Programmer (section 7)
- [ ] 25 MHz + PLL or 100 MHz oscillator
- [ ] Global clock pins on Q144 for `pclk`
- [ ] Keep VGA or change to another display (changes pins and BRAM)

## 7. Programmer (open)

Not solved yet, but the board doesn't depend on it: the 2x7 header fits any of the options below.

The Efinity Programmer needs an FTDI chip with MPSSE: FT232H, FT2232H or FT4232H. UART-only chips (FT232R, CH340, CH9102F, CP2102N, MCP2221A) can't program the FPGA. Note FT232R vs FT232H.

| Option | Status (2026-11-26) | Notes |
|---|---|---|
| FT4232HL on the board | Out of stock at DigiKey | Would also give a UART |
| FT2232HL on the board | Out of stock at DigiKey | SPI + JTAG |
| FT2232H-56Q Mini Module | anodas.lt €46.40, DigiKey about €30 | The module AN006 documents. SPI + JTAG + Debugger |
| Adafruit FT232H (2264) | DigiKey, about €15 | SPI flash programming. JTAG/Debugger not confirmed in AN006 |
| Generic FT2232H board | €10-20 | Check it's a real FT2232H |

To do:
- [ ] Buy a module (FT2232H-56Q or FT232H), or find an MPSSE chip for a later revision
- [ ] Cable: 2x7 header, 14-pin IDC ribbon (max 20 cm), adapter board with the module
- [ ] Module on USB power with 3.3 V I/O; don't connect its 3.3 V to the board

UART: any USB-UART module on the 3-pin header. Jumper to 3.3 V (Trion I/O isn't 5 V tolerant), VCC not connected, TX/RX crossed, plug in after the board is powered. Cheap red FT232RL modules often have fake chips; Waveshare or Adafruit modules are safer.
