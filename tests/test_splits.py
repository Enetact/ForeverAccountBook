"""Compare first-kill timing evidence and exercise the live opt-in HUD under Lua 5.1."""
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
function GetServerTime() return now end
function InCombatLockdown() return combat end
function IsInInstance() return inside,kind or "party" end
function GetInstanceInfo() return "Gnomeregan" end
function IsShiftKeyDown() return shift end
ns.key="main"
function ns.Navigate(t,m,d,b) target={tab=t,mode=m} end
function ns.VisitCharacter(k,t,m) target={key=k,tab=t,mode=m} end
function ns.CurrentLanguage() return "enUS" end
""")
for name in ("LootData","BisData","Gear","Planner","Journey","Navigation","Guide","Expeditions","Encounters","Hunts","Splits"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf-8-sig"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local c={name="First Last",class="PRIEST",level=30,gear={},bank={},bags={}}
local alt={name="Ash",class="MAGE",level=19,gear={}}
ForeverAccountBookDB={characters={main=c,alt=alt},ui={notices="Off"}}
local J,S=ns.Journey,ns.Splits
local A,B,X="Dark Iron Ambassador","Electrocutioner 6000","Crowd Pummeler 9-60"
local function run(start,bosses,difficulty,name)
    local t={name=name or "Gnomeregan",bosses=bosses,kills=0,start=start,elapsed=500,finish=start+500,encounters={},loot={}}
    for n,v in pairs(bosses) do
        t.kills=t.kills+1
        t.encounters[t.kills]={name=n,result="Kill",finish=start+v,difficulty=difficulty}
    end
    return t
end
local function click(r,button) assert(r and r.action);r.action(button or "LeftButton") end
local function option(text)
    for _,r in ipairs(S.rows(c,4)) do if r.name==text then return r end end
end
local function eq(a,b) assert(a==b,tostring(a).." versus "..tostring(b)) end
local function make(parent,x,y,w,h)
    local t=parent:CreateTexture()
    t:SetSize(w,h);return t
end
local function label(parent,x,y,w,h) return parent:CreateFontString() end
local function button(parent,x,y,w,h,caption,fn)
    local t=CreateFrame("Button",nil,parent)
    t:SetScript("OnClick",fn);return t
end
local driverIndex=#objects+1
S.install({button=button,box=make,label=label,paint=function() end,bar=function() return function() end end})
local driver=objects[driverIndex]
assert(not ForeverAccountBookSplits)
assert(not S.summary(c).live and not S.summary(c).elapsed and #S.rows(c,1)==0)
assert(S.format(nil)=="—" and S.format(89)=="01:29" and S.format(3723)=="1:02:03")
local ref=run(1000,{[A]=110,[B]=185,[X]=320},1)
local recent=run(2000,{[A]=98,[B]=199},1)
local swapped=run(3000,{[B]=12,[A]=22},1)
local diff=run(4000,{[A]=33,[B]=56},2)
local short=run(5000,{[A]=44},1)
local final=run(6000,{[A]=105,[B]=190},1)
final.smallest=2;final.largest=3
recent.smallest=2;recent.largest=3
ref.smallest=2;ref.largest=2
c.visits={final,short,diff,swapped,recent,ref}
local summary=S.summary(c)
assert(summary.referenceVisit==ref and summary.delta==5 and summary.matched==2)
local rows=S.rows(c,1)
assert(rows[1].name==A and rows[1].atSeconds==105 and rows[1].delta==-5)
assert(rows[2].name==B and rows[2].segment==85 and rows[2].delta==5 and rows[2].referenceSeconds==185)
click(option("Match group size"));eq(S.summary(c).referenceVisit,recent)
assert(S.rows(c,3)[1].note:find("Group"))
click(option("Match group size"));eq(S.summary(c).referenceVisit,ref)
click(rows[2]);eq(target.tab,74)
click(rows[1],"RightButton");eq(c.splitGoal.seconds,105);eq(S.summary(c).goalDelta,0)
click(option(A));eq(c.splitGoal.seconds,135)
shift=true;click(option(A),"RightButton");shift=false;eq(c.splitGoal.seconds,1)
click(option("Clear goal"));assert(not c.splitGoal and not alt.splitGoal)
click(option("Reference"));eq(S.summary(c).referenceVisit,recent)
click(S.rows(c,2)[2],"RightButton");summary=S.summary(c)
assert(summary.referenceVisit==short and summary.matched==1 and not summary.delta)
assert(S.rows(c,1)[1].delta==61 and S.rows(c,1)[2].delta==nil)
click(S.rows(c,2)[4],"RightButton");assert(not S.summary(c).reference)
click(option("Pinned visit"))
click(S.rows(c,2)[6]);assert(not S.summary(c).reference)
click(option("Run report"));eq(target.tab,56)
S.follow(c);eq(S.summary(c).visit,final)
local list=S.rows(c,3)
local matched=false
for _,r in ipairs(list) do
    if r.name=="2.  "..B and r.kind=="3 samples" then
        matched=true;eq(r.value,"03:05");click(r);eq(S.summary(c).visit,ref)
        click(r,"RightButton");eq(target.tab,56)
    end
end
assert(matched)
local old=run(200,{[A]=41,[B]=103})
local tied=run(1000,{[A]=20,[B]=20})
local bad=run(1600,{[A]=20,[B]=32});bad.kills=3
local missing=run(2200,{[A]=32,[B]=712})
local limited=run(2800,{[A]=22});limited.encountersLimited=true
local overlap=run(3100,{[A]=12})
local current=run(3400,{[A]=25})
c.visits={current,overlap,limited,missing,bad,tied,old}
-- Selected visit dropped from the 60-run history. Fall back to latest.
eq(S.summary(c).visit,current);eq(S.summary(c).referenceVisit,old)
for i=3,6 do
    click(S.rows(c,2)[i]);assert(not S.summary(c).reference)
    if i==6 then assert(not S.rows(c,1)[1].segment and not S.rows(c,1)[2].segment) end
    click(S.rows(c,1)[1],"RightButton");assert(not c.splitGoal)
end
local function sm(start,bosses) return run(start,bosses,1,"Scarlet Monastery") end
local doan="Arcanist Doan"
local library=sm(1000,{[doan]=40})
local earlier=sm(2000,{[doan]=51})
local mixed=sm(3000,{[doan]=10,Herod=35})
local unknown=sm(4000,{["Unknown"]=40})
local fresh=sm(5000,{[doan]=37})
c.visits={fresh,unknown,mixed,earlier,library}
S.follow(c)
assert(S.summary(c).title:find("Library") and S.summary(c).referenceVisit==earlier)
click(option("Reference"));eq(S.summary(c).referenceVisit,library)
click(S.rows(c,2)[3]);assert(not S.summary(c).reference)
click(S.rows(c,2)[2]);assert(not S.summary(c).reference)
assert(not S.summary(alt).visit and not S.summary(alt).enabled)
-- Dispatch real Journey and Encounters events; keep HUD scoped to the player.
S.follow(c);c.visits={ref};inside=true
J.observe(c,now,{player=true})
emit("PLAYER_ENTERING_WORLD")
assert(not ForeverAccountBookSplits and S.summary(c).live)
S.toggle(c);local h=ForeverAccountBookSplits
assert(h:visible() and h.clock.txt=="00:00" and h.delta.txt=="Timing")
local pooled=#objects
now=now+90;emit("BOSS_KILL",15,A);emit("ENCOUNTER_END",15,A,1,5,1)
driver:run("OnUpdate",1)
assert(h:visible() and h.clock.txt=="01:30" and h.delta.txt=="-00:20")
eq(S.summary(c).kills,1)
click(S.rows(c,1)[1],"RightButton");eq(S.summary(c).goal,90)
click(S.rows(c,2)[2]);assert(not S.summary(c).live and S.summary(c).running)
driver:run("OnUpdate",1);eq(h.delta.txt,"-00:20")
h.open:run("OnClick");assert(target.tab==102 and target.key=="main" and S.summary(c).live)
S.toggle(alt);assert(h:visible() and alt.splitHUD and c.splitHUD)
h:run("OnDragStart");assert(h.dragging)
combat=true;emit("PLAYER_REGEN_DISABLED");assert(not h:visible() and not h.dragging)
now=now+110;emit("BOSS_KILL",16,B)
combat=false;emit("PLAYER_REGEN_ENABLED");assert(h:visible() and h.delta.txt=="+00:15")
h:run("OnDragStart");h:run("OnDragStop");assert(c.splitX and c.splitY)
click(option("Center timer"));assert(not c.splitX and not c.splitY)
assert(#objects==pooled and #ns.issues==0)
inside=false;emit("ZONE_CHANGED_NEW_AREA");assert(not h:visible())
J.observe(c,now,{player=true})
assert(not S.summary(c).live and S.summary(c).delta==15)
S.toggle(c);assert(not c.splitHUD and not h:visible())
print("PASS - split pace, older references, difficulty, wing and boss order, goals, history, encounter events, HUD and combat")
""")
