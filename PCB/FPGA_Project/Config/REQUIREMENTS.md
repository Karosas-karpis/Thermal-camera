# Custom PCB: requirements

Board-level decisions for the thermal + optical camera board. Last updated 2026-11-30.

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

Test_v has the most features, so it is the reference.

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

76,800 is not a power of two, so the optical buffer takes more blocks than its bits need. With the 131 kbit UART dump copy, Test_v needs about 910 kbit.

### Fit on the LFE5U-25F

The ECP5 block RAM (EBR) is 18 kbit per block: 16K x 1, 8K x 2, 4K x 4, 2K x 9, 1K x 18 or 512 x 36.

| Item | Test_v need | LFE5U-25F has |
|---|---|---|
| Optical frame | 38 EBR (40 if yosys builds 16K x 1 columns) | |
| Thermal double buffer | 10 EBR, written as two 4,960-deep arrays (5 x 1K x 18 each) | |
| Sobel line buffers | 1 EBR, or 0 in LUT RAM | |
| `uart_dump` | 8 EBR: remove, read from `thermal_frame_ram` instead | |
| **EBR total** | **49-51** | **56** (1,008 kbit) |
| LUT RAM | Sobel lines (5 kbit), small FIFOs | 194 kbit |
| Logic | about 3,000-3,700 LUT4 (2,187 LUT6 x 1.3-1.7) + HyperRAM controller | 24,288 LUT4 |
| Multipliers | 6 | 28 (18 x 18) |
| PLL | 1 (100 MHz system, 25 MHz XCLK, HyperRAM clocks from one EHXPLLL with 4 outputs) | 2 |
| I/O | about 70 (section 3) | 98 |

So the first board can run Test_v without the HyperRAM. Things to do for it:
- Write `thermal_frame_ram` as two separate arrays; one 9,920-deep array may be rounded up badly.
- Register the optical RAM output, and again after the block mux (2-cycle read). 38-40 blocks spread over the chip feed one 8-bit output, and Test_v only has +0.545 ns slack on the Artix-7.
- Check the yosys utilization report after the first build.

## 2. FPGA choice

Chosen 2026-11-30: **Lattice ECP5 LFE5U-25F-6TG144C**, plus one HyperRAM (section 2b). Replaces the Efinix T20Q144 (chosen 2026-11-23, see below).

Reasons:
- Test_v fits in the on-chip RAM, so the board can be brought up from block RAM first and the HyperRAM added as a separate step.
- HyperRAM-friendly I/O: DDR registers (`ODDRX1F`/`IDDRX1F`, plus 2:1 `ODDRX2F`/`IDDRX2F` on the left and right banks), a per-pin input delay (`DELAYF`, 128 steps of about 25 ps) that the design can change at run time, and PLLs with phase control. Read timing can be trained on the board at every power-up, and a 100 MHz HyperRAM clock is realistic.
- Open-source HyperRAM cores exist to compare against (LiteX `hyperbus.py`, section 2b).
- Open-source tools that support the ECP5 fully (Project Trellis); Lattice Diamond is free for LFE5U as a second opinion.
- TQFP-144, hand solderable.

| | |
|---|---|
| Part | LFE5U-25F-6TG144C (C = 0-85 °C, -6 = slowest speed grade, enough here) |
| Package | TQFP-144, 20 x 20 mm, 0.5 mm pitch, 98 I/O. Pin map: Lattice FPGA-SC-02033 (ECP5U-25 pinout), TQFP144 column. |
| Resources | 24k LUT4, 56 x 18 kbit EBR (1,008 kbit), 194 kbit LUT RAM, 28 multipliers 18 x 18, 2 PLL, 2 DLL. No transceivers (LFE5U). |
| Price, stock (2026-11-30) | Mouser about $18-24, 35-188 in stock. DigiKey: non-stock, 300 minimum, $16.39. LCSC lists it (C19979187). **Exception to the DigiKey rule.** |
| Fallback | LFE5U-12F-6TG144C: same silicon and package, DigiKey €13.87 (79 in stock). Only 32 EBR (576 kbit): the optical frame doesn't fit, so the HyperRAM is needed from day one. Check its pinout matches before relying on it. |
| Tools | yosys + nextpnr-ecp5 + ecppack + openFPGALoader (YosysHQ OSS CAD Suite, Windows build, includes Icarus and Verilator). Diamond for I/O timing checks and the Reveal logic analyser. |
| PCB | 4 layers, solid ground under the TQFP and the HyperRAM bus. JLC 0.127 mm trace/space is enough. |
| Board notes | VCC 1.1 V, VCCAUX 2.5 V, all VCCIO 3.3 V. VCCIO must come up before or together with VCC and VCCAUX. Section 5 and Lattice FPGA-TN-02038 (ECP5 hardware checklist). |
| Porting | ECP5 PLL instead of the `cam_xclk` clock wizard, LPF instead of XDC, split thermal buffer, remove `uart_dump`. Checklist in 2c. |

### yosys/nextpnr limits (and workarounds)

| Missing compared with Vivado | Effect | Workaround |
|---|---|---|
| Full SDC | Clocks are set with `FREQUENCY` in the LPF or `--freq`. No `set_input_delay`/`set_output_delay`: HyperRAM pin timing is not checked. | Run-time read training (2b). Optional check of the same Verilog in Diamond. |
| False path / multicycle | `pclk`-to-`clk` paths are reported but can't be excluded | Keep the synchronisers; ignore those paths |
| ILA | No built-in logic analyser | LiteScope, UART dump, Diamond Reveal |

### Earlier choice: Efinix T20Q144 (2026-11-23 to 2026-11-30)

T20Q144C3, LQFP-144, 19,728 LE, 1,044 kbit RAM (204 x 5 Kb), about €10.3 at DigiKey, two rails (1.2 / 3.3 V), Efinity tools. Test_v fits (about 190/204 blocks without `uart_dump`).

Replaced because HyperRAM is harder on it: the Efinix HyperRAM core doesn't support Trion, normal GPIO has no adjustable input delay, and the PLL phase is fixed at build time (45° steps), so read calibration means rebuilding per phase. No LUT RAM either. Still the cheapest option if the ECP5 can't be bought.

### Others looked at

| Chip | Notes | Verdict |
|---|---|---|
| Gowin GW1N-LV9LQ144C6/I5 | 8,640 LUT4, 468 kbit, internal config flash, 120 I/O. Not at DigiKey; $34-38 at Mouser/X-On ($6 only from brokers). | Smallest, timing tight at 100 MHz |
| Gowin GW1NR-LV9LQ144P | Same, plus 64 Mbit HyperRAM-type PSRAM in the package and a free Gowin controller IP. About $41 at Mouser. The PSRAM bank must run at 1.8 V. | Easiest memory, too small and expensive |
| Cologne Chip GateMate A1 (CCGM1A1-BGA324) | EU-made, 20,480 CPE, 1,310 kbit, about €23-28. No 3.3 V I/O (VDDIO max 2.7 V), BGA-324 0.8 mm. | Only if EU origin is required |
| XC7A35T-1FTG256C | Basys3 chip, €43 at Lemona, 1.0 mm BGA, no porting | Fallback |
| XC7S25 / XC7A25T / XC7S50 | 45-75 BRAM, BGA, $12-69, often out of stock | |
| Intel EP4CE22E22 (EQFP-144) | 594 kbit, $47-55 | Needs external RAM, expensive |
| Gowin GW2AR-18 | 828 kbit + 64 Mbit SDRAM, about $50 | Expensive |
| Lattice iCE40HX8K / iCE40UP5K | 128 kbit / 1 Mbit SPRAM with 39 I/O | Too little RAM or I/O |
| Anlogic EG4S20 | Docs mostly in Chinese | |

Every Spartan-7 and Artix-7 is BGA. Spartan-6 had TQFP-144 but needs ISE 14.7 and has too little BRAM.

### Suppliers (Lithuania, checked 2026-11-23)

| Supplier | Notes |
|---|---|
| Mouser (mouser.lt) | Authorised, DDP to the EU. **Source for the LFE5U-25F.** |
| DigiKey | Authorised, DDP to the EU. Main supplier for everything else. Stocks the LFE5U-12F. |
| Farnell / TME | EU stock, check availability |
| LCSC / JLCPCB | Cheapest. Check import VAT/duty at checkout. |
| Lemona (lemona.lt, Kaunas) | Prices incl. PVM. Xilinx parts (XC7A35T-1FTG256C €43), LFE5U-25F-6BG256I €30.25. Probably sourced from Farnell. |
| Eltechnika (anodas.lt, Vilnius) | Some Xilinx parts, FT2232H module |
| ocean-components.lt, components-mart.lt, yic-electronics.lt, xicgd | Not authorised distributors. Don't buy FPGAs there (remarked/recycled parts). |

## 2a. Memory on the board

| Memory | Part | Use |
|---|---|---|
| FPGA RAM | 56 x 18 kbit EBR + 194 kbit LUT RAM | First bring-up: everything (optical frame, thermal double buffer, line buffers). With HyperRAM: thermal buffer, line buffers, HyperRAM FIFOs. |
| HyperRAM | 1x Winbond W956A8MBYA5I (64 Mbit, 3.0 V, TFBGA-24 1.0 mm), see 2b | Optical frame buffers, 640x480 RGB565, triple buffering. Routed on the first board; soldered after the block-RAM bring-up. |
| Config flash | AT25SF321B-SSHB-T (Renesas/Adesto, 32 Mbit, 3 V, SOIC-8 150 mil; replaced the End-of-Life W25Q32JVSNIM, same pinout) | Bitstream from address 0, room for a second image |

Configuration (FPGA-TN-02038; pins in connections.md section 2):
- Master SPI: CFG[2:0] = 010. CFG1 pulled up to VCCIO8, CFG0 and CFG2 to GND.
- The flash uses bank 8's dedicated pins: MCLK (54), MOSI/D0 (47), MISO/D1 (46), CSSPIN (49). VCCIO8 = flash supply = 3.3 V.
- **TQFP-144 can't boot in quad mode.** Use dual SPI (`ecppack --spimode dual-spi`); the AT25SF321B supports the dual output read (3Bh). Add `--compress` and a higher `--freq` to shorten the boot time.
- MCLK: 22-33 Ω series resistor near the FPGA, 1 k pull-up (TN-02038 table 6.2: 510 Ω-1 kΩ). CSSPIN: 4.7-10 k pull-up near the flash.
- PROGRAMN and INITN: 4.7 k pull-ups. The reset button pulls PROGRAMN low (reconfigures). DONE: pull-up and LED.
- No supervisor: the internal power-on reset waits for VCC ≥ 0.9 V, VCCAUX ≥ 2.0 V and VCCIO8 ≥ 0.95 V.
- Programming: openFPGALoader over JTAG, through the on-board RP2040 (section 7) or an external adapter on the 2x3 JTAG header. It can load the FPGA directly (lost at power-off) or write the flash through the FPGA, so no SPI programming lines are needed.
- If Diamond Programmer is used, check the AT25SF321B is in its SPI flash list (Help > SPI Flash Support).

## 2b. External memory: HyperRAM

Selected 2026-11-26: one 3.0 V HyperRAM, W956A8MBYA5I. 8-bit DDR bus, 12 FPGA pins.

Target: 640x480 RGB565, camera 30 fps, VGA 60 Hz.

| Mode | Needed | 50 MHz CK (~85 MB/s usable) | 100 MHz CK (~170 MB/s usable) |
|---|---|---|---|
| 320x240 8-bit (current design) | ~7 MB/s | OK | OK |
| 640x480 8-bit | ~28 MB/s | OK, ~33 % | OK |
| 640x480 RGB565 | ~55 MB/s | OK, ~65 % | OK, ~32 % |
| 800x600 RGB565 display | ~76 MB/s | borderline, ~89 % | OK, ~45 % |
| 1024x768 RGB565 display | ~113 MB/s | no | OK, ~66 % |
| 1280x720 RGB565 display | ~129 MB/s | no | OK, ~76 % |
| Any display size, frame stored at 640x480 and upscaled through a line buffer | ~55 MB/s | OK | OK |

Display rows include the camera writing 640x480 RGB565 at 30 fps (18.4 MB/s). "Usable" assumes ~15 CK overhead per burst and one 640-1280 B line per burst. The OV7670 can't produce more than 640x480, so the upscaling row is the realistic one.

Why HyperRAM: DDR on 8 lines gives 2 bytes per clock from one chip, and the RWDS strobe comes back with the read data. Matching it with QSPI PSRAM takes 4 chips (18 pins); 2 QSPI PSRAMs at 100 MHz (~95 MB/s) would cover 640x480 RGB565 but need read calibration without a strobe.

Order the A part (3.0 V, 2.7-3.6 V). W956D8MBYA is the 1.8 V version. Suffix 5 = 200 MHz, 6 = 166 MHz. 3 V alternatives with HyperBus: ISSI IS66WVH8M8DBLL, Infineon S27KL0642 (check the ball map).

BGA exception: TFBGA-24, 1.0 mm pitch, 6x8 mm, 0.40 mm balls. ENIG finish, NSMD pads 0.35-0.40 mm, no vias in pads. Assembly in section 5.

From the datasheet (W956x8MBYA rev A01-003):
- tCSM = 4 µs max CS# low. Refresh only happens between transactions, so longer bursts lose data. That is ~400 B at 50 MHz, ~800 B at 100 MHz. One 640x480 RGB565 line (1,280 B) = 4 bursts at 50 MHz, 2 at 100 MHz.
- tVCS = 150 µs after power-up before the first access. CS# held high by a 10 k pull-up.
- Clock is single-ended by default (CR1[6] = 1): drive CK, leave CK# open.
- RESET# has a weak internal pull-up. Still wired to the FPGA so a hung chip can be reset.
- RWDS during command/address signals 1x or 2x latency. With fixed latency (CR0[3]) every access is 2x and that phase can be ignored. Use the lowest initial latency allowed for the CK used (CR0[7:4]).
- Read data and RWDS come out edge-aligned. Capture needs a delayed RWDS or a delayed/phase-shifted sample point.
- Commands and addresses travel on DQ7-0, so DQ order is fixed. Swap FPGA pins, never RAM balls.

### HyperRAM controller (own Verilog, ECP5)

No ECP5 vendor IP: Lattice's HyperRAM controller (`hyperram_mc`) supports only Nexus and Avant. Reference designs:
- LiteX `litex/soc/cores/hyperbus.py` (BSD, maintained, reworked 2024). Vendor-neutral: its PHY runs at 4x CK and samples DQ on RWDS edges, so at 100 MHz it gives 25 MHz CK (2:1 mode needs a 200 MHz PHY clock). Wishbone/AXI front end, one 32-bit transaction at a time. Use it as a reference for the command, latency and burst logic.
- zeldin/litehyperram: ECP5 DDR PHY (1X/2X), BSD, unmaintained since 2021.

Plan, in stages:
1. **25 MHz CK, oversampled** like LiteX: 4 system clocks per CK, no special primitives, DQ sampled on RWDS toggles. ~43 MB/s, enough for 640x480 8-bit. First bring-up and memtest.
2. **50 MHz CK with DDR registers** at 100 MHz: `ODDRX1F` out, `IDDRX1F` in (2 samples per data beat, RWDS toggles pick the sample). ~85 MB/s, enough for 640x480 RGB565.
3. **100 MHz CK with read training**: one sample per beat, so the sample point must be placed. `DELAYF` on DQ and RWDS; at power-up the memtest sweeps the delay taps and parks in the middle of the passing window. Optional: RWDS into the DQS strobe logic (`DQSBUFM`), which is why RWDS is on a DQS pin.

Details:
- CK from a PLL output phase-shifted 90° through `ODDRX1F`, so write data is centre-aligned.
- The 2:1 registers (`IDDRX2F`/`ODDRX2F`) only exist in the left and right banks; the HyperRAM is in bank 2 (right).
- Fixed latency (CR0[3]); bursts split to stay under tCSM.
- valid/ready request interface. Frame buffer side works as a burst DMA ("write N bytes from this FIFO to address X").
- nextpnr doesn't check I/O timing; the training replaces that. Optional: check the PHY in Diamond with I/O constraints.

Files (new folder, e.g. `fusion_ecp5/hyperram/`):
1. `hyperram_phy.v`: DDR registers, CK generation, `DELAYF` control, read sampler, clock domain crossing.
2. `hyperram_ctrl.v`: 150 µs wait, CR0 write, command/address, burst splitting, request interface.
3. `hyperram_memtest.v`: walking 1, address-in-data, random patterns; delay sweep; pass/fail and error count over UART. Doubles as the BGA solder test.
4. Testbench with a behavioural HyperRAM model (adjustable delay and DQ/RWDS skew); later check against the Infineon S27KL0641 model. Simulator: Icarus or Verilator (both in OSS CAD Suite), not decided.

Accepted limits:
- Fixed latency costs ~5 % bandwidth; burst splitting keeps efficiency around 90 %.
- Not used: wrapped bursts, sleep modes, differential CK, partial refresh, two chips, full AXI.

### Later: real DDR

This board covers strobe capture, read training, refresh limits, bandwidth budgets, arbitration, BGA and length matching. Not covered: vendor DDR PHY/controller with byte-lane pin rules, banks/rows, SSTL (VREF, VTT, ODT), fly-by routing and write leveling, impedance control (usually 6 layers), HDMI / MIPI CSI-2. Possible next board: small BGA FPGA + DDR3 + HDMI.

### Earlier PSRAM plan (replaced 2026-11-26)

2x ESP-PSRAM64H (SOIC-8, Adafruit 4677 at DigiKey, €1.55) on one 8-bit QSPI bus at 50 MHz, ~46 MB/s. Enough for 640x480 8-bit, not RGB565. At 100 MHz (with read calibration) ~95 MB/s.

### Options considered

The current 320x240 design needs about 7 MB/s (2.3 MB/s write at 30 fps, 4.6 MB/s read for VGA).

| Option | Size | Pins | Cost | Difficulty | Notes |
|---|---|---|---|---|---|
| QSPI PSRAM, 1 chip | 4-8 MB | 6 | $2-5 | Easy | ~23 MB/s at 50 MHz, ~48 at 100 MHz |
| QSPI PSRAM, 2 chips | 8-16 MB | 10 | $4-10 | Easy | ~46 MB/s at 50 MHz, ~95 at 100 MHz |
| HyperRAM W956A8MBYA5I | 8 MB | 12 | $3-4 | Medium | ~85 MB/s at 50 MHz, ~170 at 100 MHz, BGA-24. Chosen. |
| Async SRAM IS61WV51216 | 1 MB | ~40 | $4-6 | Easiest | Full-speed random access, but uses many pins. TSOP-II-44. |
| SDR SDRAM W9825G6KH | 32 MB | ~39 | $1-2 | Hard | 120-150 MB/s, refresh, banks. TSOP-54. Overkill. |
| DDR3 | 128 MB+ | ~50 | $3 | Hard | VTT/VREF, length matching, 6 layers. Overkill. |

## 2c. Porting checklist (LFE5U-25F)

- [ ] Install the YosysHQ OSS CAD Suite (yosys, nextpnr-ecp5, ecppack, openFPGALoader, Icarus, Verilator)
- [ ] Build script: `yosys synth_ecp5 -top top_fusion`, `nextpnr-ecp5 --25k --package TQFP144 --speed 6 --lpf ...`, `ecppack --compress --spimode dual-spi`
- [ ] `cam_xclk`: generate an EHXPLLL module with `ecppll` (25 MHz oscillator in; 100 MHz system and 25 MHz XCLK out, if the 25 MHz oscillator is chosen). Keep the module name and ports (`clk_in1`, `clk_out1`) so `top_fusion.v` doesn't change.
- [ ] LPF pin file from connections.md (pins, `IO_TYPE=LVCMOS33`, `FREQUENCY` for `clk` and `pclk`)
- [ ] Remove `uart_dump` or make it read from `thermal_frame_ram`
- [ ] Split `thermal_frame_ram` into two 4,960-deep arrays
- [ ] Sobel line buffers into LUT RAM
- [ ] Pipeline the `optical_frame_ram` read (2 cycles)
- [ ] Check EBR count (49-51 of 56) and 100 MHz timing in the nextpnr report
- [ ] Later: HyperRAM controller, move `optical_frame_ram` into it

## 3. I/O

Pin plan in connections.md section 5. All banks at 3.3 V.

| Group | Signals | Pins | Bank / notes |
|---|---|---|---|
| System clock | `clk` | 1 | Pin 69 (LRC_GPLL0T_IN, bank 3): feeds the lower-right PLL directly |
| Thermal-44 / MI48 | sclk, mosi, miso, cs_n, scl, sda, rst_n, drdy | 8 | Bank 1. SPI 8.33 MHz + I2C with pull-ups |
| OV7670 | xclk, pclk, vsync, href, d[7:0], sioc, siod, reset, pwdn | 16 | Banks 0 and 1. `pclk` on pin 128 (PCLKT0_0). SCCB pull-ups. |
| HyperRAM | ck, cs#, rwds, reset#, dq[7:0] | 12 | Bank 2, DQS group RDQ20 (RWDS on the DQS pin 95) |
| VGA | hsync, vsync, R/G/B[3:0] | 14 | Bank 6. Resistor DAC like the Basys3 |
| UART | tx, rx | 2 | Bank 7. To the on-board RP2040, first COM port (section 7) |
| RP2040 link | UART2 tx/rx, SPI (4) | 6 | Bank 8 dual-purpose pins. Second COM port and RP2040 SPI link |
| RP2040 aux bus | D[3:0], clk, stb, irq, spare | 8 | Bank 7 (pins 3-7, 10, 12, 13). Frame-ready interrupt and a second channel (section 7) |
| Buttons, LEDs, Pmod | - | 0 | Removed with UI_Control (2026-12-02). Free bank 3 pins can take LEDs or a button later |
| Total | | 67 of 98 (+3 config flash pins) | Spare: 28 (bank 3: 14, bank 2: 6, bank 8: 3, bank 7: 2, bank 1: 2, bank 6: 1); connections.md section 5 |

The flash uses bank 8's configuration pins (not counted). CCLK, PROGRAMN, INITN, DONE, CFG0-2 and JTAG are dedicated pins, not I/O.

### Basys3 UI: what to keep

| Group | Pins | Plan |
|---|---|---|
| Buttons (C/U/D/L/R) | 5 | Keep, needed for alignment |
| Switches sw[15:0] | 16 | Replace with UART commands (section 8) |
| LEDs led[15:0] | 16 | 4-6 LEDs |
| 7-segment | 12 | Drop, use UART |

## 4. Clocks

| Clock | Frequency | Source |
|---|---|---|
| System | 100 MHz | Oscillator on pin 69 (or 25 MHz + PLL, not decided) |
| OV7670 XCLK | 25 MHz | ECP5 PLL |
| HyperRAM CK | 25, 50, then 100 MHz | PLL output (90° shifted) through `ODDRX1F`, any pin in bank 2 |
| OV7670 PCLK | 25 MHz (input) | From the camera, asynchronous, pin 128 (PCLKT0_0) |
| VGA pixel | 25 MHz (40 / 65 / 74.25 MHz for larger displays) | System clock or PLL |
| MI48 SPI | 8.33 MHz | From the system clock |
| UART | 3 Mbaud (section 8) | 100 MHz / 33.33, fractional baud generator |
| RP2040 | 12 MHz crystal (ABM8-272-T3) | Own clock, not shared with the FPGA |

Single-ended clocks must enter on a PCLKT pin or a PLL input (GPLLxT_IN); PCLKC pins are only for differential pairs (TN-02038 item 6.4).

## 5. Board level

From Lattice FPGA-TN-02038 (ECP5 hardware checklist) and the ECP5 datasheet.

Power:
- Three rails:
  - **1.1 V** (1.045-1.155 V): VCC core, 6 pins. Also feeds the PLLs through an internal filter (no separate PLL supply pins, TN-02077 section 3), so ripple here becomes clock jitter. TN-02038 targets < 0.25 % peak noise for PLL supplies: measure the 1.1 V ripple at bring-up.
  - **2.5 V**: VCCAUX, 4 pins, through a 120 Ω ferrite bead (TN-02038 table 3.1). Powers the differential and referenced input buffers (data sheet, pin descriptions) and is watched by the power-on reset.
  - **3.3 V**: all VCCIO banks (9 pins), HyperRAM, flash, cameras, oscillator. Unused VCCIO pins must still be connected.
- Order: **VCCIO (3.3 V) before or together with VCC and VCCAUX**. This is the opposite of the T20.
- The power-on reset watches VCC, VCCAUX and VCCIO8 only; the other VCCIO banks must be up before configuration ends.
- Supplies must rise monotonically.
- Decoupling (TN-02038 table 3.1): VCC 3 x 10 µF + 100 nF per pin; VCCAUX bead + 10 µF + 100 nF per pin; VCCIO 10 µF + 100 nF per pin per bank. 100 nF on the bottom side under the TQFP.
- Running current: use Diamond's Power Calculator. Estimate below.

Power supply (USB-C decided 2026-11-26, rails updated 2026-11-30):
- Input: USB-C (USB 2.0 receptacle with D+/D-, for the RP2040), no PD. 5.1 k from CC1 and from CC2 to GND (one resistor each). Default USB current (500 mA from a USB 2 port) is enough.
- Estimated load: 1.1 V up to ~300 mA, 2.5 V under 50 mA, 3.3 V about 350 mA plus the 2.5 V LDO (Thermal-44 current still unknown, 100 mA assumed), RP2040 ~25 mA from 3.3 V. About 0.3 A from 5 V.
- USB rule: a device may draw only 100 mA until the host configures it, and the board draws ~300 mA from the start. Hosts don't enforce this in practice, but set the RP2040 firmware's USB power descriptor to 500 mA (`usb_descriptors.c`) so the host budgets for it.
- Two TI TLV62569PDDCR bucks (SOT-23-6, 2 A, 1.5 MHz) from 5 V, plus one LDO:
  - IC2, **3.3 V, starts first**: R4/R5 = 453 k / 100 k, EN to 5 V through R6 10 k. PG = net `PG_+3V3`.
  - IC3, **1.1 V**: R7/R8 = 84.5 k / 100 k (1.107 V). EN on `PG_+3V3`, so 1.1 V starts after 3.3 V is above 95 %. Output to the FPGA through solder bridge SB1.
  - `PG_+3V3`: 100 k pull-up to +3V3 (open-drain PG). No divider needed, details in connections.md section 0.
  - IC6, **2.5 V**: TLV75525PDBVR LDO (SOT-23-5, 500 mA, fixed) from +3V3, EN tied to IN, 1 µF in and out. It starts with the 3.3 V rail.
  - Bucks: 2.2 µH shielded inductor (Isat at least 1.5 A), 10 µF in, 10 µF out, 6.8 pF across the upper FB resistor. Soft start about 0.9 ms.
  - V_OUT = 0.6 V x (1 + upper/lower). FB tolerance is ±2 %, so with 1 % resistors 1.1 V lands at about 1.06-1.13 V, inside the limits. Measure at bring-up.
- Input protection: PTC fuse, 5 V TVS, 10 µF ceramic now (47 µF electrolytic later if the BOM allows, connections.md "USB-C input"). The regulators are rated 6 V max, and plugging in a cable can ring the 5 V line well above that; the electrolytic's ESR damps it.
- Camera headers on a separate +3V3 branch through a ferrite bead + 10 µF.
- Regulators on the opposite board edge from the Thermal-44.
- Bring-up: solder bridge SB1 between the 1.1 V buck and the FPGA core, FB taken on the regulator side (an open bridge with FB on the far side would let the output run up to 5 V). +3V3 has no bridge: check it on the bare board before the chips go on (NEXT_STEPS.md, bring-up order).
- Series resistors (100 Ω) between the RP2040 and the JTAG nets: they stop the RP2040 and an external adapter on J5 fighting. J5 itself has no series resistors.

Configuration: Master SPI from the AT25SF321B, CFG straps, PROGRAMN button, INITN and DONE pull-ups, DONE LED, JTAG pull-ups. Details in 2a and connections.md section 2.

Connectors:
- USB-C: power, programming (RP2040 DirtyJTAG) and two UARTs on one cable.
- JTAG: J5, 2x3 2.54 mm header (3V3 sense, GND, TCK, TDI, TDO, TMS) for an external adapter: Diamond Programmer/Reveal, or a fallback if the RP2040 isn't working yet.
- Cameras: J4 (OV7670) and J3 (Thermal-44), 2x12 2.54 mm sockets the modules plug into. Short OV7670 data/pclk traces of similar length.

### Layout and design notes

1. Mount the cameras rigidly on the PCB, side by side, close together, facing the same way. Keyed headers and mounting holes. Keeps the fusion alignment the same between boards.
2. Keep the Thermal-44 away from heat sources: far edge from the regulators and FPGA, cut back the ground copper around it.
3. Alignment settings: there is no EEPROM on the board (the 24C02 was dropped). The RP2040's boot flash can hold them and write them to the FPGA at start-up.
4. RP2040 near the USB-C connector. D+/D- as a short pair through the ESD part to the 27 Ω resistors at the RP2040. USB full speed (12 Mbit/s) needs no impedance-controlled routing. Crystal and boot flash right next to the RP2040 (short QSPI and XIN/XOUT traces, nothing routed under the crystal). Section 7.
5. Oscillator: 25 MHz + PLL might be cheaper and quieter than 100 MHz. Either goes to pin 69.
6. UI: no 7-segment, no switches, no Pmod. Control from the PC through the RP2040. LEDs: LED1 (DONE) and LED2 (RP2040 activity). Buttons: PROGRAMN (S1) and BOOTSEL (S2).
7. HyperRAM:
   - All 12 pins in bank 2, DQ0-7 and RWDS in DQS group RDQ20 (RWDS on pin 95). Keeps 2:1 gearing and DQS capture possible.
   - RAM within ~20-30 mm of the FPGA, unbroken ground under the bus, no plane splits.
   - DQ0-7 and RWDS matched within a few mm, CK about the same length.
   - 22-33 Ω on CK at the FPGA. No resistors on DQ/RWDS; use the RAM's drive strength (CR0) and the FPGA drive setting.
   - No HyperRAM test points drawn. Debug it with an in-FPGA capture read out over the UART.
8. Signal integrity elsewhere: 22-33 Ω series resistors at the source on XCLK and PCLK. SCCB pull-ups on the board (many OV7670 modules have none). 10 k pull-ups on HyperRAM CS# and flash CS.
9. Few distinct passive values (4.7 k / 10 k pull-ups, 1 k for LEDs), 0603.
10. Test points (as drawn): +5V, +3V3, +2V5, +1V1, INITN, DONE, PROGRAMN, RP2040 RUN/SWCLK/SWDIO/DVDD, 3x GND.
11. 4 layers with an unbroken ground layer under the TQFP and the HyperRAM.

### Assembly: HyperRAM BGA without a stencil

- Flux only (tacky no-clean gel flux, thin even layer); the balls are the solder.
- ENIG finish required. Don't pre-tin the pads: uneven pads rock the part and leave open joints.
- Solder the HyperRAM first, on the bare board. Preheat from below to ~150 °C, then hot air on top until the balls (SAC, ~235-245 °C) collapse. A light nudge should make the part spring back to centre.
- Check the MSL rating; bake the part if the bag has been open long.
- Before fitting the FPGA, diode-test each HyperRAM signal trace to GND (about 0.4-0.7 V = joint OK, open = bad ball). After the FPGA is fitted only the memtest can find a bad joint.
- Option: route the HyperRAM but fit it after the block-RAM bring-up.

### BOM sketch

| Part | Qty | Note |
|---|---|---|
| LFE5U-25F-6TG144C | 1 | Mouser, about $18-24 |
| W956A8MBYA5I HyperRAM | 1 | check Mouser stock |
| AT25SF321B-SSHB-T flash | 2 | FPGA config + RP2040 boot. Buy 3 (one spare) |
| 25 MHz 3.3 V oscillator ECS-3225MV-250-BN-TR | 1 | to pin 69 |
| TLV62569PDDCR buck | 2 | 3.3 V and 1.1 V |
| TLV75525PDBVR LDO | 1 | 2.5 V VCCAUX |
| 2.2 µH shielded inductor | 2 | |
| Ferrite beads 0603 (BLM18 series) | 3 | FB1 VCCAUX, FB2 camera supply, FB3 oscillator |
| USB-C receptacle, USB 2.0 (16-pin, with D+/D-) | 1 | GCT USB4110-GF-A, + 2x 5.1 k |
| RP2040 (Raspberry Pi SC0914(7), Mouser 358-SC09147) | 1 | USB programmer + UARTs, €0.71 |
| 12 MHz crystal ABRACON ABM8-272-T3 | 1 | for the RP2040, €0.61 |
| USBLC6-4SC6 ESD protection (SOT-23-6) | 1 | on D+/D-, CC1/CC2 |
| 27 Ω | 2 | USB D+/D- at the RP2040 |
| RP2040 support | ~15 | 100 nF x 9, 1 µF x 2, 15 pF C0G x 2, 1 k (XOUT), 10 k QSPI_SS (DNF), BOOTSEL button + 1 k, status LED + 1 k |
| RP2040 extras | 6 | R41 1 k to PROGRAMN (fitted; firmware drives GPIO20 open-drain), R57 10 k on `RP_SPI_CS_N`, R58-R61 100 Ω on the aux bus. ADC dividers not drawn |
| 100 Ω (0603) | 4 | JTAG series on the RP2040 side |
| PTC fuse MF-MSMF050-2, TVS SMF5.0A | 1 each | input protection. Bulk: 10 µF ceramic now; 47 µF electrolytic if the BOM allows |
| 2x3 2.54 mm JTAG header (Würth 61300621121) | 1 | J5, external adapter |
| Reset button | 1 | to PROGRAMN |
| Camera sockets (2x Würth 61302421821), VGA connector + resistor DAC | 3 | |
| Buttons, LEDs, decoupling, pull-ups, series resistors | ~120 | 0603 (10 µF in 0805) |
| Test pads, solder bridge SB1 | 14 + 1 | PCB copper only |

Parts from Mouser (since 2026-12-02). No Analog Devices / Maxim / Linear parts.

## 6. Open questions

- [x] FPGA: LFE5U-25F-6TG144C (2026-11-30), replacing the T20Q144
- [x] External memory: one W956A8MBYA5I HyperRAM, own controller (2026-11-26)
- [x] Config flash: AT25SF321B-SSHB-T, Master SPI x1/x2
- [x] Power sequencing: 3.3 V first, then 1.1 V; 2.5 V LDO from 3.3 V (TN-02038)
- [x] Input power: USB-C, no PD, two TLV62569PDDCR + TLV75525PDBVR
- [x] Assembly: by hand, 0603 passives, HyperRAM flux-only
- [ ] Alignment settings: no EEPROM on the board (24C02 dropped); the RP2040 flash is the obvious place
- [x] Programming and UART: on-board RP2040 with pico-dirtyJtag on the USB-C data lines (2026-12-02, replaces the FT231XS chosen 2026-11-30)
- [ ] RP2040 firmware: open-drain `PIN_RST` on GPIO20 (R41 is fitted), `boot2_generic_03h`
- [ ] LFE5U-25F: buy from Mouser, or LFE5U-12F from DigiKey (then HyperRAM from day one)
- [ ] LFE5U-12F pinout identical to the 25F in TQFP-144
- [ ] TQFP-144 exposed pad? (Lattice package drawing)
- [ ] HyperRAM: Mouser stock
- [ ] Simulator: Icarus or Verilator
- [ ] Thermal-44 supply current and voltage
- [ ] 1.1 V current from Diamond's Power Calculator
- [ ] 25 MHz + PLL or 100 MHz oscillator
- [ ] External JTAG adapter: only for Diamond Programmer/Reveal, or as a fallback during RP2040 bring-up (section 7)
- [ ] Keep VGA or change to another display (changes pins and memory use)

## 7. Programming and UART: on-board RP2040 with pico-dirtyJtag (decided 2026-12-02)

Replaces the FT231XS-R (chosen 2026-11-30). On 2026-12-02 Mouser Europe had **no FT231XS-R in stock** (79,442 on order only; backorder not possible for this project), and the other FTDI parts that can do JTAG (FT231XQ, FT232RNL, FT232HL) were on order only too. The "~29,700 in stock" noted on 2026-11-30 was wrong or gone.

One Raspberry Pi RP2040 on the USB-C data lines, running [pico-dirtyJtag](https://github.com/phdussud/pico-dirtyJtag) (MIT, a port of [DirtyJTAG](https://github.com/dirtyjtag/DirtyJTAG)):
- **JTAG**: produced by the RP2040's PIO state machines. openFPGALoader has DirtyJTAG built in (`-c dirtyJtag`, since v0.1). The firmware README shows `openFPGALoader --cable dirtyJtag --detect` finding an ECP5 at 6 MHz.
- **UART**: one or two USB-UART bridges (COM ports) in the same USB device. **JTAG and UART work at the same time**; no closing the terminal to program.
- Pins and circuit: connections.md section 3a.

Tool support (checked 2026-12-02 in the projects' docs):

| Task | Command / tool | Status |
|---|---|---|
| Detect | `openFPGALoader -c dirtyJtag --detect` | Shown on ECP5 in the pico-dirtyJtag README |
| Load the FPGA directly (lost at power-off) | `openFPGALoader -c dirtyJtag -m top.bit` | openFPGALoader Lattice notes: ECP5 SRAM, any supported cable |
| Write the config flash | `openFPGALoader -c dirtyJtag -f top.bit` | Same page: ECP5 SPI flash through the FPGA over JTAG, no SPI wires needed |
| Boundary scan (test solder joints, drive/read pins without a bitstream) | UrJTAG `cable dirtyjtag` + Lattice BSDL for LFE5U-25F TQFP-144 | UrJTAG detects ECP5 in the README |
| In-FPGA logic analyser | LiteScope (LiteX) or own capture module, read over the second COM port | Works over any UART |
| Lattice Diamond Programmer / Reveal | | **Not supported** (Lattice cables only). Use an FT2232H adapter on the 2x3 header if ever needed |
| OpenOCD (GDB on a soft CPU) | | DirtyJTAG only in an external OpenOCD fork |

Why the RP2040 (compared with the FT231XS):
- In stock: RP2040 32,522 at Mouser, €0.71. Crystal ABM8-272-T3 6,706 in stock, €0.61.
- JTAG and two UARTs at once instead of one or the other.
- Faster JTAG (PIO instead of USB bit-banging) and no Windows driver conflict: WinUSB goes on the JTAG interface only, the COM ports keep the normal driver.
- Firmware is open and changeable (see "What the RP2040 adds" below).
- Firmware loads over the same USB (BOOTSEL + drag-and-drop `.uf2`), no extra programmer.

Costs:
- QFN-56, 0.4 mm pitch, with a ground pad: hot air and flux, like the HyperRAM. Check for bridges with a loupe and drag them off with wick.
- More parts than the FT231X: 12 MHz crystal, its own boot flash, regulator capacitors, BOOTSEL button.
- Firmware build environment (Pico SDK) for the one-time pin configuration.

Rejected alternatives (2026-12-02):
- FT260, FT240X, FT220X/FT221X, FT201X (in stock): no openFPGALoader JTAG support; FT260 UART runs over HID (~64 kB/s, no COM port).
- STM32F103 + DirtyJTAG: proven with ECP5, but JTAG only (no UART), needs an 8 MHz crystal and a USB-serial or ST-Link for the first flash, €7.9. A second USB-UART chip would need a USB switch or hub.
- STM32F042: TSSOP-20, crystal-less, USB DFU in ROM, but no ready firmware for openFPGALoader JTAG + UART.
- MCP2221A: UART only, 460.8 kbaud max.
- Raspberry Pi Pico module (SC0915, €3.55): same firmware, no fine-pitch soldering, but 51 x 21 mm and its own micro-USB. Fallback if the QFN soldering fails.

### What the RP2040 adds

Possible because the firmware is open source and the RP2040 is a full microcontroller. None of these is needed for the first bring-up; the board only has to have the wires (connections.md section 3a).
1. **Second UART** as a separate debug channel: control/frame data on one COM port, logic-analyser readout or a text console on the other.
2. **Reset and status from the PC**: PROGRAMN (restart FPGA configuration), DONE and INITN (configured / CRC error) on RP2040 GPIOs.
3. **Rail monitor** on the RP2040 ADC: planned, but the dividers were **not drawn** on this board, so only the RP2040's internal temperature sensor is available.
4. **SPI link RP2040 ↔ FPGA** (4 wires): the RP2040 can become a co-processor. Example: the UART command parser from section 8 runs on the RP2040 in C, and the FPGA only needs an SPI-slave register file. Changing a command then means rebuilding firmware (seconds), not the FPGA (minutes).
5. **Settings storage**: the RP2040's boot flash has megabytes free. Alignment settings could live there and be written to the FPGA over SPI at boot, (there is no EEPROM on the board).
6. **Other USB classes later**: e.g. the RP2040 could appear as a USB webcam (UVC). Full-speed USB (~1 MB/s) is enough for the 80x62 thermal image at full frame rate and 320x240 8-bit at about 10 fps.
7. **RP2040 debugging**: SWD test pads (TP14, TP15) and RUN (TP11) allow stepping through the RP2040 firmware with a second probe (e.g. a Pico running debugprobe).
8. **Aux bus** (8 wires, connections.md 3a): 4-bit data, clock, strobe, `RP_IRQ` (frame ready) and a spare. It does not raise the frame rate to the PC (USB full speed is the limit, and the SPI link already exceeds it), but it gives a second channel next to SPI and an interrupt instead of polling.

## 8. UART control (future)

Replaces the Basys3 switches and 7-segment display with commands from a PC.

- FPGA side: UART RX/TX (8N1), a small command parser and a register file. The registers drive what `sw[15:0]` drives today (view mode, palette, alignment offsets, thresholds). Binary packets with a header, address, data and checksum are simpler and more robust than ASCII.
- Same 100 MHz clock domain, so no clock crossing. A few hundred LUTs.
- Speed: 3 Mbaud ≈ 300 kB/s (the RP2040 UART can go higher; USB full speed limits the total to roughly 1 MB/s). 100 MHz / 3 Mbaud = 33.33 clocks per bit: use a fractional (accumulator) baud generator, or 2 Mbaud (exactly 50 clocks) if that's simpler. Thermal frame (9.9 kB) ~30 fps, 320x240 8-bit frame (76.8 kB) ~4 fps, 640x480 RGB565 frame (614 kB) ~2 s.
- Frame dumps from HyperRAM go through the memory arbiter as a low-priority reader (~0.3 MB/s, negligible).
- Settings that must survive power-off: no EEPROM on the board, so the RP2040 flash.
- PC side: Python with pyserial, later a small GUI.
- Hardware: on-board RP2040 on the USB-C connector (section 7), so one cable gives power, programming and control. Option: run the parser on the RP2040 instead and talk to the FPGA over the SPI link (section 7, "What the RP2040 adds").
