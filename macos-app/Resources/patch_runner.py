#!/usr/bin/env python3
"""CLI bridge for the native macOS launcher to compile patches.bin via basara4_patches."""
import argparse
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

import basara4_cheats  # noqa: E402
import basara4_patches  # noqa: E402


def main():
    parser = argparse.ArgumentParser(description="Build patches.bin for Basara 4")
    parser.add_argument("--elf", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--game", required=True)
    parser.add_argument("--unlimited-fps", action="store_true")
    parser.add_argument("--resolution", default="native")
    parser.add_argument("--cheats", default="")
    args = parser.parse_args()

    cheats = [c.strip() for c in args.cheats.split(",") if c.strip()]
    version = basara4_cheats.game_version(args.game) if cheats else None
    writes, notes = basara4_patches.build(
        args.elf,
        args.out,
        args.unlimited_fps,
        cheats=cheats,
        game_version=version,
        resolution=args.resolution,
    )
    print(json.dumps({
        "writes": len(writes),
        "notes": notes,
        "has_unlimited_fps": "unlimited fps" in notes,
    }, ensure_ascii=False))


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        print(str(exc), file=sys.stderr)
        sys.exit(1)
