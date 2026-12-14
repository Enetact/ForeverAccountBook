"""Executable Lua 5.1 integration test of the live Journey dispatch and personal journal."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
ns={key="p"}
now=10000;date=os.date
function GetServerTime() return now end
function issecretvalue(v) return v=="secret" end
function ns.CurrentLanguage() return "enUS" end
function ns.Navigate(t,m,d,b) tab=t;mode=m;dungeon=d;boss=b end
function IsInInstance() return inside,"party" end
function GetInstanceInfo() return "Gnomeregan" end
function GetNormalizedRealmName() return "TestRealm" end
local handlers={}
function CreateFrame()
    local evt={}
    function evt:RegisterEvent(e) self[e]=true end
    function evt:SetScript(which,fn)
        if which=="OnEvent" and self.BOSS_KILL then
            for e in pairs(self) do handlers[e]=fn end
        end
    end
    return evt
end
function fire(e,...) assert(handlers[e],e)(nil,e,...) end
""")
for name in ("LootData","BisData","Access","Goals","Gear","Catalog","Sources","Upgrades","Planner",
             "Journey","Insights","QuestData","Navigation","Guide","GuidePages","Expeditions","Encounters"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local E,J=ns.Encounters,ns.Journey
local c={name="First Last",realm="Test Realm",class="PRIEST",level=30,gear={},bags={},bank={},goals={{id=9457,kind="item",qty=1}}}
local alt={name="Alt Test",class="MAGE",level=60}
ForeverAccountBookDB={characters={p=c,a=alt},ui={notices="Off"}}
local function rows(t,m,ch) return ns.EncounterRows(ch or c,t,m) end
local function find(list,item)
    for _,r in ipairs(list) do if r.id==item or r.name==item then return r end end
end
local function observe(isIn) inside=isIn;J.observe(c,now,{stats=true}) end
local function loot(id,n,who,cl,enc)
    fire("ENCOUNTER_LOOT_RECEIVED",enc or 123,id,"|cffTest PRIVATE link|r",n,who,cl)
end
local name="Dark Iron Ambassador"
observe(false);fire("BOSS_KILL",123,name);loot(9457,2,c.name)
assert(#rows(74,1)==0 and #rows(75,1)==0)
observe(true)
local t=J.sessions[c].run
fire("ENCOUNTER_START",123,name,1,5)
fire("ENCOUNTER_START",123,name,1,5)
assert(#t.encounters==1 and rows(74,1)[1].kind=="Unresolved")
now=now+4;fire("ENCOUNTER_END",123,name,1,5,0)
assert(E.summary(c).failed==1 and t.kills==0)
now=now+1;fire("ENCOUNTER_START",123,name,1,5)
now=now+40;fire("BOSS_KILL",123,name)
now=now+1;fire("ENCOUNTER_END",123,name,1,5,1)
assert(#t.encounters==2 and t.kills==1 and t.bosses[name]==45)
assert(rows(74,2)[1].value=="0m 40s")
fire("ENCOUNTER_END",456,"Other",1,5,1)
fire("BOSS_KILL",456,"Other")
fire("ENCOUNTER_END",55,"secret",1,5,1)
fire("ENCOUNTER_END",55,"Wrong",1,5,"secret")
assert(t.kills==2 and #t.encounters==3)
loot(9457,2,"First");loot(9457,2,"First Last-AnotherRealm")
loot(9457,2,"secret");loot(9457,2,c.name,"MAGE")
loot("secret",2,c.name);loot(9457,2,nil);loot(9457,2,"First Other")
assert(not t.receipts and #t.loot==0)
loot(9457,2,c.name,"PRIEST")
loot(9457,2,"First Last-TestRealm","PRIEST")
assert(#t.receipts==1 and t.loot[1]==9457 and t.receipts[1].quantity==2)
assert(rows(75,1)[1].note:find(name,1,true))
now=now+1;loot(9457,1,c.name,"PRIEST")
loot(98765,"secret",c.name,nil,0)
assert(#t.receipts==3 and not t.receipts[3].quantity)
local function safe(t)
    for k,v in pairs(t) do
        if type(v)=="table" then safe(v)
        elseif type(v)=="string" then
            assert(not v:find("PRIVATE") and not v:find("First") and not v:find("PRIEST") and not v:find("secret"))
        end
    end
end
safe(t)
assert(rows(75,2)[1].value=="×3" and find(rows(75,1),98765).note:find("Boss unknown"))
local s=E.summary(c)
assert(s.kills==2 and s.failed==1 and s.bosses==2 and s.items==2 and s.drops==3 and s.targets>0 and s.atlasTargets>0)
for tab=74,75 do
    for mode=1,4 do
        local list,info,empty=rows(tab,mode)
        assert(#list>0 and info and empty)
        for _,r in ipairs(list) do assert(r.name and r.kind and r.value and r.note) end
    end
end
find(rows(74,3),9457).action()
assert(tab==74 and mode==4 and rows(74,4)[1].name==name)
rows(74,4)[1].action()
assert(tab==16 and dungeon.name=="Gnomeregan" and boss.name==name)
E.open(c,boss,dungeon)
assert(tab==74 and rows(74,4)[1].note:find("1 kill"))
assert(not find(rows(74,4),98765))
find(rows(75,3),9457).action()
assert(tab==75 and mode==4 and rows(75,4)[1].id==9457)
find(rows(75,4),name).action();assert(tab==16 and mode==3 and boss.name==name)
local detail=rows(75,4)
detail[#detail].action();assert(tab==56 and mode==2)
find(rows(75,2),9457).action("RightButton")
assert(not J.tracked(c,9457))
rows(75,4)[1].action();assert(J.tracked(c,9457))
assert(#rows(74,4,alt)==0 and #rows(75,4,alt)==0)
E.record(alt,t,"BOSS_KILL",4,"No")
assert(t.kills==2)
fire("BOSS_KILL",123,"Ambiguous")
assert(find(rows(75,1),9457).note:find("Boss unknown"))
observe(false)
assert(c.visits[1]==t and E.summary(c).kills==3)
alt.visits={{name="Gnomeregan",start=8000,bosses={[name]=12},loot={9457}}}
assert(E.summary(alt).legacy==1 and rows(74,1,alt)[1].value=="Legacy")
assert(rows(75,1,alt)[1].value=="Qty ?" and rows(75,1,alt)[1].note:find("Legacy"))
assert(not alt.visits[1].encounters and not alt.visits[1].receipts)
assert(E.summary(c).legacy==0)
now=now+1;observe(true);loot(9457,1,c.name)
assert(rows(75,1)[1].note:find("Boss unknown"))
observe(false);assert(#c.visits==2)
now=now+1;observe(true)
for i=1,83 do fire("BOSS_KILL",i,"Unique "..i);loot(i,1,c.name) end
fire("PLAYER_LOGOUT")
local saved=c.visits[1]
assert(#saved.encounters==80 and saved.encountersLimited)
assert(#saved.loot==60 and #saved.receipts==60 and saved.receiptsLimited and E.summary(c).limited)
for i=1,64 do
    now=now+1;observe(true);fire("ENCOUNTER_START",8,name,1,5);observe(false)
end
assert(#c.visits==60 and #rows(74,1)==60 and #rows(75,1)==0)
assert(E.summary(c).kills==0 and E.summary(alt).kills==1)
""")
print("Encounter journal, attribution, navigation, deduplication and visit retention passed.")
