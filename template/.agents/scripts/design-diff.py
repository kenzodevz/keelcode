#!/usr/bin/env python3
"""Compare a design image with a screenshot of the build, pixel by pixel.

usage: design-diff.py EXPECTED ACTUAL [--out DIR] [--threshold 0.98] [--tolerance 24]

  EXPECTED   the design (PNG/JPG export, Figma frame export, screenshot of the original)
  ACTUAL     a screenshot of the build at the same viewport size
  --out      folder for diff.png (differences in red) and side-by-side.png (default: ./design-diff)
  --threshold  minimum match ratio to pass, 0..1 (default 0.98)
  --tolerance  per-channel colour difference (0..255) still counted as equal (default 24):
               absorbs anti-aliasing and colour-profile noise, not real colour mistakes

Prints the match %, the size check, and the regions with the most differences, so the
next fix can be targeted. Exit 0 = match >= threshold, 1 = below, 2 = usage or file error.
Needs Pillow (pip install pillow).
"""
import argparse
import os
import sys

try:
    from PIL import Image, ImageChops
except ImportError:
    print("design-diff: Pillow is not installed. Run: pip install pillow  (or: uv run --with pillow ...)", file=sys.stderr)
    sys.exit(2)


def load(path):
    try:
        im = Image.open(path)
    except (OSError, ValueError) as e:
        print(f"design-diff: cannot open {path}: {e}", file=sys.stderr)
        sys.exit(2)
    if im.mode in ("RGBA", "LA", "P"):
        im = im.convert("RGBA")
        bg = Image.new("RGBA", im.size, (255, 255, 255, 255))
        im = Image.alpha_composite(bg, im)
    return im.convert("RGB")


def main():
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("expected")
    ap.add_argument("actual")
    ap.add_argument("--out", default="design-diff")
    ap.add_argument("--threshold", type=float, default=0.98)
    ap.add_argument("--tolerance", type=int, default=24)
    a = ap.parse_args()

    for p in (a.expected, a.actual):
        if not os.path.isfile(p):
            print(f"design-diff: no such file: {p}", file=sys.stderr)
            sys.exit(2)
    if not 0 <= a.threshold <= 1:
        print("design-diff: --threshold must be between 0 and 1", file=sys.stderr)
        sys.exit(2)

    exp, act = load(a.expected), load(a.actual)
    notes = []
    if exp.size != act.size:
        notes.append(
            f"Size differs: design {exp.size[0]}x{exp.size[1]}, build {act.size[0]}x{act.size[1]}. "
            "Compared on the design's size (build cropped or padded with white). Fix the size first: "
            "same viewport width, and the same page height."
        )
        canvas = Image.new("RGB", exp.size, (255, 255, 255))
        canvas.paste(act.crop((0, 0, min(act.size[0], exp.size[0]), min(act.size[1], exp.size[1]))), (0, 0))
        act = canvas

    w, h = exp.size
    diff = ImageChops.difference(exp, act)
    r, g, b = diff.split()
    mx = ImageChops.lighter(ImageChops.lighter(r, g), b)
    tol = a.tolerance
    mask = mx.point(lambda v: 255 if v > tol else 0)
    bad = mask.histogram()[255]
    total = w * h
    match = 1 - bad / total if total else 1.0

    # Regions: a grid of up to 10 x 10 cells, worst first.
    cols = min(10, max(1, w // 40))
    rows = min(10, max(1, h // 40))
    cells = []
    for j in range(rows):
        for i in range(cols):
            x0, x1 = i * w // cols, (i + 1) * w // cols
            y0, y1 = j * h // rows, (j + 1) * h // rows
            n = mask.crop((x0, y0, x1, y1)).histogram()[255]
            area = (x1 - x0) * (y1 - y0)
            if area and n / area > 0.01:
                cells.append((n, x0, x1 - 1, y0, y1 - 1, n / area))
    cells.sort(reverse=True)

    os.makedirs(a.out, exist_ok=True)
    faded = Image.blend(exp.convert("L").convert("RGB"), Image.new("RGB", exp.size, (255, 255, 255)), 0.6)
    red = Image.new("RGB", exp.size, (230, 0, 0))
    diff_img = Image.composite(red, faded, mask)
    diff_path = os.path.join(a.out, "diff.png")
    diff_img.save(diff_path)
    sbs = Image.new("RGB", (w * 3 + 20, h), (255, 255, 255))
    sbs.paste(exp, (0, 0)); sbs.paste(act, (w + 10, 0)); sbs.paste(diff_img, (2 * w + 20, 0))
    sbs_path = os.path.join(a.out, "side-by-side.png")
    sbs.save(sbs_path)

    print(f"Match: {match * 100:.2f}%  (threshold {a.threshold * 100:.0f}%, tolerance {tol})")
    print(f"Pixels different: {bad} of {total}")
    for n in notes:
        print(n)
    if cells:
        print("Regions with the most differences (fix these first):")
        for n, x0, x1, y0, y1, ratio in cells[:8]:
            print(f"  x={x0}-{x1} y={y0}-{y1}: {ratio * 100:.0f}% different")
    print(f"Diff image: {diff_path}  (red = different)")
    print(f"Side by side: {sbs_path}  (design | build | diff)")
    passed = match >= a.threshold and not notes
    print("RESULT: PASS" if passed else "RESULT: FAIL")
    sys.exit(0 if passed else 1)


if __name__ == "__main__":
    main()
