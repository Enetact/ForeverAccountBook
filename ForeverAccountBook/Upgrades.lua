-- Forever AccountBook • suggested comparisons, never an equip action.
local _,ns=...
local G=ns.Gear
local C=C_Item or {}
-- Static, partial Forever leveling stats for uncached drops. See docs/Upgrades.md.
-- Fallback hints are never substituted for missing live stats on a random suffix.
local hints={
 [872]={str=7},
 [888]={armor=61,str=4,sta=4,heal=15,sd=5},
 [1155]={spi=11,sp=32},
 [1156]={agi=2,int=6},
 [1292]={str=5,agi=2},
 [2040]={armor=1676,sta=10},
 [2816]={shadow=28},
 [2941]={agi=6,sta=2},
 [3191]={str=9,sta=9},
 [3228]={armor=92,str=3,sta=8},
 [3230]={armor=20,sta=7,ap=4},
 [3748]={armor=34,agi=2,int=8,sp=4},
 [5187]={sta=8,sp=8},
 [5191]={ap=12},
 [5192]={agi=4},
 [5193]={armor=21,agi=5,sta=3},
 [5194]={sta=8,spi=8,heal=45,sd=15},
 [5195]={armor=25,str=7},
 [5196]={str=3,spi=3},
 [5197]={spi=4},
 [5199]={armor=76,sta=7,spi=5},
 [5200]={agi=9,int=5},
 [5201]={sta=8,sp=24},
 [5202]={armor=40,sta=5,spi=8,heal=11,sd=3},
 [5404]={armor=68,agi=5,spi=7},
 [5443]={armor=509,agi=2,sta=5},
 [5444]={armor=20,sta=5,ap=4},
 [5970]={armor=25,agi=6,sp=7},
 [6226]={armor=42,sta=10,heal=13,sd=4},
 [6314]={armor=22,sta=3,ap=10},
 [6318]={sta=5,spi=12,heal=52,sd=17},
 [6319]={armor=54,sta=5,sp=7},
 [6320]={armor=585,str=5,sta=3},
 [6321]={str=5,sta=2},
 [6323]={str=2,sta=3},
 [6324]={armor=46,sta=5,spi=6,heal=18,sd=6},
 [6340]={armor=22,agi=4,sta=6},
 [6341]={sta=4},
 [6392]={armor=26,agi=2,int=3,spi=5,sp=9},
 [6440]={int=10,spi=5,sp=11},
 [6447]={armor=40,mp5=2},
 [6448]={str=3,agi=3},
 [6449]={armor=20,agi=6},
 [6459]={armor=134,sta=7},
 [6460]={armor=107,str=7,agi=3},
 [6461]={armor=32,mp5=3},
 [6463]={sta=3},
 [6465]={armor=40,str=3,spi=10,heal=9,sd=3},
 [6473]={armor=91,str=3,int=3,spi=10},
 [6627]={armor=194,str=10,sta=4},
 [6629]={armor=20,sta=6},
 [6630]={armor=547,int=5,sp=5},
 [6631]={sta=2,spi=5,heal=45,sd=15},
 [6632]={armor=19,sta=5,sp=3},
 [6633]={sta=3,ap=6},
 [6682]={armor=48,sta=4,int=11,heal=20,sd=7},
 [6685]={armor=37,int=11,sp=6},
 [6686]={armor=120,str=13},
 [6687]={str=15,sta=8},
 [6688]={armor=89,sta=11,spi=11,sp=7},
 [6689]={sta=6,spi=16,heal=71,sd=23},
 [6690]={armor=96,int=12,ap=26},
 [6691]={sta=6,spi=4,sp=40},
 [6692]={str=5,spi=5},
 [6693]={sta=5,spi=6},
 [6694]={armor=757,sta=7,heal=15,sd=5},
 [6695]={sta=4,sp=5},
 [6696]={agi=3},
 [6697]={armor=38,agi=3,int=11,sp=6},
 [6901]={armor=23,spi=8,heal=7,sd=3},
 [6902]={armor=43,str=6,sta=3},
 [6903]={armor=40,spi=9,sp=12},
 [6905]={str=8,heal=24,sd=8},
 [6906]={armor=132,str=8,sta=5},
 [6907]={armor=40},
 [6908]={armor=25,sta=7,sp=8},
 [6910]={armor=41,sta=5,mp5=5,sp=5},
 [6911]={armor=58,sta=5},
 [7230]={str=11,agi=4},
 [7683]={ap=12},
 [7684]={armor=38,int=9,sp=9},
 [7685]={sp=14},
 [7686]={str=4,agi=9},
 [7687]={str=7},
 [7688]={armor=235,str=6,agi=3,sta=17},
 [7689]={str=10,sta=15},
 [7690]={armor=70,str=4,agi=6,sta=8},
 [7691]={armor=42,sta=7,spi=12,heal=24,sd=8},
 [7708]={heal=9,sd=3},
 [7709]={armor=45,spi=14,shadow=19},
 [7710]={ap=28},
 [7711]={armor=52,sta=4,spi=8,fire=16},
 [7712]={armor=39,int=6,spi=8,sp=7},
 [7713]={sta=10,int=6,spi=7,critPct=1.0,sp=44},
 [7714]={int=8,spi=3,sp=44},
 [7718]={armor=196,sta=15,ap=12},
 [7719]={armor=213,str=13,sta=8,critPct=1.0},
 [7720]={armor=52,sta=9,int=10,spi=12,heal=20,sd=7},
 [7721]={sta=7,spi=8,heal=94,sd=31},
 [7722]={sta=7,spi=7,sp=8},
 [7723]={str=8,sta=14,int=16},
 [7724]={armor=168,sta=7,ap=32},
 [7726]={armor=1548,str=7,sta=8},
 [7731]={sta=9,ap=14},
 [7756]={armor=71,ap=24},
 [9387]={armor=257},
 [9388]={armor=115},
 [9389]={armor=95},
 [9390]={armor=38},
 [9394]={armor=303,agi=10,sta=15},
 [9398]={armor=87,agi=13,sta=10},
 [9400]={str=5,sta=5},
 [9401]={agi=8,sta=5},
 [9403]={armor=1287,spi=10,heal=13,sd=5},
 [9404]={armor=1287,sta=11},
 [9407]={armor=53,sta=9,int=8,spi=12,heal=20,sd=7},
 [9408]={str=8,sta=20},
 [9409]={armor=50},
 [9410]={armor=306,defense=5},
 [9411]={armor=209,str=3,int=13,spi=6,sp=12},
 [9413]={str=5,critPct=2.0},
 [9414]={armor=122,agi=18,spi=11},
 [9415]={armor=68,sta=10,int=5,spi=14,heal=29,sd=10},
 [9416]={str=10,agi=15,sta=15},
 [9419]={sp=54},
 [9445]={armor=144,str=6,agi=5,spi=9},
 [9447]={sta=4,spi=7,heal=9,sd=3},
 [9448]={armor=22,mp5=3,sp=9},
 [9449]={str=16,agi=5},
 [9450]={armor=76,sta=12,heal=11,sd=4},
 [9452]={sp=36},
 [9454]={armor=34,int=8,spi=4,sp=5},
 [9455]={armor=49},
 [9456]={ap=12},
 [9457]={sta=3,spi=7,heal=75,sd=25},
 [9458]={armor=776,spi=3},
 [9459]={str=17,sta=5,int=4},
 [9469]={armor=290,sta=10,spi=16,heal=33,sd=11},
 [9470]={armor=57,int=21,shadow=20},
 [9473]={armor=144,str=10,sta=20,spi=8},
 [9474]={armor=126,int=10,spi=19,heal=24,sd=8},
 [9476]={armor=396,str=12,sta=12},
 [9478]={ap=10},
 [9479]={armor=117,str=8,sta=16,spi=5,ap=32},
 [9480]={str=10,agi=23},
 [9492]={armor=43,int=8,spi=9,sp=8},
 [9640]={armor=330,ap=14},
 [9641]={sta=14},
 [10330]={armor=236,str=21,sta=10},
 [10399]={armor=89,str=4,agi=3,sta=10},
 [10403]={armor=50,ap=18},
 [10410]={armor=78,str=5,agi=9,sta=4},
 [10411]={armor=61,agi=6,sta=6},
 [10412]={armor=49,agi=3,sta=5},
 [10758]={str=20,sta=7},
 [10760]={armor=79,str=8,agi=8},
 [10762]={armor=62,sta=20,frost=14,shadow=14},
 [10763]={armor=341,str=14,sta=7,int=10},
 [10764]={armor=266,sta=3,int=9,spi=15,heal=20,sd=7},
 [10765]={armor=81,sta=9,int=9,mp5=4},
 [10766]={sp=6},
 [10767]={armor=1287,str=11,sta=6},
 [10768]={armor=147,str=15,sta=6},
 [10769]={int=8,heal=20,sd=7},
 [10770]={spi=5,shadow=16},
 [10771]={armor=33,int=15,sp=7},
 [10774]={armor=95,str=5,agi=6,sta=15},
 [10775]={armor=373,str=10,agi=8,sta=15},
 [10776]={armor=30,sta=10},
 [10777]={armor=79},
 [10798]={armor=302,str=18,sta=8},
 [10799]={str=15,sta=18,defense=7},
 [10800]={armor=66},
 [10801]={armor=104,str=5,sta=12,spi=10,defense=7},
 [10802]={armor=34,spi=11,heal=7,sd=2},
 [10804]={defense=2},
 [10805]={ap=16},
 [10806]={armor=78,spi=22,sp=13},
 [10807]={armor=69,sta=9,int=18,spi=18,heal=9,sd=3},
 [10808]={armor=49,sta=6,spi=20,heal=13,sd=4},
 [10829]={spi=15,heal=13,sd=4},
 [10833]={armor=271,int=27,spi=10,heal=11,sd=4},
 [10835]={armor=1930,str=6,agi=6,sta=7,int=7,defense=5},
 [10837]={str=6,hitPct=1.0},
 [11118]={armor=50},
 [11310]={armor=51,spi=10,fire=14},
 [11311]={armor=34,sta=14},
 [11623]={armor=37,sta=5,int=6,spi=6,sp=14},
 [11624]={armor=56,sta=6,int=13,spi=6,sp=14},
 [11625]={int=9,spi=3,sp=6},
 [11626]={armor=38,str=6,agi=14,spi=4},
 [11627]={armor=218,agi=19,sta=6,int=6},
 [11628]={str=3,ap=12},
 [11629]={agi=3,ap=12},
 [11631]={armor=100,str=7,sta=9},
 [11632]={armor=410,str=13,sta=8,int=8,sp=11},
 [11633]={armor=567,str=14,sta=14,int=13,sp=13},
 [11634]={armor=48,sta=14,int=13,mp5=3,heal=11,sd=4},
 [11662]={armor=43,sta=10,int=10,hitPct=1.0,sp=12},
 [11665]={armor=97,sta=9,int=10,spi=10,sp=13},
 [11669]={sta=10,armor=60,defense=5},
 [11675]={armor=109,str=10,agi=11,sta=13},
 [11677]={armor=40,sta=15,spi=5},
 [11679]={armor=143,agi=8,sta=14,int=3},
 [11685]={armor=118,str=11,sta=10,int=10,sp=9},
 [11686]={armor=89,str=8,sta=10,defense=6,ap=30},
 [11702]={str=8,agi=6,sta=6},
 [11703]={armor=160,str=6,sta=12,defense=4},
 [11722]={armor=246,str=8,sta=6,int=17,spi=9},
 [11726]={armor=369,str=16,agi=14,sta=18,critPct=1.5},
 [11728]={armor=296,str=12,agi=18,sta=19},
 [11729]={armor=275,str=8,agi=12,sta=26},
 [11730]={armor=211,str=5,agi=9,sta=14,int=12},
 [11731]={armor=233,str=9,agi=15,sta=13},
 [11735]={armor=132,str=6,sta=10,critPct=2.0},
 [11744]={sta=6,ap=12},
 [11745]={armor=367,str=20,sta=9,ap=4},
 [11746]={armor=477,str=18,sta=18,defense=8},
 [11747]={armor=153,sta=5,int=4,spi=16,sp=20},
 [11748]={spi=3,fire=13},
 [11749]={armor=277,agi=13,sta=13,int=13,spi=6},
 [11750]={sta=10,int=12,critPct=1.0,sp=60},
 [11755]={str=6,sta=7,defense=3},
 [11764]={armor=71},
 [11765]={armor=148},
 [11766]={armor=35},
 [11767]={armor=261},
 [11782]={armor=61,sta=5,int=8,frost=27},
 [11783]={armor=190,int=16,spi=7,heal=18,sd=6},
 [11784]={sta=8,int=5,hitPct=0.7,sp=60},
 [11785]={armor=1994,sta=10},
 [11786]={sta=28,armor=120},
 [11787]={armor=100,sta=10},
 [11802]={armor=531,str=27,sta=12,spi=5},
 [11803]={str=14},
 [11805]={str=5,armor=120},
 [11807]={armor=46,sta=10,int=10,spi=10,fire=14},
 [11808]={armor=74,sta=20},
 [11809]={str=10,sta=17},
 [11810]={defense=4},
 [11812]={armor=41,sta=9,spi=6},
 [11814]={armor=215,agi=10,sta=11,int=11},
 [11815]={ap=12},
 [11816]={str=22,sta=11},
 [11819]={heal=15,sd=5},
 [11820]={armor=344,str=9,agi=12,sta=26},
 [11821]={armor=144,str=8,agi=7,sta=22,defense=7},
 [11822]={armor=58,sta=8,int=12,sp=20},
 [11823]={armor=147,sta=8,int=20,spi=8,sp=22},
 [11824]={str=4,sta=8,int=7,spi=4,sp=9},
 [11832]={mp5=8},
 [11839]={armor=64,sta=10,int=24,spi=3,hitPct=1.0},
 [11841]={armor=69,sta=8,int=7,spi=18,heal=37,sd=12},
 [11842]={armor=246,int=14,spi=9,sp=15},
 [11921]={sta=18,armor=30,hitPct=1.0,critPct=1.5},
 [11922]={sta=12,sp=66},
 [11924]={armor=85,sta=19,int=12,spi=10,sp=18},
 [11926]={armor=338,str=8,sta=11,critPct=1.5},
 [11927]={armor=160,defense=15},
 [11928]={sta=7,int=6,spi=10,heal=22,sd=7},
 [11930]={armor=43,agi=8,sta=16},
 [11931]={sta=8,critPct=1.0,ap=42},
 [11932]={sta=11,spi=10,mp5=6,heal=127,sd=42},
 [11933]={sta=8,ap=32},
 [11935]={sta=7,heal=9,sd=3},
 [12465]={armor=38,sta=14,sp=9},
 [12466]={armor=43,int=19,heal=18,sd=6},
 [12470]={armor=95,str=6,agi=17,spi=3},
 [12471]={sta=8,int=7,heal=20,sd=7},
 [12553]={armor=115,str=5,agi=21,sta=8},
 [12554]={armor=52,int=13,spi=12,heal=31,sd=10},
 [12556]={armor=58,sta=10,spi=7},
 [12557]={armor=90,str=8,agi=9,sta=16},
 [12587]={armor=143,str=15,sta=17,hitPct=0.5,critPct=1.5},
 [12589]={armor=49,sta=10,int=17,sp=9},
 [12602]={armor=2153,sta=7,defense=10},
 [12603]={armor=172,agi=6,sta=10,ap=50},
 [12604]={armor=69,int=10,spi=10,arcane=37},
 [12606]={armor=97,sta=6,int=19,spi=6,sp=13},
 [12608]={armor=41,sta=7,spi=15,heal=9,sd=3},
 [12609]={armor=87,sta=14},
 [12626]={armor=37,int=14,heal=18,sd=6},
 [12634]={armor=199,sta=6,spi=6,ap=44},
 [12637]={armor=392,str=9,sta=15,int=9,defense=7},
 [12651]={agi=3,hitPct=0.9},
 [12653]={ap=22},
 [12709]={ap=20},
 [12793]={armor=158,str=18,agi=10,sta=18},
 [12905]={armor=43},
 [12926]={fire=24},
 [12927]={armor=129,sta=10,hitPct=1.5,ap=24},
 [12929]={sta=8,critPct=1.0,sp=6},
 [12930]={sp=15},
 [12935]={armor=575,str=13,sta=16},
 [12936]={armor=287,spi=7,hitPct=1.0,critPct=1.0},
 [12939]={armor=100,defense=7},
 [12940]={str=4,critPct=1.0},
 [12952]={armor=509,sta=20,defense=9},
 [12953]={armor=288,sta=17,ap=38},
 [12960]={armor=137,sta=12,int=15,heal=33,sd=11},
 [12963]={armor=154,hitPct=1.0,critPct=1.0,ap=24},
 [12964]={armor=324,sta=18,ap=38},
 [12965]={armor=78,sta=13,int=16,spi=16,sp=19},
 [12966]={armor=77,str=5,sta=13,hitPct=1.0},
 [12967]={armor=45,sta=17,defense=3},
 [12968]={armor=45,int=13,frost=13},
 [13098]={sta=9,critPct=1.0,ap=12},
 [13141]={sta=7,int=11,mp5=3,heal=15,sd=5},
 [13142]={armor=369,str=14,sta=18,hitPct=1.0},
 [13161]={sta=12,int=25,mp5=6,sp=70},
 [13162]={armor=398,str=11,sta=15,critPct=1.0},
 [13163]={str=20,agi=9,sta=11},
 [13166]={armor=470,sta=21,hitPct=0.5,ap=20},
 [13167]={str=29,sta=12},
 [13168]={armor=627,str=12,sta=15,int=14,sp=18},
 [13169]={armor=148,sta=13,int=14,spi=15,sp=19},
 [13170]={armor=75,sta=11,int=12,sp=30},
 [13177]={agi=8,defense=6},
 [13178]={mp5=6,heal=24,sd=8},
 [13179]={armor=155,sta=10,int=8,mp5=4,sp=8},
 [13181]={armor=51,sta=8,int=9,spi=15,shadow=13},
 [13182]={str=7,sta=12},
 [13184]={armor=107,sta=11,int=12,spi=11,heal=20,sd=7},
 [13185]={armor=65,sta=4,int=17,spi=11,sp=8},
 [13203]={armor=43,sta=15,ap=16},
 [13204]={str=9},
 [13205]={armor=2089,int=14,spi=7,sp=12},
 [13206]={armor=76,sta=10,spi=25,heal=26,sd=9},
 [13208]={armor=75,int=9,spi=14,heal=15,sd=5},
 [13210]={armor=116,sta=14,ap=40},
 [13211]={armor=155,agi=7,sta=7,spi=9,hitPct=1.0},
 [13212]={sta=7,ap=20},
 [13213]={hitPct=1.0},
 [13244]={armor=221,sta=14,int=10,mp5=4,heal=22,sd=7},
 [13245]={armor=528,defense=5},
 [13252]={armor=120,str=13,agi=14},
 [13253]={armor=53,int=9,spi=8,sp=23},
 [13255]={armor=218},
 [13257]={armor=126,str=12,sta=12,int=14},
 [13258]={armor=100},
 [13259]={armor=438,str=10,agi=10,sta=19},
 [13261]={sta=5,int=11,shadow=14},
 [13282]={armor=58,int=13,spi=13,heal=26,sd=9},
 [13283]={sta=8,int=12,spi=7,hitPct=0.5},
 [13284]={armor=236,agi=17,sta=11,int=10},
 [13314]={armor=96,sta=20,int=20,sp=23},
 [13340]={armor=45,agi=15,ap=20},
 [13344]={armor=231,sta=10,int=11,spi=9,sp=19},
 [13345]={int=17,sp=8},
 [13346]={armor=89,int=8,spi=25,heal=40,sd=13},
 [13349]={sta=5,shadow=88},
 [13368]={ap=30},
 [13372]={str=29,sta=12},
 [13373]={str=6,agi=3,sta=16,armor=40},
 [13374]={armor=64,int=22,hitPct=1.0},
 [13375]={armor=2057,str=14},
 [13376]={armor=42,sta=5,int=16,sp=5},
 [13378]={armor=165,str=14,agi=10,sta=22,defense=7},
 [13380]={sta=9,ap=10},
 [13381]={armor=438,str=10,sta=21},
 [13382]={hitPct=0.5},
 [13383]={armor=301,sta=12,int=10,mp5=10,heal=15,sd=5},
 [13384]={armor=341,str=10,agi=8,sta=10,spi=8,sp=12},
 [13385]={str=8,agi=8,sta=8,int=8},
 [13386]={armor=43,mp5=4},
 [13387]={armor=202},
 [13388]={armor=87,sta=13,int=20,spi=10,sp=18},
 [13389]={armor=76,sta=12,int=20,spi=15,sp=13},
 [13390]={armor=70,sta=10,int=25,spi=10,sp=15},
 [13391]={armor=60,sta=14,int=15,spi=6,sp=9},
 [13392]={sta=6,int=3,spi=12,sp=13},
 [13394]={armor=627,str=19,sta=20,defense=6},
 [13395]={armor=106,sta=10,int=5,ap=42},
 [13396]={shadow=14},
 [13397]={armor=50,str=7,agi=8,sta=14},
 [13398]={armor=120,sta=10,int=10,sp=12},
 [13400]={armor=274,str=7,sta=8,critPct=1.0},
 [13402]={armor=244,agi=18,sta=11,int=10},
 [13403]={armor=48,sta=9,int=18,spi=10,heal=11,sd=4},
 [13404]={armor=132,sta=13,defense=6,hitPct=2.0,critPct=1.0},
 [13405]={armor=448,str=14,sta=14,defense=3},
 [13409]={armor=35},
 [13498]={armor=548,str=25,sta=12},
 [13502]={armor=150,str=11,agi=10,sta=10},
 [13524]={hitPct=1.0},
 [13525]={armor=55,int=12,heal=18,sd=6},
 [13526]={armor=98,sta=12,defense=5},
 [13527]={armor=445,str=12,hitPct=0.5},
 [13528]={armor=160,int=7,nature=11},
 [13529]={armor=2089,sta=10,defense=2},
 [13530]={armor=60,nature=13},
 [13531]={armor=150,sta=14,defense=6},
 [13532]={armor=225,sta=10,hitPct=0.9},
 [13533]={armor=478,sta=10,defense=5},
 [13534]={mp5=1},
 [13535]={armor=85,hitPct=1.0,frost=20},
 [13537]={armor=74,sta=7,defense=4},
 [13538]={armor=266,int=7,ap=22},
 [13539]={armor=392,str=10,sta=9},
 [13937]={sta=30,spi=20,sp=90},
 [13938]={int=5,sp=11},
 [13944]={armor=174,str=12,sta=12,critPct=2.0},
 [13951]={armor=283,agi=7,sta=17,hitPct=0.3},
 [13954]={armor=120,mp5=5,heal=38,sd=12},
 [13955]={armor=180,defense=7},
 [13956]={armor=49,sta=10,int=19,hitPct=1.0},
 [13957]={armor=107,str=10,sta=12,critPct=1.0},
 [13960]={sta=10,spi=10,heal=22,sd=7},
 [13964]={int=8,sp=72},
 [13967]={armor=247,agi=20,int=4,hitPct=1.0},
 [13969]={armor=157,sta=6,int=7,mp5=3,heal=29,sd=10},
 [14024]={ap=20},
 [14147]={armor=78,str=2,spi=3},
 [14148]={armor=15,sta=2,spi=3},
 [14149]={armor=17,str=3},
 [14150]={armor=35,sta=6,int=4,spi=4},
 [14151]={agi=2,sta=3},
 [14340]={armor=88,sta=19,frost=30},
 [14502]={armor=98,str=3,agi=15,sta=15},
 [14503]={armor=131,str=10,agi=10,sta=10,int=10,hitPct=0.6},
 [14522]={armor=320,sta=20,int=20,spi=10,heal=22,sd=8},
 [14525]={armor=404,str=16,sta=15,defense=7},
 [14528]={armor=2121,sta=7,int=12,heal=15,sd=5},
 [14537]={armor=445,sta=20,ap=14},
 [14538]={armor=66,sta=19,int=11,shadow=17},
 [14539]={armor=141,str=6,agi=5,sta=30,int=6,defense=4},
 [14545]={armor=152,sta=10,int=18,mp5=8,sp=15},
 [14548]={armor=274,sta=15,spi=13,heal=26,sd=9},
 [14577]={armor=76,sta=20,int=15,critPct=1.0},
 [14611]={armor=360,str=11,sta=15,int=15,mp5=4},
 [14624]={armor=637,sta=16,int=11,defense=17},
 [14626]={armor=87,sta=22,int=12,spi=12,sp=15},
 [14637]={armor=172,sta=10,ap=60},
 [16666]={armor=370,sta=13,int=20,sp=23},
 [16667]={armor=297,str=7,sta=13,int=23,spi=12,sp=12},
 [16668]={armor=315,sta=7,int=15,spi=20,sp=14},
 [16669]={armor=266,str=5,sta=14,int=15,spi=6},
 [16670]={armor=240,agi=9,spi=17,sp=14},
 [16672]={armor=218,sta=4,int=10,spi=16,hitPct=0.9,sp=6},
 [16674]={armor=370,str=8,agi=21,sta=16,int=13,spi=6},
 [16675]={armor=240,agi=21,sta=9,int=3},
 [16676]={armor=218,agi=14,sta=10,int=10,spi=10},
 [16677]={armor=297,agi=20,sta=20,int=13,spi=6},
 [16678]={armor=315,str=6,agi=26,sta=6,int=10,spi=12},
 [16679]={armor=266,agi=11,sta=17,int=7,spi=7},
 [16682]={armor=58,sta=7,int=14,spi=14,sp=9},
 [16684]={armor=52,sta=8,int=14,spi=14,sp=7},
 [16686]={armor=71,sta=10,int=30,sp=11},
 [16687]={armor=76,sta=12,int=15,spi=21,hitPct=0.9,sp=7},
 [16688]={armor=89,sta=9,int=28,spi=8,sp=12},
 [16689]={armor=64,sta=6,int=22,sp=8},
 [16690]={armor=89,sta=13,int=24,spi=15,heal=20,sd=7},
 [16691]={armor=58,sta=9,int=10,spi=17,heal=11,sd=4},
 [16692]={armor=52,sta=8,int=10,spi=17,heal=15,sd=5},
 [16693]={armor=71,sta=13,int=24,spi=15,heal=20,sd=7},
 [16694]={armor=76,sta=12,int=15,spi=23,heal=24,sd=8},
 [16695]={armor=64,sta=4,int=21,spi=9,heal=11,sd=4},
 [16698]={armor=71,sta=15,int=23,spi=12,sp=14},
 [16699]={armor=76,sta=15,int=14,spi=21,sp=12},
 [16700]={armor=89,sta=20,int=21,spi=10},
 [16701]={armor=64,sta=14,int=15,sp=11},
 [16704]={armor=58,sta=17,int=7,spi=10,sp=9},
 [16705]={armor=52,sta=13,int=9,spi=14,hitPct=1.0},
 [16706]={armor=176,sta=13,int=20,spi=20,heal=11,sd=4},
 [16707]={armor=141,str=6,agi=20,sta=20,spi=13},
 [16708]={armor=127,agi=22,sta=9,hitPct=0.2},
 [16709]={armor=150,agi=25,sta=14,spi=14},
 [16711]={armor=115,agi=21,sta=9,hitPct=0.3},
 [16712]={armor=105,str=9,agi=14,sta=10,spi=11},
 [16715]={armor=115,sta=10,int=9,spi=17,heal=11,sd=4},
 [16717]={armor=105,int=9,spi=21,heal=11,sd=4},
 [16718]={armor=127,sta=9,int=18,spi=8,heal=20,sd=7},
 [16719]={armor=150,str=12,sta=14,int=14,spi=14,heal=24,sd=8},
 [16720]={armor=141,str=6,sta=10,int=20,spi=20,heal=15,sd=5},
 [16721]={armor=176,agi=26,sta=13,spi=12,hitPct=0.8},
 [16722]={armor=261,str=8,agi=5,sta=10,int=7},
 [16724]={armor=386,str=14,sta=9,int=5,spi=14},
 [16726]={armor=657,str=13,sta=21,int=16,spi=8,critPct=0.5},
 [16727]={armor=526,str=14,agi=7,sta=20,int=13,mp5=4},
 [16728]={armor=557,str=20,agi=9,sta=14,int=12,mp5=3},
 [16729]={armor=470,str=9,agi=5,sta=15,int=10,hitPct=0.9},
 [16730]={armor=657,str=15,agi=10,sta=24,spi=12},
 [16731]={armor=526,str=15,agi=9,sta=27},
 [16732]={armor=557,str=23,agi=11,sta=15,spi=4,block=17},
 [16733]={armor=470,str=11,agi=9,sta=17,defense=4},
 [16734]={armor=424,str=9,agi=5,sta=20,defense=2},
 [16737]={armor=386,str=17,agi=3,sta=10,spi=8,defense=4},
 [17707]={sta=10,int=9,heal=15,sd=5},
 [17710]={int=11,mp5=2,heal=116,sd=38},
 [17711]={armor=496,str=20,sta=16},
 [17713]={sta=6,hitPct=1.0,ap=20},
 [17714]={armor=141,sta=6,int=5,ap=28},
 [17715]={armor=63,sta=10,int=19,spi=10,critPct=1.0},
 [17718]={armor=1835,int=10,mp5=4,heal=13,sd=5},
 [17719]={critPct=1.0,sp=60},
 [17728]={armor=105,agi=20,sta=5},
 [17732]={armor=57,int=18,sp=13},
 [17734]={armor=230,sta=3,defense=7},
 [17736]={armor=198,sta=10,int=11,ap=28},
 [17737]={int=8,hitPct=0.8},
 [17739]={armor=37,sta=12},
 [17740]={armor=122,sta=7,int=15,spi=8,sp=23},
 [17741]={armor=73,mp5=8,holy=29,nature=29},
 [17742]={armor=148,agi=25,sta=10},
 [17745]={sta=5,sp=5},
 [17746]={armor=235,str=5,sta=9},
 [17748]={armor=50,int=9,spi=10,heal=18,sd=6},
 [17749]={armor=111,agi=15,sta=9},
 [17750]={armor=41,sta=6},
 [17751]={armor=130,sta=12,int=7,sp=23},
 [17752]={agi=5},
 [17754]={armor=263,agi=20,int=8,spi=10},
 [17755]={armor=40,sta=7,int=10,sp=14},
 [17767]={armor=249,sta=15,ap=36},
 [17780]={sp=62},
 [17943]={armor=40},
 [18043]={armor=112,str=9,sta=17,defense=5},
 [18044]={agi=5,sta=12,spi=3},
 [18047]={armor=251,sta=10},
 [18048]={sta=10,hitPct=1.0,sp=68},
 [18082]={sta=10,int=10,sp=54},
 [18083]={armor=43,sta=10,int=7,mp5=4,heal=18,sd=6},
 [18102]={armor=61,sta=5,int=16,sp=18},
 [18103]={mp5=5,critPct=1.0},
 [18104]={armor=208,str=9,int=11,mp5=8},
 [18301]={sp=9},
 [18302]={str=8,agi=7,sta=7,spi=10},
 [18305]={armor=531,str=22},
 [18306]={armor=52,sta=16,mp5=4,shadow=19},
 [18307]={armor=57,int=9,frost=24},
 [18308]={armor=134,sta=6,int=15,mp5=2},
 [18309]={armor=105,sta=13,int=12,heal=31,sd=10},
 [18310]={agi=5,ap=18},
 [18311]={sta=8,int=18,spi=8,mp5=8,heal=124,sd=41},
 [18312]={armor=617,str=13,sta=20,int=12,sp=15},
 [18313]={armor=493,sta=17},
 [18314]={int=10,mp5=4,hitPct=1.0},
 [18315]={sta=10,defense=7},
 [18316]={int=9,critPct=0.5,sp=15},
 [18317]={int=6,spi=6,critPct=1.0,heal=7,sd=2},
 [18318]={armor=240,sta=14,int=14,heal=20,sd=7},
 [18319]={armor=279,sta=14},
 [18321]={int=5,sp=68},
 [18322]={armor=114,int=8,spi=9,sp=22},
 [18323]={hitPct=1.0,ap=4},
 [18324]={str=23,critPct=1.0},
 [18325]={armor=134,agi=21,sta=14},
 [18326]={armor=386,str=9},
 [18327]={armor=47,int=9,mp5=6,heal=29,sd=10},
 [18328]={armor=42,str=13,sta=8},
 [18345]={int=13},
 [18346]={armor=75,sta=18,sp=23},
 [18347]={agi=11,sta=9},
 [18349]={armor=225,agi=15,spi=13,hitPct=1.0},
 [18350]={armor=43,spi=14,sp=15},
 [18351]={armor=80,defense=5},
 [18352]={armor=2089,block=24},
 [18353]={int=24,armor=110,critPct=1.0,sp=70},
 [18370]={str=10},
 [18371]={mp5=6},
 [18372]={sta=15,shadow=88},
 [18373]={armor=174,sta=10,int=20,spi=6,sp=23},
 [18374]={armor=131,str=11,agi=12,sta=10},
 [18375]={armor=76,agi=10,sta=9,ap=24},
 [18376]={str=7,sta=11,armor=50},
 [18377]={armor=109,str=7,agi=8,sta=10,int=9,defense=7},
 [18378]={armor=320,agi=6,sta=16,int=16,spi=10,sp=18},
 [18379]={armor=251,sta=18,int=9,ap=22},
 [18380]={armor=566,str=15,sta=20,int=9,critPct=1.0},
 [18381]={agi=15,defense=7},
 [18382]={armor=44},
 [18383]={armor=80,sta=14,defense=7},
 [18384]={armor=485,str=17,sta=10,int=9,defense=7},
 [18385]={armor=88,sta=11,int=13,spi=5,sp=27},
 [18386]={armor=76,int=20,mp5=7,heal=37,sd=12},
 [18387]={armor=53,sta=9,int=16,critPct=1.0},
 [18389]={armor=44,sta=7,int=14,heal=20,sd=7},
 [18390]={armor=150,sta=12,spi=19,critPct=1.0,heal=29,sd=10},
 [18391]={armor=98,sta=9,int=18,heal=31,sd=10},
 [18392]={agi=3},
 [18393]={armor=202,agi=13,sta=9,int=6,critPct=1.0},
 [18394]={armor=160,sta=17,ap=10},
 [18395]={sta=7,int=12,spi=8,heal=15,sd=5},
 [18396]={sp=72},
 [18397]={int=10,spi=7,sp=7},
 [18425]={sta=10,spi=6},
 [18450]={armor=77,int=17,fire=26},
 [18451]={armor=70,sta=13,ap=22},
 [18458]={armor=141,int=10,sp=12},
 [18459]={armor=249,int=10,heal=22,sd=7},
 [18460]={str=8},
 [18462]={str=8,sta=7},
 [18463]={sta=5,ap=16},
 [18464]={str=8,sta=12},
 [18483]={mp5=2},
 [18484]={ap=20},
 [18485]={armor=2089,sta=7,int=14,hitPct=1.0},
 [18490]={armor=139,sta=12,int=15,spi=9,critPct=1.0,heal=24,sd=8},
 [18493]={armor=470,str=15,sta=12,spi=5,defense=7},
 [18494]={armor=266,sta=10,int=10,spi=10,sp=18},
 [18496]={armor=43,int=10,critPct=1.0},
 [18497]={armor=37,sta=6,int=10,spi=6,sp=12},
 [18498]={str=5,sta=11},
 [18502]={sta=23,ap=24},
 [18503]={armor=130,str=16,sta=16,defense=10},
 [18505]={armor=98,sta=15,critPct=1.0},
 [18507]={armor=60,sta=12,int=12,spi=11,heal=26,sd=9},
 [18520]={critPct=1.0,ap=50},
 [18521]={armor=100,str=17,sta=7},
 [18522]={str=14,sta=13},
 [18523]={sta=14,heal=29,sd=10},
 [18524]={armor=324,agi=14,sta=21,int=13,critPct=1.0},
 [18525]={armor=77,sta=8,int=10,spi=5,heal=22,sd=7},
 [18526]={armor=73,sta=12,int=16,spi=11,critPct=1.0},
 [18527]={armor=231,sta=10,int=10,spi=10,heal=33,sd=11},
 [18680]={agi=11},
 [18681]={armor=65,sta=4,int=16,sp=20},
 [18682]={armor=150,sta=20,int=8,spi=9,heal=44,sd=15},
 [18683]={str=8,sta=12},
 [18684]={int=7},
 [18686]={armor=274,agi=19,sta=9,int=12},
 [18689]={armor=70,str=12,sta=11},
 [18690]={armor=180,sta=20},
 [18691]={sta=9,int=8,shadow=20},
 [18692]={armor=424,str=11,sta=11,int=11,sp=11},
 [18693]={armor=55,sta=12,int=12,spi=9,frost=17},
 [18694]={armor=251,sta=20,ap=14},
 [18695]={sta=6,int=16},
 [18696]={armor=2121,sta=8,block=23,sp=6},
 [18716]={armor=118,agi=13,sta=13,defense=3},
 [18721]={armor=202,sta=8,int=8,spi=6,sp=23},
 [18722]={armor=404,str=22,hitPct=0.5},
 [18723]={sta=8,spi=7,heal=33,sd=11},
 [18725]={critPct=1.0,ap=56},
 [18726]={armor=73,sta=15,defense=7},
 [18727]={armor=68,sta=8,int=10,spi=10,sp=30},
 [18728]={sta=15,shadow=11},
 [18729]={sta=4},
 [18730]={armor=53,int=15,mp5=3,sp=11},
 [18734]={armor=44,str=9,sta=12,hitPct=0.3},
 [18735]={armor=60,sta=19,int=11,shadow=17},
 [18737]={agi=13,sta=5},
 [18738]={agi=5,sta=9},
 [18739]={armor=557,sta=20,int=20,mp5=5,holy=7},
 [18740]={armor=49,sta=11,int=12,spi=11,sp=12},
 [18754]={armor=283,str=12,sta=12,defense=3},
 [18755]={agi=4,sta=4},
 [18756]={armor=2121,str=18,sta=5},
 [18757]={armor=66,sta=16,mp5=5,fire=17},
 [18758]={ap=24},
 [18759]={sta=30,ap=28},
 [18761]={int=7,sp=9},
 [19507]={armor=46,int=13,heal=22,sd=7},
 [19508]={armor=55,sta=6,ap=20},
 [19509]={armor=90,sta=14},
 [22204]={armor=74,str=9,agi=10,sta=10},
 [22207]={armor=199,agi=15,sta=14,int=6},
 [22208]={str=13,sta=14,int=12,sp=20},
 [22212]={armor=250,agi=13,sta=17,int=6},
 [22223]={armor=469,str=15,sta=14,int=11,sp=14},
 [22225]={armor=69,sta=12,int=15,sp=18},
 [22231]={armor=60,sta=11,int=18,hitPct=1.0,sp=4},
 [22232]={armor=202,agi=21,mp5=2,hitPct=1.0},
 [22234]={armor=57,sta=5,int=11,mp5=4,heal=26,sd=9},
 [22240]={armor=218,sta=10,int=10,hitPct=1.0,sp=11},
 [22241]={armor=122,str=11,agi=17,sta=7},
 [22242]={armor=187,str=8,agi=7,sta=8,int=8,sp=11},
 [22245]={armor=55,sta=8,int=9,spi=14,heal=20,sd=7},
 [22247]={armor=61,sta=10,int=12,spi=12,heal=24,sd=8},
 [22253]={sta=8,int=7,sp=18},
 [22257]={sta=8,int=8,spi=6,heal=15,sd=5},
 [22266]={int=5,fire=81},
 [22267]={armor=73,spi=13,hitPct=1.0,sp=33},
 [22269]={armor=45,agi=16,sta=9},
 [22270]={armor=397,str=11,sta=10,int=10,defense=3,sp=7},
 [22271]={armor=142,sta=15,int=15,mp5=4,sp=16},
 [22275]={armor=112,sta=8,int=18,heal=20,sd=7},
 [22302]={armor=130,sta=24,int=15,sp=11},
 [22311]={armor=90,sta=17,int=11,hitPct=1.0},
 [22313]={armor=70,sta=14,int=8,hitPct=0.5},
 [22335]={sta=21,int=21,hitPct=1.0,sp=72},
 [22336]={armor=2153,sta=7,sp=18},
 [22337]={armor=45,str=17,sta=8},
 [22339]={sta=7,hitPct=1.0,sp=13},
 [22340]={agi=10,hitPct=1.0},
 [22342]={armor=78,sta=16,int=16,shadow=34},
 [22343]={armor=231,sta=13,int=10,ap=36},
 [22394]={sta=15,int=15,spi=22,heal=135,sd=45},
 [22403]={sta=7,int=8,hitPct=1.0,sp=9},
 [22404]={sta=12,ap=16},
 [22405]={armor=65,sta=11,int=12,spi=12,heal=20,sd=7},
 [22406]={spi=12,mp5=12,heal=131,sd=43},
 [22407]={armor=139,sta=14,int=14,spi=12,sp=23},
 [22408]={sta=5,sp=11},
 [22409]={armor=176,sta=14,int=12,spi=11,critPct=1.0,sp=15},
 [22410]={armor=60,agi=20,sta=10,int=6},
 [22411]={armor=534,str=15,sta=23,hitPct=1.5},
 [22412]={armor=67,sta=11,int=18,sp=15},
 [22433]={sta=10,critPct=1.0,sp=11},
 [23125]={sp=22},
 [270227]={spi=5},
 [270228]={dps=11.88,sp=18,heal=18},
 [270229]={armor=122,str=5},
 [270230]={armor=100,sta=7},
 [270231]={armor=51,agi=5,spi=5},
 [270256]={dps=12.29,str=4},
 [270260]={armor=72,agi=4,sta=7},
 [270261]={armor=35,spi=4,sp=8},
 [271095]={dps=7.94,int=4,sp=18,heal=18},
 [271096]={armor=15,sp=3},
 [271097]={armor=17,agi=3,spi=4},
 [271098]={armor=178,sta=6},
 [271201]={armor=104,str=3,sta=7},
 [271202]={armor=37,agi=4,sp=5},
 [271203]={dps=17.5,agi=9,spi=5},
 [271204]={dps=13.61,sta=5},
 [271205]={armor=184,str=8},
 [271206]={armor=37,spi=9},
 [271207]={armor=35,sta=5},
 [271208]={armor=119,str=6,int=6},
 [271209]={armor=164,str=4,agi=9},
 [271210]={armor=22,spi=5,sp=6},
 [271211]={armor=131,str=7,sta=5},
 [271212]={armor=89,agi=7,spi=9},
 [271213]={armor=547,str=5},
 [271214]={armor=29,sta=7,sp=5,heal=10},
 [271215]={dps=15.14},
 [271216]={dps=9.62,sp=24,heal=24},
 [271217]={dps=18.19},
 [271218]={dps=14.62,spi=5},
 [272996]={spi=4,heal=33,sd=11},
 [272998]={ap=6},
 [273003]={spi=4},
 [273005]={armor=17,sta=3},
 [273007]={armor=56,spi=5,ap=4},
 [273022]={armor=92,str=6,sta=14},
 [273023]={armor=124,str=9,int=9},
 [273024]={armor=33,sta=9,spi=6,sp=7},
 [273025]={armor=152,str=7,sta=7,int=6},
 [273026]={armor=105,agi=9,int=15},
 [273027]={sta=4,int=4,sp=8},
 [273028]={armor=171,sta=12},
 [273029]={dps=16.6,agi=6},
 [273030]={sp=6},
 [273031]={sta=4,spi=7,sp=3,heal=6},
 [273032]={str=5,spi=6},
 [273033]={dps=15.43,ap=8},
 [273034]={armor=31,sta=7,int=7},
 [273035]={armor=225,str=12,sta=8},
 [273036]={armor=21,str=6,sp=5},
 [273037]={dps=28.83,agi=10},
 [273038]={armor=110,agi=9,sta=7,int=13},
 [273039]={armor=28,int=10,sp=7},
 [273040]={dps=20.69,sta=14,sp=36,heal=36},
 [273041]={armor=61,agi=9,sta=6},
 [273042]={armor=157,str=7,int=7},
 [273043]={dps=31.18,int=4,mp5=2},
 [273044]={armor=49,int=15,sp=9},
 [273045]={armor=24,spi=7,ap=12},
 [273046]={dps=27.86},
 [273047]={armor=81,agi=9,sta=6},
 [273048]={armor=199,str=12},
 [273049]={int=6,ap=12},
 [273051]={armor=38,int=9},
 [273052]={int=2,spi=8,sp=4,heal=7},
 [273053]={dps=14.38,sta=5,sp=36,heal=36},
 [273054]={armor=68,agi=9,spi=8},
 [273055]={armor=718,str=5,sta=5},
 [273084]={armor=20},
 [273088]={str=1,agi=1,sta=1,int=1,spi=1},
 [273089]={armor=22,mp5=3},
 [273137]={sta=3,heal=10,sd=3},
 [273289]={armor=35,str=4,sta=6,heal=18,sd=6},
 [273293]={armor=82,sta=5},
 [273297]={sta=4,armor=20},
 [273298]={spi=1},
 [273456]={agi=2,ap=6},
 [273457]={int=2,spi=2},
 [273637]={sp=28},
 [273643]={mp5=2},
 [273645]={armor=35},
 [273646]={armor=143,str=8},
 [273647]={armor=84,str=5,agi=10},
 [273804]={armor=72,spi=9,ap=10},
 [273805]={armor=96,sta=8,defense=4,ap=14},
 [273806]={sta=6,sp=6},
 [273807]={armor=57,str=8},
 [273808]={armor=20,heal=9,sd=3},
 [273809]={str=4,ap=8},
 [273810]={armor=136,str=4,sta=10},
 [273811]={armor=661,str=6,sp=7},
 [273817]={sta=10},
 [273824]={armor=65,agi=6,sta=7},
 [273825]={armor=24,mp5=3,heal=9,sd=3},
 [273827]={sp=34},
 [273839]={sta=5},
 [273841]={sp=12},
 [273842]={armor=145,str=5,sta=7},
 [273843]={agi=2,sta=4},
 [273846]={armor=123,str=8,block=6},
 [274042]={armor=62,spi=7,ap=16},
 [274043]={armor=738,spi=9,nature=14},
 [274068]={sta=6,spi=6,ap=10},
 [274149]={armor=24,spi=6,sp=7},
 [274152]={spi=6},
 [274155]={armor=84,spi=14,heal=13,sd=4},
 [274158]={sta=11,mp5=5,sp=34},
 [274159]={armor=68,ap=18},
 [274160]={str=4,armor=40},
 [274161]={armor=202,sta=11,spi=8},
 [274290]={armor=738,sta=6,heal=13,sd=5},
 [274291]={armor=193,str=7,sta=8},
 [274292]={sta=4,ap=4},
 [274293]={ap=8},
 [274294]={armor=35,int=9,heal=13,sd=5},
 [274295]={heal=18,sd=6},
 [274380]={armor=27,agi=9},
 [274381]={spi=20,hitPct=1.0,frost=59},
 [274385]={sta=10,defense=3,ap=6},
 [274425]={sp=6},
 [274428]={armor=471,str=5,sta=10},
 [274430]={int=12,heal=94,sd=31},
 [274431]={sta=13,mp5=8,nature=64},
 [274432]={sta=19,armor=180,heal=105,sd=35},
 [274638]={armor=213,int=7,spi=11,sp=15},
 [274639]={armor=284,int=6,spi=16,ap=34},
 [274641]={mp5=6},
 [274642]={sta=13,defense=3},
 [274643]={sta=6,ap=12},
 [274644]={armor=235,sta=17,int=8,ap=26},
 [274645]={armor=34,sta=9},
 [274651]={armor=509,str=13},
 [274652]={armor=1676,mp5=3,sp=14},
 [274653]={armor=163,str=11,spi=12,heal=16,sd=6},
 [274657]={armor=124,sta=11,spi=12,sp=22},
 [274658]={sta=10,sp=54},
 [274659]={armor=281,sta=7,mp5=6,heal=18,sd=6},
 [274660]={armor=213,str=6,sta=12,spi=12},
 [274995]={dps=29.8,str=6,sta=9},
 [274996]={armor=202,agi=10,sta=15},
 [274997]={armor=152,sta=15,sp=12},
 [274998]={dps=20.3,sta=9,int=5,sp=52},
 [275000]={sta=9},
 [275004]={agi=4,sta=12,sp=5},
 [275005]={armor=490,str=10,sta=10},
 [275864]={armor=1739,sta=10,defense=5},
 [276734]={agi=11,sta=9},
 [276736]={armor=136,sta=8,sp=10},
 [276741]={armor=115,sta=13,ap=28},
 [276742]={armor=313,str=12,sta=15},
 [280009]={sta=10,spi=8},
 [280011]={armor=50,int=12,spi=14},
 [280015]={sta=11,spi=9},
 [280023]={dps=40,int=19,sp=72},
 [280024]={armor=575,str=18,sta=22},
 [280025]={armor=78,sta=19,sp=22},
 [284715]={str=4,sta=5},
 [286429]={armor=37,str=8,spi=9,sp=9,heal=26},
 [286430]={dps=30.3,str=7,sta=5},
 [286646]={ap=12},
}


local masks={
    WARRIOR="0 1 2 3 4 5 6 7 8 10 13 15 16 18",PALADIN="0 1 4 5 6 7 8",
    HUNTER="0 1 2 3 6 7 8 10 13 15 16 18",ROGUE="0 2 3 4 7 13 15 16 18",
    DRUID="4 5 6 10 13 15",SHAMAN="0 1 4 5 10 13 15",PRIEST="4 10 15 19",
    MAGE="7 10 15 19",WARLOCK="7 10 15 19"
}
local armor={WARRIOR=4,PALADIN=4,HUNTER=3,SHAMAN=3,ROGUE=2,DRUID=2,PRIEST=1,MAGE=1,WARLOCK=1}
local armorType={Cloth=1,Leather=2,Mail=3,Plate=4}
local weapons={Axe=0,Axes=0,Bow=2,Bows=2,Gun=3,Guns=3,Mace=4,Maces=4,Polearm=6,Polearms=6,Sword=7,Swords=7,
    Staff=10,Staves=10,["Fist Weapon"]=13,["Fist Weapons"]=13,Dagger=15,Daggers=15,Thrown=16,Crossbow=18,Crossbows=18,Wand=19,Wands=19}
local labels={Head=1,Neck=2,Shoulder=3,Chest=5,Waist=6,Legs=7,Feet=8,Wrist=9,Hands=10,Finger=11,
    Trinket=13,Back=15,["Back slot"]=15,["Held In Off-hand"]=17,Shield=17,["Off Hand Shield"]=17}
local slotMap={HEAD=1,NECK=2,SHOULDER=3,CHEST=5,ROBE=5,WAIST=6,LEGS=7,FEET=8,WRIST=9,HAND=10,
    FINGER=11,TRINKET=13,CLOAK=15,WEAPON=16,WEAPONMAINHAND=16,["2HWEAPON"]=16,WEAPONOFFHAND=17,
    HOLDABLE=17,SHIELD=17,RANGED=18,RANGEDRIGHT=18,THROWN=18,RELIC=18}
local function kind(id)
    local _,_,_,loc,_,cl,sub=(C.GetItemInfoInstant or GetItemInfoInstant)(id)
    return loc,cl,sub
end
local function instant(v)
    if C.GetItemInfoInstant or GetItemInfoInstant then return G.read(kind,v.id) end
end
local function classification(v)
    local txt=v.slot
    if type(txt)~="string" then return end
    local slot=labels[txt]
    if slot then return slot,4,txt:find("Shield") and 6 or 0 end
    local a,b=txt:match("^(%a+) (%a+)$")
    if a and (armorType[a] or armorType[b]) then return labels[a] or labels[b],4,armorType[a] or armorType[b] end
    if txt:find("^Relic ") then return 18,4,({Libram=7,Idol=8,Totem=9})[b] end
    local key=txt:gsub("^Two%-Handed? ",""):gsub("^One%-Handed? ",""):gsub("^Two%-Hand ",""):gsub("^One%-Hand ",""):gsub("^Main Hand ",""):gsub("^Ranged ","")
    if key=="Thrown Thrown" then key="Thrown" end
    local sub=weapons[key]
    if not sub then return end
    if txt:find("^Two") and (sub==0 or sub==4 or sub==7) then sub=sub+1 end
    local ranged=sub==2 or sub==3 or sub==16 or sub==18 or sub==19
    return ranged and 18 or 16,2,sub,sub==1 or sub==5 or sub==6 or sub==8 or sub==10
end
local function itemSlot(v)
    local loc,cl,sub=instant(v)
    if loc and loc~="" then
        return slotMap[loc:gsub("^INVTYPE_","")],cl,sub,loc=="INVTYPE_2HWEAPON",loc
    end
    return classification(v)
end
local function allowed(cls,level,slot,cl,sub,loc)
    if not slot or not armor[cls] then return false end
    if slot==17 and (cl==2 or loc=="INVTYPE_WEAPONOFFHAND") then
        if not ((cls=="ROGUE" and level>=10) or ((cls=="WARRIOR" or cls=="HUNTER") and level>=20)) then return false end
    end
    if cl==2 then
        if sub==6 and level<20 then return false end
        return sub and (" "..masks[cls].." "):find(" "..sub.." ",1,true)~=nil
    elseif cl==4 then
        if sub==6 then return cls=="WARRIOR" or cls=="PALADIN" or cls=="SHAMAN" end
        if slot==18 then return ({[7]="PALADIN",[8]="DRUID",[9]="SHAMAN"})[sub]==cls end
        if slot==15 or slot==2 or slot==11 or slot==13 or slot==17 then return true end
        local limit=armor[cls]
        if level<40 and limit>=3 then limit=limit-1 end
        return sub and sub>=1 and sub<=limit
    end
    return slot==2 or slot==11 or slot==13 or slot==15
end

local statTag={STRENGTH="str",AGILITY="agi",STAMINA="sta",INTELLECT="int",SPIRIT="spi",
 SPELL_POWER="sp",SPELL_DAMAGE_DONE="sd",SPELL_HEALING_DONE="heal",MANA_REGENERATION="mp5",MANA_REGEN="mp5",
 ATTACK_POWER="ap",RANGED_ATTACK_POWER="rap",DPS="dps",CRIT_RATING="crit",HIT_RATING="hit",
 ARMOR="armor",EXTRA_ARMOR="armor",DEFENSE_SKILL_RATING="defense",DODGE_RATING="dodge",PARRY_RATING="parry",BLOCK_VALUE="block",
 FIRE_SPELL_DAMAGE="fire",NATURE_SPELL_DAMAGE="nature",FROST_SPELL_DAMAGE="frost",SHADOW_SPELL_DAMAGE="shadow",ARCANE_SPELL_DAMAGE="arcane"}
local weights={
    Healer={int=1,spi=.7,sp=1,heal=.76,mp5=3,sta=.15,crit=.5,critPct=5},
    Caster={int=.6,spi=.25,sp=1,sd=1,mp5=1,sta=.15,crit=.65,hit=.9,critPct=6,hitPct=9},
    Ranged={agi=1,int=.2,ap=.48,rap=.48,crit=.8,hit=1,critPct=8,hitPct=10,sta=.15},
    Melee={str=1,agi=.8,ap=.5,crit=.8,hit=1,critPct=8,hitPct=10,sta=.2},
    Tank={str=.4,agi=.7,sta=1,armor=.04,defense=1,dodge=1,parry=1,block=.6,hit=.3}
}
local function profileWeights(c,p)
    local w={}
    for k,v in pairs(weights[p.role] or {}) do w[k]=v end
    local n=p.name
    if n=="Shadow" or c.class=="WARLOCK" then w.shadow=.95 end
    if n=="Fire" or n=="Frostfire" or n=="Arcane Fire" or n=="Destruction" then w.fire=.95 end
    if n=="Frost" or n=="Frostfire" then w.frost=.95 end
    if n=="Balance" or n=="Elemental" then w.nature=.9 end
    if n=="Balance" or n=="Arcane" or n=="Arcane Fire" then w.arcane=.9 end
    if p.role=="Melee" and (c.class=="HUNTER" or c.class=="ROGUE") then w.str=.5;w.agi=1 end
    return w
end
local function score(ctx,v,slot)
    if not v then return 0 end
    local token=v.link or "item:"..v.id
    local cache=ctx.scores[token]
    if cache then return cache[1],cache[2],cache[3] end
    local native={}
    local live=C.GetItemStats or GetItemStats
    if live and (v.link or not C.IsItemDataCachedByID or G.read(C.IsItemDataCachedByID,v.id)) then
        local t=G.read(live,token)
        if type(t)=="table" then
            for k,n in pairs(t) do
                if type(k)=="string" and type(n)=="number" and not (issecretvalue and issecretvalue(n)) then
                    local stat=statTag[k:gsub("^ITEM_MOD_",""):gsub("_SHORT$","")]
                    if stat then native[stat]=n end
                end
            end
        end
    end
    local fallback=false
    for k,n in pairs(hints[v.id] or {}) do
        if native[k]==nil and not (k=="critPct" and native.crit or k=="hitPct" and native.hit or k=="sp" and (native.heal or native.sd)) then
            native[k]=n;fallback=true
        end
    end
    local sum,max,summary=0,0,nil
    local weapon=(slot==16 and ctx.c.class~="DRUID" and (ctx.role=="Melee" or ctx.role=="Tank")) or
        (slot==18 and (ctx.role=="Ranged" or ctx.c.class=="PRIEST" or ctx.c.class=="MAGE" or ctx.c.class=="WARLOCK"))
    for k,n in pairs(native) do
        local factor=ctx.w[k] or 0
        if k=="dps" and weapon then factor=ctx.role=="Ranged" and 4 or 2 end
        sum=sum+factor*n
        local offschool=(native.str or native.agi or native.ap) and k=="spi" and not (native.int or native.sp or native.heal or native.sd)
        if not offschool and factor*n>max and (ctx.role=="Tank" or k~="sta") then
            max=factor*n
            summary=tostring(n).." "..(k=="critPct" and "% crit" or k=="hitPct" and "% hit" or k:upper())
        end
    end
    if not next(native) then sum=nil end
    ctx.scores[token]={sum,summary,fallback or (weapon and not native.dps)}
    return sum,summary,fallback or (weapon and not native.dps)
end
local function compare(ctx,v,slot,two)
    local worn=ctx.inv.worn
    local value,detail,partial=score(ctx,v,slot)
    if slot==11 or slot==13 then
        local a=score(ctx,worn[slot],slot)
        local b=score(ctx,worn[slot+1],slot+1)
        if not worn[slot+1] or (a and b and b<a) then slot=slot+1 end
    end
    local old=worn[slot]
    local prior,_,estimated=score(ctx,old,slot)
    local replace=old and G.title(old) or (ctx.c.gear and "Empty slot" or "Gear unknown")
    if slot==17 and ctx.two then
        replace=G.title(worn[16]).." (two-handed)"
        prior=nil;partial=true
    elseif two and worn[17] then
        local second=score(ctx,worn[17],17)
        prior=prior and second and prior+second
        replace=replace.." + "..G.title(worn[17])
        partial=true
    end
    local delta=value and prior and ctx.c.gear and (value-prior)
    return slot,delta,detail,replace,partial or estimated,old
end
local function append(ctx,v,slot,source,tag,scoreValue,details,d)
    local r={name=v.name or G.title(v),id=v.id,quality=v.quality,link=v.link or "item:"..v.id,
        kind=G.labels[slot],note=source,value=tag,extra=details,keywords=table.concat({v.name or "",d and d.name or "",v.id}," "),priority=scoreValue}
    r.action=function(mouse)
        if mouse=="RightButton" and d and ns.Navigate then return ns.Navigate(16,3,d) end
        local ok,err=G.pin(ctx.c,v.id)
        if ns.Planner then ns.Planner.message=ok and ("Tracking  •  "..r.name) or err end
    end
    ctx.rows[#ctx.rows+1]=r
end

local function information(v)
    local _,_,quality,_,level=G.read(C.GetItemInfo or GetItemInfo,v.id)
    local a=G.sources()[v.id]
    return level or (a and a.item.level),quality,a
end
local function blocked(ctx,v)
    -- Tooltip restrictions describe the logged-in character only.
    if not ctx.active then return false end
    if G.read(C.IsEquippableItem or IsEquippableItem,v.id)==false then return true end
    local t=G.read(C_TooltipInfo and C_TooltipInfo.GetHyperlink,v.link or ("item:"..v.id))
    if t and t.lines then
        for _,line in ipairs(t.lines) do
            for _,color in ipairs({line.leftColor or {},line.rightColor or {}}) do
                if type(color.r)=="number" and type(color.g)=="number" and color.r>.85 and color.g<.33 then return true end
            end
        end
    end
    return false
end
local function handState(ctx)
    local main=ctx.inv.worn[16]
    if not main then return false end
    local _,_,_,two=itemSlot(main)
    if two then return true end
    local a=G.sources()[main.id]
    local target=ctx.plan.items[16]
    if target and target.id==main.id and target.twoHand then return true end
    if a then local _,_,_,isTwo=classification(a.item);return isTwo end
end
local function physicalCheck(ctx,v,slot,two)
    local x,delta,detail,replace,partial,old=compare(ctx,v,slot,two)
    local extra="Compare with  •  "..replace
    if detail then extra=extra.."\nRelevant stat  •  "..detail end
    if slot==17 and ctx.two then extra=extra.."\nRequires switching to a one-handed weapon."
    elseif slot==16 and ctx.two and not two then extra=extra.."\nConsider the new off-hand as well." end
    extra=extra.."\n"..(partial and "Partial stats. " or "").."Role weights omit procs and set bonuses. Check the tooltip."
    return x,delta,detail,extra,old
end
local function now(ctx)
    local checked={}
    for _,pair in ipairs({{"bags","Bags"},{"bank","Bank"}}) do
        for _,v in ipairs(ctx.c[pair[1]] or {}) do
            local key=v.link or v.id
            local held=ctx.inv.quantities[v.id]
            if not checked[key] and (not held or held.gear==0) then
                checked[key]=true
                local target=ctx.m.targets[v.id]
                local slot,cl,sub,two,loc=itemSlot(v)
                local a=G.sources()[v.id]
                if not slot and a then slot,cl,sub,two=classification(a.item) end
                if slot or target then
                    local need,_,source=information(v)
                    local fits=allowed(ctx.c.class,ctx.level,slot,cl,sub,loc)
                    if not slot and target and not loc then
                        for _,i in ipairs(G.slots) do
                            local g=ctx.plan.items[i]
                            if g and g.id==v.id then slot=i;two=g.twoHand;break end
                        end
                        if slot then fits=true;need=need or 60 end
                    end
                    if not need and target and ctx.level==60 then need=60 end
                    if slot and fits and need and need<=ctx.level and not (ctx.two and slot==17) then
                        local x,delta,detail,extra,old=physicalCheck(ctx,v,slot,two)
                        local gain=delta and delta>0
                        if (target or (detail and (gain or (ctx.c.gear and not old)))) and not blocked(ctx,v) then
                            if old then extra=extra.."\n"..G.delta(old,v) end
                            local position=pair[2].."  •  "..tostring(v.bag or "?").."/"..tostring(v.slot or "?")
                            local action=target==true and "Plan target" or target=="alt" and "Alternate" or
                                not old and "Empty slot" or "Compare"
                            local priority=(target==true and 3000 or target and 1000 or 0)+(not old and 500 or 0)+(delta or 0)
                            if not ctx.active then extra=extra.."\nSaved character. Confirm proficiency and restrictions after login." end
                            append(ctx,v,x,position.."  •  "..(detail or "Check tooltip").."  vs  "..(old and G.title(old) or "—"),action,
                                priority,extra.."\nClick to track this item.",source and source.dungeon)
                        end
                    end
                end
            end
        end
    end
end
local function dungeonCandidates(ctx,soon)
    local seen={}
    local level=ctx.level
    local ceiling=soon and math.min(60,level+5) or level
    local zone=(ctx.c.zone or ""):lower()
    local route={}
    for _,d in ipairs(ns.LootData or {}) do
        if not d.raid and d.min and d.max and d.min<=ceiling and d.max>=level and
           not (d.name=="Ragefire Chasm" and ctx.c.faction=="Alliance") and
           not (d.name=="The Stockade" and ctx.c.faction=="Horde") then
            local name=d.name:lower()
            local localInstance=zone~="" and (zone==name or name:find(zone..":",1,true)==1)
            local area=zone~="" and zone==(d.zone or ""):lower()
            route[#route+1]={d=d,rank=localInstance and 6000 or area and 3200 or 0}
        end
    end
    table.sort(route,function(a,b)
        if a.rank==b.rank then return a.d.name<b.d.name end
        return a.rank>b.rank
    end)
    for _,region in ipairs(route) do
            local d=region.d
            for _,b in ipairs(d.bosses) do
                for _,v in ipairs(b.items) do
                    local req=v.level and math.max(d.min,v.level)
                    if req and req<=ceiling and (not soon or req>level) and not seen[v.id] and not ctx.inv.quantities[v.id] then
                        local slot,cl,sub,two=classification(v)
                        if not slot then slot,cl,sub,two=itemSlot(v) end
                        if allowed(ctx.c.class,math.max(level,req),slot,cl,sub) then
                            local x,delta,detail,replace,partial,old=compare(ctx,v,slot,two)
                            local ranked=ctx.m.targets[v.id]
                            local needsPair=(slot==17 and ctx.two) or (slot==16 and ctx.two and not two)
                            local eligible=ranked or (detail and (not delta or delta>0 or needsPair))
                            local gain=delta and delta>0 and not needsPair
                            if eligible then
                                local priority=region.rank+(ranked==true and 1500 or ranked and 1000 or 0)
                                    +(not old and ctx.c.gear and not needsPair and 200 or 0)
                                    +(gain and 100 or 0)+math.min(90,math.max(0,delta or 0))
                                    +.1*(v.level or 0)-(b.extra and 12 or 0)-(needsPair and 20 or 0)
                                local detailLine="Compare with  •  "..replace.."\nRequires level "..v.level..". Dungeon route "..d.min.."–"..d.max.."."
                                if needsPair then
                                    detailLine=detailLine.."\nRequires a new main-hand and off-hand combination."
                                end
                                if detail then detailLine=detailLine.."\nRelevant stat  •  "..detail end
                                detailLine=detailLine.."\nPartial item stats. Verify with the game tooltip.\nClick to track. Right-click for dungeon drops."
                                local short=ranked==true and "Target" or ranked and "Alternate" or detail or "Review"
                                if soon then short="Lv "..req.."  •  "..short end
                                local source=d.name.."  •  "..b.name
                                if needsPair then source=source.."  •  Check both hands" end
                                append(ctx,v,x,source,short,priority,detailLine,d)
                                seen[v.id]=true
                            end
                        end
                    end
                end
            end
    end
end
local function goals(ctx)
    for _,slot in ipairs(G.slots) do
        local r=ctx.m.slots[slot]
        local v=r.target
        if v and r.state~="Equipped" then
            local a=G.sources()[v.id]
            local info=(v.source or "Selected set").."\nCompare with  •  "..G.title(r.worn)
            if v.enchant then info=info.."\nEnchant  •  "..v.enchant end
            if v.cost then info=info.."\nCost  •  "..v.cost.." Reals" end
            info=info.."\nClick to track."..(a and " Right-click for dungeon drops." or "")
            append(ctx,v,slot,G.source(v),r.state,(r.owned and 200 or 0)+(not r.worn and 100 or 0)-slot,info,a and a.dungeon)
        end
    end
end
function ns.UpgradeRows(c,mode)
    local p,automatic=G.upgradeProfile(c)
    local ctx={c=c,level=c.level or 0,plan=automatic and p or G.plan(c),inv=G.inventory(c),scores={},rows={}}
    ctx.active=ForeverAccountBookDB and ForeverAccountBookDB.characters and ns.key and ForeverAccountBookDB.characters[ns.key]==c
    if not p then return {},"Select a supported class and profile.","No gear profile for this class." end
    ctx.role=p.role;ctx.w=profileWeights(c,p)
    ctx.two=handState(ctx)
    ctx.m=G.compare(c,ctx.plan)
    local note,empty=(automatic and p.name or ("Plan only  •  "..p.name)).."   •   ",nil
    if mode==1 then
        if not ctx.c.gear then return {},"Scan the character outside combat.","Equipment scan unavailable." end
        now(ctx)
        note=note.."Estimates only. Verify tooltips."..(not c.bank and " Visit bank to include storage." or " Click to track.")
        empty="No owned upgrades found yet. Try Dungeons or scan again after items load."
    elseif mode==2 or mode==3 then
        dungeonCandidates(ctx,mode==3)
        note=note.."Click to track. Right-click for drops. Check requirements."
        empty=mode==3 and (ctx.level==60 and "Level cap reached. See At 60." or "No nearby drops for the next five levels.") or "No level-matched dungeon suggestions yet."
    else
        goals(ctx)
        note=ctx.plan.name.."  /  "..ctx.plan.phase.."   •   "..ctx.m.equipped.." of "..ctx.m.total.." equipped. Click to track."
        empty=ctx.m.total==0 and "Select a plan with equipment targets." or "All targets equipped."
    end
    table.sort(ctx.rows,function(a,b)
        if a.priority~=b.priority then return a.priority>b.priority end
        if a.id~=b.id then return a.id<b.id end
        return a.note<b.note
    end)
    return ctx.rows,note,empty
end

