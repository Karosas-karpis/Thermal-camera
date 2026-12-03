# PCB schematic: next steps

Checklist for the schematic. Connections are in [connections.md](connections.md), decisions in [REQUIREMENTS.md](REQUIREMENTS.md).

FPGA changed from the Efinix T20Q144 to the Lattice LFE5U-25F-6TG144C on 2026-11-30. Items done for the T20 that no longer apply are listed in connections.md section 6.

## Done (still valid)

- [x] Hierarchical sheet structure
- [x] Flash part W25Q32JVSNIM on +3V3 with decoupling
- [x] HyperRAM W956A8MBYA5I symbol and TFBGA-24 footprint (A1 corner checked against datasheet section 3)
- [x] HyperRAM decoupling (100 nF at VCC and each VCCQ, one 4.7 µF), 10 k on CS#, 33 Ω on CK
- [x] Two TLV62569PDDCR placed on the Power sheet (values and enables change below)

## 0. Switch to the LFE5U-25F

- [x] Get an LFE5U-25F-6TG144C symbol, split into parts (U1, 8 parts placed)
- [x] Check every pin of the symbol against FPGA-SC-02033 (TQFP144 column): all 144 match (checked 2026-12-02 from the `.SchDoc`)
- [ ] Footprint `QFP50P2200X2200X160-144N` (22 x 22 mm over the leads, 0.5 mm): confirm in the Lattice package drawing that there is no exposed pad. The pinout CSV lists none.
- [x] Delete the T20 parts and ports (FPGA sheet has only U1, its capacitors and FR1)

## 1. FPGA sheet

Details in connections.md section 1.

- [x] VCC (20, 29, 38, 66, 83, 130) on +1V1: 100 nF per pin + 3x 10 µF (C1-C9)
- [x] VCCAUX (17, 53, 96, 132): +2V5 through FR1 to `+2V5_AUX`, 100 nF per pin + 10 µF after the bead (C10-C14)
- [x] VCCIO (137, 122, 100, 70, 86, 16, 36, 9, 43) on +3V3: 100 nF per pin + 10 µF per bank (C15-C30)
- [x] GND (14 pins incl. VSSIO6 on 32); NC 109 and 144 open
- [x] Oscillator Y1 on clock.SchDoc, `CLK25` port to pin 69: bead FR3, 100 nF + 1 µF, R27 33 Ω at the output, OE tied to VDD
- [x] 25 MHz + PLL chosen
- [ ] Delete the net label with empty text (about x=250, y=1040 in sheet units, i.e. 2.5 in / 10.4 in)
- [ ] Y1 footprint is `OSC_ECS-2333-160-BN-TR` (another ECS part): check its land pattern against the ECS-3225MV drawing

## 2. Config sheet

Details in connections.md sections 2 and 3.

- [x] Remove: CBUS pull-ups, CSI, TEST_N, NSTATUS, REF_RES, APX811 supervisor, the old programming header
- [x] CFG_0 (62) and CFG_2 (58) to GND, CFG_1 (59) 4.7 k pull-up (R18)
- [x] PROGRAMN (57): 4.7 k pull-up (R33), reset button S1 to GND
- [x] INITN (55): 4.7 k pull-up (R34). Test point still to add.
- [x] DONE (56): 4.7 k pull-up (R25), LED D1 with R24 1 k. Test point still to add.
- [x] Flash IC5: /CS to 49 (R19 10 k), CLK to 54 (R22 33 Ω, R21 1 k pull-up), DI to 47, DO to 46, /WP R23 and /HOLD R20 10 k pull-ups. Place R22 next to the FPGA in layout (it is drawn on Config_prog).
- [x] JTAG pull-ups: R30 TMS, R31 TDI, R32 TDO (4.7 k up), R26 TCK (4.7 k down)
- [x] FT231XS-R gone
- [x] RP2040 U3 (`SC0914_13_`, footprint `SC091413`) on MCU.SchDoc. [ ] Check the footprint's centre pad is the datasheet's 3.2 mm pad, not a generic large one.
- [x] RP2040 support: supplies and decoupling (C50-C62), VREG_VOUT → DVDD (`RP_DVDD_1v1`), TESTEN to GND, Y2 with R28 1 k and C49/C53 15 pF, boot flash IC4 on QSPI, BOOTSEL S2 through R17 1 k, R29 10 k (mark DNP). [ ] RUN test pad, SWD pads not drawn.
- [x] RP2040 USB: R35/R36 27 Ω at the chip; `USB_DP`/`USB_DN` reach the Power sheet through harness `USB_Data` (2026-12-03).
- [x] RP2040 to FPGA: GPIO16-19 through R39/R40/R37/R38 100 Ω; UARTs and SPI in harness `RPi_Link`; GPIO20 → PROGRAMN through R41 1 k (mark **DNP**); GPIO22/23 ← DONE/INITN
- [ ] RP2040 extras: status LED on GPIO25; ADC on GPIO26-28 (+1V1 via 1 k, +2V5 via 1 k, +5V via 10 k/10 k, 100 nF each); test pads on GPIO29 and the spare GPIOs (0-3, 6, 7, 14, 15, 21, 24)
- [ ] 2x3 JTAG header (3V3 sense, GND, TCK, TDI, TDO, TMS) with 100 Ω series resistors. Not drawn. It is the only way to program the FPGA if the hand-soldered RP2040 (0.4 mm QFN) does not come up.
- [ ] Flash part is now **AT25SF321B-SSHB-T** (IC4 RP2040 boot, IC5 FPGA config), not the W25Q32JV. RP2040 firmware: build with `PICO_DEFAULT_BOOT_STAGE2=boot2_generic_03h` (works with any flash, slower) or `boot2_at25sf128a`. The default `boot2_w25q080` sets the quad-enable bit the Winbond way and may leave an Adesto/Renesas part unable to boot. The ECP5 dual-SPI read (3Bh) is supported by the AT25SF321B.
- [x] CFG straps cross sheets in harness `CFG` (FPGA ↔ Config_prog, 2026-12-03). CFG_0/CFG_2 are tied straight to GND, so those nets are named `GND`; a "multiple names" warning there is expected.

## 3. Memory sheet

- [x] `HR_*` names, harness `HYPERRAM` on both sheets (all 12 entries wired)
- [x] Bank 2 pins as in connections.md section 4; RWDS on pin 95
- [x] No ERC markers on CK# and RFU balls (A2, A5, B1, B5, C2, C5)
- [ ] Test points on `HR_CK_R`, `HR_RWDS`, `HR_DQ0`

## 4. Power sheet

Details in connections.md section 0.

- [x] 1.1 V buck (IC3): R7 84.5 k / R8 100 k = 1.107 V. +1V1 used everywhere.
- [x] Reverse the sequencing: 3.3 V buck EN through 10 k to +5V; its PG to `PG_+3V3` (100 k to +3V3); 1.1 V buck EN on `PG_+3V3`. 1.1 V PG not connected (add No ERC).
- [x] U2 TLV75525PDBVR: +3V3 in, +2V5 out, EN to IN, 1 µF in and out
- [x] 6.8 pF across the upper FB resistor on both bucks
- [x] `+3V3` output is a power port
- [x] USB-C receptacle USB4110-GF-A, 5.1 k on CC1 and CC2, A6+B6 `USB_DP`, A7+B7 `USB_DN`
- [x] D2 USBLC6-4SC6 at J1 on D+, D-, CC1, CC2, pin 5 on VBUS; No ERC on SBU1/SBU2
- [x] `USB_DP` / `USB_DN`: harness `USB_Data` on Power and MCU, joined on TOP (2026-12-03)
- [x] Input protection: `VBUS` (connector) and `+5V` (after F1) split; F1 MF-MSMF050-2, TVS after the fuse, C46 10 µF
- [x] TVS D3 annotated, Comment SMF5.0A. Still check the K/A pad mapping on the SOD-123FL footprint in the PCB
- [ ] Note: C46 10 µF ceramic for now; change to 47 µF electrolytic if the BOM allows (connections.md "USB-C input")
- [x] Buck outputs reach the rails: off-grid wire ends snapped onto the `+3V3` / `+1V1` ports
- [x] OV7670 supply: +3V3 → FR2 → `+3V3_DEVICE` (C43 10 µF, C44 100 nF) → P1 and pull-ups R11-R14
- [ ] FR1, FR2, FR3 are drawn as "Inductor 1u": make them ferrite beads (e.g. Murata BLM18PG121SN1D, 0603, 120 Ω at 100 MHz) so the BOM and the filter behaviour are right
- [ ] Thermal-44 header: own bead from +3V3 when it is drawn (keeps OV7670 noise off the thermal sensor)
- [ ] Optional: 0 Ω jumpers between each regulator output and its rail, FB divider on the regulator side
- [ ] Power-good LED on +3V3
- [ ] U1 (1.1 V) PG: no LED/FET (decided 2026-12-02). Add a test point on +1V1 instead; at bring-up measure it if DONE stays low (1.1 V missing looks the same as a failed configuration on the DONE LED). Keep PG No ERC.
- [ ] Test points on +5V, +3V3, +2V5, +1V1, GND

## 5. Other sheets

Pin pools in connections.md section 5.

- [x] Cameras: one 2x20 header P1 (61203921621) for both modules, pull-ups R11-R14, R15 33 Ω on PCLK (at the header), R16 33 Ω on XCLK (near the FPGA), harnesses `OV7670_link` and `Thermal_link`. No 24C02 EEPROM drawn (dropped?).
- [ ] P1 has only 2 GND pins (2, 23) for 8 data lines + PCLK + XCLK; pins 19, 20, 22, 24-40 (even) are open. If the module cable/adapter allows, tie the spare pins to GND, spread between the signal groups: the return current of the lines switching together then has short paths and the module ground bounces less
- [ ] Harness type spelled `OV7670_Link` on the ports and `OV7670_link` on the connectors: make it the same and check the compile has no harness-type warning
- [x] Video: VGA resistor DAC and HD-15 connector (bank 6, harness `VGA`), drawn and checked 2026-12-02. C64 chosen 2026-12-03: 1 nF 50 V C0G 0603 (250 V not needed, see connections.md "Shield RC"). Still open: confirm HD15-SN-24 is the female version and pin 1 on the footprint.
- UI_Control removed 2026-12-02 (no buttons, LEDs or Pmod). Consider 1-2 LEDs and a button on free bank 7 pins for bring-up (connections.md section 5, "Removed").
- Note: optional 0 Ω / 33–47 Ω footprints on the OV7670 data, `href` and `cam_vsync` lines (connections.md, note under the OV7670 table). Not decided.
- [x] TOP sheet rebuilt with signal harnesses (2026-12-03): 8 sheet symbols, 10 harnesses (11 Signal Harness lines), `CLK25` wire. Details and open checks in [HIERARCHY.md](HIERARCHY.md)
- [x] Compile (2026-12-03, no errors): JTAG three-way joint confirmed. TCK = U1-63 + R26 4.7 k (Config_prog) + R37 100 Ω (MCU); TMS 64 = R30 + R38, TDI 61 = R31 + R39, PROGRAMN 57 = R33 + R41 + S1
- [ ] Project Options » Options: tick **Power Port Names Take Priority** (now off, so the whole GND net is named `CFG_0`); optional: untick Allow Sheet Entries to Name Nets (removes ~70 "multiple names" warnings)
- [ ] Snap off-grid objects: net label `QSPI_SD0` (Config_prog), port `RPi_Link` (MCU)
- [ ] Footprints for the generic R/C/L/LED/switch parts (all "cannot be found"); Passives.PcbLib has only CAPC1608X09M and CAPC2012X14M

## Found in the sheet review (2026-12-02)

Read from the `.SchDoc` files.

- [x] Power: 2.5 V LDO part changed to the 2.5 V version (still `U?`, annotate)
- [ ] FPGA FR1 and Cameras FR2 are placeholders ("Inductor 1u"). When choosing the part: a ferrite bead (120 Ω @ 100 MHz, 0603), not a 1 µH inductor, which with the 10 µF behind it is a high-Q LC filter that rings at load steps
- [x] Config_prog/MCU: JTAG pull-ups and the RP2040 programmer drawn. 2x3 JTAG header still missing (section 2)
- [ ] Passives, LED and switch have no footprints. Assign 0603 footprints and DigiKey part numbers (values and parts chosen in [PASSIVES.md](PASSIVES.md); 10 µF in 0805)
- [x] Cameras: 4.7 k annotated (R11-R14)
- [ ] Mounting holes (4x M3 or M2.5)

## Before layout

Review 2026-12-02 (late), read from the `.SchDoc` files. Blockers first.

- [x] TOP.SchDoc built (2026-12-03): every harness and `CLK25` joined; see [HIERARCHY.md](HIERARCHY.md). Compiled 2026-12-03, JTAG joint confirmed
- [x] `USB_DP` / `USB_DN` between Power and MCU (harness `USB_Data`)
- [x] Annotate: all sheets annotated (2026-12-03)
- [ ] Footprints that are not plain R/C/bead: L1/L2 (pick the real shielded 2.2 µH inductor now, its size sets the buck switching loop that is placed first), D1 LED, S1/S2 buttons
- [ ] Draw the items that change placement: 2x3 JTAG header, RP2040 extras (section 2), test points (+5V, +3V3, +2V5, +1V1, GND, INITN, DONE, `HR_CK_R`, `HR_RWDS`, `HR_DQ0`), mounting holes, 47 µF footprint next to C46, optional FPGA bring-up LED on a free bank 7 pin
- [ ] Mark DNP in the variant: R29 (QSPI_SS 10 k), R41 (PROGRAMN 1 k)
- [ ] Validate the project, no unexplained warnings
- [ ] Create the `.PcbDoc` (none exists yet): 4-layer stack, board outline, net classes (HyperRAM matched group, USB pair, power widths), rooms per sheet
- [x] Check every pin number against FPGA-SC-02033 (all 144 match)
- [x] HyperRAM pins all in bank 2, RWDS on 95
- [ ] Exposed pad on the TQFP-144? The pinout CSV lists none; confirm in the package drawing

## Later

- [ ] Buy the RP2040 (358-SC09147), ABM8-272-T3 crystal and 3x AT25SF321B-SSHB-T (2 used + 1 spare; the schematic now uses this part instead of the W25Q32JVSNIM) with the FPGA
- [ ] Firmware: pico-dirtyJtag with a new `BOARD_TYPE` (pins from connections.md 3a), `CDC_UART_INTF_COUNT 2`, USB max power 500 mA in `usb_descriptors.c`; check the RST pin's idle level before fitting the PROGRAMN 1 k
- [ ] First plug-in: hold BOOTSEL, copy `dirtyJtag.uf2`; Zadig: WinUSB on the DirtyJTAG interface only; test `openFPGALoader -c dirtyJtag --detect`
- [ ] Bring-up option: UrJTAG boundary scan with the LFE5U-25F TQFP-144 BSDL to check FPGA solder joints before any bitstream
- [ ] Decide: buy the LFE5U-25F from Mouser, or the LFE5U-12F from DigiKey (then HyperRAM needed from the start)

---

<sub>**Tooling note (2026-12-02):** after the SamacSys server outage, `symbol.php`/`footprint.php` started sending a stray newline (`0x0A`) before the PNG data, so Altium showed "not a valid Portable Network Graphics image". To fix it locally, `Documents\AltiumLL\AltiumLL.vbs` got a `StripBeforePng` routine, called before each preview `.savetofile` (original saved as `AltiumLL.vbs.bak`). **When SamacSys fix their server**, the patch does nothing and can stay. **If a loader update overwrites the script and previews break again**, re-add the patch. Part downloads had the same problem ("write to file failed": the newline ended up in the `.stp` filename), so they are patched too: `LTrimNL` on the `model.php` reply, `Trim` on `prtName`, and `StripLeadingWS` before each `.stp` save.</sub>
