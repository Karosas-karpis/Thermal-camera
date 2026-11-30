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

- [ ] Get an LFE5U-25F-6TG144C symbol (DigiKey EDA models or Ultra Librarian). Split it into parts: power, configuration/JTAG, bank 0, 1, 2, 3, 6, 7, 8.
- [ ] Check every pin of the symbol against FPGA-SC-02033 (TQFP144 column)
- [ ] Footprint: TQFP-144, 20 x 20 mm, 0.5 mm. Compare with the T20 LQFP-144 footprint; check for an exposed pad in the Lattice package drawing.
- [ ] Delete the T20 parts and ports (connections.md section 6)

## 1. FPGA sheet

Details in connections.md section 1.

- [ ] VCC (20, 29, 38, 66, 83, 130) on +1V1: 100 nF per pin + 3x 10 µF
- [ ] VCCAUX (17, 53, 96, 132): +2V5 through a 120 Ω bead to `+2V5_AUX`, 100 nF per pin + 10 µF after the bead
- [ ] VCCIO (137, 122, 100, 70, 86, 16, 36, 9, 43) on +3V3: 100 nF per pin + 10 µF per bank
- [ ] GND (14 pins incl. VSSIO6 on 32); NC 109 and 144 open
- [ ] Oscillator to pin 69. Supply per TN-02038 fig. 10.1: +3V3 → 600 Ω bead → VDD, 100 nF + 1 µF at the pin.
- [ ] Decide 100 MHz or 25 MHz + PLL

## 2. Config sheet

Details in connections.md sections 2 and 3.

- [ ] Remove: CBUS pull-ups, CSI, TEST_N, NSTATUS, REF_RES, APX811 supervisor, the old programming header
- [ ] CFG_0 (62) and CFG_2 (58) to GND, CFG_1 (59) 4.7 k pull-up
- [ ] PROGRAMN (57): 4.7 k pull-up, reset button to GND
- [ ] INITN (55): 4.7 k pull-up + test point
- [ ] DONE (56): 4.7 k pull-up, LED (+3V3, 1 k, LED, DONE), test point
- [ ] Flash: /CS to 49 (4.7-10 k pull-up near the flash), CLK to 54 (33 Ω near the FPGA, 1 k pull-up), DI to 47, DO to 46. /WP and /HOLD: 10 k pull-ups only.
- [ ] JTAG (60 TDO, 61 TDI, 63 TCK, 64 TMS): 4.7 k pull-ups on TDI/TMS/TDO, 4.7 k pull-down on TCK
- [ ] FT231XS-R (connections.md section 3a): VCC from +5V via bead, VCCIO on +3V3, 27 Ω + 47 pF on D+/D-, RESET# to VCCIO, TXD/RXD to `UART_RX`/`UART_TX`, DSR/DCD/RI/CTS to TCK/TMS/TDI/TDO through 100 Ω, 2 activity LEDs on CBUS1/CBUS2
- [ ] 2x3 JTAG header (3V3 sense, GND, TCK, TDI, TDO, TMS) with 100 Ω series resistors; replaces the SSK05 header

## 3. Memory sheet

- [ ] Rename ports `PS_*` to `HR_*` on both sheets (`PS_SCLK` to `HR_CK`, `RESET_MEM` to `HR_RESET_N`)
- [ ] Connect to bank 2 pins (connections.md section 4); RWDS on pin 95
- [ ] No ERC markers on CK# and RFU balls (A2, A5, B1, B5, C2, C5)
- [ ] Test points on `HR_CK_R`, `HR_RWDS`, `HR_DQ0`

## 4. Power sheet

Details in connections.md section 0.

- [ ] U1: R1 100 k to 82 k (1.1 V). Rename +1V2 to +1V1 everywhere.
- [ ] Reverse the sequencing: U2 (3.3 V) EN through 10 k to +5V; U2 PG to `PG_+3V3` (100 k to +5V, 220 k to GND); U1 EN on `PG_+3V3`. U1 PG not connected (No ERC).
- [ ] U3 TLV75525PDBVR: +3V3 in, +2V5 out, EN to IN, 1 µF in and out
- [ ] U2 capacitor across R1: 6.5 pF to 6.8 pF
- [ ] `+3V3` output is a sheet port, change it to a power port
- [ ] USB-C 16-pin USB 2.0 receptacle (USB4105-GF-A): 5.1 k on CC1 and on CC2, A6+B6 to `USB_DP`, A7+B7 to `USB_DM`, USBLC6-2SC6 at the connector, `USB_DP`/`USB_DM` ports to Config_prog
- [ ] Input protection: PTC fuse, 5 V TVS, 22-47 µF electrolytic at the connector (regulators are 6 V max)
- [ ] Camera supply branch: ferrite bead + 10 µF from +3V3
- [ ] Optional: 0 Ω jumpers between each regulator output and its rail, FB divider on the regulator side
- [ ] Power-good LED on +3V3
- [ ] Test points on +5V, +3V3, +2V5, +1V1, GND

## 5. Other sheets

Pin pools in connections.md section 5.

- [ ] Cameras: OV7670 header (`pclk` on pin 128), Thermal-44 header, SCCB/I2C pull-ups, series resistors on XCLK/PCLK, 24C02 EEPROM
- [ ] Video: VGA resistor DAC and connector (bank 6)
- [ ] UI: 5 buttons, 4-6 LEDs, power-good LED, Pmod header (bank 3)
- [ ] TOP sheet: sheet entries and wires for all ports (new `HR_*`, `UART_*` from Config_prog to the FPGA, `USB_DP`/`USB_DM` from Power to Config_prog, camera, VGA, UI)

## Before layout

- [ ] Annotate the whole project at once (designators are still `?` outside the FPGA sheet)
- [ ] Validate the project, no unexplained warnings
- [ ] Check every pin number against FPGA-SC-02033
- [ ] HyperRAM pins all in bank 2, RWDS on 95
- [ ] Exposed pad on the TQFP-144? If so, GND it

## Later

- [ ] Buy the FT231XS-R from Mouser with the FPGA (DigiKey has none until March 2027)
- [ ] First plug-in: FT_PROG Max Bus Power 500 mA; Windows latency timer 1 ms; test `openFPGALoader -b ulx3s --detect`
- [ ] Decide: buy the LFE5U-25F from Mouser, or the LFE5U-12F from DigiKey (then HyperRAM needed from the start)
