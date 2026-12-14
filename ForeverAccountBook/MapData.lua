-- Map references only. Blizzard artwork stays inside the player's client.
-- Wago DB2 / Forever 1.60.1.71346 Map, UiMap and ManifestInterfaceData.
-- Legacy geometry and encounters / Mists Classic 5.5.4.71317 via wago.tools.
-- Additional historical spawn locations projected from AzerothCore creature facts.
-- See docs/DungeonMaps.md for sources, transforms, attribution and limitations.
local _,ns=...
ns.MapData={floors={
    ["213"]={title="Ragefire Chasm",files={449736,449740,449741,449742,449743,449744,449745,449746,449747,449737,449738,449739}},
    ["219"]={title="Zul'Farrak",files={449820,449824,449825,449826,449827,449828,449829,449830,449831,449821,449822,449823}},
    ["220"]={title="Upper temple",files={452514,452518,452519,452520,452521,452522,452523,452524,452525,452515,452516,452517}},
    ["221"]={title="The Pool of Ask'Ar",files={447578,447582,447583,447584,447585,447586,447587,447588,447589,447579,447580,447581}},
    ["222"]={title="Moonshrine Sanctum",files={447590,447594,447595,447596,447597,447598,447599,447600,447601,447591,447592,447593}},
    ["223"]={title="The Forgotten Pool",files={447602,447606,447607,447608,447609,447610,447611,447612,447613,447603,447604,447605}},
    ["225"]={title="The Stockade",files={455959,455963,455964,455965,455966,455967,455968,455969,455970,455960,455961,455962}},
    ["226"]={title="The Hall of Gears",files={449580,449584,449585,449586,449587,449588,449589,449590,449627,449581,449582,449583}},
    ["227"]={title="The Dormitory",files={449628,449632,449633,449634,449635,449636,449637,449638,449639,449629,449630,449631}},
    ["228"]={title="Launch Bay",files={449640,449644,449645,449646,449647,449648,449649,449650,449651,449641,449642,449643}},
    ["229"]={title="Tinkers' Court",files={449652,449656,449657,449658,449659,449660,449661,449662,449663,449653,449654,449655}},
    ["230"]={title="Hall of the Keepers",files={448430,448434,448435,448436,448437,448438,448439,448440,448441,448431,448432,448433}},
    ["231"]={title="Khaz'Goroth's Seat",files={448442,448446,448447,448448,448449,448450,448451,448452,448453,448443,448444,448445}},
    ["235"]={title="Gordok Commons",files={449508,449512,449513,449514,449515,449516,449517,449518,449519,449509,449510,449511}},
    ["236"]={title="Capital Gardens",files={449520,449524,449525,449526,449527,449528,449529,449530,449531,449521,449522,449523}},
    ["237"]={title="Court of the Highborne",files={449532,449536,449537,449538,449539,449540,449541,449542,449543,449533,449534,449535}},
    ["238"]={title="Prison of Immol'Thar",files={449544,449548,449549,449550,449551,449552,449553,449554,449555,449545,449546,449547}},
    ["239"]={title="Warpwood Quarter",files={449556,449560,449561,449562,449563,449564,449565,449566,449567,449557,449558,449559}},
    ["240"]={title="The Shrine of Eldretharr",files={449568,449572,449573,449574,449575,449576,449577,449578,449579,449569,449570,449571}},
    ["242"]={title="Detention Block",files={447638,447642,447643,447644,447645,447646,447647,447648,447649,447639,447640,447641}},
    ["243"]={title="Shadowforge City",files={447650,447654,447655,447656,447657,447658,447659,447660,447661,447651,447652,447653}},
    ["248"]={title="Onyxia's Lair",files={448070,448074,448075,448076,448077,448078,448079,448080,448081,448071,448072,448073}},
    ["250"]={title="Tazz'Alor",files={447662,447666,447667,447668,447669,447670,447671,447672,447673,447663,447664,447665}},
    ["251"]={title="Skitterweb Tunnels",files={447674,447678,447679,447680,447681,447682,447683,447684,447685,447675,447676,447677}},
    ["252"]={title="Hordemar City",files={447686,447690,447691,447692,447693,447694,447695,447696,447697,447687,447688,447689}},
    ["253"]={title="Hall of Blackhand",files={447698,447702,447703,447704,447705,447706,447707,447708,447709,447699,447700,447701}},
    ["254"]={title="Halycon's Lair",files={447710,447714,447715,447716,447717,447718,447719,447720,447721,447711,447712,447713}},
    ["255"]={title="Chamber of Battle",files={447722,447726,447727,447728,447729,447730,447731,447732,447733,447723,447724,447725}},
    ["279"]={title="Wailing Caverns",files={448454,448458,448459,448460,448461,448462,448463,448464,448465,448455,448456,448457}},
    ["280"]={title="Caverns of Maraudon",files={449676,449680,449681,449682,449683,449684,449685,449686,449687,449677,449678,449679}},
    ["281"]={title="Zaetar's Grave",files={449688,449692,449693,449694,449695,449696,449697,449698,449699,449689,449690,449691}},
    ["291"]={title="The Deadmines",files={449591,449595,449596,449597,449598,449599,449600,449601,449602,449592,449593,449594}},
    ["292"]={title="Ironclad Cove",files={449603,449607,449608,449609,449610,449611,449612,449613,449614,449604,449605,449606}},
    ["300"]={title="Razorfen Downs",files={448094,448098,448099,448100,448101,448102,448103,448104,448105,448095,448096,448097}},
    ["301"]={title="Razorfen Kraul",files={448106,448110,448111,448112,448113,448114,448115,448116,448117,448107,448108,448109}},
    ["302"]={title="Graveyard",files={449760,449764,449765,449766,449767,449768,449769,449770,449771,449761,449762,449763}},
    ["303"]={title="Library",files={449772,449776,449777,449778,449779,449780,449781,449782,449783,449773,449774,449775}},
    ["304"]={title="Armory",files={449784,449788,449789,449790,449791,449792,449793,449794,449795,449785,449786,449787}},
    ["305"]={title="Cathedral",files={449796,449800,449801,449802,449803,449804,449805,449806,449807,449797,449798,449799}},
    ["306"]={title="The Reliquary",files={448178,448182,448183,448184,448185,448186,448187,448188,448189,448179,448180,448181}},
    ["307"]={title="Chamber of Summoning",files={448190,448194,448195,448196,448197,448198,448199,448200,448201,448191,448192,448193}},
    ["308"]={title="The Upper Study",files={448202,448206,448207,448208,448209,448210,448211,448212,448213,448203,448204,448205}},
    ["309"]={title="Headmaster's Study",files={448214,448218,448219,448220,448221,448222,448223,448224,448225,448215,448216,448217}},
    ["310"]={title="The Courtyard",files={448226,448230,448231,448232,448233,448234,448235,448236,448237,448227,448228,448229}},
    ["311"]={title="Dining Hall",files={448238,448242,448243,448244,448245,448246,448247,448248,448249,448239,448240,448241}},
    ["312"]={title="The Vacant Den",files={448250,448254,448255,448256,448257,448258,448259,448260,448261,448251,448252,448253}},
    ["313"]={title="Lower Observatory",files={448262,448266,448267,448268,448269,448270,448271,448272,448273,448263,448264,448265}},
    ["314"]={title="Upper Observatory",files={448274,448278,448279,448280,448281,448282,448283,448284,448285,448275,448276,448277}},
    ["315"]={title="Top chamber",files={448286,448290,448291,448292,448293,448294,448295,448296,448297,448287,448288,448289}},
    ["316"]={title="The Wall Walk",files={448298,448302,448303,448304,448305,448306,448307,448308,448309,448299,448300,448301}},
    ["317"]={title="Crusader's Square",files={448322,448326,448327,448328,448329,448330,448331,448332,448333,448323,448324,448325}},
    ["318"]={title="The Gauntlet",files={448334,448338,448339,448340,448341,448342,448343,448344,448345,448335,448336,448337}},
    ["spire7"]={title="Blackrock Stadium",files={447734,447738,447739,447740,447741,447742,447743,447744,447745,447735,447736,447737}},
},instances={
    ["Ragefire Chasm"]={id=389,zone=1454,floors={"213"},pins={
        [11517]={floor="213",x=56.05,y=38.0,source="spawn"}, -- Oggleflint
        [11520]={floor="213",x=40.98,y=57.73,source="spawn"}, -- Taragaman the Hungerer
        [11518]={floor="213",x=32.98,y=84.54,source="spawn"}, -- Jergosh the Invoker
        [11519]={floor="213",x=41.53,y=86.18,source="spawn"}, -- Bazzalan
    }},
    ["The Hall of Thanes"]={id=3065,zone=1455,floors={},pins={}},
    ["Ruins of Lordaeron"]={id=2999,zone=1420,floors={},pins={}},
    ["Wailing Caverns"]={id=43,zone=1413,floors={"279"},pins={
        [3671]={floor="279",x=30.6,y=43.03,source="journal"}, -- Lady Anacondra
        [3653]={floor="279",x=38.52,y=36.07,source="journal"}, -- Kresh
        [3669]={floor="279",x=16.67,y=56.76,source="journal"}, -- Lord Cobrahn
        [3673]={floor="279",x=61.61,y=53.89,source="journal"}, -- Lord Serpentis
        [5775]={floor="279",x=55.46,y=46.52,source="journal"}, -- Verdan the Everliving
        [3654]={floor="279",x=34.56,y=13.73,source="journal"}, -- Mutanus the Devourer
    }},
    ["The Deadmines"]={id=36,zone=1436,floors={"291","292"},pins={
        [3586]={floor="291",x=51.69,y=50.39,source="spawn"}, -- Miner Johnson
        [644]={floor="291",x=37.7,y=61.22,source="spawn"}, -- Rhahk'Zor
        [1763]={floor="292",x=11.44,y=72.92,source="spawn"}, -- Gilnid
        [646]={floor="292",x=56.07,y=26.49,source="spawn"}, -- Mr. Smite
        [647]={floor="292",x=60.64,y=37.54,source="spawn"}, -- Captain Greenskin
        [639]={floor="292",x=60.6,y=45.88,source="spawn"}, -- Edwin VanCleef
        [645]={floor="292",x=67.38,y=39.93,source="spawn"}, -- Cookie
    }},
    ["Shadowfang Keep"]={id=33,zone=1421,floors={"310","311","312","313","314","315","316"},pins={
        [3914]={floor="310",x=66.14,y=71.15,source="spawn"}, -- Rethilgore
        [3886]={floor="311",x=48.03,y=28.95,source="spawn"}, -- Razorclaw the Butcher
        [3887]={floor="311",x=30.44,y=77.4,source="journal"}, -- Baron Silverlaine
        [4278]={floor="310",x=28.04,y=59.73,source="journal"}, -- Commander Springvale
        [4279]={floor="310",x=59.62,y=64.6,source="spawn"}, -- Odo the Blindwatcher
        [4274]={floor="313",x=57.43,y=43.31,source="spawn"}, -- Fenrus the Devourer
        [3927]={floor="315",x=59.05,y=53.27,source="spawn"}, -- Wolf Master Nandos
        [4275]={floor="315",x=63.9,y=20.03,source="spawn"}, -- Archmage Arugal
    }},
    ["Blackfathom Deeps"]={id=48,zone=1440,floors={"221","222","223"},pins={
        [4887]={floor="221",x=33.33,y=60.69,source="journal"}, -- Ghamoo-ra
        [4831]={floor="221",x=11.19,y=38.96,source="journal"}, -- Lady Sarevess
        [6243]={floor="221",x=54.33,y=56.42,source="journal"}, -- Gelihast
        [12902]={floor="222",x=35.43,y=48.29,source="spawn"}, -- Lorgus Jett
        [4830]={floor="223",x=58.66,y=30.9,source="journal"}, -- Old Serra'kis
        [4832]={floor="222",x=52.39,y=80.82,source="journal"}, -- Twilight Lord Kelris
        [4829]={floor="222",x=85.52,y=86.42,source="journal"}, -- Aku'mai
    }},
    ["The Stockade"]={id=34,zone=1453,floors={"225"},pins={
        [1696]={floor="225",x=49.87,y=24.22,source="spawn"}, -- Targorr the Dread
        [1666]={floor="225",x=69.2,y=30.94,source="spawn"}, -- Kam Deepfury
        [1717]={floor="225",x=78.17,y=45.66,source="spawn"}, -- Hamhock
        [1716]={floor="225",x=86.41,y=52.0,source="spawn"}, -- Bazil Thredd
        [1663]={floor="225",x=14.55,y=21.36,source="spawn"}, -- Dextren Ward
        [1720]={floor="225",x=38.11,y=24.03,source="spawn"}, -- Bruegal Ironknuckle
    }},
    ["Excavation Site: Wetlands"]={id=2998,zone=1437,floors={},pins={}},
    ["City of Dalaran"]={id=2959,zone=1416,floors={},pins={}},
    ["Gnomeregan"]={id=90,zone=1426,floors={"226","227","228","229"},pins={
        [7361]={floor="226",x=77.87,y=67.01,source="journal"}, -- Grubbis
        [7079]={floor="227",x=75.96,y=46.52,source="journal"}, -- Viscous Fallout
        [6235]={floor="227",x=24.32,y=68.44,source="journal"}, -- Electrocutioner 6000
        [6229]={floor="228",x=43.17,y=88.32,source="journal"}, -- Crowd Pummeler 9-60
        [6228]={floor="229",x=43.4,y=62.19,source="spawn"}, -- Dark Iron Ambassador
        [7800]={floor="229",x=31.15,y=30.33,source="journal"}, -- Mekgineer Thermaplugg
    }},
    ["Razorfen Kraul"]={id=47,zone=1413,floors={"301"},pins={
        [6168]={floor="301",x=64.82,y=42.09,source="spawn"}, -- Roogug
        [4424]={floor="301",x=80.19,y=51.64,source="journal"}, -- Aggem Thorncurse
        [4428]={floor="301",x=87.3,y=42.21,source="journal"}, -- Death Speaker Jargba
        [4420]={floor="301",x=57.1,y=30.53,source="journal"}, -- Overlord Ramtusk
        [4422]={floor="301",x=8.06,y=68.85,source="journal"}, -- Agathelos the Raging
        [4425]={floor="301",x=10.96,y=30.32,source="spawn"}, -- Blind Hunter
        [4421]={floor="301",x=21.72,y=31.35,source="journal"}, -- Charlga Razorflank
        [4842]={floor="301",x=49.37,y=47.06,source="spawn"}, -- Earthcaller Halmgar
    }},
    ["Scarlet Monastery: Graveyard"]={id=189,zone=1420,floors={"302"},pins={
        [3983]={floor="302",x=71.54,y=58.94,source="spawn"}, -- Interrogator Vishas
        [4543]={floor="302",x=24.4,y=50.77,source="spawn"}, -- Bloodmage Thalnos
        [6490]={floor="302",x=28.25,y=43.36,source="spawn"}, -- Azshir the Sleepless
        [6488]={floor="302",x=35.89,y=66.29,source="spawn"}, -- Fallen Champion
        [6489]={floor="302",x=51.71,y=67.88,source="spawn"}, -- Ironspine
    }},
    ["Scarlet Monastery: Library"]={id=189,zone=1420,floors={"303"},pins={
        [3974]={floor="303",x=30.79,y=87.8,source="spawn"}, -- Houndmaster Loksey
        [6487]={floor="303",x=83.21,y=74.51,source="spawn"}, -- Arcanist Doan
    }},
    ["Scarlet Monastery: Armory"]={id=189,zone=1420,floors={"304"},pins={
        [3975]={floor="304",x=78.65,y=10.77,source="spawn"}, -- Herod
    }},
    ["The Drowned City"]={id=2970,zone=1434,floors={},pins={}},
    ["Scarlet Monastery: Cathedral"]={id=189,zone=1420,floors={"305"},pins={
        [4542]={floor="305",x=55.41,y=26.11,source="spawn"}, -- High Inquisitor Fairbanks
        [3976]={floor="305",x=49.14,y=27.18,source="spawn"}, -- Scarlet Commander Mograine
        [3977]={floor="305",x=49.04,y=16.88,source="spawn"}, -- High Inquisitor Whitemane
    }},
    ["Razorfen Downs"]={id=129,zone=1413,floors={"300"},pins={
        [7355]={floor="300",x=59.43,y=34.02,source="journal"}, -- Tuten'kash
        [7357]={floor="300",x=86.07,y=46.72,source="journal"}, -- Mordresh Fire Eye
        [8567]={floor="300",x=34.29,y=66.8,source="journal"}, -- Glutton
        [7354]={floor="300",x=52.95,y=67.23,source="spawn"}, -- Ragglesnout
        [7358]={floor="300",x=44.54,y=60.45,source="journal"}, -- Amnennar the Coldbringer
        [14686]={floor="300",x=82.37,y=21.02,source="spawn"}, -- Lady Falther'ess
    }},
    ["Uldaman"]={id=70,zone=1418,floors={"230","231"},pins={
        [6910]={floor="230",x=53.42,y=72.54,source="journal"}, -- Revelosh
        [6906]={floor="230",x=59.07,y=93.54,source="spawn"}, -- Baelog
        [6907]={floor="230",x=58.88,y=94.44,source="spawn"}, -- Eric \"The Swift\"
        [6908]={floor="230",x=57.41,y=94.21,source="spawn"}, -- Olaf
        [7228]={floor="230",x=37.3,y=73.98,source="journal"}, -- Ironaya
        [7023]={floor="230",x=28.94,y=59.74,source="journal"}, -- Obsidian Sentinel
        [7206]={floor="230",x=47.54,y=44.06,source="journal"}, -- Ancient Stone Keeper
        [7291]={floor="230",x=26.78,y=32.79,source="journal"}, -- Galgann Firehammer
        [4854]={floor="230",x=21.99,y=25.61,source="journal"}, -- Grimlok
        [2748]={floor="231",x=55.33,y=50.41,source="journal"}, -- Archaedas
    }},
    ["Krol'dok Stronghold"]={id=3039,zone=2548,floors={},pins={}},
    ["Zul'Farrak"]={id=209,zone=1446,floors={"219"},pins={
        [10082]={floor="219",x=52.06,y=40.94,source="spawn"}, -- Zerillis
        [10080]={floor="219",x=44.06,y=54.82,source="spawn"}, -- Sandarr Dunereaver
        [10081]={floor="219",x=34.22,y=20.39,source="spawn"}, -- Dustwraith
        [7272]={floor="219",x=53.14,y=26.23,source="journal"}, -- Theka the Martyr
        [7271]={floor="219",x=44.26,y=17.62,source="journal"}, -- Witch Doctor Zum'rah
        [7796]={floor="219",x=29.64,y=17.42,source="group"}, -- Nekrum Gutchewer
        [7275]={floor="219",x=29.64,y=17.42,source="group"}, -- Shadowpriest Sezz'ziz
        [8127]={floor="219",x=64.62,y=27.66,source="journal"}, -- Antu'sul
        [7795]={floor="219",x=33.62,y=44.84,source="journal"}, -- Hydromancer Velratha
        [7273]={floor="219",x=28.09,y=38.28,source="journal"}, -- Gahz'rilla
        [7267]={floor="219",x=42.21,y=32.99,source="journal"}, -- Chief Ukorz Sandscalp
        [7797]={floor="219",x=44.08,y=34.87,source="spawn"}, -- Ruuzlu
    }},
    ["Maraudon"]={id=349,zone=1443,floors={"280","281"},pins={
        [13282]={floor="280",x=36.2,y=9.84,source="journal"}, -- Noxxion
        [12258]={floor="280",x=16.67,y=34.43,source="journal"}, -- Razorlash
        [12236]={floor="280",x=37.84,y=70.49,source="journal"}, -- Lord Vyletongue
        [13601]={floor="280",x=50.96,y=53.07,source="journal"}, -- Tinkerer Gizlock
        [12225]={floor="281",x=24.59,y=14.34,source="journal"}, -- Celebras the Cursed
        [12203]={floor="281",x=40.85,y=48.77,source="journal"}, -- Landslide
        [13596]={floor="281",x=41.39,y=81.76,source="journal"}, -- Rotgrip
        [12201]={floor="281",x=25.82,y=78.89,source="journal"}, -- Princess Theradras
    }},
    ["Alcaz Prison"]={id=2994,zone=1445,floors={},pins={}},
    ["The Temple of Atal'Hakkar"]={id=109,zone=1435,floors={"220"},pins={
        [5721]={floor="220",x=43.97,y=42.79,source="spawn"}, -- Dreamscythe
        [5720]={floor="220",x=45.33,y=43.96,source="spawn"}, -- Weaver
        [5711]={floor="220",x=77.16,y=36.8,source="spawn"}, -- Ogom the Wretched
        [5710]={floor="220",x=76.09,y=45.9,source="journal"}, -- Jammal'an the Prophet
        [5719]={floor="220",x=48.87,y=89.01,source="spawn"}, -- Morphaz
        [5722]={floor="220",x=52.08,y=88.96,source="spawn"}, -- Hazzas
        [5709]={floor="220",x=67.08,y=87.7,source="journal"}, -- Shade of Eranikus
        [8443]={floor="220",x=24.32,y=45.9,source="journal"}, -- Avatar of Hakkar
    }},
    ["Blackrock Depths"]={id=230,zone=1427,floors={"242","243"},pins={
        [9025]={floor="242",x=55.6,y=67.01,source="journal"}, -- Lord Roccor
        [9319]={floor="242",x=53.5,y=57.35,source="journal"}, -- Houndmaster Grebmar
        [9018]={floor="242",x=47.4,y=92.21,source="journal"}, -- High Interrogator Gerstahn
        [9024]={floor="243",x=54.92,y=94.88,source="journal"}, -- Pyromancer Loregrain
        [9033]={floor="243",x=36.34,y=82.38,source="journal"}, -- General Angerforge
        [9016]={floor="242",x=25.14,y=53.48,source="journal"}, -- Bael'Gar
        [9017]={floor="242",x=56.42,y=31.15,source="journal"}, -- Lord Incendius
        [9056]={floor="242",x=63.52,y=21.11,source="journal"}, -- Fineous Darkvire
        [9041]={floor="243",x=60.25,y=65.98,source="journal"}, -- Warder Stilgiss
        [9042]={floor="243",x=60.56,y=67.51,source="spawn"}, -- Verek
        [8983]={floor="243",x=36.48,y=65.16,source="journal"}, -- Golem Lord Argelmach
        [9543]={floor="243",x=52.55,y=62.54,source="journal"}, -- Ribbly Screwspigot
        [9537]={floor="243",x=50.57,y=70.48,source="journal"}, -- Hurley Blackbreath
        [9502]={floor="243",x=45.82,y=56.47,source="journal"}, -- Phalanx
        [9499]={floor="243",x=47.72,y=65.71,source="journal"}, -- Plugger Spazzring
        [9156]={floor="243",x=53.83,y=48.57,source="journal"}, -- Ambassador Flamelash
        [9938]={floor="243",x=79.64,y=11.89,source="journal"}, -- Magmus
        [8929]={floor="243",x=93.15,y=11.48,source="spawn"}, -- Princess Moira Bronzebeard
        [9019]={floor="243",x=90.98,y=11.89,source="journal"}, -- Emperor Dagran Thaurissan
        [9027]={floor="242",x=49.78,y=64.58,source="group"}, -- Gorosh the Dervish
        [9028]={floor="242",x=49.78,y=64.58,source="group"}, -- Grizzle
        [9029]={floor="242",x=49.78,y=64.58,source="group"}, -- Eviscerator
        [9030]={floor="242",x=49.78,y=64.58,source="group"}, -- Ok'thor the Breaker
        [9031]={floor="242",x=49.78,y=64.58,source="group"}, -- Anub'shiah
        [9032]={floor="242",x=49.78,y=64.58,source="group"}, -- Hedrum the Creeper
        [9039]={floor="243",x=53.83,y=24.8,source="group"}, -- Doom'rel
    }},
    ["Blackmaw Hold"]={id=2974,zone=1447,floors={},pins={}},
    ["Dire Maul: East (Warpwood Quarter)"]={id=429,zone=1444,floors={"239","240"},pins={
        [14327]={floor="239",x=43.85,y=48.16,source="journal"}, -- Lethtendris
        [13280]={floor="240",x=53.69,y=71.52,source="journal"}, -- Hydrospawn
        [11490]={floor="240",x=57.51,y=74.39,source="journal"}, -- Zevrim Thornhoof
        [11492]={floor="240",x=56.69,y=28.89,source="journal"}, -- Alzzin the Wildshaper
    }},
    ["Lower Blackrock Spire"]={id=229,zone=1427,floors={"250","251","252","253","254","255"},pins={
        [9196]={floor="252",x=38.66,y=59.02,source="journal"}, -- Highlord Omokk
        [9236]={floor="251",x=55.33,y=69.26,source="journal"}, -- Shadow Hunter Vosh'gajin
        [9237]={floor="250",x=52.46,y=54.51,source="journal"}, -- War Master Voone
        [10596]={floor="251",x=62.07,y=74.14,source="journal"}, -- Mother Smolderweb
        [10584]={floor="253",x=45.49,y=55.74,source="journal"}, -- Urok Doomhowl
        [9736]={floor="254",x=53.96,y=84.43,source="journal"}, -- Quartermaster Zigris
        [10220]={floor="254",x=37.98,y=84.02,source="journal"}, -- Halycon
        [10268]={floor="254",x=39.48,y=79.3,source="journal"}, -- Gizrul the Slavener
        [9568]={floor="255",x=57.51,y=60.04,source="journal"}, -- Overlord Wyrmthalak
    }},
    ["Upper Blackrock Spire"]={id=229,zone=1427,floors={"255","spire7"},pins={
        [9816]={floor="255",x=30.33,y=26.64,source="journal"}, -- Pyroguard Emberseer
        [10264]={floor="255",x=36.61,y=38.11,source="journal"}, -- Solakar Flamewreath
        [10429]={floor="spire7",x=48.63,y=24.59,source="journal"}, -- Warchief Rend Blackhand
        [10430]={floor="spire7",x=64.21,y=31.97,source="journal"}, -- The Beast
        [10363]={floor="spire7",x=34.97,y=49.8,source="journal"}, -- General Drakkisath
    }},
    ["Dire Maul: North (Gordok Commons)"]={id=429,zone=1444,floors={"235"},pins={
        [14326]={floor="235",x=69.54,y=76.02,source="journal"}, -- Guard Mol'dar
        [14322]={floor="235",x=61.2,y=69.26,source="journal"}, -- Stomper Kreeg
        [14321]={floor="235",x=49.45,y=78.07,source="journal"}, -- Guard Fengus
        [14323]={floor="235",x=26.64,y=57.17,source="journal"}, -- Guard Slip'kik
        [14325]={floor="235",x=31.83,y=50.61,source="journal"}, -- Captain Kromcrush
        [14324]={floor="235",x=31.95,y=30.37,source="journal"}, -- Cho'Rush the Observer
        [11501]={floor="235",x=31.95,y=22.95,source="journal"}, -- King Gordok
    }},
    ["Dire Maul: West (Capital Gardens)"]={id=429,zone=1444,floors={"236","237","238"},pins={
        [11489]={floor="236",x=33.61,y=53.69,source="journal"}, -- Tendris Warpwood
        [11488]={floor="236",x=20.36,y=77.66,source="journal"}, -- Illyanna Ravenoak
        [11487]={floor="237",x=33.88,y=45.08,source="journal"}, -- Magister Kalendris
        [11496]={floor="238",x=34.97,y=57.58,source="journal"}, -- Immol'thar
        [11486]={floor="238",x=62.3,y=23.16,source="journal"}, -- Prince Tortheldrin
    }},
    ["Scholomance"]={id=289,zone=1422,floors={"306","307","308","309"},pins={
        [10503]={floor="307",x=54.03,y=23.68,source="spawn"}, -- Jandice Barov
        [11622]={floor="307",x=31.75,y=68.36,source="spawn"}, -- Rattlegore
        [10433]={floor="307",x=44.36,y=63.86,source="spawn"}, -- Marduk Blackpool
        [10432]={floor="307",x=48.25,y=66.2,source="spawn"}, -- Vectus
        [10508]={floor="309",x=40.61,y=88.36,source="spawn"}, -- Ras Frostwhisper
        [10901]={floor="308",x=71.96,y=12.01,source="spawn"}, -- Lorekeeper Polkelt
        [10507]={floor="309",x=67.53,y=52.09,source="spawn"}, -- The Ravenian
        [10505]={floor="308",x=72.77,y=80.85,source="spawn"}, -- Instructor Malicia
        [11261]={floor="308",x=95.56,y=45.89,source="spawn"}, -- Doctor Theolen Krastinov
        [10502]={floor="309",x=67.04,y=6.14,source="spawn"}, -- Lady Illucia Barov
        [10504]={floor="309",x=84.35,y=30.78,source="spawn"}, -- Lord Alexei Barov
    }},
    ["Stratholme"]={id=329,zone=1423,floors={"317","318"},pins={
        [10393]={floor="317",x=57.54,y=69.67,source="spawn"}, -- Skul
        [10558]={floor="317",x=60.52,y=31.35,source="journal"}, -- Hearthsinger Forresten
        [10516]={floor="317",x=73.5,y=20.49,source="journal"}, -- The Unforgiven
        [10808]={floor="317",x=50.0,y=17.83,source="journal"}, -- Timmy the Cruel
        [11032]={floor="317",x=30.45,y=40.04,source="spawn"}, -- Malor the Zealous
        [10997]={floor="317",x=3.59,y=50.14,source="spawn"}, -- Cannon Master Willey
        [10811]={floor="317",x=27.13,y=75.13,source="spawn"}, -- Archivist Galford
        [10813]={floor="317",x=20.49,y=82.17,source="group"}, -- Balnazzar / Dathrohan
        [10809]={floor="318",x=61.97,y=25.09,source="spawn"}, -- Stonespine
        [10436]={floor="318",x=74.59,y=46.93,source="journal"}, -- Baroness Anastari
        [10437]={floor="318",x=57.24,y=46.11,source="journal"}, -- Nerub'enkan
        [10438]={floor="318",x=67.49,y=22.75,source="journal"}, -- Maleki the Pallid
        [10435]={floor="318",x=56.69,y=16.19,source="journal"}, -- Magistrate Barthilas
        [10439]={floor="318",x=45.63,y=19.88,source="journal"}, -- Ramstein the Gorger
        [10440]={floor="318",x=37.22,y=19.93,source="spawn"}, -- Baron Rivendare
    }},
    ["Shaper's Terrace"]={id=3001,zone=1449,floors={},pins={}},
    ["Hyjal Summit"]={id=2981,zone=2482,floors={},pins={}},
    ["Barrow Deeps"]={id=3052,zone=2482,floors={},pins={}},
    ["Onyxia's Lair"]={id=249,zone=1445,floors={"248"},pins={
        [10184]={floor="248",x=68.46,y=33.8,source="spawn"}, -- Onyxia
    }},
}}
