#!/usr/bin/env python3
"""Check an SRT subtitle file for common timing and formatting problems.

Dependency-free. Exit code 0 = clean, 1 = problems found, 2 = unreadable file.
"""

import argparse
import re
import sys
from pathlib import Path

TIMESTAMP = re.compile(
    r"^(\d{2}):(\d{2}):(\d{2}),(\d{3})\s+-->\s+(\d{2}):(\d{2}):(\d{2}),(\d{3})$"
)


def to_seconds(parts):
    hours, minutes, seconds, millis = (int(p) for p in parts)
    return hours * 3600 + minutes * 60 + seconds + millis / 1000


def parse(text):
    """Yield (number, start, end, lines) for each entry; collect parse errors."""
    entries, errors = [], []
    blocks = re.split(r"\n\s*\n", text.strip())
    for position, block in enumerate(blocks, start=1):
        lines = [line.rstrip() for line in block.splitlines() if line.strip()]
        if not lines:
            continue
        if not lines[0].strip().isdigit():
            errors.append(f"entry {position}: missing numeric index")
            continue
        number = int(lines[0].strip())
        if len(lines) < 2:
            errors.append(f"entry {number}: missing timestamp line")
            continue
        match = TIMESTAMP.match(lines[1].strip())
        if not match:
            errors.append(f"entry {number}: malformed timestamp: {lines[1]!r}")
            continue
        start = to_seconds(match.groups()[:4])
        end = to_seconds(match.groups()[4:])
        entries.append((number, start, end, lines[2:]))
    return entries, errors


def check(entries, max_line=42, max_cps=20.0, max_duration=6.0, min_duration=0.5):
    problems = []
    previous_end = None
    for expected, (number, start, end, lines) in enumerate(entries, start=1):
        if number != expected:
            problems.append(f"entry {number}: expected index {expected}")
        duration = end - start
        if duration <= 0:
            problems.append(f"entry {number}: end is not after start")
        elif duration > max_duration:
            problems.append(
                f"entry {number}: duration {duration:.2f}s exceeds {max_duration}s"
            )
        elif duration < min_duration:
            problems.append(
                f"entry {number}: duration {duration:.2f}s below {min_duration}s"
            )
        if previous_end is not None and start < previous_end:
            problems.append(f"entry {number}: overlaps the previous entry")
        previous_end = max(previous_end or end, end)
        if not lines:
            problems.append(f"entry {number}: no subtitle text")
        if len(lines) > 2:
            problems.append(f"entry {number}: {len(lines)} lines, maximum is 2")
        for line in lines:
            if len(line) > max_line:
                problems.append(
                    f"entry {number}: line of {len(line)} chars exceeds {max_line}"
                )
        if duration > 0:
            cps = sum(len(line) for line in lines) / duration
            if cps > max_cps:
                problems.append(
                    f"entry {number}: reading speed {cps:.1f} cps exceeds {max_cps}"
                )
    return problems


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", help="SRT file to check")
    parser.add_argument("--max-line", type=int, default=42)
    parser.add_argument("--max-cps", type=float, default=20.0)
    args = parser.parse_args(argv)

    try:
        text = Path(args.file).read_text(encoding="utf-8-sig")
    except OSError as exc:
        print(f"cannot read {args.file}: {exc}", file=sys.stderr)
        return 2

    entries, problems = parse(text)
    problems += check(entries, max_line=args.max_line, max_cps=args.max_cps)
    if problems:
        for problem in problems:
            print(problem)
        print(f"{len(problems)} problem(s) in {len(entries)} entries")
        return 1
    print(f"OK: {len(entries)} entries, no problems found")
    return 0


if __name__ == "__main__":
    sys.exit(main())
