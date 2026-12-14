"""Visit, receipt, quest and HUD tests against the WoW frame double and Lua 5.1."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

here=Path(__file__).parent
src=here.parent/"ForeverAccountBook"
ui=ast.parse((here/"test_ui.py").read_text(encoding="utf8"))
mock=next(n.value for n in ast.walk(ui) if isinstance(n,ast.Constant) and isinstance(n.value,str) and "function emit(event," in n.value)
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock+r"""
now=100000
secret={}
function issecretvalue(v) return v==secret end
function GetServerTime() return now end
function InCombatLockdown() return combat end
function IsInInstance() return inside,kind or "party" end
function GetInstanceInfo() return location end
function ns.Navigate(t,m,d,b) target={tab=t,mode=m,d=d,b=b} end
function ns.VisitCharacter(k,t,m) target={key=k,tab=t,mode=m} end
function ns.CurrentLanguage() return "enUS" end
function ns.Changed() end
ns.key="main"
""")
for name in ("LootData","BisData","Goals","Gear","Planner","Journey","Navigation","QuestData","Access",
             "Insights","Guide","Expeditions","Encounters","Hunts","Splits","DungeonPrep","RunCompanion"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf-8-sig"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local c={name="First Last",class="PRIEST",level=30,gear={},bank={},bags={},active={},completed={},
    faction="Alliance",raceToken="Human",zone="Dun Morogh"}
local alt={name="Ash",class="MAGE",level=19,gear={},active={},faction="Horde"}
ForeverAccountBookDB={characters={main=c,alt=alt},ui={notices="Off"}}
local J,R,B=ns.Journey,ns.RunCompanion,ns.Expeditions.prep
local d=B.lookup("Gnomeregan")
local lib=B.lookup("Scarlet Monastery: Library")
local A,Boss="Grubbis","Electrocutioner 6000"
local function click(r,button) assert(r and r.action);r.action(button or "LeftButton") end
local function eq(a,b) assert(a==b,tostring(a).." versus "..tostring(b)) end
local function find(m,key,v)
    for _,r in ipairs(R.rows(c,m)) do if r[key]==v then return r end end
end
local function pick(m,v) return find(m,"name",v) end
local function summary() return R.summary(c) end
local function box(parent,x,y,w,h)
    local t=parent:CreateTexture()
    t:SetSize(w,h);return t
end
local function label(parent,x,y,w,h) return parent:CreateFontString() end
local function button(parent,x,y,w,h,caption,fn)
    local t=CreateFrame("Button",nil,parent)
    t:SetScript("OnClick",fn);return t
end
local driverIndex=#objects+1
R.install({button=button,box=box,label=label,paint=function() end,bar=function() return function(v) meter=v end end})
local driver=objects[driverIndex]
assert(not ForeverAccountBookRunCompanion and not summary().enabled)
eq(summary().source,"No visit")
eq(#R.rows(c,1),0);eq(#R.rows(c,2),0);eq(#R.rows(c,3),0)
assert(not R.summary(nil).dungeon)
R.board(c);eq(target.tab,108)
c.dungeonChoice=d.name
R.board(c);eq(target.tab,115);eq(summary().source,"Preview")
assert(summary().preview and not summary().live and not summary().elapsed and not summary().progress)
eq(summary().dungeon,d)
local n=0
for _,b in ipairs(d.bosses) do if not b.extra then n=n+1 end end
eq(#R.rows(c,1),n)
for i,v in ipairs(R.rows(c,1)) do
    eq(v.number,i);eq(v.name,v.boss.name)
    assert(not v.killed and not v.atSeconds and v.action and v.extra)
end
click(pick(1,A));eq(target.tab,16);eq(target.d,d);eq(target.b.name,A)
click(pick(1,A),"RightButton");eq(target.tab,74)
assert(summary().linked>0)
local q=R.rows(c,2)[1]
c.active={{id=q.questKey,title="Visit quest",done=false,objectives={"[ ] Objective"}}}
eq(summary().quests,1);eq(summary().ready,0)
eq(pick(2,"Visit quest").value,"In log")
c.active={{id=q.questKey,title="Visit quest",done=true}}
eq(summary().ready,1);eq(pick(2,"Visit quest").value,"Turn in")
click(pick(2,"Visit quest"));eq(target.tab,40)
-- Shared IDs count once across a wing, but remain discoverable at either boss.
local old=#d.bosses[1].items
table.insert(d.bosses[1].items,{id=9447,name="Lagnut"})
table.insert(d.bosses,{name="Extra container",extra=true,items={{id=999998,name="Extra source"}}})
c.bookSet="Trial";c.bookSets={Trial={name="Trial",items={[11]={id=9447},[12]={id=9447}}}}
c.bookFav={[9445]={name="Favorite"}}
c.goals={{kind="item",id=9447,qty=1},{kind="item",id=999998,qty=3}}
c.bags={{id=9447,count=1}}
eq(summary().total,n);eq(summary().needed,3)
eq(pick(1,A).needed,2);eq(pick(1,Boss).needed,1)
eq(find(3,"id",9447).want,2);eq(find(3,"id",9447).have,1)
eq(find(3,"id",999998).want,3)
eq(#R.rows(c,3),3)
click(find(3,"id",999998),"RightButton");eq(target.tab,11);eq(c.goals[2].qty,3)
c.bank=nil
eq(summary().uncertain,3);eq(summary().needed,0)
c.bank={{id=9447,count=1},{id=9445,count=1}}
eq(summary().owned,2);eq(summary().needed,1)
table.remove(d.bosses[1].items,old+1);table.remove(d.bosses)
eq(summary().needed,0);eq(summary().owned,2)
-- Live visit overrides a preview chosen before instance entry.
inside=true;location=d.name
J.observe(c,now,{player=true})
emit("PLAYER_ENTERING_WORLD")
assert(summary().live and not summary().preview and not ForeverAccountBookRunCompanion)
R.toggle(c)
local h=assert(ForeverAccountBookRunCompanion)
assert(h:visible() and h.title.txt==d.name and h.clock.txt=="00:00")
local pooled=#objects
now=now+10
emit("ENCOUNTER_START",11,A,1,5)
emit("ENCOUNTER_END",11,A,1,5,0)
eq(pick(1,A).failed,1);eq(summary().kills,0)
now=now+30
emit("ENCOUNTER_START",11,A,1,5)
emit("ENCOUNTER_END",11,A,1,5,1)
emit("BOSS_KILL",11,A)
local first=pick(1,A)
eq(first.attempts,2);eq(first.atSeconds,40);assert(first.killed)
eq(summary().kills,1);eq(summary().progress,1/n)
emit("ENCOUNTER_LOOT_RECEIVED",11,9445,"Link",1,"Other Player","PRIEST")
eq(summary().receipts,0)
emit("ENCOUNTER_LOOT_RECEIVED",11,9445,"Link",2,c.name,"PRIEST")
emit("ENCOUNTER_LOOT_RECEIVED",11,9445,"Link",2,c.name,"PRIEST")
emit("ENCOUNTER_LOOT_RECEIVED",999,999997,"Link",nil,c.name,"PRIEST")
eq(summary().receipts,2)
local receipts=R.rows(c,3)
eq(receipts[1].value,"Qty ?");eq(receipts[1].note,"Source unconfirmed")
eq(receipts[2].note,A);eq(receipts[2].quantity,2);eq(#receipts,4)
click(receipts[2]);eq(target.tab,75)
click(receipts[1],"RightButton");assert(J.tracked(c,999997))
assert(not R.summary(alt).visit and not R.summary(alt).enabled)
driver:run("OnUpdate",1)
eq(h.clock.txt,"00:40");eq(meter,1/n)
R.open(c,lib);assert(summary().preview and summary().dungeon==lib and summary().kills==0)
eq(summary().receipts,0)
driver:run("OnUpdate",1)
eq(h.title.txt,d.name)
h.objectives:run("OnClick");eq(target.key,"main");eq(target.mode,2);assert(summary().live)
h.drops:run("OnClick");eq(target.mode,3);h.boss:run("OnClick");eq(target.mode,1)
J.opts().lock=true;h:run("OnDragStart");assert(not h.dragging);J.opts().lock=false
h:run("OnDragStart");assert(h.dragging)
combat=true;emit("PLAYER_REGEN_DISABLED");assert(not h:visible() and not h.dragging)
now=now+15
emit("BOSS_KILL",12,Boss)
combat=false;emit("PLAYER_REGEN_ENABLED");assert(h:visible());eq(meter,2/n)
h:run("OnDragStart");h:run("OnDragStop");assert(c.companionX and c.companionY)
click(pick(4,"Reset HUD position"));assert(not c.companionX and not c.companionY)
click(pick(4,"Run splits"));eq(target.tab,102)
click(pick(4,"Visit report"));eq(target.tab,56)
click(pick(4,"All loot"));eq(target.tab,108);eq(target.mode,4)
assert(#objects==pooled)
combat=secret;R.refresh();assert(not h:visible())
combat=false;location=secret;R.refresh();assert(not h:visible())
location=d.name;R.refresh();assert(h:visible())
inside=false;emit("ZONE_CHANGED_NEW_AREA");assert(not h:visible())
J.observe(c,now,{player=true})
eq(summary().source,"Latest");eq(summary().elapsed,55)
-- Neither an unidentified wing nor a mixed visit receives atlas kill credit.
local t={name="Scarlet Monastery",start=now,encounters={},bosses={},kills=0,loot={}}
J.sessions[c].run=t
inside=true;location=t.name;emit("PLAYER_ENTERING_WORLD")
assert(h:visible() and summary().unknown and not summary().dungeon and #R.rows(c,1)==0)
assert(not summary().progress and not meter)
now=now+25
emit("BOSS_KILL",201,"Arcanist Doan")
eq(summary().dungeon,lib);eq(summary().kills,1)
now=now+30
emit("BOSS_KILL",201,"Herod")
emit("ENCOUNTER_LOOT_RECEIVED",201,9445,"Link",1,c.name,"PRIEST")
assert(summary().unknown and summary().kills==0 and summary().observed==2)
eq(R.rows(c,3)[1].note,"Source unconfirmed")
R.board(c);assert(summary().preview and not summary().visit and #R.rows(c,1)==n)
R.open(c);assert(summary().unknown)
h.close:run("OnClick");assert(not h:visible() and not summary().enabled)
J.sessions[c].run=nil
c.visits={{name=d.name,elapsed=10,bosses={[A]=33,[Boss]=0},loot={9445},kills=2}}
eq(summary().kills,1);eq(pick(1,Boss).atSeconds,0)
assert(not pick(1,A).killed and not pick(1,A).atSeconds)
eq(summary().receipts,0);assert(R.rows(c,3)[1].legacy)
-- Every atlas entry, including raids, supports a separate saved-character preview.
local n=0
for _,wing in ipairs(ns.LootData) do
  R.open(alt,wing)
  local info=R.summary(alt)
  assert(info.preview and info.dungeon==wing and info.kills==0 and not info.visit)
  for mode=1,4 do
    for _,r in ipairs(R.rows(alt,mode)) do
      assert(r.name and r.note and r.kind and r.value and r.action and r.extra)
    end
  end
  n=n+1
end
print("Wing previews",n)
assert(#ns.issues==0)
print("PASS - Run companion visit scope, HUD, quest links, target quantities, bank gaps, receipts and mixed wings")
""")
