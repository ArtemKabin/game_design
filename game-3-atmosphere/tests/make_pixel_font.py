"""Draws the pixel font of Fristlos ("Fristlos Pixel", own work, CC0).

    python tests/make_pixel_font.py [preview.png]

Writes assets/fonts/pixel_font.png (glyph atlas, white on transparent;
outlined variants with a dark 1 px border) and pixel_font.json (glyph rects
per variant). tests/build_pixel_font.gd turns them into Godot bitmap fonts.

Each glyph is 8 rows: rows 0-5 stand on the baseline (capitals are 6 tall,
lowercase 4), rows 6-7 are descenders. '#' = pixel. Width = row length.
Variants: regular, bold (every pixel also one to the right), and both with
an outline. Standard library only (PNG writer below).
"""
import json
import os
import struct
import sys
import zlib

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT_PNG = os.path.join(ROOT, "assets", "fonts", "pixel_font.png")
OUT_JSON = os.path.join(ROOT, "assets", "fonts", "pixel_font.json")


def cap(*rows, desc=()):
    """Glyph standing on rows 0-5 (+ optional descender rows 6-7)."""
    rows = list(rows)
    assert len(rows) == 6, rows
    desc = list(desc) + [""] * (2 - len(desc))
    return rows + desc


def low(*rows, desc=(), top=("", "")):
    """Lowercase body on rows 2-5; `top` = rows 0-1 (dots, accents)."""
    assert len(rows) == 4, rows
    return list(top) + list(rows) + list(desc) + [""] * (2 - len(desc))


def at(row, *rows):
    """Small mark starting at `row` (punctuation)."""
    out = [""] * 8
    for i, r in enumerate(rows):
        out[row + i] = r
    return out


DOTS4 = ("#..#", "")
G = {
    " ": [""] * 8,
    # digits
    "0": cap(".##.", "#..#", "#.##", "##.#", "#..#", ".##."),
    "1": cap(".#.", "##.", ".#.", ".#.", ".#.", "###"),
    "2": cap(".##.", "#..#", "..#.", ".#..", "#...", "####"),
    "3": cap("###.", "...#", ".##.", "...#", "...#", "###."),
    "4": cap("#..#", "#..#", "####", "...#", "...#", "...#"),
    "5": cap("####", "#...", "###.", "...#", "...#", "###."),
    "6": cap(".##.", "#...", "###.", "#..#", "#..#", ".##."),
    "7": cap("####", "...#", "..#.", ".#..", ".#..", ".#.."),
    "8": cap(".##.", "#..#", ".##.", "#..#", "#..#", ".##."),
    "9": cap(".##.", "#..#", "#..#", ".###", "...#", ".##."),
    # capitals
    "A": cap(".##.", "#..#", "#..#", "####", "#..#", "#..#"),
    "B": cap("###.", "#..#", "###.", "#..#", "#..#", "###."),
    "C": cap(".###", "#...", "#...", "#...", "#...", ".###"),
    "D": cap("###.", "#..#", "#..#", "#..#", "#..#", "###."),
    "E": cap("####", "#...", "###.", "#...", "#...", "####"),
    "F": cap("####", "#...", "###.", "#...", "#...", "#..."),
    "G": cap(".###", "#...", "#.##", "#..#", "#..#", ".###"),
    "H": cap("#..#", "#..#", "####", "#..#", "#..#", "#..#"),
    "I": cap("###", ".#.", ".#.", ".#.", ".#.", "###"),
    "J": cap("..##", "...#", "...#", "...#", "#..#", ".##."),
    "K": cap("#..#", "#.#.", "##..", "#.#.", "#..#", "#..#"),
    "L": cap("#...", "#...", "#...", "#...", "#...", "####"),
    "M": cap("#...#", "##.##", "#.#.#", "#...#", "#...#", "#...#"),
    "N": cap("#..#", "##.#", "#.##", "#..#", "#..#", "#..#"),
    "O": cap(".##.", "#..#", "#..#", "#..#", "#..#", ".##."),
    "P": cap("###.", "#..#", "#..#", "###.", "#...", "#..."),
    "Q": cap(".##.", "#..#", "#..#", "#..#", "#.#.", ".#.#"),
    "R": cap("###.", "#..#", "#..#", "###.", "#.#.", "#..#"),
    "S": cap(".###", "#...", ".##.", "...#", "...#", "###."),
    "T": cap("#####", "..#..", "..#..", "..#..", "..#..", "..#.."),
    "U": cap("#..#", "#..#", "#..#", "#..#", "#..#", ".##."),
    "V": cap("#...#", "#...#", "#...#", ".#.#.", ".#.#.", "..#.."),
    "W": cap("#...#", "#...#", "#...#", "#.#.#", "##.##", "#...#"),
    "X": cap("#...#", ".#.#.", "..#..", "..#..", ".#.#.", "#...#"),
    "Y": cap("#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."),
    "Z": cap("####", "...#", "..#.", ".#..", "#...", "####"),
    "Ä": cap("#..#", ".##.", "#..#", "####", "#..#", "#..#"),
    "Ö": cap("#..#", ".##.", "#..#", "#..#", "#..#", ".##."),
    "Ü": cap("#..#", "....", "#..#", "#..#", "#..#", ".##."),
    # lowercase
    "a": low(".###", "#..#", "#..#", ".###"),
    "b": cap("#...", "#...", "###.", "#..#", "#..#", "###."),
    "c": low(".##", "#..", "#..", ".##"),
    "d": cap("...#", "...#", ".###", "#..#", "#..#", ".###"),
    "e": low(".##.", "####", "#...", ".###"),
    "f": cap("..#", ".#.", "###", ".#.", ".#.", ".#."),
    "g": low(".###", "#..#", "#..#", ".###", desc=("...#", ".##.")),
    "h": cap("#...", "#...", "###.", "#..#", "#..#", "#..#"),
    "i": low("#", "#", "#", "#", top=("#", "")),
    "j": low(".#", ".#", ".#", ".#", desc=(".#", "#."), top=(".#", "")),
    "k": cap("#..", "#..", "#.#", "##.", "#.#", "#.#"),
    "l": cap("#.", "#.", "#.", "#.", "#.", ".#"),
    "m": low("####.", "#.#.#", "#.#.#", "#.#.#"),
    "n": low("###.", "#..#", "#..#", "#..#"),
    "o": low(".##.", "#..#", "#..#", ".##."),
    "p": low("###.", "#..#", "#..#", "###.", desc=("#...", "#...")),
    "q": low(".###", "#..#", "#..#", ".###", desc=("...#", "...#")),
    "r": low("#.#", "##.", "#..", "#.."),
    "s": low(".##", "#..", "..#", "##."),
    "t": cap(".#.", ".#.", "###", ".#.", ".#.", "..#"),
    "u": low("#..#", "#..#", "#..#", ".###"),
    "v": low("#.#", "#.#", "#.#", ".#."),
    "w": low("#...#", "#.#.#", "#.#.#", ".#.#."),
    "x": low("#.#", ".#.", ".#.", "#.#"),
    "y": low("#..#", "#..#", "#..#", ".###", desc=("...#", ".##.")),
    "z": low("####", "..#.", ".#..", "####"),
    "ä": low(".###", "#..#", "#..#", ".###", top=DOTS4),
    "ö": low(".##.", "#..#", "#..#", ".##.", top=DOTS4),
    "ü": low("#..#", "#..#", "#..#", ".###", top=DOTS4),
    "ß": cap(".##.", "#..#", "#.#.", "#..#", "#..#", "#.#.", desc=("#...",)),
    # punctuation
    "!": cap("#", "#", "#", "#", ".", "#"),
    "\"": at(0, "#.#", "#.#"),
    "#": at(1, ".#.#.", "#####", ".#.#.", "#####", ".#.#."),
    "$": cap(".###.", "#.#..", ".###.", "..#.#", ".###.", "..#.."),
    "%": cap("#..#", "...#", "..#.", ".#..", "#...", "#..#"),
    "&": cap(".#..", "#.#.", ".#..", "#.#.", "#..#", ".##."),
    "'": at(0, "#", "#"),
    "(": cap(".#", "#.", "#.", "#.", "#.", ".#"),
    ")": cap("#.", ".#", ".#", ".#", ".#", "#."),
    "*": at(1, "#.#", ".#.", "#.#"),
    "+": at(2, ".#.", "###", ".#."),
    ",": at(5, ".#", "#."),
    "-": at(3, "###"),
    ".": at(5, "#"),
    "/": cap("..#", "..#", ".#.", ".#.", "#..", "#.."),
    ":": at(2, "#", ".", ".", "#"),
    ";": at(2, ".#", "..", "..", ".#", "#."),
    "<": at(1, "..#", ".#.", "#..", ".#.", "..#"),
    "=": at(2, "###", "...", "###"),
    ">": at(1, "#..", ".#.", "..#", ".#.", "#.."),
    "?": cap(".##.", "#..#", "..#.", ".#..", "....", ".#.."),
    "@": cap(".###.", "#...#", "#.###", "#.#.#", "#.###", ".#..."),
    "[": cap("##", "#.", "#.", "#.", "#.", "##"),
    "\\": cap("#..", "#..", ".#.", ".#.", "..#", "..#"),
    "]": cap("##", ".#", ".#", ".#", ".#", "##"),
    "^": at(0, ".#.", "#.#"),
    "_": at(6, "####"),
    "`": at(0, "#.", ".#"),
    "{": cap(".##", ".#.", "#..", ".#.", ".#.", ".##"),
    "|": cap("#", "#", "#", "#", "#", "#", desc=("#",)),
    "}": cap("##.", ".#.", "..#", ".#.", ".#.", "##."),
    "~": at(2, ".#.#", "#.#."),
    # special characters used in the game texts (tests/glyph_check.gd)
    "©": at(0, ".###.", "#.#.#", "##..#", "#.#.#", ".###."),
    "«": at(2, ".#.#", "#.#.", ".#.#"),
    "»": at(2, "#.#.", ".#.#", "#.#."),
    "²": at(0, "##.", "..#", ".#.", "###"),
    "·": at(3, "#"),
    "×": at(2, "#.#", ".#.", "#.#"),
    "–": at(3, "####"),
    "−": at(3, "###"),
    "“": at(0, "#.#", "#.#"),
    "„": at(5, "#.#", "#.#"),
    "”": at(0, "#.#", "#.#"),
    "‘": at(0, "#", "#"),
    "’": at(0, "#", "#"),
    "•": at(2, "##", "##"),
    "…": at(5, "#.#.#"),
    "€": cap("..###", ".#...", "####.", ".#...", "####.", "..###"),
    "°": at(0, ".#.", "#.#", ".#."),
    "é": low(".##.", "####", "#...", ".###", top=("..#.", ".#..")),
}
SPACE_ADVANCE = 3   # advance of " " (no pixels)
GAP = 1             # empty column after every glyph


def width(rows):
    return max((len(r) for r in rows), default=0)


def pixels(rows):
    w = width(rows)
    return [[1 if x < len(r) and r[x] == "#" else 0 for x in range(w)] for r in rows]


def bold(px):
    out = []
    for row in px:
        w = len(row)
        out.append([1 if (x < w and row[x]) or (x > 0 and x - 1 < w and row[x - 1]) else 0 for x in range(w + 1)])
    return out


def outlined(px):
    """1 = fill, 2 = outline (8-neighbourhood), on a grid one pixel bigger on every side."""
    h, w = len(px), len(px[0]) if px else 0
    out = [[0] * (w + 2) for _ in range(h + 2)]
    for y in range(h):
        for x in range(w):
            if px[y][x]:
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        if out[y + 1 + dy][x + 1 + dx] == 0:
                            out[y + 1 + dy][x + 1 + dx] = 2
    for y in range(h):
        for x in range(w):
            if px[y][x]:
                out[y + 1][x + 1] = 1
    return out


def write_png(path, w, h, rgba_rows):
    raw = b"".join(b"\x00" + bytes(r) for r in rgba_rows)
    def chunk(t, d):
        c = struct.pack(">I", len(d)) + t + d
        return c + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
    data += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(data)


def main():
    for ch, rows in G.items():
        assert len(rows) == 8, (ch, rows)
    variants = {}
    for name in ("regular", "bold"):
        for outline in (False, True):
            glyphs = {}
            for ch, rows in G.items():
                px = pixels(rows)
                if name == "bold" and px and px[0]:
                    px = bold(px)
                w = len(px[0]) if px and px[0] else 0
                advance = (w + GAP) if w else SPACE_ADVANCE
                if name == "bold" and w:
                    advance = w + GAP
                if outline and w:
                    px = outlined(px)
                glyphs[ch] = {"px": px, "advance": advance, "outline": outline}
            variants[name + ("_outline" if outline else "")] = glyphs
    # Pack row by row into a 512 px wide atlas, 1 px padding.
    atlas_w, x, y, row_h = 512, 1, 1, 0
    placed = {}
    for vname, glyphs in variants.items():
        for ch, g in glyphs.items():
            px = g["px"]
            gw = len(px[0]) if px and px[0] else 0
            gh = len(px) if gw else 0
            if x + gw + 1 > atlas_w:
                x, y, row_h = 1, y + row_h + 1, 0
            placed[(vname, ch)] = (x, y, gw, gh)
            x += gw + 1
            row_h = max(row_h, gh)
    atlas_h = y + row_h + 2
    img = [[0, 0, 0, 0] * atlas_w for _ in range(atlas_h)]
    index = {}
    for (vname, ch), (gx, gy, gw, gh) in placed.items():
        g = variants[vname][ch]
        for yy in range(gh):
            for xx in range(gw):
                v = g["px"][yy][xx]
                if v:
                    c = (255, 255, 255, 255) if v == 1 else (16, 14, 24, 255)
                    img[gy + yy][(gx + xx) * 4:(gx + xx) * 4 + 4] = c
        o = 1 if g["outline"] and gw else 0
        # offset: from the pen position on the baseline to the glyph's top left
        index.setdefault(vname, {})[ch] = [gx, gy, gw, gh, g["advance"], -o, -6 - o]
    write_png(OUT_PNG, atlas_w, atlas_h, img)
    with open(OUT_JSON, "w", encoding="utf-8") as f:
        json.dump({"_info": "Glyph rects [x, y, w, h, advance, offset_x, offset_y] per variant; "
                   "made by tests/make_pixel_font.py, built into fonts by tests/build_pixel_font.gd. "
                   "Baseline below row 5, ascent 7, descent 3 (line height 10), design size 8.",
                   "glyphs": index}, f, ensure_ascii=False, indent=0)
    print("pixel font: %d glyphs x %d variants, atlas %dx%d" % (len(G), len(variants), atlas_w, atlas_h))
    if len(sys.argv) > 1:
        preview(sys.argv[1])


def preview(path, scale=3):
    text = ["Fristlos  -  Die Woche ist vorbei!", "Prüfungssicherheit 42 %  ·  Stress -6",
            "ÄÖÜ äöüß €12,50 „Hallo“ (c) 3×4 – ok?", "Nächstes Ziel: 10:00 Analysis, Gebäude B",
            "the quick brown fox jumps over 0123456789"]
    rows = []
    for variant in ("regular", "bold", "bold_outline"):
        for line in text:
            canvas = [[0] * 400 for _ in range(12)]
            pen = 2
            for ch in line:
                rowsg = G.get(ch, G["?"])
                px = pixels(rowsg)
                if variant.startswith("bold") and px and px[0]:
                    px = bold(px)
                if variant.endswith("outline") and px and px[0]:
                    px = outlined(px)
                    ox, oy = -1, -1
                else:
                    ox, oy = 0, 0
                w = len(px[0]) if px and px[0] else 0
                for yy, r in enumerate(px):
                    for xx, v in enumerate(r):
                        X, Y = pen + xx + ox, 2 + yy + oy
                        if v and 0 <= X < 400 and 0 <= Y < 12 and canvas[Y][X] != 1:
                            canvas[Y][X] = v
                pen += (w - (2 if ox else 0) + GAP) if w else SPACE_ADVANCE
            rows.extend(canvas)
    W, H = 400 * scale, len(rows) * scale
    out = []
    for r in rows:
        line = []
        for v in r:
            c = (250, 240, 210, 255) if v == 1 else ((20, 18, 30, 255) if v == 2 else (70, 80, 110, 255))
            line.extend(c * scale)
        for _ in range(scale):
            out.append(line)
    write_png(path, W, H, out)


if __name__ == "__main__":
    main()
