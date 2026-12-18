#!/usr/bin/env python3
"""Captioned App Store screenshots, composed from raw simulator captures.

    python3 fastlane/marketing_screenshots.py                 # every locale in LOCALES
    python3 fastlane/marketing_screenshots.py es-MX           # only these
    python3 fastlane/marketing_screenshots.py --sheet <png>   # also write a contact sheet
    python3 fastlane/marketing_screenshots.py --only lockscreen,devices   # just these shots

Incremental: the script never empties an output folder. It (re)writes only the shots it
builds, each as <n>_<display type>_<n>.png with n = the shot's place in SHOTS/WATCH_SHOTS,
so files of other shots stay as they are. Without --only, files of a display type whose
index is past the end of its shot list are moved to screenshots_marketing_archive/.

Needs Pillow and macOS (the headline is set in the system font, SF Pro Black).

Input    fastlane/captures/<capture set>/{iphone,ipad,watch}/<shot>.png  (git-ignored)
Output   fastlane/screenshots_marketing/<locale>/<n>_<display type>_<n>.png

    folder   capture size   display type               device used for the capture
    iphone   1320x2868      APP_IPHONE_67              iPhone 17 Pro Max
    ipad     2064x2752      APP_IPAD_PRO_3GEN_129      iPad Pro 13-inch
    watch    422x514        APP_WATCH_ULTRA            Apple Watch Ultra 3 (49mm)

iPhone and iPad shots get a caption band on top and the whole capture below it (nothing
covered, no device frame). Watch shots are copied without a caption, only flattened to
RGB. Every output is checked for size and for the lack of an alpha channel.

To add a language: put its captions in CAPTIONS and its locales in LOCALES.

Capturing (what makes the shots look right)
  * Use dedicated simulators. Set language and region first, then reboot:
      xcrun simctl spawn <udid> defaults write -g AppleLanguages -array es-ES
      xcrun simctl spawn <udid> defaults write -g AppleLocale es_ES
  * iPad: Settings > Multitasking > Full Screen Apps, or every shot has a window handle
    and the app name in the status bar.
  * Status bar:  xcrun simctl status_bar <udid> override --time 9:41 --batteryState charged
    --batteryLevel 100 --wifiBars 3 --cellularBars 4
    Leave the date alone on iPad: an ISO --time prints the date in English.
  * The app's clock must agree with the status bar (時辰, lunar date). Pick the GMT offset
    that makes it 09:41 now, e.g. GMT+0339, then
      xcrun simctl spawn <udid> launchctl setenv TZ GMT+0339
      SIMCTL_CHILD_TZ=GMT+0339 xcrun simctl launch <udid> com.uriphium.TianganDizhi UITestMode
    UITestMode hides onboarding and the review prompt.
  * Widgets, and the watch (no status bar override), need the whole system on that time:
      SIMCTL_CHILD_TZ=GMT+0339 xcrun simctl boot <udid>
    A simulator booted this way ignores a different per-launch TZ; reboot plainly first.
  * Festival calendar: relaunch with TZ=Europe/Madrid so solar-term dates suit Spain and
    match between devices. Bazi: relaunch with TZ=GMT+0800, so the birth time picked is the
    hour pillar shown, and set a birth date (it starts at "born now").
    Used here: 26 Nov 1990, 09:xx, which has all five elements.
  * Location:  xcrun simctl privacy <udid> grant location <bundle id>, then
    simctl location set with a longitude near offset*15, so sunrise and sunset look
    natural (without it the main screen asks to enable location).
  * In the app group's plist (simctl get_app_container <udid> <bundle id>
    group.uriphium.tiangandizhi) set analyticsEnabled NO with simctl spawn defaults write.
  * Navigation: simctl cannot tap. The Oct 2026 and Nov 2026 captures drove a throwaway
    copy of the project (an XCUITest for iPhone and iPad, launch variables for the watch).
    From 2.87.0 that XCUITest is kept in fastlane/screenshot_capture/ (copy it over
    ScreenTests.swift in the throwaway copy); plan: docs/screenshot-plan-2.87.0.md.
  * Skip screens that cut Spanish or show Chinese prose (as of 2.83.0): month grid, week
    strip, calendar widget; custom holidays (category reads 自訂); seasonal health and
    almanac widgets, Twelve Gods; on the watch, long navigation titles and Five Notes.

iPhone Duo (--duo; Dec 2026, 2.85.0)
  * Input fastlane/captures/<set>/duo/<shot>.png, 1398x2034 = the outer display, which a
    freshly booted Duo simulator shows (the inner one needs Device Hub). Output goes to
    fastlane/screenshots_duo/<locale>/, which deliver must never read (unknown size).
  * Capture with a dedicated simulator (xcrun simctl create "Tiangan Duo"
    com.apple.CoreSimulator.SimDeviceType.iPhone-Duo <iPhone19-4 runtime>) and
    xcrun simctl io <udid> screenshot --display=primary. The status bar is in a side rail.
  * iOS reads TZ=GMT+hhmm as UTC+hh:mm (not POSIX): for 09:41 when it is 15:26 UTC use
    GMT-0545. Bazi again with TZ=GMT+0800. Language per launch:
    -AppleLanguages "(zh-Hant)" -AppleLocale zh_TW.
  * The Dec 2026 run opened each screen with a SHOT launch variable read by AppRouter,
    GuaListView and BaziView in a throwaway copy (no XCUITest needed).
  * Widgets shot: the widgets (large 時辰 dial, small 節氣, small 時辰) were placed by hand
    on an empty third Home Screen page with the simulator panel's tap/swipe. Widgets use
    the system language and time zone, so per language: simctl spawn defaults write -g
    AppleLanguages/AppleLocale, then reboot with SIMCTL_CHILD_TZ=<offset> simctl boot,
    swipe to page 3 and capture. Placement survives reboots.
  * Upload: ~/.claude/skills/appstore-upload/scripts/replace_screenshot_set.rb
    com.uriphium.TianganDizhi <version> IOS APP_IPHONE_DUO fastlane/screenshots_duo 5
    (ONLY=en-US,zh-Hant,... limits it to the locales that have folders).

Uploading is a separate, manual step that needs the owner's go-ahead. Back up first
(fastlane deliver download_screenshots), and afterwards check sets, counts, delivery
state and order with Spaceship: deliver has failed to reorder a set and to delete old
screenshots while reporting success.
"""
from __future__ import annotations

import argparse
import glob
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
ARCHIVE = HERE / "screenshots_marketing_archive"
CAPTURES = HERE / "captures"
OUT = HERE / "screenshots_marketing"

# Store locale -> capture set (and caption language). es-MX reuses the es-ES set.
LOCALES = {
    "en-US": "en",
    "zh-Hant": "zh-Hant",
    "zh-Hans": "zh-Hans",
    "es-ES": "es-ES",
    "es-MX": "es-ES",
}

# Shot order is the order on the store page: hook, then depth. Captions lead with the
# benefit, in about five words, and "\n" fixes the line break.
# 2.87.0 (docs/screenshot-plan-2.87.0.md): sharing moves up to slot 2, the 節氣 gallery
# and term page replace the reference charts ("elements" is now only in the Duo set).
# Dec 2026 revision: ten shots, widget-led (Home Screen, Lock Screen, the range of
# sizes, then all devices with the Watch); 十二辟卦 ("gua") left the set.
SHOTS = ["clock", "share", "widgets", "widget_range", "widget_tinted", "lockscreen",
         "jieqi_gallery", "jieqi_page", "festivals", "bazi"]
# "devices" is not a capture: it is drawn from ipad/clock, iphone/widgets and watch/clock
# (see devices_montage), so every locale needs those three captures.
CAPTIONS = {
    "es-ES": {
        "clock": "La hora china,\nde un vistazo",
        "widgets": "Siempre en tu\npantalla de inicio",
        "bazi": "Descubre tus\nCuatro Pilares",
        "festivals": "No te pierdas\nninguna fiesta",
        "gua": "Sigue el I Ching\nmes a mes",
        "elements": "Entiende los\nCinco Elementos",
        "share": "Comparte el día\nen una tarjeta",
        "jieqi_gallery": "Los 24 términos\nsolares, ilustrados",
        "jieqi_page": "72 pentadas,\ntérmino a término",
        "lockscreen": "La fecha lunar en tu\npantalla bloqueada",
        "widget_range": "Widgets de todos\nlos tamaños",
        "widget_tinted": "También en modos\nTransparente y Tintado",
        "devices": "En iPhone, iPad\ny Apple Watch",
    },
    # The en and zh wording follows the 2.83 store screenshots.
    "en": {
        "clock": "Know the shichen\nat a glance",
        "widgets": "The Chinese hour,\non your Home Screen",
        "festivals": "Festivals, solar terms\nand birthdays",
        "bazi": "Four Pillars\nin seconds",
        "gua": "The twelve\nsovereign hexagrams",
        "elements": "The Five Elements\nin one chart",
        "share": "Share the day\nas a picture card",
        "jieqi_gallery": "24 solar terms,\npainted by season",
        "jieqi_page": "72 pentads,\nterm by term",
        "lockscreen": "Lunar date and shichen\non your Lock Screen",
        "widget_range": "Widgets in every size,\nno need to open the app",
        "widget_tinted": "Looks right in Clear\nand Tinted modes",
        "devices": "On iPhone, iPad\nand Apple Watch",
    },
    "zh-Hant": {
        "clock": "十二時辰",
        "widgets": "時辰節氣",
        "festivals": "節日、節氣、生日",
        "bazi": "四柱八字",
        "gua": "十二辟卦",
        "elements": "五行相生相克",
        # Two-line captions for the 2.87.0 iPhone/iPad sets (as on the 2.83 store page).
        "share": "今日宜忌\n分享成一張圖",
        "jieqi_gallery": "二十四節氣\n一節一幅畫",
        "jieqi_page": "七十二候\n順應四季養生",
        "lockscreen": "鎖定畫面\n抬手便知農曆",
        "widget_range": "小、中、大尺寸\n不必打開 App",
        "widget_tinted": "透明、染色模式\n小工具照樣好看",
        "devices": "iPhone、iPad\nApple Watch 都能用",
    },
    "zh-Hans": {
        "clock": "十二时辰",
        "widgets": "时辰节气",
        "festivals": "节日、节气、生日",
        "bazi": "四柱八字",
        "gua": "十二辟卦",
        "elements": "五行相生相克",
        "share": "今日宜忌\n分享成一张图",
        "jieqi_gallery": "二十四节气\n一节一幅画",
        "jieqi_page": "七十二候\n顺应四季养生",
        "lockscreen": "锁定屏幕\n抬手便知农历",
        "widget_range": "小、中、大尺寸\n不必打开 App",
        "widget_tinted": "透明、染色模式\n小组件照样好看",
        "devices": "iPhone、iPad\nApple Watch 都能用",
    },
}

# iPhone/iPad captions that differ from the Duo ones above: Chinese gets the two-line,
# benefit-led wording of the 2.83 store page (the Duo set keeps its one-line captions).
IPHONE_IPAD_CAPTIONS = {
    "zh-Hant": {
        "clock": "十二時辰\n此刻一目了然",
        "widgets": "時辰節氣\n主畫面一眼可見",
        "festivals": "節日、節氣、生日\n一起倒數",
        "bazi": "四柱八字\n五行一目了然",
        "gua": "十二辟卦\n易經配月令",
    },
    "zh-Hans": {
        "clock": "十二时辰\n此刻一目了然",
        "widgets": "时辰节气\n主屏幕一眼可见",
        "festivals": "节日、节气、生日\n一起倒数",
        "bazi": "四柱八字\n五行一目了然",
        "gua": "十二辟卦\n易经配月令",
    },
}


def caption(source: str, name: str) -> str:
    """The iPhone/iPad caption for a shot."""
    return IPHONE_IPAD_CAPTIONS.get(source, {}).get(name) or CAPTIONS[source][name]

# iPhone Duo (--duo). App Store Connect has a separate slot for it that fastlane deliver
# can't upload, so these go to their own folder, which no deliver lane reads.
# Store locale -> capture set.
DUO_LOCALES = {
    "en-US": "en",
    "zh-Hant": "zh-Hant",
    "zh-Hans": "zh-Hans",
    "es-ES": "es-ES",
    "es-MX": "es-ES",
}
# Same list and order as the iPhone set (SHOTS); a shot without a capture leaves its number free.
DUO_SHOTS = SHOTS
DUO = ("APP_IPHONE_DUO", (1398, 2034), 104)  # outer display, portrait
DUO_OUT = HERE / "screenshots_duo"
# Dec 2026: current watch app (iOS-27-era 時辰 screen with the next-hour countdown).
WATCH_SHOTS = ["clock", "dongzhi", "festivals", "pigua", "fuxi"]

# folder: (display type, pixel size, headline size)
DEVICES = {
    "iphone": ("APP_IPHONE_67", (1320, 2868), 104),
    "ipad": ("APP_IPAD_PRO_3GEN_129", (2064, 2752), 120),
    "watch": ("APP_WATCH_ULTRA", (422, 514), None),
}

BAND = (28, 16, 10)  # warm charcoal, #1C100A
ACCENT = (240, 138, 36)
PAPER_TOP, PAPER_BOTTOM = (246, 241, 230), (226, 215, 192)  # as in creative_assets.py
BAND_RATIO = 0.18

SF = "/System/Library/Fonts/SFNS.ttf"
# SF has no CJK glyphs. PingFang ships as a downloaded font asset; the folder name is a hash.
PINGFANG = "/System/Library/AssetsV2/com_apple_MobileAsset_Font*/*.asset/AssetData/PingFang.ttc"
PINGFANG_SEMIBOLD = {"zh-Hant": 10, "zh-Hans": 11}  # face index: TC, SC


def headline_font(size: int, language: str = "") -> ImageFont.FreeTypeFont:
    if language in PINGFANG_SEMIBOLD:
        paths = glob.glob(PINGFANG)
        if not paths:
            sys.exit("PingFang.ttc not found under /System/Library/AssetsV2")
        return ImageFont.truetype(paths[0], size, index=PINGFANG_SEMIBOLD[language])
    font = ImageFont.truetype(SF, size)
    # Axes in file order: width, optical size, grade, weight.
    font.set_variation_by_axes([100, 96, 400, 900])
    return font


def rounded_mask(size: tuple[int, int], radius: int) -> Image.Image:
    """Anti-aliased rounded-rectangle mask."""
    scale = 4
    big = Image.new("L", (size[0] * scale, size[1] * scale), 0)
    ImageDraw.Draw(big).rounded_rectangle(
        (0, 0, big.width - 1, big.height - 1), radius * scale, fill=255)
    return big.resize(size, Image.LANCZOS)


def vertical_gradient(size, top, bottom) -> Image.Image:
    ramp = Image.linear_gradient("L").resize(size)
    return Image.composite(Image.new("RGB", size, bottom), Image.new("RGB", size, top), ramp)


def draw_band(canvas: Image.Image, caption: str, font_size: int, language: str = "") -> int:
    width, height = canvas.size
    band_h = round(height * BAND_RATIO)
    radius = round(width * 0.045)

    # Extend the rectangle above the canvas so only the bottom corners are rounded.
    mask = rounded_mask((width, band_h + radius), radius).crop((0, radius, width, band_h + radius))
    canvas.paste(Image.new("RGB", (width, band_h), BAND), (0, 0), mask)

    draw = ImageDraw.Draw(canvas)
    lines = caption.split("\n")
    pill_w, pill_h = round(font_size * 0.67), round(font_size * 0.155)
    gap = round(font_size * 0.42)
    while True:
        font = headline_font(font_size, language)
        widest = max(draw.textlength(line, font=font) for line in lines)
        line_h = round(font_size * 1.14)
        block_h = pill_h + gap + line_h * len(lines)
        if widest <= width * 0.9 and block_h <= band_h * 0.86:
            break
        font_size -= 2

    y = (band_h - block_h) // 2
    draw.rounded_rectangle(
        ((width - pill_w) // 2, y, (width + pill_w) // 2, y + pill_h), pill_h // 2, fill=ACCENT)
    y += pill_h + gap
    for line in lines:
        draw.text((width / 2, y + line_h / 2), line, font=font, fill="white", anchor="mm")
        y += line_h
    return band_h


def compose(capture: Image.Image, caption: str, font_size: int, language: str = "") -> Image.Image:
    width, height = capture.size
    canvas = vertical_gradient((width, height), PAPER_TOP, PAPER_BOTTOM)
    band_h = draw_band(canvas, caption, font_size, language)

    margin = round(height * 0.022)
    shot_h = height - band_h - 2 * margin
    shot_w = round(shot_h * width / height)
    shot = capture.resize((shot_w, shot_h), Image.LANCZOS)
    x, y = (width - shot_w) // 2, band_h + margin
    radius = round(shot_w * (0.085 if height / width > 1.8 else 0.035))
    mask = rounded_mask(shot.size, radius)

    shadow = Image.new("L", canvas.size, 0)
    shadow.paste(mask.point(lambda a: a * 90 // 255), (x, y + round(height * 0.004)))
    shadow = shadow.filter(ImageFilter.GaussianBlur(width * 0.016))
    canvas.paste(Image.new("RGB", canvas.size, BAND), (0, 0), shadow)

    canvas.paste(shot, (x, y), mask)
    # A hairline keeps a light screen apart from the paper background.
    ImageDraw.Draw(canvas).rounded_rectangle(
        (x - 1, y - 1, x + shot_w, y + shot_h), radius + 1,
        outline=(188, 176, 154), width=max(2, width // 600))
    return canvas


def build(locale: str, only: set[str] | None = None,
          folders: set[str] | None = None) -> tuple[list[Path], list[str]]:
    source = LOCALES[locale]
    out_dir = OUT / locale
    out_dir.mkdir(parents=True, exist_ok=True)

    written, missing = [], []
    for folder, (display_type, size, font_size) in DEVICES.items():
        if folders is not None and folder not in folders:
            continue
        names = WATCH_SHOTS if folder == "watch" else SHOTS
        if only is None:
            # Files past the end of the list belong to dropped shots: archive, don't delete.
            for old in out_dir.glob(f"*_{display_type}_*.png"):
                if int(old.name.split("_")[0]) >= len(names):
                    (ARCHIVE / locale).mkdir(parents=True, exist_ok=True)
                    old.rename(ARCHIVE / locale / old.name)
        for index, name in enumerate(names):
            if only is not None and name not in only:
                continue
            target = out_dir / f"{index}_{display_type}_{index}.png"
            if name == "devices" and folder != "watch":
                image = devices_montage(source, size, font_size)
                if image is None:
                    missing.append(f"{source}: devices needs ipad/clock, iphone/widgets, watch/clock")
                    continue
                image.save(target, optimize=True)
                written.append(target)
                continue
            path = CAPTURES / source / folder / f"{name}.png"
            if not path.exists():
                missing.append(str(path.relative_to(HERE.parent)))
                continue
            capture = Image.open(path).convert("RGB")
            if capture.size != size:
                sys.exit(f"{path}: {capture.size}, expected {size} for {display_type}")
            if font_size is None:
                image = capture
            else:
                # PingFang for Chinese (SF has no CJK glyphs); draw_band shrinks to fit.
                size_for_caption = round(font_size * 1.2) if source in PINGFANG_SEMIBOLD else font_size
                image = compose(capture, caption(source, name), size_for_caption, source)
            image.save(target, optimize=True)
            written.append(target)
    return written, missing


def device_frame(screen: Image.Image, width: int, bezel: float, radius: float) -> Image.Image:
    """A screen at `width` px inside a black bezel; returns RGBA."""
    shot = screen.resize((width, round(screen.height * width / screen.width)), Image.LANCZOS)
    b = max(4, round(width * bezel))
    w, h = shot.width + 2 * b, shot.height + 2 * b
    frame = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    outer = rounded_mask((w, h), round(w * radius))
    frame.paste(Image.new("RGBA", (w, h), (18, 18, 20, 255)), (0, 0), outer)
    inner_r = max(2, round(w * radius) - b)
    frame.paste(shot, (b, b), rounded_mask(shot.size, inner_r))
    return frame


def paste_with_shadow(canvas: Image.Image, item: Image.Image, xy: tuple[int, int]) -> None:
    alpha = item.split()[3]
    shadow = Image.new("L", canvas.size, 0)
    shadow.paste(alpha.point(lambda a: a * 110 // 255), (xy[0], xy[1] + round(canvas.width * 0.008)))
    shadow = shadow.filter(ImageFilter.GaussianBlur(canvas.width * 0.014))
    canvas.paste(Image.new("RGB", canvas.size, BAND), (0, 0), shadow)
    canvas.paste(item, xy, item)


def devices_montage(source: str, size: tuple[int, int], font_size: int) -> Image.Image | None:
    """iPad (clock), iPhone (Home Screen widgets) and Apple Watch (時辰) under the band."""
    paths = [CAPTURES / source / "ipad" / "clock.png", CAPTURES / source / "iphone" / "widgets.png",
             CAPTURES / source / "watch" / "clock.png"]
    if not all(p.exists() for p in paths):
        return None
    ipad, iphone, watch = (Image.open(p).convert("RGB") for p in paths)
    width, height = size
    canvas = vertical_gradient(size, PAPER_TOP, PAPER_BOTTOM)
    size_for_caption = round(font_size * 1.2) if source in PINGFANG_SEMIBOLD else font_size
    band_h = draw_band(canvas, caption(source, "devices"), size_for_caption, source)
    room = height - band_h
    portrait = height / width > 1.8
    # iPad at the back (left), iPhone in front (right), Watch in front (bottom left).
    pad = device_frame(ipad, round(width * (0.70 if portrait else 0.62)), 0.03, 0.045)
    phone = device_frame(iphone, round(width * (0.40 if portrait else 0.27)), 0.035, 0.16)
    face = device_frame(watch, round(width * (0.26 if portrait else 0.17)), 0.09, 0.30)
    top = band_h + round(room * 0.06)
    paste_with_shadow(canvas, pad, (round(width * 0.05), top))
    paste_with_shadow(canvas, phone, (width - phone.width - round(width * 0.05),
                                      min(height - phone.height - round(room * 0.04), top + round(room * 0.22))))
    paste_with_shadow(canvas, face, (round(width * 0.08), height - face.height - round(room * 0.07)))
    return canvas


def build_duo(locale: str, only: set[str] | None = None) -> tuple[list[Path], list[str]]:
    source = DUO_LOCALES[locale]
    display_type, size, font_size = DUO
    out_dir = DUO_OUT / locale
    out_dir.mkdir(parents=True, exist_ok=True)

    written, missing = [], []
    for index, name in enumerate(DUO_SHOTS):
        if only is not None and name not in only:
            continue
        path = CAPTURES / source / "duo" / f"{name}.png"
        if not path.exists():
            missing.append(str(path.relative_to(HERE.parent)))
            continue
        capture = Image.open(path).convert("RGB")
        if capture.size != size:
            sys.exit(f"{path}: {capture.size}, expected {size} for {display_type}")
        target = out_dir / f"{index}_{display_type}_{index}.png"
        # A one-line CJK caption fills the band at a larger size than two Latin lines.
        size_for_caption = round(font_size * 1.35) if source in PINGFANG_SEMIBOLD else font_size
        compose(capture, CAPTIONS[source][name], size_for_caption, source).save(target, optimize=True)
        written.append(target)
    return written, missing


def verify(paths: list[Path]) -> None:
    sizes = {display_type: size for display_type, size, _ in [*DEVICES.values(), DUO]}
    for path in paths:
        display_type = path.stem.split("_", 1)[1].rsplit("_", 1)[0]
        with Image.open(path) as image:
            if image.size != sizes[display_type] or image.mode != "RGB":
                sys.exit(f"{path}: {image.size} {image.mode}, expected {sizes[display_type]} RGB")
            print(f"{path.relative_to(HERE.parent)}  {image.width}x{image.height}  {image.mode}")


def contact_sheet(paths: list[Path], out: Path, cell_h: int = 600) -> None:
    """One row per display type, for checking captions at thumbnail size."""
    rows: dict[str, list[Image.Image]] = {}
    for path in paths:
        with Image.open(path) as image:
            thumb = image.resize((round(image.width * cell_h / image.height), cell_h), Image.LANCZOS)
        rows.setdefault(path.stem.split("_", 1)[1].rsplit("_", 1)[0], []).append(thumb)
    gap = 16
    sheet_w = max(sum(t.width + gap for t in row) for row in rows.values()) + gap
    sheet = Image.new("RGB", (sheet_w, len(rows) * (cell_h + gap) + gap), (110, 110, 110))
    for r, row in enumerate(rows.values()):
        x = gap
        for thumb in row:
            sheet.paste(thumb, (x, gap + r * (cell_h + gap)))
            x += thumb.width + gap
    sheet.save(out)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("locales", nargs="*", choices=[[], *LOCALES, *DUO_LOCALES], default=[])
    parser.add_argument("--duo", action="store_true", help="build the iPhone Duo sets instead")
    parser.add_argument("--sheet", type=Path, help="write a contact sheet of the first locale")
    parser.add_argument("--only", help="comma-separated shot names to (re)build; others untouched")
    parser.add_argument("--devices", help="comma-separated capture folders (iphone,ipad,watch); others untouched")
    args = parser.parse_args()

    table, builder = (DUO_LOCALES, build_duo) if args.duo else (LOCALES, build)
    locales = args.locales or list(table)
    for locale in locales:
        if locale not in table:
            sys.exit(f"{locale}: not in {'DUO_LOCALES' if args.duo else 'LOCALES'}")
        if args.duo:
            written, missing = builder(locale, set(args.only.split(",")) if args.only else None)
        else:
            written, missing = builder(locale, set(args.only.split(",")) if args.only else None,
                                       set(args.devices.split(",")) if args.devices else None)
        verify(written)
        for path in missing:
            print(f"missing capture: {path}", file=sys.stderr)
        if not written:
            sys.exit(f"{locale}: no captures found under {CAPTURES / table[locale]}")
        if args.sheet and locale == locales[0]:
            contact_sheet(written, args.sheet)
            print(f"contact sheet: {args.sheet}")


if __name__ == "__main__":
    main()
