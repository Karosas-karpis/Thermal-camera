# Passives: values, packages, part numbers

Chosen 2026-12-02 from the parts drawn on the sheets. Supplier: **Mouser**. The FT231XS was replaced by an RP2040 on 2026-12-02; its parts are in the "RP2040 programmer" table below (not drawn yet).

✅ **Checked by me** = I checked the part on Mouser myself and it is final. "Confirmed" means a Mouser product page for that exact part was found on 2026-12-02 (by search, not checked by me). Check live stock before ordering; regional Mouser pages showed different stock levels.

## Package rule

- **0603** for resistors, 100 nF, 1 µF, 4.7 µF, pF capacitors and beads.
- **0805** for the bulk 10 µF capacitors (DC bias, see the explanation in chat / below).
- Footprints: IPC-7351 **density level M (Most)** in the Altium IPC Footprint Wizard: longer pads, room for the iron tip. Under the TQFP, use level N for the 100 nF if M doesn't fit.
- Resistors: all Yageo RC0603FR-07 series, 1 %, 0.1 W. Mouser number = `603-` + manufacturer number.

DC bias: an X5R/X7R ceramic loses capacitance with DC voltage, and the smaller the case, the more it loses. A 10 µF 0603 10 V part keeps ~3-4 µF at 5 V; the 0805 25 V part keeps ~6-7 µF. The bucks' loop compensation assumes the real capacitance.

## Capacitors

| Value | Designators | Qty | Manufacturer number | Mouser number | Status |
|---|---|---|---|---|---|
| 100 nF 50 V X7R 0603 | FPGA C1-C6, C11-C23; Memory C31, C32, C34; Cameras C44; Config C45; Clock C47 | 25 | Yageo CC0603JRX7R9BB104 | [Mouser page](https://www.mouser.lt/en/ProductDetail/YAGEO/CC0603JRX7R9BB104?qs=57cj7OiSijmjSM%252BQadQODQ%3D%3D) | ✅ **Checked by me** (2026-12-02), €0.107 each. ±5 % (J), X7R, 50 V (9). Alternatives with the same specs: Samsung CL10B104KB8NNNC (187-CL10B104KB8NNNC), Stackpole CML0603X7R104KT50V |
| 10 µF 25 V X5R **0805** | FPGA C7-C10, C24-C30; Power C35, C37, C38, C40, C46; Cameras C43 | 17 | Murata GRM21BR61E106KA73K | [Mouser page](https://www.mouser.lt/en/ProductDetail/Murata-Electronics/GRM21BR61E106KA73K?qs=hNud%2FORuBR1gmy53p902Zw%3D%3D) | ✅ **Checked by me** (2026-12-02). 0805, 1.25 mm high, X5R, 25 V, ±10 %. Alternative: Samsung CL21A106KAYNNNE (187-CL21A106KAYNNNE) |
| 4.7 µF 16 V X5R 0603 | Memory C33 | 1 | Yageo CC0603KRX5R7BB475 | [Mouser page](https://www.mouser.lt/en/ProductDetail/YAGEO/CC0603KRX5R7BB475?qs=sGAEpiMZZMukHu%252BjC5l7YTB5Qh3V8YBbSsmVjrJtBNY%3D) | ✅ **Checked by me** (2026-12-02). ±10 % (K), X5R, 16 V (7). Alternative: Samsung CL10A475KO8NNNC (187-CL10A475KO8NNNC) |
| 1 µF 16 V X7R 0603 | Power C41, C42; Clock C48 | 3 | Taiyo Yuden EMF107B7105KAHT | [Mouser page](https://www.mouser.lt/en/ProductDetail/TAIYO-YUDEN/EMF107B7105KAHT?qs=sGAEpiMZZMsh%252B1woXyUXj3%2F0vCYPokIkoJkxDGkCZ3U%3D) | ✅ **Checked by me** (2026-12-02). 1 µF ±10 %, **16 V X7R**, AEC-Q200. Highest DC on these caps is 3.3 V. Alternative: Samsung CL10A105KB8NNNC (187-CL10A105KB8NNNC, 50 V X5R) |
| 6.8 pF 50 V **C0G** 0603 ±0.25 pF | Power C36, C39 | 2 | Yageo AC0603CRNPO9BN6R8 | 603-AC0603CRNPO9BN6R ([Mouser page](https://www.mouser.lt/en/ProductDetail/YAGEO/AC0603CRNPO9BN6R8?qs=sGAEpiMZZMsh%252B1woXyUXj1gwHyOR53RaVVtlMurWwoM%3D)) | ✅ **Checked by me** (2026-12-02). C0G, 50 V, ±0.25 pF, AEC-Q200. Alternative: Murata GRM1885C1H6R8DA01D (81-GRM1885C1H6R8DA01D, ±0.5 pF) |

C37 and C40 value text fixed to `10uF` (2026-12-02); all 10 µF now match.

## Resistors (Yageo RC0603FR-07…L, 1 %, 0603)

| Value | Designators | Qty | Manufacturer number | Status |
|---|---|---|---|---|
| 33 Ω | Memory R2; Cameras R15, R16; Config R21; Clock R27 | 5 | RC0603FR-0733RL | ✅ **Checked by me** (2026-12-02), [Mouser page](https://www.mouser.lt/en/ProductDetail/YAGEO/RC0603FR-0733RL?qs=diQw95jMAeMotgif2GSHTQ%3D%3D) |
| 1 k | Config R20, R24 | 2 | Yageo RE0603FRE071KL | ✅ **Checked by me** (2026-12-02), [Mouser page](https://www.mouser.lt/en/ProductDetail/YAGEO/RE0603FRE071KL?qs=HEu%2FF%2FCqxzKyT%252Be3vvTpmw%3D%3D). 1 k, 1 %, 0.1 W, 0603 |
| 4.7 k | Cameras R11-R14; Config R18, R22, R25, R26 | 8 | RC0603FR-074K7L | ✅ **Checked by me** (2026-12-02), [Mouser page](https://www.mouser.lt/en/ProductDetail/YAGEO/RC0603FR-074K7L?qs=gt6vzsuosg37y0l7Vt36bQ%3D%3D) |
| 5.1 k | Power R9, R10 | 2 | RC0603FR-075K1L | ✅ **Checked by me** (2026-12-02), [Mouser page](https://www.mouser.lt/en/ProductDetail/YAGEO/RC0603FR-075K1L?qs=gt6vzsuosg2jUUwxnI2PJQ%3D%3D) |
| 10 k | Memory R1; Power R6; Config R17, R19, R23 | 5 | RC0603FR-7W10KL | ✅ **Checked by me** (2026-12-02), [Mouser page](https://www.mouser.lt/en/ProductDetail/YAGEO/RC0603FR-7W10KL?qs=AQlKX63v8Ru%2F1n5uALWRmg%3D%3D). Same resistor as RC0603FR-0710KL, different packaging code |
| 84.5 k | Power R7 | 1 | RC0603FR-0784K5L | ✅ **Checked by me** (2026-12-02), [Mouser page](https://www.mouser.lt/en/ProductDetail/YAGEO/RC0603FR-0784K5L?qs=2cAdsCoAWREjo4MDJcsMHw%3D%3D). Sets +1V1 = 0.6 V × (1 + 84.5/100) = 1.107 V |
| 100 k | Power R3, R5, R8 | 3 | RC0603FR-7W100KL | ✅ **Checked by me** (2026-12-02), [Mouser page](https://www.mouser.lt/en/ProductDetail/YAGEO/RC0603FR-7W100KL?qs=AQlKX63v8Rv5%2FvXVG6iZ4Q%3D%3D) |
| 453 k | Power R4 | 1 | RC0603FR-07453KL | ✅ **Checked by me** (2026-12-02), [Mouser page](https://www.mouser.lt/en/ProductDetail/YAGEO/RC0603FR-07453KL?qs=0yPvnVz5%2FmqEteFo%252BidX8w%3D%3D). Sets +3V3 = 0.6 V × (1 + 453/100) = 3.32 V |

### Video (connections.md "VGA", drawn 2026-12-02)

| Value | Use | Qty | Manufacturer number | Status |
|---|---|---|---|---|
| 510 Ω | VGA DAC bit 3 (R, G, B) | 3 | RC0603FR-07510RL | Not checked |
| 1 k | VGA DAC bit 2 | 3 | RE0603FRE071KL | Same part as above |
| 2 k | VGA DAC bit 1 | 3 | RC0603FR-072KL | Not checked |
| 4.02 k | VGA DAC bit 0 | 3 | RC0603FR-074K02L | Not checked |
| 100 Ω | VGA HS, VS | 2 | RC0603FR-07100RL | Not checked |
| 1 MΩ | VGA shell to GND | 1 | RC0603FR-071ML | Not checked |
| 1 nF 50 V C0G ±5 % 0603 (C64) | VGA shell to GND, parallel to the 1 MΩ | 1 | Murata GRM1885C1H102JA01D (or Yageo CC0603JRNPO9BN102) | Chosen 2026-12-03, Mouser number not checked. 250 V not needed: the VGA GND pins hold both sides at the same potential (see connections.md "Shield RC") |

The 8 × 200 Ω Pmod series resistors are dropped with UI_Control (2026-12-02).

### Not drawn yet: RP2040 programmer (connections.md 3a)

| Value | Use | Qty | Manufacturer number | Status |
|---|---|---|---|---|
| 100 nF | IOVDD x6, DVDD x2, USB_VDD, ADC_AVDD; ADC inputs x3 | 13 | Yageo CC0603JRX7R9BB104 (same as above) | |
| 1 µF | VREG_VIN, VREG_VOUT | 2 | Samsung CL10A105KB8NNNC (same as above) | |
| 15 pF C0G | crystal load caps, XIN and XOUT | 2 | 15 pF 50 V C0G 0603 (e.g. Yageo CC0603JRNPO9BN150) | value from "Hardware design with RP2040"; part not checked |
| 27 Ω | USB D+/D- | 2 | RC0603FR-0727RL | Not checked |
| 100 Ω | JTAG series: 4 RP2040 side, 3 header side | 7 | RC0603FR-07100RL | Not checked |
| 1 k | XOUT series, BOOTSEL, status LED, PROGRAMN (DNP at first), ADC +1V1/+2V5 | 6 | RE0603FRE071KL | |
| 10 k | +5V divider x2; QSPI_SS pull-up (DNF); RUN pull-up (optional, internal pull-up exists) | 2 fitted + 2 optional | RC0603FR-7W10KL | |
| 4.7 k | JTAG pull-ups/pull-down | 4 | RC0603FR-074K7L | |
| Crystal 12 MHz | ABRACON ABM8-272-T3 (3.2 x 2.5 mm) | 1 | 815-ABM8-272-T3 (check) | 6,706 in stock 2026-12-02, €0.61 |

## Ferrite beads

| Ref | Rail | Qty | Part | Status |
|---|---|---|---|---|
| FR1 | +2V5 to `+2V5_AUX` (VCCAUX) | 1 | Taiyo Yuden FBTH1608HL121-T | ✅ **Checked by me** (2026-12-02) |
| FR2 | +3V3 to `+3V3_DEVICE` (cameras) | 1 | Taiyo Yuden FBTH1608HL121-T | ✅ **Checked by me** (2026-12-02) |
| FR3 | +3V3 to oscillator VDD | 1 | Taiyo Yuden FBTH1608HL121-T (or a 10 Ω 0603 resistor on the same pads) | ✅ **Checked by me** (2026-12-02) |

FBTH1608HL121-T: 0603, 120 Ω ±25 % @ 100 MHz, 950 mA, 0.13 Ω max, AEC-Q200. Don't mix it up with FBMH1608HL121-T (a different series). Replaces Murata BLM18PG121SN1D, which was out of stock.

Specs it was chosen against (use these if it ever needs replacing):

| Spec | FR1 (VCCAUX) | FR2 (cameras) | FR3 (oscillator) |
|---|---|---|---|
| Type | Ferrite bead, power/high-current type (not a signal bead) | same | same, or 10 Ω resistor |
| Size | 0603 | 0603 | 0603 |
| Impedance @ 100 MHz | 60–220 Ω (target 120 Ω) | 60–220 Ω (target 120 Ω) | 120–600 Ω |
| Rated current | ≥ 500 mA | ≥ 1 A (950 mA accepted, ~6x the load) | ≥ 200 mA |
| DC resistance | ≤ 0.15 Ω | ≤ 0.15 Ω | ≤ 0.5 Ω |
| Load (estimate) | ~30-60 mA | ~100-150 mA | < 10 mA |

10 Ω option for FR3: with the 1 µF it is an RC low-pass from 16 kHz with no resonance. The oscillator draws only a few mA, so the drop is ~0.05 V. A bead hardly filters below ~10 MHz.

In Altium: replace the `Inductor` symbol with a ferrite bead symbol (or set Comment = FBTH1608HL121-T) and assign the 0603 footprint.

## Buck inductors L1, L2

| Ref | Qty | Part | Ratings | Status |
|---|---|---|---|---|
| L1, L2 | 2 | Bourns SRN4018-2R2M | 2.2 µH ±20 %, 4.0 x 4.0 x 1.8 mm, semi-shielded, Isat 3 A, Irms 2.9 A, DCR 44 mΩ max, SRF 60 MHz, -25 to +120 °C | ✅ **Checked by me** (2026-12-02) |

Replaces Taiyo Yuden NRS4018T2R2MDGJ (out of stock), same 4018 size. Spec if it needs replacing: 2.2 µH ±20 %, shielded or semi-shielded, Isat ≥ 1.5 A, Irms ≥ 1 A, DCR ≤ 100 mΩ, 3x3 to 4x4 mm, height ≤ 2 mm. Do not use 1.0 µH or 4.7 µH: the TLV62569's loop is designed for 2.2 µH with 10-22 µF.

TLV62569 is a 2 A part; the rails here draw well under 1 A, so 3 A saturation is plenty. TI asks for Isat 20-30 % above the peak inductor current.

## Order quantities

Passives are under a cent each at 100 pieces, with price breaks at 10 and 100. Order 100 of 100 nF, 50 of 10 µF and 4.7 k, and at least 10 of every other value (including the 453 k and 84.5 k). That covers lost 0603s and a second board.
