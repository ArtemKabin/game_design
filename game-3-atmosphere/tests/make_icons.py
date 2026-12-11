"""Generates the pixel-art icon atlas of Fristlos: assets/ui/icons.png + icons.json.

Every icon is drawn on 16 x 16 px and stored in an 18 x 18 cell (1 px
border, so the outline of shapes that reach the edge is not cut off). Drawn here from simple shapes in one palette (the
"Notizblock" UI palette), then shaded (1 px darker on the lower right of
every shape) and outlined automatically, so all icons share one style with
the alarm clock (assets/ui/icon.aseprite). Own work, CC0.
One 256 px atlas = one texture for the whole game (cheap to draw, ~10 KB).
Standard library only. Run from game-3-atmosphere/:  python tests/make_icons.py
"""
import json
import math
import os
import struct
import sys
import zlib

N = 16          # drawing grid
CELL = N + 2    # icon: drawing grid + 1 px border for the outline
PAD = 2         # empty pixels around every icon in the atlas (4 px between two icons)
STRIDE = CELL + 2 * PAD
COLS = 16
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui")

PAL = {
    "K": (0x12, 0x14, 0x1C), "W": (0xF4, 0xF1, 0xE8), "w": (0xC9, 0xC4, 0xB5),
    "g": (0x8A, 0x8F, 0x9E), "h": (0x55, 0x5A, 0x6A), "Y": (0xFF, 0xD2, 0x3F), "y": (0xC9, 0x9A, 0x1E),
    "R": (0xFF, 0x5A, 0x5F), "r": (0xB8, 0x32, 0x3A), "B": (0x5B, 0x9B, 0xFF), "b": (0x2F, 0x5F, 0xB3),
    "G": (0x6F, 0xD0, 0x6A), "d": (0x3A, 0x8A, 0x3E), "O": (0xFF, 0x9F, 0x43), "o": (0xC4, 0x6A, 0x1C),
    "N": (0xA8, 0x74, 0x4A), "n": (0x6A, 0x44, 0x28), "T": (0x5C, 0xC8, 0xC8), "t": (0x2F, 0x8A, 0x8A),
    "V": (0xB0, 0x7C, 0xE0), "v": (0x7A, 0x4F, 0xB0), "S": (0xF2, 0xC2, 0x9B), "s": (0xC8, 0x8E, 0x66),
    "C": (0xF2, 0xE2, 0xB0), "c": (0xCF, 0xB8, 0x78),
}
SHADE = {"W": "w", "w": "g", "g": "h", "Y": "y", "R": "r", "B": "b", "G": "d", "O": "o", "N": "n",
         "T": "t", "V": "v", "S": "s", "C": "c"}


class Icon:
    def __init__(self):
        self.p = [["." for _ in range(N)] for _ in range(N)]

    def px(self, c, pts):
        for x, y in pts:
            if 0 <= x < N and 0 <= y < N:
                self.p[y][x] = c
        return self

    def rect(self, c, x0, y0, x1, y1):
        return self.px(c, [(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)])

    def ell(self, c, cx, cy, rx, ry, y_max=99, y_min=-99):
        pts = []
        for y in range(N):
            for x in range(N):
                if ((x - cx) / (rx + 0.5)) ** 2 + ((y - cy) / (ry + 0.5)) ** 2 <= 1.0 and y_min <= y <= y_max:
                    pts.append((x, y))
        return self.px(c, pts)

    def line(self, c, x0, y0, x1, y1, w=1):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        pts = []
        for i in range(n + 1):
            x = round(x0 + (x1 - x0) * i / n)
            y = round(y0 + (y1 - y0) * i / n)
            for dx in range(w):
                pts.append((x + dx, y))
        return self.px(c, pts)

    def poly(self, c, verts):
        pts = []
        for y in range(N):
            for x in range(N):
                px, py = x + 0.5, y + 0.5
                inside = False
                j = len(verts) - 1
                for i in range(len(verts)):
                    xi, yi = verts[i]
                    xj, yj = verts[j]
                    if (yi > py) != (yj > py) and px < (xj - xi) * (py - yi) / (yj - yi + 1e-9) + xi:
                        inside = not inside
                    j = i
                if inside:
                    pts.append((x, y))
        return self.px(c, pts)

    def rows(self, x, y, rows):
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                if ch != ".":
                    self.px(ch, [(x + i, y + j)])
        return self

    def shade(self):
        """Lower-right edge of every shape one step darker."""
        q = [row[:] for row in self.p]
        for y in range(N):
            for x in range(N):
                c = self.p[y][x]
                if c not in SHADE:
                    continue
                below = self.p[y + 1][x] if y + 1 < N else "."
                right = self.p[y][x + 1] if x + 1 < N else "."
                if below != c or right != c:
                    q[y][x] = SHADE[c]
        self.p = q
        return self

    def outline(self):
        q = [row[:] for row in self.p]
        for y in range(N):
            for x in range(N):
                if self.p[y][x] != ".":
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    X, Y = x + dx, y + dy
                    if 0 <= X < N and 0 <= Y < N and self.p[Y][X] not in (".", "K"):
                        q[y][x] = "K"
                        break
        self.p = q
        return self


ICONS = {}


def icon(name):
    def deco(fn):
        ICONS[name] = fn
        return fn
    return deco


# --- HUD / stats ------------------------------------------------------------------

@icon("energy")
def _(i):
    i.rect("h", 6, 1, 9, 2).rect("Y", 4, 3, 11, 14).shade()
    i.px("W", [(9, 4), (8, 5), (9, 5), (7, 6), (8, 6), (6, 7), (7, 7), (8, 7), (9, 7), (8, 8), (9, 8),
               (7, 9), (8, 9), (6, 10), (7, 10), (6, 11)])

@icon("satiety")
def _(i):
    i.ell("R", 8, 9, 5, 5).shade().px("n", [(8, 2), (8, 3), (8, 4)]).px("G", [(9, 2), (10, 1), (10, 2), (11, 1)])
    i.px("W", [(5, 7), (6, 6), (5, 8)])

@icon("readiness")
def _(i):
    i.rect("B", 3, 2, 12, 13).rect("W", 5, 12, 12, 13).shade().rect("b", 3, 2, 4, 11)
    i.px("Y", [(10, 1), (10, 2), (10, 3), (10, 4)]).px("W", [(6, 5), (7, 5), (8, 5), (9, 5), (6, 7), (7, 7), (8, 7)])

@icon("stress")
def _(i):
    i.ell("g", 6, 7, 4, 3).ell("g", 10, 6, 4, 4).rect("g", 3, 7, 13, 9).shade()
    i.px("Y", [(9, 10), (8, 11), (9, 11), (7, 12), (8, 12), (9, 12), (8, 13), (7, 14)])

@icon("money")
def _(i):
    i.ell("Y", 8, 8, 6, 6).shade()
    i.rows(5, 5, [".yyy", "y...", "yyy.", "y...", "yyy.", "y...", ".yyy"])
    i.px("W", [(4, 5), (5, 4)])

@icon("note")
def _(i):
    i.rect("C", 3, 3, 12, 13).shade()
    for y in (5, 7, 9):
        i.line("c", 5, y, 10, y)
    i.px("R", [(5, 11), (6, 11), (7, 11)])

@icon("story")
def _(i):
    i.ell("W", 8, 7, 6, 5).px("W", [(5, 11), (4, 12), (5, 12), (4, 13)]).shade()
    i.px("R", [(8, 4), (8, 5), (8, 6), (8, 7), (8, 9)])

@icon("goal")
def _(i):
    i.rect("g", 3, 1, 4, 14).poly("R", [(5, 2), (14, 2), (11, 5), (14, 8), (5, 8)]).shade()
    i.rect("h", 2, 14, 6, 14)

@icon("clock")
def _(i):
    i.ell("Y", 4, 3, 2, 2).ell("Y", 11, 3, 2, 2).ell("R", 8, 9, 6, 6).ell("W", 8, 9, 4, 4).shade()
    i.line("K", 8, 9, 8, 6).line("K", 8, 9, 6, 7).px("h", [(5, 15), (11, 15)])

@icon("calendar")
def _(i):
    i.rect("W", 2, 3, 13, 14).rect("R", 2, 3, 13, 5).shade()
    i.px("K", [(5, 2), (10, 2)])
    for y in (8, 11):
        for x in (4, 7, 10):
            i.px("g", [(x, y), (x + 1, y)])
    i.px("R", [(10, 11), (11, 11)])

@icon("deadline")
def _(i):
    ICONS["calendar"](i)
    i.line("R", 4, 7, 11, 13, 2).line("R", 11, 7, 4, 13, 2)

# --- Phone apps -------------------------------------------------------------------

@icon("map")
def _(i):
    i.rect("G", 2, 3, 5, 13).rect("C", 6, 2, 9, 12).rect("G", 10, 3, 13, 13).shade()
    i.line("B", 3, 9, 12, 6).ell("R", 8, 5, 1, 1).px("r", [(8, 7)])

@icon("contacts")
def _(i):
    i.ell("S", 8, 5, 3, 3).ell("B", 8, 14, 5, 4, y_max=14).shade()
    i.px("K", [(7, 5), (9, 5)])

@icon("todos")
def _(i):
    i.rect("N", 3, 2, 12, 14).rect("W", 4, 4, 11, 13).shade().rect("g", 6, 1, 9, 3)
    for y in (6, 9, 12):
        i.px("G", [(5, y), (6, y + 1)]).line("w", 8, y, 10, y)

@icon("messages")
def _(i):
    i.ell("G", 6, 6, 5, 4).px("G", [(3, 10), (2, 11)]).ell("W", 10, 11, 4, 3).px("W", [(13, 14)]).shade()
    i.px("W", [(4, 6), (6, 6), (8, 6)]).px("g", [(8, 11), (10, 11), (12, 11)])

@icon("mail")
def _(i):
    i.rect("W", 1, 4, 14, 12).shade()
    i.line("g", 1, 4, 7, 9).line("g", 14, 4, 8, 9).px("R", [(12, 6), (13, 6), (12, 7), (13, 7)])

# --- Stations ---------------------------------------------------------------------

@icon("lecture")
def _(i):
    i.rect("b", 5, 8, 11, 11).poly("B", [(0.5, 6.5), (8, 3), (15.5, 6.5), (8, 10)]).shade()
    i.line("Y", 13, 6, 13, 11).px("Y", [(12, 12), (13, 12), (14, 12)])

@icon("study_group")
def _(i):
    i.ell("T", 11, 4, 2, 2).ell("T", 11, 12, 4, 4, y_max=14).ell("S", 6, 6, 3, 3).ell("O", 6, 14, 4, 4, y_max=14).shade()
    i.px("K", [(5, 6), (7, 6)])

@icon("submission")
def _(i):
    i.rect("W", 3, 1, 12, 14).shade()
    for y in (3, 5, 7):
        i.line("w", 5, y, 10, y)
    i.ell("R", 9, 11, 3, 2).px("W", [(8, 11), (9, 11), (10, 11)])

@icon("study_journal")
def _(i):
    i.rect("G", 3, 2, 12, 14).shade()
    for y in range(3, 14, 2):
        i.px("K", [(3, y)])
    i.rect("C", 6, 4, 10, 6)
    i.line("Y", 13, 4, 9, 12, 1).px("S", [(9, 13)]).px("R", [(13, 3)])

@icon("room_cleanup")
def _(i):
    i.line("N", 13, 1, 7, 8, 2).poly("Y", [(3, 9), (8, 8), (10, 10), (7, 15), (1, 15)]).shade()
    i.line("r", 5, 9, 9, 9)

@icon("kitchen_cleanup")
def _(i):
    i.ell("W", 7, 10, 6, 4).shade().ell("w", 7, 10, 3, 2)
    i.rect("Y", 9, 2, 14, 4).rect("G", 9, 5, 14, 6)
    i.px("B", [(3, 3), (5, 1), (6, 4)])

@icon("mensa")
def _(i):
    i.ell("W", 8, 8, 5, 5).shade().ell("w", 8, 8, 3, 3)
    i.line("g", 1, 6, 1, 14).px("g", [(0, 2), (0, 3), (0, 4), (2, 2), (2, 3), (2, 4), (1, 5), (0, 5), (2, 5)])
    i.line("g", 14, 2, 14, 14).px("g", [(15, 3), (15, 4), (15, 5), (15, 6)])

@icon("mail_app")
def _(i):
    ICONS["mail"](i)

@icon("bed")
def _(i):
    i.rect("N", 1, 10, 14, 12).rect("B", 5, 7, 14, 9).rect("W", 2, 7, 4, 9).shade()
    i.px("n", [(1, 13), (14, 13), (1, 8), (1, 9)])
    i.rows(9, 1, ["YYY", "..Y", ".Y.", "YYY"])

@icon("cook")
def _(i):
    i.rect("g", 3, 7, 12, 13).rect("h", 2, 6, 13, 6).shade()
    i.px("h", [(1, 9), (14, 9), (7, 5), (8, 5)])
    i.px("W", [(5, 1), (6, 2), (5, 3), (10, 1), (9, 2), (10, 3)])

@icon("snack")
def _(i):
    i.rect("W", 4, 1, 11, 14).shade().line("w", 4, 6, 11, 6).px("g", [(10, 3), (10, 4), (10, 8), (10, 9), (10, 10)])

@icon("shower")
def _(i):
    i.line("g", 3, 1, 10, 1).line("g", 10, 1, 10, 3).ell("g", 10, 4, 3, 1).shade()
    for x, y in ((8, 7), (10, 8), (12, 7), (9, 10), (11, 11), (7, 12), (12, 13), (9, 14)):
        i.px("B", [(x, y), (x, y + 1)])

@icon("toilet")
def _(i):
    i.rect("W", 3, 4, 12, 13).shade().ell("W", 7, 4, 4, 2).ell("w", 7, 4, 1, 1).px("K", [(7, 4)])
    i.rect("W", 12, 9, 14, 13).px("w", [(14, 13), (13, 13)])

@icon("sink")
def _(i):
    i.poly("B", [(8, 1), (12.5, 9), (12, 12), (8, 14.5), (4, 12), (3.5, 9)]).shade().px("W", [(6, 8), (6, 9), (7, 10)])

@icon("door")
def _(i):
    i.rect("N", 4, 1, 11, 14).shade().rect("n", 5, 2, 10, 2).px("Y", [(9, 8)])
    i.rect("h", 2, 14, 13, 14)

@icon("package")
def _(i):
    i.rect("O", 2, 5, 13, 13).rect("o", 1, 3, 14, 5).shade().rect("C", 7, 3, 8, 13)

@icon("laundry")
def _(i):
    i.rect("W", 2, 1, 13, 14).shade().line("w", 2, 4, 13, 4).px("G", [(4, 2)]).px("R", [(6, 2)])
    i.ell("g", 8, 9, 4, 4).ell("B", 8, 9, 2, 2).px("W", [(7, 8)])

# --- Items: room ------------------------------------------------------------------

def shirt(i, c, hood=False):
    i.poly(c, [(3, 2), (6, 1), (10, 1), (13, 2), (15, 6), (12, 7), (12, 14), (4, 14), (4, 7), (1, 6)])
    if hood:
        i.ell(c, 8, 2, 3, 2)
    i.shade()
    i.px("K" if not hood else SHADE[c], [(7, 2), (8, 2), (9, 2)])

@icon("Socke")
def _(i):
    i.poly("R", [(6, 1), (11, 1), (11, 10), (8, 14), (3, 14), (2, 11), (6, 9)]).shade()
    i.rect("W", 6, 3, 10, 4).rect("W", 6, 6, 10, 6)

@icon("Socken")
def _(i):
    ICONS["Socke"](i)

@icon("T-Shirt")
def _(i):
    shirt(i, "B")

@icon("Hoodie")
def _(i):
    shirt(i, "G", True)
    i.px("W", [(7, 5), (7, 6), (9, 5), (9, 6)])

@icon("Pulli")
def _(i):
    shirt(i, "O")
    i.line("o", 4, 10, 12, 10)

@icon("Jeans")
def _(i):
    i.poly("B", [(4, 1), (12, 1), (13, 14), (9, 14), (8, 6), (7, 14), (3, 14)]).shade().line("b", 4, 3, 12, 3)
    i.px("Y", [(8, 2)])

@icon("Handtuch")
def _(i):
    i.rect("T", 2, 3, 13, 12).shade()
    for x in (4, 7, 10):
        i.line("W", x, 3, x, 12)

@icon("Pizzakarton")
def _(i):
    i.rect("C", 1, 5, 14, 12).rect("c", 1, 4, 14, 5).shade().ell("R", 8, 9, 2, 1).px("Y", [(7, 9), (9, 9)])

@icon("Dose")
def _(i):
    i.rect("R", 5, 2, 10, 14).shade().rect("g", 5, 1, 10, 2).rect("W", 6, 6, 9, 9)

@icon("Chipstüte")
def _(i):
    i.poly("Y", [(3, 2), (13, 2), (12, 14), (4, 14)]).shade().rect("R", 4, 6, 12, 9).px("y", [(5, 2), (7, 2), (9, 2), (11, 2)])

@icon("Papierknäuel")
def _(i):
    i.ell("W", 8, 8, 6, 5).shade().line("w", 4, 7, 7, 9).line("w", 9, 5, 12, 9).line("w", 6, 11, 10, 11)

@icon("Kaffeebecher")
def _(i):
    i.poly("W", [(4, 3), (12, 3), (11, 14), (5, 14)]).shade().rect("N", 5, 7, 11, 10).rect("h", 3, 1, 12, 2)

@icon("Pfandflasche")
def _(i):
    i.rect("G", 5, 6, 10, 14).rect("G", 7, 1, 8, 5).ell("G", 7, 6, 3, 1).shade().rect("W", 5, 9, 10, 11)

@icon("Buch")
def _(i):
    i.rect("R", 3, 2, 12, 13).rect("W", 5, 12, 12, 13).shade().rect("r", 3, 2, 4, 11).rect("Y", 6, 5, 10, 6)

@icon("Ordner")
def _(i):
    i.rect("V", 4, 1, 11, 14).shade().rect("W", 6, 3, 9, 6).ell("W", 7, 10, 1, 1).px("K", [(7, 10)])

@icon("Ladekabel")
def _(i):
    i.line("W", 2, 13, 5, 9).line("W", 5, 9, 10, 10).line("W", 10, 10, 11, 5).rect("g", 9, 1, 13, 5).shade()
    i.px("Y", [(10, 0), (12, 0)])

@icon("Taschenrechner")
def _(i):
    i.rect("h", 3, 1, 12, 14).rect("G", 4, 2, 11, 4)
    for y in (6, 9, 12):
        for x in (4, 7, 10):
            i.px("W", [(x, y), (x + 1, y)])
    i.px("O", [(10, 12), (11, 12)])

@icon("Skript")
def _(i):
    i.rect("W", 4, 2, 13, 14).rect("W", 2, 1, 11, 13).shade().rect("B", 4, 3, 9, 4)
    for y in (6, 8, 10):
        i.line("w", 4, y, 9, y)
    i.px("g", [(3, 1), (3, 2)])

@icon("Kopfhörer")
def _(i):
    i.ell("h", 8, 8, 6, 6, y_max=7).ell("K", 8, 8, 5, 5, y_max=7).rect("R", 1, 8, 4, 13).rect("R", 11, 8, 14, 13).shade()
    i.px(".", [(x, y) for y in range(3, 8) for x in range(4, 12) if ((x - 8) / 5.5) ** 2 + ((y - 8) / 5.5) ** 2 < 1])

@icon("Notiz")
def _(i):
    ICONS["note"](i)

# --- Items: kitchen ---------------------------------------------------------------

@icon("Teller")
def _(i):
    i.ell("W", 8, 8, 7, 6).shade().ell("w", 8, 8, 4, 3).ell("W", 8, 7, 3, 2)

@icon("Tasse")
def _(i):
    i.rect("B", 3, 4, 11, 13).shade().rect("b", 12, 6, 14, 10).rect(".", 12, 7, 13, 9).rect("n", 4, 4, 10, 5)

@icon("Topf")
def _(i):
    i.rect("g", 2, 6, 13, 13).rect("h", 1, 5, 14, 5).shade().px("h", [(0, 8), (15, 8), (7, 4), (8, 4)])

@icon("Pfanne")
def _(i):
    i.ell("h", 6, 9, 5, 4).shade().ell("K", 6, 9, 3, 2).line("N", 11, 7, 15, 4, 1).px("N", [(14, 5), (15, 5)])

@icon("Glas")
def _(i):
    i.poly("W", [(4, 2), (12, 2), (11, 14), (5, 14)]).rect("B", 5, 7, 11, 13).shade().px("W", [(6, 4), (6, 5)])

@icon("Besteck")
def _(i):
    i.line("g", 4, 6, 4, 14).px("g", [(3, 1), (3, 2), (3, 3), (5, 1), (5, 2), (5, 3), (4, 4), (3, 4), (5, 4), (4, 5)])
    i.line("g", 11, 1, 11, 14).line("w", 12, 1, 12, 7)

@icon("Schüssel")
def _(i):
    i.ell("O", 8, 6, 7, 7, y_min=6).shade().line("o", 1, 6, 14, 6).rect("o", 6, 13, 10, 14)

@icon("Nudelreste")
def _(i):
    ICONS["Schüssel"](i)
    i.ell("Y", 8, 5, 4, 2).px("y", [(5, 5), (7, 4), (9, 5), (11, 4)]).px("R", [(8, 4), (9, 4)])

@icon("Bananenschale")
def _(i):
    i.poly("Y", [(2, 12), (6, 8), (8, 2), (10, 8), (14, 12), (10, 11), (8, 14), (6, 11)]).shade().px("n", [(8, 2), (2, 12), (14, 12)])

@icon("Pizzarand")
def _(i):
    i.ell("O", 8, 12, 7, 6, y_max=10).ell(".", 8, 12, 4, 3, y_max=10).shade().px("N", [(4, 8), (8, 6), (12, 8)])

@icon("Teebeutel")
def _(i):
    i.rect("C", 3, 6, 10, 14).shade().line("w", 6, 1, 6, 6).rect("G", 9, 1, 13, 3).px("W", [(10, 2)])

@icon("Eierschalen")
def _(i):
    i.ell("W", 5, 10, 4, 4, y_min=9).ell("W", 11, 9, 4, 4, y_min=8).shade()
    i.px("W", [(2, 8), (4, 9), (6, 8), (8, 9), (9, 7), (11, 8), (13, 7)])

# --- Memory (study group) -----------------------------------------------------------

@icon("Mensa")
def _(i):
    ICONS["mensa"](i)

@icon("Bibliothek")
def _(i):
    i.rect("R", 1, 11, 14, 13).rect("B", 2, 8, 13, 10).rect("G", 3, 5, 12, 7).rect("Y", 4, 2, 11, 4).shade()
    i.line("W", 3, 12, 13, 12).line("W", 4, 9, 12, 9)

@icon("Wecker")
def _(i):
    ICONS["clock"](i)

@icon("Kaffee")
def _(i):
    i.rect("W", 3, 6, 11, 14).shade().rect("n", 4, 6, 10, 7).rect("w", 12, 8, 14, 11).rect(".", 12, 9, 13, 10)
    i.px("w", [(5, 1), (6, 2), (5, 3), (5, 4), (9, 1), (8, 2), (9, 3), (9, 4)])

@icon("Fahrrad")
def _(i):
    i.ell("h", 4, 10, 3, 3).ell("h", 12, 10, 3, 3).ell(".", 4, 10, 1, 1).ell(".", 12, 10, 1, 1)
    i.line("R", 4, 10, 7, 5).line("R", 7, 5, 12, 10).line("R", 7, 5, 11, 5).line("R", 4, 10, 9, 10).px("h", [(6, 4), (7, 4), (11, 4), (12, 3)])

@icon("Waschmaschine")
def _(i):
    ICONS["laundry"](i)

@icon("Kühlschrank")
def _(i):
    ICONS["snack"](i)

@icon("Hörsaal")
def _(i):
    ICONS["lecture"](i)

@icon("Rucksack")
def _(i):
    i.rect("O", 3, 3, 12, 14).ell("O", 7, 4, 4, 2).shade().rect("o", 5, 9, 10, 13).rect("Y", 7, 10, 8, 10).px("n", [(6, 1), (7, 1), (8, 1)])

@icon("Stundenplan")
def _(i):
    ICONS["calendar"](i)

@icon("Deadline")
def _(i):
    ICONS["deadline"](i)

@icon("Bett")
def _(i):
    ICONS["bed"](i)

# --- Mensa food ---------------------------------------------------------------------

@icon("Pasta")
def _(i):
    i.ell("W", 8, 9, 7, 5).shade().ell("Y", 8, 8, 4, 3).px("y", [(5, 8), (7, 7), (9, 9), (11, 8)]).ell("R", 8, 7, 1, 1)

@icon("Salat")
def _(i):
    ICONS["Schüssel"](i)
    i.ell("G", 8, 5, 5, 3, y_max=6).px("d", [(5, 4), (9, 3), (11, 5)]).px("R", [(7, 4), (10, 5)])

@icon("Pommes")
def _(i):
    for x in (5, 7, 9, 11):
        i.line("Y", x, 1 + (x % 3), x, 8)
    i.poly("R", [(3, 6), (13, 6), (12, 14), (4, 14)]).shade().px("W", [(7, 10), (8, 10), (9, 10)])

@icon("Suppe")
def _(i):
    ICONS["Schüssel"](i)
    i.ell("O", 8, 6, 6, 1).px("G", [(6, 6), (10, 6)]).line("g", 12, 1, 9, 6)

@icon("Pizza")
def _(i):
    i.poly("Y", [(2, 3), (14, 3), (8, 15)]).rect("O", 2, 2, 14, 3).shade().px("R", [(6, 6), (7, 6), (10, 7), (8, 10), (9, 10)])

@icon("Apfel")
def _(i):
    ICONS["satiety"](i)

@icon("Pudding")
def _(i):
    i.ell("V", 8, 10, 6, 5, y_min=5).rect("V", 2, 11, 14, 13).shade().ell("W", 8, 5, 3, 2).px("R", [(8, 3)])

@icon("Wasser")
def _(i):
    i.rect("B", 5, 5, 10, 14).rect("B", 7, 1, 8, 4).shade().rect("W", 5, 8, 10, 10).rect("h", 7, 0, 8, 1)

@icon("Brötchen")
def _(i):
    i.ell("O", 8, 9, 7, 5).shade().line("o", 4, 7, 12, 10).px("C", [(5, 6), (6, 6)])


@icon("bin")
def _(i):
    i.poly("g", [(3, 4), (12, 4), (11, 14), (4, 14)]).rect("h", 2, 2, 13, 3).shade().rect("h", 6, 1, 9, 1)
    for x in (5, 7, 9):
        i.line("h", x, 6, x, 12)


@icon("basket")
def _(i):
    i.poly("N", [(1, 6), (14, 6), (12, 14), (3, 14)]).shade()
    for y in (8, 11):
        i.line("n", 2, y, 13, y)
    for x in (4, 7, 10):
        i.line("n", x, 7, x, 13)
    i.ell("B", 6, 5, 3, 2, y_max=6).ell("R", 10, 5, 2, 2, y_max=6)


def outline(p):
    """Dark 1 px outline around every coloured shape (4-neighbourhood)."""
    n = len(p)
    q = [row[:] for row in p]
    for y in range(n):
        for x in range(n):
            if p[y][x] != ".":
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                X, Y = x + dx, y + dy
                if 0 <= X < n and 0 <= Y < n and p[Y][X] not in (".", "K"):
                    q[y][x] = "K"
                    break
    return q


def build():
    names = list(ICONS)
    rows = (len(names) + COLS - 1) // COLS
    w, h = COLS * STRIDE, rows * STRIDE
    px = [[(0, 0, 0, 0)] * w for _ in range(h)]
    index = {}
    for k, name in enumerate(names):
        ic = Icon()
        ICONS[name](ic)
        grid = [["."] * CELL for _ in range(CELL)]
        for y in range(N):
            for x in range(N):
                grid[y + 1][x + 1] = ic.p[y][x]
        grid = outline(grid)
        ox, oy = (k % COLS) * STRIDE + PAD, (k // COLS) * STRIDE + PAD
        for y in range(CELL):
            for x in range(CELL):
                c = grid[y][x]
                if c != ".":
                    px[oy + y][ox + x] = PAL[c] + (255,)
        index[name] = k
    return names, px, w, h, index


def write_png(path, px, w, h, scale=1, bg=None):
    raw = bytearray()
    for y in range(h * scale):
        raw.append(0)
        for x in range(w * scale):
            p = px[y // scale][x // scale]
            if bg and p[3] == 0:
                p = bg
            raw.extend(p)
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w * scale, h * scale, 8, 6, 0, 0, 0))
    data += chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(data)


if __name__ == "__main__":
    names, px, w, h, index = build()
    os.makedirs(OUT, exist_ok=True)
    write_png(os.path.join(OUT, "icons.png"), px, w, h)
    with open(os.path.join(OUT, "icons.json"), "w", encoding="utf-8") as f:
        json.dump({"size": CELL, "draw_size": N, "stride": STRIDE, "pad": PAD, "columns": COLS, "icons": index}, f, ensure_ascii=False, indent=1)
    if len(sys.argv) > 1:   # preview: python tests/make_icons.py preview.png
        write_png(sys.argv[1], px, w, h, 6, (0x2A, 0x2E, 0x3C, 255))
    print("%d icons, atlas %dx%d" % (len(names), w, h))
