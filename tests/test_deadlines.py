"""Calendar checks with real Journey and Gear and synthetic public profession windows."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src=Path(__file__).resolve().parent.parent/"ForeverAccountBook"
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="a",Training={}}
date=os.date
now=1767326400
function GetServerTime() return now end
function InCombatLockdown() return combat end
function IsShiftKeyDown() return shift end
function issecretvalue(v) return v=="secret" end
function ns.VisitCharacter(k,n,m) selected={k,n,m} end
function ns.Training.open(c,key) studied={c,key} end
function ns.Changed() repaints=(repaints or 0)+1 end
function CreateFrame()
    watcher={RegisterEvent=function() end,SetScript=function(self,kind,fn) self.fire=fn end}
    return watcher
end
function event(e) watcher:fire(e) end
queue={}
C_Timer={After=function(t,fn) table.insert(queue,fn) end}
function flush()
    while #queue>0 do table.remove(queue,1)() end
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
end
a={name="Rowan",realm="North"}
b={name="Willow",realm="West"}
ForeverAccountBookDB={characters={a=a,b=b}}
C_TradeSkillUI={
    IsTradeSkillLinked=function() return linked end,
    IsTradeSkillGuild=function() return guild end,
    IsTradeSkillReady=function() return not loading end,
    IsNPCCrafting=function() return npc end,
    IsDataSourceChanging=function() return switching end,
    GetBaseProfessionInfo=function() return {professionName="Alchemy"} end,
    GetAllRecipeIDs=function() return ids or {1,2,3,4,5,6,1} end,
    GetRecipeInfo=function(id)
        if id==6 then return "secret" end
        return {name="Recipe "..id,learned=id~=2,icon=134708}
    end,
    GetRecipeCooldown=function(id)
        queries=(queries or 0)+1
        if id==1 then return cd end
        if id==3 then return "secret" end
        if id==4 then error("Unavailable") end
        if id==5 then return -50 end
        return 3600
    end
}
""")
for name in ("Gear","Journey","Deadlines"):
    lua.compile((src/(name+".lua")).read_text(encoding="utf8"))("ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local D=ns.Deadlines
local function rows(m,c) return D.rows(c or a,m) end
local function click(m,i,button,c) rows(m,c)[i].action(button or "LeftButton") end
local function update() event("TRADE_SKILL_LIST_UPDATE");flush() end
for m=1,4 do local r,h=rows(m);assert(r and h) end
assert(not a.calendarOptions and not a.calendarTimers and not a.calendarRecipes)
cd=1800.5
update();assert(not queries)
event("TRADE_SKILL_SHOW");event("TRADE_SKILL_CLOSE");flush()
assert(not queries)
linked=true;event("TRADE_SKILL_SHOW");flush()
linked=false;guild=true;update();guild=nil
npc=true;update();npc=nil;loading=true;update();loading=nil
linked="secret";update();linked=nil;switching=true;update();switching=nil
event("TRADE_SKILL_DATA_SOURCE_CHANGING");update()
assert(not queries)
combat=true;event("TRADE_SKILL_DATA_SOURCE_CHANGED");flush()
assert(not queries)
combat=nil;event("PLAYER_REGEN_ENABLED");event("TRADE_SKILL_LIST_UPDATE")
assert(#queue==1);flush()
assert(queries==4 and #rows(2)==1 and not b.calendarRecipes)
local r=rows(1)[1]
assert(r.name=="Recipe 1" and r.state=="Soon" and r.at==now+1801 and r.owner=="Rowan")
r.action();assert(selected[1]=="a" and selected[2]==58)
a.trade={book={Alchemy={rows={{key="s1"}}}}}
r.action();assert(studied[1]==a and studied[2]=="s1")
local prev=a.calendarRecipes.s1
cd=nil;update();assert(a.calendarRecipes.s1==prev)
cd="secret";update();assert(a.calendarRecipes.s1==prev)
now=now+1801
assert(rows(1)[1].state=="Check" and D.summary(a).check==1)
cd=0;update()
assert(rows(1)[1].state=="Ready" and D.summary(a).ready==1)
now=now+86400
assert(rows(1)[1].state=="Check" and D.summary(a).check==1)
click(4,3);cd=999;update();assert(a.calendarRecipes.s1.clear)
click(4,3);update();assert(D.summary(a).active==1)
event("TRADE_SKILL_LIST_UPDATE");ns.key="b";flush()
assert(not b.calendarRecipes)
ns.key="a";event("TRADE_SKILL_CLOSE")

-- Legacy fallback, hidden fields, personal window checks and clock rollovers.
C_TradeSkillUI=nil
function IsTradeSkillLinked() return linked end
function GetTradeSkillLine() return "Tailoring" end
function GetNumTradeSkills() return 3 end
function GetTradeSkillInfo(i) return "Bolt "..i,i==1 and "header" or "optimal" end
function GetTradeSkillCooldown(i) return i==2 and 172800 or "secret" end
linked=true;event("TRADE_SKILL_SHOW");flush();assert(#rows(2)==1)
linked=nil;update();assert(#rows(2)==2 and rows(2)[2].state=="Later")
event("TRADE_SKILL_CLOSE")
a.lockouts={{name="Dungeon",reset=now+1000,total=6,progress=4}};a.lockoutAt=now-900
b.trade={mail={at=now-3600,rows={{expires=now+400,money=4700},{expires=now+3200,items={}},
    {expires=now-10,cod=500,items={{id=1}}}}},
    auctions={at=now-60,rows={{id=10,count=4,expires=now+100},{id=11,count=5,sold=true},{id=12}}}}
local t=rows(1)
local s=D.summary(a)
assert(#t==7 and s.all and s.active==5 and s.soon==4 and s.check==2 and s.timers==0)
assert(t[1].kind=="Auction" and t[1].owner=="Willow")
t[1].action();assert(selected[1]=="b" and selected[2]==22 and selected[3]==2)
t[2].action();assert(selected[1]=="b" and selected[2]==22 and selected[3]==1)
assert(t[2].state=="Soon" and t[2].extra:find("Observed") and t[2].keywords:find("West"))
t[4].action();assert(selected[1]=="a" and selected[2]==10)
click(4,1);assert(#rows(1)==3 and not D.summary(a).all)
D.scope(a);assert(#rows(1)==7 and D.summary(a).all)
click(4,4);assert(#rows(1)==5 and #rows(2)==2)
click(4,4);click(4,8);assert(#rows(1)==5);click(4,8)
click(4,2);assert(D.summary(a).soon==5)
assert(not b.calendarOptions)
-- User timers survive owner switching, require explicit repeats, and remain bounded.
click(3,1);click(3,2)
shift=true;click(3,3,"RightButton");shift=nil
click(3,4)
assert(#a.calendarTimers==1 and not b.calendarTimers)
assert(a.calendarTimers[1].name=="Restock" and a.calendarTimers[1].at==now+90*60)
local start=a.calendarTimers[1].start
click(3,5);assert(a.calendarTimers[1].start==start)
now=now+5401
t=rows(1,b)
assert(t[1].kind=="Timer" and t[1].duration==5400 and t[1].state=="Ready")
t[1].action();assert(selected[1]=="a" and selected[2]==99 and selected[3]==3)
click(3,5);assert(a.calendarTimers[1].at==now+5400)
click(3,5,"RightButton");assert(D.summary(a).timers==0)
for i=1,18 do click(3,4) end
assert(D.summary(a).timers==12 and #rows(3)==16)
for i=1,50 do click(3,3,"RightButton") end
assert(a.calendarOptions.minutes==5)
click(3,2,"RightButton");assert(a.calendarOptions.minutes==10080)
click(3,3);assert(a.calendarOptions.minutes==10080)
click(3,2);assert(a.calendarOptions.minutes==15)
now=now+10*86400
assert(#rows(2)==0)
GetTradeSkillCooldown=nil;event("TRADE_SKILL_SHOW");flush();assert(#rows(2)==0)
local _,_,empty=rows(2);assert(empty:find("manual timer"))
GetTradeSkillCooldown=function() return 50 end
GetNumTradeSkills=function() return 101 end
update();assert(#rows(2)==64)
print("PASS - Calendar, profession cooldowns, personal windows, timer bounds, mail, auction, resets and character links")
""")
