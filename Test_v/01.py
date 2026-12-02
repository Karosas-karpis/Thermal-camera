from pathlib import Path

# Place this script in your Vivado project root folder (next to the .xpr file),
# or replace "." with the full path to your project folder.
PROJECT_DIR = Path(".")
OUTPUT_FILE = Path("vivado_export.txt")

# Relevant HDL and constraint extensions
INCLUDE_EXTS = {".v", ".sv", ".vh", ".svh", ".vhd", ".xdc"}

# Vivado auto-generated folders to skip
IGNORE_EXACT = {".Xil", "ip", "bd"}
IGNORE_SUFFIXES = (".runs", ".cache", ".sim", ".hw", ".ip_user_files", ".gen")


def is_ignored(rel_path: Path) -> bool:
    for part in rel_path.parts[:-1]:  # Check parent directories only
        if part in IGNORE_EXACT or part.endswith(IGNORE_SUFFIXES):
            return True
    return False


def collect_vivado_files(root: Path, out_path: Path) -> None:
    collected = []

    for path in sorted(root.rglob("*")):
        if not path.is_file():
            continue
        rel_path = path.relative_to(root)
        if is_ignored(rel_path):
            continue
        if path.suffix.lower() in INCLUDE_EXTS:
            collected.append((rel_path, path))

    with out_path.open("w", encoding="utf-8") as out:
        for rel_path, full_path in collected:
            out.write(f"{'=' * 80}\n")
            out.write(f"FILE: {rel_path}\n")
            out.write(f"{'=' * 80}\n")
            content = full_path.read_text(encoding="utf-8", errors="replace")
            out.write(content.rstrip() + "\n\n")

    size_kb = out_path.stat().st_size / 1024
    print(f"Exported {len(collected)} files to '{out_path}' ({size_kb:.1f} KB):")
    for rel_path, _ in collected:
        print(f"  - {rel_path}")


if __name__ == "__main__":
    collect_vivado_files(PROJECT_DIR, OUTPUT_FILE)