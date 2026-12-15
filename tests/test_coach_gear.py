"""Advisor and Build outlook regressions using the production Lua 5.1 evaluator."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
C_Item={};ns={key="self"};date=os.date
function time() return 1797183546 end
function ns.ItemMenu(c,v) opened=v end
function ns.CurrentLanguage() return "enUS" end
function ns.Navigate(t,m) target={t,m} end
function ns.Changed() end
function CreateFrame() return {SetScript=function() end,RegisterEvent=function() end} end
""")
for name in ("LootData", "BisData", "Rewards", "Access", "Goals", "Gear", "Catalog", "Enchants",
             "Sources", "Upgrades", "Planner", "Journey", "Insights", "QuestData", "Navigation", "Guide",
             "GuidePages", "QuestPaths", "GearCompare", "GearReasons", "MapData", "Advisor", "Builds"):
    lua.execute((src / (name + ".lua")).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)

lua.execute(r"""
local A,B,G,I=ns.Advisor,ns.Builds,ns.Gear,ns.Insights
local function item(id,slot,loc,stats,level)
    return {id=id,name="Test "..id,slot=slot,invType="INVTYPE_"..loc,classID=4,subClassID=loc=="FINGER" and 0 or 1,
        stats=stats,level=level or 20,link="item:"..id..":0",count=1}
end
local c={name="Player",class="PRIEST",faction="Alliance",raceToken="Human",level=30,bookProfile="Holy|Pre-raid",
    zone="Elwynn Forest",money=10000,reals=20,completed={},active={},skills={},bank={},
    talents={tree=3,points={0,0,21},group=1},
    gear={item(991001,1,"HEAD",{int=10}),item(991002,11,"FINGER",{int=9}),item(991003,12,"FINGER",{int=2})},
    bags={item(991004,1,"HEAD",{shadow=80}),item(991005,2,"FINGER",{int=7}),item(991006,3,"HEAD",{sp=200},32),
        item(991007,4,"HEAD",{heal=80})}}
local alt={name="Alt",class="MAGE",faction="Horde",raceToken="Troll",level=60,zone="Durotar"}
ForeverAccountBookDB={characters={self=c,alt=alt},ui={}}
local function find(list,value,field)
    for _,v in ipairs(list) do if v[field or "name"]==value then return v end end
end
local function check(list)
    for _,r in ipairs(list) do
        assert(r.name and r.kind and r.value and r.note and r.icon,"incomplete row")
        for _,key in ipairs({"progress","leftRatio","rightRatio"}) do
            if r[key] then assert(r[key]>=0 and r[key]<=1,"invalid bar "..key) end
        end
        if r.accent then assert(#r.accent==6 and r.accent:match("^%x+$")) end
    end
end
local function render(tool,ch,mode)
    local code=tool==A and 119 or 125
    local tiles,actions,options={},{},{}
    local function tile(n,kicker,name,note,icon,run,tint)
        assert(kicker and name and note and icon and run and #tint==6)
        tiles[n]={name=name,run=run}
    end
    local function action(label,run) actions[label]=run end
    local function menu(title,list) assert(#list<=26 and #list>0);options=list end
    local function entry(name,run,icon,on) return {name=name,run=run,on=on} end
    local ctx=tool.toolbar(ch,code,mode,tile,action,menu,entry)
    assert(ctx.owner==ch and ctx.tab==code and #tiles==4 and actions.Tools)
    local list,note,empty=tool.rows(ch,mode,ctx.data)
    assert(note and (#list>0 or empty))
    check(list)
    return list,function(n)
        options={}
        if n=="Tools" then actions.Tools() else tiles[n].run() end
        return options
    end,tiles
end
local original=c.talents
-- Real owned, dungeon, quest and profession sources. The exact-position
-- selector must reevaluate a ring against the chosen hand, not the weaker one.
local all=I.candidates(c)
local top=A.summary(c)
assert(top.count>0 and find(all,top.top.id,"id") and top.top.verdict=="Upgrade")
local picks,open=render(A,c,1)
assert(#picks<=#G.slots and picks[1].raw==top.top and picks[1].progress==1)
picks[1].action("LeftButton")
assert(I.detail==top.top and target[1]==35)
local owned=find(open(2),"Owned")
owned.run()
local own=render(A,c,1)
assert(find(own,991004,"id") and find(own,991005,"id").slot==12 and not find(own,991006,"id"))
local ring=find(own,991005,"id")
ring.action("RightButton")
assert(target[1]==119 and target[2]==3)
local detail=render(A,c,3)
assert(#detail==7 and detail[1].id==991005 and detail[6].name=="Owned")
find(open(1),"Ring 1").run()
assert(#A.rows(c,1)==0)
find(open(1),"Ring 2").run()
assert(#A.rows(c,1)==1)
find(open("Tools"),"Reset all filters").run()
assert(#A.rows(c,2)==#G.slots and #A.rows(c,4)==7)
assert(not all[1].progress and not all[1].accent)
-- The active build and preview must run on the same character with different
-- weights. Neither preview nor inspection may rewrite the saved plan.
local profiles,pick,tiles=render(B,c,1)
assert(profiles[1].name=="Shadow" and profiles[1].kind=="Active")
assert(profiles[2].name=="Holy" and profiles[2].kind=="Preview")
assert(tiles[2].name=="Holy")
local pair=render(B,c,2)
assert(#pair==#G.slots and pair[1].kind=="Different")
pair[1].action()
local head=render(B,c,2)
assert(#head==7 and head[2].id==991004 and head[3].id==991007)
head[3].action()
assert(opened.id==991007 and opened.slot==1 and not opened.gain and not opened.explanation)
head[7].action()
local targets=render(B,c,4)
assert(#targets==#G.slots)
targets[1].action()
local targetPair=render(B,c,4)
targetPair[3].action()
assert(opened.slot==1 and opened.id==targetPair[3].id)
targetPair[#targetPair].action()
local timeline,range=render(B,c,3)
local milestone
for _,r in ipairs(timeline) do
    local level=tonumber(r.name:match("Level (%d+)"))
    assert(level>30 and level<=35)
    if level==32 then milestone=r end
end
assert(milestone).action()
local future=render(B,c,3)
assert(find(future,991006,"id") and future[1].name=="Level 32")
future[1].action()
range(4)[2].run()
local _,note=B.rows(c,3)
assert(note:find("Holy"))
find(pick(2),"Discipline  •  Phase 1").run()
assert(B.rows(c,1)[2].name=="Discipline" and B.rows(c,1)[2].note:find("Phase 1"))
assert(c.talents==original and c.bookProfile=="Holy|Pre-raid" and not c.bookSet and not c.bookStyle and not c.bookWeights)
assert(G.upgradeProfile(c)==ns.BisData.PRIEST[3])
c.talents={tree=2,points={0,21,0},group=2}
assert(B.rows(c,1)[1].name=="Holy")
assert(B.rows(c,2)[1].note:find("Test 991007"))
c.talents={points={5,5,0}}
assert(B.rows(c,1)[1].kind=="Plan")
c.talents=original
c.level=32
assert(not B.rows(c,3)[1].name:find("^Level 32"))
c.level=30
ns.checking=true
B.rows(c,1)[3].action()
A.rows(c,4)[1].action()
assert(B.rows(c,1)[2].name=="Discipline" and A.rows(c,4)[1].value=="Off")
for _,tool in ipairs({A,B}) do
    for i=1,4 do render(tool,alt,i) end
end
assert(A.summary(alt).count==0 and #B.rows(alt,2)==0)
ns.checking=false
-- All class variants have independently selectable phase targets.
local count=0
for class,list in pairs(ns.BisData) do
    local ch={class=class,level=60,gear={},bags={},bank={}}
    assert(#B.rows(ch,1)==#list and #B.rows(ch,4)==#G.slots)
    assert(B.rows(ch,3)[1].name=="Level cap reached")
    count=count+1
end
assert(count>=9)
assert(#B.rows({class="UNSUPPORTED"},1)==0)
-- Isolate the priority model using controlled offers. This keeps price,
-- distance, rarity and access checks independent of future atlas changes.
local function lead(id,source,gain)
    return {id=id,slot=1,name="Lead "..id,source=source,price=nil,verdict="Upgrade",score=10+gain,oldScore=10,gain=gain,
        level=30,link="item:"..id,note="Unknown",extra="",replaces="Worn",icon=132637}
end
local candidates={}
I.candidates=function() return candidates end
local copper=lead(992001,"Auction",15);copper.price=11000
local token=lead(992002,"Vendor",10)
local old=ns.CatalogByID
ns.CatalogByID=function(id)
    if id==token.id then return {source="Vendor",cost=25} end
    return old(id)
end
local mystery=lead(992003,"Auction",8)
local cheap=lead(992004,"Vendor",10);cheap.price=5
local high=lead(992005,"Vendor",11);high.price=9900
local down=lead(992006,"Dungeon",100);down.verdict="Compare"
local invalid=lead(992007,"Auction",100);invalid.gain=0/0
local later=lead(992008,"Owned",200);later.level=31
candidates={copper,token,mystery,cheap,high,down,invalid,later}
local summary=A.summary(c)
assert(summary.count==3 and summary.top==cheap)
c.reals=25;c.money=12000
assert(A.summary(c).count==5)
c.reals=20;c.money=10000
local filters,tune=render(A,c,4)
filters[2].action()
assert(A.summary(c).count==2)
filters[4].action()
assert(A.summary(c).count==4)
find(tune(3),"Big gains").run()
assert(A.summary(c).top==copper)
assert(A.rows(c,3)[6].value=="Over budget")
find(tune("Tools"),"Reset all filters").run()
local far,nearby,blocked=lead(992009,"Quest",11),lead(992010,"Quest",10),lead(992011,"Quest",100)
local function quest(r,x,min)
    r.questID=r.id
    ns.QuestIndex[r.id]={id=r.id,name="Route",level=30,min=min or 30,zone="Elwynn Forest",start={map=11,x=x,y=50}}
end
quest(far,99);quest(nearby,51);quest(blocked,52,31)
local dungeon=lead(992012,"Dungeon",12);dungeon.note="Razorfen Kraul  •  Boss"
local raid=lead(992013,"Raid",100)
candidates={far,nearby,blocked,dungeon,raid}
local positions=0
ns.Nav.here=function() positions=positions+1;return {x=50,y=50,map=11} end
ns.Nav.vector=function(a,b) return (b.x-a.x)*100,(b.y-a.y)*100,true end
assert(A.summary(c).count==3 and A.summary(c).top==nearby)
assert(A.summary(c,true).count==2 and A.summary(c,true).top==nearby)
assert(A.summary(c,false).count==3 and A.rows(c,4)[1].value=="Off")
candidates={dungeon}
assert(A.summary(c).top==dungeon and not A.summary(c,true).top and A.summary(c,true).count==0)
candidates={far,nearby,blocked,dungeon,raid}
assert(A.rows(c,3)[5].note:find("Under 500 yd"))
A.rows(c,4)[1].action()
assert(A.summary(c).count==2)
c.completed={nearby.id}
assert(A.summary(c).top==far and A.summary(c).count==1)
c.completed={}
local calls=positions
alt.gear={};alt.level=30;alt.completed={};alt.talents={tree=1,points={21,0,0}}
assert(A.summary(alt).count==3 and positions==calls and A.summary(alt).top==far)
assert(B.rows(alt,1)[1].kind=="Saved")
assert(A.rows(alt,4)[1].value=="Off" and A.rows(c,4)[1].value=="On")
print("Advisor and Build outlook passed • "..count.." classes, equipment, filters, wallet, travel, preview, milestones, alts")
""")
