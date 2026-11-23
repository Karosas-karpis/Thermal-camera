# Custom PCB — requirements

Living document: update it whenever the FPGA design or the board plan changes.
Last updated: 2026-11-23.

## 1. FPGA resource use (measured)

All builds: Vivado 2024.2, part `xc7a35tcpg236-1` (Basys3), after place & route (2026-11-23).

| Resource | clean_v | Test_v | fusion_v | XC7A35T has | XC7S25 has |
|---|---|---|---|---|---|
| Slice LUTs | 1,807 | **2,187** | 1,820 | 20,800 | 14,600 |
| — of which LUT as memory (SRL) | 15 | 27 | 15 | 9,600 | — |
| Flip-flops | 1,704 | **1,904** | 1,710 | 41,600 | 29,200 |
| Block RAM tiles (36 Kb) | 31 | **37** (36×RAMB36 + 2×RAMB18) | 31 | 50 | 45 |
| DSP48E1 | 5 | 6 | 5 | 90 | 80 |
| MMCM | 1 | 1 | 1 | 5 | 3 |
| BUFG | 4 | 4 | 4 | 32 | 32 |
| Pins used (with Basys3 UI) | 88 | 89 | 88 | 106 | 100 (FTGB196) |
| Timing WNS @ 100 MHz | +0.462 ns | +0.545 ns | +0.704 ns | | |
| Power, total (Vivado estimate) | 0.294 W | 0.304 W | 0.294 W | | |

Test_v is the reference design (most features). **Block RAM is the deciding resource.** Logic is under 15% of either chip.
Test_v on an XC7S25 would use 37 of 45 BRAM (82%), which leaves little room for growth.

### Test_v block RAM by module (from `report_utilization -hierarchical`)

| Module | RAMB36 | RAMB18 | Contents | Can it shrink? |
|---|---|---|---|---|
| `optical_frame_ram` | 24 | 0 | 76,800 × 8 | Vivado builds it as 3 × 32K × 1-bit columns. Splitting it by hand into 4K × 9 blocks would take about 19. |
| `thermal_frame_ram` | 8 | 0 | 9,920 × 16 | 5 is the minimum for 2K × 18 blocks. Make each bank its own power-of-2 region, or set `ram_style`/cascade constraints. |
| `uart_dump` | 4 | 0 | 8,192 × 16 copy of the raw frame | Debug only. Could be removed or made to read `thermal_frame_ram` instead, saving 4. |
| `optical_sobel` line buffers | 0 | 2 | 2 × 320 × 8 | |
| **Total** | **36** | **2** (= 1 tile) | 37 tiles | Possible saving: about 10 tiles (37 → about 27) |

### Memory breakdown (raw bits)

| Buffer | Size | Bits |
|---|---|---|
| Optical frame (320×240, 6-bit luma + 2-bit edge) | 76,800 × 8 | 614,400 |
| Thermal frames, double-buffered (80×62) | 2 × 4,960 × 16 | 158,720 |
| Sobel line buffers | 2 × 320 × 8 | 5,120 |
| **Total** | | **≈ 778 kbit** |

Because 76,800 is not a power of two, the optical buffer takes about 24 RAMB36 blocks, more than the raw bits alone would need.
Test_v also has the 8,192 × 16 UART dump copy (131 kbit), so it needs about 910 kbit raw and 37 tiles as Vivado maps it today.
Any chip with fewer than about 37 RAMB36 (or about 27 after the reductions below) needs an external RAM or a smaller optical buffer.

## 2. Chosen FPGA

**Chosen 2026-11-23: Efinix Trion T20Q144C3 + APS6404L-3SQR PSRAM.** Criteria: cheap, good tools, easy to manufacture, external memory allowed.

| | |
|---|---|
| Part | **Efinix Trion T20Q144C3** (C3 = commercial, speed grade 3; C4 is faster, also fine) |
| Package | **LQFP-144, 0.5 mm lead pitch, 20×20 mm, 97 I/O.** No BGA: JLCPCB standard assembly, or hand-solder with an iron and flux. Pins are inspectable and reworkable. |
| Resources | 19,728 LE, 1,044 kbit RAM (204 × 5 Kb), multipliers, PLLs |
| Price | about **€10.3** at DigiKey (5,421 in stock); about $10.6–10.9 at brokers. Not at Lemona; JLCPCB/LCSC stock not confirmed (they list the T8Q144). |
| Software | **Efinity** (free; licence after registering at efinixinc.com): synthesis, place & route, timing analysis, Interface Designer for I/O and PLL, built-in logic analyser. Verilog carries over. |
| Fit | With the optical frame in the PSRAM, about 60–80 of 204 RAM blocks: lots of headroom. Without the PSRAM it still fits once `uart_dump` is removed (about 190/204). |
| Total FPGA + RAM | **about €12–13** (vs €43 for the XC7A35T-1FTG256C) |
| PCB | 4 layers recommended (solid ground under the QFP, 100 MHz clock), but no BGA rules. Standard JLC 0.127 mm trace/space is enough. |
| Board notes | Core **VCC 1.2 V**; VCCIO 3.3 V for camera/VGA/PSRAM/flash banks. **Power VCC and VCCA first, then VCCIO** (Efinix sequencing). Config: SPI flash on the configuration bank, which must have the same VCCIO as the flash (3.3 V). `clk` goes to a PLL reference (PLLIN) pin; `pclk` goes to a global-clock pin. Full board details are in section 5. Follow the *Trion Hardware Design Checklist* and AN006 (configuration). |
| Porting work | Replace the `cam_xclk` MMCM IP with a Trion PLL (Interface Designer); move pin assignments from the XDC to Interface Designer; drop `ram_style` attributes; write the PSRAM controller; re-check timing. |

### EU-made alternative: Cologne Chip GateMate A1 (Germany), evaluated 2026-11-23

| | |
|---|---|
| Part | CCGM1A1-BGA324 (Cologne Chip, Cologne; made at GlobalFoundries Dresden) |
| Resources | 20,480 CPE, 1,310 kbit RAM (fits Test_v without PSRAM), 162 I/O |
| Price | DigiKey DE €23.18 ex VAT (about €28 incl. 21% PVM); LCSC/JLCPCB from about $14 (in the JLC parts library, C5567851) |
| Tools | Open source: yosys + nextpnr + openFPGALoader (Cologne Chip also provides its own place & route) |
| **Catch 1: no 3.3 V I/O** | DS1001: VDDIO **1.1–2.7 V recommended, 2.75 V absolute max**. The 3.3 V Thermal-44, OV7670 module, PSRAM and flash need 2.5 V parts or level shifters (e.g. 74LVC245 powered at 2.5 V, whose inputs are 5 V tolerant). Recalculate the VGA DAC resistors for 2.5 V drive. |
| Catch 2: BGA | BGA-324, 0.8 mm pitch: BGA assembly and dog-bone fanout |
| Rails | Core VDD 0.9–1.1 V (1.0 V "economy"), VDD_CLK 1.8 or 2.5 V, VDDIO 2.5 V, plus 3.3 V for the peripherals (three or four rails) |
| Verdict | Fine technically and EU-made, but about 2× the T20's price, BGA, and level shifters. **Keep the T20 unless EU origin is a hard requirement.** NanoXplore (France) is the other EU FPGA maker, but its parts are radiation-hardened space parts that cost thousands of euros. |

### Previous choice (Vivado), kept as fallback

| | |
|---|---|
| Fallback part | **XC7A35T-1FTG256C**: Lemona €43 incl. PVM. Same chip as the Basys3, 1.0 mm BGA, 50 BRAM, no porting and no PSRAM needed. |
| Earlier pick | XC7S25-1CSGA225C (0.8 mm, 45 BRAM): out of stock at Lemona; the -2 version is €53.75 there. |
| 1.0 mm-pitch alternatives (easier routing) | **XC7S25-1FTGB196C**: same chip, 15×15 mm, 100 I/O, about $37–45 (DigiKey/LCSC). **XC7A35T-1FTG256C**: same chip as the Basys3, 17×17 mm, 170 I/O, 50 BRAM, about $31 at LCSC (one snapshot) / about $43–47 elsewhere; DigiKey lead time 52 weeks. XC7S50-1FTGB196C: 75 BRAM, about $36–66, often out of stock. Mouser prices not found by search; check mouser.com. |
| Stock strategy (2026-11-23) | XC7S25 stock is thin. **Lay out the board for FTG256 (1.0 mm, 17×17 mm, 170 I/O)**, which takes XC7A35T / XC7A50T / XC7A75T / XC7A100T, so you can buy whichever is in stock. 35T and 50T are the same die. Seen: **XC7A50T-1FTG256I about $19–20 at LCSC (62 pcs, Findchips snapshot)**, 75 BRAM; XC7A35T-1FTG256C about $31 (LCSC). For any of these, C vs I and -1 vs -2 don't matter. |
| Other Vivado options with enough BRAM | XC7A25T-1CSG325C (45 BRAM, 0.8 mm, about $12 LCSC, 3 pcs seen); XC7S50-1CSGA324C (75 BRAM, about $69 DigiKey); XC7A35T-1CSG324C (about $28 LCSC, out of stock) |
| Rejected | XC7S15 / XC7A15T (10 / 25 BRAM: too few) |
| Rejected | **Zynq XC7Z010-1CLG225C** (17,600 LUT, 60 BRAM, dual Cortex-A9): about $58–67 at DigiKey, roughly 3× the XC7S25. The ARM side only pays off with DDR3 (length-matched routing, extra rails) plus QSPI/SD boot. Overkill unless the camera needs software (SD saving, USB, Wi-Fi, Linux). |
| Considered | **XC7A12T-1CPG238I**: 8,000 LUTs, 16,000 FF, 20 BRAM (720 kbit), 40 DSP, 112 I/O, about $30–40. Test_v fits *only* if the optical frame moves to the PSRAM (about 13–15 BRAM left). Package is 10×10 mm at **0.5 mm pitch**: on 4 layers it needs 0.15/0.25 mm filled via-in-pad (extra cost; JLC's free POFV is for 6+ layers). Not cheaper than the XC7S25. Its 0.8 mm CSG325 version is easier to route. The XC7A25T (45 BRAM) has the same CPG238 footprint. |

### Non-BGA (QFP/QFN) options, which avoid BGA assembly

**No Vivado-supported chip comes in a non-BGA package.** Every Spartan-7 and Artix-7 is BGA. Spartan-6 had TQFP-144, but it needs the discontinued ISE 14.7, is legacy, and has too little BRAM.

| Chip (package) | Tool (free) | Logic | RAM | I/O | Approx. price | Fit for Test_v |
|---|---|---|---|---|---|---|
| **Efinix Trion T20Q144** (LQFP-144) | Efinity (free licence after registering) | 19,728 LE | 1,044 kbit (204 × 5 Kb) | 97 | **about $13–15** | Est. about 190 of 204 blocks without `uart_dump`, which is tight. **Comfortable with the optical frame in PSRAM.** Best non-BGA pick. |
| Intel Cyclone IV EP4CE22E22 (EQFP-144) | Quartus Lite | 22,320 LE | 594 kbit | 79 | about $47–55 | Needs the PSRAM; expensive now |
| Gowin GW2AR-18 (QN88 / LQFP-144) | Gowin EDA Education | 20,736 LUT | 828 kbit + 64 Mbit SDRAM in package | | about $50 | SDRAM controller needed; expensive |
| Lattice iCE40HX8K (TQ144) | open source (yosys/nextpnr) | 7,680 LC | 128 kbit | | cheap | Too little RAM; everything would go to PSRAM |

Porting to Trion:
- PLL and I/O are set in Efinity's Interface Designer instead of the MMCM IP and XDC.
- `ram_style` attributes are dropped.
- Core rail is 1.2 V.
- `clk` and `pclk` must go to GCLK-capable pins.
- Config flash is an external SPI flash.

### Non-Vivado (Chinese) FPGAs: evaluated, not chosen

| Chip | BRAM | Price | Verdict |
|---|---|---|---|
| Gowin GW2AR-18 (QN88) | 828 kbit + **64 Mbit SDRAM in the package** | about $50 (LCSC) | The only plus is the QFN package (no BGA). It costs more than the XC7S25, the BRAM alone is too small, and it needs an SDRAM controller. |
| Gowin GW5A-25 | 1,008 kbit (56 blocks) | about $45 (LCSC, uncertain) | 0.5 mm-pitch MG121 package: same PCB problem as CPG236. |
| Anlogic EG4S20 | 64 × 9 Kb + 16 × 32 Kb + 64 Mbit SDRAM in package | ? | Tools and documentation are mostly in Chinese; licence status unclear. |

Gowin EDA Education Edition is free (non-commercial use) and supports the GW5A-25. Open-source GW5A support (Apicula/nextpnr) is still in progress.
Porting cost: the MMCM IP becomes a Gowin PLL, BRAM inference needs checking, and the XDC is rewritten.
**Conclusion:** no saving at single-unit quantities, and it costs porting time. Stay with Xilinx.

### Suppliers for a Lithuanian buyer (checked 2026-11-23, prices from snapshots)

| Supplier | Entity / location | Notes |
|---|---|---|
| **Mouser** (mouser.lt) | Mouser Electronics Lithuania UAB, Konstitucijos pr. 15-88, Vilnius | Authorised AMD distributor. DDP to EU (duty and VAT included, no customs surprises). XC7A35T-1FTG256C seen in stock (~186–188 pcs, old snapshot); XC7A50T-1FTG256I about $61–67. Free shipping above a threshold. |
| DigiKey | US, ships DDP to the EU | Authorised. XC7A50T-1FTG256I 44 pcs (UK site). |
| Farnell (lt.farnell.com) / TME (tme.eu, Poland) | EU | Authorised (Farnell); TME ships from Poland, so no import. Check stock. |
| **LCSC / JLCPCB** | China | Cheapest: **XC7A50T-1FTG256I about $19** (JLCPCB 82 pcs, LCSC 37 pcs). Best if JLCPCB assembles the board anyway. Import VAT/duty depends on shipping method and the EU customs rules from July 2026; check the checkout and JLC's EU FAQ. |
| **Lemona (lemona.lt)** | UAB Lemona, Kaunas (Baltic electronics distributor) | **Checked live 2026-11-23, prices incl. 21% PVM, delivery 2026-11-27:** XC7A35T-1FTG256C **€43 incl. PVM** (user-confirmed; the listing showed €52.75 earlier); XC7A12T-1CPG238C €39.40 (no delivery date shown); XC7A12T-1CPG238I €45.40; XC7A25T-1CPG238C €50.55; XC7S25-2CSGA225C **€53.75**; XC7S25-1CSGA225I €56.15; XC7A12T-1CSG325C €53.90; XC7A35T-1CSG324C €66.05; XC7A50T-1FTG256I €90.25. Not available: XC7S25-1CSGA225C, all XC7S25 FTGB196, XC7A50T-1FTG256C. Local invoice; product titles match Farnell's catalogue, so probably sourced from Farnell. |
| UAB Eltechnika (anodas.lt) | Vilnius | Local shop with some Xilinx parts. Check stock. |
| ocean-components.lt, components-mart.lt, yic-electronics.lt, xicgd | Brokers with .lt sites | **Avoid for FPGAs**: not authorised AMD distributors, so a high risk of remarked or recycled parts. |

### Cheaper than the XC7A35T-1FTG256C (€43 at Lemona), checked 2026-11-23

| Part | Where / price | Tool | RAM | I/O, package | Fit for Test_v |
|---|---|---|---|---|---|
| **Efinix T20Q144C3** | DigiKey about **€10.3** (5,421 in stock); not at Lemona; Mouser price not found | Efinity | 1,044 kbit | 97, **LQFP-144, no BGA** | Fits without `uart_dump` (tight); comfortable with PSRAM |
| **Lattice LFE5U-25F-6BG256I** (ECP5) | **Lemona €30.25**; Mouser -8BG256C about $24; LCSC about $5–6 (low stock) | yosys + nextpnr (open source, mature) or Lattice Diamond (free licence) | 1,008 kbit (56 × 18 Kb) | 197, caBGA-256 **0.8 mm** | Est. 50 of 56 EBR without `uart_dump`; comfortable with PSRAM. Rails 1.1 V / 2.5 V / 3.3 V |
| XC7S15-2FTGB196C | Lemona €31.70 | Vivado | 10 BRAM | 100, 1.0 mm | Only with the optical frame in PSRAM, `uart_dump` removed and the thermal RAM shrunk to 5 blocks. Too tight to save €11 |
| XC7S6-1FTGB196C | Lemona €23.45 | Vivado | 5 BRAM | 100 | No |
| iCE40UP5K-SG48I | Lemona €15.50 | open source | 1 Mbit SPRAM, single port | **39 I/O**, QFN-48 | No: too few I/O |

## 2a. Memory on the board

For the chosen Efinix T20Q144:

| Memory | Required? | Part | Purpose |
|---|---|---|---|
| RAM inside the FPGA | yes | 204 × 5 Kb (1,044 kbit) | Thermal double buffer, Sobel line buffers, PSRAM FIFOs |
| **PSRAM** | **yes (recommended)** | **APS6404L-3SQR**, 8 MB QSPI, 3 V, SOP-8, about €2 | Optical frame buffer and room to grow (colour frame, double buffering). See 2b |
| **Configuration flash** | **yes** | **Winbond W25Q32JV** (32 Mbit, 3 V, SOP-8), or W25Q64JV | FPGA loads its bitstream from it at power-up (SPI active mode, address 0). The datasheet says two compressed T20 bitstreams fit in 16 Mbit, so 32 Mbit holds a bitstream, a fallback image and saved alignment settings. |

Configuration flash notes (T20 datasheet; details in Efinix AN006):
- Efinix has no restrictive "supported flash" list like Vivado; a standard 3 V SPI NOR flash such as the W25Q series works. Check AN006 for the exact pin hookup.
- The flash supply must equal the VCCIO of the configuration-pin bank: 3.3 V here.
- After power-up, CRESET_N is held low, then released to start loading from flash. Put a pull-up and a reset button on it.
- Programming: JTAG or SPI through Efinity Programmer with an FTDI USB chip (Efinix boards use FTDI parts; AN006 lists which). Put a header for it on the board.

## 2b. External memory

**Recommended and selected: 1 × APS6404L-3SQR (8 MB QSPI PSRAM, 3 V version, SOP-8, about €2).** Requirement: a few MB. Cheapest RAM that is easy to manufacture (SOP-8, 6 signals, no length matching) and easy to drive (SPI-like, simple state machine).

- Use the **3 V version (`-3SQR`)** so it can sit on a 3.3 V bank. The `-SQN` parts are 1.8 V and would need a 1.8 V bank.
- The 3 V version runs at 84 MHz for linear bursts. 4 bits × 84 MHz = 42 MB/s raw, about 35 MB/s usable.
- Keep each burst under the CS-low limit (tCEM, about 8 µs, check the datasheet), which is about 300 bytes per access. Stage data through small BRAM line FIFOs.
- If more bandwidth is needed later, add a second chip on its own 4 data lines with SCLK and CS shared (10 pins, about 70 MB/s).
- Pins: SCLK, CS#, SIO[3:0] (6). Put SCLK on a normal I/O pin and register all PSRAM I/O in the I/O cells (Interface Designer register option). Keep the traces short; place the PSRAM next to the FPGA.
- Add a 10 k pull-up on CS# so the PSRAM stays deselected while the FPGA is being configured.

### Options considered

Bandwidth needed for the optical frame: write 320×240 × about 30 fps ≈ 2.3 MB/s; read for VGA (one read per line) ≈ 4.6 MB/s. **About 7 MB/s in total.**

| Option | Size | Pins | Approx. cost | Difficulty | Notes |
|---|---|---|---|---|---|
| **QSPI PSRAM APS6404L** | 8 MB | 6 | about $2 | Easy | 84–144 MHz quad SPI, about 20–40 MB/s usable. Datasheet limits CS-low time (tCEM) for refresh, so use short bursts. SOP-8. **Recommended.** |
| HyperRAM (e.g. IS66WVH8M8) | 8 MB | 12 | about $3–4 | Medium | DDR at up to 166 MHz (≈300 MB/s); needs ODDR/IDDR. BGA-24 at 1.0 mm pitch. |
| Async SRAM (IS61WV51216) | 1 MB | about 38 | a few $ | Easiest controller | Too many pins for a 100-I/O package next to the cameras + VGA. |
| SDR SDRAM (W9825G6KH) | 32 MB | about 38 | about $1–2 | Medium | Same pin problem; refresh + bank logic. |
| DDR3 | 128 MB+ | about 50 | about $3 | Hard | MIG IP, VTT/VREF, length matching, 6-layer advised. Overkill. |

Porting checklist (Efinix T20):
- [ ] Register at efinixinc.com and get the free Efinity licence
- [ ] New Efinity project with the Test_v sources (`.v` files, no Xilinx IP)
- [ ] Replace `cam_xclk` (Xilinx MMCM) with a Trion PLL in Interface Designer: 100 MHz in, 25 MHz XCLK out
- [ ] Pin and I/O standard assignments in Interface Designer (replaces the XDC)
- [ ] Remove `ram_style` attributes; check RAM inference in the synthesis report
- [ ] Write the PSRAM controller and move `optical_frame_ram` into it; simulate with an APS6404L model
- [ ] Timing constraints (SDC): 100 MHz `clk`, 25 MHz `pclk` asynchronous
- [ ] Remove or shrink `uart_dump`

## 3. I/O requirements

### Required on the PCB (46 pins, T20Q144 has 97 GPIO)

| Group | Signals | Pins | Notes |
|---|---|---|---|
| System clock | `clk` | 1 | 100 MHz oscillator on a **PLL reference pin** (Q144: GPIOL_74_PLLIN0 / GPIOL_75_PLLIN1, GPIOR_76/77_PLLIN, or GPIOB_CLKP0) |
| Thermal-44 / MI48 | sclk, mosi, miso, cs_n, scl, sda, rst_n, drdy | 8 | SPI 8.33 MHz + I2C. I2C needs pull-ups |
| OV7670 | xclk, **pclk**, vsync, href, d[7:0], sioc, siod, reset, pwdn | 16 | **pclk must go to a global-clock GPIO** (Q144 has 6 global clock inputs; the datasheet clock tables list GPIOL_24…31 / GPIOR_120…127 across packages, so check which are bonded out in the Q144 pinout file). The Basys3 needed `CLOCK_DEDICATED_ROUTE FALSE` because its Pmod pin couldn't take a clock. SCCB needs pull-ups |
| PSRAM | sclk, cs#, sio[3:0] | 6 | Next to the FPGA, short traces |
| VGA | hsync, vsync, R[3:0], G[3:0], B[3:0] | 14 | Resistor-ladder DAC as on the Basys3 |
| UART | uart_tx | 1 | Frame dump at 921,600 baud; add a USB-UART chip (CH340) or a header |

The config flash uses the dedicated configuration pins (not counted above).

### Basys3 user interface (49 pins); decide what to keep

| Group | Pins | Plan |
|---|---|---|
| Buttons (btnC/U/D/L/R) | 5 | Keep: needed for alignment |
| Switches sw[15:0] | 16 | _TBD_: view, mirror, filter modes. Could shrink to a DIP switch or become UART commands |
| LEDs led[15:0] | 16 | _TBD_: debug status. Keep 4 to 8 or use test points |
| 7-segment (seg, dp, an) | 12 | _TBD_: shows alignment / firmware version. Could drop it and use UART |

## 4. Clocks

| Clock | Frequency | Source |
|---|---|---|
| System | 100 MHz | Oscillator |
| OV7670 XCLK | 25 MHz | Trion PLL output (was the Xilinx MMCM `cam_xclk`) |
| PSRAM SCLK | up to 84 MHz | PLL output |
| OV7670 PCLK | 25 MHz (input) | Camera; asynchronous to the system clock |
| VGA pixel | 25 MHz | Derived from the system clock |
| MI48 SPI | 8.33 MHz | Derived from the system clock |

## 5. Board-level requirements

For the Efinix T20Q144 (from the T20 datasheet, Tables 66 and 69 and the power-up section):

- **Power rails: only two.**
  - **1.2 V** (1.15–1.25 V): VCC core and VCCA_PLL (the PLL supply connects to VCC, with its own LC/ferrite filter). Any MIPI supply pins in the package also go to VCC.
  - **3.3 V**: all VCCIO banks, PSRAM, flash, cameras, oscillator.
  - **Sequence: 1.2 V first, then 3.3 V.** For example, drive the 3.3 V regulator's EN from the 1.2 V regulator's power-good. Ramp rate VCCIO/10 V/ms to 10 V/ms.
  - **The 1.2 V regulator cannot be fed from 3.3 V** (it could never come up first). Feed both regulators from 5 V: 5 V → 1.2 V, and 5 V → 3.3 V with EN on the 1.2 V power-good. Re-check the T20 datasheet power-up section: if holding CRESET_N low until both rails are good is enough, the EN chaining can go. Either way, hold CRESET_N low with a supervisor (or RC) until both rails are good.
  - Core inrush is only about 35 mA max. Use Efinity's Power Estimator for the running current; expect well under 0.5 W for the FPGA.
- **Configuration**: SPI active mode from the W25Q32JV; CRESET_N pull-up + reset button; config bank at 3.3 V (same as the flash).
- **Programming header**: JTAG/SPI header for an FTDI-based cable (FT232H/FT2232H breakout, about €10–15), or put an FTDI chip on the board. Check AN006 for the supported chips and wiring.
- **Camera connectors**: Thermal-44 and OV7670 module headers. Keep the OV7670 data and pclk traces short and of similar length.
- **Input power**: _TBD_ (USB-C 5 V → separate 1.2 V and 3.3 V regulators, see sequencing above).

### Layout and design improvements (agreed 2026-11-23)

1. **Cameras mounted rigidly on the PCB**, side by side, as close together as possible, facing the same way at a known spacing. Use keyed headers, fixed footprints and mounting holes. This keeps the fusion alignment offsets the same from board to board and over time; loose modules (the rotated OV7670) caused much of the alignment work.
2. **Thermal sensor away from heat sources.** Put the Thermal-44 on the far board edge from the regulators and the FPGA, and slot or cut back the ground copper around it. Board heating shifts the MI48 readings.
3. **Alignment settings in an I²C EEPROM (24C02, about €0.10)** on the existing MI48 I²C bus (EEPROM at 0x50; check the MI48 address doesn't clash). Easier than writing to the config flash from user logic.
4. **Programming and UART:** either one FT2232H on the board (channel A JTAG/SPI programming, channel B UART, about €5; check AN006 for the EEPROM/VID-PID needs) or, cheaper, a header for an FT232H breakout plus a CH340 for the UART.
5. **Oscillator:** consider 25 MHz plus the PLL instead of 100 MHz (cheaper, less EMI). Check the Trion PLL reference input range first.
6. **Trim the Basys3 UI:** drop the 7-segment display and the 16 switches (use UART commands or a 4-position DIP). Keep the 5 buttons and 4–6 LEDs, including **CDONE** and **power-good** LEDs. Route at least 20 spare GPIOs to a **Pmod-compatible header** for expansion.
7. **Signal integrity:**
   - 22–33 Ω series resistors at the source on XCLK, PCLK and PSRAM SCLK. Long clock lines to header-mounted modules ring and double-clock.
   - SCCB pull-ups on the PCB: many OV7670 modules have none.
   - 10 k pull-ups on PSRAM CS# and flash CS.
8. **Hand assembly:** use as few distinct passive values as possible (e.g. 4.7 k for every pull-up) and 0603 parts, which are easy to solder by hand.
9. **Test points** on 1.2 V, 3.3 V, CDONE, CRESET_N, PCLK and PSRAM SCLK.
10. **4 layers with an unbroken ground layer** under the QFP; no signals routed on the ground layer under the FPGA.

### Bill of materials sketch (not final)

| Part | Qty | Note |
|---|---|---|
| Efinix T20Q144C3 | 1 | about €10 |
| APS6404L-3SQR PSRAM | 1 | about €2 |
| W25Q32JV flash | 1 | well under €1 |
| 100 MHz (or 25 MHz + PLL) 3.3 V oscillator | 1 | to a PLLIN pin |
| 5 V → 1.2 V regulator, 5 V → 3.3 V regulator (with EN) | 2 | both fed from 5 V; 1.2 V comes up first |
| Reset supervisor (or RC) on CRESET_N | 1 | holds CRESET_N low until both rails are good |
| USB-C connector (+ CC resistors), CH340 USB-UART or FT2232H | 1–2 | FT2232H replaces both the CH340 and the programming cable |
| Programming header (FTDI cable) | 1 | not needed if the FT2232H is on the board |
| 24C02 I²C EEPROM | 1 | alignment settings, on the MI48 I²C bus |
| Camera headers (Thermal-44, OV7670), VGA connector + resistor DAC | 3 | cameras rigidly mounted, side by side |
| Pmod-compatible expansion header | 1 | spare GPIOs |
| Buttons, 4–6 LEDs (incl. CDONE, power-good), decoupling, pull-ups, series resistors, test points | ~50 | 0402/0603 passives, JLC basic values |

## 6. Open questions

- [x] FPGA and memory: Efinix T20Q144C3 + APS6404L-3SQR PSRAM (2026-11-23)
- [ ] What will the extra PSRAM space be used for (colour optical frame? double buffer? 640×480)? This sets the PSRAM bandwidth needed.

- [ ] Which UI items (switches / LEDs / 7-seg) stay on the board? Proposed: 5 buttons, 4–6 LEDs, optional 4-position DIP; drop the 7-segment display and the 16 switches.
- [ ] Is the 1.2 V-before-3.3 V sequencing strictly required, or is holding CRESET_N low enough? (T20 datasheet, power-up section)
- [ ] FT2232H on the board or an external programming cable + CH340?
- [ ] 25 MHz oscillator + PLL instead of 100 MHz? (check the PLL reference input range)
- [ ] Which Q144 pins are global-clock capable for `pclk`? (Q144 pinout file)
- [ ] Input power: USB-C or a barrel jack?
- [ ] Keep VGA, or move to another display (SPI LCD)? Changing the display changes the pin count and the BRAM budget.
- [x] Assembly: hand soldering, not JLCPCB assembly (2026-11-23). Prefer 0603 passives.
- [x] Store alignment settings: in a 24C02 I²C EEPROM on the MI48 bus, not the config flash (2026-11-23)
