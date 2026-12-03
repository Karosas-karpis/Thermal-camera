# PCB: next steps

Checklist. Connections are in [connections.md](connections.md), decisions in [REQUIREMENTS.md](REQUIREMENTS.md), sheet joins in [HIERARCHY.md](HIERARCHY.md), non-obvious risks in [watch_out_for.md](watch_out_for.md).

## State (2026-12-03)

The schematic is finished and ready for layout. The project compiles with **no errors**. A netlist rebuilt from the `.SchDoc` files traces every signal to the intended pins. All parts are annotated, and every part has a footprint assigned (owner checked the footprints).

The remaining compile warnings are expected and harmless:
- `CLK25`: IO pin + Input port (only a type mismatch).
- GND contains IO pins (USB-C GND pins, CFG_0/CFG_2 tied low on purpose).
- "No driving source" on pull-up-only nets (CFG_1, PROGRAMN, TCK, TDI, TMS, the oscillator supply after FB3).
- "Multiple names" on every harness net: the net label plus the harness entry name. This is intended, so the PCB nets get the label names.
- Off-grid TPs and a few labels/ports (cosmetic; they still connect).
- An empty net label on FPGA.SchDoc at (250, 1040). Harmless, and it couldn't be found to delete.

## What was done (2026-12-03)

- **Review fixes:** thermal I2C pull-ups annotated (R11/R12); R57 10 k pull-up added on `RP_SPI_CS_N`, because FPGA pin 48 is also the slave-SPI chip select and the RP2040 pulls GPIO9 down at reset; stray `CLK27` label removed.
- **Cameras:** the 2x20 header P1 was removed. The modules plug into J4 (OV7670) and J3 (Thermal-44), two 2x12 sockets.
- **JTAG header J5** (2x3) drawn.
- **Test pads:**
  - INITN (TP1), DONE (TP2), PROGRAMN (TP3)
  - +5V (TP4), +3V3 (TP5), +2V5 (TP6), +1V1 (TP10)
  - RUN (TP11), RP_DVDD_1v1 (TP13), SWCLK (TP14), SWDIO (TP15)
  - GND: TP7, TP8, TP9
- **SB1** solder bridge between IC3's output and the FPGA core (+1V1). The feedback divider is on the regulator side, so 1.1 V can be checked before the FPGA is connected.
- **RP2040 aux bus** in harness `RPi_Link`: `RP_D0`-`RP_D3` (R58-R61 100 Ω), `RP_CLK`, `RP_STB`, `RP_IRQ`, `RP_SPARE` (connections.md section 3a).
- **LED2** + R62 1 k on GPIO25 (pico-dirtyJtag activity LED).
- **Removed after review:** the series jumpers on DONE/INITN/PROGRAMN, TESTEN, UART0, the 3.3 V buck input, the 2.5 V path and the VGA shield. Each could leave a configuration pin floating or break the buck's input loop.
- **Compile:** no errors.

## Before layout (optional cleanups)

- [ ] Rename the FPGA-side `RPi_Link` labels (`PB4A / RP_SPI_SCK`, `PB9A / MOSI`, …) to the entry names. Otherwise those odd names appear as PCB net names.
- [ ] Rename the RP2040-side labels of the aux bus to `RP_D0_R` … `RP_D3_R`. Right now both sides of R58-R61 are named `RP_D0` … `RP_D3`, two different nets with one name.
- [ ] Set the `CLK25` port on FPGA.SchDoc to Bidirectional to silence its warning.
- [ ] Mark DNP in the variant: R29 (QSPI_SS 10 k). R41 is fitted (watch_out_for.md).

## Layout

- [ ] **Design » Update PCB Document**; check the ECO list (every component and net once), then execute.
- [ ] 4-layer stack, board outline, mounting holes (4x M3 or M2.5; not in the schematic, place them in the PCB).
- [ ] Net classes: HyperRAM group (DQ0-7, RWDS, CK within ~5 mm), USB pair, power widths (+1V1 through SB1 up to ~1 A).
- [ ] Placement order, most constrained first:
  - buck loops (VIN cap, IC, inductor, output cap tight, solid GND)
  - USB D+/D- short with GND under it, 27 Ω at the RP2040
  - HyperRAM within ~25 mm of bank 2
  - Y1 next to FPGA pin 69, R27 at Y1
  - RP2040 crystal close to XIN/XOUT
  - 100 nF at every power pin
  - VGA DAC resistors at the connector
  - R22 (flash clock 33 Ω) next to the FPGA
- [ ] Test pads directly on the traces, each with a GND pad nearby.
- [ ] Still unconfirmed:
  - no exposed pad on the TQFP-144 (Lattice package drawing; the pinout CSV lists none)
  - D3 cathode (K) on the +5V pad of the SOD-123FL footprint
  - J2 (HD15-SN-24) is the female socket, with pin 1 where the footprint says
- [ ] Leave room for a 47 µF electrolytic next to C46 (connections.md "USB-C input").

## Bring-up order

1. Solder only the power section: J1, F1, D2, D3, IC2/IC3, L1/L2, dividers, capacitors, IC6, FB1. Leave SB1 open.
2. Plug in USB and measure:
   - TP4 = 5 V
   - TP5 = 3.3 V
   - TP6 = 2.5 V
   - 1.1 V at C38 / the IC3 side of SB1 (1.05-1.15 V)
   
   Then close SB1.
3. Solder the FPGA, RP2040, flashes and the rest. The HyperRAM can wait until block-RAM designs run.
4. RP2040: a blank flash starts the USB bootloader by itself. Copy `dirtyJtag.uf2` (built with `PICO_DEFAULT_BOOT_STAGE2=boot2_generic_03h`). Zadig: WinUSB on the DirtyJTAG interface only. Then `openFPGALoader -c dirtyJtag --detect`.
5. Optional: UrJTAG boundary scan with the LFE5U-25F TQFP-144 BSDL to check the FPGA solder joints before any bitstream.

## Later

- [ ] Buy: FPGA, RP2040 (358-SC09147), ABM8-272-T3, 3x AT25SF321B-SSHB-T (2 used + 1 spare).
- [ ] Firmware: stock pico-dirtyJtag pins already match the board (connections.md 3a); rebuild for boot2, USB max power 500 mA and an open-drain `PIN_RST` (GPIO20). Never flash the stock `.uf2` with R41 fitted (watch_out_for.md).
- [ ] UART control in the FPGA (REQUIREMENTS.md section 8), then the SPI register file and the aux bus for frames.
- [ ] Not drawn, can't be added later: ADC rail monitors on GPIO26-28, HyperRAM test pads, optional 0 Ω footprints on the OV7670 data lines.

---

<sub>**Tooling note (2026-12-02):** after the SamacSys server outage, `symbol.php`/`footprint.php` started sending a stray newline (`0x0A`) before the PNG data, so Altium showed "not a valid Portable Network Graphics image". To fix it locally, `Documents\AltiumLL\AltiumLL.vbs` got a `StripBeforePng` routine, called before each preview `.savetofile` (original saved as `AltiumLL.vbs.bak`). **When SamacSys fix their server**, the patch does nothing and can stay. **If a loader update overwrites the script and previews break again**, re-add the patch. Part downloads had the same problem ("write to file failed": the newline ended up in the `.stp` filename), so they are patched too: `LTrimNL` on the `model.php` reply, `Trim` on `prtName`, and `StripLeadingWS` before each `.stp` save.</sub>
