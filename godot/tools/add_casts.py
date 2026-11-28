"""Copies the chapter casts of design/chapter-casts-v1.md into godot/sprites/chars/ and adds
them to chars.json, so main.gd can draw them.

The drawings in art/overhaul/ are already small pixel sprites at one art pixel a pixel,
with a pad of one clear pixel all round, as the 2026-10-02 cast is. They are copied as they
are, under the id main.gd uses. `python art/tools/godot_assets.py chars` writes chars.json
again from scratch and leaves these out, so run this after it:

    python godot/tools/add_casts.py

Each new picture gets the import settings the goblin has, so it stays sharp.
"""

import json
import os
import shutil

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..')) + '/'
ART = ROOT + 'art/overhaul/'
CHARS = ROOT + 'godot/sprites/chars/'

# The game's id and the approved file, chapter by chapter (producer calls of 2026-10-29)
CASTS = {
    'wolf': 'wolf-v2.png', 'bandit': 'bandit-v2.png', 'berserker': 'berserker-v2.png', 'banditlord': 'banditlord-v2.png',
    'imp': 'imp.png', 'spellbook': 'spellbook-v2.png', 'armour': 'armour.png', 'basilisk': 'basilisk-v3.png',
    'bat': 'bat.png', 'gargoyle': 'gargoyle.png', 'shadowknight': 'shadowknight-v3.png', 'wyvern': 'wyvern.png',
}


def main():
    info = json.load(open(CHARS + 'chars.json'))
    template = open(CHARS + 'goblin.png.import').read()
    for name, file in CASTS.items():
        src = Image.open(ART + file).convert('RGBA')
        left, top, right, bottom = src.getchannel('A').getbbox()
        if (left, top) != (1, 1) or (right, bottom) != (src.width - 1, src.height - 1):
            raise SystemExit(f'{file}: expected one clear pixel round the drawing, found {left, top, right, bottom}')
        shutil.copyfile(ART + file, CHARS + name + '.png')
        h = src.height - 2
        info[name] = {'size': [src.width, src.height], 'pad': 1, 'body_h': h, 'src_h': h}
        if not os.path.exists(CHARS + name + '.png.import'):
            # Godot fills in its own uid and file names on the next import
            params = template[template.index('[params]'):]
            open(CHARS + name + '.png.import', 'w', newline='\n').write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n' + params)
        print(f'{name:13} {file:20} {h} art px, share {h / 39:.2f}')
    json.dump(info, open(CHARS + 'chars.json', 'w', newline='\n'), indent=1)


if __name__ == '__main__':
    main()
