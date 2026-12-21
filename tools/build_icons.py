"""Build SwicUI's original symbols and inlays: python3 tools/build_icons.py (fonttools, Pillow)."""
from math import cos, sin, pi, tau
from pathlib import Path

from PIL import Image, ImageDraw
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

# Every glyph has the same em box and advance so the compass layers line up.
glyphs, metrics, cmap = {}, {}, {}
pen = TTGlyphPen(None)


def point(x, y):
    return round(500 + x), round(300 + y)


def polar(r, angle):
    return r * cos(angle), r * sin(angle)


def polygon(points, rounding=0, hole=False):
    area = sum(x*v - y*u for (x, y), (u, v) in zip(points, points[1:] + points[:1]))
    if (area > 0) != hole:
        points.reverse()
    for i, (x, y) in enumerate(points):
        def towards(other):
            return point(x + (other[0]-x)*rounding, y + (other[1]-y)*rounding)
        (pen.moveTo if i == 0 else pen.lineTo)(towards(points[i-1]))
        if rounding:
            pen.qCurveTo(point(x, y), towards(points[(i+1) % len(points)]))
    pen.closePath()


def capsule(x, y, radius, half=0, hole=False):
    # Eight circular arcs, with straight tangents for the switch track.
    direction = 1 if hole else -1
    for side in (1, -1):
        base = -direction*pi/2 if side == 1 else direction*pi/2
        def arc(angle, r=radius):
            dx, dy = polar(r, angle)
            return point(x + half*side + dx, y + dy)
        (pen.moveTo if side == 1 else pen.lineTo)(arc(base))
        for i in range(4):
            a = base + direction*i*pi/4
            pen.qCurveTo(arc(a + direction*pi/8, radius/cos(pi/8)), arc(a + direction*pi/4))
    pen.closePath()


def save(code, name):
    glyph = pen.glyph()
    glyph.recalcBounds({})
    glyphs[name] = glyph
    metrics[name] = (1000, getattr(glyph, "xMin", 0))
    if code:
        cmap[ord(code)] = name


save(None, ".notdef")
save(" ", "space")

# A simplified rose retains the gold, bronze, ivory and navy at small sizes.
capsule(0, 0, 403)
capsule(0, 0, 357, hole=True)
for i in range(4):
    angle = pi/4 + i*pi/2
    polygon([polar(298, angle), polar(112, angle-.62), (0, 0), polar(112, angle+.62)])
save("R", "rose")
points = [polar(r, i*pi/4) for i, r in enumerate((445, 132, 492, 132, 445, 132, 445, 132))]
polygon(points)
save("N", "needles")
for i in range(0, 8, 2):
    polygon([(0, 0), points[i-1], points[i]])
save("F", "facets")
capsule(0, 0, 91)
capsule(0, 0, 44, hole=True)
save("H", "hub")

gear = []
for i in range(8):
    for turn, radius in ((-.5,329),(-.29,344),(-.19,461),(.19,461),(.29,344)):
        gear.append(polar(radius, (i+turn)*pi/4))
polygon(gear, .23)
capsule(0, 0, 173, hole=True)
save("G", "gear")

# Substeps of one tooth and of a half turn. Rasterize each orientation at
# the final pixel size instead of rotating an already rasterized bitmap.
def rotate(points, angle):
    return [(x*cos(angle)-y*sin(angle), x*sin(angle)+y*cos(angle)) for x,y in points]


for i, code in enumerate("opqrstu", 1):
    polygon(rotate(gear, -i*pi/32), .23)
    capsule(0, 0, 173, hole=True)
    save(code, "gear%d" % i)

# Mirrored corner inlays: stepped masonry, bevel, leaf and a split quill.
# Use the same outlines for a four-cell alpha atlas. A font's side bearings
# are not a reliable edge anchor across clients. Keep the old glyphs for hosts.
inlays = Image.new("L", (1024, 256))
draw = ImageDraw.Draw(inlays)
for i, shape in enumerate([
    [(0,0),(0,405),(405,405),(405,345),(115,345),(115,290),(60,290),(60,0)],
    [(0,105),(0,405),(300,405),(244,338),(77,338),(77,171)],
    [(0,0),(0,405),(405,405),(195,350),(75,286)],
    [(0,0),(0,405),(405,405),(100,345),(194,211),(60,305)],
]):
    draw.polygon([(i*256 + round(x*255/405), 255-round(y*255/405)) for x,y in shape], fill=255)
    for j,side in enumerate([1,-1]):
        polygon([((x-405)*side,y) for x,y in shape], .025)
        save(str(2+i*2+j), "corner%d%d" % (i,j))


for code, name, x in (("0","off",-184), ("1","on",184)):
    capsule(0, 0, 271, 184)
    capsule(0, 0, 199, 184, hole=True)
    capsule(x, 0, 134)
    save(code, name)

for code, name in (("C","checked"), ("A","attention")):
    capsule(0, 0, 392)
    capsule(0, 0, 316, hole=True)
    if code == "C":
        polygon([(-230,0), (-170,60), (-65,-45), (165,184), (225,123), (-65,-166)], .05)
    else:
        polygon([(-40,216), (40,216), (34,-45), (-34,-45)], .08)
        capsule(0, -157, 47)
    save(code, name)

for i, code in enumerate("DabcdefgVhijklmnU#$%&=JL!"):
    polygon(rotate([(-368,120),(-278,210),(0,-66),(278,210),(368,120),(0,-246)], i*pi/16), .045)
    save(code, "chevron%d" % i)
for i in (-1,1):
    polygon([(-290,-210*i),(-210,-290*i),(290,210*i),(210,290*i)], .04)
save("X", "close")
polygon([(-352,-353),(-295,-158),(137,274),(275,136),(-158,-295)], .035)
polygon([(188,325),(259,396),(397,258),(326,187)], .14)
save("E", "edit")

# Small row affordances: a circled i and a map bearing.
capsule(0, 0, 372)
capsule(0, 0, 311, hole=True)
capsule(0, 164, 52)
polygon([(-49, 54), (49, 54), (49, -210), (-49, -210)], .12)
save("I", "info")
polygon([(-392, 18), (351, 353), (20, -393), (-61, -63)], .05)
save("W", "waypoint")

# A price tag, a latched chest, a shopping cart, a hammer and a confirmation tick.
polygon([(-378, 366), (-28, 366), (388, -50), (41, -397), (-378, 22)], .105)
capsule(-197, 189, 76, hole=True)
save("S", "sell")

polygon([(-411, 54), (-411, 211), (-297, 339), (297, 339), (411, 211), (411, 54)], .13)
polygon([(-411, -20), (-89, -20), (-89, -161), (89, -161), (89, -20),
         (411, -20), (411, -328), (-411, -328)], .08)
save("T", "stash")

polygon([(-462, 394), (-248, 394), (-201, 235), (439, 235), (322, -110),
         (-87, -110), (-66, -165), (316, -165), (316, -242), (-133, -242),
         (-313, 307), (-462, 307)], .06)
capsule(-71, -351, 77)
capsule(245, -351, 77)
save("B", "buy")

# Rotate the hammer as a single outline so the handle joins cleanly at small sizes.
polygon([(105+x+y, 120-x+y) for x, y in [
    (-225, 95), (175, 95), (235, 35), (235, -98), (134, -98),
    (99, -62), (50, -62), (50, -446), (-50, -446), (-50, -62),
    (-109, -62), (-143, -95), (-225, -95),
]], .09)
save("M", "repair")

polygon([(-417, -13), (-327, 77), (-114, -132), (343, 326),
         (431, 236), (-114, -318)], .07)
save("K", "confirm")

# Layer with two theme colors at the same size. A wide, inset tick leaves
# a clear rim around both tips even on a 12 px completion badge.
capsule(0, 0, 468)
save("\ue018", "badgeDisk")
polygon([(-302, 2), (-196, 108), (-78, -10), (182, 250),
         (288, 144), (-78, -222)], .065)
save("\ue019", "badgeCheck")

# Open pages and a split cover. The central gap stays clear at gear size.
for side in (-1,1):
    polygon([(side*x,y) for x,y in [
        (46,246),(147,315),(295,351),(392,344),(392,-192),
        (290,-196),(158,-225),(46,-282),
    ]], .13)
polygon([(-483,241),(-441,259),(-441,-243),(-267,-253),(-128,-292),
         (0,-351),(128,-292),(267,-253),(441,-243),(441,259),(483,241),
         (483,-333),(267,-338),(120,-376),(0,-423),(-120,-376),(-267,-338),
         (-483,-333)], .055)
save("\ue01a", "journal")

fb = FontBuilder(1000, isTTF=True)
fb.setupGlyphOrder(list(glyphs))
fb.setupCharacterMap(cmap)
fb.setupGlyf(glyphs)
fb.setupHorizontalMetrics(metrics)
fb.setupHorizontalHeader(ascent=800, descent=-200)
fb.setupOS2(sTypoAscender=800, sTypoDescender=-200, usWinAscent=800, usWinDescent=200)
fb.setupNameTable({"familyName":"SwicUI Symbols", "styleName":"Regular",
                   "fullName":"SwicUI Symbols", "psName":"SwicUISymbols-Regular"})
fb.setupPost()
fb.setupMaxp()
fb.setupHead(created=3800000000, modified=3800000000)
fb.font.recalcTimestamp = False
media = Path(__file__).resolve().parents[1]/"SwicUI"/"Media"
fb.save(media/"Symbols.ttf")
atlas = Image.new("RGBA", (128, 32), "white")
atlas.putalpha(inlays.resize(atlas.size, Image.Resampling.BOX))
atlas.save(media/"Corners.tga")
