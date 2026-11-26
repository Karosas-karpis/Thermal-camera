# Project status (2026-11-26)

Short summary of where the PCB stands. Details: `PCB/FPGA_Project/Config/REQUIREMENTS.md` (decisions), `PCB/FPGA_Project/Config/connections.md` (nets and pins), `PCB/FPGA_Project/Config/NEXT_STEPS.md` (checklist).

## Project
- Thermal (MI48 / Thermal-44) + optical (OV7670) fusion camera with VGA output. The Verilog runs on a Basys3 today (`fusion_v/`, 100 MHz `clk`). This PCB moves it to an Efinix Trion T20Q144 (LQFP-144).
- Low cost, hand assembly (0603, SOP/QFP; one 1.0 mm BGA with hot air), parts from DigiKey, no Analog Devices/Maxim/LTC.
- Altium project in `PCB/FPGA_Project/`. Drawn: TOP, FPGA, Config_prog, Memory, Power. Empty: Cameras, Video, UI_Control.

## Decisions
| Item | Decision |
|---|---|
| FPGA | Trion T20Q144 (symbol T20Q144I4; C3/C4/I3/I4 share the pinout). Not Titanium: BGA only, expensive, not needed. |
| Rails | VCC 1.2 V, all VCCIO 3.3 V. 1.2 V must come up before 3.3 V. |
| Power | USB-C power only, no PD. Two TLV62569PDDCR bucks from 5 V; the 3.3 V one is enabled by the 1.2 V one's PG. |
| Config flash | W25Q32JVSNIM (SOIC-8), SPI Active x1, CBUS[2:0] = 111 via pull-ups |
| Reset | APX811-31UG-7 supervisor on CRESET_N, button on MR |
| CDONE LED | +3V3, 1 k, LED, CDONE: on while configuring (CDONE is open drain, low until done) |
| External memory | One HyperRAM W956A8MBYA5I (3.0 V A version), 8 MB, TFBGA-24 1.0 mm. Replaces 2x ESP-PSRAM64H. Target 640x480 RGB565 (~55 MB/s), triple buffering. |
| HyperRAM controller | Own Verilog; the Efinix core is Titanium/Topaz only. See REQUIREMENTS.md 2b. |
| Later | DDR3 + HDMI on a small BGA FPGA, only if this board works |

## HyperRAM wiring (drawn and checked)
| FPGA pin | Port | RAM ball |
|---|---|---|
| 109, 110, 111 | PS_D0-2 | DQ0-2 |
| 112 | HR_RWDS | RWDS |
| 113 | PS_D3 | DQ3 |
| 114 | PS_SCLK, 33 Ω, net SCLK | CK |
| 115 | PS_CS_N (+10 k pull-up) | CS# |
| 116-119 | PS_D4-7 | DQ4-7 |
| 106 | RESET_MEM | RESET# (internal pull-up) |

CK# and RFU balls open. 100 nF at VCC and both VCCQ + 4.7 µF. Layout: ENIG, NSMD 0.35-0.40 mm pads, check the A1 corner, DQ/RWDS matched within ~5 mm.

## Controller plan (not written yet)
- Trion DDIO set in Interface Designer; RTL sees HI/LO bits per pin.
- Writes on the 100 MHz clock (5 ns DDIO step = 90° of a 50 MHz CK).
- Reads: DDIO capture on a phase-shifted 100 MHz PLL clock, sample chosen by RWDS toggles. Phase found once at bring-up with a built-in memtest.
- Fixed latency (CR0[3]); bursts under tCSM = 4 µs (~400 B at 50 MHz, one RGB565 line = 4 bursts). 150 µs start-up wait.
- Bring-up at 25 MHz CK, then 50 MHz (~85 MB/s usable).
- valid/ready interface, burst DMA frame buffer, SDC I/O constraints.
- Files: `hyperram_phy.v`, `hyperram_ctrl.v`, `hyperram_memtest.v`, testbench with a behavioural RAM model (delay/skew sweep), in a new folder such as `fusion_t20/hyperram/`. Simulator not chosen (Icarus or Vivado xsim).

## Open schematic work
Full list in NEXT_STEPS.md. Main items:
1. Power sheet: pull-up/divider on `PG_+1V2`, 6.8 pF on U2, `+3V3` as a power port, input protection, USB-C connector.
2. PLL filter caps C28-C33 are on `+1V2` instead of the bead outputs. FB1-3 are placeholder inductors; use real ferrite beads.
3. Pin 108: power port text " GND" (leading space) makes a separate net.
4. TOP sheet: entries and wires for `HR_RWDS` and `RESET_MEM`.
5. Start-up pins: TEST_N, NSTATUS, CDONE test point, JTAG pull-ups (check TCK in AN006), REF_RES.
6. Clock: oscillator to a PLLIN pin. 25 MHz + PLL suggested, not decided.
7. Cameras, Video, UI sheets.
8. Before layout: annotate everything, validate, check pins against the Q144 pinout file, bank 4 at 3.3 V, exposed pad.
9. Check DigiKey stock of W956A8MBYA5I and what the "L4" T20 grade means.

## Porting notes
- `clk` is 100 MHz on the Basys3; `cam_xclk` is a Xilinx clocking wizard and becomes a Trion PLL.
- Build the design for the T20 in Efinity early: timing at 100 MHz on Trion is the main risk.
- `pclk` to `clk` crossings already use synchronisers; keep it that way.

## Tools
Altium `.SchDoc` files can be read with Python `olefile` (FileHeader stream, `|KEY=VALUE|` records). A netlist can be rebuilt by joining wire endpoints, pin ends (LOCATION + PINLENGTH in the PINCONGLOMERATE direction), net labels (record 25), power ports (17) and ports (18).
