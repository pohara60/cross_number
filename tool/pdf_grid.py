#!/usr/bin/env python3
"""Extract a crossnumber grid from a PDF page as a puzzle-file grid string.

The puzzle files in `puzzles/` describe their grid with an ASCII template such
as:

    +--+--+--+--+--+--+
    |1 :2 |3 :4 |5 :6 |
    +::+::+::+::+::+::+
    |7 :  :  |8 :  :  |
    ...

This script renders the requested PDF page, locates the grid rules, works out
which cell boundaries are walls (thick) and which are entry continuations
(thin), and prints the corresponding template. It also prints the raw
horizontal/vertical wall maps so a suspicious result can be checked by hand.

Dependencies: poppler's `pdftoppm` and Pillow (`python3 -m pip install pillow`).

Examples
--------
    # Fully automatic
    python3 tool/pdf_grid.py Issue34.pdf 8

    # Explicit grid rectangle and size when auto-detection is ambiguous
    python3 tool/pdf_grid.py Issue34.pdf 8 \
        --bbox 871,747,1732,1663 --rows 6 --cols 6

    # Keep the rendered page for visual inspection
    python3 tool/pdf_grid.py Issue34.pdf 8 --keep /tmp/opencode/i34-08.png
"""

from __future__ import annotations

import argparse
import os
import subprocess
import sys
import tempfile

try:
    from PIL import Image
except ImportError:  # pragma: no cover - dependency message
    sys.exit("Pillow is required: python3 -m pip install pillow")

DARK = 100
# A rule must be at least this long, as a fraction of the page width/height,
# before it is considered part of the grid rather than text or decoration.
MIN_RULE_FRACTION = 0.15
# Boundaries at least this many pixels thick are walls.
WALL_THICKNESS = 6


def render_page(pdf: str, page: int, dpi: int, keep: str | None) -> str:
    out_dir = tempfile.mkdtemp(prefix="pdf_grid_")
    prefix = os.path.join(out_dir, "page")
    subprocess.run(
        ["pdftoppm", "-f", str(page), "-l", str(page), "-r", str(dpi), "-png", pdf, prefix],
        check=True,
    )
    rendered = sorted(os.listdir(out_dir))[0]
    path = os.path.join(out_dir, rendered)
    if keep:
        os.makedirs(os.path.dirname(os.path.abspath(keep)), exist_ok=True)
        subprocess.run(["cp", path, keep], check=True)
    return path


def dark_runs(px, length: int, fixed: int, horizontal: bool, min_length: int):
    """Return [(start, end)] runs of dark pixels on one line."""
    runs = []
    start = None
    for i in range(length):
        value = px[i, fixed] if horizontal else px[fixed, i]
        if value < DARK:
            if start is None:
                start = i
        elif start is not None:
            if i - start >= min_length:
                runs.append((start, i - 1))
            start = None
    if start is not None and length - start >= min_length:
        runs.append((start, length - 1))
    return runs


def find_rules(px, width: int, height: int, horizontal: bool, min_length: int):
    """Return candidate rule positions as (centre, thickness, span).

    A candidate is a line whose longest continuous dark run is long enough.
    Adjacent candidate rows/columns are merged into a single thick rule.
    """
    candidates = []
    count = height if horizontal else width
    line_length = width if horizontal else height
    for fixed in range(count):
        runs = dark_runs(px, line_length, fixed, horizontal, min_length)
        if runs:
            span = max(r[1] - r[0] + 1 for r in runs)
            candidates.append((fixed, span))
    groups = []
    for fixed, span in candidates:
        if groups and fixed - groups[-1][-1][0] <= 1:
            groups[-1].append((fixed, span))
        else:
            groups.append([(fixed, span)])
    rules = []
    for group in groups:
        start = group[0][0]
        end = group[-1][0]
        span = max(s for _, s in group)
        rules.append(((start + end) / 2, end - start + 1, span))
    return rules


def pick_grid_rules(rules, min_span: int):
    """Keep long rules and reduce them to their centres, sorted."""
    long_rules = [r for r in rules if r[2] >= min_span]
    return long_rules


def evenly_spaced(positions, expected: int):
    """Check that positions form `expected` equal intervals."""
    if len(positions) < 2:
        return None
    step = (positions[-1] - positions[0]) / (expected - 1)
    errors = [abs(p - (positions[0] + i * step)) for i, p in enumerate(positions)]
    return step if max(errors) <= step * 0.15 else None


def infer_count(positions):
    """Best guess at the number of cells from consecutive rule spacing."""
    if len(positions) < 2:
        return None
    gaps = [b - a for a, b in zip(positions, positions[1:])]
    # The outer rules are usually the strongest; the most common gap is the
    # cell size. Rules may be missing where a thick wall overlaps, so use the
    # median gap.
    gap = sorted(gaps)[len(gaps) // 2]
    span = positions[-1] - positions[0]
    return max(1, round(span / gap))


def line_thickness(px, along: range, fixed: int, horizontal: bool, half: int = 12) -> int:
    """Median run thickness of a rule, measured perpendicular to it.

    `along` samples positions on the rule; `fixed` is the rule's y (horizontal)
    or x (vertical) coordinate. Thin entry continuations are 1-3 pixels,
    walls are about 10-13 pixels.
    """
    samples = []
    for value in along:
        count = 0
        for offset in range(-half, half + 1):
            try:
                if horizontal:
                    dark = px[value, fixed + offset] < DARK
                else:
                    dark = px[fixed + offset, value] < DARK
            except IndexError:
                dark = False
            if dark:
                count += 1
        samples.append(count)
    if not samples:
        return 0
    samples.sort()
    return samples[len(samples) // 2]


def analyse(px, bounds, rows, cols):
    x0, y0, x1, y1 = bounds
    xs = [x0 + i * (x1 - x0) / cols for i in range(cols + 1)]
    ys = [y0 + i * (y1 - y0) / rows for i in range(rows + 1)]
    xs = [round(x) for x in xs]
    ys = [round(y) for y in ys]

    vwall = [[False] * (cols + 1) for _ in range(rows)]
    hwall = [[False] * cols for _ in range(rows + 1)]

    inset = max(8, min(30, (xs[1] - xs[0]) // 4, (ys[1] - ys[0]) // 4))
    for r in range(rows):
        for c in range(cols + 1):
            x = xs[c]
            along = range(ys[r] + inset, ys[r + 1] - inset + 1, max(1, inset // 2))
            vwall[r][c] = line_thickness(px, along, x, horizontal=False) >= WALL_THICKNESS
    for r in range(rows + 1):
        for c in range(cols):
            y = ys[r]
            along = range(xs[c] + inset, xs[c + 1] - inset + 1, max(1, inset // 2))
            hwall[r][c] = line_thickness(px, along, y, horizontal=True) >= WALL_THICKNESS
    return xs, ys, vwall, hwall


def grid_string(rows, cols, vwall, hwall):
    """Render the project's ASCII grid template, auto-numbering entries."""
    # An entry starts at a cell with a wall (or the edge) before it in its
    # direction. Number the starts in row-major order, sharing a number when
    # across and down start in the same cell.
    labels = {}
    number = 0
    for r in range(rows):
        for c in range(cols):
            starts_across = vwall[r][c] and c + 1 < cols and not vwall[r][c + 1]
            starts_down = hwall[r][c] and r + 1 < rows and not hwall[r + 1][c]
            if starts_across or starts_down:
                number += 1
                labels[(r, c)] = number

    lines = []
    for c in range(cols):
        lines.append("--" if hwall[0][c] else "  ")
    lines = ["+".join([""] + lines + [""])]

    for r in range(rows):
        cells = []
        for c in range(cols):
            label = labels.get((r, c))
            cells.append(str(label).ljust(2) if label is not None else "  ")
        line = "|"
        for c in range(cols):
            line += cells[c]
            line += "|" if vwall[r][c + 1] else ":"
        lines.append(line)
        sep = []
        for c in range(cols):
            sep.append("--" if hwall[r + 1][c] else "::")
        lines.append("+".join([""] + sep + [""]))
    return "\n".join(lines), labels


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("pdf")
    parser.add_argument("page", type=int)
    parser.add_argument("--dpi", type=int, default=300)
    parser.add_argument("--bbox", help="x0,y0,x1,y1 of the grid rectangle in rendered pixels")
    parser.add_argument("--rows", type=int)
    parser.add_argument("--cols", type=int)
    parser.add_argument("--keep", help="copy the rendered page here for inspection")
    args = parser.parse_args()

    page = render_page(args.pdf, args.page, args.dpi, args.keep)
    image = Image.open(page).convert("L")
    px = image.load()
    width, height = image.size

    if args.bbox:
        x0, y0, x1, y1 = (int(v) for v in args.bbox.split(","))
        bounds = (x0, y0, x1, y1)
        rows, cols = args.rows, args.cols
    else:
        min_horizontal = int(width * MIN_RULE_FRACTION)
        min_vertical = int(height * MIN_RULE_FRACTION)
        hrules = [r for r in find_rules(px, width, height, True, min_horizontal) if r[2] >= min_horizontal]
        vrules = [r for r in find_rules(px, width, height, False, min_vertical) if r[2] >= min_vertical]
        ys = [r[0] for r in hrules]
        xs = [r[0] for r in vrules]
        if len(xs) < 2 or len(ys) < 2:
            sys.exit("Could not find grid rules; pass --bbox explicitly.")
        bounds = (round(xs[0]), round(ys[0]), round(xs[-1]), round(ys[-1]))
        rows = args.rows or infer_count(ys)
        cols = args.cols or infer_count(xs)
        print(f"Detected grid bounds: {bounds[0]},{bounds[1]},{bounds[2]},{bounds[3]}", file=sys.stderr)
        print(f"Detected rules: {len(xs)} vertical, {len(ys)} horizontal", file=sys.stderr)

    if rows is None or cols is None:
        sys.exit("Pass --rows and --cols (or use automatic detection).")

    xs, ys, vwall, hwall = analyse(px, bounds, rows, cols)

    print("V walls (row: boundary before column 0..N):")
    for r in range(rows):
        print(r, "".join("#" if vwall[r][c] else "." for c in range(cols + 1)))
    print("H walls (boundary above row 0..N):")
    for r in range(rows + 1):
        print(r, "".join("#" if hwall[r][c] else "." for c in range(cols)))

    text, labels = grid_string(rows, cols, vwall, hwall)
    print("\nGrid string:")
    print(text)
    print("\nEntry labels:", ", ".join(f"{r},{c}={n}" for (r, c), n in sorted(labels.items())))


if __name__ == "__main__":
    main()
