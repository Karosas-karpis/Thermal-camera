# Schematic connections

Nets, pins and port names per sheet. Last updated 2026-12-03 (checked against a netlist rebuilt from the `.SchDoc` files; project compiles with no errors).

FPGA: Lattice LFE5U-25F-6TG144C (TQFP-144). Pin numbers and pad names come from Lattice FPGA-SC-02033 (ECP5U-25 pinout, TQFP144 column), saved next to this file as `FPGA-SC-02033-ECP5U-25-Pinout.csv`. Check the Altium symbol against that file before ordering the PCB.

## Sheets

| Sheet | Contents |
|---|---|
| TOP.SchDoc | 8 sheet symbols joined by signal harnesses (`CLK25` by a wire); see HIERARCHY.md |
| Power.SchDoc | USB-C (power + D+/D-), ESD, 3.3 V and 1.1 V bucks, 2.5 V LDO, sequencing, SB1, test pads TP4-TP6 |
| FPGA.SchDoc | LFE5U-25F, decoupling, VCCAUX bead FB1, test pads TP1-TP3 (INITN, DONE, PROGRAMN) and TP10 (+1V1) |
| clock.SchDoc | 25 MHz oscillator Y1, FB3, R27 33 Ω, port `CLK25` |
| Config_prog.SchDoc | Both AT25SF321B flashes (IC5 FPGA config, IC4 RP2040 boot), CFG straps, PROGRAMN button, BOOTSEL button, INITN, DONE LED, JTAG pull-ups, 2x3 JTAG header J5 |
| MCU.SchDoc | RP2040 USB programmer/UART with its crystal, status LED (LED2), SWD/RUN test pads, the aux bus series resistors (section 3a). The ADC rail-monitor dividers are not drawn |
| Memory.SchDoc | W956A8MBYA5I HyperRAM |
| Cameras.SchDoc | OV7670 header J4 and Thermal-44 header J3 (2x12 sockets), pull-ups, series resistors, FB2. No 24C02 EEPROM |
| Video.SchDoc | VGA resistor DAC and HD-15 connector (harness `VGA`), GND test pad TP7 |

UI_Control.SchDoc (buttons, LEDs, Pmod header) was removed from the project on 2026-12-02. Its pins are now spare (section 5).

Rules:
- Net Identifier Scope = Hierarchical (Project Options > Options).
- Power nets (+5V, +3V3, +2V5, +1V1, GND) use power ports, never sheet ports.
- Only signals that leave a sheet get a port, with the same name on both sheets. Keep the names already drawn. Top-sheet work is in [HIERARCHY.md](HIERARCHY.md).

## 0. Power (Power.SchDoc)

Two TLV62569PDDCR bucks from +5V: IC2 makes +3V3, IC3 makes +1V1. Pinout (SOT-23-6): 1 EN, 2 GND, 3 SW, 4 VIN, 5 PG, 6 FB.

| Pin / part | IC2 (+3V3), starts first | IC3 (+1V1) |
|---|---|---|
| 4 VIN | +5V, 10 µF to GND at the pin | same |
| 2 GND | GND | GND |
| 3 SW | inductor only (2.2 µH shielded) | same |
| Inductor out | +3V3, 10 µF to GND | +1V1, 10 µF to GND |
| Upper FB resistor (output to FB) | R4 453 k | R7 84.5 k |
| C across the upper resistor | C36 6.8 pF | C39 6.8 pF |
| Lower FB resistor (FB to GND) | R5 100 k | R8 100 k |
| 1 EN | R6 10 k to +5V | `PG_+3V3` |
| 5 PG | `PG_+3V3`, R3 100 k to +3V3 | not connected (No ERC) |
| Output to rail | direct (test pad TP5) | through solder bridge **SB1** to +1V1 (test pad TP10 on the FPGA side) |

IC6, TLV75525PDBVR (SOT-23-5, fixed 2.5 V, footprint `SOT95P280X145-5N`; pins 1 IN, 2 GND, 3 EN, 4 NC, 5 OUT): IN = +3V3, EN tied to IN, OUT = +2V5 (test pad TP6), C41 1 µF at IN, C42 1 µF at OUT. FB1 then feeds `+2V5_AUX`: leaving FB1 off works as the bring-up bridge for VCCAUX. Test pad TP4 on +5V.

- V_OUT = 0.6 V x (1 + upper/lower). IC2: 453 k / 100 k = 3.32 V. IC3: 84.5 k / 100 k gives 1.107 V (limits 1.045-1.155 V), closer to the 1.10 V centre than 82 k.
- SW only goes to the inductor. The output rail is the other end of the inductor.
- `PG_+3V3` is the sequencing link: IC2's PG holds IC3 off until 3.3 V is above 95 %. The ECP5 wants VCCIO before or together with VCC and VCCAUX. PG is open drain, so the 100 k pull-up is required. It goes to +3V3 (the rail being watched), so no divider is needed: the pin never sees more than 3.3 V, and while +3V3 is down the pull-up gives 0 V, which also holds IC3 off.
- IC6 runs from +3V3, so 2.5 V comes up with 3.3 V.
- **SB1 (+1V1 bring-up bridge)**: sits between IC3's output (L2, C38, R7) and the FPGA VCC pins. The feedback divider is on the regulator side, so with SB1 open IC3 still regulates and 1.1 V can be measured at C38/SB1 before the FPGA ever sees it. Close SB1 only after it reads 1.05-1.15 V. SB1 carries the whole core current (up to ~1 A): wide pads.
- No bridge on +3V3: check it (TP5) on the bare board, before the FPGA, RP2040 and HyperRAM are soldered.
### USB-C input (Power.SchDoc)

Receptacle J1: GCT USB4110-GF-A (USB 2.0, 16 pins + 4 shell pins), SamacSys symbol and footprint `USB4110GFA` (replaced 2026-12-03). The symbol has separate pins A1, A12, B1, B12 (GND), A4/A9/B4/B9 (VBUS) and MP1-MP4 (shell); all are wired.

```
J1 VBUS --+-- D2 USBLC6-4SC6 pin 5 (Vbus)
  (net VBUS)
          |
         F1 PTC 0.5 A hold
          |
  (+5V) --+-- D3 TVS SMF5.0A (cathode +5V) --+-- C46 10 µF ceramic (47 µF electrolytic later, see below) --+-- regulators
J1 D+ (A6+B6) -- D2 pin 1 (I/O1) -- USB_DP --> harness USB_Data to MCU (27 Ω, RP2040 pin 47)
J1 D- (A7+B7) -- D2 pin 3 (I/O2) -- USB_DN --> harness USB_Data to MCU (27 Ω, RP2040 pin 46)
J1 CC1 -- D2 pin 6 (I/O4), R9 5.1 k to GND
J1 CC2 -- D2 pin 4 (I/O3), R10 5.1 k to GND
J1 SBU1 (A8), SBU2 (B8) -- open (No ERC)
J1 GND (A1, A12, B1, B12), shell (MP1-MP4) -- GND (drawn)
```

| Ref | Part (check Mouser stock) | Why |
|---|---|---|
| F1 | Bourns MF-MSMF050-2 (1812, 0.5 A hold, ~1 A trip) | Limits a short on the board to what the USB port is allowed to give. Drop is ~0.15-0.3 V at 300 mA, fine for the 2.5 V minimum input of the bucks. |
| D3 | Littelfuse SMF5.0A (SOD-123FL, 5.0 V standoff, 6.4 V breakdown) | Clamps ESD and surges on VBUS. Placed **after** the fuse: with a faulty charger (9-12 V) the TVS conducts hard and trips the PTC, instead of burning itself. |
| C46 | 10 µF ceramic now. **Note:** planned upgrade to a 47 µF, 10-16 V aluminium electrolytic (SMD) if the BOM allows | Damps hot-plug ringing (see below). Its ESR is what does the work, so a ceramic of the same value does not replace it. |
| D2 | ST USBLC6-4SC6 (SOT-23-6), 4 separate channels | ESD on D+, D-, CC1 and CC2. ~3.5 pF, fine for 12 Mbit/s. Pin 5 on VBUS (connector side), pin 2 GND. Place it at J1; the ESD current should not travel along the board first. Not interchangeable with the USBLC6-2SC6: the -2 has pins 1/6 and 3/4 joined inside, which would short D+ to CC1 and D- to CC2 on this footprint. |

Why the bulk capacitor matters:
- The cable is ~0.5-1 µH. With only ceramic capacitance at the input, plugging in makes an LC circuit with almost no damping, and VBUS can briefly overshoot towards 2 x 5 V.
- The TLV62569 and TLV75525 are rated 6 V absolute maximum. The TVS only starts at 6.4 V and clamps at ~9 V, so it does not protect against this; the damping does.
- USB 2.0 asks for at most 10 µF at plug-in to limit inrush. 47 µF plus the regulator capacitors is above that; hosts tolerate it on a board like this.
- Current state: only ceramics on +5V (C46 + C37 + C40, 30 µF nominal). This is the undamped case above. Leave room in the layout (e.g. an SMD electrolytic footprint next to C46) so the 47 µF can be added without a respin. Check VBUS with a scope at the first plug-in: if the peak stays under ~6 V, the ceramic-only version is fine.

Notes:
- CC: separate 5.1 k on CC1 and CC2, as drawn. Sharing one resistor breaks C-to-C cables. With Rd only, a Type-C source gives 5 V at the default current (500 mA from a USB 2.0 port), which covers the estimated < 300 mA at 5 V.
- D+/D-: short, side-by-side pair, no stubs except the A/B join under the connector. Full speed needs no 90 Ω impedance control at this length. The 27 Ω resistors sit at the RP2040 (section 3a).
- Shield to GND directly is fine for a bench board without a metal case. Optional: footprint for 1 MΩ parallel 4.7 nF instead, if EMC testing ever matters.
- Upgrade (~$1 instead of ~$0.30): an eFuse with overvoltage cutoff (TI TPS259xx family) replaces F1 and D2 and actually cuts off at ~6 V.


## 1. FPGA power (FPGA.SchDoc)

| Net | FPGA pins | Count | Decoupling |
|---|---|---|---|
| +1V1 (VCC, core) | 20, 29, 38, 66, 83, 130 | 6 | 100 nF per pin + 3x 10 µF |
| `+2V5_AUX` (VCCAUX) | 17, 53, 96, 132 | 4 | 100 nF per pin + 10 µF, after the bead |
| +3V3 (VCCIO) | VCCIO0 137, VCCIO1 122, VCCIO2 100, VCCIO3 70 and 86, VCCIO6 16 and 36, VCCIO7 9, VCCIO8 43 | 9 | 100 nF per pin + 10 µF per bank (7) |
| GND | 8, 15, 21, 32 (VSSIO6), 42, 65, 75, 85, 87, 101, 123, 129, 131, 138 | 14 | - |
| NC | 109, 144 | 2 | leave open |

VCCAUX filter:

```
+2V5 --[FB1 120 Ω @ 100 MHz]-- +2V5_AUX -- VCCAUX pins 17, 53, 96, 132
                                  +-- 10 µF to GND
                                  +-- 100 nF at each pin
```

- The capacitors go on the VCCAUX side of the bead.
- VCCAUX powers the differential and referenced input buffers and is watched by the power-on reset (≥ 2.0 V). The bead and values follow TN-02038 table 3.1.
- The PLLs run from VCC (1.1 V) through an internal filter, not from VCCAUX (TN-02077 section 3). Keep the 1.1 V decoupling close to the pins; that rail's ripple is what turns into clock jitter.
- No VCCA, VCCHRX, VCCHTX or VCCAUXA on the LFE5U: those are transceiver supplies on LFE5UM parts only.
- Layout: 100 nF within 1-2 mm of each pin, on the bottom side under the TQFP.
- All VCCIO pins must be connected, even if a bank were unused.

Totals: 19x 100 nF, 11x 10 µF (3 VCC, 1 VCCAUX, 7 VCCIO), 1 bead, all 0603.

Checks:
- [ ] Exposed pad on the TQFP-144? (Lattice package drawing.) If so, GND with vias.
- [ ] ERC: no unconnected power pins (33 in total: 6 VCC, 4 VCCAUX, 9 VCCIO, 14 GND).

## 2. Configuration pins (Config_prog.SchDoc)

Source: FPGA-TN-02038 (ECP5 hardware checklist) tables 6.1-6.3. All pull-ups go to +3V3 (= VCCIO8).

| Pin | Name | Connection | Why |
|---|---|---|---|
| 62 | CFG_0 | GND (via harness `CFG` to Config_prog) | CFG[2:0] = 010 = Master SPI: the FPGA reads the flash itself |
| 59 | CFG_1 | R56 4.7 k pull-up | |
| 58 | CFG_2 | GND | |
| 57 | PROGRAMN | R33 4.7 k pull-up, S1 button to GND, test pad TP3 | Low = start a new configuration. Replaces the T20 supervisor and CRESET_N. |
| 55 | INITN | R34 4.7 k pull-up, test pad TP1 | Low during initialisation; low after configuration = CRC error |
| 56 | DONE | R25 4.7 k pull-up; LED1: +3V3, R24 1 k, LED1, DONE. Test pad TP2. | High = configured. LED1 is on while configuring or if it failed, off when done (intended). The other way round (LED from DONE to GND) would clamp DONE at the LED's ~1.8 V, below the 2.0 V input-high level, and the FPGA could never finish its start-up. |
| 54 | CCLK / MCLK | to flash CLK through 33 Ω near the FPGA; 1 k pull-up | FPGA drives the flash clock in Master SPI |
| 49 | PB15A, CSSPIN | to flash /CS; 4.7-10 k pull-up near the flash | Flash chip select |
| 47 | PB11B, MOSI/D0 | to flash DI/IO0 | |
| 46 | PB11A, MISO/D1 | to flash DO/IO1 | Also the second data line in dual SPI |
| 63 | TCK | R26 4.7 k pull-down; RP2040 GPIO18 (R37 100 Ω); J5 pin 3 | |
| 61 | TDI | R31 4.7 k pull-up; RP2040 GPIO16 (R39 100 Ω); J5 pin 4 | |
| 64 | TMS | R30 4.7 k pull-up; RP2040 GPIO19 (R38 100 Ω); J5 pin 6 | |
| 60 | TDO | R32 4.7 k pull-up; RP2040 GPIO17 (R40 100 Ω); J5 pin 5 | |

- No supervisor: the internal power-on reset waits for VCC ≥ 0.9 V, VCCAUX ≥ 2.0 V and VCCIO8 ≥ 0.95 V.
- JTAG pins run at VCCIO8 (3.3 V).
- Bank 8's other dual-purpose pins (39, 40, 41, 44, 45, 48, 50, 51, 52) are user I/O after configuration. Use them for non-critical signals only.
- Don't drive FPGA pins before VCCIO is up: current flows through the ESD diodes into the rail. This happens easily with an external JTAG adapter still plugged in on an unpowered board. The on-board RP2040 is safe: it runs from the board +3V3.
- PROGRAMN, DONE and INITN also go to the RP2040 (section 3a): PROGRAMN through R41 1 k (fitted; the firmware drives GPIO20 open-drain), DONE and INITN as sense inputs.

## 3. Configuration flash (Config_prog.SchDoc)

Harness `FPGA_FLASH` (FPGA.SchDoc ↔ Config_prog.SchDoc), 2026-12-02. Replaces the old ports `CCLK/MCLK`, `PB15A / CSSPIN`, `PB11B / MOSI`, `PB11A / MISO`.

| Harness entry / net | Flash pin | FPGA pin | Extra |
|---|---|---|---|
| `FPGA_FLASH_CS_N` | 1 /CS | 49 (PB15A, CSSPIN) | 10 k pull-up near the flash |
| `FPGA_FLASH_CLK` | 6 SCK | 54 (CCLK/MCLK) | 33 Ω near the FPGA, 1 k pull-up |
| `FPGA_FLASH_MOSI` | 5 SI/IO0 | 47 (PB11B, MOSI/D0) | |
| `FPGA_FLASH_MISO` | 2 SO/IO1 | 46 (PB11A, MISO/D1) | |
| `FPGA_FLASH_WP_N` (local) | 3 /WP/IO2 | - | 10 k pull-up |
| `FPGA_FLASH_HOLD_N` (local) | 7 /HOLD/IO3 | - | 10 k pull-up |
| - | 8 VCC | - | +3V3, 100 nF at pin 8 |
| - | 4 GND | - | GND |

- Part (as drawn, IC5): **AT25SF321B-SSHB-T** (Renesas/Adesto), 32 Mbit, 3 V, SOIC-8 150 mil, footprint `SOIC127P600X175-8N`. Same pinout as the W25Q32JV it replaced. Supports the dual-output read (3Bh) the ECP5 uses in dual SPI boot.
- Order 3 (FPGA config flash, RP2040 boot flash, one spare). The earlier choice, W25Q32JVSNIM, is End of Life at Mouser and also fits the footprint.
- The TQFP-144 doesn't support quad SPI boot (TN-02038 table 6.3 note 2), so IO2/IO3 aren't wired to the FPGA. Dual SPI uses DI and DO.
- The four flash signals cross sheets in the `FPGA_FLASH` harness. Put a net label with the entry name on each wire next to the entry, on both sheets, so the PCB nets get these names.
- Pins 46, 47, 49 and 54 belong to this flash only. The RP2040 link uses other bank 8 pins (section 5, Spare).
- After configuration pins 46, 47 and 49 are normal I/O, so the design can read the flash (e.g. a second image or stored data).

## 3a. USB programmer and UART: RP2040 with pico-dirtyJtag (MCU.SchDoc)

Replaces the FT231XS-R (2026-12-02: no stock at Mouser, backorder not possible). Decision and reasons in REQUIREMENTS.md section 7.

Raspberry Pi RP2040 (QFN-56, 7 x 7 mm, 0.4 mm pitch, ground pad) running the open-source [pico-dirtyJtag](https://github.com/phdussud/pico-dirtyJtag) firmware (MIT). The PC sees one USB device with three functions: a DirtyJTAG JTAG interface (openFPGALoader `-c dirtyJtag`, UrJTAG `cable dirtyjtag`) and two COM ports (USB-UART bridges). JTAG and UART work at the same time.

### RP2040 connection guide (U3, Raspberry Pi SC0914 = RP2040; SC091413 = 13" reel, SC0914(7) = 7" reel, same chip)

Sources, checked 2026-12-02: RP2040 Datasheet (pin list, section 5.5; reset states; ADC_AVDD section 2.9.5) and "Hardware design with RP2040" (minimal design, chapter 2). GPIO numbers follow pico-dirtyJtag's default Pico pinout where possible, so the firmware change is one new `BOARD_TYPE` in `dirtyJtagConfig.h`.

Every package pin (QFN-56; pin 57 = ground pad):

| Pin | Name | Connection |
|---|---|---|
| 1 | IOVDD | +3V3, 100 nF |
| 2 | GPIO0 | `RP_D0` via R58 100 Ω → FPGA 3 (bank 7), aux bus data, bidirectional |
| 3 | GPIO1 | `RP_D1` via R59 100 Ω → FPGA 4 (bank 7) |
| 4 | GPIO2 | `RP_D2` via R60 100 Ω → FPGA 5 (bank 7) |
| 5 | GPIO3 | `RP_D3` via R61 100 Ω → FPGA 6 (bank 7) |
| 6 | GPIO4 (UART1 TX) | `UART2_RX` (into the FPGA, bank 8 pool) |
| 7 | GPIO5 (UART1 RX) | `UART2_TX` (out of the FPGA, bank 8 pool) |
| 8 | GPIO6 | `RP_CLK` → FPGA 7 (bank 7), aux bus clock, driven by the RP2040 |
| 9 | GPIO7 | `RP_STB` → FPGA 10 (bank 7), aux bus strobe/direction |
| 10 | IOVDD | +3V3, 100 nF |
| 11 | GPIO8 (SPI1 RX) | `RP_SPI_MISO` (FPGA → RP2040, bank 8 pool) |
| 12 | GPIO9 (SPI1 CSn) | `RP_SPI_CS_N` → FPGA 48, R57 10 k pull-up to +3V3 (see below) |
| 13 | GPIO10 (SPI1 SCK) | `RP_SPI_SCK` (bank 8 pool) |
| 14 | GPIO11 (SPI1 TX) | `RP_SPI_MOSI` (RP2040 → FPGA, bank 8 pool) |
| 15 | GPIO12 (UART0 TX) | `UART_RX` (into the FPGA, bank 7) |
| 16 | GPIO13 (UART0 RX) | `UART_TX` (out of the FPGA, bank 7) |
| 17 | GPIO14 | `RP_IRQ` ← FPGA 12 (bank 7), FPGA → RP2040 interrupt (frame ready) |
| 18 | GPIO15 | `RP_SPARE` ↔ FPGA 13 (bank 7), spare |
| 19 | TESTEN | GND (factory test pin) |
| 20 | XIN | crystal pin 1; 15 pF C0G to GND |
| 21 | XOUT | 1 k in series to crystal pin 3; 15 pF C0G to GND on the crystal side of the 1 k |
| 22 | IOVDD | +3V3, 100 nF |
| 23 | DVDD | from VREG_VOUT (pin 45), 100 nF; test pad TP13 on `RP_DVDD_1v1` |
| 24 | SWCLK | test pad TP14 (internal pull-up) |
| 25 | SWD | test pad TP15 (internal pull-up) |
| 26 | RUN | test pad TP11 (short to a GND pad to reset the RP2040). Internal pull-up |
| 27 | GPIO16 (TDI) | FPGA TDI (61) through 100 Ω |
| 28 | GPIO17 (TDO) | FPGA TDO (60) through 100 Ω |
| 29 | GPIO18 (TCK) | FPGA TCK (63) through 100 Ω |
| 30 | GPIO19 (TMS) | FPGA TMS (64) through 100 Ω |
| 31 | GPIO20 (DirtyJTAG RST) | `PROGRAMN` (57) through R41 1 k, fitted. Firmware must drive it **open-drain** (watch_out_for.md) |
| 32 | GPIO21 (TRST) | open (the ECP5 has no TRST) |
| 33 | IOVDD | +3V3, 100 nF |
| 34 | GPIO22 | `DONE` (56), sense input |
| 35 | GPIO23 | `INITN` (55), sense input |
| 36 | GPIO24 | open |
| 37 | GPIO25 | status LED: R62 1 k, LED2, GND (pico-dirtyJtag blinks it on traffic) |
| 38 | GPIO26 / ADC0 | open (planned: +1V1 through 1 k, 100 nF; not drawn) |
| 39 | GPIO27 / ADC1 | open (planned: +2V5 through 1 k, 100 nF; not drawn) |
| 40 | GPIO28 / ADC2 | open (planned: +5V through 10 k / 10 k, 100 nF; not drawn) |
| 41 | GPIO29 / ADC3 | open |
| 42 | IOVDD | +3V3, 100 nF |
| 43 | ADC_AVDD | +3V3, 100 nF close to the pin |
| 44 | VREG_VIN | +3V3, 1 µF close to the pin |
| 45 | VREG_VOUT | 1 µF close to the pin; to DVDD pins 23 and 50 |
| 46 | USB_DM | 27 Ω (close to the chip) to `USB_DN` |
| 47 | USB_DP | 27 Ω (close to the chip) to `USB_DP` |
| 48 | USB_VDD | +3V3, 100 nF (the design guide shares one 100 nF between pins 48 and 49 when space is short) |
| 49 | IOVDD | +3V3, 100 nF |
| 50 | DVDD | from VREG_VOUT, 100 nF |
| 51 | QSPI_SD3 | boot flash pin 7 (/HOLD/IO3) |
| 52 | QSPI_SCLK | boot flash pin 6 (CLK) |
| 53 | QSPI_SD0 | boot flash pin 5 (DI/IO0) |
| 54 | QSPI_SD2 | boot flash pin 3 (/WP/IO2) |
| 55 | QSPI_SD1 | boot flash pin 2 (DO/IO1) |
| 56 | QSPI_SS | boot flash pin 1 (/CS); BOOTSEL: 1 k then button to GND; 10 k pull-up to +3V3 **not fitted** (footprint only) |
| 57 | GND pad | GND, several vias |

Boot flash (IC4, AT25SF321B-SSHB-T, the same part as the FPGA config flash; on Config_prog.SchDoc, harness `QSPI`): pin 8 VCC to +3V3 with 100 nF, pin 4 GND. All four data lines go to the RP2040; no pull-ups on /WP and /HOLD (the RP2040 drives them as IO2/IO3 in quad mode).

**boot2 for this flash:** the RP2040 boot ROM copies a 256-byte second stage (boot2) from the flash, which switches the flash into quad XIP mode. Part of that is setting the flash's QE (quad enable) status bit, and vendors do that with different commands. The Pico SDK default `boot2_w25q080` does it the Winbond way and may not work on the AT25SF321B, and then the RP2040 never runs the firmware. Build with `PICO_DEFAULT_BOOT_STAGE2=boot2_generic_03h` (plain 03h reads, works with any SPI flash, slower; fine for pico-dirtyJtag) or `boot2_at25sf128a`. The UF2 bootloader (BOOTSEL) lives in ROM, so a wrong boot2 is never a brick: hold BOOTSEL and reflash.

Crystal (Y2, ABRACON ABM8-272-T3, 3.2 x 2.5 mm, 4 pads): pins 1 and 3 are the crystal, pins 2 and 4 to GND.

Support parts in one place: 100 nF on each supply pin (C51-C61), C50/C62 1 µF (VREG_VOUT, VREG_VIN), C49/C53 15 pF C0G, R28 1 k (XOUT), R35/R36 27 Ω, R17 1 k + S2 (BOOTSEL), R29 10 k DNF (QSPI_SS), R62 1 k + LED2 (GPIO25), R57 10 k (`RP_SPI_CS_N` pull-up), R58-R61 100 Ω (aux bus data).

Why the less obvious parts:
- **Crystal: use exactly the ABM8-272-T3, 15 pF and 1 k.** The design guide's numbers: the crystal wants 10 pF load; two 15 pF in series give 7.5 pF, plus about 3 pF from traces and pins, gives about 10.5 pF. The crystal's ESR is at most 50 Ω, and the 1 k on XOUT limits the drive so the crystal isn't over-driven at 3.3 V. Raspberry Pi says any other crystal or values need temperature testing. A wrong crystal starts slowly or not at all, and USB then fails to enumerate. Keep XIN/XOUT traces short: their capacitance is part of the 10 pF.
- **27 Ω on D+/D-, at the chip**: the design guide requires them to meet the USB impedance spec; the pull-ups that tell the PC "full-speed device" are inside the RP2040. The guide also asks for a solid ground under the D+/D- pair. With your 4-layer board and a short connector-to-chip distance this is easy.
- **BOOTSEL (1 k + button on QSPI_SS)**: the boot ROM reads QSPI_SS at start-up; low means "start as a USB drive" instead of running the flash. The 1 k lets the RP2040 drive the line normally even while the button is pressed. Place the 1 k and the 10 k footprint next to the flash, not the RP2040 (design guide).
- **10 k pull-up on QSPI_SS, not fitted**: the flash needs /CS high while it powers up. The RP2040's internal pull-up normally does this, but for a moment at switch-on the pin state isn't guaranteed. Raspberry Pi found the external resistor unnecessary with their Winbond flash and leave it unfitted; the footprint is there in case.
- **Ground pad**: the RP2040's pad is smaller than most QFN-56 pads, and standard CAD footprints can be wrong. Use the footprint from the datasheet (section 5.1.2), not a generic one. The small pad also leaves room to route between the pad and the pins, and makes hot-air soldering easier.
- **Fault-tolerant GPIOs**: GPIO0-25 are "FT": very little current flows into them below 3.63 V even when the RP2040 is unpowered. So the FPGA driving `UART_RX`/`TDO` into an unpowered RP2040 doesn't back-power it. **GPIO26-29 (the ADC pins) are not FT**: they have a diode to IOVDD. Here that's harmless, because +3V3 starts first and +2V5/+1V1 come after it; only the +5V divider can push ~0.4 mA into the +3V3 rail during its ramp. Don't connect anything to these pins that can be up while +3V3 is down.
- **ADC reference**: the RP2040 ADC has no internal reference; it measures against ADC_AVDD (+3V3). So +3V3 can't be measured (it would always read full scale), and the other rails are only as accurate as +3V3 (±2-3 %). Good enough to see a rail missing or sagging. The RP2040 also has an internal temperature sensor (ADC4) for free.
- **PROGRAMN from GPIO20**: lets the PC restart FPGA configuration. Risk: a push-pull GPIO20 driving low holds the FPGA in reset; R33 can't overpower it. Decision (2026-12-03): R41 is fitted and the custom firmware drives `PIN_RST` open-drain (output 0 for low, input otherwise, R33 pulls high). Never flash the stock Pico `.uf2` with R41 fitted. The 1 k also protects the GPIO if S1 is pressed while the pin drives. Details in watch_out_for.md.
- **R57, 10 k pull-up on `RP_SPI_CS_N`**: every RP2040 GPIO starts with a weak pull-down, and the stock firmware never touches GPIO9. FPGA pin 48 is also the ECP5's slave-SPI chip select (SN/CSN), so without the pull-up the FPGA would see "slave SPI selected" for as long as the RP2040 leaves the pin alone. The 10 k wins over the ~50-80 k pull-down.
- **DONE/INITN sense, SPI link, aux bus**: not used by stock pico-dirtyJtag. They cost a few traces and make later firmware features possible (REQUIREMENTS.md section 7).

Aux bus RP2040 ↔ FPGA (added 2026-12-03), 8 lines in harness `RPi_Link`:
- `RP_D0`-`RP_D3` on GPIO0-3: PIO `in`/`out` instructions move a group of **consecutive** GPIO numbers, so the data lines must be GPIO0-3 in order. The FPGA side can be swapped freely at layout.
- `RP_CLK` (GPIO6) is driven by the RP2040. The FPGA samples it in the 100 MHz domain (2-flip-flop synchroniser + edge detect), so it needs no clock pin. Keep it at 25 MHz or below.
- `RP_STB` (GPIO7): frame/direction strobe. `RP_IRQ` (GPIO14): FPGA tells the RP2040 that a frame is ready, so the RP2040 waits on an edge instead of polling. `RP_SPARE` (GPIO15): unassigned.
- R58-R61 (100 Ω, placed at the RP2040) on the data lines: both chips can drive them, and the resistors limit a fight (HDL or firmware bug) to ~16 mA. Position doesn't matter for that; at 25 MHz they don't slow the edges noticeably.
- What it is for: the existing SPI link already reaches ~7 MB/s, more than USB full speed (~1 MB/s), so the bus does not make frames to the PC faster. It gives a second, independent channel (SPI for control registers, bus for frames, no arbitration needed), the `RP_IRQ` frame-ready signal, and a spare line for later ideas.

Firmware setup (once):
- The pins match pico-dirtyJtag's default `BOARD_PICO` exactly (checked 2026-12-03 in `dirtyJtagConfig.h`: TDI 16, TDO 17, TCK 18, TMS 19, RST 20, LED 25, UART0 12/13, UART1 4/5, `CDC_UART_INTF_COUNT 2`). No pin changes needed; rebuild only for boot2 (above) and the USB power setting.
- In `usb_descriptors.c`, set the configuration's max power to 500 mA (the board draws ~300 mA; this replaces the FT_PROG step).
- Build with the Pico SDK → `dirtyJtag.uf2`. Hold BOOTSEL, plug in USB, copy the file to the drive that appears.
- Windows: install WinUSB with Zadig on the **DirtyJTAG interface only**; leave both CDC (COM port) interfaces on the Windows serial driver.

- JTAG pins of the FPGA: TCK 63, TMS 64, TDI 61, TDO 60 (section 2). The 4.7 k pull-ups/pull-down from section 2 stay: at power-up the RP2040's GPIOs are inputs (with weak pull-downs), so the 4.7 k resistors keep TMS high and TCK low until the firmware runs.
- The RP2040 runs from +3V3, the same rail as the FPGA's VCCIO, so it can't drive FPGA pins into an unpowered bank.

### External JTAG header

J5, 2x3 2.54 mm header (Würth 61300621121), for an external adapter (e.g. FT2232H/FT232H for Lattice Diamond Programmer or Reveal) or as a fallback if the RP2040 isn't working yet.

| Pin | Signal | Pin | Signal |
|---|---|---|---|
| 1 | +3V3 (sense only) | 2 | GND |
| 3 | TCK | 4 | TDI |
| 5 | TDO | 6 | TMS |

- Drawn without series resistors on the header side; the 100 Ω on the RP2040 side (R37-R40) still limit the current if both drive. Leave the RP2040's USB unplugged or its firmware idle while an external adapter is in use.
- Pin 1 is +3V3 for the adapter to sense the voltage only. Don't use an adapter that supplies power on that pin.

## 4. HyperRAM: W956A8MBYA5I (Memory.SchDoc)

All 12 pins in bank 2 (right side). DQ0-7, RWDS, CK and CS# in DQS group RDQ20; RWDS on the group's DQS pin. This keeps the 2:1 DDR registers and the DQS capture logic available for a 100 MHz CK later.

| Port | FPGA pin | Pad / function | RAM ball | Notes |
|---|---|---|---|---|
| `HR_DQ0` | 99 | PR14A | DQ0 | |
| `HR_DQ1` | 98 | PR14C | DQ1 | |
| `HR_DQ2` | 97 | PR14B | DQ2 | |
| `HR_RWDS` | 95 | PR20A, RDQS20 | RWDS | **Fixed: DQS pin** |
| `HR_DQ3` | 94 | PR20C | DQ3 | |
| `HR_CS_N` | 93 | PR20B | CS# | 10 k pull-up |
| `HR_DQ4` | 92 | PR20D | DQ4 | |
| `HR_DQ5` | 91 | PR23A | DQ5 | |
| `HR_DQ6` | 90 | PR23C | DQ6 | |
| `HR_DQ7` | 89 | PR23B | DQ7 | |
| `HR_CK` | 88 | PR23D | CK | 33 Ω near the FPGA, net `HR_CK_R` after it. Next to GND pin 87. |
| `HR_RESET_N` | 102 | PR8D | RESET# | slow signal, outside the DQS group |
| - | - | - | CK# | open (single-ended clock by default, CR1[6] = 1) |
| - | - | - | RFU balls | open |

- Proposal: only RWDS on pin 95 is fixed. Within pins 88-99 the DQ, CS# and CK assignment can be swapped to make routing easier; change the FPGA side, never the RAM balls.
- Bank 2 spare pins after the HyperRAM: 103-108.

### Supporting parts

```
+3V3 --+-- VCC ball ---------- 100 nF to GND at the ball
       +-- VCCQ balls (2) ---- 100 nF to GND at each VCCQ/VSSQ pair
       +-- 4.7 µF to GND next to the chip
       +--[10k]-- HR_CS_N      (CS# high during power-up and FPGA configuration)
GND ------ VSS, VSSQ balls

FPGA HR_CK --[33 Ω]-- HR_CK_R -- CK     (resistor within ~5 mm of the FPGA pin)
```

- VCC and VCCQ both on +3V3 (2.7-3.6 V for the A part). VCCQ feeds only the output drivers, which draw the switching current; those caps matter most.
- Order the A part. W956D8MBYA is 1.8 V and would be overdriven by the 3.3 V bank.
- 33 Ω on CK is source termination; 0 Ω if the edges are clean. Also set a lower drive strength in the LPF.
- Routing: chip next to the FPGA, traces under ~25 mm. DQ0-7 and RWDS matched within ~5 mm, CK about the same length. No series resistors on DQ/RWDS at these lengths.
- Never swap DQ lines at the RAM: commands and addresses use DQ7-0.
- Footprint: NSMD pads 0.35-0.40 mm, 1.0 mm pitch, no vias in pads, outline on silk for placement by eye. ENIG finish.
- Ball map from datasheet section 3 (top view), A1 corner checked.
- No test points on the HyperRAM lines (not drawn). If added later: tiny pads directly on the trace, no stub.
- Controller: wait 150 µs after power-up, set CR0 (fixed latency, lowest initial latency for the CK used), keep bursts under tCSM = 4 µs (~400 B at 50 MHz, ~800 B at 100 MHz).

## 5. Pin plan for the other groups

Fixed pins first, then the camera assignments (2026-12-01), then pools for what is still free. Assign inside a pool during layout to keep traces short.

### Fixed

| Signal | Pin | Pad / function | Why |
|---|---|---|---|
| `clk` (oscillator) | 69 | PR47C, LRC_GPLL0T_IN, bank 3 | Feeds the lower-right PLL directly |
| OV7670 `pclk` | 128 | PT29A, PCLKT0_0, bank 0 | Primary clock pin (single-ended clocks must use PCLKT) |
| HyperRAM RWDS | 95 | PR20A, RDQS20, bank 2 | DQS pin (section 4) |

Pin 68 (PR47D, GPLL0C) sits next to the oscillator input: leave it unused or use it for a slow signal. Pin 37 (PL47C, LLC_GPLL0T_IN) is the lower-left PLL input; kept free as an alternative oscillator pin. Pin 127 (PT40A) sits next to `pclk`: leave it unused.

### Clock circuit (clock.SchDoc)

Drawn on its own sheet (2026-12-02). `CLK25` is a port: Output on the clock sheet, Input on the FPGA sheet, joined on TOP.

Recommended: one 25 MHz oscillator, PLL makes the rest.

```
+3V3 --[bead]--+-- Y1 VDD (4)
               |
             1 µF   100 nF        (both at pin 4, GND side to the plane)
               |
GND ---------- Y1 GND (2)
Y1 OE/ST (1) -- tie to VDD (check the datasheet: OE = output enable, ST = standby)
Y1 OUT (3) --[R 33 Ω at Y1]-- net CLK25 -- U1 pin 69 (PR47C, LRC_GPLL0T_IN, bank 3)
```

| Part | Value | Note |
|---|---|---|
| Y1 | 25 MHz, 3.3 V, CMOS, ±50 ppm, 3.2 x 2.5 mm | e.g. ECS-3225MV-250-BN-TR (ECS) or SiT8008 (SiTime, MEMS); check Mouser stock. 5.0 x 3.2 mm if the 3225 pads are too small |
| FB3 | ferrite bead, 0603 (BLM18 series, as FB1/FB2) | a 10 Ω resistor also works |
| C | 100 nF + 1 µF, 0603 | at pin 4 |
| R | 33 Ω, 0603 | right at the oscillator output (not at the FPGA) |

Why 25 MHz + PLL instead of a 100 MHz oscillator:
- One EHXPLLL (VCO 600 MHz) gives 100 MHz system (/6), 25 MHz XCLK (/24) and two more outputs for the HyperRAM clock and its phase-shifted copy. A 100 MHz oscillator still needs the PLL for those.
- 25 MHz oscillators are the cheapest and most stocked; the slower signal on the board trace radiates less.
- Bring-up fallback: if the PLL setup is wrong, the 25 MHz input still runs simple logic (LED, UART).

Why each part:
- Bead + capacitors: noise on the oscillator supply turns into clock jitter. +3V3 also carries all the 3.3 V I/O switching current.
- 33 Ω series: the output has ~1-2 ns edges and ~15-20 Ω drive. Source termination stops ringing on the trace and lowers EMI. Place it at Y1, not at the FPGA.
- Pin 69 is a dedicated PLL input: the clock reaches the PLL without general routing. Use PLL outputs for all logic, including 25 MHz, so the clocks go onto the global network.

Layout: Y1 within ~1-2 cm of pin 69, same side, solid GND under it, no signals under or next to the clock trace, away from L1/L2 of the regulators. Pin 68 stays unused.

LPF:

```
LOCATE COMP "clk25" SITE "69";
IOBUF  PORT "clk25" IO_TYPE=LVCMOS33;
FREQUENCY PORT "clk25" 25 MHZ;
```

HDL: `ecppll -i 25 -o 100 -n pll_sys -f pll_sys.v` gives the EHXPLLL wrapper; secondary outputs (25 MHz, HyperRAM clocks) are extra CLKOS/CLKOS2/CLKOS3 dividers on the same VCO. `vga_controller` stays on the 100 MHz clock with its `p_tick` enable.

### Cameras (Cameras.SchDoc)

As drawn (2026-12-03): two Würth WR-PHD 2x12 2.54 mm sockets (61302421821), J4 for the OV7670 and J3 for the Thermal-44. The camera modules plug straight in. (The earlier single 2x20 header P1 was removed.)
- J4 (OV7670): pin 1 `+3V3_DEVICE`, 2 GND, 3 SCL, 4 SDA, 5 VSYNC, 6 HREF, 7 PCLK through R15, 8 XCLK through R16, 9-16 D7-D0, 17 RESET, 18 PWDN. Pins 19-24 open.
- J3 (Thermal-44): pin 1 `+3V3_DEVICE`, 2 GND, then the odd pins: 3 MOSI, 5 MISO, 7 SCLK, 9 CS, 11 SCL, 13 SDA, 15 DRDY, 17 RST. Even pins 4-24 and 19-23 open.
- Each module has a single GND pin for up to 10 lines switching together. If the module side allows it, tie unused pins to GND: the return current then has a short path and the module ground bounces less.
- Net names on the sheet are the harness entry names (`OV7670_D0`, `THERMAL_SCLK`, ...); the lower-case names in the tables below are the HDL names.

Both cameras run from `+3V3_DEVICE`: +3V3 through FB2 (BLM18 bead), C43 10 µF, C44 100 nF. No separate bead for the thermal sensor. 4.7 k pull-ups to `+3V3_DEVICE`: R13/R14 on the OV7670 SCL/SDA, R11/R12 on the thermal SCL/SDA (SCCB and I2C are open-drain, so nothing else drives the line high). R16 33 Ω on `xclk` near the FPGA, R15 33 Ω on `pclk` near the camera.

OV7670. D0–D7 follow the pin numbers, skipping 137 and 138 (VCCIO0, GND).

| Header | Net | FPGA pin | Pad | Direction |
|---|---|---|---|---|
| 3.3V | +3V3_DEVICE | — | — | power |
| GND | GND | — | — | power |
| D0 | `d[0]` | 133 | PT15B, bank 0 | in |
| D1 | `d[1]` | 134 | PT15A, bank 0 | in |
| D2 | `d[2]` | 135 | PT13B, bank 0 | in |
| D3 | `d[3]` | 136 | PT13A, bank 0 | in |
| D4 | `d[4]` | 139 | PT9B, bank 0 | in |
| D5 | `d[5]` | 140 | PT9A, bank 0 | in |
| D6 | `d[6]` | 141 | PT6B, bank 0 | in |
| D7 | `d[7]` | 142 | PT4B, bank 0 | in |
| PLK | `pclk` | 128 | PT29A, PCLKT0_0, bank 0 | in |
| XLK | `xclk` | 143 | PT6A, bank 0 | out, 25 MHz |
| VS | `cam_vsync` | 120 | PT53A, bank 1 | in |
| HS | `href` | 121 | PT51A, bank 1 | in |
| SCL | `sioc` | 118 | PT56A, bank 1 | inout, 4.7 k |
| SDA | `siod` | 119 | PT53B, bank 1 | inout, 4.7 k |
| RET | `cam_reset` | 124 | PT42B, bank 1 | out, hold high |
| PWDN | `pwdn` | 125 | PT42A, bank 1 | out, hold low |

**Note (Basys 3 comparison, 2026-12-02): optional series resistors on the camera inputs.** On the Basys 3 the OV7670 sat on Pmod JB/JC, where every line has 200 Ω in series plus an ESD diode; the MI48 sat on JXADC with 100 Ω per line. The current design has only ever run with those resistors, which slow the edges (200 Ω x ~10 pF ≈ 2 ns) and hide ringing and ground bounce. This board has 33 Ω on `xclk` and `pclk` only. Eight data lines switching together through a header and a module ground pin can glitch where the Basys 3 did not.
- Option: 0603 footprints at the camera header on `d[0]`–`d[7]`, `href` and `cam_vsync` (10 parts). Fit 0 Ω first; change to 33–47 Ω if the image shows sparkle/wrong pixels or the scope shows ringing on the data lines.
- Not decided; drawing them costs only board space near the header.
- Carry the Basys 3 XDC drive settings into the LPF: the thermal outputs (`thermal_sclk`, `thermal_mosi`, `thermal_cs_n`) were `SLEW SLOW DRIVE 4`, which is `SLEWRATE=SLOW DRIVE=4` in the LPF.

Thermal-44 / MI48. Pins 110–117 in header order. No EEPROM shares the thermal I2C bus (the 24C02 was dropped); settings can live in the RP2040 flash instead.

| Header | Net | FPGA pin | Pad | Direction |
|---|---|---|---|---|
| RESET | `thermal_rst_n` | 110 | PT67A, bank 1 | out |
| READY | `thermal_drdy` | 111 | PT62B, bank 1 | in |
| SDA | `thermal_sda` | 112 | PT62A, bank 1 | inout, 4.7 k |
| SCL | `thermal_scl` | 113 | PT60B, bank 1 | inout, 4.7 k |
| SS | `thermal_cs_n` | 114 | PT60A, bank 1 | out |
| CLK | `thermal_sclk` | 115 | PT58B, bank 1 | out |
| MISO | `thermal_miso` | 116 | PT58A, bank 1 | in |
| MOSI | `thermal_mosi` | 117 | PT56B, bank 1 | out |
| GND | GND | — | — | power |
| VCC | +3V3_DEVICE | — | — | power |

### VGA (Video.SchDoc)

Resistor DAC copied from the Basys 3 (sheet 2): 4 bits per colour, binary weighted, summed at the connector pin into the monitor's 75 Ω termination.

| Bit | Resistor (each of R, G, B) |
|---|---|
| bit 3 (MSB) | 510 Ω |
| bit 2 | 1 k |
| bit 1 | 2 k |
| bit 0 (LSB) | 4.02 k (Basys 3: 4 k; 4.02 k is the nearest 1 % value) |

```
FPGA vgaR[3] --[510]--+
FPGA vgaR[2] --[1k ]--+
FPGA vgaR[1] --[2k ]--+-- J VGA pin 1 (RED)   ... monitor: 75 Ω to GND
FPGA vgaR[0] --[4k02]-+
(same for GREEN pin 2 and BLUE pin 3)

FPGA hsync --[100 Ω]-- pin 13        FPGA vsync --[100 Ω]-- pin 14
pins 5, 6, 7, 8, 10 -- GND           pins 4, 9, 11, 12, 15 -- open (No ERC)
shell -- 1 MΩ ∥ 1 nF (C64, 50 V C0G 0603) -- GND
```

How the values work:
- The four resistors in parallel are ~267 Ω. All bits high: 3.3 V x 75 / (267 + 75) ≈ 0.72 V, which is VGA full scale (0.7 V). Each bit halves the current of the one above, so the 16 codes are evenly spaced.
- The FPGA output driver has some output resistance (tens of ohms, depends on `DRIVE`). It is in series with every DAC resistor, so it weakens the MSB (510 Ω) the most. Use the same `DRIVE` on all 12 colour pins; a few % error is invisible.
- All 4 bits of a colour must change at the same moment, or the pixel edge shows a short wrong level (e.g. 0111 → 1000 passing through 0000 or 1111). Register the colour outputs in the I/O flip-flops (output register in the PIO) so the skew between pins is only the trace length.
- 100 Ω on HS/VS: the sync inputs are TTL with unknown input circuits on old monitors; the resistor limits current and rings less on the cable.
- Shield RC: the monitor shell is earthed, and the PC on the USB cable is earthed too. A direct shield-to-GND on both makes a ground loop through the board ground. 1 MΩ blocks DC/50 Hz loop current and bleeds static; 1 nF shorts RF to GND. The VGA GND pins 5-8, 10 already tie board GND to monitor GND, so once plugged in the cap sees ~0 V. It only sees a voltage for the few ms while the shell touches before the pins (e.g. a laptop on an ungrounded charger floats at tens of volts AC through a weak Y-cap). A 50 V C0G (surge-tested at ~2.5x rated) is enough; 250 V is not needed. On a board with no metal case, shell straight to GND works as well; keep R55/C64 pads so either can be fitted (0 Ω in R55, C64 unfitted).

Layout: DAC resistors at the connector, so the summing node (the analog net) is short; the traces from the FPGA carry only digital edges. R, G and B traces from the connector to the board edge similar length.

Drawn 2026-12-02. Harness `VGA` (FPGA.SchDoc ↔ Video.SchDoc), connector J? HD15-SN-24 (check it is the female/socket version and pin 1's position on the footprint). Bank 6 VCCIO (pins 16, 36) is +3V3, which the resistor values assume.

| Net / harness entry | FPGA pin | Pad | Net / harness entry | FPGA pin | Pad |
|---|---|---|---|---|---|
| `VGA_R3` | 18 | PL32B | `VGA_B3` | 28 | PL44A |
| `VGA_R2` | 19 | PL35B | `VGA_B2` | 30 | PL44B |
| `VGA_R1` | 22 | PL35C | `VGA_B1` | 31 | PL44C |
| `VGA_R0` | 23 | PL35D | `VGA_B0` | 33 | PL44D |
| `VGA_G3` | 24 | PL38A | `VGA_HSYNC` | 34 | PL47A |
| `VGA_G2` | 25 | PL38B | `VGA_VSYNC` | 35 | PL47B |
| `VGA_G1` | 26 | PL41C | | | |
| `VGA_G0` | 27 | PL41D | | | |

Local nets on Video.SchDoc: `VGA_RED`, `VGA_GREEN`, `VGA_BLUE` (DAC summing nodes, connector pins 1-3), `VGA_HS_OUT`, `VGA_VS_OUT` (after the 100 Ω, pins 13/14), `VGA_SHIELD` (MH_1, MH_2, to the 1 MΩ ∥ 1 nF). Pins 4, 9, 11, 12, 15 carry No ERC markers. Pins may be swapped inside bank 6 at layout.

### Removed: buttons, LEDs, Pmod (UI_Control.SchDoc)

Removed 2026-12-02. User I/O on the board: the PC through the RP2040 (two UARTs, SPI, aux bus), LED1 (DONE, lit until configured), LED2 (RP2040 activity) and the PROGRAMN/BOOTSEL buttons. No LED driven by the FPGA itself: a blinking-LED test needs the UART or `RP_SPARE`. If a Pmod header comes back: 200 Ω in series on every signal at the header (limits shorts and back-powering to ~16 mA), pins from bank 3.

### Pools

| Group | Pins | Bank |
|---|---|---|
| VGA | 18, 19, 22-28, 30, 31, 33-35 (table above) | 6 |
| RP2040 UART0 (`UART_TX`, `UART_RX`, harness `RPi_Link`) | 1, 2 | 7 |
| RP2040 aux bus (`RP_D0`-`RP_D3`, `RP_CLK`, `RP_STB`, `RP_IRQ`, `RP_SPARE`, harness `RPi_Link`) | 3-7, 10, 12, 13 | 7 |
| HyperRAM | 88-95, 97-99, 102 | 2 |

### Spare

| Pins | Bank | Notes |
|---|---|---|
| 11, 14 | 7 | free. 14 is PCLKC7_0 (complement half of a clock pair: not a single-ended clock input). Pins 3-7, 10, 12, 13 are the RP2040 aux bus (section 3a) |
| 67, 71, 72, 73, 74, 76, 77, 78 | 3 | free since the Pmod was removed |
| 126, 127 | 1 | 127 is next to `pclk`; leave both free |
| 103, 104, 105, 106, 107, 108 | 2 | 108 is S0_IN (unused function) |
| 79, 80, 81, 82, 84 | 3 | 79 is VREF1_3 (only matters for referenced I/O standards) |
| 68 | 3 | next to the oscillator input, slow signals only |
| 37 | 6 | alternative oscillator input |
| 50, 51, 52 | 8 | configuration dual-purpose, non-critical signals only. The rest of the bank 8 pool is the RP2040 link (harness `RPi_Link`): 39 `UART2_TX`, 41 `UART2_RX`, 40 `RP_SPI_SCK`, 45 `RP_SPI_MOSI`, 44 `RP_SPI_MISO`, 48 `RP_SPI_CS_N`. Never 46/47/49/54: those are the config flash |

I/O per bank on the TQFP-144: bank 0: 10, bank 1: 16, bank 2: 18, bank 3: 15, bank 6: 15, bank 7: 12, bank 8: 12 (98 total). Used 2026-12-03: 70 (cameras 24, HyperRAM 12, VGA 14, RP2040 link 16, config flash 3, clock 1); free 28.

## 6. Removed with the T20

All T20 parts, nets and ports are gone (checked 2026-12-03). The FPGA was the Efinix T20Q144 until 2026-11-30; see REQUIREMENTS.md section 2.
