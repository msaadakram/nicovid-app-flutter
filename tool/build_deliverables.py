#!/usr/bin/env python3
"""Builds the store/UI deliverables from the golden screenshots.

Outputs:
  store/ui/NicoVid-UI-ContactSheet.png   — every screen in one grid
  store/ui/NicoVid-UI-Design.pdf         — cover page + one page per screen

Usage:  python3 tool/build_deliverables.py
"""

from __future__ import annotations

import pathlib
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(__file__).resolve().parents[1]
GOLDENS = ROOT / "test" / "goldens"
SCREENS_OUT = ROOT / "store" / "ui" / "screens"
STORE = ROOT / "store" / "ui"

FOREST = (24, 43, 39)
LIME = (210, 243, 130)
INK = (20, 32, 29)
MUTED = (120, 132, 127)
PAPER = (246, 247, 245)

TITLES = {
    "00_language.png": "First launch — choose your language",
    "00_splash.png": "Splash",
    "01_home.png": "Home — paste a link",
    "02_downloads.png": "Downloads",
    "03_transcripts.png": "Transcripts",
    "04_settings.png": "Settings",
    "05_download_options.png": "Download options",
    "06_transcript_reader.png": "Transcript reader",
    "07_video_unavailable.png": "Video unavailable",
    "09_download_progress.png": "Download progress",
    "10_download_complete.png": "Download complete · transcript ready",
    "11_home_japanese.png": "Home — Japanese",
    "12_settings_japanese.png": "Settings — Japanese",
    "13_active_downloads.png": "Downloads — all active jobs live",
}


def _font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    names = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else
        "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf" if bold else
        "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
    ]
    for name in names:
        if pathlib.Path(name).exists():
            return ImageFont.truetype(name, size)
    return ImageFont.load_default()


def _screens() -> list[pathlib.Path]:
    files = sorted(GOLDENS.glob("*.png"))
    if not files:
        sys.exit("No goldens found — run `flutter test --update-goldens` first.")
    return files


def _copy_screens(files: list[pathlib.Path]) -> None:
    SCREENS_OUT.mkdir(parents=True, exist_ok=True)
    for path in files:
        target = SCREENS_OUT / path.name
        if not target.exists() or target.read_bytes() != path.read_bytes():
            target.write_bytes(path.read_bytes())
        print(f"screen  {target.relative_to(ROOT)}")


def _contact_sheet(files: list[pathlib.Path]) -> None:
    columns = 4
    cell_w = 300
    gap = 28
    label_h = 34
    header_h = 150

    thumbs: list[tuple[pathlib.Path, Image.Image]] = []
    for path in files:
        image = Image.open(path).convert("RGB")
        ratio = cell_w / image.width
        thumbs.append((path, image.resize((cell_w, int(image.height * ratio)), Image.LANCZOS)))

    rows = (len(thumbs) + columns - 1) // columns
    row_heights = []
    for row in range(rows):
        chunk = thumbs[row * columns:(row + 1) * columns]
        row_heights.append(max(img.height for _, img in chunk) + label_h)

    width = gap + columns * (cell_w + gap)
    height = header_h + gap + sum(row_heights) + gap

    sheet = Image.new("RGB", (width, height), PAPER)
    draw = ImageDraw.Draw(sheet)
    draw.rectangle((0, 0, width, header_h - gap // 2), fill=FOREST)
    draw.text((gap, 40), "NicoVid", font=_font(44, True), fill=LIME)
    draw.text((gap, 96), "Flutter app · UI kit — every screen", font=_font(20), fill=(220, 232, 226))

    y = header_h
    for row in range(rows):
        chunk = thumbs[row * columns:(row + 1) * columns]
        x = gap
        for path, image in chunk:
            sheet.paste(image, (x, y))
            title = TITLES.get(path.name, path.stem.replace("_", " ").title())
            draw.text((x, y + image.height + 8), title, font=_font(15, True), fill=INK)
            draw.text((x, y + image.height + 24), path.stem.replace("_", " "), font=_font(12), fill=MUTED)
            x += cell_w + gap
        y += row_heights[row]

    out = STORE / "NicoVid-UI-ContactSheet.png"
    sheet.save(out)
    print(f"sheet   {out.relative_to(ROOT)} ({sheet.width}x{sheet.height})")


def _pdf(files: list[pathlib.Path]) -> None:
    pages: list[Image.Image] = []

    cover_w, cover_h = 1240, 1754
    cover = Image.new("RGB", (cover_w, cover_h), PAPER)
    draw = ImageDraw.Draw(cover)
    draw.rectangle((0, 0, cover_w, 640), fill=FOREST)
    draw.text((110, 200), "NicoVid", font=_font(96, True), fill=LIME)
    draw.text((110, 330), "Niconico downloader for Android", font=_font(34), fill=(220, 232, 226))
    draw.text((110, 390), "Flutter · UI design kit", font=_font(26), fill=(190, 208, 199))
    y = 740
    draw.text((110, y), "Screens", font=_font(34, True), fill=INK)
    y += 70
    for path in files:
        title = TITLES.get(path.name, path.stem.replace("_", " ").title())
        draw.text((110, y), f"{path.stem.replace('_', ' ')} — {title}", font=_font(24), fill=MUTED)
        y += 44
    draw.text((110, cover_h - 160), "Every screen is rendered from the app's golden tests.", font=_font(22), fill=MUTED)
    pages.append(cover)

    for path in files:
        image = Image.open(path).convert("RGB")
        ratio = min(1.0, 1000 / image.width)
        page = Image.new("RGB", (1240, 1754), PAPER)
        scaled = image.resize((int(image.width * ratio), int(image.height * ratio)), Image.LANCZOS)
        x = (1240 - scaled.width) // 2
        page.paste(scaled, (x, 150))
        page_draw = ImageDraw.Draw(page)
        title = TITLES.get(path.name, path.stem.replace("_", " ").title())
        page_draw.text((110, 80), title, font=_font(38, True), fill=INK)
        page_draw.text((110, 130), path.stem.replace("_", " "), font=_font(20), fill=MUTED)
        page_draw.rectangle((0, 0, 1240, 16), fill=LIME)
        pages.append(page)

    out = STORE / "NicoVid-UI-Design.pdf"
    pages[0].save(out, "PDF", resolution=150, save_all=True, append_images=pages[1:])
    print(f"pdf     {out.relative_to(ROOT)} ({len(pages)} pages)")


def main() -> None:
    STORE.mkdir(parents=True, exist_ok=True)
    files = _screens()
    _copy_screens(files)
    _contact_sheet(files)
    _pdf(files)


if __name__ == "__main__":
    main()
