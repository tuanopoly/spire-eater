"""Adds the 8 short story scenes of design/story-beats-v1.md to the game.

    python godot/tools/add_story_beats.py [--preview DIR]

The scenes play after levels 8, 16, 32, 41, 57, 66, 82 and 91. This writes them into
godot/story/scenes.json in level order among the 9 scenes there, and copies each panel's
approved picture from art/story/overhaul/ (picks in its picks.json) into godot/story/panels/
at the size its frame needs on a phone, as art/tools/story_export.py does for the others:
JPEG at quality 92, imported by Godot as lossy WebP at 0.9.

art/tools/story_plan.py writes scenes.json from its own list, which does not have these 8,
and art/tools/story_export.py reads only art/story/panels/. Run this again after either.

--preview DIR draws each page at 390 by 844 with its frames and rough balloons, for placing
the balloons by eye. The game's own page is the one to check before shipping.
"""
import argparse
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
SCENES = ROOT / "godot/story/scenes.json"
ART = ROOT / "art/story/overhaul"
OUT = ROOT / "godot/story/panels"
# The page and the phone, as story.gd and story_export.py measure them
SCREEN = (390, 844)
AREA = (12.0, 64.0, 366.0, 740.0)
PIXELS = 2.2 * 1.08
# No new picture is bigger than the biggest already in the game, 75-1 at 1217 by 684. Two
# panels a page make the frames tall, and the rule above made 3:2 pictures 1454 wide, twice
# the weight of the others. At this size a panel gets about 1.9 pixels a unit on a phone,
# against the 2 the web build draws at most.
LONGEST = 1217

# Two panels a page leave the pictures less room than the 9 scenes' four or five: a wide
# shot on top and the hero's panel under it, bled off both sides, show about 70 percent of
# their pictures' width, and the page ends a little above the tap hint.
TOP = [[0, 0], [1, 0], [1, 0.38], [0, 0.42]]
LOW = [[-0.05, 0.45], [1.05, 0.41], [1.05, 0.90], [-0.05, 0.92]]
TOP_FLIP = [[0, 0], [1, 0], [1, 0.42], [0, 0.38]]
LOW_FLIP = [[-0.05, 0.41], [1.05, 0.45], [1.05, 0.92], [-0.05, 0.90]]

GIRL = "a small village girl with two brown braids, a yellow dress and bare feet"
FARMER = "an old farmer with a grey beard, a straw hat, a patched blue shirt and brown trousers"


def words(kind, at, text, pos, tail=None):
    w = {"kind": kind, "at": at, "text": text, "pos": pos}
    if tail:
        w["tail"] = tail
    return w


# Each panel: id, shot, ratio, cast, frame, style, focus, words, picture. The pictures'
# descriptions are design/story-beats-v1.md's, as the art tools read them.
BEATS = {
    "8": {"panels": [
        ("8-1", "extreme wide: the place", "16:9", ["slime"], TOP, None, [0.45, 0.5],
         [words("box", "tl", "The first village is free.", [0.27, 0.04])],
         "Wide shot of a small village of red-roofed cottages at the foot of a round grey stone tower in soft morning light. Villagers step out of their doors, blinking. On the path, the last blue slime melts into a puddle. Flowers along a wooden fence. Calm sky in the top left for a caption. No hero."),
        ("8-2", "medium: the thanks", "3:2", ["hero"], LOW, "bleed", [0.44, 0.5],
         [words("say", "tr", "Thank you, knight!", [0.80, 0.465], [0.62, 0.62])],
         f"Medium shot: {GIRL} runs up and holds a yellow flower up to HERO, who kneels on one knee to take it, smiling, the sword resting on the ground. Villagers cheer and wave behind them. Soft morning light. Sky in the top right for a speech balloon."),
    ]},
    "16": {"page": "dark", "panels": [
        ("16-1", "insert: the mirror", "3:4", ["hero", "darklord"], [[0, 0], [0.70, 0], [0.66, 0.50], [0, 0.50]], None, [0.5, 0.5],
         [words("box", "tl", "Far away, someone is watching.", [0.84, 0.10])],
         "Insert shot in a dark stone room lit only by red light: a tall oval mirror of black glass in a black spiked frame. In the glass, small and far away, HERO climbs the stair of a round stone tower. A pale slender hand with dark red armoured cuffs rests on the frame at the edge of the picture. Only the hand shows. No face, no body. Dark space in the top left for a caption."),
        ("16-2", "wide from behind: the throne", "16:9", ["darklord", "trollchief"], [[-0.05, 0.53], [1.05, 0.53], [1.05, 0.80], [-0.05, 0.82]], "bleed", [0.5, 0.5],
         [words("say", "tl", "Who is this child?", [0.20, 0.585], [0.52, 0.64])],
         "Wide shot from behind and above, in deep shadow: a slim figure with long white hair and a black spiked crown sits on a black spiked throne, seen only from behind as a dark shape against the red glow of a black mirror. Her face is hidden. Below the throne kneels a huge hunched troll shape with a crown of bone spikes, its face in shadow, only its outline lit red. Dark space in the top left for a balloon."),
        ("16-3", "close insert: the answer", "16:9", ["trollchief"], [[-0.05, 0.85], [1.05, 0.83], [1.05, 1.07], [-0.05, 1.07]], "bleed", [0.45, 0.5],
         [words("say", "br", "Leave the little knight to me.", [0.80, 0.94], [0.55, 0.92])],
         "Extreme close-up, a thin horizontal strip: a huge blue-grey hand with thick claws closes into a fist in red light, the knuckles cracking. Only the hand and wrist, with a bone bracelet. Dark space at the bottom right for a balloon."),
    ]},
    "32": {"panels": [
        ("32-1", "extreme wide: the place", "16:9", ["wolf", "bandit", "troll"], TOP_FLIP, None, [0.55, 0.5],
         [words("box", "tl", "The trolls' land. Even the wolves serve them.", [0.30, 0.045])],
         "Wide shot of farmland in warm golden afternoon light: wheat fields trampled flat, a wooden farm with a broken fence, round grey stone towers on the hills. Grey wolves prowl through the wheat, and outlaws with red bandanas carry stolen sacks toward the towers. On the far tower tops stand huge blue-grey troll shapes. Dust hangs in the sunbeams. Sky in the top left for a caption. No hero."),
        ("32-2", "medium: the stand", "3:2", ["hero", "wolf", "bandit"], LOW_FLIP, "bleed", [0.5, 0.5],
         [words("shout", "tr", "Leave these farms alone!", [0.72, 0.50], [0.42, 0.58])],
         "Medium shot in a trampled wheat field: HERO stands with the sword drawn, facing a grey wolf that bares its teeth. A wiry outlaw with a red bandana peeks out from behind a hay bale, a curved knife in hand. Warm golden light, dust in the air. Sky in the top right for a speech balloon."),
    ]},
    "41": {"panels": [
        ("41-1", "medium: the rescue", "4:3", ["hero"], [[0, 0], [1, 0], [1, 0.42], [0, 0.45]], None, [0.5, 0.5],
         # The tail points right at the farmer behind the bars. At [0.62, 0.12] it pointed
         # down at the hero, who seemed to ask (full audit 2026-10-29, minor 6)
         [words("say", "tl", "You came all this way for us?", [0.21, 0.06], [0.92, 0.12])],
         f"Medium shot inside a troll camp of sharpened wooden stakes: HERO breaks the lock of a wooden cage with the pommel of the sword. Inside, {FARMER} looks out, surprised and hopeful. Warm late afternoon light. Space in the top left for a balloon."),
        ("41-2", "over the shoulder: where they go", "16:9", [], [[-0.05, 0.48], [1.05, 0.45], [1.05, 0.90], [-0.05, 0.92]], "bleed", [0.58, 0.5],
         [words("say", "tl", "They take everyone to the wizard's tower.", [0.27, 0.53], [0.62, 0.62])],
         "Over-the-shoulder shot from behind the old farmer, his straw hat and shoulder large in the near right. His arm points far away to a round stone tower on the horizon wrapped in glowing purple fog, with purple runes around its windows, under a dusk sky. Sky in the top left for a balloon."),
    ]},
    "57": {"panels": [
        ("57-1", "extreme wide: the place", "16:9", ["imp", "spellbook"], TOP, None, [0.5, 0.5],
         [words("box", "tl", "The Archmage is beaten. His spells are not.", [0.30, 0.045])],
         "Wide shot at sunset of a quiet land under a spell: teal runes float in every cottage window, open spellbooks with teeth drift between the round stone towers like birds, and small red-orange imps with bat wings dance on the rooftops. Orange and pink sunset sky. No people. Sky in the top left for a caption."),
        ("57-2", "medium: the joke", "3:2", ["hero", "spellbook"], LOW, "bleed", [0.5, 0.5],
         [words("say", "tl", "I can hear you, book.", [0.22, 0.52], [0.40, 0.62])],
         "Medium shot on a cobbled street at sunset: HERO walks forward with the sword ready, eyes rolled sideways, while behind the hero's head an open brown spellbook with a row of teeth and one yellow eye floats close, about to bite. Comic and a little tense. Sunset light. Space in the top left for a balloon."),
    ]},
    "66": {"page": "dark", "panels": [
        ("66-1", "insert: the cracked mirror", "3:4", ["hero", "darklord"], [[0, 0], [0.70, 0], [0.66, 0.52], [0, 0.52]], None, [0.5, 0.5],
         [words("say", "tl", "Enough.", [0.86, 0.13], [0.62, 0.30])],
         "Insert shot in a dark stone room lit by red light: the tall oval black mirror in its spiked frame, now with a long crack across the glass. In the glass, small and far away, HERO stands on top of a round stone tower at sunset. A pale slender hand with dark red armoured cuffs grips the frame hard. Only the hand shows. Dark space in the top left for a balloon."),
        ("66-2", "low angle: the order", "16:9", ["champion"], [[-0.05, 0.55], [1.05, 0.55], [1.05, 0.95], [-0.05, 0.98]], "bleed", [0.45, 0.5],
         [words("say", "tl", "Champion. End this climb.", [0.20, 0.61], [0.10, 0.50]),
          words("say", "br", "As you command.", [0.80, 0.90], [0.45, 0.72])],
         "Low-angle shot in red shadow: a tall warrior in a bronze crested helmet kneels on one knee before the foot of a black spiked throne, a huge double-bladed axe resting beside him. His face is hidden in the helmet's shadow. Only the throne's foot shows, no one on it. Red light from behind. Dark space in the top left and bottom right for two balloons."),
    ]},
    "82": {"panels": [
        ("82-1", "extreme wide: the place", "16:9", ["bat", "gargoyle", "shadowknight"], TOP_FLIP, None, [0.5, 0.5],
         [words("box", "tl", "The Dark Lord's castle. The last climb.", [0.30, 0.045])],
         "Extreme wide shot at night under a red storm sky: a road of black stone climbs a cliff to the Dark Lord's castle, black spires and red windows. Black bats swarm in the sky, charcoal stone gargoyles crouch on the walls, and knights in black armour wrapped in blue-black smoke guard the gate. No hero. Sky in the top left for a caption."),
        ("82-2", "wide from behind: not alone", "3:2", ["hero"], LOW_FLIP, "bleed", [0.55, 0.5],
         [words("shout", "tr", "We're with you!", [0.74, 0.52], [0.70, 0.72])],
         f"Wide shot from behind HERO at the start of the black stone road, looking up at the castle under the red sky. Far behind the hero, down the hill, a long line of villagers raises torches. At the front of them stand a small village girl with two brown braids and a yellow dress, and an old farmer with a grey beard and a straw hat. Warm torchlight against the red night. Sky in the top right for a balloon."),
    ]},
    "91": {"panels": [
        ("91-1", "extreme wide: what the climb did", "16:9", [], TOP, None, [0.45, 0.5],
         [words("box", "tl", "Behind you, the land is green again.", [0.28, 0.045])],
         "Extreme wide shot looking back from a high black tower toward the far horizon: the red storm still hangs overhead, but far away, where the climb began, the first golden light of dawn falls on green fields, a winding river and red-roofed villages that have come back to life. The dark near land and the green far land are the point. No characters. Sky in the top left for a caption."),
        ("91-2", "close-up: almost there", "3:2", ["hero"], LOW, "bleed", [0.45, 0.5],
         [words("say", "tl", "Nine more towers.", [0.20, 0.52], [0.35, 0.62])],
         "Close-up of HERO's face at night: red storm light on one side of the face and soft golden dawn light on the other, a small tired smile, eyes fixed ahead on a black tower. Dark sky in the top left for a balloon."),
    ]},
}
ORDER = ["intro", "8", "16", "24", "25", "32", "41", "49", "50", "57", "66", "74", "75", "82", "91", "99", "100"]


def scene_json(key):
    beat = BEATS[key]
    panels = []
    for pid, shot, ratio, cast, frame, style, focus, said, picture in beat["panels"]:
        panel = {"id": pid, "shot": shot, "frame": frame, "ratio": ratio, "cast": cast, "picture": picture}
        if style:
            panel["style"] = style
        if focus != [0.5, 0.5]:
            panel["focus"] = focus
        panel["words"] = said
        panels.append(panel)
    out = {"panels": panels}
    if beat.get("page"):
        out = {"page": beat["page"]} | out
    return out


def needed(panel):
    """The picture's width and height that cover its frame on a phone, as story_export.py has it."""
    xs = [min(max(p[0], 0), 1) for p in panel["frame"]]
    ys = [min(max(p[1], 0), 1) for p in panel["frame"]]
    across = (max(xs) - min(xs)) * 366 * PIXELS
    down = (max(ys) - min(ys)) * 800 * PIXELS
    a, b = (int(n) for n in panel["ratio"].split(":"))
    w = max(across, down * a / b)
    h = w * b / a
    shrink = min(1.0, LONGEST / max(w, h))
    return round(w * shrink), round(h * shrink)


def names(panel):
    return [panel["id"] + "-" + h for h in ("boy", "girl")] if "hero" in panel["cast"] else [panel["id"]]


def export(scenes):
    total = 0
    for key in BEATS:
        for panel in scenes[key]["panels"]:
            for name in names(panel):
                source = ART / key / f"{name}.jpg"
                picture = Image.open(source).convert("RGB")
                w, h = needed(panel)
                scale = max(w / picture.width, h / picture.height)
                picture = picture.resize((round(picture.width * scale), round(picture.height * scale)), Image.LANCZOS)
                left = (picture.width - w) // 2
                top = (picture.height - h) // 2
                path = OUT / f"{name}.jpg"
                picture.crop((left, top, left + w, top + h)).save(path, quality=92, optimize=True)
                total += path.stat().st_size
                print(f"{name}.jpg {w}x{h} {path.stat().st_size // 1024} KB")
    # Godot imports a new picture without compression; the others are lossy WebP at 0.9
    for note in OUT.glob("*.jpg.import"):
        text = note.read_text()
        fixed = text.replace("compress/mode=0", "compress/mode=1")
        for old in ("0.7", "0.8"):
            fixed = fixed.replace(f"compress/lossy_quality={old}\n", "compress/lossy_quality=0.9\n")
        if fixed != text:
            note.write_text(fixed)
            print("compressed", note.name)
    print(f"{total / 1e6:.2f} MB for the 25 new pictures")


# ---------- preview ----------

FONTS = {"say": ("bubble-sans.otf", 16, 150), "weak": ("bubble-sans.otf", 15, 140),
         "shout": ("bangers.ttf", 25, 170), "box": ("bubble-sans.otf", 13, 200)}


def fit(kind, text):
    """Roughly the size story.gd's Balloon.fit gives: half its width and height."""
    file, size, widest = FONTS[kind]
    font = ImageFont.truetype(str(ROOT / "godot/fonts" / file), size)
    text = text.upper()
    def lines_at(w):
        lines, line = [], ""
        for word in text.split():
            trial = (line + " " + word).strip()
            if font.getlength(trial) <= w or not line:
                line = trial
            else:
                lines.append(line)
                line = word
        return lines + [line]
    w = min(font.getlength(text) + 2, widest)
    n = len(lines_at(w))
    while n > 1 and w > 40 and len(lines_at(w - 4)) == n:
        w -= 4
    lines = lines_at(w)
    h = len(lines) * (size * 1.15 - 2)
    if kind == "box":
        return (w / 2 + 9, h / 2 + 6), lines, font
    if kind == "shout":
        return (w / 2 * 1.3 + 22, h / 2 * 1.5 + 20), lines, font
    return (w / 2 * 1.2 + 12, h / 2 * 1.3 + 11), lines, font


def preview(scenes, folder):
    folder.mkdir(parents=True, exist_ok=True)
    for key in BEATS:
        scene = scenes[key]
        dark = scene.get("page") == "dark"
        for hero in ("boy", "girl"):
            page = Image.new("RGB", SCREEN, (13, 10, 15) if dark else (247, 242, 230))
            draw = ImageDraw.Draw(page)
            to_screen = lambda p: (AREA[0] + p[0] * AREA[2], AREA[1] + p[1] * AREA[3])
            for panel in scene["panels"]:
                pts = [to_screen(p) for p in panel["frame"]]
                xs = [min(max(x, 0), SCREEN[0]) for x, _ in pts]
                ys = [min(max(y, 0), SCREEN[1]) for _, y in pts]
                box = (min(xs), min(ys), max(xs), max(ys))
                name = panel["id"] + ("-" + hero if "hero" in panel["cast"] else "")
                pic = Image.open(ART / key / f"{name}.jpg").convert("RGB")
                bw, bh = box[2] - box[0], box[3] - box[1]
                scale = max(bw / pic.width, bh / pic.height)
                focus = panel.get("focus", [0.5, 0.5])
                cw, ch = bw / scale, bh / scale
                fx = min(max(focus[0] * pic.width, cw / 2), pic.width - cw / 2)
                fy = min(max(focus[1] * pic.height, ch / 2), pic.height - ch / 2)
                crop = pic.crop((round(fx - cw / 2), round(fy - ch / 2), round(fx + cw / 2), round(fy + ch / 2))).resize((round(bw), round(bh)))
                mask = Image.new("L", SCREEN, 0)
                ImageDraw.Draw(mask).polygon(pts, fill=255)
                layer = Image.new("RGB", SCREEN)
                layer.paste(crop, (round(box[0]), round(box[1])))
                page.paste(layer, (0, 0), mask)
                draw.line(pts + [pts[0]], fill=(250, 245, 235) if dark else (18, 15, 20), width=3)
            for panel in scene["panels"]:
                for said in panel["words"]:
                    (rx, ry), lines, font = fit(said["kind"], said["text"])
                    cx, cy = to_screen(said["pos"])
                    cx = min(max(cx, rx + 4), SCREEN[0] - rx - 4)
                    cy = min(max(cy, ry + 4), SCREEN[1] - ry - 4)
                    if "tail" in said:
                        tx, ty = to_screen(said["tail"])
                        ang = math.atan2(ty - cy, tx - cx)
                        edge = 1 / math.sqrt((math.cos(ang) / rx) ** 2 + (math.sin(ang) / ry) ** 2)
                        reach = min(math.hypot(tx - cx, ty - cy), edge + 34)
                        draw.line([(cx, cy), (cx + math.cos(ang) * reach, cy + math.sin(ang) * reach)], fill=(18, 15, 20), width=7)
                    shape = [cx - rx, cy - ry, cx + rx, cy + ry]
                    if said["kind"] == "box":
                        draw.rectangle(shape, fill=(255, 250, 219), outline=(18, 15, 20), width=2)
                    else:
                        draw.ellipse(shape, fill="white", outline=(18, 15, 20), width=3)
                    lh = font.size * 1.15 - 2
                    for i, line in enumerate(lines):
                        y = cy - len(lines) * lh / 2 + i * lh
                        draw.text((cx - font.getlength(line) / 2, y), line, font=font, fill=(18, 15, 20))
            page.save(folder / f"{key}-{hero}.png")
    print("previews in", folder)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview")
    args = parser.parse_args()
    data = json.loads(SCENES.read_text(encoding="utf-8"))
    scenes = data["scenes"]
    for key in BEATS:
        scenes[key] = scene_json(key)
    data["scenes"] = {k: scenes[k] for k in ORDER if k in scenes} | {k: v for k, v in scenes.items() if k not in ORDER}
    if args.preview:
        preview(data["scenes"], Path(args.preview))
        return
    SCENES.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print("wrote", len(BEATS), "scenes into", SCENES.relative_to(ROOT))
    export(data["scenes"])


if __name__ == "__main__":
    main()
