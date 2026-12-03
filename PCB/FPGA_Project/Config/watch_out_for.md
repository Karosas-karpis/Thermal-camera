# Watch out for

Risks that don't show up as schematic errors: firmware, power-up states, parts that look right but aren't.

## R41: RP2040 GPIO20 → PROGRAMN (1 k)

- **Risk:** if GPIO20 is a push-pull output driving low, PROGRAMN stays low and the FPGA never configures. R33 (4.7 k pull-up) can't overpower an actively driven pin. The 1 k only limits the current to ~3 mA, so nothing is damaged.
- **Safe states:** blank RP2040, BOOTSEL mode, and RP2040 in reset all leave GPIO20 as an input with a weak pull-down. R33 wins and the FPGA configures normally.
- **Fix:** in the pico-dirtyJtag build (needed anyway for `boot2_generic_03h`), drive `PIN_RST` open-drain. For a low, make it an output at 0; otherwise leave it as an input and let R33 pull the line high. R41 is fitted.
- **Don't:** flash the stock Pico `.uf2` with R41 fitted. If the FPGA won't configure, suspect this first: reflash, or lift R41.

## RP_SPI_CS_N on FPGA pin 48 (SN/CSN)

- **Risk:** at reset, RP2040 GPIO9 has a weak pull-down, and stock pico-dirtyJtag never touches it, so the line sits low. Pin 48 is also the ECP5's slave-SPI chip select. It's unclear whether this matters in Master SPI boot.
- **Fixed (2026-12-03):** R57 10 k pull-up to +3V3 on `RP_SPI_CS_N`.

## RP2040 boot flash (AT25SF321B)

- **Risk:** the Pico SDK's default boot2 (`boot2_w25q080`) sets the quad-enable bit the Winbond way. On this flash the RP2040 may never run its firmware.
- **Fix:** build with `PICO_DEFAULT_BOOT_STAGE2=boot2_generic_03h`. This is never a brick: hold BOOTSEL and reflash.

## DONE LED (LED1) polarity

- **Behaviour:** the cathode is on DONE, so the LED is **on while not configured** and **off when done**. That's deliberate.
- **Don't:** flip it to DONE → LED → GND. The LED would clamp DONE near 1.8 V, below the 2.0 V logic-high threshold, and the FPGA might never finish starting up. Label the LED on the silkscreen.

## SB1: +1V1 solder bridge

- **Behaviour:** SB1 sits between the 1.1 V buck and the FPGA core. Open, the FPGA has no core supply: nothing configures, DONE stays low and LED1 stays on. It looks exactly like a configuration failure.
- **Use:** leave it open for the first power-up, measure 1.05-1.15 V on the regulator side (C38), then close it. Bring-up order in NEXT_STEPS.md.

## Harness entries need a wire

- **Risk:** a pin end or net label placed directly on a harness entry, without a wire, may not join the harness signal (it happened to `RP_D0`/`RP_D2` on 2026-12-03). The compile gave no error for it.
- **Check:** after any harness change, click the net in the Navigator and confirm it lists pins on both sheets.
