# Schematic connections

Nets, pins and port names per sheet. Last updated 2026-11-26.

FPGA: Efinix T20Q144I4 (same pinout as T20Q144C3). Pin numbers come from the Altium symbol; check them against the Efinix Q144 pinout file before ordering the PCB.

## Sheets

| Sheet | Contents |
|---|---|
| TOP.SchDoc | Sheet symbols and wires between them |
| Power.SchDoc | USB-C, 1.2 V and 3.3 V regulators, sequencing |
| FPGA.SchDoc | T20, decoupling, ferrite beads, REF_RES, TEST_N, oscillator |
| Config_prog.SchDoc | W25Q32JV, programming header, reset button, CDONE LED, CSI pull-up, supervisor |
| Memory.SchDoc | W956A8MBYA5I HyperRAM |
| Cameras.SchDoc | OV7670 and Thermal-44 headers, pull-ups, series resistors, 24C02 EEPROM |
| Video.SchDoc | VGA resistor DAC and connector |
| UI_Control.SchDoc | Buttons, LEDs, DIP switch, UART header, Pmod header |

Rules:
- Net Identifier Scope = Hierarchical (Project Options > Options).
- Power nets (+5V, +3V3, +1V2, GND) use power ports, never sheet ports.
- Only signals that leave a sheet get a port, with the same name on both sheets.

## 0. Power (Power.SchDoc)

Two TLV62569PDDCR bucks from +5V. Pinout (SOT-23-6): 1 EN, 2 GND, 3 SW, 4 VIN, 5 PG, 6 FB.

| Pin / part | U1 (+1V2) | U2 (+3V3) |
|---|---|---|
| 4 VIN | +5V, 10 µF to GND at the pin | same |
| 2 GND | GND | GND |
| 3 SW | inductor only (2.2 µH shielded) | same |
| Inductor out | +1V2, 10 µF to GND | +3V3, 10 µF to GND |
| R1 (output to FB) | 100 k | 453 k |
| C across R1 | 6.8 pF | 6.8 pF |
| R2 (FB to GND) | 100 k | 100 k |
| 1 EN | 10 k to +5V | `PG_+1V2` |
| 5 PG | `PG_+1V2`, 100 k to +5V, 220 k to GND | not connected (No ERC) |

- V_OUT = 0.6 V x (1 + R1/R2).
- SW only goes to the inductor. The output rail is the other end of the inductor.
- `PG_+1V2` is the sequencing link: U1's PG holds U2 off until 1.2 V is above 95 %. PG is open drain, so the 100 k pull-up is required. The 220 k keeps the pin under 5.5 V.
- USB-C: 5.1 k from CC1 to GND and 5.1 k from CC2 to GND (separate resistors).
- If 0 Ω bring-up jumpers are added, they go between the regulator output and the rail, with R1 on the regulator side.

## 1. FPGA power (FPGA.SchDoc)

| Net | FPGA pins | Count | Decoupling |
|---|---|---|---|
| +1V2 (core) | VCC_1 ... VCC_9 | 9 | 100 nF per pin + 2x 10 µF |
| +3V3 (I/O) | VCCIO1A, VCCIO1B, VCCIO1C_1D, VCCIO1E, VCCIO3A, VCCIO3B_3C, VCCIO3D, VCCIO3E, VCCIO4A_1, VCCIO4A_2, VCCIO4B_1, VCCIO4B_2 | 12 | 100 nF per pin + 4x 10 µF (one per side) |
| GND | GND_1 ... GND_16 | 16 | - |

### PLL supplies (VCCA): one ferrite bead per pin, each on its own net

```
+1V2 --[FB1]-- 1V2_PLL_TL -- VCCA_TL (pin 2)   + 4.7 µF + 100 nF to GND
+1V2 --[FB2]-- 1V2_PLL_TR -- VCCA_TR (pin 107) + 4.7 µF + 100 nF to GND
+1V2 --[FB3]-- 1V2_PLL_BR -- VCCA_BR (pin 73)  + 4.7 µF + 100 nF to GND
```

- Bead: 0603, about 600 Ω at 100 MHz, rated for a few hundred mA.
- The caps go on the VCCA side of the bead, not on +1V2.
- Three different net names. One shared name would put the beads in parallel.
- Layout: 100 nF within 1-2 mm of the pin, then 4.7 µF, then the bead.
- The bead and caps form a low-pass filter that keeps core noise out of the PLL (less jitter on XCLK and the HyperRAM clock).

Totals: 24x 100 nF, 6x 10 µF, 3x 4.7 µF, 3 beads, all 0603.

Checks:
- [ ] Bank 4 (GPIOB) accepts 3.3 V VCCIO. If not, a third rail or leave bank 4 unused.
- [ ] Exposed pad on the Q144 package? If so, GND with vias.
- [ ] ERC: no unconnected power pins (40 in total).

## 2. Pins needed for the FPGA to start

Source: Efinix AN006 v6.6 (Tables 2, 3, 5, Figures 2/4/34/41/44). 10 k for every pull-up/pull-down not given a value.

| Pin | Connection | Why |
|---|---|---|
| GPIOL_00_SS_N (31) | 10 k pull-up | Sampled when CRESET_N rises: 1 = SPI Active (FPGA reads the flash). Then it is the flash CS. |
| CBUS0/1/2 (78, 79, 80) | 10 k pull-ups, CBUS = 111 = x1 | Config bus width. x1 is also the default if left open. Spare pull-down footprints allow trying x4 later. |
| GPIOL_04_CSI (32) | 10 k pull-up | Chip select into the FPGA; must stay high during configuration. |
| GPIOL_05_CSO (33) | not connected | Chip select out, for chaining a second FPGA |
| GPIOR_158_TEST_N (74) | 10 k pull-up | Low = factory test mode |
| CRESET_N (35) | 10 k pull-up, driven by the APX811-31UG-7 (SOT-143, 3.08 V, push-pull). RESET to CRESET_N, VCC to +3V3 with 100 nF, MR to the button and the programmer. Check the pinout in the Diodes datasheet. | Held low until the rails are stable; the rising edge starts configuration. Button and programmer go to MR, not to the pin (AN006 Fig. 34). |
| CDONE (34) | 10 k pull-up (open drain), LED: +3V3, 1 k, LED, CDONE. Test point. | High = configured. The LED is on while configuring or if it failed. An LED from CDONE to GND would clamp it at about 2 V and the FPGA might not enter user mode. |
| GPIOL_71_NSTATUS (137) | 10 k pull-up + test point | Low on a configuration error |
| CBSEL0/1 (138, 139) | nothing | Only for multi-image |
| TCK, TMS, TDI, TDO (26, 25, 27, 24) | 10 k pull-ups, to the JTAG header | JTAG must be idle during SPI Active configuration |
| REF_RES (36) | 12 k 1 % to GND | Not in AN006, check the T20 datasheet |

Power-up order (AN006): VCC + VCCA, then all VCCIO, ramp VCCIO/10 V/ms to 10 V/ms, then CRESET_N low for tCRESET_N.

Don't drive FPGA pins before VCCIO is up. Current flows through the ESD diodes into VCCIO, and a voltage on CRESET_N at that time can leave the FPGA stuck in configuration mode. This happens easily with a programmer or USB-UART still plugged in on an unpowered board.

## 3. Configuration flash: W25Q32JV (Config_prog.SchDoc)

| Port | Flash pin | FPGA pin | Port type | Extra |
|---|---|---|---|---|
| `CFG_SS_N` | 1 /CS | GPIOL_00_SS_N (31) | Bidirectional | 10 k pull-up |
| `CFG_CCK` | 6 CLK | GPIOL_01_CCK (30) | Bidirectional | |
| `CFG_CDI0` | 5 DI/IO0 | GPIOL_08_CDI0 (29) | Bidirectional | |
| `CFG_CDI1` | 2 DO/IO1 | GPIOL_09_CDI1 (28) | Bidirectional | |
| `CFG_CDI2` | 3 /WP/IO2 | GPIOL_12_CDI2 (20) | Bidirectional | 10 k pull-up |
| `CFG_CDI3` | 7 /HOLD/IO3 | GPIOL_13_CDI3 (19) | Bidirectional | 10 k pull-up |
| `CFG_CSI` | - | GPIOL_04_CSI (32) | Input | 10 k pull-up |
| `CRESET_N` | - | CRESET_N (35) | Bidirectional | pull-up, supervisor |
| `CDONE` | - | CDONE (34) | Bidirectional | pull-up, LED, header |
| - | 8 VCC | - | +3V3 | 100 nF at pin 8 |
| - | 4 GND | - | GND | |

- Bank 1A must be 3.3 V, like the flash.
- Part: W25Q32JVSNIM, 32 Mbit, 3 V, SOIC-8 150 mil (3.9 mm body). Use the 150 mil footprint, not the 208 mil one. The schematic part still says W25Q32JVDAIQ (DIP-8): change it. Fallbacks: W25Q64JVSSIQ, MX25L3273FM2I-08G (both 208 mil, different footprint).
- AN006 needs SPI NOR with 3-byte addressing (up to 128 Mbit). The FPGA reads with 0Bh/3Bh/6Bh from address 0. For x4 on Winbond, the QE bit must be set, otherwise IO2/IO3 still act as /WP and /HOLD.
- IO2/IO3 are wired to CDI2/CDI3 for x4 later; the pull-ups hold /WP and /HOLD high in x1.
- Ports are bidirectional because the programming header drives these lines too.
- After configuration these pins are normal GPIO, so the design can use the flash.

### Programming header

Programmer not chosen yet (REQUIREMENTS.md section 7). The header works with any FT232H / FT2232H / FT4232H board.

| SPI signal | Board net | FT2232H (channel A) |
|---|---|---|
| CCK | `CFG_CCK` | AD0 |
| CDI0 | `CFG_CDI0` | AD1 |
| CDI1 | `CFG_CDI1` | AD2 |
| SS | `CFG_SS_N` | AD3 |
| CRESET_N | supervisor MR | AD4 |
| HOLD | `CFG_CDI3` | AD6 |
| GND | GND | GND |

| JTAG signal | FPGA pin | FT2232H (channel B) |
|---|---|---|
| TCK | 26 | BD0 |
| TDI | 27 | BD1 |
| TDO | 24 | BD2 |
| TMS | 25 | BD3 |
| GPIO0 / CRESET | supervisor MR (`CRESET_MR`) | AD4 |
| GPIO1 / SS_N | `CFG_SS_N` | AD3 |
| GND | GND | GND |

- SPI writes the flash (kept after power-off). JTAG loads the FPGA directly (lost at power-off) and is used by the Efinity Debugger.
- JTAG loading also uses CRESET and SS_N (AN006 Fig. 44): SS_N is held low through a reset so the FPGA doesn't boot from the flash at the same time.
- AN006 advises against the C232HM-DDHSL-0 cable for JTAG.

One combined 2x7 shrouded 2.54 mm header, pinned so a flat ribbon puts GND next to both clocks:

| Pin | Signal | Pin | Signal |
|---|---|---|---|
| 1 | +3V3 (sense only) | 2 | GND |
| 3 | `CFG_CCK` | 4 | GND |
| 5 | `CFG_CDI0` | 6 | `CFG_CDI1` |
| 7 | `CFG_SS_N` | 8 | `CRESET_MR` |
| 9 | `CFG_CDI3` | 10 | GND |
| 11 | TCK | 12 | TDI |
| 13 | TDO | 14 | TMS |

Cable: 2x7 box header, 14-pin IDC on 1.27 mm ribbon (20 cm max), same header on a small adapter board with the FT2232H module.

Consider 100-220 Ω series resistors on the signal lines into the FPGA. They limit back-powering through the I/O diodes when the programmer is plugged in and the board is off, and damp ringing on the ribbon.

Minimum version: SPI only (2x5). Works, but no Debugger and every test rewrites the flash.

## 4. HyperRAM: W956A8MBYA5I (Memory.SchDoc)

The data, clock and CS pins are the same as in the old PSRAM layout. RWDS is on 112 and RESET# on 106.

| Port | FPGA pin | RAM ball | Port type | Notes |
|---|---|---|---|---|
| `PS_D0` | GPIOR_88_CDI28 (109) | DQ0 | Bidirectional | names kept from the PSRAM |
| `PS_D1` | GPIOR_87_CDI29 (110) | DQ1 | Bidirectional | |
| `PS_D2` | GPIOR_85 (111) | DQ2 | Bidirectional | |
| `HR_RWDS` | GPIOR_86 (112) | RWDS | Bidirectional | in the middle of the DQ group |
| `PS_D3` | GPIOR_84 (113) | DQ3 | Bidirectional | |
| `PS_SCLK` | GPIOR_83 (114) | CK | Input | net `SCLK` after the 33 Ω |
| `PS_CS_N` | GPIOR_82 (115) | CS# | Input | 10 k pull-up |
| `PS_D4` | GPIOR_81_MREFCLK (116) | DQ4 | Bidirectional | |
| `PS_D5` | GPIOR_80 (117) | DQ5 | Bidirectional | |
| `PS_D6` | GPIOR_79_EXTFB1_CDI30 (118) | DQ6 | Bidirectional | |
| `PS_D7` | GPIOR_78_EXTFB0_CDI31 (119) | DQ7 | Bidirectional | |
| `RESET_MEM` | GPIOR_94_CDI27 (106) | RESET# | Input | slow signal |
| - | - | CK# | - | open (single-ended clock by default, CR1[6] = 1) |
| - | - | RFU balls | - | open |

The controller is our own Verilog and only needs GPIO with DDIO registers, so this pinout is final from the controller side.

### Supporting parts

```
+3V3 --+-- VCC ball ---------- 100 nF to GND at the ball
       +-- VCCQ balls (2) ---- 100 nF to GND at each VCCQ/VSSQ pair
       +-- 4.7 µF to GND next to the chip
       +--[10k]-- PS_CS_N      (CS# high during power-up and FPGA configuration)
GND ------ VSS, VSSQ balls

FPGA PS_SCLK --[33 Ω]-- CK     (resistor within ~5 mm of the FPGA pin)
```

- VCC and VCCQ both on +3V3 (2.7-3.6 V for the A part). VCCQ feeds only the output drivers, which draw the switching current; those caps matter most.
- Order the A part. W956D8MBYA is 1.8 V and would be overdriven by the 3.3 V bank.
- 33 Ω on CK is source termination; 0 Ω if the edges are clean. Also lower the drive strength in Interface Designer.
- Routing: chip next to the FPGA, traces under ~25 mm. DQ0-7 and RWDS matched within ~5 mm, CK about the same length. No series resistors on DQ/RWDS at these lengths.
- Never swap DQ lines at the RAM: commands and addresses use DQ7-0. Swap FPGA pins and update Interface Designer instead.
- Footprint: NSMD pads 0.35-0.40 mm, 1.0 mm pitch, no vias in pads, outline on silk for placement by eye. ENIG finish.
- Take the ball map from datasheet section 3 (top view) and check the A1 corner. A mirrored BGA footprint is the usual mistake.
- Controller: wait 150 µs after power-up, set CR0 (fixed latency, lowest initial latency for the CK used), keep bursts under tCSM = 4 µs (~400 B at 50 MHz).
