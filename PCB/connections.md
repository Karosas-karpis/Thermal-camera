# Schematic connections

Living document: update it whenever a connection on the schematic changes.
Last updated: 2026-11-23.

FPGA: Efinix **T20Q144I4** (same pinout as T20Q144C3). Pin numbers below were read from the Altium symbol: check them against the symbol and the Efinix Q144 pinout file before the PCB is ordered.

## Sheet structure (hierarchical)

| Sheet | Contents |
|---|---|
| Top.SchDoc | Sheet symbols and the wires between them only |
| Power.SchDoc | USB-C, 1.2 V and 3.3 V regulators, sequencing, supervisor |
| FPGA.SchDoc | T20, power decoupling, ferrite beads, REF_RES, TEST_N, oscillator |
| Config.SchDoc | W25Q32JV, programming header, CRESET_N button, CDONE LED, CSI pull-up |
| Memory.SchDoc | 2× APS6404L-3SQR |
| Cameras.SchDoc | OV7670 header, Thermal-44 header, pull-ups, series resistors, 24C02 EEPROM |
| Video.SchDoc | VGA resistor DAC and connector |
| UI.SchDoc | Buttons, LEDs, DIP switch, CH340, Pmod header |

Rules:
- Net Identifier Scope = **Hierarchical** (Project Options → Options).
- Power nets (+3V3, +1V2, GND) use power ports: global, no sheet ports.
- Only signals that leave a sheet get a port. Port names must match exactly on both sheets.

## 1. FPGA power (FPGA.SchDoc)

| Net | FPGA pins | Count | Decoupling |
|---|---|---|---|
| **+1V2** (core) | VCC_1 … VCC_9 | 9 | 100 nF per pin (9×) + 2× 10 µF on the net |
| **+3V3** (I/O) | VCCIO1A, VCCIO1B, VCCIO1C_1D, VCCIO1E, VCCIO3A, VCCIO3B_3C, VCCIO3D, VCCIO3E, VCCIO4A_1, VCCIO4A_2, VCCIO4B_1, VCCIO4B_2 | 12 | 100 nF per pin (12×) + 4× 10 µF on the net (one per side of the chip) |
| **GND** | GND_1 … GND_16 | 16 | — |

All VCC pins on one net, all VCCIO pins on one net; each pin gets its own 100 nF to GND. Every capacitor goes from its power net to GND.

### PLL supplies (VCCA): one ferrite bead per pin, each on its own net

```
+1V2 ──[FB1]── 1V2_PLL_TL ── VCCA_TL (pin 2)   + 4.7 µF + 100 nF to GND
+1V2 ──[FB2]── 1V2_PLL_TR ── VCCA_TR (pin 107) + 4.7 µF + 100 nF to GND
+1V2 ──[FB3]── 1V2_PLL_BR ── VCCA_BR (pin 73)  + 4.7 µF + 100 nF to GND
```

- Bead: 0603, about 600 Ω at 100 MHz, DC rating ≥ a few hundred mA. No polarity.
- Bead pin 1 → +1V2; bead pin 2 → the VCCA net. The capacitors sit on the VCCA side of the bead.
- Three **different** net labels: the same label on all three would merge them and put the beads in parallel.
- PCB: bead + caps at that pin's corner; 100 nF closest to the pin (1–2 mm), then 4.7 µF, then the bead.
- Purpose: LC low-pass filter that keeps core switching noise out of the PLL (less jitter on XCLK and the PSRAM clock).

### Power-pin totals

24× 100 nF, 6× 10 µF, 3× 4.7 µF, 3× ferrite bead. 0603 parts (hand assembly).

### Open checks

- [ ] Bank 4 (GPIOB LVDS pins) accepts 3.3 V VCCIO (T20 datasheet). If not: a third rail, or leave bank 4 unused.
- [ ] No exposed pad on the Q144 package (Efinix package drawing). If there is one: GND with vias.
- [ ] Run ERC: no unconnected power pins (40 power pins in total).

## 2. Pins needed for the FPGA to start (verify against the T20 datasheet and AN006)

| Pin | Connection |
|---|---|
| REF_RES (36) | 12 kΩ 1% to GND |
| GPIOR_158_TEST_N (74) | 10 k pull-up to +3V3 (low = test mode) |
| CRESET_N (35) | 10 k pull-up to +3V3, reset button to GND, supervisor, programming header |
| CDONE (34) | 10 k pull-up to +3V3, LED, programming header |
| GPIOL_04_CSI (32) | 10 k pull-up to +3V3 (single FPGA) |
| GPIOL_05_CSO (33) | Not connected (No ERC marker) |
| GPIOL_69_CBSEL1 / GPIOL_70_CBSEL0 | Levels per AN006 for SPI active mode |

## 3. Configuration flash: W25Q32JV (Config.SchDoc)

| Port name | Flash pin | FPGA pin | Port I/O type | Extra |
|---|---|---|---|---|
| `CFG_SS_N` | 1 /CS | GPIOL_00_SS_N (31) | Bidirectional | 10 k pull-up to +3V3 |
| `CFG_CCK` | 6 CLK | GPIOL_01_CCK (30) | Bidirectional | |
| `CFG_CDI0` | 5 DI / IO0 | GPIOL_08_CDI0 (29) | Bidirectional | |
| `CFG_CDI1` | 2 DO / IO1 | GPIOL_09_CDI1 (28) | Bidirectional | |
| `CFG_CDI2` | 3 /WP / IO2 | GPIOL_12_CDI2 (20) | Bidirectional | 10 k pull-up to +3V3 |
| `CFG_CDI3` | 7 /HOLD / IO3 | GPIOL_13_CDI3 (19) | Bidirectional | 10 k pull-up to +3V3 |
| `CFG_CSI` | — | GPIOL_04_CSI (32) | Input | 10 k pull-up to +3V3 |
| `CRESET_N` | — | CRESET_N (35) | Bidirectional | pull-up, button, supervisor, header |
| `CDONE` | — | CDONE (34) | Bidirectional | pull-up, LED, header |
| — | 8 VCC | — | +3V3 power port | 100 nF to GND at pin 8 |
| — | 4 GND | — | GND power port | |

- Bank 1A must be 3.3 V (same as the flash).
- IO2/IO3 wired to CDI2/CDI3 allows x4 configuration; the pull-ups keep /WP and /HOLD high in x1 mode.
- Ports are bidirectional because the programming header also drives these lines.
- After configuration these pins are normal GPIO, so the design can read/write the flash.
- **Programming header:** CCK, CDI0, CDI1, SS_N, CRESET_N, CDONE, 3V3 (sense), GND.

## 4. PSRAM: 2× APS6404L-3SQR, one 8-bit bus (Memory.SchDoc)

Pins: 10 adjacent pins on the top-right edge of bank 3A.

| Port name | FPGA pin | PSRAM A | PSRAM B | Port I/O type |
|---|---|---|---|---|
| `PS_D0` | GPIOR_88_CDI28 (109) | 5 SIO0 | — | Bidirectional |
| `PS_D1` | GPIOR_87_CDI29 (110) | 2 SIO1 | — | Bidirectional |
| `PS_D2` | GPIOR_85 (111) | 3 SIO2 | — | Bidirectional |
| `PS_D3` | GPIOR_84 (112) | 7 SIO3 | — | Bidirectional |
| `PS_SCLK` | GPIOR_83 (113) | 6 SCLK | 6 SCLK | Input |
| `PS_CS_N` | GPIOR_82 (114) | 1 CE# | 1 CE# | Input |
| `PS_D4` | GPIOR_81_MREFCLK (115) | — | 5 SIO0 | Bidirectional |
| `PS_D5` | GPIOR_80 (116) | — | 2 SIO1 | Bidirectional |
| `PS_D6` | GPIOR_79_EXTFB1_CDI31 (117) | — | 3 SIO2 | Bidirectional |
| `PS_D7` | GPIOR_78_EXTFB0_CDI30 (118) | — | 7 SIO3 | Bidirectional |

Optional: a bus port `PS_D[7..0]`, split on the Memory sheet into net labels `PS_D0`…`PS_D7`.

### Supporting parts

```
+3V3 ──┬── pin 8 VDD (A) ── 100 nF to GND at pin 8
       ├── pin 8 VDD (B) ── 100 nF to GND at pin 8
       ├── 4.7 µF to GND, shared, between the chips (optional)
       └─[10k]── PS_CS_N            (CE# held high at power-up and during FPGA configuration)
GND ────── pin 4 VSS (A and B)

FPGA PS_SCLK ─[33 Ω]── SCLK (A) ── SCLK (B)   resistor within ~5 mm of the FPGA pin, daisy-chain route
```

- **VDD** = +3V3 (2.7–3.6 V), **VSS** = GND.
- **CE# pull-up:** the PSRAM needs CE# high during power-up (~150 µs init); FPGA pins float while it configures.
- **SCLK series resistor:** source termination against ringing / double clocking. Start with 33 Ω (22 Ω if the edges are slow; 0 Ω if not needed). Also lower the drive strength in Interface Designer.
- Data lines: no series resistors if < ~30 mm.
- **Never swap data lines** between SIO pins: commands and addresses travel on SIO0–3. Swap FPGA pins instead and update Interface Designer.
- Both chips right next to the FPGA; traces < ~20–30 mm; no length matching at 50 MHz.
- Pin-compatible alternatives: LY68L6400SLIT, ESP-PSRAM64H.
- Controller (Verilog, not PCB): after power-up wait ~150 µs, send 66h + 99h (reset), then 35h (enter quad mode). Max CS-low time (tCEM) ~8 µs: about 200 bytes per burst at 50 MHz.
- Planned use: 640×480 RGB332 or grayscale at 50 MHz on the 8-bit bus (~28 MB/s of ~46 MB/s usable).
