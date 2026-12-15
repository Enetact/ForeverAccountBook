"""Run reference joins, rank math, local goals and change history in Lua 5.1."""
from pathlib import Path
import re

from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
data = (src / "Renown.lua").read_text(encoding="utf8")
faction_ids, entries = {}, set()
for key, name, links in re.findall(r'^    \[(\d+)\]=\{name="([^"]+)",side="[^"]*",links="([^"]*)"', data, re.M):
    faction_ids[name] = int(key)
    for quest, delta in re.findall(r"(\d+)([+-]\d+)", links):
        entries.add((name, int(quest), int(delta)))
assert len(faction_ids) == len(set(faction_ids.values())) == 53
assert len(entries) == 4448
assert len({qid for _, qid, _ in entries}) == 3714
assert len(re.findall(r"^\d+\|[4-8]\|\d+\|", data, re.M)) == 518

lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
function CreateFrame() return {RegisterEvent=function() end,SetScript=function() end} end
function GetServerTime() return 1000 end
function date(_,t) return tostring(t) end
ns={key="main",CurrentLanguage=function() return "enUS" end}
ns.Navigate=function(t,m) tab=t;mode=m end
""")
ns = lua.globals().ns
for file in ("Gear","Goals","LootData","BisData","Rewards","QuestData","Catalog","Access",
             "Sources","Upgrades","Planner","Journey","Insights","Navigation","Guide","Renown"):
    lua.execute((src / f"{file}.lua").read_text(encoding="utf8"), "ForeverAccountBook", ns)

expected = set()
for qid in ns.QuestIDs.values():
    rep = ns.QuestIndex[qid].reputation or ""
    for name, amount in re.findall(r"([^,]+) ([+-]\d+)", rep):
        expected.add((name.strip(), qid, int(amount)))
assert entries == expected
for group in ns.Rewards.values():
    if group.id:
        assert faction_ids[group.name] == group.id

lua.execute("""
local R=ns.Renown
local dawn={name="Argent Dawn",id=529,reaction=5,value=4790,max=6000,absolute=7790}
local c={name="Player",class="PRIEST",level=60,faction="Horde",raceToken="Troll",
    bookProfile="Shadow|Pre-raid",active={},completed={},gear={},bank={},bags={},
    reps={dawn,{id=729,name="Frostwolf Clan",reaction=7,value=20000,max=21000,absolute=41000}}}
local alt={name="Other",class="MAGE",level=27,faction="Alliance",reps={{id=529,name="Aube d'argent",reaction=4,value=0,max=3000}}}
ForeverAccountBookDB={characters={main=c,alt=alt},ui={}}
local function locate(rows,k,id)
    for _,r in ipairs(rows) do if r[k]==id then return r end end
end
local function rows(t,m,character)
    return ns.RenownRows(character or c,t,m)
end
for _,partial in ipairs({{}, {reps={{name="Unnamed"}}}, {reps={{id=529,reaction=5}}}}) do
    for t=66,67 do for m=1,4 do
        local list,note=rows(t,m,partial)
        assert(type(list)=="table" and type(note)=="string")
    end end
end
assert(R.summary(nil).known==0)
assert(#ns.RenownRows(nil,66,1)==0)
assert(not locate(rows(66,1),"factionID",730))
assert(not locate(rows(66,1),"factionID",890))
local top=R.summary(c)
assert(top.known==2 and top.pinned==0 and top.nearest=="Frostwolf Clan" and top.remaining==1000)
assert(rows(66,3)[1].factionID==729)
assert(R.open(c,529) and tab==67 and mode==1)
assert(R.selected(c)==529 and R.open(alt,"Argent Dawn") and R.selected(alt)==529)
assert(rows(67,1,alt)[1].name=="Aube d'argent")
assert(not R.watch(c,529,9))
assert(R.watch(c,529,7))
assert(rows(66,2)[1].value=="13210 left" and R.summary(c).pinned==1)
assert(R.summary(alt).pinned==0 and not alt.repGoals)
assert(locate(rows(67,1),"name","Exalted").value=="34210 left")
assert(locate(rows(67,3),"id",13724).note:find("Rank met",1,true))
locate(rows(67,3),"id",13482).action("RightButton")
assert(c.repGoals[529]==6)
assert(R.open(c,729,3) and mode==3)
local tome=locate(rows(67,3),"id",19309)
assert(tome and tome.kind=="Exalted" and tome.note:find("1000 left",1,true))
tome.action("RightButton")
assert(c.repGoals[729]==8)
assert(R.open(c,529))
R.capture(c,100);R.capture(c,101)
local log=c.repJournal[529]
assert(#log==1 and log.seen==101 and not alt.repJournal)
dawn.value=5990;dawn.absolute=8990;R.capture(c,102)
dawn.reaction=6;dawn.value=25;dawn.absolute=9025;dawn.max=12000;R.capture(c,103)
assert(#log==3 and rows(67,4)[2].value=="+35")
assert(R.summary(c).reached==1)
dawn.value=5;dawn.absolute=9005;R.capture(c,104)
assert(rows(67,4)[2].value=="-20")
dawn.value=0;dawn.absolute=9000;R.capture(c,95)
assert(#log==4 and log[1].absolute==9005)
c.reps={};R.capture(c,110)
assert(rows(67,1)[1].note:find("Last known",1,true))
assert(R.summary(c).known==0 and #log==4)
c.reps={{id=529,name="Argent Dawn",reaction=6}};R.capture(c,111)
assert(#log==4)
c.reps={dawn}
for n=1,40 do dawn.value=n;dawn.absolute=9000+n;R.capture(c,120+n) end
assert(#log==32 and log[1].absolute==9040)
assert(R.watch(c,529,nil) and not c.repGoals[529])
local low={reps={{id=87,name="Bloodsail Buccaneers",reaction=3,value=200,max=3000,absolute=-2800}}}
R.capture(low,1);low.reps[1].absolute=-2850;low.reps[1].value=150;R.capture(low,2)
R.open(low,87)
assert(rows(67,4,low)[2].value=="-50")
-- The one-time quest remains valid, but no repeatable reputation hand-in follows.
assert(ns.CatalogByID(8319).name=="Alabaster Plate Pauldrons")
assert(R.open(c,609))
local circle=rows(67,2)
assert(locate(circle,"questKey",8318).value=="+100")
assert(not locate(circle,"questKey",8319) and not locate(circle,"questKey",8324))
c.completed={8318}
circle=rows(67,2)
assert(not locate(circle,"questKey",8318) and not locate(circle,"questKey",8319))
c.completed={}
assert(R.open(c,21))
local gain=locate(rows(67,2),"questKey",189)
assert(gain and gain.value=="+100" and gain.extra:find("Bloodsail Buccaneers -500",1,true))
assert(not locate(rows(67,2),"questKey",210))
assert(R.open(c,87))
local loss=locate(rows(67,2),"questKey",189)
assert(loss.kind=="Loss" and loss.value=="-500")
c.completed={189,5218}
assert(not locate(rows(67,2),"questKey",189))
R.open(c,529)
assert(locate(rows(67,2),"questKey",5218).note:find("Check reset",1,true))
local capped={reps={{id=529,name="Argent Dawn",reaction=8}}}
R.capture(capped,1)
assert(R.summary(capped).exalted==1 and R.summary(capped).remaining==nil)
assert(#rows(66,3,capped)==0)
local many={reps={}}
for i=1,135 do
    many.reps[i]={id=20000+i,name="Faction "..i,reaction=4,value=i,max=3000}
end
R.capture(many,1)
assert(many.repJournal[20128] and not many.repJournal[20129])
for n=1,24 do assert(R.watch(many,20000+n,6)) end
assert(not R.watch(many,20025,6) and R.watch(many,20001,7))
""")
print("Faction planner OK, 53 factions, 4,448 quest adjustments and 518 item requirements.")
