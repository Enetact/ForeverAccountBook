"""Exercise the shipped effort estimator and live read-only event handlers in Lua 5.1."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

root = Path(__file__).resolve().parent
src = root.parent / "ForeverAccountBook"
mock = next(x.value for x in ast.walk(ast.parse((root / "test_ui.py").read_text(encoding="utf8")))
            if isinstance(x, ast.Constant) and isinstance(x.value, str) and "function emit(event," in x.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r"""
local stamp=1700000000
function advance() stamp=stamp+30 end
function GetServerTime() return stamp end
COMBATLOG_XPGAIN_FIRSTPERSON="%s dies, you gain %d experience."
COMBATLOG_XPGAIN_EXHAUSTION1="%s dies, you gain %d experience. (%s exp %s bonus)"
zone=1442;rest=2
C_Map={GetBestMapForUnit=function() return zone end}
function GetRestState() return rest end
function UnitLevel() return 31 end
function UnitIsDead() return not alive end
function UnitName() return "Bloodfury Harpy" end
function UnitGUID() return guid end
function IsInGroup() return grouped or false end
function IsInInstance() return inside or false end
function issecretvalue(v) return v=="secret" end
function GetNumLootItems() return 1 end
function GetLootSlotLink() return link end
function GetLootSourceInfo() return lootGUID or guid,qty or 1,second end
""")
for name in ("Gear.lua", "Journey.lua", "QuestData.lua", "QuestEffort.lua"):
    lua.execute((src / name).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)

lua.execute(r"""
local F=ns.QuestEffort
local c={level=31}
ForeverAccountBookDB={characters={live=c}};ns.key="live"
local a={id=6282,objectives={"[-] Bloodfury Harpy slain: 2/7","[+] Bloodfury Ambusher 7/7",
    "[+] Slayer", "[+] Roguefeather"},counts={{have=3,need=7}}}
local b={id=86576,objectives={"[-] 3/15 Glittering Sunstone"}}
local harpies,trinkets=ns.QuestIndex[a.id],ns.QuestIndex[b.id]
c.active={a,b}
local function direct() return F.estimate(c,harpies,a) end
local function drops(rate) return F.estimate(c,trinkets,b,rate) end
assert(direct().kills==4 and direct().groups[4022].kills==4 and not direct().killXP)
assert(F.estimate(c,harpies).kills==28)
assert(F.estimate(c,trinkets).items==15)
assert(not drops().kills and drops().items==12)
assert(drops(25).assumed and drops(25).assumedKills==48 and not drops(25).killXP)
assert(drops(50).kills==24 and drops(75).kills==16 and drops(100).kills==12)
assert(not drops(49).kills and not drops("25").kills)
assert(not F.estimate(c,trinkets,a).items)
a.counts[1].need=9;assert(not direct().kills)
a.counts=nil;assert(direct().kills==5)
a.done=true;assert(not direct().kills);a.done=false
b.objectives[1]="[+] Acquired";assert(not drops().items)
b.objectives[1]="[-] 3/15"
assert(not F.estimate(c,{objectives={{kind="talkTo",id=4022,count=1}}}).kills)
local elemental=F.estimate(c,ns.QuestIndex[6393],{objectives={"[-] 0/10 Incendrites"}},25)
assert(elemental.items==10 and elemental.kills==40 and elemental.assumed)
local function gain(i,text)
    advance()
    guid="Creature-0-12-0-33-4022-"..i
    emit("CHAT_MSG_COMBAT_XP_GAIN",text or "Bloodfury Harpy dies, you gain 100 experience.")
end
local function loot(id)
    link="|Hitem:"..id..":0|h[item]|h"
    emit("LOOT_READY");emit("LOOT_OPENED")
end
-- No item/chat/quest XP or uninspected corpse counts can teach a yield.
gain(1,"You gain 999 experience.")
gain(2,"Other Mob dies, you gain 99 experience.")
gain(3,"secret")
alive=true;gain(4);alive=nil
inside=true;gain(5);inside=nil
grouped=true;gain(6);grouped=nil
gain(7);loot(277936)
gain(7);loot(277936)
gain(8);loot(1234)
assert(not direct().killXP and not drops().kills)
gain(9);loot(277936)
assert(direct().killXP==500 and not direct().minutes and not drops().kills)
gain(10);loot(1234)
assert(direct().minutes==2.5 and not drops().kills)
gain(11);lootGUID="secret";loot(277936);lootGUID=nil
gain(12);second="Creature-0-1-2-3-4-5";loot(277936);second=nil
gain(13);link=nil;emit("LOOT_OPENED")
assert(not drops().kills)
gain(14);loot(1234)
local d=drops(100)
assert(d.items==12 and d.kills==30 and d.killXP==3000 and d.minutes==15 and not d.assumed,d.detail)
assert(d.detail:find("2 items on 5 inspected",1,true))
assert(not F.estimate(c,{objectives={{kind="item",id=277936,count=9,map=1413}}}).kills)
assert(not F.estimate(c,{objectives={{kind="monster",id=4022,count=10,map=1413}}}).killXP)
assert(not F.estimate(c,{objectives={{kind="item",id=123,count=9},{kind="item",id=321,count=9}}},nil,50).kills)
-- Direct monster credit and items sourced from that mob overlap.
local both={id=123,objectives={{kind="monster",id=4022,count=7},{kind="item",id=277936,count=4}}}
local r=F.estimate(c,both)
assert(r.kills==10 and r.killXP==1000 and r.groups[4022].xp==1000)
both.objectives[1].count=12
assert(F.estimate(c,both).kills==12)
-- No sharing across contexts. None of this session's GUIDs become saved fields.
assert(not F.estimate({level=31},harpies,a).killXP)
zone=1413;assert(not direct().killXP);zone=1442
grouped=true;assert(not direct().killXP);grouped=nil
rest=1;assert(not direct().killXP)
for i=15,17 do gain(i,"Bloodfury Harpy dies, you gain 200 experience. (100 exp rested bonus)") end
assert(direct().killXP==1000)
emit("PLAYER_LEVEL_UP");assert(not direct().killXP)
rest=nil;gain(18);assert(not direct().killXP)
rest=2;COMBATLOG_XPGAIN_FIRSTPERSON="%1$s • +%2$d XP."
for i=20,22 do gain(i,"Bloodfury Harpy • +50 XP.") end
assert(direct().killXP==250)
for i=23,122 do gain(i,"Bloodfury Harpy • +60 XP.") end
assert(direct().killXP==300)
assert(#ns.issues==0)
for k in pairs(c) do assert(k=="level" or k=="active") end
-- Walking every real objective, even unsupported formats, must be safe.
local monsters,items=0,0
for _,id in ipairs(ns.QuestIDs) do
    local t=F.estimate(c,ns.QuestIndex[id])
    if t.kills then monsters=monsters+1 end
    if t.items then items=items+1 end
end
assert(monsters>400 and items>1000)
print("Quest workload and personal solo projections passed",monsters,items)
""")
