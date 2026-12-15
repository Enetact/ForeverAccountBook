"""Compile a local Forever snapshot. See docs/QuestData.md for inputs and provenance."""
from pathlib import Path
from collections import Counter, defaultdict
import argparse
import json
import re

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("snapshot", type=Path)
parser.add_argument("output", type=Path)
args = parser.parse_args()
folder = args.snapshot

def read(name):
    return (folder / name).read_text(encoding="utf8")

def load(name):
    return json.loads(read(name))

def catalog(filename):
    return {row["id"]: row for row in load(filename)["data"] if not row.get("internal")}

def numeric(s):
    return list(dict.fromkeys(map(int, re.findall(r"\d+", s or ""))))

def flat(v):
    return ",".join(map(str,v))

def clean(s):
    return " ".join(str(s).split()).replace("|","/").replace("^"," ").replace("~"," ")

quests = catalog("eq.html")
quests = {k:q for k,q in quests.items() if q["reqlevel"]<=60 and q["level"]<=60 and q["name"] and not q["name"].startswith("NYI ")}
# Forever hotfix on December 14, 2026. Only the repeatable Cenarion Circle
# quest is unavailable. Filter before building reciprocal chain links.
# https://worldofwarcraft.blizzard.com/en-us/news/24315281
quests.pop(8319, None)
zones = {k:v["name"] for k,v in catalog("qzones.json").items() if v["kind"] in ("city","zone")}
zoneid = {name:k for k,name in zones.items()}
area = {q["zone_id"]:zoneid[q["zone"]] for q in quests.values() if q["zone"] in zoneid}
items = {k:v["name"] for k,v in catalog("ei.html").items()}
npc = {k:v["name"] for k,v in catalog("qnpcs.json").items()}
obj = {}
for kind,table,d in [("creature","creatures",npc),("object","objects",obj)]:
    for id_,v in load("1.60.1.71346-"+kind+"_details.enUS.json")[table].items():
        if v.get("name"): d[int(id_)]=v["name"]

def coord(m,x,y,origin):
    if m in zones and x and y and 0<x<100 and 0<y<100:
        return (m,round(x,2),round(y,2),origin)

def position(v):
    for p in v.get("positions",[]):
        if p.get("instance") not in (0,1) and (p.get("instance"),p.get("uiMap"))!=(2991,2521): continue
        location=coord(p.get("uiMap"),100*(p.get("mapX") or 0),100*(p.get("mapY") or 0),"E")
        if location:return location

def point(a):
    return flat(a) if a else ""

def builds(key):
    for path in sorted(folder.glob("1.60.1.?????-"+key+".json"),reverse=True):
        if 70790<=int(path.name[7:12])<=71346:
            yield load(path.name)

# The player records refer to particular NPC and object interactions, avoiding
# accidental joins between entities from different namespaces with the same ID.
sites = defaultdict(dict)
offers = defaultdict(list)
takes = defaultdict(list)
for d in builds("npcs"):
    for entity in ("npcs","objects"):
        for id_,v in d.get(entity,{}).items():
            loc=position(v)
            key=(entity,int(id_))
            if loc: sites[entity].setdefault(int(id_),loc)
            for mode,index in (("offers",offers),("takes",takes)):
                for q in v.get(mode,{}):
                    if loc:index[int(q)].append((key,loc))
for d in builds("creatures"):
    for k,v in d.get("creatures",{}).items():
        loc=position(v)
        if loc: sites["npcs"].setdefault(int(k),loc)

# Read only position/id literals; do not execute external Lua.
def blocks(filename):
    data=read("pf-"+filename+".lua")
    return {int(i):s for i,s in re.findall(r"^  \[(\d+)\] = \{\n(.*?)^  \},",data,re.S|re.M)}

old=blocks("quests")
classic={}
for namespace,filename in [("npcs","units"),("objects","objects")]:
    for identifier,part in blocks(filename).items():
        xy=[]
        for x,y,area_id in re.findall(r"= \{ ([\d.]+), ([\d.]+), (\d+),",part):
            p=coord(area.get(int(area_id)),float(x),float(y),"C")
            if p:xy.append(p)
        if xy and len({p[0] for p in xy})==1:
            classic[namespace,identifier]=xy[0]

def old_pair(q,mode,entity,identifier):
    if not identifier or q not in old:return False
    field=re.search(r'\["'+mode+r'"\] = \{(.*?)\n    \},',old[q],re.S)
    if field:
        key="U" if entity=="npcs" else "O"
        row=re.search(r'\["'+key+r'"\] = \{(.*?)\}',field[1])
        return row and identifier in numeric(row[1])

def endpoint(q,start):
    qid=q["id"]
    idx=offers if start else takes
    existing=q["giver_id" if start else "ender_id"]
    label=q["giver"] if start else ""
    if start and q["start_item"]:
        return [label or items.get(q["start_item"],"Item #"+str(q["start_item"])),"","","item"]
    location=None
    entity="npcs"
    if not start and q["end_at"]:
        m,x,y=q["end_at"].split(",")
        location=coord(int(m),float(x),float(y),"D")
    for (source,i),at in idx[qid]:
        if existing and (source!="npcs" or i!=existing):continue
        existing=i
        entity=source
        location=location or at
        break
    if existing:
        label=label or (npc if entity=="npcs" else obj).get(existing,"")
        mode="start" if start else "end"
        if not location and old_pair(qid,mode,entity,existing):
            location=sites[entity].get(existing) or classic.get((entity,existing))
        if not location and q["giver_evidence" if start else "ender_evidence"]!="classicdb":
            location=sites[entity].get(existing)
        if not label:label=("NPC #" if entity=="npcs" else "Object #")+str(existing)
    return [clean(label),existing or "",point(location),entity if existing else ""]

records={}
for data in builds("quests.enUS"):
    for id_,v in data["quests"].items():
        i=int(id_)
        if i in quests and v.get("title","").strip().casefold()==quests[i]["name"].strip().casefold():
            records.setdefault(i,v)

# Position matching requires the same quest, line, objective type and quantity.
progress=defaultdict(dict)
for d in builds("objectives"):
    for id_,entries in d.get("quests",{}).items():
        for line,v in entries.items():
            pt=position(v)
            if pt:progress[int(id_)].setdefault((int(line),v.get("type"),v.get("required")),pt)
trusted=defaultdict(dict)
for key,data in load("polestar-quests.json").items():
    for e in data.get("objectives",[]):
        at=e.get("at",{})
        if at.get("status")!="trusted":continue
        q=quests.get(int(key))
        if not q:continue
        target=area.get(q["zone_id"])
        # Prefer a recorded cluster in the quest zone over a larger cluster
        # on a neighboring map. Ignore isolated observations.
        for v in sorted(at.get("value",[]),key=lambda p:(p.get("map")!=target,-p.get("counted",0))):
            if v.get("counted",0)<2:continue
            loc=coord(v.get("map"),v.get("x"),v.get("y"),"P")
            if loc:
                trusted[int(key)].setdefault((e["line"],e.get("type"),e.get("count")),loc)
                break

def objectives(i):
    rows=[]
    for line,o in enumerate(records.get(i,{}).get("objectives",[]),1):
        k=o.get("type","")
        count=o.get("amount",1)
        n=o.get("objectId")
        if not n or not k or count<1:continue
        target={"item":items,"monster":npc,"talkTo":npc,"gameObject":obj}.get(k,{})
        name=target.get(n,"")
        if not name or name.startswith(("DND","[DNT]","[PH]","DNT")):continue
        if k=="monster" and (name=="Credit" or name.endswith(" Credit Marker")):continue
        token=(line,"object" if k=="gameObject" else k,count)
        loc=trusted[i].get(token) or progress[i].get(token)
        if not loc and k in ("monster","talkTo","gameObject"):
            loc=sites["objects" if k=="gameObject" else "npcs"].get(n)
            if loc and k!="talkTo" and area.get(quests[i]["zone_id"])!=loc[0]:loc=None
        # Cities often record a trade, mail or bank retrieval instead of the
        # acquisition site for a quest located on another map.
        if loc and k=="item" and 1453<=loc[0]<=1458 and loc[0]!=area.get(quests[i]["zone_id"]):
            loc=None
        rows.append("~".join([clean(name),k,str(n),str(count),point(loc),str(line)]))
    return "^".join(rows)

parents={i:[p for p in numeric(v["previous"]) if p in quests and p!=i]for i,v in quests.items()}
children={i:[p for p in numeric(v["next"]) if p in quests and p!=i]for i,v in quests.items()}
for i,lst in parents.items():
    for j in lst:
        if i not in children[j]:children[j].append(i)
for i,lst in children.items():
    for j in lst:
        if i not in parents[j]:parents[j].append(i)

# Secret Communication may retain a stale 1-of-2 hint after the exclusion.
if 8318 in quests and not parents[8318] and not children[8318]:
    quests[8318]["step"] = quests[8318]["steps"] = None

stats=Counter()
lines=[]
for i,q in sorted(quests.items()):
    start=endpoint(q,True)
    finish=endpoint(q,False)
    tasks=objectives(i)
    flags={"repeatable":"R","daily":"RD","weekly":"RW","no":""}[q["repeat"]]
    if q["event"]=="yes":flags+="E"
    if i in records:
        flags+="F"
        stats["observed"]+=1
    cls=q["class"].replace(" ","").upper()
    side=q["faction"].title() if q["faction"]!="both" else ""
    zone=q["zone"]
    if not zone:
        p=start[2] or finish[2]
        if p:zone=zones[int(p.split(",")[0])]
    rewards=numeric(q["reward_ids"])
    choices=numeric(q["choice_ids"])
    if i in records:
        for key,lst in [("items",rewards),("choices",choices)]:
            for v in records[i].get("rewards",{}).get(key,[]):
                if v.get("itemId") and v["itemId"] not in lst:lst.append(v["itemId"])
    row=[i,clean(q["name"]),q["level"],q["reqlevel"],clean(zone) or "Unassigned",side,cls,flags,
         q["type"],q["maxlevel"] or "",q["race"],flat(parents[i]),flat(children[i]),*start,*finish,
         flat(rewards),flat(choices),q["xp"] or "",q["money"] or "",q["reputation"],q["req_rep"],
         q["start_item"] or "",tasks,q["spell_id"] or "",q["category"],q["step"] or "",q["steps"] or "",q["currency"]]
    s="|".join(map(str,row))
    assert len(s.split("|"))==34 and "]==]" not in s and "\n" not in s, (i,s)
    lines.append(s)
    for key,t in [("start",start),("finish",finish)]:
        if t[0]:stats[key+" label"]+=1
        if t[2]:stats[key+" "+t[2][-1]]+=1
    for key,ok in {"chain":parents[i] or children[i],"rewards":rewards or choices,"objectives":tasks,"xp":q["xp"],"all":True}.items():
        if ok:stats[key]+=1
    for task in tasks.split("^") if tasks else []:
        stats["task"]+=1
        if task.split("~")[4]:stats["pt "+task.split("~")[4][-1]]+=1
print(stats)
maps="\n".join("    ["+str(i)+"]="+json.dumps(name,ensure_ascii=False)+","for i,name in sorted(zones.items()))
# Keep the runtime and license block from the working project. Only the data
# and UI map entries change. The original file is never modified on errors.
base=Path(__file__).resolve().parents[1] / "ForeverAccountBook" / "QuestData.lua"
template=base.read_text(encoding="utf8")
template,count=re.subn(r"local maps=\{\n.*?\n\}\nlocal raw=\[==\[\n.*?\n\]==\]",
                       "local maps={\n--MAPS--\n}\nlocal raw=[==[\n--DATA--\n]==]",
                       template,flags=re.S)
if count!=1:raise ValueError("Expected one compact data section in QuestData.lua")
out=template.replace("--MAPS--",maps).replace("--DATA--","\n".join(lines))
args.output.write_text(out,encoding="utf8",newline="\n")
