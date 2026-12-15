"""Compile the AccountBook gallery icons into the client atlas and Lua lookup tables.

Run with --check to validate the generated files. Only the Python standard library
is required. No game textures are read. The catalogue supplies equipment types
and numeric file IDs for the fallback illustrations.
"""
import argparse
from collections import defaultdict
from pathlib import Path
import struct

SRC = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
SIDE, CELL, INSET, SIZE = 256, 16, 1, 13

# Original 9 by 9 gallery masks. # is the accent, * is ivory, o is shading.
SHAPES = {
    "book": ".#######./#o######./#o.....#./#o.***.#./#o.....#./#o.**..#./#o.....#./#.******./.#######.",
    "person": "...***.../..**###../..*####../..#####../...###.../........./.**#####./*########/#########",
    "bag": "..*****../..*...#../.#######./#ooooooo#/###***###/#oo*o*oo#/#oo###oo#/#ooooooo#/.#######.",
    "coin": "..****#../.*#####*./*##...###/*#..*..##/*#.*#*.##/##..#..##/###...###/.#######./..#####..",
    "marked_map": ".*..***../***.****./*#*****#*/*##***##*/**##*##**/***###***/**##*##*./*##***##./.*..***..",
    "quest_gem": "...**#.../..*#*##../.*.#*#.#./*o.#*#.o#/#o..#..o#/.#..#..#./..#...#../...*##.../....#....",
    "quest_tag": "****####./*..**#.o#/*..*##.o#/*..*##.o#/*...#..o#/*......o#/*..*##.o#/.*o###o#./..#####..",
    "quest_arc": "...***.../.*#***#*./*..*##..#/#..*##..#/#...#...#/#.......#/.#.*##.#./..#####../....#....",
    "exclamation": "...**#.../...**#.../...*##.../...*##.../....#..../....#..../........./...*##.../...###...",
    "key": ".....***./....*###*/....*#..#/....##..#/...######/..##.###./.##....../####...../##.#.....",
    "medal": "...***.../.**###**./*#######*/##**#**##/###***###/.#######./.###.###./.##...##./.#.....#.",
    "potion": "..*****../...*o#.../...*o#.../..*ooo#../.*ooooo#./.*#####*./*##**####/#########/.#######.",
    "graph": ".......**/.......*#/....**.##/....*#.##/....##.##/.**.##.##/.*#.##.##/.##.##.##/#########",
    "lock": "...***.../..*...#../..*...#../.*******./.#######./.##...##./.###.###./.###.###./.#######.",
    "coinmark": "..*****../.*#####*./*#.....*#/*#.###.##/*#.*...##/*#.###.##/##.....##/.#######./..#####..",
    "clock": "..*****../.*.....*./*...*...#/*...*...#/*...**..#/##...**.#/.#.....#./..#####../.........",
    "map": "....*..../...*#*.../...*##.../..**###../..**###../.**#####./.**#o###./.*#...##./.#.....#.",
    "rune": "....*..../...*##.../..*#o##../.*#o#o##./*#o***o##/.##o#o##./..##o##../...###.../....#....",
    "arrows": "....*..../...***.../..**#**../.**###**./.*..#..*./....#..../..**#**../.**###**./.*.....*.",
    "bank": "....*..../...***.../..*****../.**###**./**#####**/.##...##./.##...##./.##...##./.##...##.",
    "ledger": "..****#../.*oooo#../.#o##o#../.#oooo#../.#o##o#../.#oooo#../.#o##o#../.#oooo#../..#####..",
    "tunic": "..*...*../.*#*.*#*./*###*###*/#########/..#o#o#../..#o#o#../..#ooo#../..#####../..*###*..",
    "trophy": "*.......*/.*#####*./.*oo#oo#./.##o#o##./..#o#o#../..#####../...#o#.../..#####../....#....",
    "diamond": "....*..../...*#*.../..*ooo*../.*oo#oo*./*oo###oo*/.#oo#oo#./..#ooo#../...###.../....#....",
    "cloth": ".*****.../*####**../*##***#*./*#*#o*##*/.*###*###/..*#*####/...*#####/....*###./.....##..",
    "herb": "......**./.....*##*/...*.###./..*#.#.../..##*..**/...##.###/....###../.*###..../###......",
    "pumpkin": "....*.*#./....##.../..**#**../.*#o##o*./*##o##o##/*##o##o##/*##o##o##/.##o##o#./..#####..",
    "hearthstone": "...***.../.**###**./*#.....#*/##.###..#/##.#.#..#/##.###.##/###...###/.########/..######.",
    "ore": "...***.../..**##*../.*#ooo#*./*#o*#oo##/*o###o###/*#ooo####/.####o##./..#####../.........",
    "gem": "....*..../...***.../..**##*../.**##o#*./.*###oo#./.#ooo###./..#o###../...###.../....#....",
    "dust": "......*../.*....#../.....###./...*..#../..***..../.**###..*/..###..../...#..*../.........",
    "leather": ".*.....*./.#*...*#./.#*****#./..#####../..##o##../..##o##../.###o###./.*##o##*./*.......*",
    "scroll": ".****##../.*#####*./.*#ooo##./.*#####*./.*oooo##./.*######./.*#oo###./#******#./.######..",
    "axe": "...**.#../..*#*#*../.*#######/.####*###/..##*.###/...#...##/..#....../.#......./#........",
    "crown": ".*..*..*./**..*..**/##.*#*.##/.#######./.*#####*./..#*#*#../..#o#o#../..##.##../...#.#...",
    "belt": "........./........./...***.../***###***/###*o*###/#########/...###.../........./.........",
    "wrist": "......***/.....*##*/....*##*./...*##*../.***#*.../**##*..../*##*...../###....../.#.......",
    "feet": "....***../....#*#../....###../....###../...*###../..*####../.*######./*#######./.######..",
    "chest": "..*...*../.**#.*##./*###*####/#.#####.#/...***.../..*#o##../..##o##../.*##o###./.*******.",
    "head": "....*..../...*#*.../..**#**../.**###**./.#######./.*#*#*##./.#.....#./.#.....#./.#..#..#.",
    "hands": "...*.*.../.*.#.#.#./.#.#.#.#./.#*#*#*#./..#####*#/..#######/...#####./...***#../...####..",
    "sun": "....*..../.*..#..*./..*###*../..#*o*#../*##o*o##*/..#*o*#../..#####../.#..#..#./....#....",
    "amulet": "....*..../..**#**../.*##o###./*##***###/*#*o*o*##/###***###/.###o###./..#####../....#....",
    "ring": "...***.../..*###*../...*#*.../..#####../.*.....#./.*.....#./.#.....#./..#...#../...###...",
    "notes": "...***.../.**###.#./.*#####*./.*ooooo#./.*#####*./.*ooooo#./.*######./.#####o#./..#####..",
    "wand": "......*../.....***./....***##/...*.o*#./..*.*..../...*...../..*....../.#......./#........",
    "skull": "...***.../.**###*../.*######./.##o#o##./.##o#o##./..##o##../..#####../..#.#.#../.........",
    "tome": ".*******./.*o#####./.*o*##*#./.*o#**##./.*o#**##./.*o*##*#./.*o#####./.*######./.******#.",
    "back": "..*****../..##*##../..*#o##../..*#o##../.*##oo##./.*#oo###./.*#ooo##./*########/.##.##.##",
    "token": "..*****../.**####*./**#ooo###/*##*#*###/*#*###*##/##**o**##/###*#*###/.#######./..#####..",
    "tools": "...*#..../.*.##.*../.###*###./..*#o##../##*ooo###/..*#o##../.#######./.#.##.#../...##....",
    "hook": ".....##../.....#.../..**##.../.*###*.../.##o##.../.##o*#.../..###..#./....###../.........",
    "legs": "..*****../..#*#*#../..#####../..####*../..**#*#../.*##.###./.*##.###./.*#...##./.##...##.",
    "shoulder": "..*...*../.**#.*##./*###.####/##o*.*o##/###...###/#..###..#/...*#*.../....#..../.........",
    "dagger": ".......**/......**#/.....**#./....**#../...**#.../.*#*#..../..*#...../.##*#..../##..#....",
    "compass": "..*****../.*##o###./*##*#*###/*#*###*##/##*#o#*##/##*###*##/.##*#*##./..#####../....#....",
    "crest": "....*..../..*****../**#####**/*###*###*/*#######*/.#######./.#######./..#####../....#....",
    "cave": "...***.../..*###*../.*#####*./.*oo#oo*./.*oo#oo*./.*##o##*./..#####../...###.../...#.#...",
    "gate": "..*****../.*#####*./.*#ooo#*./.*#...#*./.*#...#*./.*#...#*./.*#...#*./.*###oo*./..*****..",
    "cross": "...*#*.../...*#*.../...*#*.../***###***/#########/***###***/...*#*.../...*#*.../...*#*...",
    "pick": "..*#*..../...*##*../....*#**./....**#*./...*#.##*/..*#...#*/.*#....#*/##......*/#........",
    "helmet": "...***.../..*...*../.*#####*./.*#***#*./##ooooo##/##**#**##/###o#o###/#########/.#######.",
    "sword": ".....***./....*##*./...*###*./..*###*../.*###*.../**##*..../.***...../..*#...../..**#....",
    "check": ".......**/......**#/.....**#./....**#../.*.**#.../*#**#..../.###...../..#....../.........",
    "close": "........./.*.....*./.**...**./..*#.*#../...*##.../..*###.../.**..##../.*....##./.........",
    "fish": "........./.....*.../...**#*../..*####.#/.*.##o##*/.#####o.#/..####.../....##.../.........",
    "meat": ".....**../....*##*./...*#oo##/...*###o#/...#####./..*##...#/.**....../*#......./.#.......",
    "shield": "....*..../.***#***./*#######*/*#oo*oo##/##o***o##/.##o#o##./.##o#o##./..#####../....#....",
    "staff": ".....***./....*#.#*/....*.*##/....#*##./...*####./..*#...../.*#....../*#......./#........",
    "bow": ".*****.**/....****./.....*#*./....*.#*./...*..##./..*...##./.*....##./*.....#../.....#...",
    "mace": ".....*#../....*##*./...*#o##*/...*##o##/....*###./...*#..../..*#...../.*#....../.#.......",
    "tabard": "**.....**/*#**.**##/.*#####*./.*##*###./.*#***##./.*##*###./.*######./.*##.###./.#.....#.",
    "package": "....*..../..**##*../**##*##**/*##*#*###/*o##*#oo#/*oo##ooo#/*ooo#oo##/..*o###../....#....",
    "flame": "....**.../...**#.../...*##.*./.*.*###*./.*###*##*/**##**###/###****##/.##**#*#./..#####..",
    "crystal": "....*..../..*#*#*../.**#*##*./..*###*../.**#*#**./..*###*../.**#*##*./..*#*#*../....#....",
    "moon": "....***../..**#..../.*##...../.*##...../.*##...../.*###...*/..*####**/...*####./....##...",
    "people": "....*..../.*.***.*./*#*.#.*#*/.#.....#./...***.../***###***/##*####o#/..#####../..#####..",
    "flight": "**.....**/*#*...*##/.*#*.*##./**#*#*###/.*##*###./..*###.../...###.../...*.*.../....#....",
    "bell": "....*..../...*##.../..*#o##../..*#o##../..*#o##../.*##o###./*########/........./...*#....",
    "stacks": "....*..../..**##*../**#####**/..#####../**..#..##/..#####../**..#..##/..#####../....#....",
    "candle": "....*..../...*##.../...###.../....o..../..*###.../..*o##.../..*o##.../.**o###../########.",
    "junk": "......**./....**##./....*##../.*...#.../*#*.###*./.*##oo##./..#####../##...##../.........",
}

# The inventory previews use item IDs here, never synthetic preview texture IDs.
ITEMS = {
    4338: ("cloth", "b5caf2"),  # Mageweave Cloth
    8838: ("herb", "95f491"),  # Sungrass
    3928: ("potion", "f8698a"),  # Superior Healing Potion
    6149: ("potion", "7fa9ff"),  # Greater Mana Potion
    6451: ("cloth", "f7dfae"),  # Heavy Silk Bandage
    4602: ("pumpkin", "ffb866"),  # Moon Harvest Pumpkin
    8766: ("potion", "97daff"),  # Morning Glory Dew
    6948: ("hearthstone", "a4d8ff"),  # Hearthstone
    3820: ("herb", "8feaab"),  # Stranglekelp
    3358: ("herb", "a8e06f"),  # Khadgar's Whisker
    8839: ("herb", "62d8cf"),  # Blindweed
    13464: ("herb", "f0dd84"),  # Golden Sansam
    7912: ("ore", "88a8d2"),  # Solid Stone
    3858: ("ore", "94c4d8"),  # Mithril Ore
    12365: ("ore", "a0a3bc"),  # Dense Stone
    7909: ("gem", "93ecff"),  # Aquamarine
    3864: ("gem", "ffd597"),  # Citrine
    4306: ("cloth", "ffdfda"),  # Silk Cloth
    14047: ("cloth", "d4d3f9"),  # Runecloth
    7972: ("dust", "c8ec83"),  # Ichor of Undeath
    11137: ("dust", "abadff"),  # Vision Dust
    11176: ("dust", "c46afe"),  # Dream Dust
    11174: ("gem", "ab85ec"),  # Lesser Nether Essence
    11138: ("gem", "73b4f4"),  # Small Glowing Shard
    8153: ("herb", "83f293"),  # Wildvine
    7068: ("dust", "ff8936"),  # Elemental Fire
    7070: ("dust", "72b9ff"),  # Elemental Water
    7076: ("gem", "8df7b2"),  # Essence of Earth
    4234: ("leather", "e7aa79"),  # Heavy Leather
    4304: ("leather", "f1b58f"),  # Thick Leather
    8170: ("leather", "d28560"),  # Rugged Leather
    7078: ("gem", "ff685d"),  # Essence of Fire
    13446: ("potion", "ff426a"),  # Major Healing Potion
    13444: ("potion", "589cf9"),  # Major Mana Potion
    8925: ("potion", "82ffc8"),  # Crystal Vial
    1710: ("potion", "ff8c85"),  # Greater Healing Potion
    13466: ("herb", "aea2ff"),  # Plaguebloom
    8846: ("herb", "ff5166"),  # Gromsblood
    4625: ("herb", "ff9352"),  # Firebloom
    3818: ("herb", "a1edb9"),  # Fadeleaf
    17028: ("ledger", "f6e3b0"),  # Holy Candle
    13463: ("herb", "d4f293"),  # Dreamfoil
    13465: ("herb", "8ef7bd"),  # Mountain Silversage
    3356: ("herb", "f97191"),  # Kingsblood
    # Profession materials on the gathering routes.
    2770: ("ore", "f88e69"),  # Copper Ore
    2771: ("ore", "b4dde4"),  # Tin Ore
    2772: ("ore", "bcb4a2"),  # Iron Ore
    10620: ("ore", "7ae3b8"),  # Thorium Ore
    12363: ("gem", "ba93fa"),  # Arcane Crystal
    2447: ("herb", "fff2c7"),  # Peacebloom
    765: ("herb", "bae4ee"),  # Silverleaf
    785: ("herb", "f383b9"),  # Mageroyal
    2450: ("herb", "d2936c"),  # Briarthorn
    2453: ("herb", "9a90eb"),  # Bruiseweed
    3355: ("herb", "e0d8ee"),  # Wild Steelbloom
    3357: ("herb", "b7d777"),  # Liferoot
    8831: ("herb", "bf79ef"),  # Purple Lotus
    13467: ("herb", "83dcef"),  # Icecap
    13468: ("herb", "9572be"),  # Black Lotus
    2318: ("leather", "ffe7c4"),  # Light Leather
    2319: ("leather", "ffb583"),  # Medium Leather
    15417: ("leather", "d7616e"),  # Devilsaur Leather
}

# Static dashboard and action icons win over a shared equipment FileID.
FILES = {
    132328: ("person", "8ce8ff"),
    132337: ("sword", "e591ff"),
    132341: ("rune", "d7adff"),
    132402: ("axe", "e7a975"),
    132485: ("crown", "f8c878"),
    132486: ("medal", "ff9989"),
    132498: ("belt", "b575f7"),
    132499: ("belt", "f9bf66"),
    132520: ("wrist", "c9a6fa"),
    132537: ("feet", "b49bff"),
    132539: ("feet", "7aebdd"),
    132567: ("feet", "feb08a"),
    132612: ("wrist", "81efdb"),
    132620: ("coinmark", "7cf0ca"),
    132625: ("chest", "86dfdd"),
    132637: ("tunic", "d3b3ff"),
    132652: ("chest", "8ecaff"),
    132683: ("chest", "ca96ff"),
    132690: ("chest", "9bb6ff"),
    132767: ("head", "ffd284"),
    132864: ("diamond", "f3c76e"),
    132940: ("hands", "dcb5ff"),
    132948: ("hands", "d1aaff"),
    132949: ("hands", "99c2ff"),
    133076: ("head", "e5acff"),
    133282: ("sun", "87e5ff"),
    133303: ("amulet", "ffca86"),
    133347: ("ring", "ffcd7b"),
    133377: ("ring", "e5a9ff"),
    133383: ("ring", "fff0a1"),
    133441: ("amulet", "82ddff"),
    133633: ("bag", "ffad7d"),
    133639: ("bag", "b787ff"),
    133693: ("ring", "e4a4ff"),
    133705: ("notes", "ffd091"),
    133729: ("wand", "d5abff"),
    133730: ("skull", "b88ef8"),
    133738: ("tome", "f9c07c"),
    133739: ("trophy", "f5a367"),
    133741: ("book", "ffbb65"),
    133743: ("arrows", "8ed3ff"),
    133757: ("back", "c5a6ff"),
    133763: ("back", "99d4fd"),
    133769: ("back", "80eabd"),
    133784: ("coin", "ffce65"),
    133785: ("token", "ffd05b"),
    134063: ("tools", "a6dcff"),
    134269: ("map", "83e6f8"),
    134332: ("ledger", "ffcc79"),
    134344: ("key", "f1b87a"),
    134376: ("lock", "eab167"),
    134400: ("exclamation", "ffcc54"),
    134414: ("bank", "b89fff"),
    134566: ("pick", "a4dfff"),
    134587: ("legs", "b2afff"),
    134588: ("legs", "9fbeff"),
    134708: ("potion", "6ce2cd"),
    134939: ("clock", "bea9ff"),
    135033: ("shoulder", "b394fc"),
    135049: ("shoulder", "b9edff"),
    135661: ("dagger", "7adaff"),
    135662: ("dagger", "e3a6ff"),
    135932: ("graph", "8bdfff"),
    136116: ("rune", "d7adff"),
    136244: ("sun", "ffdd6f"),
    321487: ("compass", "ffea84"),
    7956964: ("wand", "9ccdff"),
    133939: ("stacks", "69e5be"),
    135907: ("cross", "7cedae"),
    132110: ("shield", "7ed7ff"),
    132272: ("check", "5eecaf"),
    134829: ("bag", "ffce77"),
    132212: ("close", "ff806b"),
    134206: ("herb", "95f491"),
    136245: ("fish", "61d8f6"),
    134366: ("leather", "e7aa79"),
    132203: ("skull", "cdaad9"),
    132200: ("flight", "92ccff"),
    134331: ("scroll", "ffd28c"),
    132333: ("people", "b69bff"),
    136243: ("sun", "9ecdff"),
    132311: ("people", "72eab9"),
    133469: ("bell", "ffc777"),
    132307: ("gem", "ffcd75"),
    135805: ("flame", "ff8345"),
    134183: ("herb", "8db987"),
    132199: ("map", "76f8da"),
    135846: ("crystal", "9cecfe"),
    136096: ("moon", "bf98ff"),
    134185: ("herb", "90de74"),
    135920: ("sun", "ffbf53"),
    136085: ("herb", "8aebce"),
    135996: ("crest", "f0cd67"),
    136241: ("trophy", "83ceff"),
}

# Kind references may reuse a file glyph or select a distinct accent.
KINDS = {
    "herb": 134206, "ore": ("ore", "94c4d8"), "stone": ("ore", "88a8d2"),
    "gem": ("gem", "93ecff"), "cloth": ("cloth", "b5caf2"),
    "bandage": ("cloth", "f7dfae"), "leather": 134366, "hide": ("leather", "eea18a"),
    "potion": 134708, "healing": ("potion", "f8698a"), "heal": ("potion", "f8698a"),
    "mana": ("potion", "7fa9ff"), "elixir": ("potion", "d49dff"),
    "flask": ("potion", "ffcc70"), "vial": ("potion", "82ffc8"),
    "consumable": ("potion", "9fda9c"), "food": ("pumpkin", "ffb866"),
    "drink": ("potion", "97daff"), "fish": 136245, "meat": ("meat", "f9826d"),
    "dust": ("dust", "abadff"), "shard": ("gem", "73b4f4"),
    "essence": ("crystal", "ffe490"), "elemental": ("dust", "ff8936"),
    "hearthstone": ("hearthstone", "a4d8ff"), "candle": ("candle", "ffe1a3"),
    "bag": 133633, "recipe": ("scroll", "aad4ff"), "scroll": 134331, "book": 133741,
    "quest": 134400, "key": 134344, "trade": 133939, "reagent": ("dust", "7fe8ff"),
    "material": ("package", "ffc088"), "junk": ("junk", "a3afbf"), "currency": 133784,
    "gear": 132637, "head": 132767, "neck": 133303, "shoulder": 135033,
    "shirt": ("tunic", "f9e4b2"), "chest": 132625, "waist": 132499, "belt": 132499,
    "legs": 134588, "feet": 132539, "wrist": 132612, "hands": 132948,
    "finger": 133347, "trinket": 133282, "back": 133757, "mainhand": 132337,
    "offhand": 133738, "ranged": ("bow", "ffca87"), "tabard": ("tabard", "f5a89d"),
    "shield": 132110, "weapon": 132337, "armor": 132637, "axe": 132402, "sword": 132337,
    "staff": ("staff", "d799ff"), "dagger": 135661, "bow": ("bow", "ffca87"),
    "wand": 133729, "mace": ("mace", "ffe0ad"), "ring": 133347,
    "tools": 134063, "map": 134269, "watch": 134332, "bank": 134414,
    "stock": 132328, "lock": 134376, "clock": 134939, "trophy": 133739,
    "star": 132341, "check": 132272, "unknown": 134400,
    "item": ("package", "ffd293"), "default": 132864, "page": 133741,
}

# A UI action can have only an icon, without an item link or cached metadata.
# Resolve only unambiguous equipment categories. Never infer from translated names.
SLOTS = {
    "HEAD": "head", "NECK": "neck", "SHOULDER": "shoulder", "CHEST": "chest",
    "ROBE": "chest", "WAIST": "waist", "LEGS": "legs", "FEET": "feet",
    "WRIST": "wrist", "HAND": "hands", "FINGER": "ring", "TRINKET": "trinket",
    "CLOAK": "back", "SHIELD": "shield", "HOLDABLE": "offhand", "RELIC": "trinket",
}
WEAPONS = {
    "0": "axe", "1": "axe", "2": "bow", "3": "ranged", "4": "mace", "5": "mace",
    "6": "staff", "7": "sword", "8": "sword", "10": "staff", "13": "hands",
    "15": "dagger", "16": "dagger", "18": "bow", "19": "wand",
}


def equipment():
    aliases = defaultdict(set)
    for line in (SRC / "Catalog.lua").read_text(encoding="utf-8").splitlines():
        record = line.split("|")
        if len(record) < 13 or not record[0].isdigit() or not record[8].isdigit():
            continue
        file_id, cls, subclass, slot = record[8:12]
        kind = WEAPONS.get(subclass) if cls == "2" else SLOTS.get(slot)
        if kind and int(file_id) > 0:
            aliases[int(file_id)].add(kind)
    for key, kinds in sorted(aliases.items()):
        if len(kinds) == 1:
            yield key, next(iter(kinds))


def atlas(sprites):
    if len(sprites) > (SIDE // CELL) ** 2:
        raise ValueError("Icon atlas full")
    data = bytearray(SIDE * SIDE * 4)
    for index, (shape, color) in enumerate(sprites):
        rows = SHAPES[shape].split("/")
        if len(rows) != 9 or any(len(row) != 9 for row in rows):
            raise ValueError(f"Invalid 9x9 mask for {shape}")
        main = bytes.fromhex(color)[::-1]
        palette = {
            ".": bytes.fromhex("351b0dff"), "*": bytes.fromhex("d6f4ffff"),
            "#": main + b"\xff", "o": main + b"\x65", "+": main + b"\x6c",
        }
        top, left = divmod(index, SIDE // CELL)
        for y in range(SIZE):
            for x in range(SIZE):
                edge_x, edge_y = x in (0, SIZE-1), y in (0, SIZE-1)
                if edge_x and edge_y:
                    continue
                symbol = "+" if edge_x or edge_y else "."
                if 2 <= x <= 10 and 2 <= y <= 10:
                    symbol = rows[y-2][x-2]
                pos = ((SIDE-1 - (top*CELL + INSET + y)) * SIDE + left*CELL + INSET + x) * 4
                data[pos:pos+4] = palette[symbol]
    return struct.pack("<BBB9xHHBB", 0, 0, 2, SIDE, SIDE, 32, 8) + data


def lua_table(name, mapping):
    lines = [f"    {name}={{"]
    buf = "        "
    for key, index in sorted(mapping.items()):
        label = f"[{key}]" if isinstance(key, int) else key
        part = f"{label}={index},"
        if len(buf) + len(part) > 108:
            lines.append(buf)
            buf = "        "
        buf += part
    return "\n".join(lines + [buf, "    },"])


def build():
    sprites = {}

    def cell(spec):
        if isinstance(spec, int):
            spec = FILES[spec]
        return sprites.setdefault(spec, len(sprites))

    items = {key: cell(spec) for key, spec in ITEMS.items()}
    files = {key: cell(spec) for key, spec in FILES.items()}
    kinds = {key: cell(spec) for key, spec in KINDS.items()}
    for key, kind in equipment():
        files.setdefault(key, kinds[kind])
    # Preserve the quest marker while distinguishing otherwise identical
    # stacks. These shapes and colors carry no status or rarity meaning.
    items[271745] = cell(("marked_map", "ff6c75"))  # Bloody Map
    quest = {i: cell((shape, color))
             for i, (shape, color) in enumerate(
                 (shape, color)
                 for color in ("ffcc54", "92daff", "85e7ac", "ff9286", "d09bff", "f8b574")
                 for shape in ("exclamation", "quest_gem", "quest_tag", "quest_arc"))}
    lua = "\n".join([
        "-- Generated by tools/icon_art.py. Zero-based cells in Icons.tga.",
        "local _,ns=...", "ns.IconData={",
        lua_table("files", files), lua_table("items", items), lua_table("kinds", kinds), lua_table("quest", quest),
        "}", "",
    ])
    print(f"{len(sprites)} sprites, {len(items)} items, {len(files)} file IDs, {len(kinds)} kinds")
    return {"Icons.tga": atlas(sprites), "IconData.lua": lua.encode("utf-8")}


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    for name, data in build().items():
        path = SRC / name
        if args.check:
            if not path.is_file() or path.read_bytes() != data:
                raise SystemExit(f"Regenerate {name} with tools/icon_art.py")
        else:
            path.write_bytes(data)
