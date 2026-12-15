"""Build AccountBook's original 64 px character sprites. No image inputs or dependencies.

Run python tools/hero_art.py from the checkout. Pass --check to verify the TGA.
The private swatches, coordinates and rasterizer below are the source artwork.
"""
import argparse
from pathlib import Path
import struct


STYLES = ("traveler", "warrior", "paladin", "hunter", "rogue", "priest",
          "shaman", "mage", "warlock", "druid", "shadow", "fire")
RACES = ("human", "dwarf", "nightelf", "gnome", "orc", "undead", "tauren",
         "troll", "bloodelf", "draenei")
# Four-step ramps progress from ambient shadow through the local hue to the sunlit edge.
CLOTH = (
    "12243a 18465a 268284 69d9b8", "461b36 922035 d13b3c ff8656",
    "2c2860 454695 586fdb 8caeff", "0b3436 126049 359855 8cdb6b",
    "201831 393357 57567b 918fc2", "545482 868fc7 cdd7f3 fffdfa",
    "133e64 146993 30b1bf 8dfff9", "271e64 3d39a7 526bea 7fd3ff",
    "351344 611f76 9638ab ef75d6", "283f28 437132 8eb037 b8ed5e",
    "231442 4c2788 9259e9 d38fff", "6f152e b52633 f45927 ffa42c",
)
GEMS = (
    "174452 129788 54ead4", "892135 fe442e ffc347", "813140 ff7650 fff584",
    "266a40 70dd42 cfff7c", "166244 59e68a e0ff93", "8d4483 f08bd6 fff6ff",
    "2173ab 39dafa b1fffa", "007ac9 43dafe ebfdff", "42853d 8ff82d ebff7d",
    "0e6460 2fd69e 9bfff9", "682290 ca52ff ffc4ff", "b7410c ff9c15 fff36b",
)
SKINS = (
    "763649 bb6456 eb996d ffcb8c", "6f343e b6574c e6875b ffc17b",
    "563872 925895 be87d5 e6b4f4", "913c59 d86969 f4a380 ffd29e",
    "22533c 458346 80b956 c5e471", "384354 64717d 93a6a0 cbe2bb",
    "42263a 713b37 af6540 e29751", "214362 277786 39b9b1 97edcb",
    "8e454f d37662 f2ab7c ffd997", "423566 6c60b0 9995ed d9cdff",
)
HAIR = (
    "3d2133 803940 b65b3b f7924c", "692837 b64221 f67421 ffd36b",
    "132645 176069 288e82 5ccfa5", "70284a c93873 ff7296 ffc1a5",
    "1f1529 392641 674553 af6958", "344052 6e6d88 b1a9b5 fcf0cd",
    "271929 4d2932 7d4233 c47740", "5c1637 bf2944 ed5938 ffbd4b",
    "904037 c17632 ffb342 fff1a1", "273064 514596 766fcb b7b3ff",
)
GOLD = "62303a bc6838 f0ad41 ffee9b"
STEEL = "29334e 475b78 849fc1 e2f5ff"
WOOD = "48273a 834632 c57533 ffd971"
BONE = "524257 927477 dbb68e fff6ca"
DARK = "100f22"
WHITE = "fffddd"


class Sprite:
    def __init__(self):
        self.pixels = [[None]*64 for _ in range(64)]

    def dot(self, color, x, y):
        if 0 <= x < 64 and 0 <= y < 64:
            self.pixels[y][x] = color

    def line(self, color, *coords):
        for (x, y), (xx, yy) in zip(coords, coords[1:]):
            n = max(abs(xx-x), abs(yy-y), 1)
            for i in range(n+1):
                self.dot(color, round(x+(xx-x)*i/n), round(y+(yy-y)*i/n))

    def fill(self, color, *pts):
        # Even/odd scan conversion, with integer pixel centers on the outlines.
        for y in range(min(p[1] for p in pts), max(p[1] for p in pts)):
            cuts = []
            for (x,y0),(u,y1) in zip(pts, pts[1:]+pts[:1]):
                if min(y0,y1)<=y<max(y0,y1):
                    cuts.append(round(x+(u-x)*(y-y0)/(y1-y0)))
            cuts.sort()
            for left, right in zip(cuts[::2], cuts[1::2]):
                for x in range(left,right+1):
                    self.dot(color,x,y)
        self.line(color,*pts,pts[0])

    def pair(self, color, *pts):
        self.fill(color,*pts)
        self.fill(color,*[(63-x,y) for x,y in pts])

    def edge(self, color, *pts):
        self.line(color,*pts)
        self.line(color,*[(63-x,y) for x,y in pts])

    def chip(self, color, x, y, size):
        self.fill(color,(x-size,y),(x,y-size),(x+size,y),(x,y+size))

    def star(self, color, x, y, size):
        self.line(color,(x-size,y),(x+size,y))
        self.line(color,(x,y-size),(x,y+size))
        self.chip(WHITE,x,y,1 if size>2 else 0)

    def border(self):
        blank = [row[:] for row in self.pixels]
        for y in range(1,63):
            for x in range(1,63):
                if not blank[y][x] and (blank[y][x+1] or blank[y][x-1] or
                                       blank[y-1][x] or blank[y+1][x]):
                    self.dot(DARK,x,y)


def portrait(job, race, female):
    img = Sprite()
    p, m, e, l = img.fill, img.pair, img.edge, img.line
    k = STYLES.index(job)
    i = RACES.index(race)
    a,b,c,d = CLOTH[k].split()
    g,h,j = GEMS[k].split()
    s,t,u,v = SKINS[i].split()
    f,r,q,w = HAIR[i].split()
    trim = STEEL if job in ("rogue","shadow","shaman","warrior") else WOOD if job in ("druid","hunter") else GOLD
    A,B,C,D = trim.split()
    elf = race in ("nightelf","bloodelf","troll")
    priest = job in ("priest","shadow")
    wizard = job in ("mage","fire")
    hood = job in ("warlock","hunter","rogue","traveler")
    # A broken sun wheel behind the two priest mantles.
    if priest:
        for x in range(6,58):
            for y in range(3,44):
                n = (x-31.5)**2+(y-29)**2
                if 555<n<672:
                    img.dot((g if job=="shadow" else C) if n<612 else (h if job=="shadow" else D),x,y)
        for x,y in ((9,17),(18,8),(45,8),(54,17)):
            img.chip(A,x,y,3)
            img.chip(j,x,y,2)
            img.dot(WHITE,x,y)
    # Cloak and cloth folds behind the cheek pieces.
    m(DARK,(14,51),(17,23),(31,15),(33,59),(18,60))
    m(a,(16,53),(20,34),(31,38),(33,59),(20,60))
    m(b,(16,49),(18,40),(29,50),(28,59))
    e(c,(17,49),(25,56))
    m(A,(12,58),(17,50),(30,54),(32,60),(21,60))
    m(C,(15,57),(19,52),(31,57),(32,60),(24,59))
    m(a,(16,56),(19,53),(29,56),(27,59))
    # Raised pauldrons with layered plates and faceted studs.
    m(DARK,(3,53),(6,45),(13,40),(22,39),(28,46),(26,54),(18,59),(9,58))
    m(A,(4,52),(7,45),(14,41),(21,40),(27,46),(24,53),(15,57),(9,57))
    m(C,(5,52),(8,46),(15,42),(21,41),(26,47),(22,53),(14,56),(9,55))
    m(a,(6,51),(9,46),(16,42),(21,43),(25,47),(20,52),(14,55))
    m(b,(7,50),(10,46),(17,43),(22,45),(17,50),(14,53))
    m(c,(9,48),(12,45),(18,43),(19,45),(14,48))
    e(d,(10,47),(13,45),(17,44))
    e(D,(6,49),(8,45),(14,42))
    e(B,(6,53),(13,56),(17,55))
    if job in ("warrior","shaman","warlock","paladin"):
        m(DARK,(6,46),(4,35),(15,42))
        m(C,(7,44),(5,37),(13,42))
        m(D,(7,42),(6,38),(10,41))
        m(DARK,(11,42),(12,34),(18,40))
        m(B,(12,41),(13,36),(17,40))
        e(D,(13,37),(14,39))
    if job in ("druid","hunter"):
        for x,y in ((4,41),(7,37),(12,35)):
            m(a,(x,y),(x+5,y+1),(x+9,y+8),(x+3,y+6))
            m(c,(x+1,y+1),(x+5,y+2),(x+8,y+7))
            e(d,(x+2,y+1),(x+6,y+4))
    for x in (12,51):
        img.chip(DARK,x,50,3)
        img.chip(C,x,50,2)
        img.chip(h,x,50,1)
        img.dot(WHITE,x,49)
    # Large collar and gemstone clasp.
    m(DARK,(18,38),(32,46),(32,60),(21,53))
    m(C,(18,40),(32,47),(32,58),(22,52))
    e(D,(21,46),(23,51),(29,55))
    m(a,(20,40),(32,43),(32,54),(24,50))
    m(c,(23,44),(32,48),(32,52))
    for x in (31,32):
        img.chip(DARK,x,55,6)
        img.chip(C,x,55,5)
        img.chip(g,x,55,4)
        img.chip(h,x,54,3)
        img.chip(j,x-1,53,1)
    img.dot(WHITE,30,52)

    # Hair silhouette and side braids.
    m(f,(16,37),(16,22),(23,15),(32,13),(32,41),(19,48))
    if hood or priest or wizard:
        m(DARK,(12,40),(14,23),(22,13),(33,11),(32,34),(19,46))
        m(a,(13,39),(16,22),(23,14),(32,13),(31,34),(19,44))
        m(b,(14,39),(16,27),(20,24),(19,38))
        e(c,(15,36),(16,31),(19,26))
    if female:
        for x,y in ((17,32),(18,37),(18,42),(19,47)):
            m(f,(x-2,y),(x+1,y-3),(x+4,y),(x+2,y+5),(x-1,y+3))
            m(r,(x-1,y),(x+1,y-2),(x+3,y),(x+2,y+3))
            e(q,(x,y),(x+1,y-1),(x+2,y))
        e(D,(18,48),(21,49))
    # Ears, rings and horns distinguish races at small sizes.
    if elf or race in ("gnome","orc","undead","draenei"):
        x,y=(3,16) if elf else (9,25) if race=="orc" else (10,27)
        m(DARK,(21,27),(x,y),(x+4,y+9),(17,37),(21,36))
        m(t,(20,28),(x+2,y+2),(x+5,y+8),(17,35),(21,35))
        e(v,(x+2,y+2),(17,28),(20,28))
        m(s,(18,30),(x+5,y+5),(17,34))
        e(C,(15,33),(15,37),(17,37),(17,35))
        e(D,(15,35),(15,36))
    if race in ("tauren","draenei"):
        m(DARK,(19,29),(9,29),(5,24),(3,13),(12,21),(18,20))
        m("947063",(18,27),(10,27),(6,23),(5,16),(11,22),(18,21))
        m("ffe7b2",(9,24),(5,16),(11,22),(16,22),(15,24))
        m(f,(19,30),(9,30),(14,36),(19,35))
        e(t,(12,31),(17,33))
    # Shadow rim, facial planes and cheekbones.
    jaw=23 if female else 21
    m(DARK,(18,26),(22,19),(32,16),(32,48),(jaw,42),(18,35))
    m(s,(19,27),(23,21),(32,17),(32,46),(jaw+1,41),(20,35))
    m(t,(20,27),(25,22),(32,19),(32,44),(jaw+2,40),(21,35))
    m(u,(21,28),(24,24),(32,23),(32,41),(27,41),(23,36))
    p(v,(22,27),(27,25),(29,30),(25,36),(22,34))
    p(t,(32,31),(41,29),(39,35),(33,39))
    if race=="tauren":
        m(f,(18,29),(21,22),(32,20),(32,37),(23,38))
        m(r,(20,27),(26,23),(32,25),(32,36),(22,34))
    # Expressive brows and class-lit eyes.
    eye = j if job in ("shadow","mage","warlock","shaman","fire") else "c2ffe8" if elf else WHITE
    m(DARK,(21,28),(29,30),(29,34),(25,35),(22,33))
    m(eye,(22,30),(28,31),(28,33),(25,34),(23,33))
    m(g,(25,31),(27,31),(27,33),(25,33))
    img.dot(WHITE,25,31);img.dot(WHITE,36,31)
    e(f,(22,27),(26,28),(29,29))
    e(q,(22,26),(26,27))
    if female:
        e(DARK,(21,29),(20,28))
        e("cc6170",(24,36),(26,36))
    m(t,(30,32),(28,37),(32,38))
    l(v,(31,32),(29,36),(31,36))
    l(s,(29,37),(33,37))
    l(s,(27,40),(36,40))
    l(WHITE if not female else "9f3f59",(29,40),(34,40))
    if race=="undead":
        m(s,(22,35),(26,36),(25,39))
        p(DARK,(30,34),(28,37),(32,37))
        l(DARK,(26,40),(36,40))
        for x in range(28,37,2): l("efe6c3",(x,39),(x,41))
    if race in ("orc","troll"):
        apex=31 if race=="troll" else 36
        m(DARK,(26,42),(20,apex),(25,apex+3),(28,40))
        m("ffe4a4",(26,41),(22,apex+3),(26,apex+6))
        e(WHITE,(23,apex+4),(24,apex+6))
    if race=="tauren":
        m(s,(23,41),(24,36),(32,34),(32,45),(26,45))
        m("e19a70",(24,41),(25,37),(32,35),(32,44),(27,44))
        m(DARK,(26,39),(28,38),(29,40),(27,40))
        e(C,(29,41),(29,44),(31,45),(32,45))
    if race=="gnome":
        for x in (25,38):
            img.chip(DARK,x,31,6)
            img.chip(C,x,31,5)
            img.chip(g,x,31,4)
            img.chip(h,x,31,3)
            l(WHITE,(x-2,31),(x,29))
    if not female and race in ("human","dwarf","gnome","bloodelf"):
        length=52 if race in ("dwarf","gnome") else 46
        m(f,(19,33),(23,36),(28,42),(32,41),(32,length),(26,length-2),(20,42))
        m(r,(21,36),(24,39),(27,42),(31,44),(30,length-1),(23,43))
        m(q,(24,41),(27,43),(27,length-3))
        m(f,(30,37),(32,39),(24,42))
        e(q,(26,39),(30,38))
        if race=="dwarf": e(C,(28,48),(31,49),(32,49))
    if job=="rogue":
        m(DARK,(18,34),(32,36),(32,48),(22,43))
        m(b,(20,35),(32,37),(32,46),(23,42))
        e(c,(21,36),(26,38),(32,38))
        e(a,(24,40),(31,43))
        e(h,(29,40),(31,42))

    # Headgear. Each profession has a distinct outline before color is applied.
    if wizard:
        p(DARK,(9,20),(18,15),(23,9),(39,3),(50,5),(42,10),(46,18),(56,22),(54,27),(38,24),(29,25),(11,28),(6,25))
        p(a,(10,20),(20,16),(24,10),(39,4),(48,5),(40,9),(45,19),(54,22),(54,25),(35,22),(12,27),(7,25))
        p(b,(18,19),(24,11),(36,6),(45,5),(37,8),(38,14),(43,18))
        p(c,(24,15),(26,11),(38,5),(34,12))
        l(d,(26,12),(30,9),(37,6))
        p(C,(18,16),(28,14),(43,14),(45,18),(28,17),(16,20))
        p(c,(8,24),(18,19),(28,17),(45,18),(53,22),(34,20),(22,22))
        l(d,(8,24),(18,19),(28,17))
        l(D,(20,16),(29,14),(41,14))
        img.star(j,43,9,3)
        y=16
    elif job in ("warrior","paladin"):
        if job=="warrior":
            p(DARK,(25,14),(25,6),(31,2),(40,3),(48,9),(51,16),(41,12),(36,13))
            p(b,(26,13),(26,7),(32,3),(39,4),(46,9),(49,14),(40,10))
            p(c,(27,10),(27,7),(33,4),(39,5),(44,8),(37,7))
            l(d,(27,8),(31,5),(37,4))
        else:
            for x,y in ((10,13),(13,8),(19,5)):
                m(A,(x,y),(x+8,y+5),(25,17),(22,23),(x+3,y+9))
                m("f1efff",(x+1,y+2),(x+6,y+5),(24,18),(20,20))
                e(D,(x+1,y+2),(x+3,y+7),(22,21))
        m(DARK,(15,32),(16,18),(23,12),(32,9),(32,26),(24,24),(20,28),(20,36))
        m(B,(16,31),(17,19),(23,13),(32,10),(32,25),(23,23),(18,29),(19,33))
        m(C,(18,24),(20,18),(26,13),(31,12),(30,21),(24,20))
        m(D,(19,22),(22,17),(27,14),(23,19))
        e(A,(17,27),(22,22),(31,24))
        e(D,(17,25),(22,21),(31,22))
        m(A,(29,12),(32,10),(32,27),(30,23))
        e(C,(30,12),(31,24))
        y=20
    elif job=="shaman":
        for x in (13,43):
            p(DARK,(x,5),(x+8,12),(x+6,24),(x,21))
            p(c,(x+1,8),(x+6,13),(x+4,22),(x+1,19))
        m(DARK,(15,27),(16,14),(23,10),(32,9),(32,25),(24,21),(19,30))
        m(b,(16,23),(17,15),(24,11),(32,10),(32,23),(25,19),(19,25))
        m(c,(17,19),(20,14),(29,12),(32,18),(24,17))
        m(DARK,(20,16),(28,18),(27,21),(24,21))
        e(j,(22,18),(26,20))
        m(D,(21,22),(25,22),(22,27))
        img.chip(DARK,31,22,4)
        y=13
    else:
        m(DARK,(14,25),(16,17),(26,10),(32,8),(32,26),(25,23),(17,28))
        m(a,(15,24),(17,18),(25,12),(32,9),(32,25),(25,22))
        m(b,(16,22),(20,16),(28,11),(32,10),(29,21),(22,21))
        m(c,(18,21),(22,16),(31,11),(25,18))
        e(d,(19,18),(23,15),(30,11))
        m(A,(16,23),(23,20),(32,22),(32,26),(23,23),(17,27))
        e(C,(16,24),(23,21),(32,23))
        e(D,(17,24),(23,22))
        if job=="hunter":
            for x,y in ((5,10),(11,5),(17,4)):
                p(A,(x,y),(x+7,y+4),(25,19),(x+2,y+9))
                p(C,(x+1,y+2),(x+6,y+5),(24,18))
                l(D,(x+1,y+3),(23,19))
        if priest:
            m(C,(24,13),(32,5),(32,21))
            m(D,(27,12),(32,6),(31,15))
            e(WHITE,(31,5),(31,16))
        if job in ("warlock","druid"):
            if job=="warlock":
                m(DARK,(22,15),(16,15),(12,9),(13,3),(6,8),(6,16),(12,22),(20,22))
                m(B,(21,16),(15,16),(10,10),(11,6),(7,10),(7,16),(13,21),(19,21))
                m(C,(19,18),(14,17),(8,11),(8,15),(14,19))
                e(D,(9,8),(8,13),(12,17))
                e(A,(12,15),(10,18))
                e(A,(16,17),(15,20))
            else:
                m(A,(22,17),(13,13),(11,4),(15,11),(20,12),(19,3),(23,11),(25,17))
                m(A,(17,18),(8,14),(4,7),(10,12),(21,14))
                e(D,(5,9),(10,13),(20,15))
                e(C,(12,7),(14,12),(21,14))
                e(C,(20,5),(22,14))
                m(c,(19,16),(9,17),(15,20),(21,20))
                e(d,(12,17),(20,18))
        y=20 if not priest else 17
    # Jewel crowns and three asymmetric pin-lights.
    for x in (31,32):
        img.chip(A,x,y,5)
        img.chip(D,x,y,4)
        img.chip(g,x,y,3)
        img.chip(h,x,y-1,2)
    img.star(j,31,y-2,2)
    img.star(j,7,31,2)
    img.star(d,55,10 if not wizard else 16,2)
    img.dot(WHITE,10,34)
    img.border()
    return img.pixels


def atlas():
    data = bytearray(1024*1024*4)
    cache = {}
    for j,job in enumerate(STYLES):
        for k,race in enumerate(RACES):
            for sex in (0,1):
                index = 20*j+2*k+sex
                sprite = portrait(job,race,sex)
                for y,row in enumerate(sprite):
                    dst = ((1023-(64*(index//16)+y))*1024+64*(index%16))*4
                    for x,rgb in enumerate(row):
                        if rgb:
                            if rgb not in cache:
                                cache[rgb] = bytes.fromhex(rgb)[::-1]+b"\xff"
                            data[dst+4*x:dst+4*x+4] = cache[rgb]
    return struct.pack("<BBB9xHHBB",0,0,2,1024,1024,32,8) + data


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check",action="store_true")
    args=parser.parse_args()
    path=Path(__file__).resolve().parents[1]/"ForeverAccountBook"/"Heroes.tga"
    data=atlas()
    if args.check:
        if path.read_bytes()!=data:
            raise SystemExit("Hero sprites need rebuilding")
    else:
        path.write_bytes(data)
    print(path.name, len(STYLES)*len(RACES)*2, "portraits")
