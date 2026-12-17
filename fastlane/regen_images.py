#!/usr/bin/env python3
"""Helper for regenerating the 節氣 and 建除 illustrations with the Gemini desktop app.

Gemini itself is driven through computer-use (see the session notes); this script holds the
prompts and does the file work around it. Everything lands in the git-ignored
fastlane/captures/regen/ until `install` is run, which is the only command that touches the
asset catalogs.

  regen_images.py prompt <name>     print the full Gemini prompt for one asset
  regen_images.py list              list all 36 asset names and whether they are staged
  regen_images.py ingest <name>     move the newest ~/Documents/Gemini_Generated_Image_* to staging
  regen_images.py sheet             build contact sheets of staged images (staging/sheet_*.jpg)
  regen_images.py install [names]   downscale staged images into the asset catalogs
"""
import glob
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STAGE = os.path.join(ROOT, "fastlane", "captures", "regen")
JIEQI_DIR = os.path.join(ROOT, "TianganDizhi", "AppWidgetShared", "Jieqi.xcassets")
JIANCHU_DIR = os.path.join(ROOT, "TianganDizhi", "Tabs", "Knowledge", "Jianchu.xcassets")

JIEQI_STYLE = (
    "Create an image, square 1:1 aspect ratio. Style: traditional Chinese sepia ink-wash and fine "
    "pen-line illustration on aged kraft parchment paper, warm brown monochrome palette, soft washes "
    "of diluted ink for clouds and distance, delicate cross-hatching on the animals and plants, "
    "subtle paper grain, calm and quiet mood, no text, no seals, no border. Subject: "
)

JIANCHU_STYLE = (
    "Create an image, portrait 2:3 aspect ratio. Style: a faded, weathered Tang-dynasty Dunhuang "
    "cave-mural icon card printed on dull mustard-ochre paper (olive-gold, not bright yellow) with "
    "heavy film grain and speckled noise over everything, like an old woodblock-print rubbing. "
    "Flat, desaturated, low-contrast colour: dusty sage-green and burnt-orange robes with thin dark "
    "olive-green line work, no gradients or shading except a soft blurred orange radial halo behind "
    "the head. The deity is a serene standing bodhisattva-like figure with a small calm face. Around "
    "the figure are tone-on-tone olive-green wisps of cloud, and the feet rest on a low spiral cloud "
    "of the same olive-green. A narrow, flat blue-green interlocking scroll border runs around the "
    "card edge. At upper right is a rounded-square cartouche with a thin burnt-orange outline "
    "containing the single Chinese character shown below, in plain dark-brown brush strokes. "
    "Muted and matte, no bright or glossy colours, no pink, no sharp digital look, no other text. "
    "Subject: "
)

# name -> (Chinese name, subject)
JIEQI = {
    "lichun": ("立春", "Lichun, Start of Spring. A carp rises toward the surface of thawing water under broken ice floes, a willow branch with swelling buds and a few young leaves and grass at lower left, layered ink-wash clouds above."),
    "yushui": ("雨水", "Yushui, Rain Water. An otter on a wet bank holding a fish it has caught and laid out, two wild geese flying overhead, a young sapling sprouting fresh buds at right, soft rain haze."),
    "jingzhe": ("驚蟄", "Jingzhe, Awakening of Insects. A blossoming peach branch with a small oriole singing on it, a second bird in flight, low rumbling storm clouds in ink wash."),
    "chunfen": ("春分", "Chunfen, Spring Equinox. Swallows returning, one perched on a bare gnarled branch and one in flight, a thunderstorm with forked lightning in the sky behind them."),
    "qingming": ("清明", "Qingming, Clear and Bright. A white blossoming paulownia branch at upper left, a small quail standing in the grass, a faint rainbow arching in a misty sky."),
    "guyu": ("穀雨", "Guyu, Grain Rain. Duckweed and lily pads floating on a pond, a hoopoe with its crest raised standing on a mulberry branch, large mulberry leaves above, light rain."),
    "lixia": ("立夏", "Lixia, Start of Summer. A mole cricket in the grass, an earthworm emerging from the soil, a hanging snake gourd on a leafy vine, tall summer grass."),
    "xiaoman": ("小滿", "Xiaoman, Grain Buds. Ears of wheat swelling in a field, a flowering bitter herb beside them, a thatched farmhouse in the misty distance."),
    "mangzhong": ("芒種", "Mangzhong, Grain in Ear. A praying mantis on a grass blade, a shrike perched on a branch, a small bird in flight, tall rice and grain stalks."),
    "xiazhi": ("夏至", "Xiazhi, Summer Solstice. A young deer whose antlers are shedding, a cicada singing on a tree branch, a pinellia plant with broad leaves in the foreground."),
    "xiaoshu": ("小暑", "Xiaoshu, Minor Heat. A cricket clinging to a wall by tall reeds, a hawk beginning to hunt in the foreground, warm wind bending the reeds."),
    "dashu": ("大暑", "Dashu, Major Heat. Fireflies glowing over decaying grass and a mossy rock, heavy humid air, rain beginning to fall, tall grass at left."),
    "liqiu": ("立秋", "Liqiu, Start of Autumn. A cicada clinging to a tall reed stem with beads of dew, cool wind bending the grass, soft clouds in the distance."),
    "chushu": ("處暑", "Chushu, End of Heat. A hawk standing on a rock above its prey, ripening ears of grain at lower left, a quiet autumn landscape beyond."),
    "bailu": ("白露", "Bailu, White Dew. Three swallows flying away overhead, wild geese with goslings foraging among dew-covered reeds, misty marsh in the background."),
    "qiufen": ("秋分", "Qiufen, Autumn Equinox. A fading storm cloud with a last faint lightning bolt, an insect sealing its burrow with soil at lower right, a receding lake with cracked mud flats, tall reeds."),
    "hanlu": ("寒露", "Hanlu, Cold Dew. A flock of wild geese flying in formation, a clam shell on the shore, golden chrysanthemums in bloom at right, a calm lake."),
    "shuangjiang": ("霜降", "Shuangjiang, Frost Descent. A wolf standing in the brush, red maple leaves falling from a bare branch, a hibernating hedgehog curled in its den at lower right, frost on the grass."),
    "lidong": ("立冬", "Lidong, Start of Winter. A thin sheet of ice forming at the edge of a river, a thatched hut on frozen ground, a pheasant by the water and a large clam shell above, snow dusting."),
    "xiaoxue": ("小雪", "Xiaoxue, Minor Snow. A single bare tree standing in a wintry landscape, snow patches on frozen river flats, heavy grey clouds closing the sky, no animals."),
    "daxue": ("大雪", "Daxue, Major Snow. A tiger walking through a snow-covered bare forest, an iris shoot pushing through the snow at right, deep winter quiet."),
    "dongzhi": ("冬至", "Dongzhi, Winter Solstice. A deer standing by a spring-fed stream flowing through snow, a coiled earthworm in the frozen soil at lower left, bare trees in mist."),
    "xiaohan": ("小寒", "Xiaohan, Minor Cold. Wild geese flying north at upper left, a magpie building a nest in a bare tree, a pheasant calling in the snow at lower left."),
    "dahan": ("大寒", "Dahan, Major Cold. A hen with a clutch at lower left, a hawk soaring above a bare tree, thick ice and snow on a pond, frozen reeds."),
}

# name -> (character, attribute of the deity)
JIANCHU = {
    "jian": ("建", "Jian, Establish. The strongest, boldest card: rich orange and red robes, a long wooden staff held in one hand, the other hand raised with the index finger pointing up, flame-like red and orange cloud scrolls, a darker ornate border."),
    "chu": ("除", "Chu, Remove. A stern deity holding a sword upright in one hand, the other hand raised with the index finger pointing, green robes with orange lining, a darker ornate border."),
    "man": ("滿", "Man, Full. A deity holding a footed golden cup overflowing with treasures in one hand, the other hand open at the side, long ribbons flowing, generous and joyful."),
    "ping": ("平", "Ping, Balanced. A deity holding a small offering in the palm of one hand, the other hand open and level, a calm even posture, teal sash."),
    "ding": ("定", "Ding, Settled. A deity with one palm raised in a stilling gesture, the other hand open at the side, still and grounded posture, teal skirt."),
    "zhi": ("執", "Zhi, Hold. A deity gripping a long wooden staff in one hand and holding a cord in the other, firm upright posture."),
    "po": ("破", "Po, Break. A fierce deity with a frowning stern face holding a curved sabre in one hand, the other hand open, red-orange robes, dynamic windblown sleeves."),
    "wei": ("危", "Wei, Danger. A watchful deity holding a tall staff topped with a ring, the other hand open, cautious alert expression."),
    "cheng": ("成", "Cheng, Accomplish. A deity holding a monk's staff in one hand and the other hand open palm forward, warm orange robes, a content expression."),
    "shou": ("收", "Shou, Receive. A gentle deity holding a small orange lotus flower in one hand, the other hand open and gathering, soft pale green robes, serene."),
    "kai": ("開", "Kai, Open. A deity holding a small orange lotus flower in the raised left hand, the right hand open and extended outward, green and orange robes."),
    "bi": ("閉", "Bi, Close. A deity holding a small orange lotus bud in one hand, the other hand in a closed mudra near the chest, inward and quiet, green robes."),
}


def assets():
    for name, (zh, subject) in JIEQI.items():
        yield name, "jieqi", JIEQI_STYLE + subject, os.path.join(JIEQI_DIR, f"{name}.imageset", f"{name}.jpg")
    for name, (glyph, subject) in JIANCHU.items():
        prompt = JIANCHU_STYLE + f"The cartouche character is {glyph}. " + subject
        yield name, "jianchu", prompt, os.path.join(JIANCHU_DIR, f"{name}.imageset", f"{name}.jpg")


def info(name):
    for n, kind, prompt, dest in assets():
        if n == name:
            return kind, prompt, dest
    sys.exit(f"unknown asset: {name}")


def staged_path(name):
    return os.path.join(STAGE, f"{name}.jpeg")


def cmd_list():
    for n, kind, _, _ in assets():
        print(f"{kind:8} {n:12} {'staged' if os.path.exists(staged_path(n)) else '-'}")


def cmd_ingest(name):
    info(name)
    os.makedirs(STAGE, exist_ok=True)
    files = sorted(glob.glob(os.path.expanduser("~/Documents/Gemini_Generated_Image_*")), key=os.path.getmtime)
    if not files:
        sys.exit("no Gemini_Generated_Image_* in ~/Documents")
    shutil.move(files[-1], staged_path(name))
    print("staged", staged_path(name))


def cmd_sheet():
    from PIL import Image, ImageDraw
    for kind, cols, cw, ch in (("jieqi", 6, 330, 330), ("jianchu", 6, 330, 495)):
        items = [(n, staged_path(n)) for n, k, _, _ in assets() if k == kind and os.path.exists(staged_path(n))]
        if not items:
            continue
        rows = (len(items) + cols - 1) // cols
        im = Image.new("RGB", (cols * cw, rows * (ch + 16)), "white")
        d = ImageDraw.Draw(im)
        for i, (n, p) in enumerate(items):
            t = Image.open(p).convert("RGB")
            t.thumbnail((cw, ch))
            x, y = (i % cols) * cw, (i // cols) * (ch + 16)
            im.paste(t, (x, y + 16))
            d.text((x + 4, y + 2), n, fill="black")
        out = os.path.join(STAGE, f"sheet_{kind}.jpg")
        im.save(out, quality=85)
        print(out)


def cmd_install(names):
    from PIL import Image
    targets = names or [n for n, _, _, _ in assets() if os.path.exists(staged_path(n))]
    for n in targets:
        kind, _, dest = info(n)
        # Respect the filename the imageset already references (some Jieqi sets use .jpeg).
        cj = os.path.join(os.path.dirname(dest), "Contents.json")
        if os.path.exists(cj):
            import json
            fn = json.load(open(cj))["images"][0].get("filename")
            if fn:
                dest = os.path.join(os.path.dirname(dest), fn)
        size = (1024, 1024) if kind == "jieqi" else (1024, 1536)
        im = Image.open(staged_path(n)).convert("RGB").resize(size, Image.LANCZOS)
        if kind == "jieqi":
            im.save(dest, quality=88, optimize=True)
        else:
            # 建除 ships as JPEG q85: the PNGs were 29 MB compiled, the JPEGs ~10 MB
            # (docs/downloadable-assets.md). The art has no alpha, so nothing is lost.
            im.save(dest, "JPEG", quality=85, optimize=True)
        print("installed", dest)


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["prompt"]:
        print(info(a[1])[1])
    elif a[:1] == ["list"]:
        cmd_list()
    elif a[:1] == ["ingest"]:
        cmd_ingest(a[1])
    elif a[:1] == ["sheet"]:
        cmd_sheet()
    elif a[:1] == ["install"]:
        cmd_install(a[1:])
    else:
        print(__doc__)
