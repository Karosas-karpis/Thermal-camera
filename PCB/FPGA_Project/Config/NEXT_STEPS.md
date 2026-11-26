# PCB schematic: next steps

Checklist for the schematic. Connections are in [connections.md](connections.md), decisions in [REQUIREMENTS.md](REQUIREMENTS.md).

## Done

- [x] Hierarchical sheet structure
- [x] FPGA power pins and decoupling (VCC, VCCIO, VCCA with ferrite beads)
- [x] Flash decoupling
- [x] Flash wired to the config pins
- [x] CRESET_N: APX811-31UG-7 supervisor, 10 k pull-up, button on MR (`CRESET_MR`)
- [x] Part fixes: flash W25Q32JVSNIM on +3V3, CRESET_MR wire
- [x] CDONE 10 k pull-up and config LED (on while configuring)
- [x] CBUS0/1/2 and CSI 10 k pull-ups
- [x] Flash pull-ups on CFG_SS_N, CFG_CDI2, CFG_CDI3
- [x] Review fixes: C22 short, pin 108 GND, memory caps

## 1. FPGA start-up pins

Without these the chip won't configure. Details in connections.md section 2.

- [ ] TEST_N (74): 10 k pull-up
- [ ] CDONE (34): test point
- [ ] NSTATUS (137): 10 k pull-up + test point
- [ ] TCK/TMS/TDI/TDO: 10 k pull-ups
- [ ] REF_RES (36): 12 k 1 % to GND (check the T20 datasheet)
- [ ] Programming header: 2x7 shrouded 2.54 mm (SPI + JTAG) on the Config sheet (postponed)
- CSO (33) and CBSEL0/1: nothing needed. Don't use pin 33 for anything glitch-sensitive.

## 2. Memory (HyperRAM)

One W956A8MBYA5I (3.0 V) replaces the 2x ESP-PSRAM64H. Details in connections.md section 4.

- [x] W956A8MBYA symbol and TFBGA-24 footprint (A1 corner checked against datasheet section 3)
- [x] PSRAMs removed, HyperRAM placed
- [x] FPGA sheet: `HR_RWDS` on pin 112, `RESET_MEM` on pin 106
- [x] 10 k on `PS_CS_N`, 33 Ω on `PS_SCLK`
- [x] Decoupling: 100 nF at VCC and each VCCQ, one 4.7 µF
- [ ] PLL decoupling: move C28-C33 to the bead outputs (`+1V2_PLL_FBx`), 100 nF at each VCCA pin. Replace the 1 µH placeholders FB1-3 with real ferrite beads (120-600 Ω at 100 MHz).
- [ ] Pin 108: power port text was " GND" (leading space), which makes a separate net. Retype as `GND`.
- [ ] TOP sheet: sheet entries and wires for `HR_RWDS` and `RESET_MEM`
- [ ] No ERC markers on CK# and RFU balls (A2, A5, B1, B5, C2, C5)
- [ ] Optional: rename `PS_*` ports to `HR_*` (`PS_SCLK` to `HR_CK`) on both sheets

## 3. Clock

- [ ] Oscillator output to a PLLIN pin
- [ ] 100 nF on the oscillator supply
- [ ] Optional: oscillator VDD through a small ferrite bead or 10 Ω
- [ ] 100 MHz or 25 MHz + PLL (check the PLL input range)

## 4. Power sheet

Details in connections.md section 0.

- [ ] USB-C connector, power only, 5.1 k on CC1 and on CC2
- [x] U1 TLV62569PDDCR, 5 V to 1.2 V: 100 k / 100 k, 6.8 pF, EN through 10 k to +5V
- [x] U2 TLV62569PDDCR, 5 V to 3.3 V: 453 k / 100 k, EN on `PG_+1V2`, PG No ERC
- [ ] Fix: 100 k from `PG_+1V2` to +5V and 220 k from `PG_+1V2` to GND, next to U1. PG is open drain; without the pull-up U2's EN floats and 3.3 V doesn't start reliably.
- [ ] Fix: U2 capacitor across R1: 6.5 pF to 6.8 pF
- [ ] Fix: `+3V3` output is a sheet port, change it to a power port
- [ ] Check both `PG_+1V2` net labels are spelled the same
- [ ] Input protection: PTC fuse, 5 V TVS, 22-47 µF electrolytic at the connector (regulators are 6 V max)
- [ ] Camera supply branch: ferrite bead + 10 µF from +3V3
- [ ] Optional: 0 Ω jumpers between each regulator output and its rail, FB divider on the regulator side
- [ ] Power-good LED on +3V3
- [ ] Test points on +5V, +1V2, +3V3, GND

## 5. Other sheets

- [ ] Cameras: OV7670 header, Thermal-44 header, SCCB/I2C pull-ups, series resistors on XCLK/PCLK, 24C02 EEPROM
- [ ] Video: VGA resistor DAC and connector
- [ ] UI: buttons, LEDs (CDONE, power-good), DIP switch, 3-pin UART header, Pmod header

## Before layout

- [ ] Annotate the whole project at once (designators are still `?` outside the FPGA sheet)
- [ ] Validate the project, no unexplained warnings
- [ ] Check every pin number against the Efinix Q144 pinout file
- [ ] Bank 4 accepts 3.3 V VCCIO
- [ ] Exposed pad on the Q144 package? If so, GND it

## Later

- [ ] Programmer: buy an FT2232H/FT232H module or find an MPSSE chip. The board has the 2x7 header either way. See REQUIREMENTS.md section 7.
