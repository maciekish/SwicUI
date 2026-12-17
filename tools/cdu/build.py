"""Generate the two game-sized cuts. Requires fonttools and freetype-py."""
from pathlib import Path
import freetype
from fontTools.ttLib import TTFont
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib.tables._g_l_y_f import GlyphCoordinates

HERE = Path(__file__).resolve().parent
for style in ("Large", "Small"):
    path = HERE / (style + ".ttf")
    font = TTFont(path, recalcTimestamp=False)
    face = freetype.Face(str(path))
    cmap = font.getBestCmap()
    # The small cut uses the same 24-column cell as Large in the simulator.
    # Normalize its em box instead, so the client can scale both by cap height.
    scale = 1 if style == "Large" else 5/3
    advance = 1140
    for index, name in enumerate(font.getGlyphOrder()):
        glyph = font["glyf"][name]
        left = 0
        if glyph.numberOfContours:
            face.load_glyph(index, freetype.FT_LOAD_NO_SCALE | freetype.FT_LOAD_NO_HINTING)
            outline = face.glyph.outline
            freetype.FT_Outline_Embolden(freetype.byref(outline._FT_Outline), round(55/scale))
            glyph.coordinates = GlyphCoordinates([
                (round(x * scale * .94 + 69), round(y * scale * 1.02))
                for x,y in outline.points])
            glyph.recalcBounds(font["glyf"])
            left = glyph.xMin
        font["hmtx"][name] = (advance, left)
    # Compose the missing checklist punctuation from the existing screen shapes.
    for char, name, parts in [
        (":", "colon", [(".",.84,92,205), (".",.84,92,885)]),
        ("%", "percent", [("/",1,0,0), ("0",.39,0,901), ("0",.39,684,0)]),
    ]:
        pen = TTGlyphPen(None)
        for base, factor, x, y in parts:
            shape = font["glyf"][cmap[ord(base)]]
            shape.draw(TransformPen(pen, (factor,0,0,factor,x,y)), font["glyf"])
        glyph = pen.glyph()
        glyph.recalcBounds(font["glyf"])
        font["glyf"][name] = glyph
        font["hmtx"][name] = (advance, glyph.xMin)
        for table in font["cmap"].tables:
            if table.isUnicode():
                table.cmap[ord(char)] = name
    # Uppercase presentation only. Never alter user-entered text or links.
    for table in font["cmap"].tables:
        if table.isUnicode():
            for ch in range(65,91):
                table.cmap[ch+32] = cmap[ch]
    for i in (1, 3, 4, 6):
        font["name"].setName("SwicCDU"+style, i, 3, 1, 1033)
    font["hhea"].ascent, font["hhea"].descent = 1720,-280
    font["OS/2"].usWinAscent, font["OS/2"].usWinDescent = 1720,280
    font["OS/2"].sTypoAscender, font["OS/2"].sTypoDescender = 1720,-280
    font.save(HERE.parent.parent / "SwicUI" / "Media" / ("BoeingCDU-"+style+".ttf"))
