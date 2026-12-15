-- Forever AccountBook • suggested comparisons, never an equip action.
local _,ns=...
local G=ns.Gear
local C=C_Item or {}
-- Static, partial Forever leveling stats for uncached drops. See docs/Upgrades.md.
-- An unknown random suffix cannot produce a definitive score from fixed stats.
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
    local key=txt:gsub("^Two%-Handed ",""):gsub("^One%-Handed ",""):gsub("^Two%-Hand ",""):gsub("^One%-Hand ",""):gsub("^Main Hand ",""):gsub("^Ranged ","")
    if key=="Thrown Thrown" then key="Thrown" end
    local sub=weapons[key]
    if not sub then return end
    if (txt:find("^Two") or txt:find("Two%-Hand")) and (sub==0 or sub==4 or sub==7) then sub=sub+1 end
    local ranged=sub==2 or sub==3 or sub==16 or sub==18 or sub==19
    return ranged and 18 or 16,2,sub,sub==1 or sub==5 or sub==6 or sub==8 or sub==10
end
local function number(x)
    if type(x)=="number" and not (issecretvalue and issecretvalue(x)) and x==x and math.abs(x)<1e15 then return x end
end
local function permitsDual(cls,level)
    return (cls=="ROGUE" and level>=10) or ((cls=="WARRIOR" or cls=="HUNTER") and level>=20)
end
local function allowed(cls,level,slot,cl,sub,loc)
    if not slot or not G.labels[slot] or not armor[cls] then return false end
    if slot==17 and (cl==2 or loc=="INVTYPE_WEAPONOFFHAND") and not permitsDual(cls,level) then return false end
    if cl==2 then
        if sub==6 and level<20 then return false end
        if sub==nil then return false end
        return (" "..masks[cls].." "):find(" "..sub.." ",1,true)~=nil
    elseif cl==4 then
        if sub==6 or loc=="INVTYPE_SHIELD" then return cls=="WARRIOR" or cls=="PALADIN" or cls=="SHAMAN" end
        if slot==18 then return ({[7]="PALADIN",[8]="DRUID",[9]="SHAMAN"})[sub]==cls end
        if slot==15 or slot==2 or (slot>=11 and slot<=14) or slot==17 then return true end
        local limit=armor[cls]
        if level<40 and limit>=3 then limit=limit-1 end
        return sub and sub>=1 and sub<=limit
    end
    if loc=="INVTYPE_SHIELD" then return cls=="WARRIOR" or cls=="PALADIN" or cls=="SHAMAN" end
    return cl==nil -- Slot-only records are approximate and get an explicit restriction notice.
end
local function catalog(id)
    if ns.CatalogByID then return ns.CatalogByID(id) end
end
local function paired(slot)
    return slot==12 and 11 or slot==14 and 13 or slot
end
local function classify(v,inventory,meta)
    local loc,cl,sub
    if inventory then loc,cl,sub=instant(v) end
    loc=loc or v.invType or meta and meta.invType
    cl=cl or v.classID or meta and meta.classID
    sub=sub or v.subClassID or meta and meta.subClassID
    local two=v.twoHand or meta and meta.twoHand or false
    local slot
    if type(loc)=="string" and loc~="" then
        slot=slotMap[loc:gsub("^INVTYPE_","")]
        two=two or loc=="INVTYPE_2HWEAPON"
        if loc=="INVTYPE_NON_EQUIP_IGNORE" then return end
    end
    if not slot and not inventory and type(v.slot)=="number" then slot=paired(v.slot) end
    if not slot and meta and type(meta.slot)=="number" then slot=paired(meta.slot) end
    local ref=not inventory and type(v.slot)=="string" and v or meta
    if (not slot or not cl or sub==nil) and ref and type(ref.slot)=="string" then
        local s,a,b,t=classification(ref)
        slot=slot or s;cl=cl or a;sub=sub or b;two=two or t
    end
    if not slot or cl==nil then
        local more=G.sources()[v.id]
        if more then
            local s,a,b,t=classification(more.item)
            slot=slot or s;cl=cl or a;sub=sub or b;two=two or t
        end
    end
    if cl==2 and (sub==1 or sub==5 or sub==6 or sub==8 or sub==10) then two=true end
    if not loc and type(v.slot)=="string" and (v.slot:find("^One%-Hand") or v.slot:match("^[A-Za-z]+s$") and cl==2 and slot==16 and not two) then
        loc="INVTYPE_WEAPON"
    end
    return slot,cl,sub,two,loc
end
local function requirements(ctx,v)
    if not v then return true end
    local class=v.class
    if type(class)=="string" and masks[class] and class~=ctx.c.class then return false end
    if type(v.classes)=="table" and next(v.classes) then
        local hit=v.classes[ctx.c.class]
        for _,token in ipairs(v.classes) do if token==ctx.c.class then hit=true end end
        if not hit then return false end
    end
    local side=v.side or v.faction
    if (side=="Horde" or side=="Alliance") and ctx.c.faction and side~=ctx.c.faction then return false end
    if v.requiresProfession and ctx.c.skills then
        local ok=false
        for _,p in ipairs(ctx.c.skills) do
            if p.name==v.requiresProfession and (p.rank or 0)>=(v.skillRank or 0) then ok=true end
        end
        if not ok then return false end
    end
    return v.usable~=false
end
local function blocked(ctx,v)
    -- Native equippability and red tooltip lines describe only the logged-in character.
    if not ctx.active then return false end
    if G.read(C.IsEquippableItem or IsEquippableItem,v.id)==false then return true end
    local t=G.read(C_TooltipInfo and C_TooltipInfo.GetHyperlink,v.link or "item:"..v.id)
    if t and t.lines then
        for _,line in ipairs(t.lines) do
            for _,color in ipairs({line.leftColor or {},line.rightColor or {}}) do
                if number(color.r) and number(color.g) and color.r>.85 and color.g<.33 then return true end
            end
        end
    end
    return false
end

-- Weight controls store absolute per-character overrides. Zero is an intentional weight.
ns.WeightKeys={"sp","heal","sd","int","spi","mp5","sta","str","agi","ap","rap","dps","crit","hit","haste","armor","defense","dodge","parry","block","shadow","fire","frost","nature","arcane","holy","health","mana","critPct","hitPct","expertise","penetration","resilience"}
local order=ns.WeightKeys
local names={sp="Spell power",heal="Healing",sd="Spell damage",int="Intellect",spi="Spirit",mp5="Mana / 5s",
    sta="Stamina",str="Strength",agi="Agility",ap="Attack power",rap="Ranged AP",dps="Weapon DPS",
    crit="Crit rating",hit="Hit rating",haste="Haste rating",armor="Armor",defense="Defense",dodge="Dodge",
    parry="Parry",block="Block",shadow="Shadow",fire="Fire",frost="Frost",nature="Nature",arcane="Arcane",
    holy="Holy",health="Health",mana="Mana",critPct="Crit %",hitPct="Hit %",expertise="Expertise",
    penetration="Penetration",resilience="Resilience"}
ns.StatLabels=names
local statTag={STRENGTH="str",AGILITY="agi",STAMINA="sta",INTELLECT="int",SPIRIT="spi",
 SPELL_POWER="sp",SPELL_DAMAGE_DONE="sd",SPELL_HEALING_DONE="heal",MANA_REGENERATION="mp5",MANA_REGEN="mp5",
 ATTACK_POWER="ap",RANGED_ATTACK_POWER="rap",DPS="dps",DAMAGE_PER_SECOND="dps",CRIT_RATING="crit",HIT_RATING="hit",
 ARMOR="armor",EXTRA_ARMOR="armor",DEFENSE_SKILL_RATING="defense",DODGE_RATING="dodge",PARRY_RATING="parry",
 BLOCK_VALUE="block",BLOCK_RATING="block",HASTE_RATING="haste",HEALTH="health",MANA="mana",EXPERTISE_RATING="expertise",
 SPELL_PENETRATION="penetration",RESILIENCE_RATING="resilience",CRIT_SPELL_RATING="crit",HIT_SPELL_RATING="hit",
 FIRE_SPELL_DAMAGE="fire",NATURE_SPELL_DAMAGE="nature",FROST_SPELL_DAMAGE="frost",SHADOW_SPELL_DAMAGE="shadow",
 ARCANE_SPELL_DAMAGE="arcane",HOLY_SPELL_DAMAGE="holy",SPELL_DAMAGE_DONE_FIRE="fire",SPELL_DAMAGE_DONE_SHADOW="shadow",
 SPELL_DAMAGE_DONE_FROST="frost",SPELL_DAMAGE_DONE_NATURE="nature",SPELL_DAMAGE_DONE_ARCANE="arcane",SPELL_DAMAGE_DONE_HOLY="holy"}
local weights={
    Healer={int=1,spi=.7,sp=1,heal=.76,mp5=3,sta=.15,crit=.5,critPct=5,mana=.06,haste=.65},
    Caster={int=.6,spi=.25,sp=1,sd=1,mp5=1,sta=.15,crit=.65,hit=.9,critPct=6,hitPct=9,mana=.025,haste=.75,penetration=.12},
    Ranged={agi=1,int=.2,ap=.48,rap=.48,crit=.8,hit=1,critPct=8,hitPct=10,sta=.15,haste=.7,dps=4},
    Melee={str=1,agi=.8,ap=.5,crit=.8,hit=1,critPct=8,hitPct=10,sta=.2,haste=.8,expertise=.9,dps=2},
    Tank={str=.4,agi=.7,sta=1,armor=.04,defense=1,dodge=1,parry=1,block=.6,hit=.3,dps=1.25,health=.09,expertise=.35}
}
local function style(c,p,custom)
    local role,n=p.role,p.name
    local mode=c.bookStyle or "Auto"
    if mode=="Healing" then role="Healer"
    elseif mode=="Tank" then role="Tank"
    elseif mode=="Damage" then
        if role=="Healer" then role=c.class=="PALADIN" and "Melee" or "Caster"
        elseif role=="Tank" then role="Melee" end
    end
    local w={}
    for k,v in pairs(weights[role] or {}) do w[k]=v end
    if role=="Caster" or (role=="Healer" and mode=="Solo") then
        if n=="Shadow" or c.class=="WARLOCK" then w.shadow=.95 end
        if n=="Fire" or n=="Frostfire" or n=="Arcane Fire" or n=="Destruction" then w.fire=.95 end
        if n=="Frost" or n=="Frostfire" then w.frost=.95 end
        if n=="Balance" or n=="Elemental" then w.nature=.9 end
        if n=="Balance" or n=="Arcane" or n=="Arcane Fire" then w.arcane=.9 end
        if c.class=="PRIEST" or c.class=="PALADIN" then w.holy=.85 end
    end
    if role=="Melee" and (c.class=="HUNTER" or c.class=="ROGUE") then w.str=.5;w.agi=1 end
    if c.class=="DRUID" then w.dps=nil;w.parry=nil;w.block=nil end
    if c.class=="MAGE" or c.class=="PRIEST" or c.class=="WARLOCK" then
        -- Auto wand attacks matter for questing, much less for endgame casting.
        local level=c.level or 1
        w.dps=mode=="Healing" and 0 or mode=="Solo" and 1.5 or level>=60 and .05 or level>=40 and .25 or .5
    end
    if mode=="Solo" then
        w.sta=.65;w.health=.05;w.spi=math.max(.5,w.spi or 0)
        if role=="Healer" then w.sd=1;w.heal=.4;w.shadow=.8 end
        if w.dps then w.dps=w.dps*1.3 end
    elseif mode=="Mana" then
        w.int=1.5;w.spi=1.2;w.mp5=4;w.mana=.11
    elseif mode=="Survival" then
        w.sta=1.8;w.health=.16;w.armor=.075;w.dodge=1;w.defense=.9
    elseif mode=="PvP" then
        w.sta=1.35;w.health=.1;w.resilience=1.7;w.penetration=.6
        w.hit=.35;w.hitPct=3.5
    end
    if custom and type(c.bookWeights)=="table" then
        for k,v in pairs(c.bookWeights) do
            if names[k] and number(v) and v>=0 and v<=100 then w[k]=v end
        end
    end
    return w,role
end
function ns.OriginalWeight(c,key)
    local p=G.upgradeProfile(c)
    if not p then return 0 end
    local w=style(c,p,false)
    return w[key] or 0
end

local function fmt(n)
    local s=string.format("%.2f",n):gsub("%.?0+$","")
    return s=="-0" and "0" or s
end
local function sign(n) return (n>0 and "+" or "")..fmt(n) end
local function money(n)
    return string.format("%dg %ds %dc",math.floor(n/10000),math.floor(n/100)%100,n%100)
end
local function label(k)
    if k=="dps" then return "DPS" end
    if k=="sp" or k=="sd" or k=="ap" or k=="mp5" or k=="rap" then return k:upper() end
    if k=="critPct" then return "% crit" elseif k=="hitPct" then return "% hit" end
    return names[k] or k
end
ns.StatLabel=label
-- Collapse spell-only and physical-only stats into the corresponding role
-- channel. General spell power, bonus healing and school damage are separate.
local casterTags={spellHit="hit",spellCrit="crit",spellCritPct="critPct",spellHitPct="hitPct"}
local physicalTags={meleeHit="hit",meleeCrit="crit",meleeCritPct="critPct",meleeHitPct="hitPct"}
local function mergeStats(out,t,caster)
    if type(t)~="table" then return end
    for k,n in pairs(t) do
        if number(n) and type(k)=="string" then
            local key=k
            if not names[k] then
                if k:sub(1,5)=="ITEM_" then key=statTag[k:gsub("^ITEM_MOD_",""):gsub("_SHORT$","")]
                elseif caster then key=casterTags[k]
                else key=physicalTags[k] end
            end
            if key then out[key]=(out[key] or 0)+n end
        end
    end
    if out.sp and out.sp==out.sd then out.sd=nil end
    if out.sp and out.sp==out.heal then out.heal=nil end
    if out.heal and out.heal==out.sd and not out.sp then
        out.sp=out.sd;out.sd=nil;out.heal=nil
    end
end
-- The two published 71427 comparisons do not establish these caster weapon
-- bonuses consistently. Never request an entire catalog from the game.
local verifySpellBonus={
    [228166]=true,[278209]=true,[278221]=true,[278229]=true,
    [278551]=true,[278664]=true,[278668]=true,
}
local function readStats(ctx,v,meta,physical)
    local data={}
    if physical or (verifySpellBonus[v.id] and G.read(C.IsItemDataCachedByID,v.id)) then
        local fn=C.GetItemStats or GetItemStats
        if fn then mergeStats(data,G.read(fn,v.link or "item:"..v.id),ctx.caster) end
    end
    local native=next(data)~=nil
    local raw=v.stats
    if type(raw)~="table" or not next(raw) then raw=meta and meta.stats end
    local source=raw and "Catalog" or "Atlas"
    if type(raw)~="table" or not next(raw) then raw=hints[v.id];source="Atlas" end
    if raw then
        if native then
            local fallback={}
            mergeStats(fallback,raw,ctx.caster)
            for k,n in pairs(fallback) do
                local overlap=(k=="critPct" and data.crit) or (k=="hitPct" and data.hit) or
                    (k=="crit" and data.critPct) or (k=="hit" and data.hitPct) or
                    (k=="sp" and (data.heal or data.sd)) or ((k=="sd" or k=="heal") and data.sp)
                if not data[k] and not overlap then data[k]=n end
            end
        else mergeStats(data,raw,ctx.caster) end
    end
    return data,native and "Game" or (next(data) and source or "Unknown")
end
local function weaponScore(ctx,slot)
    if not ctx.w.dps or ctx.w.dps==0 then return false end
    if ctx.c.bookWeights and number(ctx.c.bookWeights.dps) then return slot==16 or slot==17 or slot==18 end
    if slot==18 then
        return ctx.role=="Ranged" or ctx.c.class=="PRIEST" or ctx.c.class=="MAGE" or ctx.c.class=="WARLOCK"
    end
    return (slot==16 or slot==17) and ctx.c.class~="DRUID" and (ctx.role=="Melee" or ctx.role=="Tank")
end
local function evaluate(ctx,v,meta,slot,physical)
    local stats,source=readStats(ctx,v,meta,physical)
    local weapon=weaponScore(ctx,slot)
    local value,max,summary=0,0,nil
    local dpsFactor=weapon and ctx.w.dps*(slot==17 and .5 or 1) or 0
    local count=0
    for k,n in pairs(stats) do
        local factor=k=="dps" and dpsFactor or ctx.w[k] or 0
        local step=factor*n
        value=value+step
        if n~=0 then count=count+1 end
        local secondary=ctx.role~="Tank" and ctx.c.bookStyle~="Survival" and ctx.c.bookStyle~="PvP" and not (ctx.c.bookWeights and ctx.c.bookWeights[k])
        local weak=secondary and (k=="sta" or k=="armor" or k=="health" or
            k=="spi" and (stats.str or stats.ap or stats.agi) and not (stats.int or stats.sp or stats.heal))
        if not weak and step>0 and (step>max or (step==max and summary and k<summary)) then max=step;summary=k end
    end
    local title=summary and (fmt(stats[summary]).." "..label(summary))
    local partial=weapon and not stats.dps and (slot~=17 or v.classID==2 or (meta and meta.classID==2) or
        (v.invType=="INVTYPE_WEAPON" or v.invType=="INVTYPE_WEAPONOFFHAND"))
    local random=v.random or (meta and meta.random)
    if random and source~="Game" then value=nil;title=nil end
    local pendingSpell=verifySpellBonus[v.id] and ctx.caster and
        not (stats.sp or (stats.sd and stats.heal))
    if count==0 or pendingSpell then value=nil end
    return {points=value,stats=stats,source=source,summary=title,partial=partial,random=random,item=v,
        pendingSpell=pendingSpell,
        dpsFactor=ctx.explain and dpsFactor or nil}
end
local blank={points=0,stats={},source="Empty"}
local unknown={stats={},source="Unknown"}
-- Client limits are per item or shared across a category. Keep lookups scoped
-- to one comparison pass so a later item-data load can fill in missing limits.
local function limits(ctx,id)
    ctx.limits=ctx.limits or {}
    if ctx.limits[id] then return ctx.limits[id] end
    local unique,_,limit,group=G.read(C.GetItemUniquenessByID,id)
    local info={unique=unique}
    if number(group) and group>0 and number(limit) and limit>0 then info.group=group;info.limit=limit end
    ctx.limits[id]=info
    return info
end
-- Evaluate one slot in isolation. The lab subtracts the entire old outfit only
-- once, so the two-hand replacement logic in previous() must not run here.
function ns.LoadoutEvaluator(c)
    local p=G.upgradeProfile(c)
    local ctx={c=c,level=c.level or 0,active=ns.Journey.player()==c}
    ctx.w,ctx.role=style(c,p or {name="",role="Unknown"},true)
    ctx.caster=ctx.role=="Caster" or ctx.role=="Healer"
    return function(v,slot,check)
        local meta=catalog(v.id)
        local base,cl,sub,two,loc=classify(v,true,meta)
        slot=slot or base
        local a=evaluate(ctx,v,meta,slot,true)
        a.two=two;a.slot=base;a.loc=loc
        local info=limits(ctx,v.id)
        a.unique=info.unique or v.unique or (meta and meta.unique) or false
        a.group=info.group;a.limit=info.limit
        if not check then return a end
        if not p then a.error="Choose a supported class."
        elseif not base or not cl then a.unknown="Slot or equipment type unavailable."
        elseif paired(slot)~=paired(base) and not (slot==17 and base==16 and loc=="INVTYPE_WEAPON" and not two) then
            a.error="This belongs in "..(G.labels[base] or "another slot").."."
        elseif not allowed(c.class,60,slot,cl,sub,loc) or not requirements(ctx,v) or not requirements(ctx,meta) then
            a.error="Class, faction, profession or equipment restrictions."
        else
            local _,_,_,_,req=G.read(C.GetItemInfo or GetItemInfo,v.id)
            local src=G.sources()[v.id]
            local need=number(req) or number(v.requiredLevel) or (meta and number(meta.requiredLevel))
                or (src and number(src.item.level)) or number(v.level)
            if not need then a.unknown="Required level unavailable." end
            local min=math.max(need or 0,number(v.level) or 0)
            for _,boundary in ipairs({0,10,20,40,60}) do
                if allowed(c.class,boundary,slot,cl,sub,loc) then min=math.max(min,boundary);break end
            end
            a.level=min
            if min>60 then a.error="Above level 60."
            elseif min>ctx.level then a.future=true
            elseif v.source=="Owned" and blocked(ctx,v) then a.error="Check the red tooltip requirements."
            elseif meta and meta.requiresProfession and not c.skills then a.unknown="Profession scan missing." end
        end
        return a
    end,ctx.w,p
end
local function equipped(ctx,slot)
    if ctx.old[slot] then return ctx.old[slot] end
    local item=ctx.inv.worn[slot]
    if not item then
        if ctx.c.gear then return blank end
        return unknown
    end
    local data=evaluate(ctx,item,catalog(item.id),slot,true)
    data.name=item.name or G.title(item)
    ctx.old[slot]=data
    return data
end
local function combine(a,b)
    local sum={stats={},partial=a.partial or b.partial,random=a.random or b.random,
        pendingSpell=a.pendingSpell or b.pendingSpell,
        source=a.source==b.source and a.source or a.source.." + "..b.source}
    if a.points and b.points then sum.points=a.points+b.points end
    for k,n in pairs(a.stats) do sum.stats[k]=n end
    for k,n in pairs(b.stats) do sum.stats[k]=(sum.stats[k] or 0)+n end
    sum.name=(a.name or "Empty").." + "..(b.name or "Empty")
    if a.dpsFactor or b.dpsFactor then sum.hands={a,b} end
    return sum
end
local function selectedSlot(ctx,slot,loc,two)
    local pick=ctx.slot
    if pick then
        if paired(pick)==paired(slot) then return pick end
        if pick==17 and slot==16 and loc=="INVTYPE_WEAPON" and not two and permitsDual(ctx.c.class,ctx.level) then return 17 end
        return
    end
    if slot==11 or slot==13 then
        local a,b=equipped(ctx,slot),equipped(ctx,slot+1)
        if a==blank then return slot end
        if b==blank or (a.points and b.points and b.points<a.points) then return slot+1 end
    end
    return slot
end
local function previous(ctx,slot,two)
    local old=equipped(ctx,slot)
    if ctx.two and slot==17 then return equipped(ctx,16),"Needs a one-handed main hand before equipping an off-hand." end
    if ctx.two and slot==16 and not two then return old,"Compare a one-hand and off-hand pair before replacing your two-handed weapon." end
    if two and ctx.inv.worn[17] then
        if not ctx.both then ctx.both=combine(old,equipped(ctx,17)) end
        return ctx.both
    end
    return old
end
local function details(a,b,reason)
    if reason then return "Compare both hands as a pair" end
    if not b.points then return "Item stats unavailable" end
    if not a.points then return "Equipped stats unavailable" end
    local parts={}
    for _,k in ipairs(order) do
        local diff=(b.stats[k] or 0)-(a.stats[k] or 0)
        if math.abs(diff)>=.005 then parts[#parts+1]=sign(diff).." "..label(k) end
    end
    return #parts>0 and table.concat(parts,"  •  ") or "No change in recorded stats"
end
local function verdict(old,fresh,reason,goal,future,unsure)
    local gain,percent
    if old.points and fresh.points and not reason then
        gain=fresh.points-old.points
        if math.abs(gain)<.005 then gain=0 end
        if old.points>0 and not (fresh.partial or old.partial or fresh.random or old.random or unsure) then
            percent=gain*100/old.points
        end
    end
    local name="Compare"
    if future then name="Future"
    elseif reason or old.partial or fresh.partial or unsure then name="Compare"
    elseif gain==nil then name=goal==true and "Target" or "Compare"
    elseif gain>0 then name="Upgrade"
    elseif gain<0 then name="Downgrade"
    else name="Sidegrade" end
    return name,gain,percent
end
local function choose(ctx,item,slot,two,source,where,rank,opts)
    local own=source=="Owned"
    if ctx.project then
        local _,cl,sub,_,loc=classify(item,own,opts.meta)
        local level=source=="Raid" and 60 or opts.level
        -- Reuse the class rules for minimum training levels, including dual wield.
        if not level then return end
        if not allowed(ctx.c.class,level,slot,cl,sub,loc) then
            for _,boundary in ipairs({10,20,40}) do
                if boundary>level and allowed(ctx.c.class,boundary,slot,cl,sub,loc) then level=boundary;break end
            end
        end
        if level<=ctx.c.level or level>ctx.level or not allowed(ctx.c.class,level,slot,cl,sub,loc) then return end
        opts.level=level
    end
    local target=ctx.m.targets[item.id]
    local old,pair=previous(ctx,slot,two)
    local fresh=evaluate(ctx,item,opts.meta,slot,own)
    local result,gain,percent=verdict(old,fresh,pair,target,opts.future,opts.unknown)
    local allSlot=ctx.slot and ctx.mode==5
    local relevant=target or fresh.summary
    if not opts.plan and not allSlot then
        if not relevant then return end
        if not target and not pair and gain and gain<=0 then return end
        if not target and own and (not gain or gain<=0) then return end
        if not target and pair and own and ctx.mode==1 then return end
    end
    if own and not opts.plan and blocked(ctx,item) then return end
    local diff=details(old,fresh,pair)
    local replaces=old.name or (ctx.c.gear and "Empty slot" or "Gear unknown")
    if ctx.two and slot==17 then replaces=replaces.." (two-handed)" end
    local extra={"Compare with  •  "..replaces}
    if pair then extra[#extra+1]=pair end
    if gain then
        local line=fmt(old.points).." to "..fmt(fresh.points).."  •  "..sign(gain).." weighted points"
        if percent then line=line.." ("..sign(percent).."%)" end
        extra[#extra+1]=line
    end
    extra[#extra+1]=diff
    if fresh.summary then extra[#extra+1]="Item highlight  •  "..fresh.summary end
    if opts.extra and opts.extra~="" then extra[#extra+1]=opts.extra:gsub("^\n","") end
    if opts.price then extra[#extra+1]="Price  •  "..money(opts.price) end
    if own and ctx.project then extra[#extra+1]="Check training and restrictions at the projected level."
    elseif own and not ctx.active then extra[#extra+1]="Offline character. Verify training and restrictions on login." end
    if opts.unknown then extra[#extra+1]="Check armor type, proficiency and requirements before buying." end
    if old.partial or fresh.partial then extra[#extra+1]="Weapon DPS unavailable. Compare both weapon tooltips." end
    if fresh.pendingSpell or old.pendingSpell then
        extra[#extra+1]="Spell bonus unverified. Inspect the item tooltip, then reopen the comparison."
    end
    if fresh.random or old.random then extra[#extra+1]="Random bonuses vary by item." end
    extra[#extra+1]=old.source.." to "..fresh.source.."  •  Estimate excludes procs and set bonuses."
    local d=opts.dungeon
    if ctx.mode~=5 then extra[#extra+1]=d and "Click to track. Right-click for drops." or "Click to track." end
    local value=opts.value or fresh.summary or "Review"
    if ctx.mode==5 then value=gain and (sign(gain).." pts") or result end
    if opts.future then value="Lv "..opts.level.."  •  "..value end
    if pair then where=where.."  •  Check both hands" end
    if own and not opts.plan then
        where=where.."  •  "..(fresh.summary or "Check tooltip").."  vs  "..replaces
        if ctx.mode==1 then
            value=target==true and "Plan target" or target=="alt" and "Alternate" or old==blank and "Empty slot" or "Compare"
        end
    end
    local priority=rank
    if not opts.plan then
        priority=priority
            +(target==true and 1500 or target and 1000 or 0)
            +(old==blank and 220 or 0)+(pair and -20 or 0)+(gain and gain>0 and 100 or 0)
            +math.max(-90,math.min(90,gain or 0))
        if ctx.mode==5 then
            priority=(result=="Upgrade" and 10000 or result=="Sidegrade" and 1000 or result=="Downgrade" and -1000 or 2000)
                +math.min(900,math.max(-900,gain or 0))+(target and .05 or 0)+(own and .1 or 0)
        end
    end
    local id,character=item.id,ctx.c
    local meta=opts.meta
    local title=item.name or meta and meta.name or "Item #"..id
    local row={id=id,name=title,quality=item.quality or meta and meta.quality,icon=item.icon or meta and meta.icon,link=item.link or "item:"..id,
        kind=G.labels[slot],note=where,value=value,priority=priority,extra=table.concat(extra,"\n"),
        keywords=source.." "..result.." "..id,source=source,slot=slot,verdict=result,delta=diff,replaces=replaces,
        gain=gain,percent=percent,score=fresh.points,oldScore=old.points,level=opts.level,price=opts.price,
        requiresMainHand=ctx.two and slot==17 or nil,
        twoHand=two and true or false,comparisonStats=ctx.slot and ctx.mode==5 and fresh.points and fresh.stats or nil,
        isTarget=target,location=where,questID=item.questID,storage=opts.storage}
    if ctx.explain then
        row.explanation={old=old,fresh=fresh,pair=pair,unknown=opts.unknown,dungeon=d,projected=ctx.project}
    end
    row.action=function(mouse)
        if mouse=="RightButton" and d and ns.Navigate then return ns.Navigate(16,3,d) end
        local ok,err=G.pin(character,id)
        if ns.Planner then ns.Planner.message=ok and ("Tracking  •  "..title) or err end
    end
    ctx.rows[#ctx.rows+1]=row
    return true
end

local function wanted(ctx,source)
    return not ctx.filter or ctx.filter==source
end
local function pairedCopy(ctx,id,slot,unique)
    local q=ctx.inv.quantities[id]
    if not q then return true end
    if unique or q.gear~=1 or not ctx.slot then return false end
    if q.bank>0 or q.bags>0 then return false end
    if not (slot==11 or slot==12 or slot==13 or slot==14) then return false end
    local occupied=ctx.inv.worn[ctx.slot]
    return not occupied or occupied.id~=id
end
local alternate={[11]=12,[12]=11,[13]=14,[14]=13}
local function legalSlot(ctx,v,meta,slot,two)
    if not slot then return end
    local rule=limits(ctx,v.id)
    local unique=rule.unique or v.unique or (meta and meta.unique)
    if not unique and not rule.group then return slot end
    local function fits(target)
        local count,max=1,rule.limit
        for _,n in ipairs(G.slots) do
            local old=ctx.inv.worn[n]
            local replaced=n==target or (target==16 and two and n==17) or (target==17 and ctx.two and n==16)
            if old and not replaced then
                if unique and old.id==v.id then return false end
                if rule.group then
                    local other=limits(ctx,old.id)
                    if rule.group==other.group then
                        count=count+1;max=math.min(max,other.limit)
                        if count>max then return false end
                    end
                end
            end
        end
        return true
    end
    if fits(slot) then return slot end
    -- The weaker ring or trinket may be impossible to replace. Recompute the
    -- gain against the other position only when the user did not force a slot.
    if not ctx.slot and alternate[slot] and fits(alternate[slot]) then return alternate[slot] end
end
local function now(ctx)
    if not wanted(ctx,"Owned") or not ctx.c.gear then return end
    local checked={}
    for _,pair in ipairs({{"bags","Bags"},{"bank","Bank"}}) do
        for _,v in ipairs(ctx.c[pair[1]] or {}) do
            local key=v.link or v.id
            if not checked[key] then
                checked[key]=true
                local meta=catalog(v.id)
                local slot,cl,sub,two,loc=classify(v,true,meta)
                if not slot and not loc and ctx.m.targets[v.id]==true then
                    for _,s in ipairs(G.slots) do
                        local target=ctx.plan.items[s]
                        if target and target.id==v.id then slot=s;two=target.twoHand;break end
                    end
                end
                if slot and requirements(ctx,v) and requirements(ctx,meta) then
                    slot=legalSlot(ctx,v,meta,selectedSlot(ctx,slot,loc,two),two)
                    local q=ctx.inv.quantities[v.id]
                    local worn=slot and ctx.inv.worn[slot]
                    local pairedDuplicate=slot and (slot==11 or slot==12 or slot==13 or slot==14)
                        and not (v.unique or (meta and meta.unique)) and q.gear==1 and (not worn or worn.id~=v.id)
                    local changedLink=worn and worn.id==v.id and v.link and worn.link and worn.link~=v.link
                    if slot and (q.gear==0 or pairedDuplicate or changedLink) and allowed(ctx.c.class,ctx.level,slot,cl,sub,loc)
                          and not (ctx.mode==1 and slot==17 and ctx.two) then
                        local _,_,_,_,level=G.read(C.GetItemInfo or GetItemInfo,v.id)
                        local source=G.sources()[v.id]
                        local need=number(level) or number(v.level) or (meta and number(meta.requiredLevel or meta.level)) or (source and source.item.level)
                        if not need and ctx.m.targets[v.id] and ctx.level==60 then need=60 end
                        if need and need<=ctx.level then
                            local location=pair[2].."  •  "..tostring(v.bag or "?").."/"..tostring(v.slot or "?")
                            local note=pair[1]=="bank" and "Last recorded in your personal bank." or nil
                            choose(ctx,v,slot,two,"Owned",location,0,{meta=meta,extra=note,level=need,storage=pair[1],
                                dungeon=source and source.dungeon,unknown=not cl})
                        end
                    end
                end
            end
        end
    end
end

local function canUse(ctx,v,meta,req)
    local s,cl,sub,two,loc=classify(v,false,meta)
    if not s then return end
    local slot=selectedSlot(ctx,s,loc,two)
    if not slot or not allowed(ctx.c.class,math.max(ctx.level,req),slot,cl,sub,loc) then return end
    if not pairedCopy(ctx,v.id,slot,v.unique or (meta and meta.unique)) then return end
    if not requirements(ctx,v) or not requirements(ctx,meta) then return end
    if C.GetItemUniquenessByID then
        slot=legalSlot(ctx,v,meta,slot,two)
        if not slot then return end
    end
    return slot,two,not cl
end
local function dungeonCandidates(ctx,soon)
    if not wanted(ctx,"Dungeon") then return end
    local seen={}
    local level=ctx.level
    local ceiling=soon and math.min(60,level+5) or level
    local zone=(ctx.c.zone or ""):lower()
    local route={}
    for _,d in ipairs(ns.LootData or {}) do
        if not d.raid and d.min and d.max and d.min<=ceiling and (ctx.mode==5 or d.max>=level) and
           not (d.name=="Ragefire Chasm" and ctx.c.faction=="Alliance") and
           not (d.name=="The Stockade" and ctx.c.faction=="Horde") then
            local name=d.name:lower()
            local here=zone~="" and (zone==name or name:find(zone..":",1,true)==1)
            local area=zone~="" and zone==(d.zone or ""):lower()
            route[#route+1]={d=d,rank=here and 6000 or area and 3200 or 0}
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
                if not seen[v.id] then
                    local meta=catalog(v.id)
                    local itemLevel=v.level or meta and meta.level
                    local req=itemLevel and math.max(d.min,itemLevel)
                    if req and req<=ceiling and (not soon or req>level) then
                        local slot,two,uncertain=canUse(ctx,v,meta,req)
                        if slot then
                            local note="Requires level "..itemLevel..". Dungeon route "..d.min.."–"..d.max.."."
                            local rank=region.rank+.1*req-(b.extra and 12 or 0)
                            local target=ctx.m.targets[v.id]
                            local entry={meta=meta,extra=note,level=req,dungeon=d,future=soon,unknown=uncertain,
                                value=target==true and "Target" or target and "Alternate" or nil}
                            local visible=choose(ctx,v,slot,two,"Dungeon",d.name.."  •  "..b.name,rank,entry)
                            if visible then seen[v.id]=true end
                        end
                    end
                end
            end
        end
    end
end
local function sourceRows(ctx)
    if ctx.filter=="Dungeon" or ctx.filter=="Owned" then return end
    local fn=ns.SourceItems or ns.CatalogItems
    if not fn then return end
    local seen={}
    for _,v in ipairs(fn(ctx.c,ctx.level,ctx.slot,ctx.filter) or {}) do
        if v.id and v.source and wanted(ctx,v.source) and v.source~="Dungeon" and v.source~="Owned" then
            local req=number(v.level)
            if req and req<=ctx.level and (v.source~="Raid" or ctx.level>=60) then
                local meta
                if not v.classID or not v.stats or not v.slot or v.unique==nil then meta=catalog(v.id) end
                local slot,two,uncertain=canUse(ctx,v,meta,req)
                if slot then
                    local bucket=seen[v.source]
                    if not bucket then bucket={};seen[v.source]=bucket end
                    local key=(v.random and (v.key or v.link)) or (v.questID and v.id.."@"..v.questID) or v.id
                    local prev=bucket[key]
                    if not prev or (v.price and (not prev.price or v.price<prev.price)) then
                        local where=v.where or v.source
                        local extra=v.extra or ""
                        if number(v.cost) and not extra:find("Real",1,true) then extra=extra.."\nCost  •  "..v.cost.." Reals" end
                        if v.profession and not where:find(v.profession,1,true) then extra=extra.."\n"..v.profession end
                        if v.binds=="pickup" then extra=extra.."\nBinds when picked up." end
                        local opts={meta=meta,price=number(v.price),extra=extra,level=req,unknown=uncertain}
                        local a=G.sources()[v.id]
                        if a then opts.dungeon=a.dungeon end
                        if choose(ctx,v,slot,two,v.source,where,0,opts) then
                            if prev then
                                ctx.rows[prev.index]=table.remove(ctx.rows)
                            end
                            bucket[key]={price=v.price,index=prev and prev.index or #ctx.rows}
                        end
                    end
                end
            end
        end
    end
end
local function sourceKind(v,a,meta)
    if a then return a.dungeon.raid and "Raid" or "Dungeon" end
    if meta and meta.source then return meta.source end
    local s=v.source or ""
    if v.cost or s:find("Pix Xizzix") then return "Vendor" end
    if s:find("Tier 1") then return "Raid" end
    if s:find("Quest") or s:find("Tier 0.5",1,true) then return "Quest" end
    if s:find("Tailoring") or s:find("Leatherworking") or s:find("Blacksmith") or s:find("Engineering") then return "Craft" end
    if s:find("Exalted") then return "Reputation" end
    return "World"
end
local function goals(ctx)
    for _,slot in ipairs(G.slots) do
        local r=ctx.m.slots[slot]
        local v=r.target
        if v and r.state~="Equipped" and (not ctx.slot or slot==ctx.slot) then
            local a=G.sources()[v.id]
            local meta=catalog(v.id)
            local source=r.owned and "Owned" or sourceKind(v,a,meta)
            if wanted(ctx,source) then
                local info=v.source or "Selected set"
                if v.enchant then info=info.."\nEnchant  •  "..v.enchant end
                if v.cost then info=info.."\nCost  •  "..v.cost.." Reals" end
                local priority=(r.owned and 200 or 0)+(not r.worn and 100 or 0)-slot
                local level=meta and meta.level or a and a.item.level or 60
                choose(ctx,v,slot,v.twoHand or (meta and meta.twoHand),source,G.source(v),priority,{meta=meta,level=level,
                    extra=info,plan=true,value=r.state,dungeon=a and a.dungeon})
            end
        end
    end
end
local function orderRows(a,b)
    if a.priority~=b.priority then return a.priority>b.priority end
    if a.id~=b.id then return a.id<b.id end
    if a.source~=b.source then return a.source<b.source end
    return a.note<b.note
end
local function handState(ctx)
    local main=ctx.inv.worn[16]
    if not main then return false end
    local _,_,_,two=classify(main,true,catalog(main.id))
    if two then return true end
    local t=ctx.plan.items[16]
    return t and t.id==main.id and t.twoHand or false
end
function ns.UpgradeRows(c,mode,slot,source,ceiling,trace)
    local p,automatic=G.upgradeProfile(c)
    -- Upgrade details may preview a saved profile without changing the
    -- character's talents, current gear plan, or any other caller's ranking.
    if trace and trace.saved then p=G.profile(c);automatic=false end
    -- Preview only a registered build for this class. Keep the real character
    -- as the subject for training, ownership and live equipment restrictions.
    if trace and trace.preview then
        for _,v in ipairs((ns.BisData or {})[c.class] or {}) do
            if v==trace.preview then p=v;automatic=true;break end
        end
    end
    if not p then return {},"Select a supported class and profile.","No gear profile for this class." end
    if not slot or slot==0 then slot=nil end
    if source=="All" or source=="Any" or source=="Any source" or source=="" then source=nil end
    local ctx={c=c,level=c.level or 0,plan=automatic and p or G.plan(c),inv=G.inventory(c),
        rows={},old={},slot=slot,mode=mode,filter=source}
    if mode==5 and ceiling and ceiling>ctx.level then ctx.level=math.min(60,ceiling);ctx.project=true end
    ctx.active=not ctx.project and ForeverAccountBookDB and ForeverAccountBookDB.characters and ns.key and ForeverAccountBookDB.characters[ns.key]==c
    ctx.w,ctx.role=style(c,p,true)
    if trace then
        ctx.explain=true
        trace.profile=p;trace.automatic=automatic;trace.weights=ctx.w;trace.role=ctx.role
        if trace.saved and not c.bookSet then ctx.plan=p end
    end
    ctx.caster=ctx.role=="Caster" or ctx.role=="Healer"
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
    elseif mode==5 then
        now(ctx)
        dungeonCandidates(ctx,false)
        sourceRows(ctx)
        note=note..(c.bookStyle or "Auto").."   •   "..#ctx.rows.." comparisons. Hover for weighted changes."
        empty="No matching comparisons. Check your level, source and slot."
    else
        goals(ctx)
        note=ctx.plan.name.."  /  "..ctx.plan.phase.."   •   "..ctx.m.equipped.." of "..ctx.m.total.." equipped. Click to track."
        empty=ctx.m.total==0 and "Select a plan with equipment targets." or "All targets equipped."
    end
    table.sort(ctx.rows,orderRows)
    return ctx.rows,note,empty
end
