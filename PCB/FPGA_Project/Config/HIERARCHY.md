# Hierarchy

Top-sheet work for `FPGA_Project`. Port names already drawn on the sheets stay, including `PCLK`, `xlk`, `SCL`, `SDA`, `D0`–`D7`, `CCLK/MCLK`, `PB15A / CSSPIN`, `PB11B / MOSI`, and `PB11A / MISO`.

`connections.md` uses shorter names for some of the same signals (`pclk`, `xclk`, `sioc`, `siod`, `d[0]`–`d[7]`, `SPI_CLK`, `SPI_CS_N`, `SPI_MOSI`, `SPI_MISO`, `USB_DM`). Those describe the pin and the HDL name. They are not a rename list.

Net Identifier Scope stays **Hierarchical**. Under that scope a power port is global, and a signal port connects only upward to its own sheet entry. The same text on two sheet symbols becomes one net only where `TOP` joins the two entries with a wire or with one net label on both entries.

## Ports that already match

One port on the FPGA sheet and one on the other sheet, same text. `TOP` wires each pair. Power rails are not in this list.

| Other sheet | Ports |
|---|---|
| Memory | `HR_DQ0` … `HR_DQ7`, `HR_RWDS`, `HR_CS_N`, `HR_CK`, `HR_RESET_N` |
| Config_prog | `CFG_0`, `CFG_1`, `CFG_2`, `PROGRAMN`, `INITN`, `DONE`, `CCLK/MCLK`, `PB15A / CSSPIN`, `PB11B / MOSI`, `PB11A / MISO` |
| Cameras | `D0` … `D7`, `PCLK`, `xlk`, `SCL`, `SDA`, `cam_vsync`, `href`, `cam_reset`, `pwdn` plus two trailing spaces, `thermal_rst_n`, `thermal_drdy`, `thermal_SDA`, `thermal_SCL`, `thermal_CS_N`, `thermal_SCLK`, `thermal_MISO`, `thermal_MOSI` |

The cameras sheet already has one of each of those ports. The flash signals stay ports: the W25Q32 is on Config_prog and the pins are on the FPGA sheet, so `CCLK/MCLK`, `PB15A / CSSPIN`, `PB11B / MOSI`, and `PB11A / MISO` have to cross.

`pwdn` on both sheets is the four letters plus two spaces. Synchronize that entry. Retyping `pwdn` on `TOP` creates a different net.

## Child-sheet edits

Do these before creating sheet symbols. Sheet entries copy the port name and the I/O type at synchronize time.

- [ ] Delete the extra `DONE` port on FPGA.SchDoc. Two exist. Keep the one beside pin 56 (about x=370, y=690). Delete the one off the sheet (about x=−384, y=340). A second port of the same name on one sheet makes synchronize try to add two sheet entries with one name.
- [ ] Set I/O types. Every port is Bidirectional today, so the ERC cannot see two outputs tied together. Set the driver sheet to Output and the receiver sheet to Input. Leave the open-drain and data buses Bidirectional on both sheets.

FPGA Output, other sheet Input:

| Ports | Other sheet |
|---|---|
| `HR_CS_N`, `HR_CK`, `HR_RESET_N` | Memory |
| `CCLK/MCLK`, `PB15A / CSSPIN`, `PB11B / MOSI` | Config_prog |
| `xlk`, `cam_reset`, `pwdn` (with the two spaces), `thermal_rst_n`, `thermal_CS_N`, `thermal_SCLK`, `thermal_MOSI` | Cameras |

FPGA Input, other sheet Output:

| Ports | Other sheet |
|---|---|
| `PB11A / MISO` | Config_prog |
| `D0` … `D7`, `PCLK`, `cam_vsync`, `href`, `thermal_drdy`, `thermal_MISO` | Cameras |

Bidirectional on both sheets: `HR_DQ0` … `HR_DQ7`, `HR_RWDS`, `SCL`, `SDA`, `thermal_SCL`, `thermal_SDA`, `CFG_0`, `CFG_1`, `CFG_2`, `PROGRAMN`, `INITN`, `DONE`. The strap resistors and the open-drain pins are not a single push-pull driver, so a direction on them only adds ERC noise.

The 33 Ω on the HyperRAM clock stays on the memory sheet. Both ports remain `HR_CK`. `HR_CK_R` is the local net from that resistor to the RAM pin. The part is still placed next to the FPGA on the PCB; the sheet does not set the coordinates.

## Ports to add when the part is drawn

Same new name on both sheets. Then synchronize again. Hand-drawn sheet entries drift off the port text.

| Ports | Sheets | Direction |
|---|---|---|
| `USB_DP`, `USB_DN` | Power and Config_prog | Bidirectional both. The Power sheet already has these net labels. A label there does not reach Config_prog. Use `USB_DN`, which is the label on the sheet. |
| `UART_TX` | FPGA Output, Config_prog Input | FPGA pin to FT231XS RXD |
| `UART_RX` | FPGA Input, Config_prog Output | FT231XS TXD into the FPGA |
| `TCK`, `TMS`, `TDI` | FPGA Input, Config_prog Output | FT231XS and the 2x3 header drive these, through the 100 Ω resistors on Config_prog |
| `TDO` | FPGA Output, Config_prog Input | FPGA pin to FT231XS CTS# and the header |

Video and UI, once those sheets have circuits: one port name, used on that sheet and on the FPGA sheet, then synchronize and wire. Pin pools are in `connections.md` section 5.

## Top sheet

`TOP.SchDoc` is empty. One sheet symbol per sheet: FPGA, Memory, Config_prog, Power, Cameras. The eight FPGA parts are one symbol. Leave `Thermal44.SchDoc` off `TOP`; it is empty, and the thermal signals are the cameras ports above. Add Video and UI when they have ports.

- [ ] Set the sheet to A3.
- [ ] **Design » Create Sheet Symbol From Sheet** for each child, after the `DONE` delete and the I/O types.
- [ ] On the FPGA symbol, put memory entries on the right edge, config entries on the bottom, camera entries on the left. Park the other symbols against those edges.
- [ ] Wire each pair of entries that share a name. A short wire between facing entries is enough. Slash and spaces are part of the name (`PB15A / CSSPIN`, `CCLK/MCLK`).
- [ ] Power sheet: no wires until the USB ports exist. `+5V`, `+3V3`, `+2V5`, `+1V1`, `+3V3_DEVICE`, `+3V3_THERMAL_CAM`, and `GND` are power ports and already global. They do not become sheet entries.
- [ ] When `USB_DP` and `USB_DN` exist, wire them from Power to Config_prog only.

`D0`–`D7` and `HR_DQ0`–`HR_DQ7` stay individual ports. A bus entry would have to be named `D[7:0]` / `HR_DQ[7:0]`, which is a different port from `D0` and `HR_DQ0`. Parallel wires between adjacent symbols keep the names and stay readable.

These stay off `TOP` as well: `PG_+3V3` and `VBUS` (labels on the power sheet), `+2V5_AUX` (power port on the FPGA sheet, after the bead), `HR_CK_R`, and the flash `/WP` and `/HOLD` pull-ups.

## Check

- [ ] Compile. Click `HR_CS_N` on the FPGA sheet: the RAM ball on the memory sheet highlights too. The same for `PCLK` (camera header) and `CCLK/MCLK` (flash CLK).
- [ ] A net that highlights on only one sheet is two nets. The sheet entries are not joined, or a port is sitting just off its wire. The port has to touch the wire; the name alone does not pick up another net on that sheet.
- [ ] Navigator shows one `HR_CS_N`, with pins from both sheets. Two entries means `TOP` did not join them.
- [ ] No power wire and no `+3V3` sheet entry on `TOP`.
