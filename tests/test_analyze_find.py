"""Find giver previews from real Forever records and simulated map/log changes."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

root = Path(__file__).resolve().parents[1]
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="main",CurrentLanguage=function() return "enUS" end}
function CreateFrame()
    latest={SetScript=function(self,key,fn) self[key]=fn end,RegisterEvent=function() end}
    return latest
end
C_Map={GetMapWorldSize=function() return 10000,10000 end}
function issecretvalue(v) return v=="SECRET" end
local held,turned={},{}
C_QuestLog={IsOnQuest=function(id) return held[id] or false end,
    IsQuestFlaggedCompleted=function(id) return turned[id] or false end,
    GetMaxNumQuestsCanAccept=function() return 20 end,
    GetNumQuestLogEntries=function() return 0,0 end}
C_GossipInfo={GetAvailableQuests=function() return offers end}
function setFlags(id,a,b) held[id]=a;turned[id]=b end
""")
for name in ("Gear", "QuestData", "LootData", "Access", "Planner", "Journey", "Navigation",
             "Guide", "QuestEligibility", "GuidePages", "Circuits", "RouteSolver"):
    lua.execute((root / "ForeverAccountBook" / f"{name}.lua").read_text(encoding="utf8"),
                "ForeverAccountBook", lua.globals().ns)
    if name == "QuestEligibility":
        lua.execute("listener=latest")

lua.execute(r"""
local E,C=ns.QuestEligibility,ns.Circuits
local c={level=29,raceToken="Scourge",class="PRIEST",faction="Horde",completed={},active={},
    zone="Stonetalon Mountains",fabPoint={map=1442,x=1,y=2}}
ForeverAccountBookDB={characters={main=c}}
local s={ctx=C.context(c,false),slots=7,state={skip={}},tracked={},exclusions={},near=true,
    origin={map=1442,x=47.21,y=61.11},steps={},left=30,cost=10,speed=300,detour=2}
local function scan(d)
    s.ctx=C.context(c,false)
    local rows=E.find(c,s,d)
    for _,r in ipairs(rows) do
        assert(r.status=="lead" and r.preview and r.eligible==false)
        assert(E.resolve(s.ctx,r.goal).id==r.id and E.resolve(s.ctx,r.goal).status=="lead")
        assert(r.p~=ns.QuestIndex[r.id].start and r.detail:find(r.giver,1,true))
    end
    return rows
end
local first=scan()[1]
assert(first.id==6282 and first.title=="Harpies Threaten" and first.giver=="Maggran Earthbinder")
assert(first.distance==0 and first.zone==c.zone and first.detail:find("47.2, 61.1",1,true))
c.level=31
local real=scan()
assert(real[1].id==6282 and real[2].id==1087 and real[3].id==6393)
assert(#real[1].also==2 and real[1].also[1]=="Bloodfury Trinkets" and real[1].also[2]=="Calling in the Reserves")
s.analyze=true
local analyzed=scan()
local maggran
for _,r in ipairs(analyzed) do
    if r.giver=="Maggran Earthbinder" then maggran=r end
    assert(type(r.score)=="number" and r.score>0 and r.value.minutes>13)
end
assert(#maggran.also==2 and maggran.value.xp==2100 and maggran.value.money==2000)
assert(maggran.value.travel>0 and not maggran.value.partial)
offers={{questID=6282},{questID=86576}}
listener:OnEvent("GOSSIP_SHOW")
local available=E.offers(c)
assert(#available==2 and available[1]==6282 and available[2]==86576)
local remaining
for _,r in ipairs(scan()) do
    if r.giver=="Maggran Earthbinder" then remaining=r end
end
assert(remaining.id==5881 and #remaining.also==0 and remaining.value.partial)
listener:OnEvent("GOSSIP_CLOSED")
assert(#E.offers(c)==0)
s.analyze=false
c.level=29
assert(c.fabPoint.x==1 and not c.levelPrefs and not c.guideWatch and not s.steps[1])
assert(#E.find({},s)==0)
s.slots=0;assert(#scan()==0)
s.slots=nil;assert(#scan()==0)
s.slots=5;s.inside=true;assert(#scan()==0)
s.inside=false;c.completed=nil;assert(#scan()==0)
c.completed={}

-- A separate atlas keeps the following checks independent of map-data updates.
ns.QuestIDs={}
local function add(id,x,props)
    local q={id=id,observed=true,name="Quest "..id,level=29,min=19,kind="normal",zone="Elsewhere",
        starter="NPC "..id,startKind="npcs",starterID=id,start={x=x,y=61.11,map=1442,zone=c.zone}}
    for k,v in pairs(props or {}) do q[k]=v end
    ns.QuestIDs[#ns.QuestIDs+1]=id
    ns.QuestIndex[id]=q
    return q
end
local a=add(200001,48)
local b=add(200002,55)
local chain=add(200003,50,{parents={200002},kind="dungeon"})
local dungeon={wing={name="Test Halls",quests={{id=200003}}}}
add(200004,48.5,{starterID=a.starterID})
add(200005,70)
add(200006,40,{faction="Alliance"})
add(200007,40,{class="MAGE"})
add(200008,40,{min=30})
add(200009,40,{min=0})
add(200010,40,{parents={200001,200002}})
add(200011,40,{max=28})
add(200012,40,{kind="pvp"})
add(200013,40,{repReq="Check"})
add(200014,40,{event=true})
add(200015,40,{observed=false})
add(200016,40,{startItem=1})
add(200017,0).start.y=0
add(200018,40).start.legacy=true
add(200019,101)
add(200020,40,{level=34})
add(200021,40,{parents={200021}})
add(200022,40,{race="Human"})
add(200023,40,{profession="Mining",skill=150})
add(200024,40,{level=22})
add(200025,40,{kind="raid"})
local remote=add(200026,52,{start={map=1454,x=52,y=45,zone="Orgrimmar"}})
add(200027,40,{kind="elite"})
add(200028,40,{kind="group"})
add(200029,40,{parents={200001},parentMode="suggested"})
add(200030,40,{excludes={200029}})
for id=200031,200036 do add(id,58+(id-200031)) end
c.completed={200029}
for id=200031,200036 do s.state.skip[id]=true end
local rows=scan()
assert(#rows==2 and rows[1].id==a.id and rows[2].id==b.id)
assert(#rows[1].also==1 and rows[1].also[1]=="Quest 200004")
rows=scan(dungeon)
assert(#rows==2 and rows[1].id==b.id and rows[1].goal==chain.id and rows[1].dungeon=="Test Halls")
assert(#rows[1].also==0)
assert(rows[1].detail:find(chain.name,1,true))
s.slots=1;assert(#scan(dungeon)==1)
s.slots=5
s.steps={{p={map=1442,x=56,y=61.11}}}
a.start.y=68
s.state.skip[200004]=true
rows=scan()
assert(rows[1].id==b.id and rows[1].before==1 and rows[1].extra==.5 and not rows[2].before)
s.cost=30
assert(not scan()[1].before)
s.cost=10
s.exclusions["q200002"]=true
assert(#scan(dungeon)==1 and scan(dungeon)[1].id==a.id)
s.exclusions={}
c.active={{id=b.id,title=b.name}}
assert(#scan(dungeon)==1 and scan(dungeon)[1].id==a.id)
c.active={};c.completed={200029,b.id}
assert(scan(dungeon)[1].id==chain.id)
c.completed={200029}
setFlags(b.id,true,false)
assert(#scan(dungeon)==1)
setFlags(b.id,false,true)
assert(#scan(dungeon)==1)
setFlags(b.id,"SECRET",false)
assert(#scan(dungeon)==1)
setFlags(b.id,false,false)
E.missing(c,b.id)
assert(#scan(dungeon)==1)
s.state.skip[a.id]=true
rows=scan(dungeon)
assert(#rows==1 and rows[1].id==200005 and rows[1].farther and rows[1].remote and not rows[1].before)
s.state.skip[200005]=true
assert(#scan()==0) -- No travel connection or projected proximity.
s.tracked[remote.id]=true
rows=scan(dungeon)
assert(#rows==1 and rows[1].id==remote.id and rows[1].remote and not rows[1].distance)
assert(rows[1].zone=="Orgrimmar" and not rows[1].before)
s.tracked={}
C_Map.GetWorldPosFromMapPos=function(map,v)
    return 1,{x=1000*v.x+(map==1442 and 0 or 5000),y=1000*v.y}
end
assert(scan()[1].id==remote.id and scan()[1].projected>5000)
s.state.skip[200005]=nil
s.near=false
assert(scan()[1].id==200005)
s.state.skip={}
assert(#scan()==5)
local prev=s.ctx
c.active={{id=200031}}
assert(#E.find(c,s)==0 and s.ctx==prev)

-- Equal quest XP, different paths. Include the approach to the giver, a camp
-- and a return trip. No estimate or bonus should alter the recorded XP.
ns.QuestIDs={}
c.active={}
s.analyze=true;s.steps={};s.ctx=C.context(c,false);s.rate={sample="personal"}
s.origin={map=1442,x=50,y=50}
local function trip(id,workX,backX)
    return add(id,51,{xp=1500,start={map=1442,x=51,y=50,zone=c.zone},
        objectives={{map=1442,x=workX,y=50}},finish={map=1442,x=backX,y=50}})
end
local long=trip(300001,61,51)
local short=trip(300002,54,51)
local other=trip(300003,54,51)
local partial=trip(300004,52,51)
partial.finish.legacy=true
partial.xp=4000
rows=scan()
assert(rows[1].id==short.id and rows[3].id==long.id and rows[4].value.partial)
assert(rows[1].value.travel==700/300 and rows[1].value.minutes==13+700/300)
assert(rows[1].score>rows[3].score)
s.ctx.best[other.id]={verdict="Upgrade",gain=20}
s.ctx.best[short.id]={verdict="Sidegrade",gain=30}
other.money=10000
rows=scan()
assert(rows[1].id==other.id and rows[1].value.gain==20 and rows[2].value.gain==0)
assert(rows[1].value.xp==1500 and rows[1].value.money==10000)
assert(math.abs(rows[1].score-(1500+90)/(13+700/300))<.001)
ns.QuestEffort={estimate=function(player,q,live,rate)
    assert(player==c and not live and rate==s.rate)
    if q==long then return {kills=3,killXP=300,minutes=2} end
    return {kills=36}
end}
rows=scan()
assert(rows[1].id==long.id and rows[1].value.effort.killXP==300)
assert(rows[1].score==1800/10 and rows[2].value.minutes==19+700/300)
assert(not s.steps[1] and c.fabPoint.x==1 and not c.guideWatch)
""")
print("Quest discovery passed giver grouping, eligibility, dungeon prep, stale log, travel, XP and effort checks.")
