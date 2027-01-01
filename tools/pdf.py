#!/usr/bin/env python3
"""Build the book's PDF from book/.

Usage:
  python3 tools/pdf.py            # the whole book, into build/
  python3 tools/pdf.py 09 12      # only these chapters (or a, b... for appendices),
                                  # into build/preview.pdf, without the front matter

What you need: Pandoc (https://pandoc.org/installing.html) on your PATH, or its
path in PANDOC; and the Python packages in requirements.txt (typst, which brings
its own Typst; Pillow; PyMuPDF; PyYAML). Run tools/build.py first: the PDF is
made from book/, not from manuscript/.

How it works:

  1. Pandoc turns each chapter into Typst, with tools/pdf/book.lua.
  2. The screenshots are cropped (data/pdf-crops.yml) and made smaller: 256
     colors, or JPEG where that would show, as in photos.
  3. A screenshot that doesn't fit at the bottom of a page moves to the next
     one and leaves white space. Where making it a little smaller (never below
     MIN_SCALE) makes it fit, it's made smaller. Every chapter starts on a new
     page, so each is worked out on its own, at the same time.
  4. Typst makes the PDF: the cover (cover/cover.pdf), a title page, the license
     and photo credits, the contents, the chapters, and the back cover
     (cover/back.pdf) on an even page. tools/cover.py builds the two covers first.
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import fitz  # PyMuPDF
import typst
import yaml
from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
BOOK = ROOT / "book"
BUILD = ROOT / "build"
WORK = BUILD / "pdf"
CROPS_FILE = ROOT / "data" / "pdf-crops.yml"
FONTS = [str(ROOT / "cover" / "fonts")]

TITLE = "Building Websites with Drupal"
SUBTITLE = "A beginner’s guide to Drupal core and Drupal CMS"
AUTHOR = "Hilmar Kári Hallbjörnsson"
REPOSITORY = "https://github.com/drupalviking/developing-open-sourced-web-software-with-drupal"
# Where readers get the PDF and the book's files. Links to ../examples/ go there.
READERS_REPOSITORY = "https://github.com/drupalviking/drupal-open-university-books"
OUTPUT = "building-websites-with-drupal.pdf"

CM = 72 / 2.54
TEXT_WIDTH = 16 * CM
PAGE_TOP = 2.6 * CM
PAGE_BOTTOM = (29.7 - 2.4) * CM
MAX_HEIGHT = 19 * CM     # a screenshot with its caption still fits on a page
FULL_WIDTH = 1280        # a screenshot this wide fills the text's width
MIN_SCALE = 0.75         # how much smaller a screenshot may get to fill a page
COLOR_ERROR = 0.2        # how much of a screenshot (%) may change color visibly in 256 colors
MAX_RATIO = 1.93         # taller than this needs an entry in data/pdf-crops.yml


class PdfError(Exception):
    pass


def label(name: str) -> str:
    """09-media... -> Chapter 9; appendix-a-... -> Appendix A; the Preface has none."""
    if match := re.match(r"(\d\d)-", name):
        return f"Chapter {int(match[1])}" if match[1] != "00" else ""
    if match := re.match(r"appendix-(\w)-", name):
        return f"Appendix {match[1].upper()}"
    raise PdfError(f"book/{name}: not a chapter or an appendix")


def pandoc(source: str, chapter: str = "") -> str:
    program = os.environ.get("PANDOC") or shutil.which("pandoc")
    if not program:
        raise PdfError("Pandoc isn't installed: see https://pandoc.org/installing.html, or put its path in PANDOC.")
    result = subprocess.run(
        [program, "-f", "gfm+smart", "-t", "typst", "--wrap=none", "-L", str(ROOT / "tools" / "pdf" / "book.lua")],
        input=source, capture_output=True, text=True,
        env={**os.environ, "PDF_CHAPTER": chapter, "PDF_FILES": f"{READERS_REPOSITORY}/blob/main/site-building/"})
    if result.returncode:
        raise PdfError(f"{chapter}: {result.stderr.strip()}")
    return result.stdout


def crop(image: Image.Image, name: str, how: dict) -> Image.Image:
    if list(image.size) != how["size"]:
        raise PdfError(f"{name} is now {image.width}x{image.height}, not {how['size']}: check its crop in data/pdf-crops.yml.")
    pieces = [image.crop(tuple(box)) for box in how.get("rows") or how["columns"]]
    gap = 30
    if "columns" in how:
        out = Image.new("RGB", (sum(p.width for p in pieces) + gap * (len(pieces) - 1), max(p.height for p in pieces)), "white")
        x = 0
        for piece in pieces:
            if x:
                ImageDraw.Draw(out).line((x - gap // 2, 0, x - gap // 2, out.height), fill="#bbbbbb", width=2)
            out.paste(piece, (x, 0))
            x += piece.width + gap
        return out
    out = Image.new("RGB", (max(p.width for p in pieces), sum(p.height for p in pieces) + gap * (len(pieces) - 1)), "white")
    y = 0
    for piece in pieces:
        if y:
            for x in range(0, out.width, 24):
                ImageDraw.Draw(out).line((x, y - gap // 2, x + 12, y - gap // 2), fill="#888888", width=3)
        out.paste(piece, (0, y))
        y += piece.height + gap
    return out


def color_error(image: Image.Image, few: Image.Image) -> float:
    """The percentage of 16x16 pixel blocks whose average color changes visibly."""
    blocks = (max(1, image.width // 16), max(1, image.height // 16))
    red, green, blue = ImageChops.difference(image.resize(blocks, Image.BOX), few.resize(blocks, Image.BOX)).split()
    histogram = ImageChops.lighter(ImageChops.lighter(red, green), blue).histogram()
    return 100 * sum(histogram[9:]) / sum(histogram)


def prepare_image(name: str, how: dict | None) -> tuple[str, str, int, int]:
    """Crop and shrink one image into build/pdf/images/. Returns its new name and size."""
    source = BOOK / "images" / name
    if source.suffix == ".svg":
        raise PdfError(f"{name}: SVG images aren't supported yet")
    stamp = f"{source.stat().st_mtime_ns}-{how}-{COLOR_ERROR}"
    done = WORK / "images" / (source.stem + ".json")
    if done.is_file():
        old = json.loads(done.read_text())
        if old["stamp"] == stamp and (WORK / "images" / old["file"]).is_file():
            return name, old["file"], old["width"], old["height"]
    image = Image.open(source)
    if image.mode in ("RGBA", "LA", "P"):
        image = image.convert("RGBA")
        image = Image.alpha_composite(Image.new("RGBA", image.size, "white"), image)
    image = image.convert("RGB")
    if how:
        image = crop(image, name, how)
    elif image.width >= 1000 and image.height / image.width > MAX_RATIO:
        raise PdfError(f"{name} is {image.width}x{image.height}, too tall to read on a page: add a crop to data/pdf-crops.yml.")
    few = image.quantize(256, dither=Image.Dither.FLOYDSTEINBERG)
    if color_error(image, few.convert("RGB")) <= COLOR_ERROR:
        file = source.stem + ".png"
        few.save(WORK / "images" / file, optimize=True)
    else:
        file = source.stem + ".jpg"
        image.save(WORK / "images" / file, quality=90, subsampling=0, optimize=True)
    done.write_text(json.dumps({"stamp": stamp, "file": file, "width": image.width, "height": image.height}))
    return name, file, image.width, image.height


def natural_size(width: int, height: int, cropped_columns: bool) -> tuple[float, float]:
    w = TEXT_WIDTH if cropped_columns else min(1, width / FULL_WIDTH) * TEXT_WIDTH
    h = w * height / width
    if h > MAX_HEIGHT:
        w, h = w * MAX_HEIGHT / h, MAX_HEIGHT
    return w, h


def fit(chapter: str, body: str, sizes: dict, cropped: set[str]) -> dict:
    """Make screenshots a little smaller where that saves a half-empty page."""
    folder = WORK / chapter
    folder.mkdir(exist_ok=True)
    (folder / "main.typ").write_text((ROOT / "tools" / "pdf" / "template.typ").read_text() + body)
    tried = set(cropped)  # the cropped ones are small enough already
    while True:
        (folder / "sizes.json").write_text(json.dumps(sizes))
        options = dict(root=str(ROOT), font_paths=FONTS, sys_inputs={"draft": "1", "images": "../images"})
        pages = []
        with fitz.open(stream=typst.compile(str(folder / "main.typ"), **options), filetype="pdf") as document:
            for page in document:
                words = [w for w in page.get_text("words") if PAGE_TOP - 5 < w[1] and w[3] < PAGE_BOTTOM + 5]
                pages.append((max((w[3] for w in words), default=PAGE_TOP), min((w[1] for w in words), default=PAGE_BOTTOM), words))
        # A page that starts with a screenshot starts with its empty box: the
        # first words are the caption, far down. Match them to the figure.
        captions = re.findall(r'#shot\("([^"]+)", "[^"]+", ".*?"\)\[(?:Figure )?([\w.]+)', body)
        target = None
        for number in range(1, len(pages)):
            first = sorted(pages[number][2], key=lambda w: (round(w[1]), w[0]))[:2]
            if len(first) < 2 or first[0][4] != "Figure" or first[0][1] < PAGE_TOP + 60:
                continue
            id = next((i for i, n in captions if n.rstrip(".:") == first[1][4].rstrip(":")), None)
            if not id or id in tried:
                continue
            caption = 34  # the caption, and the space above the screenshot
            room = PAGE_BOTTOM - pages[number - 1][0] - caption
            w, h = sizes[id][:2]
            if MIN_SCALE * h <= room < h:
                target = (id, room / h)
                break
        if not target:
            return sizes
        id, scale = target
        tried.add(id)
        sizes = {**sizes, id: [sizes[id][0] * scale, sizes[id][1] * scale, *sizes[id][2:]]}


def front_matter() -> str:
    """The cover, the title page, the license with the photo credits, the contents."""
    git = lambda *args: subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()
    date, commit = git("log", "-1", "--format=%cd", "--date=format:%B %Y"), git("rev-parse", "--short", "HEAD")
    rows = [line for line in (ROOT / "examples" / "photos" / "CREDITS.md").read_text().split("\n") if line.startswith("| `")]
    credits = []
    for row in rows:
        _, shows, who, license, source, _ = [cell.strip() for cell in row.strip("|").split("|")]
        credits.append(f"- {shows}: {who}, {license}, {source}")
    license = pandoc(f"""**{TITLE}.** {SUBTITLE}

© {date[-4:]} {AUTHOR}. This edition was made in {date} (version {commit}).

The text and images are licensed under the [Creative Commons Attribution-ShareAlike 4.0 International license](https://creativecommons.org/licenses/by-sa/4.0/) (CC BY-SA 4.0). You may share and adapt them, also commercially, as long as you credit the book and share your changes under the same license.

The newest version of this book, and the files it uses: <{READERS_REPOSITORY}>

The book's source, and the place to report a mistake: <{REPOSITORY}>

Drupal is a registered trademark of Dries Buytaert.

**Photos.** The club's photos, on the cover and in the screenshots, are from Wikimedia Commons. Some are cropped or scaled down.

""" + "\n".join(credits) + "\n")
    return f"""#set document(title: "{TITLE}", author: "{AUTHOR}")
#page(margin: 0pt, header: none, numbering: none, image("/cover/cover.pdf", width: 100%, alt: "{TITLE}. {SUBTITLE}. {AUTHOR}"))
#page(header: none, numbering: none, {{
  set text(font: "Bricolage Grotesque", hyphenate: false)
  v(5cm)
  text(32pt, weight: "bold", fill: green)[{TITLE}]
  v(0.2cm)
  text(15pt)[{SUBTITLE}]
  v(1.5cm)
  text(14pt)[{AUTHOR}]
}})
#page(header: none, numbering: none)[#set text(9.5pt)
#v(1fr)
{license}]
#[
#show outline.entry.where(level: 1): it => {{ v(0.7em, weak: true); strong(it) }}
#show outline.entry: set text(10pt)
#show link: set text(fill: black)
#outline(depth: 2, title: [Contents])
]
"""


def pack_images(path: Path, files: list[str]) -> None:
    """Store the 256-color screenshots as that: Typst writes every PNG in full color."""
    few = {}
    for file in files:
        if file.endswith(".png"):
            image = Image.open(WORK / "images" / file)
            few[hashlib.sha256(image.convert("RGB").tobytes()).digest()] = image
    document = fitz.open(path)
    for xref in {image[0] for page in document for image in page.get_images(full=True)}:
        if document.xref_get_key(xref, "Filter")[1] != "/FlateDecode":
            continue
        # Only an image with exactly the same pixels as one of ours is replaced.
        image = few.get(hashlib.sha256(document.xref_stream(xref)).digest())
        if not image:
            continue
        space = document.xref_get_key(xref, "ColorSpace")[1]
        table = bytes(image.getpalette("RGB")).ljust(768, b"\0")[:768].hex()
        document.update_stream(xref, image.tobytes(), compress=True)
        document.xref_set_key(xref, "ColorSpace", f"[/Indexed {space} 255 <{table}>]")
    packed = path.with_suffix(".tmp")
    document.save(packed, garbage=1)
    document.close()
    packed.replace(path)


def main() -> int:
    wanted = [argument.lower() for argument in sys.argv[1:]]
    sources = sorted(BOOK.glob("*.md"))
    if wanted:
        sources = [s for s in sources if any(s.name.startswith((f"{w.zfill(2)}-", f"appendix-{w}-")) for w in wanted)]
        if not sources:
            raise PdfError(f"No chapter matches {' '.join(wanted)}")
    (WORK / "images").mkdir(parents=True, exist_ok=True)
    crops = yaml.safe_load(CROPS_FILE.read_text())

    bodies = {}
    for source in sources:
        body = pandoc(source.read_text(), source.stem)
        if (name := label(source.name)) and not body.startswith(f"= {name}"):
            body = re.sub(r"^= (.*)$", lambda m: f"= {name}. {m[1]}", body, count=1, flags=re.M)
        # Sections every chapter has stay out of the contents.
        body = re.sub(r"^== (Summary|Exercises|Want to know more\?)$", r"#heading(level: 2, outlined: false, bookmarked: true)[\1]", body, flags=re.M)
        bodies[source.stem] = body
    shots = {stem: re.findall(r'#shot(?:-inline)?\("([^"]+)", "([^"]+)"', body) for stem, body in bodies.items()}
    names = sorted({name for list_ in shots.values() for _, name in list_})

    with ProcessPoolExecutor() as pool:
        images = {name: rest for name, *rest in pool.map(prepare_image, names, [crops.get(n) for n in names])}
        sizes = {}
        for stem, list_ in shots.items():
            sizes[stem] = {}
            for id, name in list_:
                file, width, height = images[name]
                sizes[stem][id] = [*natural_size(width, height, "columns" in crops.get(name, {})), file]
        cropped = [{id for id, name in list_ if name in crops} for list_ in shots.values()]
        fitted = list(pool.map(fit, bodies, bodies.values(), sizes.values(), cropped))

    (WORK / "sizes.json").write_text(json.dumps({id: size for chapter in fitted for id, size in chapter.items()}))
    front = "" if wanted else front_matter()
    main_file = WORK / "main.typ"
    back = "" if wanted else f"""
#pagebreak(to: "even", weak: true)
#page(margin: 0pt, header: none, numbering: none, image("/cover/back.pdf", width: 100%, alt: "The back cover of {TITLE}"))
"""
    main_file.write_text((ROOT / "tools" / "pdf" / "template.typ").read_text() + front + "\n".join(bodies.values()) + back)
    output = BUILD / ("preview.pdf" if wanted else OUTPUT)
    typst.compile(str(main_file), output=str(output), root=str(ROOT), font_paths=FONTS)
    pack_images(output, sorted({file for file, _, _ in images.values()}))
    smaller = sum(new[id][0] < old[id][0] for new, old in zip(fitted, sizes.values()) for id in new)
    with fitz.open(output) as document:
        print(f"built {output.relative_to(ROOT)}: {len(document)} pages, {output.stat().st_size / 1e6:.0f} MB, {smaller} screenshots made smaller to fit")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except PdfError as error:
        print(f"error: {error}", file=sys.stderr)
        sys.exit(1)
