# Hierarchy (TOP.SchDoc rebuild with signal harnesses)

Guide for rebuilding `TOP.SchDoc`. Most signals between sheets now travel in **signal harnesses**; only four plain ports and two USB lines are left. Port and harness names below were read from the `.SchDoc` and `.Harness` files on 2026-12-02 (late evening). Pin-level detail is in `connections.md`; this file is only about how the sheets join.

## How the connections work (Hierarchical scope)

`HierarchyMode=2` in the `.PrjPcb` = Net Identifier Scope **Hierarchical**:
- A **port** on a child sheet connects only to the matching **sheet entry** on that sheet's symbol on TOP. Two ports with the same name on two sheets are *not* joined until a wire (or harness line) on TOP connects their entries.
- A **net label** never leaves its sheet. This is why `USB_DP` / `USB_DN` must become ports (below).
- A **power port** (`+3V3`, `GND`, ...) is global in every mode. Power never goes through TOP.
- A **harness port** works like a port, but carries a whole bundle. On TOP its sheet entry is joined with a **Signal Harness** line (Place » Harness » Signal Harness). An ordinary wire on a harness entry carries nothing.
- Inside a harness, signals match **by entry name**, not by position. The entry lists in the `.Harness` files must be identical on both ends.

## Current state

| Sheet | Harness ports | Plain ports | Notes |
|---|---|---|---|
| FPGA | `JTAG_CFG`, `RPi_Link`, `FPGA_FLASH`, `HYPERRAM`, `OV7670_link`, `Thermal_link`, `VGA` | `CFG_0`, `CFG_1`, `CFG_2`, `CLK25` | |
| Config_prog | `JTAG_CFG`, `QSPI`, `FPGA_FLASH` | `CFG_0`, `CFG_1`, `CFG_2` | 2x3 JTAG header not drawn yet |
| MCU | `JTAG_CFG`, `QSPI`, `RPi_Link` | none | `USB_DP`, `USB_DN` are net labels: change to ports |
| Memory | `HYPERRAM` | none | |
| Cameras | `OV7670_link`, `Thermal_link` | none | |
| Video | `VGA` | none | |
| clock | none | `CLK25` | |
| Power | none | none | `USB_DP`, `USB_DN` are net labels: change to ports |
| TOP | | | Empty (cleared for the rebuild) |

Checked 2026-12-02 (late) from the `.SchDoc` files: on every child sheet each harness connector has its signal harness line to its port, and every entry has a wire to the right pin or resistor. The FPGA pins behind each entry match connections.md. So the only missing pieces are TOP itself and the two USB ports.

UI_Control is removed from the project. All `.Harness` files (FPGA, MCU, Config_prog, Cameras, Memory, Video) are in the `.PrjPcb`; keep them there and in git, or the harness types lose their definitions.

## Connections to make on TOP

### Signal harnesses (Signal Harness line between the entries)

| Harness | Sheets | Signals (entry names) |
|---|---|---|
| `JTAG_CFG` | FPGA, Config_prog, MCU (three-way) | `TCK`, `TMS`, `TDI`, `TDO`, `PROGRAMN`, `DONE`, `INITN` |
| `FPGA_FLASH` | FPGA, Config_prog | `FPGA_FLASH_CS_N`, `FPGA_FLASH_CLK`, `FPGA_FLASH_MOSI`, `FPGA_FLASH_MISO` |
| `QSPI` | MCU, Config_prog | `QSPI_SS_N`, `QSPI_SCLK`, `QSPI_SD0` … `QSPI_SD3` (RP2040 boot flash) |
| `RPi_Link` | FPGA, MCU | `UART_TX`, `UART_RX`, `UART2_TX`, `UART2_RX`, `RP_SPI_SCK`, `RP_SPI_MOSI`, `RP_SPI_MISO`, `RP_SPI_CS_N` |
| `HYPERRAM` | FPGA, Memory | `HR_DQ0` … `HR_DQ7`, `HR_RWDS`, `HR_CK`, `HR_CS_N`, `HR_RESET_N` |
| `OV7670_link` | FPGA, Cameras | `OV7670_D0` … `D7`, `PCLK`, `XCLK`, `VSYNC`, `HREF`, `SCL`, `SDA`, `RESET_N`, `PWDN` (all `OV7670_` prefixed) |
| `Thermal_link` | FPGA, Cameras | `THERMAL_MOSI`, `MISO`, `SCLK`, `CS_N`, `SCL`, `SDA`, `DRDY`, `RST_N` (all `THERMAL_` prefixed) |
| `VGA` | FPGA, Video | `VGA_R3` … `VGA_B0`, `VGA_HSYNC`, `VGA_VSYNC` |

`JTAG_CFG` is the only three-way harness: one Signal Harness line from FPGA to Config_prog and a branch to MCU (a junction on a harness line works like on a wire).

### Plain wires

| Port | From (Output) | To (Input) | Note |
|---|---|---|---|
| `CFG_0`, `CFG_1`, `CFG_2` | Config_prog | FPGA | Straps set on Config_prog (Master SPI = 010) |
| `CLK25` | clock | FPGA | Oscillator to pin 69 |
| `USB_DP`, `USB_DN` | Power | MCU | **Make them ports first** on both sheets, Bidirectional |

Never on TOP: power rails (`+5V`, `+3V3`, `+2V5`, `+2V5_AUX`, `+1V1`, `+3V3_DEVICE`, `GND`), and local nets such as `RP_DVDD_1v1`, `FPGA_FLASH_WP_N`, `FPGA_FLASH_HOLD_N`, `VGA_RED`, `PG_+3V3`, `VBUS`, `CC1`, `CC2`.

## Steps

1. **Child sheets first.**
   - [ ] MCU and Power: change `USB_DP` / `USB_DN` from net labels to ports (Bidirectional).
   - [ ] FPGA: delete the empty net label (about x=250, y=1040).
   - [ ] Optional, for cleaner PCB net names: rename the FPGA `RPi_Link` labels (`PL5D / UART_RX`, `PB9A / MOSI`, …) to the entry names (`UART_RX`, `RP_SPI_MOSI`, …).
   - [ ] Compile each sheet on its own and clear its warnings.
2. **Place the symbols** on TOP with **Design » Create Sheet Symbol From Sheet** for all 8 sheets: FPGA, Config_prog, MCU, Memory, Cameras, Video, clock, Power. This creates the sheet entries (harness and plain) from the ports, so names can't be mistyped. Power gets just two entries (the USB lines); that is normal and still needed, because a sheet with no symbol is not part of the hierarchy (`NoMainPathDocument`).
3. **Arrange** (A3 sheet): FPGA in the middle. Memory right, Video right-below, Cameras left, Config_prog and MCU below, clock and Power top-left. Put each entry on the edge facing its partner.
4. **Connect**: Signal Harness lines for the 8 harnesses, wires for `CFG_0-2`, `CLK25`, `USB_DP`, `USB_DN`.
5. **Re-sync after any child change**: **Design » Sheet Symbol Actions » Synchronize Sheet Entries and Ports**. Never edit an entry by hand; hand-typed entries drift off the port names.
6. **Title block** on every sheet with `=Title`, `=SheetNumber`, `=SheetTotal`.

## Pitfalls

- **Harness definitions must match exactly.** A different spelling or a missing entry on one end gives an ERC error, or one sheet's net silently unconnected. The `.Harness` files list each type's entries; compare them if a harness reports a problem.
- **The port name is not the harness type.** On TOP the sheet entry shows the port name, and two ports join by name. `OV7670_link` (port) vs `OV7670_Link` (old type on the Cameras port) is a stale type: compile refreshes it.
- **Do child-sheet edits before synchronizing.** If Synchronize runs while a harness is half drawn, it creates an incomplete entry; delete it and synchronize again.
- **Net names through harnesses** default to `HARNESS.ENTRY` (e.g. `JTAG_CFG.TCK`) unless a net label names the wire next to the entry. Most sheets have those labels; MCU and Config_prog JTAG/QSPI wires do not yet.
- **Port I/O types** stay useful on plain ports (`CFG_*` Output on Config_prog, Input on FPGA). Harness ports have no per-signal direction, so ERC can't warn about two outputs on one harness signal (e.g. `PROGRAMN`: button and RP2040 both drive it, on purpose).

## Check after compile

- [ ] Navigator: click `TCK`. It lists FPGA pin 63, the 4.7 k pull-down (Config_prog) and the RP2040-side 100 Ω (MCU). Repeat for `FPGA_FLASH_CLK` (FPGA pin 54 → 33 Ω/1 k → flash SCK), `HR_CK`, `OV7670_PCLK`, `VGA_R3`, `QSPI_SS_N`, `USB_DP` (USB-C A6/B6 → 27 Ω → RP2040 pin 47).
- [ ] A net that shows pins from one sheet only is two nets: an entry is not joined on TOP, or a wire misses its harness entry.
- [ ] No `NoMainPathDocument` in `FPGA_Project.PrjPcbStructure`.
- [ ] No power wire and no power sheet entry on TOP.
- [ ] ERC: no "unconnected harness entry" or "harness type conflict" messages.
