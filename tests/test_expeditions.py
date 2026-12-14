"""Offline Lua 5.1 checks for dungeon planning and visit review."""
from pathlib import Path

from lupa.lua51 import LuaRuntime


src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
ns={key="p"}
date=os.date
function time() return 10000 end
function CreateFrame() return {SetScript=function() end,RegisterEvent=function() end} end
function ns.CurrentLanguage() return "enUS" end
function ns.Navigate(t,m,d,b) tab=t;mode=m;dungeon=d;boss=b end
function IsShiftKeyDown() return shift end
function issecretvalue(v) return v=="secret" end
local queries=0
function GetNumGroupMembers() queries=queries+1;return 4 end
function queryCount() return queries end
function IsInRaid() return false end
function UnitLevel(u) return u=="party3" and 27 or 30 end
function UnitIsConnected(u) return u~="party2" end
function UnitGroupRolesAssigned(u)
    return ({player="HEALER",party1="TANK",party2="DAMAGER",party3="secret"})[u]
end
""")
for name in ("LootData","BisData","Access","Goals","Gear","Catalog","Sources","Upgrades",
             "Planner","Journey","Insights","QuestData","Navigation","Guide","GuidePages","Expeditions"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute("""
local E,J=ns.Expeditions,ns.Journey
local c={name="Player",class="PRIEST",level=30,faction="Horde",zone="Gnomeregan",
    gear={},bagFree=8,durability=.43,bags={},bank={},talents={tree=2,points={0,21,0}},
    bookProfile="Shadow|Pre-raid",active={{id=2841,title="Rig Wars",objectives={"[-] Test step"}}},completed={},
    access={{name="Gnomeregan",kind="Shortcut",status="Bank record",detail="Retrieve Workshop Key"}},
    lockouts={{name="Gnomeregan",reset=11000}}}
local alt={name="Alt",class="MAGE",level=60,faction="Alliance",race="Human",zone="Dun Morogh",gear={}}
ForeverAccountBookDB={characters={p=c,a=alt},ui={},schema=1}
local function page(t,m,ch) return ns.ExpeditionRows(ch or c,t,m) end
local function find(rows,name)
    for _,r in ipairs(rows) do if r.name==name or r.id==name or r.questKey==name then return r end end
end
local function click(r,button) assert(r and r.action);r.action(button or "LeftButton") end
local list=page(55,1)
assert(#list==37 and list[1].name=="Gnomeregan")
click(list[1]);assert(tab==55 and mode==2)
local pre=page(55,2)
assert(find(pre,"Shortcut").value=="Bank record" and find(pre,"Saved instance").value=="Recorded")
assert(find(pre,"Bags and repairs").note:find("43%%"))
assert(find(pre,"Gear plan").note:find("Shadow") and find(pre,"Gear plan").note:find("Holy"))
local party=find(pre,"Party check")
assert(party.value=="4 / 5" and party.note:find("Tank 1") and party.note:find("Heal 1"))
assert(party.note:find("1 unknown") and party.note:find("1 offline") and party.extra:find("1 observed below"))
click(find(pre,"Approach"));assert(c.fabPoint.map==1426 and c.fabPoint.x==24.3)
local quests=page(55,3)
assert(find(quests,2841).value=="In log" and find(quests,2841).note=="[-] Test step")
assert(not find(quests,2929) and find(quests,2843).note:find("Rig Wars"))
click(find(quests,2843),"RightButton");assert(tab==40 and mode==2 and ns.Guide.selected[c]==2843)
shift=true;click(find(quests,2843));shift=false
assert(ns.Guide.selected[c]==2841 and mode==1)
local loot=page(55,4)
local scepter=assert(find(loot,9457))
assert(scepter.verdict=="Upgrade")
click(scepter);assert(tab==35 and ns.Insights.detail.id==9457)
c.bookSets={Test={name="Custom plan",phase="Custom",items={[16]={id=9457,name=scepter.name}}}}
c.bookSet="Test"
local planned=assert(find(page(55,4),9457))
assert(planned.kind=="Plan target" and planned.verdict=="Upgrade")
assert(find(page(55,2),"Gear plan").note:find("Custom plan"))
c.bookSet=nil
click(scepter,"RightButton");assert(J.tracked(c,9457))
click(find(loot,"Dark Iron Ambassador"));assert(tab==16 and boss.name=="Dark Iron Ambassador")
local before=queryCount()
E.open(alt,"Gnomeregan")
local altprep=page(55,2,alt)
assert(find(altprep,"Party check").value=="Offline" and queryCount()==before)
assert(not find(altprep,"Approach").action)
assert(not find(page(55,3,alt),2841) and find(page(55,3,alt),2929))
for _,d in ipairs(ns.LootData) do
    E.open(alt,d)
    for m=2,4 do
        local out,info,empty=page(55,m,alt)
        assert(type(info)=="string" and (#out>0 or empty))
        for _,r in ipairs(out) do
            assert(r.name and r.note and r.kind and r.value,d.name)
        end
    end
end
assert(queryCount()==before and page(55,2)[1].name=="Gnomeregan")
assert(#page(56,1,alt)==0)
local function visit(start,elapsed,xp,first,net,name)
    return {name=name or "Gnomeregan",start=start,elapsed=elapsed,finish=start+elapsed,xp=xp,net=net,deaths=1,
        kills=1,bosses={["Dark Iron Ambassador"]=first},loot={9457,9457,999999}}
end
local a,b,z=visit(8000,900,120,175,50),visit(5500,1200,100,210,-50),visit(2000,1000,120,190,100)
local partial=visit(4800,20,20,10,2)
partial.bosses={Grubbis=10}
c.visits={a,b,partial,z}
click(page(56,1)[1]);assert(tab==56 and mode==2)
local summary=page(56,2)
assert(find(summary,"Compare earlier visits").value==2)
assert(find(summary,"Dark Iron Ambassador").note:find("-0m 25s",1,true))
assert(find(summary,"Plan a return").note:find("active now"))
click(find(summary,"Dark Iron Ambassador"));assert(tab==16)
c.active={{id=2841,title="Rig Wars",done=true}}
assert(find(page(56,2),"Rig Wars").value=="Turn in")
assert(find(page(55,3),2841).value=="Turn in")
local drops=page(56,3)
assert(#drops==2 and find(drops,9457).note:find("2 observed") and find(drops,999999))
local stats=page(56,4)
assert(find(stats,"Visit time").value=="-3m 20s")
assert(find(stats,"Experience").value=="+10.0")
assert(find(stats,"Reals net").value=="Unknown")
E.review(c,b)
assert(find(page(56,4),"Experience").value=="-20.0")
E.review(c,partial)
local mixed=page(56,4)
assert(mixed[1].note:find("mixed coverage"))
assert(find(mixed,"XP per hour").value=="Unknown")
E.review(c,z);assert(find(page(56,4),"No earlier baseline"))
E.review(alt,a);assert(tab==56 and mode==1 and #page(56,1,alt)==0)
local sm=visit(9700,15,0,2,0,"Scarlet Monastery")
sm.bosses={["Arcanist Doan"]=45}
J.sessions[c]={run=sm}
E.review(c,sm)
assert(page(56,2)[1].name:find("Library") and page(56,2)[1].value=="5m 0s")
sm.bosses={};sm.loot={}
assert(find(page(56,2),"Confirm the wing") and #page(56,3)==0)
assert(find(page(56,2),"Encounter timeline"))
J.sessions[c]=nil
assert(page(56,2)[1].name=="Gnomeregan")
local blank={name="No scan"}
E.open(blank,"Gnomeregan");assert(find(page(55,2,blank),"Party check").value=="Offline")
assert(find(page(55,2,blank),"Quests and chains").note:find("unscanned"))
assert(#page(55,3,blank)>=1)
print("PASS - 37 atlas entries, role and access checks, plans, quest chains, directions, exact wings, visits, medians and alt isolation")
""")
