# Schematic connections

Nets, pins and port names per sheet. Last updated 2026-12-01.

FPGA: Lattice LFE5U-25F-6TG144C (TQFP-144). Pin numbers and pad names come from Lattice FPGA-SC-02033 (ECP5U-25 pinout, TQFP144 column), saved next to this file as `FPGA-SC-02033-ECP5U-25-Pinout.csv`. Check the Altium symbol against that file before ordering the PCB.

## Sheets

| Sheet | Contents |
|---|---|
| TOP.SchDoc | Sheet symbols and wires between them |
| Power.SchDoc | USB-C (power + D+/D-), ESD, 3.3 V and 1.1 V bucks, 2.5 V LDO, sequencing |
| FPGA.SchDoc | LFE5U-25F, decoupling, VCCAUX bead, oscillator |
| Config_prog.SchDoc | W25Q32JV, CFG straps, PROGRAMN button, INITN, DONE LED, JTAG pull-ups, FT231XS USB-UART/JTAG, 2x3 JTAG header |
| Memory.SchDoc | W956A8MBYA5I HyperRAM |
| Cameras.SchDoc | OV7670 and Thermal-44 headers, pull-ups, series resistors, 24C02 EEPROM |
| Video.SchDoc | VGA resistor DAC and connector |
| UI_Control.SchDoc | Buttons, LEDs, Pmod header |

Rules:
- Net Identifier Scope = Hierarchical (Project Options > Options).
- Power nets (+5V, +3V3, +2V5, +1V1, GND) use power ports, never sheet ports.
- Only signals that leave a sheet get a port, with the same name on both sheets. Keep the names already drawn. Top-sheet work is in [HIERARCHY.md](HIERARCHY.md).

## 0. Power (Power.SchDoc)

Two TLV62569PDDCR bucks from +5V. Pinout (SOT-23-6): 1 EN, 2 GND, 3 SW, 4 VIN, 5 PG, 6 FB.

| Pin / part | U2 (+3V3), starts first | U1 (+1V1) |
|---|---|---|
| 4 VIN | +5V, 10 µF to GND at the pin | same |
| 2 GND | GND | GND |
| 3 SW | inductor only (2.2 µH shielded) | same |
| Inductor out | +3V3, 10 µF to GND | +1V1, 10 µF to GND |
| R1 (output to FB) | 453 k | **82 k** |
| C across R1 | 6.8 pF | 6.8 pF |
| R2 (FB to GND) | 100 k | 100 k |
| 1 EN | 10 k to +5V | `PG_+3V3` |
| 5 PG | `PG_+3V3`, 100 k to +5V, 220 k to GND | not connected (No ERC) |

U3, TLV75525PDBVR (SOT-23-5, fixed 2.5 V): IN = +3V3, EN tied to IN, OUT = +2V5. 1 µF at IN and at OUT (check the datasheet for the minimum output capacitor).

- V_OUT = 0.6 V x (1 + R1/R2). 82 k / 100 k gives 1.092 V (limits 1.045-1.155 V).
- SW only goes to the inductor. The output rail is the other end of the inductor.
- `PG_+3V3` is the sequencing link: U2's PG holds U1 off until 3.3 V is above 95 %. The ECP5 wants VCCIO before or together with VCC and VCCAUX. PG is open drain, so the 100 k pull-up is required; the 220 k keeps the pin under 5.5 V.
- U3 runs from +3V3, so 2.5 V comes up with 3.3 V.
- USB-C: 5.1 k from CC1 to GND and 5.1 k from CC2 to GND (separate resistors).

### USB-C data lines

USB 2.0 receptacle with 16 pins (e.g. GCT USB4105-GF-A).

| Receptacle pins | Net |
|---|---|
| A4, A9, B4, B9 (VBUS) | +5V (through the PTC fuse) |
| A1, A12, B1, B12 (GND), shell | GND |
| A5 (CC1), B5 (CC2) | 5.1 k each to GND |
| A6 + B6 (D+) | `USB_DP` |
| A7 + B7 (D-) | `USB_DM` |
| A8, B8 (SBU) | open |

- A6/B6 and A7/B7 are joined so the cable works either way round.
- USBLC6-2SC6 at the connector: I/O pins on `USB_DP` and `USB_DM`, VBUS pin to +5V, GND to GND.
- `USB_DP` / `USB_DM` are ports to Config_prog.SchDoc (FT231XS). Route them as a short pair; full speed (12 Mbit/s) needs no impedance control.
- If 0 Ω bring-up jumpers are added, they go between the regulator output and the rail, with R1 on the regulator side.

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
| 62 | CFG_0 | GND | CFG[2:0] = 010 = Master SPI: the FPGA reads the flash itself |
| 59 | CFG_1 | 4.7 k pull-up | |
| 58 | CFG_2 | GND | |
| 57 | PROGRAMN | 4.7 k pull-up, button to GND | Low = start a new configuration. Replaces the T20 supervisor and CRESET_N. |
| 55 | INITN | 4.7 k pull-up + test point | Low during initialisation; low after configuration = CRC error |
| 56 | DONE | 4.7 k pull-up; LED: +3V3, 1 k, LED, DONE. Test point. | High = configured. The LED is on while configuring or if it failed (same idea as the T20 CDONE LED). |
| 54 | CCLK / MCLK | to flash CLK through 33 Ω near the FPGA; 1 k pull-up | FPGA drives the flash clock in Master SPI |
| 49 | PB15A, CSSPIN | to flash /CS; 4.7-10 k pull-up near the flash | Flash chip select |
| 47 | PB11B, MOSI/D0 | to flash DI/IO0 | |
| 46 | PB11A, MISO/D1 | to flash DO/IO1 | Also the second data line in dual SPI |
| 63 | TCK | 4.7 k pull-down; FT231XS DSR# (100 Ω); 2x3 header | |
| 61 | TDI | 4.7 k pull-up; FT231XS RI# (100 Ω); 2x3 header | |
| 64 | TMS | 4.7 k pull-up; FT231XS DCD# (100 Ω); 2x3 header | |
| 60 | TDO | 4.7 k pull-up; FT231XS CTS# (100 Ω); 2x3 header | |

- No supervisor: the internal power-on reset waits for VCC ≥ 0.9 V, VCCAUX ≥ 2.0 V and VCCIO8 ≥ 0.95 V.
- JTAG pins run at VCCIO8 (3.3 V).
- Bank 8's other dual-purpose pins (39, 40, 41, 44, 45, 48, 50, 51, 52) are user I/O after configuration. Use them for non-critical signals only.
- Don't drive FPGA pins before VCCIO is up: current flows through the ESD diodes into the rail. This happens easily with an external JTAG adapter still plugged in on an unpowered board. The on-board FT231XS is safe: its VCCIO comes from the board +3V3.

## 3. Configuration flash (Config_prog.SchDoc)

| Port | Flash pin | FPGA pin | Extra |
|---|---|---|---|
| `SPI_CS_N` | 1 /CS | 49 (CSSPIN) | 4.7-10 k pull-up near the flash |
| `SPI_CLK` | 6 CLK | 54 (MCLK) | 33 Ω near the FPGA, 1 k pull-up |
| `SPI_MOSI` | 5 DI/IO0 | 47 (MOSI/D0) | |
| `SPI_MISO` | 2 DO/IO1 | 46 (MISO/D1) | |
| - | 3 /WP/IO2 | - | 10 k pull-up |
| - | 7 /HOLD/IO3 | - | 10 k pull-up |
| - | 8 VCC | - | +3V3, 100 nF at pin 8 |
| - | 4 GND | - | GND |

- Part: W25Q32JVSNIM, 32 Mbit, 3 V, SOIC-8 150 mil (3.9 mm body). Use the 150 mil footprint.
- The TQFP-144 doesn't support quad SPI boot (TN-02038 table 6.3 note 2), so IO2/IO3 aren't wired to the FPGA. Dual SPI uses DI and DO.
- The four flash signals stay ports. The W25Q32 is on this sheet and the FPGA pins are on FPGA.SchDoc, so the nets cross. Drawn port names, kept as-is: `CCLK/MCLK`, `PB15A / CSSPIN`, `PB11B / MOSI`, `PB11A / MISO` (the `SPI_*` names in the table above are the same nets).
- After configuration pins 46, 47 and 49 are normal I/O, so the design can read the flash (e.g. a second image or stored data).

## 3a. USB-UART and JTAG: FT231XS-R (Config_prog.SchDoc)

FTDI FT231XS-R, SSOP-20. Wired like the ULX3S, so openFPGALoader's `ulx3s` preset works (`openFPGALoader -b ulx3s file.bit`; cable `ft231X`, TMS = DCD, TCK = DSR, TDI = RI, TDO = CTS).

| FT231XS pin | Name | Connection |
|---|---|---|
| 15 | VCC | +5V through a ferrite bead; 100 nF + 4.7 µF to GND |
| 13 | 3V3OUT | 100 nF to GND only (internal regulator output) |
| 3 | VCCIO | +3V3 (board rail), 100 nF |
| 6, 16 | GND | GND |
| 11 | USBDP | `USB_DP` through 27 Ω; 47 pF to GND on the FT231X side |
| 12 | USBDM | `USB_DM` through 27 Ω; 47 pF to GND on the FT231X side |
| 14 | RESET# | +3V3 (VCCIO) |
| 20 | TXD | `UART_RX` (into the FPGA) |
| 4 | RXD | `UART_TX` (out of the FPGA) |
| 7 | DSR# | TCK through 100 Ω |
| 8 | DCD# | TMS through 100 Ω |
| 5 | RI# | TDI through 100 Ω |
| 9 | CTS# | TDO through 100 Ω |
| 17 | CBUS1 | activity LED: +3V3, 1 k, LED, pin (default RX or TX LED, check in FT_PROG) |
| 10 | CBUS2 | activity LED: +3V3, 1 k, LED, pin |
| 1 | DTR# | open |
| 2 | RTS# | open |
| 18 | CBUS0 | open |
| 19 | CBUS3 | open |

- JTAG pins of the FPGA: TCK 63, TMS 64, TDI 61, TDO 60 (section 2). The 4.7 k pull-ups/pull-down from section 2 stay.
- In UART mode the FT231X modem pins are inputs with ~75 k pull-ups: TCK is held low by its 4.7 k pull-down, TMS high, so the FPGA's JTAG port stays idle.
- VCCIO from the board +3V3: the FT231X can't drive FPGA pins before the board rail is up.
- FT_PROG after first plug-in: Max Bus Power 500 mA; optional product string.

### External JTAG header

2x3 2.54 mm header, for an FT2232H/FT232H adapter (faster flash writes, Diamond Programmer) or as a fallback.

| Pin | Signal | Pin | Signal |
|---|---|---|---|
| 1 | +3V3 (sense only) | 2 | GND |
| 3 | TCK | 4 | TDI |
| 5 | TDO | 6 | TMS |

- 100 Ω series resistors on TCK, TMS and TDI from the header. With the 100 Ω on the FT231X side, two drivers can't short each other.
- Replace the old SSK05-BH-254-B13 programming header with this one.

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
- Test points on `HR_CK_R`, `HR_RWDS` and `HR_DQ0`.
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

### Cameras (Cameras.SchDoc)

Header order matches the modules. Both cameras run from `+3V3_CAM` (+3V3 through a ferrite bead and 10 µF, 100 nF at each header). 4.7 k pull-ups to `+3V3_CAM` on `sioc`, `siod`, `thermal_scl` and `thermal_sda`: SCCB and I2C are open-drain, so nothing else drives the line high. 22–33 Ω on `xclk` near the FPGA and on `pclk` near the camera.

OV7670. D0–D7 follow the pin numbers, skipping 137 and 138 (VCCIO0, GND).

| Header | Net | FPGA pin | Pad | Direction |
|---|---|---|---|---|
| 3.3V | +3V3_CAM | — | — | power |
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

Thermal-44 / MI48. Pins 110–117 in header order. The 24C02 (address 0x50, A0–A2 to GND) shares `thermal_scl` and `thermal_sda`; check the MI48 address is not 0x50.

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
| VCC | +3V3_CAM | — | — | power |

### Pools

| Group | Pins needed | Pool | Bank |
|---|---|---|---|
| VGA: hsync, vsync, R/G/B[3:0] | 14 | 18, 19, 22, 23, 24, 25, 26, 27, 28, 30, 31, 33, 34, 35 | 6 |
| UART tx/rx, 5 buttons, 5 LEDs | 12 | 1, 2, 3, 4, 5, 6, 7, 10, 11, 12, 13, 14 | 7 |
| Pmod (8 GPIO) | 8 | 67, 71, 72, 73, 74, 76, 77, 78 | 3 |
| HyperRAM | 12 | 88-95, 97-99, 102 | 2 |

### Spare

| Pins | Bank | Notes |
|---|---|---|
| 126, 127 | 1 | 127 is next to `pclk`; leave both free |
| 103, 104, 105, 106, 107, 108 | 2 | 108 is S0_IN (unused function) |
| 79, 80, 81, 82, 84 | 3 | 79 is VREF1_3 (only matters for referenced I/O standards) |
| 68 | 3 | next to the oscillator input, slow signals only |
| 37 | 6 | alternative oscillator input |
| 39, 40, 41, 44, 45, 48, 50, 51, 52 | 8 | configuration dual-purpose, non-critical signals only |

I/O per bank on the TQFP-144: bank 0: 10, bank 1: 16, bank 2: 18, bank 3: 15, bank 6: 15, bank 7: 12, bank 8: 12 (98 total).

## 6. Removed with the T20

Delete from the schematic: the T20 symbol, VCCA filters (FB1-3 placeholders, C28-C33, `+1V2_PLL_FBx` nets), REF_RES, TEST_N, CBUS0-2 and CSI pull-ups, NSTATUS pull-up and test point, CDONE/CRESET_N circuits, the APX811-31UG-7 supervisor, the SSK05-BH-254-B13 programming header (replaced by the FT231XS and a 2x3 JTAG header), any separate UART header, and the ports `GPIOR_CBUS0-2`, `GPIOR_NSTATUS`, `GPIOR_TEST_N`, `REF_RES`, `CFG_CSI`, `CFG_CDI2`, `CFG_CDI3`, `CDONE`, `CRESET_N`. Rename `PS_*` ports to `HR_*`.
