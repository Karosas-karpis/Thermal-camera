# Project status (2026-12-03)

Short summary of where the PCB stands. Details:
- [REQUIREMENTS.md](REQUIREMENTS.md): decisions
- [connections.md](connections.md): nets and pins
- [HIERARCHY.md](HIERARCHY.md): sheet joins
- [NEXT_STEPS.md](NEXT_STEPS.md): checklist and bring-up order

## Project
- Thermal (MI48 / Thermal-44) + optical (OV7670) fusion camera with VGA output. The Verilog runs on a Basys3 today (`Test_v/` is the reference, 100 MHz `clk`). This PCB moves it to a Lattice ECP5 LFE5U-25F-6TG144C (TQFP-144).
- Low cost, hand assembly (0603, SOP/QFP; the 1.0 mm BGA HyperRAM and the 0.4 mm QFN RP2040 with hot air), parts from Mouser, no Analog Devices/Maxim/LTC.
- Altium project in `PCB/FPGA_Project/`: 9 sheets (TOP, FPGA, clock, Power, Config_prog, MCU, Memory, Cameras, Video) joined by signal harnesses.
- **The schematic is finished** (2026-12-03): compiles with no errors, netlist checked, all parts annotated and with footprints. **Next: PCB layout.**

## Decisions
| Item | Decision |
|---|---|
| FPGA | LFE5U-25F-6TG144C (2026-11-30), replacing the Efinix T20Q144. Test_v fits in block RAM (49-51 of 56 EBR without `uart_dump`); run-time I/O delays for HyperRAM read training; open-source tools. |
| Rails | VCC 1.1 V, VCCAUX 2.5 V, all VCCIO 3.3 V. 3.3 V before or with 1.1 V and 2.5 V. |
| Power | USB-C (power + USB 2.0 data). IC2 TLV62569 3.3 V starts first; its PG enables IC3 TLV62569 1.1 V (R7/R8 84.5 k / 100 k), which feeds the FPGA through solder bridge SB1. IC6 TLV75525PDBVR 2.5 V LDO from 3.3 V, FB1 bead to VCCAUX. |
| Config | AT25SF321B-SSHB-T (IC5), Master SPI (CFG[2:0] = 010), dual SPI boot. PROGRAMN button S1, INITN/DONE pull-ups, LED1 lit until DONE. |
| Programming + PC link | On-board RP2040 (U3) running stock pico-dirtyJtag: JTAG + two USB-UARTs at the same time (`openFPGALoader -c dirtyJtag`). The board's pins match the firmware's default `BOARD_PICO`; rebuild only for the flash's boot2 (`boot2_generic_03h`). J5 2x3 JTAG header for an external adapter. |
| RP2040 ↔ FPGA | UART0 (bank 7), UART1 + SPI (bank 8), 8-line aux bus with a frame-ready IRQ (bank 7), DONE/INITN sense, PROGRAMN via R41 1 k (fitted; the firmware must drive GPIO20 open-drain, see watch_out_for.md). |
| Cameras | J4 (OV7670) and J3 (Thermal-44), 2x12 sockets, from `+3V3_DEVICE` through FB2. |
| External memory | One HyperRAM W956A8MBYA5I (3.0 V A version), 8 MB, bank 2, RWDS on DQS pin 95. Fitted after the block-RAM bring-up. |
| HyperRAM controller | Own Verilog, LiteX `hyperbus.py` as reference. 25 MHz oversampled, then 50 MHz DDR, then 100 MHz with read training. |
| UART control | Command parser + register file instead of the switches (REQUIREMENTS.md section 8); later an SPI register file and frames over the aux bus/USB. |

## Fixed pins
Oscillator 69, OV7670 `pclk` 128, HyperRAM RWDS 95 (rest of the HyperRAM on 88-94, 97-99, 102), flash 46/47/49/54, configuration 55-59/62, JTAG 60/61/63/64. Full pin plan: connections.md section 5.

## Open
- Layout (NEXT_STEPS.md "Layout").
- Optional label renames for cleaner PCB net names (NEXT_STEPS.md "Before layout").
- Buy parts. Firmware build: open-drain `PIN_RST` and `boot2_generic_03h` (watch_out_for.md).

## Porting notes
- `cam_xclk` becomes an `ecppll` EHXPLLL module with the same ports.
- Remove `uart_dump`, split `thermal_frame_ram`, Sobel buffers in LUT RAM, pipeline the optical RAM read.
- Build for the ECP5 early: 100 MHz timing on the -6 part is the main risk.
- `pclk` to `clk` crossings already use synchronisers; keep it that way.

## Tools
Altium `.SchDoc` files can be read with Python `olefile`:
- The FileHeader stream holds `|KEY=VALUE|` records. Harness connectors and entries (215/216) and signal harness lines (218) are in the `Additional` stream.
- A netlist can be rebuilt by joining:
  - wire endpoints and T-joints
  - pin ends (LOCATION + PINLENGTH in the PINCONGLOMERATE & 3 direction)
  - net labels (25), power ports (17) and ports (18), also where they sit directly on a pin end
  - harness entries (position = connector LOCATION, minus `(DISTANCEFROMTOP + DISTANCEFROMTOP_FRAC1/1e6) x 10`)
- Unannotated parts all share the designator `R?`; key them by record index, or their pins merge.
