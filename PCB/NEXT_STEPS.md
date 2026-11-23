# PCB schematic: next steps

Living checklist: tick items off as they are drawn, add new ones as they come up.
Connection details are in [connections.md](connections.md); board-level decisions are in [REQUIREMENTS.md](REQUIREMENTS.md).

## Done

- [x] Hierarchical sheet structure set up
- [x] FPGA power pins and decoupling (VCC, VCCIO, VCCA with ferrite beads)
- [x] Flash decoupling (W25Q32JV)
- [x] PSRAM decoupling (2× APS6404L)

## 1. FPGA start-up pins (FPGA or Config sheet)

Without these the chip will not configure, even with perfect power. Details: connections.md section 2. Verify against the T20 datasheet and AN006.

- [ ] REF_RES (36): 12 kΩ 1% to GND
- [ ] GPIOR_158_TEST_N (74): 10 k pull-up to +3V3
- [ ] CRESET_N (35): 10 k pull-up, reset button to GND, programming header
- [ ] CDONE (34): 10 k pull-up, LED, programming header
- [ ] GPIOL_04_CSI (32): 10 k pull-up to +3V3
- [ ] GPIOL_69_CBSEL1 / GPIOL_70_CBSEL0: levels for SPI active mode (AN006)
- [ ] GPIOL_05_CSO (33): No ERC marker

## 2. Flash and PSRAM pull-ups and the SCLK resistor

- [ ] 10 k pull-ups on CFG_SS_N, CFG_CDI2, CFG_CDI3
- [ ] 10 k pull-up on PS_CS_N
- [ ] 33 Ω series resistor on PS_SCLK (place at the FPGA pin on the PCB)

## 3. Clock

- [ ] Oscillator output to a PLLIN pin
- [ ] 100 nF on the oscillator supply
- [ ] Optional: oscillator VDD through a small ferrite bead or 10 Ω for a quieter clock
- [ ] Decide 100 MHz vs 25 MHz + PLL (check the Trion PLL reference input range)

## 4. Power sheet

- [ ] USB-C connector with CC resistors (5.1 k on CC1 and CC2)
- [ ] 5 V → 1.2 V regulator
- [ ] 5 V → 3.3 V regulator, EN driven by the 1.2 V power-good
- [ ] Supervisor holding CRESET_N low until both rails are good

## 5. Remaining sheets

- [ ] Cameras: OV7670 header, Thermal-44 header, SCCB/I²C pull-ups, series resistors on XCLK/PCLK, 24C02 EEPROM
- [ ] Video: VGA resistor DAC and connector
- [ ] UI: buttons, LEDs (incl. CDONE and power-good), DIP switch, CH340, Pmod header

## Before the PCB layout

- [ ] Validate the project with no unexplained warnings
- [ ] Check every pin number against the symbol and the Efinix Q144 pinout file
- [ ] Bank 4 accepts 3.3 V VCCIO (T20 datasheet)
- [ ] No exposed pad on the Q144 package (or GND it)
