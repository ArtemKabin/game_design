"""Turns a Markdown file from this folder into a plain PDF (A4).

    python docs/decisions/make_pdf.py docs/decisions/game3-entscheidungsprotokoll.md

Writes a temporary <name>.html next to it and prints it to <name>.pdf with Edge or
Chrome in headless mode. Only the Markdown this folder uses is supported:
headings, paragraphs, block quotes, bullet lists, tables, **bold**, `code`.
Standard library only.
"""
import html
import os
import re
import subprocess
import sys

BROWSERS = [
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
]

CSS = """
@page { size: A4; margin: 18mm 16mm 18mm 16mm; }
body { font-family: "Segoe UI", Arial, sans-serif; font-size: 10pt; line-height: 1.45; color: #1d1d1f; }
h1 { font-size: 15pt; margin: 18pt 0 6pt; padding-bottom: 3pt; border-bottom: 1.5pt solid #1d1d1f; page-break-after: avoid; }
h1:first-child { font-size: 20pt; margin-top: 0; }
h2 { font-size: 12pt; margin: 14pt 0 4pt; page-break-after: avoid; }
p { margin: 4pt 0 6pt; }
blockquote { margin: 6pt 0; padding: 3pt 10pt; border-left: 3pt solid #b8b8bd; color: #444; font-style: italic; background: #f6f6f7; page-break-inside: avoid; }
table { border-collapse: collapse; width: 100%; margin: 4pt 0 10pt; font-size: 9pt; page-break-inside: auto; }
tr { page-break-inside: avoid; }
th, td { border: 0.6pt solid #c4c4c8; padding: 3pt 5pt; vertical-align: top; text-align: left; }
th { background: #ececef; }
code { font-family: Consolas, monospace; font-size: 8.5pt; background: #f0f0f2; padding: 0 2pt; }
ul { margin: 2pt 0 6pt 14pt; padding: 0; }
li { margin: 1pt 0; }
"""


def inline(text: str) -> str:
    text = html.escape(text, quote=False)
    text = re.sub(r"`([^`]+)`", r"<code>\1</code>", text)
    text = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", text)
    return text


def convert(md: str) -> str:
    out = []
    lines = md.splitlines()
    i = 0
    while i < len(lines):
        line = lines[i]
        if not line.strip():
            i += 1
            continue
        m = re.match(r"(#{1,3}) (.*)", line)
        if m:
            level = len(m.group(1))
            out.append(f"<h{level}>{inline(m.group(2))}</h{level}>")
            i += 1
        elif line.startswith("|"):
            rows = []
            while i < len(lines) and lines[i].startswith("|"):
                cells = [c.strip() for c in lines[i].strip().strip("|").split("|")]
                if not all(re.fullmatch(r":?-+:?", c) for c in cells):
                    rows.append(cells)
                i += 1
            out.append("<table>")
            for r, cells in enumerate(rows):
                tag = "th" if r == 0 else "td"
                out.append("<tr>" + "".join(f"<{tag}>{inline(c)}</{tag}>" for c in cells) + "</tr>")
            out.append("</table>")
        elif line.startswith(">"):
            parts = []
            while i < len(lines) and lines[i].startswith(">"):
                parts.append(lines[i][1:].strip())
                i += 1
            out.append(f"<blockquote>{inline(' '.join(parts))}</blockquote>")
        elif line.startswith("* "):
            out.append("<ul>")
            while i < len(lines) and lines[i].startswith("* "):
                out.append(f"<li>{inline(lines[i][2:])}</li>")
                i += 1
            out.append("</ul>")
        else:
            parts = []
            while i < len(lines) and lines[i].strip() and not re.match(r"(#|\||>|\* )", lines[i]):
                parts.append(lines[i].strip())
                i += 1
            out.append(f"<p>{inline(' '.join(parts))}</p>")
    return "\n".join(out)


def main() -> None:
    src = os.path.abspath(sys.argv[1])
    base = os.path.splitext(src)[0]
    with open(src, encoding="utf-8") as f:
        md = f.read()
    title = re.search(r"^# (.*)", md, re.M).group(1)
    page = (f"<!DOCTYPE html><html lang='de'><head><meta charset='utf-8'><title>{html.escape(title)}</title>"
            f"<style>{CSS}</style></head><body>{convert(md)}</body></html>")
    with open(base + ".html", "w", encoding="utf-8") as f:
        f.write(page)
    browser = next((b for b in BROWSERS if os.path.exists(b)), None)
    if browser is None:
        sys.exit("No Edge or Chrome found; open the .html and print it to PDF by hand.")
    url = "file:///" + (base + ".html").replace("\\", "/")
    subprocess.run([browser, "--headless", "--disable-gpu", "--no-pdf-header-footer",
                    f"--print-to-pdf={base}.pdf", url], check=True, capture_output=True)
    os.remove(base + ".html")
    print("wrote", base + ".pdf")


if __name__ == "__main__":
    main()
