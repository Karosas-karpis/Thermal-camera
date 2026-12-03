# Hierarchy (TOP.SchDoc with signal harnesses)

How the sheets join. TOP was rebuilt with signal harnesses on 2026-12-03 and checked from the `.SchDoc` / `.Harness` files. Pin-level detail is in `connections.md`; this file is only about the connections between sheets.

## How the connections work (Hierarchical scope)

`HierarchyMode=2` in the `.PrjPcb` = Net Identifier Scope **Hierarchical**:
- A **port** on a child sheet connects only to the matching **sheet entry** on that sheet's symbol on TOP. Two ports with the same name on two sheets are *not* joined until a wire (or harness line) on TOP connects their entries.
- A **net label** never leaves its sheet. That is why the USB lines go through a harness (`USB_Data`) instead of the old `USB_DP` / `USB_DN` labels.
- A **power port** (`+3V3`, `GND`, ...) is global in every mode. Power never goes through TOP.
- A **harness port** works like a port, but carries a whole bundle. On TOP its sheet entry is joined with a **Signal Harness** line (Place » Harness » Signal Harness). An ordinary wire on a harness entry carries nothing.
- Inside a harness, signals match **by entry name**, not by position. The entry lists in the `.Harness` files must be identical on both ends.

## State (2026-12-03)

TOP: 8 sheet symbols, 23 sheet entries, 11 Signal Harness lines and 1 wire. Every line ends on its two (or three) partner entries; no line crosses another.

| Sheet | Harness ports | Plain ports |
|---|---|---|
| FPGA | `JTAG_CFG`, `CFG`, `FPGA_FLASH`, `RPi_Link`, `HYPERRAM`, `OV7670_link`, `Thermal_link`, `VGA` | `CLK25` (Input) |
| Config_prog | `JTAG_CFG`, `CFG`, `FPGA_FLASH`, `QSPI` | |
| MCU | `JTAG_CFG`, `QSPI`, `RPi_Link`, `USB_Data` | |
| Memory | `HYPERRAM` | |
| Cameras | `OV7670_link`, `Thermal_link` | |
| Video | `VGA` | |
| Power | `USB_Data` | |
| clock | | `CLK25` (Output) |

All `.Harness` files (FPGA, MCU, Config_prog, Cameras, Memory, Video, Power) are in the `.PrjPcb`. Keep them there and in git, or the harness types lose their definitions. UI_Control is removed from the project.

## Connections on TOP

| Harness | Sheets | Signals (entry names) |
|---|---|---|
| `JTAG_CFG` | FPGA – Config_prog, branch to MCU (three-way) | `TCK`, `TMS`, `TDI`, `TDO`, `PROGRAMN`, `DONE`, `INITN` |
| `CFG` | FPGA – Config_prog | `CFG_0`, `CFG_1`, `CFG_2` (Master SPI: 0 = GND, 1 = 4.7 k to +3V3, 2 = GND) |
| `FPGA_FLASH` | FPGA – Config_prog | `FPGA_FLASH_CS_N`, `FPGA_FLASH_CLK`, `FPGA_FLASH_MOSI`, `FPGA_FLASH_MISO` |
| `QSPI` | MCU – Config_prog | `QSPI_SS_N`, `QSPI_SCLK`, `QSPI_SD0` … `QSPI_SD3` (RP2040 boot flash) |
| `RPi_Link` | FPGA – MCU | `UART_TX`, `UART_RX`, `UART2_TX`, `UART2_RX`, `RP_SPI_SCK`, `RP_SPI_MOSI`, `RP_SPI_MISO`, `RP_SPI_CS_N` |
| `USB_Data` | Power – MCU | `USB_DP`, `USB_DN` (USB-C A6/B6 and A7/B7 → 27 Ω → RP2040 pins 47/46) |
| `HYPERRAM` | FPGA – Memory | `HR_DQ0` … `HR_DQ7`, `HR_RWDS`, `HR_CK`, `HR_CS_N`, `HR_RESET_N` |
| `OV7670_link` | FPGA – Cameras | `OV7670_D0` … `D7`, `PCLK`, `XCLK`, `VSYNC`, `HREF`, `SCL`, `SDA`, `RESET_N`, `PWDN` (all `OV7670_` prefixed) |
| `Thermal_link` | FPGA – Cameras | `THERMAL_MOSI`, `MISO`, `SCLK`, `CS_N`, `SCL`, `SDA`, `DRDY`, `RST_N` (all `THERMAL_` prefixed) |
| `VGA` | FPGA – Video | `VGA_R3` … `VGA_B0`, `VGA_HSYNC`, `VGA_VSYNC` |

| Wire | From (Output) | To (Input) |
|---|---|---|
| `CLK25` | clock | FPGA (pin 69) |

Never on TOP: power rails (`+5V`, `+3V3`, `+2V5`, `+2V5_AUX`, `+1V1`, `+3V3_DEVICE`, `GND`), and local nets such as `RP_DVDD_1v1`, `FPGA_FLASH_WP_N`, `FPGA_FLASH_HOLD_N`, `VGA_RED`, `PG_+3V3`, `VBUS`, `CC1`, `CC2`.

## Open

- [x] **Confirm the JTAG three-way joint** (compile 2026-12-03: `TCK` = U1-63, R26, R37). The MCU branch ends on the corner of the FPGA→Config_prog harness line at (630, 580) and the file holds no junction there. Compile and click `TCK` in the Navigator: it must list FPGA pin 63, the 4.7 k pull-down (Config_prog) **and** the 100 Ω on MCU. If the MCU side is missing, place a junction at that point or start the branch from a straight section.
- [ ] Compile the whole project and work through the Messages panel (see "Check after compile").
- [ ] Optional, for cleaner PCB net names: rename the FPGA `RPi_Link` labels (`PL5D / UART_RX`, `PB9A / MOSI`, …) to the entry names (`UART_RX`, `RP_SPI_MOSI`, …).
- [ ] Title block on every sheet with `=Title`, `=SheetNumber`, `=SheetTotal`.

## Rules for later changes

- **Re-sync after any child change**: **Design » Sheet Symbol Actions » Synchronize Sheet Entries and Ports**. Never edit an entry by hand; hand-typed entries drift off the port names.
- **Do child-sheet edits before synchronizing.** If Synchronize runs while a harness is half drawn, it creates an incomplete entry; delete it and synchronize again.
- **New harness:** same type name and the same entry list on both sheets, a Signal Harness line to a port on each sheet, then synchronize and draw a Signal Harness line on TOP (not a wire).
- **New sheet:** **Design » Create Sheet Symbol From Sheet**. A sheet with no symbol on TOP is not part of the design (`NoMainPathDocument`), and its parts never reach the PCB.

## Pitfalls

- **Harness definitions must match exactly.** A different spelling or a missing entry on one end gives an ERC error, or one sheet's net silently unconnected. Compare the `.Harness` files if a harness reports a problem.
- **The port name is not the harness type.** On TOP the sheet entry shows the port name, and two ports join by name. The Cameras `OV7670_link` entry still carries the old type `OV7670_Link`; compile refreshes it.
- **Net names through harnesses** default to `HARNESS.ENTRY` (e.g. `JTAG_CFG.TCK`) unless a net label names the wire next to the entry. Most sheets have those labels; MCU and Config_prog JTAG/QSPI wires do not.
- **Power Port Names Take Priority must be on** (Project Options » Options). Without it a net label beats a power port, so the GND net took the name `CFG_0`.
- **`CFG_0` / `CFG_2` are tied straight to GND** on Config_prog, so those nets are named `GND` and the FPGA-side labels `CFG_0` / `CFG_2` lose. A "net has multiple names" warning there is expected and harmless.
- **No per-signal direction in a harness**, so ERC can't warn about two outputs on one harness signal (e.g. `PROGRAMN`: the button and the RP2040 both drive it, on purpose).

## Check after compile

- [ ] Navigator: `TCK` lists FPGA pin 63, the 4.7 k pull-down (Config_prog) and the 100 Ω (MCU). Repeat for `FPGA_FLASH_CLK` (FPGA pin 54 → 33 Ω / 1 k → flash SCK), `HR_CK`, `OV7670_PCLK`, `VGA_R3`, `QSPI_SS_N`, `USB_DP` (USB-C A6/B6 → 27 Ω → RP2040 pin 47), `CFG_1` (FPGA pin 59 → 4.7 k).
- [ ] A net that shows pins from one sheet only is two nets: an entry is not joined on TOP, or a wire misses its harness entry.
- [ ] No `NoMainPathDocument` in `FPGA_Project.PrjPcbStructure`.
- [ ] No power wire and no power sheet entry on TOP.
- [ ] ERC: no "unconnected harness entry" or "harness type conflict" messages.
