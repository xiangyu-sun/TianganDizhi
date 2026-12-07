#!/usr/bin/env python3
"""In-App Event images for "Lunar New Year 2027" (春節 2027-02-06, 丁未羊年).

    python3 fastlane/creative_assets/events/make_lny2027.py            # every locale + _notext
    python3 fastlane/creative_assets/events/make_lny2027.py en-US ja   # only these

Output (upload by hand in App Store Connect → the event → each localization):
  fastlane/creative_assets/events/lny2027/<locale>/event_card_1920x1080.png      16:9
  fastlane/creative_assets/events/lny2027/<locale>/event_details_1080x1920.png   9:16
  fastlane/creative_assets/events/lny2027/_notext/…                              same, no text at all
  fastlane/creative_assets/events/lny2027/contact_sheet_cards.png, contact_sheet_details.png

Apple's event-image rules (developer.apple.com/app-store/in-app-events/): avoid text and
logos where possible (never the event or app name), no borders or gradients (the App Store
adds its own crops and gradients), keep the card and details page visually continuous.
So the art is flat deep red with thin gold rings (the 時辰 dial echoed) and three real
captures from the app; the only text is one small decorative tag (歲次丁未 / Year of the
Goat …) high in the image, well clear of the bottom band where the App Store draws the
badge, name, description and Open button. `_notext` is the safest fallback.

Real UI only: the captures are the shipping app (fastlane/screenshots/zh-Hant), and the app
UI is Chinese in every locale, so the devices are identical across locales. System fonts
only (no Weibei). Helpers come from fastlane/cakit.py + render_text.swift.
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
FASTLANE = HERE.parent.parent
sys.path.insert(0, str(FASTLANE))
import cakit as ck  # noqa: E402

SHOTS = FASTLANE / "screenshots" / "zh-Hant"
OUT = HERE / "lny2027"
COPY = json.loads((OUT / "copy.json").read_text(encoding="utf-8"))["locales"]

CARD, DETAILS = (1920, 1080), (1080, 1920)
SS = 2  # work at 2x, downscale for crisp edges

RED = (158, 27, 30)          # flat; deeper than the app's festive widget tint so UI stands out
RING = (226, 184, 108)       # gold
RING_SOFT = (190, 60, 56)    # tone-on-tone, for large background circles
GOLD_HEX = "#F2D08C"


def shot(name: str) -> Image.Image:
    path = SHOTS / name
    if not path.exists():
        sys.exit(f"Missing capture {path}")
    return Image.open(path).convert("RGB")


def clock_app(): return shot("4_APP_IPHONE_65_4.png")      # 時辰 main screen: lunar date, 節氣, dial
def home_widgets(): return shot("1_APP_IPHONE_65_1.png")   # Home Screen widgets
def jieqi_list(): return shot("5_APP_IPHONE_65_5.png")     # 天干地支 > 節氣 list


def dial_rings(size, center, radius, tilt=0.0) -> Image.Image:
    """Thin gold rings with 12 dots on the outer one (十二時辰), flat colours, no fill."""
    layer = Image.new("RGBA", (size[0] * 2, size[1] * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy = center[0] * 2, center[1] * 2
    for r, w, col in ((radius * 1.00, 6, (*RING, 190)), (radius * 0.86, 3, (*RING, 110)),
                      (radius * 1.22, 4, (*RING, 70)), (radius * 1.45, 4, (*RING, 45))):
        r2 = r * 2
        d.ellipse((cx - r2, cy - r2, cx + r2, cy + r2), outline=col, width=w)
    for i in range(12):
        a = math.radians(30 * i + tilt)
        x, y = cx + math.cos(a) * radius * 2, cy + math.sin(a) * radius * 2
        dot = 15 if i % 3 == 0 else 9
        d.ellipse((x - dot, y - dot, x + dot, y + dot), fill=(*RING, 235))
    return layer.resize(size, Image.LANCZOS)


def sparkles(canvas, points, size=14):
    """Small gold dots, like scattered 金箔; deterministic positions."""
    d = ImageDraw.Draw(canvas)
    for (x, y, s) in points:
        r = size * s
        d.ellipse((x - r, y - r, x + r, y + r), fill=(*RING, 210))


def tag_image(locale: str, width: int, size: int) -> Image.Image | None:
    text = COPY[locale]["tag"]
    lang = ck.text_lang(locale)
    img = ck.render_texts([{"text": text, "lang": lang, "size": size, "width": width, "maxLines": 1,
                            "align": "center", "weight": "semibold", "color": GOLD_HEX, "lineHeight": 1.0}])[0]
    return ck.ink(img)


def outlined_tag(text_img: Image.Image) -> Image.Image:
    """The tag inside a thin gold outline (flat, like a seal), centred."""
    px, py = 70, 40
    w, h = text_img.width + 2 * px, text_img.height + 2 * py
    box = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(box)
    d.rounded_rectangle((0, 0, w - 1, h - 1), h // 2, fill=(*RED, 255), outline=(*RING, 235), width=5)
    box.alpha_composite(text_img, (px, py))
    return box


def tilted(img: Image.Image, degrees: float) -> Image.Image:
    return img.rotate(degrees, expand=True, resample=Image.BICUBIC)


def compose_card(tag: Image.Image | None) -> Image.Image:
    W, H = CARD[0] * SS, CARD[1] * SS
    canvas = Image.new("RGBA", (W, H), (*RED, 255))
    canvas.alpha_composite(dial_rings((W, H), (W // 2, round(H * 0.62)), 800))

    hero_h = 2260
    side_h = 1960
    hero = ck.phone(clock_app(), hero_h)
    left = tilted(ck.phone(home_widgets(), side_h), 6)
    right = tilted(ck.phone(jieqi_list(), side_h), -6)
    top = 420                                            # phones bleed off the bottom, which the App Store covers anyway
    ck.paste_with_shadow(canvas, left, (W // 2 - 1010 - left.width // 2, top + 260), blur=50, alpha=120)
    ck.paste_with_shadow(canvas, right, (W // 2 + 1010 - right.width // 2, top + 260), blur=50, alpha=120)
    ck.paste_with_shadow(canvas, hero, ((W - hero.width) // 2, top), blur=60, alpha=150)

    sparkles(canvas, [(340, 560, 1.0), (240, 980, 0.6), (3500, 640, 0.9), (3560, 1010, 0.6),
                      (760, 1500, 0.5), (3700, 1750, 0.5), (1000, 300, 0.5), (2860, 320, 0.6)])
    if tag:
        t = outlined_tag(tag)
        canvas.alpha_composite(t, ((W - t.width) // 2, 190))   # top centre: clear of the bottom text band
    return canvas.resize(CARD, Image.LANCZOS)


def compose_details(tag: Image.Image | None) -> Image.Image:
    W, H = DETAILS[0] * SS, DETAILS[1] * SS
    canvas = Image.new("RGBA", (W, H), (*RED, 255))
    canvas.alpha_composite(dial_rings((W, H), (W // 2, round(H * 0.40)), 900))

    hero = ck.phone(clock_app(), 1900)
    left = tilted(ck.phone(home_widgets(), 1500), 6)
    right = tilted(ck.phone(jieqi_list(), 1500), -6)
    top = 820                                            # lower 40% is the App Store's text and Open button
    ck.paste_with_shadow(canvas, left, (W // 2 - 700 - left.width // 2, top + 330), blur=50, alpha=120)
    ck.paste_with_shadow(canvas, right, (W // 2 + 700 - right.width // 2, top + 330), blur=50, alpha=120)
    ck.paste_with_shadow(canvas, hero, ((W - hero.width) // 2, top), blur=60, alpha=150)

    sparkles(canvas, [(300, 900, 1.0), (230, 520, 0.6), (4000, 760, 0.9), (4090, 520, 0.6),
                      (500, 2900, 0.5), (3700, 2900, 0.5), (900, 560, 0.5), (3420, 600, 0.6)])
    if tag:
        t = outlined_tag(tag)
        canvas.alpha_composite(t, ((W - t.width) // 2, 580))
    return canvas.resize(DETAILS, Image.LANCZOS)


def main(locales: list[str]) -> int:
    tags = {}
    if locales:
        imgs = [tag_image(loc, 1500, 128) for loc in locales if loc != "_notext"]
        tags = dict(zip([l for l in locales if l != "_notext"], imgs))
    outputs = []
    for loc in locales:
        tag = tags.get(loc)
        out_dir = OUT / loc
        outputs.append(ck.save(compose_card(tag), out_dir / "event_card_1920x1080.png", CARD))
        outputs.append(ck.save(compose_details(tag), out_dir / "event_details_1080x1920.png", DETAILS))
        print(f"✓ {loc}")
    return 0 if outputs else 1


def sheet() -> None:
    cards = sorted(OUT.glob("*/event_card_1920x1080.png"))
    details = sorted(OUT.glob("*/event_details_1080x1920.png"))
    ck.contact_sheet(cards, OUT / "contact_sheet_cards.png", cols=3, thumb_w=640)
    ck.contact_sheet(details, OUT / "contact_sheet_details.png", cols=5, thumb_w=360)


if __name__ == "__main__":
    args = sys.argv[1:] or list(COPY) + ["_notext"]
    code = main(args)
    sheet()
    sys.exit(code)
