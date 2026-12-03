# Project status (2026-11-30)

Short summary of where the PCB stands. Details: `PCB/FPGA_Project/Config/REQUIREMENTS.md` (decisions), `PCB/FPGA_Project/Config/connections.md` (nets and pins), `PCB/FPGA_Project/Config/NEXT_STEPS.md` (checklist).

## Project
- Thermal (MI48 / Thermal-44) + optical (OV7670) fusion camera with VGA output. The Verilog runs on a Basys3 today (`Test_v/` is the reference, 100 MHz `clk`). This PCB moves it to a Lattice ECP5 LFE5U-25F-6TG144C (TQFP-144).
- Low cost, hand assembly (0603, SOP/QFP; one 1.0 mm BGA with hot air, flux only), parts from DigiKey (FPGA from Mouser), no Analog Devices/Maxim/LTC.
- Altium project in `PCB/FPGA_Project/`. Drawn for the old T20 and needing changes: FPGA, Config_prog, Memory, Power. TOP rebuilt with signal harnesses (2026-12-03; HIERARCHY.md). Video drawn (VGA). UI_Control removed (2026-12-02).

## Decisions
| Item | Decision |
|---|---|
| FPGA | LFE5U-25F-6TG144C (2026-11-30), replacing the Efinix T20Q144. Test_v fits in block RAM (49-51 of 56 EBR without `uart_dump`); run-time I/O delays for HyperRAM read training; open-source tools. Fallback: LFE5U-12F from DigiKey (HyperRAM then required). |
| Rails | VCC 1.1 V, VCCAUX 2.5 V, all VCCIO 3.3 V. 3.3 V before or with 1.1 V and 2.5 V. |
| Power | USB-C (power + USB 2.0 data). TLV62569 3.3 V starts first; its PG enables the 1.1 V TLV62569 (R1 82 k). TLV75525PDBVR 2.5 V LDO from 3.3 V, 120 Ω bead to VCCAUX. |
| Config | W25Q32JVSNIM, Master SPI (CFG[2:0] = 010), x1 or dual. PROGRAMN button, INITN and DONE pull-ups, DONE LED. No supervisor. |
| Programming | On-board RP2040 (2026-12-02, replaces the FT231XS-R: out of stock) running pico-dirtyJtag: JTAG + two USB-UARTs at the same time, `openFPGALoader -c dirtyJtag`. Extra wires to PROGRAMN, DONE, INITN, ADC rail monitor and an SPI link to the FPGA. 2x3 JTAG header for an external adapter. |
| External memory | One HyperRAM W956A8MBYA5I (3.0 V A version), 8 MB, TFBGA-24 1.0 mm, all pins in bank 2, RWDS on DQS pin 95. Routed on the first board, fitted after the block-RAM bring-up. |
| HyperRAM controller | Own Verilog (no ECP5 vendor IP), LiteX `hyperbus.py` as reference. 25 MHz oversampled, then 50 MHz DDR, then 100 MHz with read training. |
| UART control | Hardware on this board (RP2040). Firmware later: command parser + register file instead of switches, up to 3 Mbaud. |
| Later | DDR3 + HDMI on a small BGA FPGA, only if this board works |

## Fixed pins
Oscillator 69, OV7670 `pclk` 128, HyperRAM RWDS 95 (rest of the HyperRAM on 88-94, 97-99, 102), flash 46/47/49/54, configuration 55-59/62, JTAG 60/61/63/64. Pools for the rest: connections.md section 5.

## Open schematic work
Full list in NEXT_STEPS.md. Main items:
1. New FPGA symbol split by bank, footprint check, delete T20 parts.
2. FPGA sheet decoupling and VCCAUX bead; oscillator on 69.
3. Config sheet: CFG straps, PROGRAMN, INITN, DONE, flash on bank 8 pins, JTAG pull-ups, RP2040 programmer, 2x3 JTAG header.
4. Memory sheet: `PS_*` to `HR_*`, reconnect to bank 2.
5. Power sheet: 1.1 V, reversed sequencing, 2.5 V LDO, plus USB-C with data lines and ESD, protection, `+3V3` power port, 6.8 pF on U2.
6. Cameras, Video, UI, TOP.
7. Before layout: annotate, validate, check pins against FPGA-SC-02033, exposed pad.
8. Buy the 25F (Mouser) or the 12F (DigiKey) and the RP2040 + ABM8-272-T3 crystal (Mouser); 3x W25Q32JVSNIM (End of Life, fine for a one-off board); check HyperRAM stock.

## Porting notes
- `cam_xclk` becomes an `ecppll` EHXPLLL module with the same ports.
- Remove `uart_dump`, split `thermal_frame_ram`, Sobel buffers in LUT RAM, pipeline the optical RAM read.
- Build for the ECP5 early: 100 MHz timing on the -6 part is the main risk.
- `pclk` to `clk` crossings already use synchronisers; keep it that way.

## Tools
Altium `.SchDoc` files can be read with Python `olefile` (FileHeader stream, `|KEY=VALUE|` records). A netlist can be rebuilt by joining wire endpoints, pin ends (LOCATION + PINLENGTH in the PINCONGLOMERATE direction), net labels (record 25), power ports (17) and ports (18).
