"""Offline quest quality audit. Run with --details for coverage and affected IDs."""
from __future__ import annotations

import argparse
from collections import Counter, defaultdict
from hashlib import sha256
import json
from pathlib import Path

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
# Reviewed Forever source snapshot, 1.60.1.71346, 2026-12-13. See docs/QuestData.md
# and docs/Atlas.md for provenance. New overrides require source, build, affected
# IDs, verification date and redistribution rights before reviewing this baseline.
BASELINE = "8ca7004b0ca923fa4f6cd7a08d2f5b16c02bd0a7e6a6727a8ac24297e56bd489"


def audit(source=ROOT / "ForeverAccountBook"):
    lua = LuaRuntime(unpack_returned_tuples=True)
    ns = lua.table()
    for name in ("QuestData", "LootData"):
        lua.execute((source / (name + ".lua")).read_text(encoding="utf8"), "ForeverAccountBook", ns)
    issues = defaultdict(list)
    coverage = {group: defaultdict(Counter) for group in ("zone", "faction", "level_band")}
    totals = Counter()
    review = []
    after = {}
    mapped = set()
    for qid in sorted(ns.QuestIDs.values()):
        q = ns.QuestIndex[qid]
        ids = sorted(q.parents.values())
        after[qid] = sorted(q.children.values())
        tasks = list(q.objectives.values())
        positions = sum(bool(t.map) for t in tasks)
        if positions:
            mapped.add(qid)
        stats = Counter(
            quests=1,
            positive_xp=int(bool(q.xp and q.xp > 0)),
            mapped_objectives=int(bool(positions)),
            partial_objectives=int(0 < positions < len(tasks)),
            start_finish_xp_objective=int(bool(positions and q.start and q.finish and q.xp and q.xp > 0)),
        )
        totals.update(stats)
        band = ((q.min - 1) // 10) * 10 if q.min else 0
        for group, key in (("zone", q.zone), ("faction", q.faction or "Both"),
                           ("level_band", f"{band+1}-{band+10}" if q.min else "unknown")):
            coverage[group][key].update(stats)
        for key, flag in (
            ("missing_start", not q.start), ("missing_finish", not q.finish),
            ("partial_objectives", 0 < positions < len(tasks)),
            ("zero_minimum", not q.min), ("multiple_parents", len(ids) > 1),
        ):
            if flag:
                issues[key].append(qid)
        for pid in ids:
            parent = ns.QuestIndex[pid]
            if not parent or qid not in parent.children.values():
                issues["orphan_parent"].append((qid, pid))
            elif parent.faction and q.faction and parent.faction != q.faction:
                issues["faction_disagreement"].append((qid, pid))
        for child in after[qid]:
            if not ns.QuestIndex[child] or qid not in ns.QuestIndex[child].parents.values():
                issues["orphan_child"].append((qid, child))
        review.append((qid, q.min, q.max, q.faction, q.race, sorted(q.classes.keys()) if q.classes else [],
                       q.event, q.repeatable, q.cadence, q.observed, q.startItem, q.repReq, ids, after[qid],
                       q.parentMode, sorted(q.excludes.values()) if q.excludes else [], q.access, q.profession,
                       q.skill, q.starterID, q.finisherID))
    seen = set()

    def walk(node, path):
        if node in path:
            issues["loops"].append(path[path.index(node):] + [node])
            return
        if node in seen:
            return
        seen.add(node)
        for child in after.get(node, ()):
            walk(child, path + [node])

    for node in after:
        walk(node, [])
    wings = defaultdict(set)
    for wing in ns.LootData.values():
        if wing.raid:
            continue
        totals["wings"] += 1
        for entry in wing.quests.values() if wing.quests else []:
            qid = entry.id
            totals["associations"] += 1
            wings[qid].add(wing.name)
            q = ns.QuestIndex[qid]
            review.append((wing.name, qid, entry.side, entry.min))
            if not q:
                issues["unknown_atlas_quest"].append(qid)
                continue
            if not entry.min:
                issues["missing_atlas_minimum"].append((qid, wing.name))
            elif entry.min != q.min:
                issues["conflicting_minimum"].append((qid, wing.name, q.min, entry.min))
            if q.faction and entry.side and entry.side not in ("Both", q.faction):
                issues["atlas_faction"].append((qid, wing.name))
    totals["wing_quests"] = len(wings)
    totals["mapped_wing_objectives"] = len(mapped.intersection(wings))
    for qid, locations in sorted(wings.items()):
        if len(locations) > 1:
            issues["cross_wing"].append((qid, sorted(locations)))
        if ns.QuestIndex[qid] and ns.QuestIndex[qid].kind != "dungeon":
            issues["other_kind"].append(qid)
    for key in ("loops", "orphan_parent", "orphan_child", "unknown_atlas_quest", "atlas_faction"):
        issues.setdefault(key, [])
    counts = {key: len(v) for key, v in issues.items()}
    digest = sha256(json.dumps([review, issues, totals], sort_keys=True).encode()).hexdigest()
    return dict(counts=counts, totals=totals, fingerprint=digest, coverage=coverage, issues=issues)


def verify(report):
    if report["fingerprint"] != BASELINE:
        raise ValueError("Quest gates, links or coverage changed. Inspect audit_quests.py --details before review. "
                         + report["fingerprint"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--details", action="store_true", help="Include zone, faction, level band and ID breakdowns")
    parser.add_argument("--check", action="store_true", help="Reject drift from the reviewed snapshot")
    args = parser.parse_args()
    report = audit()
    print(json.dumps(report if args.details else {k: report[k] for k in ("counts", "totals", "fingerprint")},
                     sort_keys=True, indent=2))
    if args.check:
        verify(report)
