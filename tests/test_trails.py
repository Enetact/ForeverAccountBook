"""Exercise manual trail editing, compass protection, limits and map data with Lua 5.1."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
function CreateFrame() return {RegisterEvent=function() end,SetScript=function() end} end
function GetServerTime() return 12345 end
function print() end
ns={key="main",CurrentLanguage=function() return "enUS" end}
ns.Navigate=function(t,m) tab=t;mode=m end
ns.FillInput=function(s) typed=s end
ns.Changed=function() end
ns.Explore={menu=function(name,entries) title=name;menu=entries end}
local refreshes=0
ns.MapPins={refresh=function() refreshes=refreshes+1 end,count=function() return refreshes end}
""")
for name in ("Gear","Goals","LootData","BisData","Rewards","QuestData","Catalog","Access",
             "Sources","Upgrades","Planner","Journey","Insights","Navigation","Guide","Circuits","Farming","Trails"):
    lua.execute((src / f"{name}.lua").read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)

lua.execute(r"""
local T,N,P=ns.Trails,ns.Nav,ns.Planner
local c={class="PRIEST",name="Player",level=20,raceToken="Human",faction="Alliance",completed={},active={}}
local alt={class="MAGE",name="Other",level=19,raceToken="Human",faction="Alliance",completed={}}
ForeverAccountBookDB={characters={main=c,other=alt}}
local secret={}
function issecretvalue(v) return v==secret end
local inside,combat,where,scale=false,false,1429,true
function InCombatLockdown() return combat end
function IsInInstance() return inside,inside and "party" or "none" end
C_Map={
    GetBestMapForUnit=function() return where end,
    GetPlayerMapPosition=function() return {x=.1,y=.2} end,
    GetMapWorldSize=function() if scale then return 1000,2000 end end,
    GetMapInfo=function(m) if m<5000 then return {name="Map "..m} end end
}
local function click(r,mouse) return r.action(mouse or "LeftButton") end
local function action(name)
    for _,v in ipairs(menu) do if v.name==name then return v.fn() end end
    error("Unknown menu item "..name)
end
local function cmd(s,arg) return T.command(c,s,arg) end
local function nth(n) return T.points(c)[n] end
local function summary() return T.summary(c) end
local function count() return summary().count end
local function eq(a,b) assert(a==b,tostring(a).." versus "..tostring(b)) end
eq(T.summary(nil).total,0)
eq(count(),0);eq(summary().index,0);eq(summary().active,false)
assert(not T.step(c,1) and not T.toggle(c) and not T.undo(c))
assert(not T.input(c,4,"   ") and not T.input(c,4,string.rep("a",49)))
assert(not T.add(c,secret) and not T.add(c,{map=secret,x=0,y=0}))
assert(not T.input(c,2,"0 0") and not T.input(c,2,"1429 101 0"))
assert(not T.input(c,2,"9999 10 20") and not T.input(alt,2,"here"))
eq(c.trailBook,nil)
assert(cmd("trails","   Copper  |  loop  "))
eq(tab,106);eq(mode,2);eq(summary().name,"Copper loop")
assert(cmd("trail","copper LOOP"));eq(summary().total,1)
local stale=T.rows(c,2)[1]
inside=true
assert(not cmd("trailadd","here Gate"))
inside=secret
assert(not cmd("trailadd","here"))
inside=false;combat=true
assert(not cmd("trailadd","here") and not T.rows(c,2)[1].origin)
combat=secret
assert(not cmd("trailadd","here"))
combat=false;where=secret
assert(not cmd("trailadd","here"))
where=1429
assert(cmd("trailadd","here Gate"))
eq(nth(1).label,"Gate");eq(nth(1).x,10);eq(count(),1)
click(stale);eq(count(),1)
assert(not T.input(c,2,"1430 10 20 Another zone"))
assert(T.input(c,2,"40,40 Lake"))
eq(summary().length,500)
assert(T.toggle(c));eq(summary().length,1000)
scale=false;eq(summary().length,nil);scale=true
eq(c.fabPoint,nil)
assert(T.follow(c,1));assert(summary().active)
assert(cmd("prevstop"));eq(summary().index,2)
assert(cmd("nextstop"));eq(summary().index,1)
assert(T.toggle(c));assert(not cmd("prevstop"));eq(summary().index,1)
assert(cmd("nextstop"));assert(not cmd("nextstop"));eq(summary().index,2)
inside=true;assert(not T.follow(c,1));inside=false
combat=true;assert(not cmd("prevstop"));combat=false
eq(summary().index,2)
assert(N.set(c,nth(2),42))
local manual=c.fabPoint
assert(not summary().active and not cmd("prevstop"))
assert(cmd("trailadd","1429 70 80 Far end"))
eq(c.fabPoint,manual);eq(c.guideWatch,42)
local rows=T.rows(c,1)
eq(rows[3].loc.number,3);eq(rows[3].origin.map,1429)
rows[1].loc.x=90;eq(nth(1).x,10)
click(rows[1],"RightButton");action("Move to end")
eq(nth(1).label,"Lake");eq(summary().index,1);eq(c.fabPoint,manual)
click(T.rows(c,3)[1]);action("Move down")
eq(summary().index,2);eq(nth(2).label,"Lake")
click(T.rows(c,3)[1]);action("Remove stop")
eq(count(),2);eq(summary().index,1)
assert(T.undo(c) and not T.undo(c));eq(count(),3)
click(T.rows(c,3)[1]);action("Edit label or coordinates")
eq(mode,2);assert(typed:match("^#1 "))
assert(not T.input(c,2,"#1 1430 1 1 Other zone"))
assert(T.input(c,2,"#1 1429 1 1 Mill"))
assert(not T.input(c,2,typed))
eq(nth(1).label,"Mill");eq(count(),3)
eq(c.fabPoint,manual)
click(T.rows(c,1)[1]);eq(c.fabPoint.label,"Mill");eq(c.guideWatch,nil)
assert(summary().active)
click(T.rows(c,3)[1]);action("Save to Places")
eq(c.places[1].label,"Mill")
local real
for _,id in ipairs(ns.QuestIDs) do
    local q=ns.QuestIndex[id]
    if q.name=="Kobold Camp Cleanup" and q.objectives and q.objectives[1] and q.objectives[1].map==1429 then real=id;break end
end
assert(real)
c.active={{id=real,title="Kobold Camp Cleanup",done=false}}
c.fieldSpots={{map=1429,x=95,y=14,label="Ore",kind="Ore"},{map=1430,x=1,y=2}}
click(T.rows(c,2)[2]);action("Gather")
eq(#T.rows(c,2),3)
eq(T.rows(c,2)[3].kind,"Gather")
click(T.rows(c,2)[2]);action("All")
for _,kind in ipairs({"Place","Gather","Farm","Quest","Compass"}) do
    local before=count()
    for _,r in ipairs(T.rows(c,2)) do
        if r.kind==kind then click(r);break end
    end
    eq(count(),before+1);eq(nth(count()).map,1429)
end
eq(nth(7).action,nil)
assert(T.input(c,4,"Spare"))
eq(summary().index,0)
click(T.rows(c,4)[2],"RightButton");action("Rename")
eq(mode,4);assert(not T.input(c,4,"#2 Copper loop"))
assert(T.input(c,4,"#2 Backups"));eq(summary().name,"Backups")
click(T.rows(c,4)[1],"RightButton");action("Delete trail…");action("Cancel")
eq(summary().total,2)
click(T.rows(c,4)[1],"RightButton");action("Delete trail…");action("Delete trail")
eq(summary().total,1);eq(summary().name,"Backups")
assert(T.undo(c));eq(summary().total,2)
click(T.rows(c,4)[1]);eq(mode,1)
for i=count()+1,36 do assert(T.input(c,2,"1429 10 "..i.." Stop "..i)) end
assert(not T.add(c,nth(1)));eq(count(),36);eq(T.rows(c,1)[36].loc.number,36)
for i=3,8 do assert(T.input(c,4,"Trail "..i)) end
assert(not T.input(c,4,"Overflow"));eq(summary().total,8)
assert(cmd("trails","Copper loop"));eq(count(),36)
assert(ns.MapPins.count()>=36)
assert(T.add(alt,nth(2)));eq(T.summary(alt).total,1)
assert(not T.follow(alt,1));assert(T.undo(alt));eq(T.summary(alt).total,0)
eq(count(),36)
alt.trailBook={list={{name="Broken",points={false,{map=12,x=0,y=0},nth(1),{map=1430,x=1,y=2}},index=99}}}
eq(T.summary(alt).count,1);eq(T.summary(alt).index,1)
assert(#ns.issues==0)
""")
print("Trails passed under Lua 5.1 with the real compass, quest circuit and farm catalog.")
