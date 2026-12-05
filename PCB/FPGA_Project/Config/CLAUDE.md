# PCB project rules

## Git
- Commits are made in my own name only. No co-author lines or tool credits in commits or PRs.

## Explanations
- This is a learning project. Explain the less obvious points: why a part or connection is needed, how it works, what breaks without it.
- Keep the basics short.
- Every question is also a learning question. Don't just give the answer or the fix: explain the reasoning (the mechanism, why this option over the others, what goes wrong otherwise), so I can work out similar cases myself next time.

## Cost and assembly
- Student project, keep the cost low and prefer cheap parts.
- The board is soldered by hand. Avoid BGA, very fine pitch and bottom-terminated packages where possible. Use 0603 passives and SOP/TSOP/QFP packages. (Exception: one 1.0 mm BGA, the HyperRAM, with hot air.)

## Sourcing
- Parts from Mouser (since 2026-12-02), with Mouser part numbers. Passives 0603, bulk capacitors (10 µF) 0805.
- Avoid Analog Devices / Maxim / Linear Tech parts unless there is no alternative. Prefer TI, Diodes Inc., onsemi, Microchip etc.

## Warnings
- No warnings about things an electrical engineer already knows (high voltage, ESD, soldering heat).
- Only point out pitfalls that are easy to miss.

## Improvements
- Suggest improvements when you see them (resources, timing, cost, clarity).

## Files
- `FPGA_Project/Config/REQUIREMENTS.md`: board-level decisions (FPGA, memory, power, I/O).
- `FPGA_Project/Config/connections.md`: schematic connections and port names. Update it when a connection changes.
- `FPGA_Project/Config/NEXT_STEPS.md`: schematic checklist. Tick items off when drawn.
- `FPGA_Project/`: the Altium project. Generated files (History, previews, logs, outputs) are ignored by git.
