#!/usr/bin/env python3
"""The listing's last shot, "one app on every device", for the iPad and iPhone Duo sets.

The iPhone version is the 2.86.0 listing's own image (kept byte-identical, see
screenshots_asc_backup/<locale>/9_APP_IPHONE_67_9.png). This draws the same page for the two
other canvases: cream paper, red dash, two-line headline, subline, then an iPad, an iPhone and a
Watch in simple black bezels from the raw captures.

  devices_montage.py                       all locales, iPad and Duo
  devices_montage.py --locales zh-Hant     one locale
  devices_montage.py --only ipad           one canvas (ipad | duo)

Reads  fastlane/captures/<locale, en for en-US>/{ipad,iphone}/{clock,widgets}.png and the Watch shot from
       fastlane/screenshots_asc_backup/<locale>/2_APP_WATCH_ULTRA_2.png.
Writes fastlane/screenshots_marketing/<locale>/9_APP_IPAD_PRO_3GEN_129_9.png and
       fastlane/screenshots_duo/<locale>/9_APP_IPHONE_DUO_9.png.
"""
from __future__ import annotations

import argparse
import os

from PIL import Image, ImageDraw, ImageFilter

from marketing_screenshots import headline_font, rounded_mask

HERE = os.path.dirname(os.path.abspath(__file__))
PAPER, PAPER_CENTER = (240, 233, 219), (247, 241, 230)
INK, MUTED, RED = (34, 32, 27), (100, 92, 82), (176, 48, 36)
BEZEL = (16, 16, 18)

COPY = {
    "zh-Hant": ("iPhone、iPad\nMac、Apple Watch", "一個 App，全裝置支援"),
    "zh-Hans": ("iPhone、iPad\nMac、Apple Watch", "一个 App，全设备支持"),
    "en-US": ("iPhone, iPad,\nMac and Apple Watch", "One app on every device"),
}

# canvas size, headline px, subline px, header height, and each device's (x, y, width) as
# fractions of the canvas width/height.
LAYOUTS = {
    "ipad": dict(size=(2064, 2752), head=178, sub=66, header=800,
                 ipad=(0.025, 0.285, 0.74), phone=(0.62, 0.37, 0.34), watch=(0.05, 0.72, 0.19)),
    "duo": dict(size=(1398, 2034), head=120, sub=46, header=560,
                ipad=(0.025, 0.285, 0.70), phone=(0.60, 0.385, 0.34), watch=(0.045, 0.72, 0.205)),
}


def paper(size):
    w, h = size
    base = Image.new("RGB", size, PAPER)
    glow = Image.new("L", size, 0)
    ImageDraw.Draw(glow).ellipse((-w * 0.2, -h * 0.1, w * 1.2, h * 0.6), fill=255)
    glow = glow.filter(ImageFilter.GaussianBlur(w * 0.12))
    return Image.composite(Image.new("RGB", size, PAPER_CENTER), base, glow)


def framed(shot: Image.Image, width: int, bezel: float, radius: float) -> Image.Image:
    """The screenshot scaled to `width` inside a black bezel, with a soft shadow, as RGBA."""
    b = round(width * bezel)
    inner_w = width - 2 * b
    inner_h = round(shot.height * inner_w / shot.width)
    shot = shot.convert("RGB").resize((inner_w, inner_h), Image.LANCZOS)
    w, h = width, inner_h + 2 * b
    r = round(width * radius)
    pad = round(width * 0.08)
    out = Image.new("RGBA", (w + 2 * pad, h + 2 * pad), (0, 0, 0, 0))
    shadow = Image.new("L", out.size, 0)
    shadow.paste(rounded_mask((w, h), r), (pad, pad + round(width * 0.02)))
    shadow = shadow.filter(ImageFilter.GaussianBlur(pad * 0.45)).point(lambda v: int(v * 0.35))
    out.paste(Image.new("RGBA", out.size, (40, 30, 20, 255)), (0, 0), shadow)
    out.paste(Image.new("RGBA", (w, h), BEZEL + (255,)), (pad, pad), rounded_mask((w, h), r))
    out.paste(shot, (pad + b, pad + b), rounded_mask((inner_w, inner_h), max(1, r - b)))
    return out


def watch(shot: Image.Image, width: int) -> Image.Image:
    body = framed(shot, width, 0.075, 0.26)
    pad = round(width * 0.08)
    band_w, band_h = round(width * 0.66), round(body.height * 1.9)
    out = Image.new("RGBA", (body.width, band_h), (0, 0, 0, 0))
    band = Image.new("RGBA", (band_w, band_h), (64, 56, 50, 255))
    out.paste(band, ((body.width - band_w) // 2, 0), rounded_mask((band_w, band_h), round(band_w * 0.18)))
    out.alpha_composite(body, (0, (band_h - body.height) // 2))
    return out


def draw_mixed(draw, xy, text, size, fill, language):
    """Centered line: Latin in SF Black, the CJK enumeration comma in PingFang."""
    latin = headline_font(size, "")
    cjk = headline_font(size, language) if language != "en-US" else latin
    runs, cur, cur_cjk = [], "", False
    for ch in text:
        is_cjk = ch == "、"
        if cur and is_cjk != cur_cjk:
            runs.append((cur, cur_cjk)); cur = ""
        cur, cur_cjk = cur + ch, is_cjk
    runs.append((cur, cur_cjk))
    # The full-width comma is a whole em wide; pull it in so it sits against the words, as in
    # the iPhone version.
    def advance(t, c):
        return (0.8 * size) if c else draw.textlength(t, font=latin)

    total = sum(advance(t, c) for t, c in runs)
    x, y = xy[0] - total / 2, xy[1]
    for t, c in runs:
        if c:
            draw.text((x - 0.08 * size, y), t, font=cjk, fill=fill, anchor="lm")
        else:
            draw.text((x, y), t, font=latin, fill=fill, anchor="lm")
        x += advance(t, c)


def compose(locale: str, kind: str) -> Image.Image:
    cfg = LAYOUTS[kind]
    W, H = cfg["size"]
    canvas = paper(cfg["size"]).convert("RGBA")
    draw = ImageDraw.Draw(canvas)

    head, sub = COPY[locale]
    dash_w, dash_h = round(W * 0.091), round(W * 0.0136)
    y = round(cfg["header"] * 0.15)
    draw.rectangle(((W - dash_w) // 2, y, (W + dash_w) // 2, y + dash_h), fill=RED)
    y += dash_h + round(cfg["head"] * 0.62)
    for line in head.split("\n"):
        draw_mixed(draw, (W / 2, y), line, cfg["head"], INK, locale)
        y += round(cfg["head"] * 1.12)
    y += round(cfg["sub"] * 0.25)
    sub_font = headline_font(cfg["sub"], "" if locale == "en-US" else locale)
    if locale == "en-US":
        sub_font.set_variation_by_axes([100, 96, 400, 500])
    draw.text((W / 2, y), sub, font=sub_font, fill=MUTED, anchor="mm")

    cap = os.path.join(HERE, "captures", {"en-US": "en"}.get(locale, locale))
    wshot = Image.open(os.path.join(HERE, "screenshots_asc_backup", locale, "2_APP_WATCH_ULTRA_2.png"))
    pieces = [
        ("ipad", framed(Image.open(os.path.join(cap, "ipad", "clock.png")), round(W * cfg["ipad"][2]), 0.016, 0.05)),
        ("phone", framed(Image.open(os.path.join(cap, "iphone", "widgets.png")), round(W * cfg["phone"][2]), 0.022, 0.085)),
        ("watch", watch(wshot, round(W * cfg["watch"][2]))),
    ]
    for key, img in pieces:
        fx, fy, _ = cfg[key]
        canvas.alpha_composite(img, (round(W * fx), round(H * fy)))
    return canvas.convert("RGB")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--locales", nargs="*", default=list(COPY))
    ap.add_argument("--only", choices=list(LAYOUTS))
    args = ap.parse_args()
    for locale in args.locales:
        for kind in ([args.only] if args.only else LAYOUTS):
            out = (os.path.join(HERE, "screenshots_marketing", locale, "9_APP_IPAD_PRO_3GEN_129_9.png")
                   if kind == "ipad" else
                   os.path.join(HERE, "screenshots_duo", locale, "9_APP_IPHONE_DUO_9.png"))
            compose(locale, kind).save(out)
            print("wrote", os.path.relpath(out, HERE))


if __name__ == "__main__":
    main()
