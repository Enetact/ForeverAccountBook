"""Validate the live add-on dataset using Lua 5.1 without any network or WoW APIs."""
from pathlib import Path

from lupa.lua51 import LuaRuntime


def test_atlas():
    root = Path(__file__).resolve().parent.parent
    module = root / "ForeverAccountBook" / "LootData.lua"
    runtime = LuaRuntime(unpack_returned_tuples=True)
    ns = runtime.table()
    runtime.execute(module.read_text(encoding="utf-8-sig"), "ForeverAccountBook", ns)
    zones = list(ns.LootData.values())
    dungeons = [d for d in zones if not d.raid]
    raids = [d for d in zones if d.raid]
    assert (len(dungeons), len(raids)) == (34, 3)
    assert len({d.name for d in zones}) == len(zones)
    assert {d.name for d in raids} == {"Onyxia's Lair", "Barrow Deeps", "Hyjal Summit"}
    assert sum(d.name.startswith("Scarlet Monastery") for d in dungeons) == 4
    assert sum(d.name.startswith("Dire Maul") for d in dungeons) == 3

    items, quests, missing = [], [], set()
    entries, quest_index = {}, {}
    extras = core = raid_bosses = 0
    for d in zones:
        assert d.name.strip() and d.zone.strip()
        assert 1 <= d.min <= d.max <= 60
        assert 0 <= d.x <= 100 and 0 <= d.y <= 100
        assert d.players in (5, 10, 20, 40)
        assert len(d.bosses) > 0
        for boss in d.bosses.values():
            key = d.name, boss.name
            assert boss.name.strip() and key not in entries, key
            if boss.extra:
                extras += 1
            else:
                core += 1
                if d.raid:
                    raid_bosses += 1
                else:
                    assert isinstance(boss.id, int) and boss.id > 0, key
            drops = entries[key] = {}
            # Python uses .items for table iteration. The game uses boss.items.
            for item in boss["items"].values():
                assert isinstance(item.id, int) and item.id > 0 and item.id not in drops, key
                assert item.name.strip() and "<" not in item.name
                assert item.level is None or 1 <= item.level <= 60, (key, item.id)
                assert item.quality is None or 0 <= item.quality <= 7
                assert item.slot is None or (item.slot.strip() and "Requires level" not in item.slot)
                drops[item.id] = item
                items.append(item.id)
            if not drops:
                missing.add(key)
        ids = quest_index[d.name] = {}
        for q in d.quests.values():
            assert isinstance(q.id, int) and q.id > 0 and q.id not in ids
            assert q.name.strip() and q.side in ("Alliance", "Horde", "Both")
            assert q.min is None or 1 <= q.min <= 60
            ids[q.id] = q
            quests.append(q.id)

    assert missing == {("Barrow Deeps", name) for name in (
        "Del'lynar Songwood", "Ravus and Darlissa", "Sonya Darkhollow")}
    assert (core, raid_bosses, extras) == (302, 22, 54)
    assert (len(items), len(set(items)), len(quests), len(set(quests))) == (1997, 1787, 562, 437)
    assert entries["City of Dalaran", "Arcanic Enigma"][273043].level == 27
    assert entries["Stratholme", "Cannon Master Willey"][22403].name == "Nacreous Shell Necklace"
    assert entries["Scarlet Monastery: Library", "Arcanist Doan"][7714].name == "Hypnotic Blade"
    assert entries["Blackmaw Hold", "Bonesnout the Unbroken"][280059].name == "Tuskblade Halberd"
    assert entries["Onyxia's Lair", "Onyxia"][279033].name == "Corrupted Helm of the Harbinger"
    assert 16963 not in entries["Onyxia's Lair", "Onyxia"]
    assert 18538 in entries["Dire Maul: North (Gordok Commons)", "Gordok Tribute (chest)"]
    assert 18534 not in entries["Dire Maul: North (Gordok Commons)", "Cho'Rush the Observer"]
    assert quest_index["Shaper's Terrace"][95925].side == "Alliance"
    assert quest_index["Shaper's Terrace"][95926].side == "Horde"
    print("PASS - 34 dungeon wings, 3 raids, 1,997 drop links, 562 quest associations")


if __name__ == "__main__":
    test_atlas()

