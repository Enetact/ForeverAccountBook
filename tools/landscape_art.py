"""Draw the four original AccountBook greeting scenes. No input art or dependencies."""
import math
from functools import lru_cache
from pathlib import Path
from random import Random
from struct import pack

W, H = 256, 64
rng = Random()
rand = rng.randint
pick = rng.choice


@lru_cache(None)
def rgb(hexcode):
    return tuple(bytes.fromhex(hexcode)) if isinstance(hexcode, str) else hexcode


def mix(a, b, n):
    n = min(1, max(0, n))
    return tuple(round(v * (1 - n) + w * n) for v, w in zip(rgb(a), rgb(b)))


def gradient(*stops):
    for (y0, a), (y1, b) in zip(stops, stops[1:]):
        for y in range(y0, y1):
            pixels[y] = [mix(a, b, (y-y0)/(y1-y0))] * W


def dot(x, y, color):
    if 0 <= x < W and 0 <= y < H:
        pixels[y][x] = rgb(color)


def box(x0, y0, x1, y1, color):
    x0, x1 = max(x0, 0), min(x1+1, W)
    if x0 < x1:
        for y in range(max(0, y0), min(y1+1, H)):
            pixels[y][x0:x1] = [rgb(color)] * (x1-x0)


def line(x, y, u, v, color):
    length = max(1, abs(u-x), abs(v-y))
    for i in range(length+1):
        dot(x+round((u-x)*i/length), y+round((v-y)*i/length), color)


def shape(color, *points):
    # Integer outline with a scanline fill keeps the stairs crisp at native scale.
    edges = list(zip(points, points[1:]+points[:1]))
    for y in range(min(b for _, b in points), max(b for _, b in points)+1):
        xs = sorted(x+(u-x)*(y-a)/(b-a) for (x, a), (u, b) in edges if min(a,b) <= y < max(a,b))
        for left, right in zip(xs[::2], xs[1::2]):
            box(math.ceil(left), y, math.floor(right), y, color)
    for (x,y), (u,v) in edges:
        line(x,y,u,v,color)


def oval(x, y, w, h, c):
    for i in range(-h,h+1):
        r = round(w*math.sqrt(1-(i/(h+.3))**2))
        box(x-r,y+i,x+r,y+i,c)


def glow(x, y, w, h, c, power=1):
    for a in range(max(y-h,0), min(y+h+1,H)):
        for b in range(max(x-w,0), min(x+w+1,W)):
            d = math.hypot((x-b)/w,(y-a)/h)
            if d < 1:
                dot(b,a,mix(pixels[a][b],c,(1-d)**2*power))


def star(x, y, color, r=1):
    line(x-r,y,x+r,y,color)
    line(x,y-r-1,x,y+r+1,color)
    dot(x,y,"fffbe4")


def clouds(count, top, low, palette):
    for _ in range(count):
        x,y = rand(-10,255),rand(top,low)
        light,shade = pick(palette)
        size = rand(4,19)
        for _ in range(5):
            a = x + rand(-size,size)
            b = y + rand(-1,0)
            oval(a,b,rand(2,9),rand(1,3),shade)
            box(a-2,y+2,a+rand(2,11),y+2,light)
        box(x-size-rand(2,16),y+4,x-rand(0,size),y+4,light)


def ridge(path, shade, face, crown, base=54):
    for (x,y),(u,v) in zip(path,path[1:]):
        for i in range(x,u):
            j=round(y+(v-y)*(i-x)/(u-x))+pick((-1,0,0,0,1))
            box(i,j,i,base,shade)
            if v>y:
                line(i,j,i-4,j+rand(3,7),face)
            if i-x<7 and v>y:
                line(i,j,i-2,j+rand(0,3),crown)
            if i%4==0:
                line(i,j,i+2,j+1,face)


def water(y0, center, light, cold, shine):
    for y in range(y0,H):
        for x in range(W):
            dot(x,y,mix(cold,light,(1-(y-y0)/26)*.82))
        r=4+(y-y0)//2
        for _ in range(2):
            x=rand(center-r,center+r)
            box(x,y,x+rand(1,9),y,pick((shine,light)))
        for _ in range(9):
            x=rand(0,W)
            box(x,y,x+rand(1,7),y,mix(light,cold,rand(1,9)/10))


def pine(x, y, h, c, edge):
    line(x,y-h,x,y,c)
    for i in range(2,h):
        width=round(i*.22*(.5+(i%4)*.21))
        box(x-width,y-h+i,x+width,y-h+i,c)
        if i%3==0:
            dot(x+width,y-h+i,edge)


def cliffs(path, colors):
    shape(colors[0], *path, (path[-1][0],63),(path[0][0],63))
    for (x,y),(u,v) in zip(path,path[1:]):
        for a in range(x,u):
            b=round(y+(v-y)*(a-x)/(u-x))
            if rand(0,4):
                line(a,b,a-rand(0,2),b+rand(1,7),pick(colors[:2]))
            if rand(0,3):
                dot(a,b,colors[2])


def tower(x, floor, w, height, cap, scheme, flag=False):
    dark,wall,roof,rim,light=scheme
    y=floor-height
    box(x-w,y,x+w,floor,dark)
    box(x-w,y,x-1,floor,wall)
    line(x-w,y,x-w,floor,rim)
    for b in range(y+2,floor-1,5):
        for a in range(x-w+1,x+w,3):
            if rand(0,3):
                line(a,b,a,b+1,light)
    box(x-w-1,y-1,x+w+1,y,dark)
    box(x-w-1,y-1,x,y-1,rim)
    if cap:
        shape(roof,(x-w-1,y-2),(x,y-cap),(x+w+1,y-2))
        shape(wall,(x-w-1,y-2),(x,y-cap),(x-1,y-2))
        line(x-w-1,y-2,x,y-cap,rim)
        line(x,y-cap-3,x,y-cap,roof)
        if flag:
            line(x+1,y-cap-3,x+4,y-cap-2,"c83d43")
            line(x+4,y-cap-2,x+7,y-cap-3,"fc8049")
            dot(x,y-cap-4,light)
    else:
        for i in range(x-w-1,x+w+2,3):
            box(i,y-3,i+1,y-2,dark)


def citadel():
    gradient((0,"573367"),(12,"bd5372"),(24,"fb9556"),(37,"ffe695"),(64,"702f68"))
    clouds(15,1,17,[("ff9960","a83f64"),("ffc072","d76064")])
    glow(145,28,57,30,"ffdb67",1.5)
    oval(145,28,11,11,"fff7b7")
    line(118,28,140,28,"ffc770")
    line(150,24,162,24,"ffe690")
    ridge([(0,29),(28,18),(58,37),(83,23),(105,39),(121,32),(153,42),(177,24),(214,39),(243,16),(256,25)],
          "ad576d","ed8b69","ffce98")
    ridge([(0,20),(38,34),(63,27),(89,38),(108,20),(126,38),(142,44),(172,37),(216,22),(237,24),(256,29)],
          "6c4169","b96572","ffdcac")
    for i in range(30):
        x=rand(102,182)
        tower(x,46,rand(1,3),rand(1,5),pick([0,0,3]),("683c61","995065","6d3e5d","e58869","ffd58c"))
    water(46,143,"ea8969","37265a","ffe58a")
    # The road and its vaults span a valley to the west gate.
    box(151,42,189,44,"512c53")
    line(150,42,190,42,"ffc687")
    for x in (153,162,171):
        shape("49274c",(x-3,44),(x+3,44),(x+1,46),(x+1,49),(x-1,49),(x-1,46))
    stone=("2c1e42","6f4060","392047","ffab62","fff394")
    distant=("4a2c55","935064","5c3363","ffae6a","ffe6a5")
    for x,h in [(178,12),(187,18),(213,21),(220,12)]:
        tower(x,41,3,h,8,distant)
    tower(198,40,6,22,10,stone,True)
    tower(191,41,3,17,7,stone)
    tower(205,41,3,18,8,stone)
    box(179,35,221,42,stone[0])
    for i in range(179,220,3):
        box(i,33,i+1,34,stone[0])
        dot(i,37,stone[4])
    for x in (180,188,209,218):
        tower(x,42,3,10,5,stone)
    tower(198,43,5,11,0,stone)
    oval(198,38,2,3,"ffb254")
    box(196,38,200,42,"ffdc77")
    glow(198,38,8,8,"ffab38",.6)
    cliffs([(157,63),(166,56),(174,54),(181,42),(205,42),(210,47),(232,42),(255,34)],("2b1c40","543052","bc6265"))
    for i in range(25):
        x=rand(175,236)
        dot(x,rand(46,53),pick(("ffaa50","b65759")))
    cliffs([(0,26),(31,29),(68,38),(99,48),(109,54),(125,57),(140,63)],("251c3d","422950","86536c"))
    for x in range(0,115,3):
        pine(x,round(30+x*.24),rand(6,22),"211936","653657")
    for i in range(20):
        pine(rand(222,258),rand(48,65),rand(10,32),"171531","432143")
    for x in (104,119,127,132,160,164):
        pine(x,65,rand(5,13),"171531","442145")
    # Swallows above the valley, then a switchback down to the market.
    for x,y in ((120,16),(125,13),(130,15),(123,20)):
        dot(x-1,y-1,"682849")
        dot(x,y,"682849")
        dot(x+1,y-1,"682849")
    road=[(197,42),(194,45),(188,46),(192,48),(183,51),(181,53),(169,55)]
    for p,q in zip(road,road[1:]):
        line(*p,*q,"bc6a63")
        dot(*q,"ffe477")
    for x,y in ((196,44),(187,46),(184,50),(174,54)):
        glow(x,y,4,4,"ffc85e",.62)
        dot(x,y,"fff494")
    for x,y in ((88,41),(94,44),(100,48),(68,32),(78,36)):
        glow(x,y,3,3,"ff9038",.65)
        dot(x,y,"ffd893")


def leaves(x,y,w,h,colors):
    shade,mid,edge=colors
    oval(x,y,w,h,shade)
    for _ in range(w*2):
        i=rand(-w,w)
        j=round(h*math.sqrt(1-(i/w)**2))
        a,b=x+i,y+rand(-j,j)
        oval(a,b,rand(1,4),rand(1,3),mid if b<y+1 else shade)
        if b<y:
            box(a-1,b-2,a+rand(0,2),b-2,edge)


def woods():
    gradient((0,"0b233d"),(24,"146779"),(44,"65e2c6"),(64,"0c344b"))
    for x in range(5,252,10):
        a=rand(-7,7)
        shape("175668",(x,-2),(x+4,-2),(x+3+a,41),(x-2+a,42))
        line(x+a,17,x+a-9,6,"266476")
    for x in range(0,256,14):
        leaves(x,rand(1,12),12,6,("0d4052","12515c","216066"))
    glow(156,30,46,32,"a3ffda",1.05)
    for x in (156,169,173,180):
        for y in range(6,44):
            for dx in range(1 if x==169 else 5):
                a=x+dx-y//2
                dot(a,y,mix(pixels[y][a],"afffd9",.17))
    ridge([(0,33),(87,26),(129,32),(147,39),(161,37),(174,31),(200,34),(256,39)],
          "175263","236977","5cd7b3")
    for x in range(136,165):
        y=36+rand(0,2)
        line(x,y,x-1,49,pick(("58daca","75ffdf","25b6b3","43c3bc")))
        line(x,y,x,rand(39,43),"bcffe7")
    water(48,154,"33aba6","072439","91ffe0")
    for x in range(134,164,3):
        oval(x,48,rand(2,4),rand(1,2),"a2ffe6")
    # A thin bridge crosses in front of the falls.
    for x in range(115,188):
        y=43-round(4*math.sin((x-115)/73*math.pi))
        line(x,y,x,y+1,"103749")
        dot(x,y-1,"b6e5aa")
        if x%6==0:
            line(x,y-3,x,y,"163949")
            dot(x,y-4,"ffe495")
    bark,shadow,border="123344","081b35","287472"
    cliffs([(0,20),(67,36),(105,37),(120,44),(127,54),(147,63)],("091b33","143c45","42bc93"))
    cliffs([(162,63),(173,55),(182,44),(197,41),(218,44),(254,30),(255,30)],("0a2034","14504e","64e29e"))
    shape(bark,(179,45),(203,35),(211,25),(195,17),(178,19),(188,14),(211,13),(216,0),(242,0),(225,19),(224,33),(247,43),(211,39),(198,46))
    shape(shadow,(199,43),(214,29),(214,20),(193,16),(211,16),(233,0),(247,0),(223,24),(225,31),(248,42),(220,36))
    for i in range(5):
        x=rand(184,203)
        line(x,44,209+i*2,31,border)
        line(209+i*2,31,213+i*2,23,border)
    for x in (181,187,191,200,228,235):
        y=rand(20,33)
        line(x,8,x,y,"185452")
        if x%2:
            glow(x,y,8,9,"92ffb7",.85)
            oval(x,y,1,2,"fff2a3")
            dot(x,y,"ffffff")
    for x in (33,66,101,111):
        shape(shadow,(x-10,0),(x+3,0),(x-2,26),(x+10,45),(x-10,45))
        line(x+2,1,x,24,border)
    for x,y in [(173,6),(182,11),(201,6),(213,5),(230,9),(248,7),(129,6),(110,3),(84,15),(28,9),(52,12)]:
        leaves(x,y,rand(11,20),rand(4,9),("0a3946","12634e","44b982"))
    for x in (3,25,69,95,115,208,231,248):
        leaves(x,rand(-3,2),20,6,("06162e","103a43","216859"))
    for x,y,w in [(221,44,9),(230,47,5),(212,48,4),(182,52,3),(113,51,6),(107,50,3),(243,33,5)]:
        glow(x,y-5,w*2,w*2,"1bf7dd",.55)
        line(x,y,x+1,y-w,"59e4c5")
        oval(x+1,y-w,w,max(1,w//3),"189baf")
        line(x-w+2,y-w+1,x+w,y-w+1,"74fff4")
        line(x-w//2+1,y-w-w//3,x+w//3,y-w-w//3,"a8ffdf")
        for i in range(w//2):
            dot(x+rand(-w+2,w-1),y-w-1,"c3ffef")
    for x,y in [(96,58),(127,63),(207,56),(232,55),(251,50)]:
        leaves(x,y,14,5,("07142a","135052","31a892"))
        box(x-12,y+5,x+12,63,"07142a")
    for _ in range(43):
        x,y=rand(84,251),rand(12,58)
        glow(x,y,3,3,"94ff97",.65)
        dot(x,y,pick(("dfffac","e0ff80","6affcf")))
    star(176,31,"fff7b3")
    for x,y in ((164,11),(171,14),(158,8),(119,20),(116,18),(202,23),(247,19)):
        line(x,2,x,y,"0d3641")
        for k in range(y,7,-2):
            dot(x+(-1)**(k//2),k-1,"44c88a")
        glow(x,y,4,5,"38ffcf",.7)
        dot(x,y,"c6ffb7")
    for x,y in ((180,57),(193,57),(102,51),(114,57),(86,51),(239,49)):
        for k in (-2,0,2):
            line(x,y,x+k,y-2,"24b194")
            dot(x+k,y-3,"7fffe5")


def crystal(x,y,h):
    w=max(1,h//3)
    shape("c26bf6",(x,y-h),(x+w,y-1),(x,y+h),(x-w,y-1))
    shape("6e40be",(x,y-h+2),(x+w,y-1),(x,y+h))
    line(x,y-h,x-w,y-1,"fff3fc")
    line(x-w,y-1,x,y+2,"ffabff")
    line(x,y-h+3,x,y+3,"efbdff")


def spires():
    gradient((0,"170f37"),(15,"492174"),(33,"9d4bc4"),(46,"ec95d3"),(64,"392069"))
    for i in range(72):
        x=rand(55,255)
        y=round((x-96)*.26)+rand(-12,12)
        glow(x,y,rand(5,15),rand(2,5),pick(("e14da2","814cc8","7652f5")),.48)
    clouds(7,30,38,[("d692ec","a65bc5"),("ffacd4","ce68ba")])
    for i in range(155):
        dot(rand(0,255),rand(0,39),pick(("ffdcc4","ddc6ff","fff5fb","a270f5","7c62c3")))
    for x,y in [(93,12),(114,21),(126,5),(171,23),(186,7),(218,4),(243,23)]:
        star(x,y,"dfb7ff")
    for x,y in ((109,6),(178,9)):
        line(x,y+6,x+14,y,"9763de")
        line(x,y+6,x+5,y+4,"ffdefb")
    glow(149,19,31,28,"fe95ee",.86)
    old=[v[:] for v in pixels]
    oval(149,19,12,12,"fff6eb")
    for i in range(35):
        for x in range(127,168):
            if (x-153)**2+(i-15)**2<=134:
                dot(x,i,old[i][x])
    star(153,17,"fff2da")
    ridge([(0,33),(68,29),(111,44),(121,38),(142,46),(157,35),(170,44),(215,34),(256,39)],
          "66348e","8649af","f4b9ff")
    for x,y in [(105,27),(126,32),(172,27),(241,31)]:
        shape("522474",(x-6,y),(x+6,y),(x+1,y+8),(x-2,y+5))
        line(x-6,y,x+6,y,"d098ff")
        crystal(x,y-4,3)
        dot(x+2,y+9,"ead7ff")
    water(46,149,"af62cc","382467","ffb0ef")
    cliffs([(0,20),(74,24),(97,40),(116,41),(124,52),(145,63)],("19143b","31215e","7741a4"))
    for x in range(65,119,5):
        crystal(x,rand(31,44),rand(3,9))
    # A palace suspended on a shard of rock above the mirror sea.
    shape("241442",(164,41),(236,39),(218,51),(217,57),(206,50),(192,63),(181,48))
    for i in range(171,226,5):
        h=rand(44,51)
        shape("4f2b81",(i-3,42),(i+3,42),(i-2,h))
        line(i-2,h,i-3,42,"72409b")
    for x in (177,178,180,208,209,223):
        line(x,42,x,rand(52,62),pick(("ac71fc","dca3f4","984dc0")))
    stone=("1e1343","54327a","341f69","e194fc","ffdb98")
    for x,y in [(181,18),(220,17),(229,7),(169,7)]:
        tower(x,41,3,y,9,stone)
    box(165,39,236,41,"28164d")
    line(166,41,235,41,"b578ff")
    for i in range(167,235,3):
        dot(i,39,"f5bfff")
    for x in [174,189,212,227]:
        tower(x,39,3,11+(11 if x in (189,212) else 0),9,stone)
        crystal(x,5 if x in (189,212) else 16,3)
    for i in range(200):
        a=i*math.pi/100
        x=round(200+10*math.cos(a))
        y=round(24+10*math.sin(a))
        dot(x,y,"ffcacc")
    glow(200,24,14,14,"e16ffc",.8)
    crystal(200,24,8)
    line(197,36,203,36,"ffcfff")
    line(195,38,205,38,"cc96ff")
    for i in range(9):
        dot(200,44+2*i,"c099ff")
    cliffs([(212,63),(230,50),(236,49),(248,37),(255,37)],("141034","35184e","8856b3"))
    for x,y,h in ((238,48,7),(248,38,13),(253,40,7),(115,46,9),(120,51,5)):
        crystal(x,y,h)
    for x,y in [(189,4),(212,4),(168,53),(232,31),(138,48),(108,33)]:
        star(x,y,"ffdcfe")


def furnace():
    gradient((0,"391333"),(17,"a52d35"),(35,"ff7039"),(44,"ffc15b"),(64,"7e2029"))
    clouds(13,0,23,[("e64328","7c2438"),("d33032","551c34")])
    glow(153,23,35,27,"ff7727",1.7)
    for _ in range(20):
        x,y=rand(143,164),rand(-6,11)
        oval(x+(9-y),y,rand(3,10),rand(2,6),pick(("48172a","682038","882334")))
    ridge([(0,26),(70,24),(87,32),(112,21),(138,39),(169,32),(192,12),(212,37),(248,17),(256,27)],
          "8a263a","bd3830","ff8941")
    shape("661b32",(101,42),(132,28),(143,17),(156,17),(167,29),(194,39),(176,45))
    shape("a62a28",(117,42),(142,24),(146,19),(148,29),(161,43))
    for x in (144,148,152,155):
        a=x
        for y in range(17,rand(28,41)):
            b=a+rand(-1,1)+(1 if x>149 else -1)
            line(a,y,b,y,"ff4e1f")
            dot(a,y,"ffaf26")
            a=b
    glow(149,17,15,11,"ff8628",1.3)
    line(142,17,157,17,"ffdc58")
    for i in range(25):
        x,y=rand(137,163),rand(6,16)
        dot(x,y,pick(("ffd86a","ff7424","ff4a19")))
    # Rivers of fire, darker cooling plates, and bright fissures.
    water(42,146,"f85b19","8a1530","ffc139")
    for y in range(43,64):
        x=149+round(10*math.sin(y*.44))
        r=(y-40)//2
        box(x-r-4,y,x+r+8,y,"ff7422")
        for i in range(4):
            a=x+rand(-r-4,r+4)
            box(a,y,a+rand(0,5),y,pick(("ffdc52","ffbd3c","e63b13")))
    cliffs([(0,18),(90,24),(111,32),(125,43),(149,44),(129,49),(121,51),(134,56),(128,63)],
           ("210f24","49162a","ba3324"))
    cliffs([(164,63),(171,52),(184,42),(209,41),(229,35),(255,28)],
           ("1f0d1c","551833","cb3926"))
    for i in range(3):
        x=189+12*i
        for y in range(41,64):
            if y%3==0:
                x+=rand(-2,1)
            dot(x,y,"f54016")
            dot(x+1,y,"ff911c")
            dot(x+2,y,"b52f20")
    dark="1a0f20"
    for a,b,y,h in [(175,208,18,7),(200,235,11,9),(103,137,29,6)]:
        for x in range(a,b):
            k=y+round(h*math.sin(math.pi*(x-a)/(b-a)))
            dot(x,k,dark)
            if x%3==1:
                dot(x,k+1,"4c1123")
    stone=(dark,"571627","2e0c1e","ed4c1e","ffb524")
    for x,h in [(177,13),(185,18),(220,19),(225,11),(235,23)]:
        tower(x,40,3,h,8,stone)
    tower(203,40,8,24,0,stone)
    tower(203,26,2,12,7,stone)
    box(184,31,224,44,dark)
    for x in (193,213):
        tower(x,42,4,21,0,stone)
        dx=-1 if x==193 else 1
        shape(dark,(x-3*dx,18),(x+5*dx,20),(x+7*dx,8),(x+3*dx,14))
        line(x+6*dx,11,x+3*dx,15,"f3641e")
    for i in range(179,233,3):
        line(i,36,i,37,"ff7820")
    glow(203,39,10,13,"ec2a0d",.9)
    shape("f95c16",(197,44),(199,34),(203,30),(207,34),(209,44))
    shape("ffc92e",(200,44),(201,35),(203,33),(205,35),(206,44))
    line(202,38,203,44,"fff09e")
    for x in (199,207):
        line(x,23,x,26,"ff9d13")
    for j in range(6):
        box(197-j,45+j*2,209+j,45+j*2,dark)
        line(198-j,46+j*2,208+j,46+j*2,"a93419")
    for x,y in [(93,24),(116,42),(122,51),(244,41),(237,49),(229,58)]:
        shape(dark,(x-5,y+9),(x-2,y-5),(x+2,y-14),(x+2,y-2),(x+6,y+10))
    for _ in range(125):
        x,y=rand(48,255),rand(0,62)
        dot(x,y,pick(("ffc333","f9561c","e52e16")))
        if rand(1,8)==1:
            dot(x-1,y+1,"ff8421")
            glow(x,y,4,4,"ff470c",.6)
    for x,y,h in ((139,33,5),(145,26,8),(151,31,4),(158,30,11),(166,36,4)):
        for i in range(h):
            a=x+round(math.sin(i*.9)*1.4)+(1 if x>149 else -1)*i//2
            dot(a,y+i,"ec3819")
            dot(a+1,y+i,"ff8c15" if i%2 else "ff5a1e")
    for x,y in ((148,11),(155,9),(158,13),(141,13),(135,14)):
        line(x,y,x-3,y-2,"c5371c")
        dot(x,y,"ffda65")
    for x,y in ((123,46),(114,39),(104,30),(98,32),(154,40),(184,47),(227,44),(239,31)):
        glow(x,y,4,5,"fc5114",.68)
        dot(x,y,"ffd14b")
        line(x+1,y+1,x+2,y+4,"d52b10")
    for x in range(121,149):
        y=44+rand(-2,1)
        line(x,44,x,y,"581322")
        dot(x,y,"e73818")


def build():
    global pixels
    art=[]
    for i,scene in enumerate([citadel,woods,spires,furnace]):
        pixels=[[None]*W for _ in range(H)]
        rng.seed(2813+i)
        scene()
        # A quiet recess behind the portrait with a soft falloff to the vista.
        for y,row in enumerate(pixels):
            for x,c in enumerate(row):
                falloff=max(0,(105-x)/105)**1.2*.88+max(0,(abs(y-30)-22)/12)*.20
                row[x]=mix(c,"090f23",falloff)
        art.extend(pixels)
    # Match the origin and pixel format of the existing addon mark.
    header=pack("<BBB9xHHBB",0,0,2,W,len(art),32,8)
    data=bytes(channel for row in reversed(art) for r,g,b in row for channel in (b,g,r,255))
    return header+data


if __name__=="__main__":
    output=Path(__file__).resolve().parents[1]/"ForeverAccountBook"/"Realms.tga"
    output.write_bytes(build())
