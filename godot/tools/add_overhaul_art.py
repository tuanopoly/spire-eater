"""Copies the overhaul's outfits, slash colours, crown icon and climb map from art/overhaul/
into the paths main.gd and climb_map.gd load them from, so rerunning it picks up the art's
latest fixes:

    python godot/tools/add_overhaul_art.py
    python godot/tools/add_overhaul_art.py --from <private-repo>

--from reads the art from another checkout, such as the main folder while the artist's fixes
are not committed yet. Then run `godot --headless --path godot --import` and the checks.

What goes where (art/overhaul/outfits/README.md, ui/README.md and map/README.md):

    outfits/<id>/<frame>.png         sprites/outfits/<id>/<frame>.png, 22 frames for each of
                                     forest, night, royal and gold
    outfits/slash/slash-<id>.png     sprites/fx/slash-<id>.png, for gold, green, red and white
    ui/crown.png                     sprites/ui/crown.png, 120 x 120, for the clear card and the
                                     map's crown count
    map/map-1.png to map-4.png       sprites/map/, the four phone screens, bottom to top
    map/haze.png                     sprites/map/haze.png, the mist fixed to the screen
    map/map.json                     sprites/map/map.json, the stones in map pixels
    map/markers/*.png                sprites/map/markers/, the stones, crowns and any boss badges
    map/markers/markers.json         sprites/map/markers.json, each marker's anchor

ui/crown-empty.png is left out, as nothing in the game shows a big empty crown; the map's
small empty crown is in markers/. map.png, the whole map in one picture, is left out too: the game loads the four screens, and
shipping both would add 1.9 MB. A file the art no longer has is removed from the game's
folder, so a renamed marker does not ship twice. New pictures get the import settings the
hero's frames have, so they stay sharp.
"""

import glob
import json
import os
import shutil
import sys

from PIL import Image

GODOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..')) + '/'
OUTFITS = ['forest', 'night', 'royal', 'gold']
SLASHES = ['gold', 'green', 'red', 'white']
FRAMES = ['', '-breathe', '-crouch', '-air', '-land', '-windup', '-lunge', '-follow', '-hurt', '-defeated', '-victory']


## The four story bosses and their levels, for the badge names
BOSS_LEVELS = {'trollchief': 25, 'archmage': 50, 'champion': 75, 'darklord': 100}


def import_file(png):
    """A .import beside a new picture, with the hero frame's settings; Godot fills in its uid"""
    if os.path.exists(png + '.import'):
        return
    template = open(GODOT + 'sprites/chars/hero.png.import').read()
    params = template[template.index('[params]'):]
    open(png + '.import', 'w', newline='\n').write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n' + params)


def copy(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copyfile(src, dst)
    if dst.endswith('.png'):
        import_file(dst)


def sync_folder(dst_dir, wanted):
    """Removes pictures in dst_dir the art no longer has, with their .import files"""
    for old in glob.glob(dst_dir + '*.png'):
        if os.path.basename(old) not in wanted:
            os.remove(old)
            if os.path.exists(old + '.import'):
                os.remove(old + '.import')
            print('removed', os.path.relpath(old, GODOT))


def main():
    root = GODOT + '../'
    if '--from' in sys.argv:
        root = sys.argv[sys.argv.index('--from') + 1].rstrip('/\\') + '/'
    art = root + 'art/overhaul/'
    hero = Image.open(GODOT + 'sprites/chars/hero.png')
    count = 0

    for outfit in OUTFITS:
        names = []
        for who in ['hero', 'heroine']:
            for frame in FRAMES:
                name = who + frame + '.png'
                src = art + 'outfits/%s/%s' % (outfit, name)
                plain = Image.open(GODOT + 'sprites/chars/' + name)
                if Image.open(src).size != plain.size:
                    raise SystemExit('%s is %s, the knight frame is %s' % (src, Image.open(src).size, plain.size))
                copy(src, GODOT + 'sprites/outfits/%s/%s' % (outfit, name))
                names.append(name)
        sync_folder(GODOT + 'sprites/outfits/%s/' % outfit, names)
        count += len(names)

    plain = Image.open(GODOT + 'sprites/fx/slash.png')
    for colour in SLASHES:
        src = art + 'outfits/slash/slash-%s.png' % colour
        if Image.open(src).size != plain.size:
            raise SystemExit('%s is not the size of slash.png' % src)
        copy(src, GODOT + 'sprites/fx/slash-%s.png' % colour)
        count += 1

    copy(art + 'ui/crown.png', GODOT + 'sprites/ui/crown.png')
    count += 1

    screens = []
    for k in range(1, 5):
        name = 'map-%d.png' % k
        copy(art + 'map/' + name, GODOT + 'sprites/map/' + name)
        screens.append(name)
    # The mist climb_map.gd lays over the map, fixed to the screen
    copy(art + 'map/haze.png', GODOT + 'sprites/map/haze.png')
    screens.append('haze.png')
    sync_folder(GODOT + 'sprites/map/', screens)
    data = json.load(open(art + 'map/map.json'))
    if len(data['stones']) != 100:
        raise SystemExit('map.json has %d stones, not 100' % len(data['stones']))
    copy(art + 'map/map.json', GODOT + 'sprites/map/map.json')
    markers = sorted(os.path.basename(p) for p in glob.glob(art + 'map/markers/*.png'))
    for name in markers:
        copy(art + 'map/markers/' + name, GODOT + 'sprites/map/markers/' + name)
    marker_data = json.load(open(art + 'map/markers/markers.json'))
    anchors = marker_data['markers']
    missing = [m for m in anchors if m + '.png' not in markers]
    if missing:
        raise SystemExit('markers.json names pictures that are not there: %s' % missing)
    # Art names the boss badges by boss, the map looks them up by level (badge-25 and so on),
    # so each one is copied under its level's name too, with its anchor
    for boss, level in BOSS_LEVELS.items():
        badge = 'badge-%s' % boss
        if badge + '.png' in markers:
            alias = 'badge-%d' % level
            copy(art + 'map/markers/' + badge + '.png', GODOT + 'sprites/map/markers/' + alias + '.png')
            anchors[alias] = anchors.get(badge, anchors.get('stone-boss'))
            markers.append(alias + '.png')
    sync_folder(GODOT + 'sprites/map/markers/', markers)
    with open(GODOT + 'sprites/map/markers.json', 'w', newline=chr(10)) as out:
        json.dump(marker_data, out, indent=1)
    count += len(screens) + len(markers) + 2

    print('%d files from %s' % (count, os.path.normpath(art)))
    print('markers:', ', '.join(m[:-4] for m in markers))


if __name__ == '__main__':
    main()
