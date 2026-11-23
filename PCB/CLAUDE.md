# PCB project rules

## Git
- Never credit Claude/yourself in git commits or anything pushed to GitHub (no `Co-Authored-By`, no "Generated with" lines, no mention in PR text). The user commits only in their own name.

## Learning
- The user wants to learn from this project. Make it a learning experience: explain the more advanced points (why a part or connection is needed, how it works, what goes wrong without it), not just what to do.
- Keep basics short; spend the explanation on the non-obvious parts.

## Cost and assembly
- Student project: always assume low cost is needed. Prefer cheap parts and low-cost solutions.
- **The PCB is assembled by hand.** Avoid BGA and very fine-pitch or bottom-terminated parts where possible; prefer 0603 passives and hand-solderable packages (SOP, TSOP, QFP).

## Safety warnings
- Do not warn about hazards an electrical engineer would already know how to avoid (high voltage, ESD, soldering heat, etc.).
- Warn only about obscure or non-obvious dangers or pitfalls.

## Improvements
- Suggest improvements and optimisations proactively (resource use, timing, cost, clarity).

## Files in this folder
- `REQUIREMENTS.md`: board-level decisions (FPGA, memory, power, I/O).
- `connections.md`: schematic connections and port names; update it when a connection changes.
- `NEXT_STEPS.md`: schematic checklist; tick items off as they are drawn.
- `FPGA_Project/`: the Altium project. Generated files (History, previews, logs, outputs) are git-ignored.
