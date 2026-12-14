"""Exercise session deltas, run persistence and local notices in Lua 5.1."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

lua = LuaRuntime(unpack_returned_tuples=True)
source = Path(__file__).resolve().parents[1] / "ForeverAccountBook" / "Journey.lua"
lua.execute(r"""
now=1000
player={level=29,name="Tester",money=25000,reals=5,xp=970,xpMax=1000,
    active={{id=1,title="A task",done=false}},reps={{name="Friends",reaction=4}},
    talents={group=1,points={0,0,20}},bags={},bagFree=12}
ForeverAccountBookDB={ui={},characters={hero=player}}
local function read(f,...) if f then return f(...) end end
ns={key="hero",Guard=function(_,fn) return fn end,Gear={
    read=read,inventory=function() return {quantities={}} end,
    talentLabel=function() return "Tree 1" end,
    sources=function() return {[123]={item={level=30}}} end
}}
function ns.UpgradeRows(c,which) return {{id=123,name="Staff"}} end
function GetServerTime() return now end
function date() return "15:00" end
function IsInInstance() return dungeon~=nil,kind or "party" end
function GetInstanceInfo() return dungeon end
function InCombatLockdown() return combat end
function UnitName() return player.name end
function issecretvalue(x) return x=="SECRET" end
function CreateFrame()
    return {RegisterEvent=function() end,
            SetScript=function(_,_,fn) fire=function(...) fn(nil,...) end end}
end
toasts={}
function ns.Toast(kind,note) toasts[#toasts+1]={kind,note} end
""")
lua.execute(source.read_text(encoding="utf-8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
local J,c,o=ns.Journey,player,ForeverAccountBookDB.ui
local function observe(t,flags) now=t J.observe(c,now,flags) end
local function count(kind)
    local n=0
    for _,r in ipairs(J.notices) do if r.name==kind then n=n+1 end end
    return n
end
observe(1000)
local s=J.sessions[c]
assert(s.net==0 and s.xp==0 and s.elapsed==0 and s.rate==nil)
assert(#toasts==0 and J.player()==c)
fire("PLAYER_DEAD")
assert(s.deaths==1 and not s.run)
c.money,c.xp=24000,980
observe(1010,{stats=true})
assert(s.xp==10 and s.net==-1000 and J.money(s.net)=="-0g 10s 00c")
dungeon,combat="The Keep",true
observe(1020)
local run=s.run
assert(run and run.name==dungeon and run.xp==0 and run.net==0)
assert(count("Dungeon")==1 and #J.pending==1 and #toasts==0)
combat=false
fire("PLAYER_REGEN_ENABLED")
assert(#toasts==1 and #J.pending==0)
c.xp,c.level,c.xpMax=40,30,1300
c.money,c.reals=25600,7
c.active[1].done=true
c.reps[1].reaction=5
c.bags={{id=123,count=1}}
c.talents={group=2,points={21,0,0}}
observe(1050,{all=true})
assert(s.xp==70 and s.rate==5040 and s.net==600 and s.reals==2)
assert(run.xp==60 and run.rate==7200 and run.net==1600 and run.reals==2)
for _,k in ipairs({"Level","Talent","Reputation","Gear","Quest"}) do assert(count(k)==1,k) end
observe(1051)
assert(count("Level")==1 and count("Quest")==1 and s.xp==70)
fire("PLAYER_DEAD")
fire("ENCOUNTER_END",55,"Guard",1,5,0)
fire("BOSS_KILL",56,"SECRET")
assert(run.kills==0 and run.deaths==1 and s.deaths==2)
fire("BOSS_KILL",55,"Guard")
fire("ENCOUNTER_END",55,"Guard",1,5,1)
fire("ENCOUNTER_END",56,"King",1,5,1)
assert(run.kills==2 and run.bosses.Guard==31)
fire("ENCOUNTER_LOOT_RECEIVED",55,101,"link",1,"Other","PRIEST")
fire("ENCOUNTER_LOOT_RECEIVED",55,102,"link",1,"Tester","PRIEST")
assert(#run.loot==1 and run.loot[1]==102)
dungeon=nil
observe(1080)
assert(not s.run and #c.visits==1 and c.visits[1]==run and run.elapsed==60 and run.finish==1080)
assert(run.rate==3600 and run.net==1600)
dungeon="Pass through"
observe(1081)
dungeon=nil
observe(1083)
assert(#c.visits==1)
dungeon,kind="Mountain","raid"
observe(1090)
now=1110
fire("PLAYER_LOGOUT")
assert(#c.visits==2 and c.visits[1].name=="Mountain" and not s.run)
J.notify("Level","first","unique")
J.notify("Level","duplicate","unique")
assert(count("Level")==2)
o.muteTalent=true
J.notify("Talent","muted")
assert(count("Talent")==1)
o.notices="Off"
J.notify("Level","off")
assert(count("Level")==2)
o.notices="Journal"
J.flush()
local n=#toasts
c.trade={mail={rows={{money=1,items={},expires=now+3600}}}}
J.trade(c)
J.flush()
assert(count("Mail")==1 and #toasts==n)
for i=1,40 do J.notify("Level",tostring(i)) end
assert(#J.notices==30 and #J.pending<=6)
local alt={name="Alt",level=9,money=100,xp=10,xpMax=100}
dungeon=nil
J.observe(alt,now)
assert(J.sessions[alt].xp==0 and J.sessions[alt].net==0 and J.sessions[alt]~=s)
assert(s.xp==70 and s.net==600)
-- XP updates can arrive before the level event. Stale lockouts should fire once.
o.repeatAlerts=true
J.notices={}
alt.level,alt.xp,alt.lockouts=10,7,{{name="Old run",reset=now+5}}
J.observe(alt,now+1,{stats=true})
J.observe(alt,now+6,{all=true})
J.observe(alt,now+7,{all=true})
assert(J.sessions[alt].xp==97 and count("Level")==1 and count("Lockout")==1)
""")
print("Journey passed under Lua 5.1")
