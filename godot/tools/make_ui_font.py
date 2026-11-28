"""Writes fonts/jersey-10-spire-ui.ttf, the interface's copy of Jersey 10 Spire.

    python -B godot/tools/make_ui_font.py

Godot's font sizes are whole numbers, and Jersey 10 draws on 75 units a pixel and 1400 an em,
so the kit's sizes (art/overhaul/ui/README.md) are 56, 37.33, 28 and 18.67. A size of 37 gives
1.98 points a font pixel, and its strokes come out uneven on a phone. This copy changes one
number, the em, from 1400 to 1500. Then a font pixel is size / 20 points, and sizes 60, 40, 30
and 20 draw exactly what the kit's sizes draw: 3, 2, 1.5 and 1 points a font pixel. Outlines,
metrics and kerning stay as they were. The numbers in the world keep jersey-10-spire.ttf.
Jersey 10 has no Reserved Font Name, so the Open Font License allows a changed copy.

It also moves the empty font pixel after each glyph out of the glyph's width and into kerning, so
the pixel stands only between two glyphs and not at the end of a line. With the pixel at the end,
centred words sat half a font pixel left of their box, up to 2.1 points. A left margin in UiKit
cannot cancel that, because Godot's Label ignores its stylebox when it centres. A wrapped line
ends on a letter with its space cut off, so the space takes the pixel instead of the letter.
"""
import copy
import os

from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
from fontTools.ttLib import TTFont

# One font pixel in the outlines' units
PIXEL = 75
FONTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'fonts')

font = TTFont(os.path.join(FONTS, 'jersey-10-spire.ttf'))
assert font['head'].unitsPerEm == 1400
font['head'].unitsPerEm = 1500
for record in font['name'].names:
    text = record.toUnicode()
    if 'Spire' in text:
        record.string = text.replace('Jersey 10 Spire', 'Jersey 10 Spire UI').replace('Jersey10Spire', 'Jersey10SpireUI').replace('Jersey10-Spire', 'Jersey10SpireUI')

glyphs = font['glyf']
widths = font['hmtx']
marks = {name for name, kind in font['GDEF'].table.GlyphClassDef.classDefs.items() if kind == 3}
gaps = {}
inked = []
for name in font.getGlyphOrder():
    width, bearing = widths[name]
    if name in marks or width == 0:
        continue
    if glyphs[name].numberOfContours == 0:
        if name != '.notdef':
            widths[name] = (width + PIXEL, bearing)
        continue
    inked.append(name)
    gap = width - glyphs[name].xMax
    if gap >= PIXEL:
        gaps.setdefault(gap, []).append(name)
        widths[name] = (width - gap, bearing)
lines = ['lookup end_gap {', '  lookupflag IgnoreMarks;']
for gap, names in sorted(gaps.items()):
    lines.append('  pos [%s] [%s] %d;' % (' '.join(names), ' '.join(inked), gap))
lines.append('} end_gap;')
lines += ['feature kern {', '  lookup end_gap;', '} kern;']
fea = chr(10).join(lines)
# feaLib replaces the whole table, so build on a copy and move the one lookup over
built = copy.deepcopy(font)
addOpenTypeFeaturesFromString(built, fea, tables=['GPOS'])
gpos = font['GPOS'].table
source = built['GPOS'].table
index = len(gpos.LookupList.Lookup)
gpos.LookupList.Lookup.append(source.LookupList.Lookup[0])
gpos.LookupList.LookupCount = index + 1
record = source.FeatureList.FeatureRecord[0]
record.Feature.LookupListIndex = [index]
record.Feature.LookupCount = 1
gpos.FeatureList.FeatureRecord.insert(0, record)
gpos.FeatureList.FeatureCount += 1
for script in gpos.ScriptList.ScriptRecord:
    for system in [script.Script.DefaultLangSys] + [r.LangSys for r in script.Script.LangSysRecord]:
        if system is not None:
            system.FeatureIndex = [0] + [i + 1 for i in system.FeatureIndex]
            system.FeatureCount += 1
font['name'].setName(font['name'].getDebugName(5) + '; em 1500, end gap in kerning', 5, 3, 1, 0x409)
font.save(os.path.join(FONTS, 'jersey-10-spire-ui.ttf'))
