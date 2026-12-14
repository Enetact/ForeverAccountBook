"""Route coverage and decisions through the actual Lua addon with synthetic frames and market snapshots."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

here = Path(__file__).parent
src = here.parent / "ForeverAccountBook"
ui = ast.parse((here / "test_ui.py").read_text(encoding="utf8"))
mock = next(n.value for n in ast.walk(ui) if isinstance(n, ast.Constant)
            and isinstance(n.value, str) and "function emit(event," in n.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock + r"""
now=1797183546;zone=1449;money=5000
function GetServerTime() return now end
function GetMoney() return money end
function InCombatLockdown() return combat end
function IsInInstance() return instance,"none" end
function GetProfessions() return 11,nil,nil,nil,12 end
function GetProfessionInfo(id)
    if id==11 then return "Bergbau",1,300,300,1,0,186 end
    return "Angeln",1,225,225,1,0,356
end
function UnitLevel() return 60 end
function UnitFactionGroup() return "Alliance" end
C_Map={GetMapInfo=function(id) return {name="Map "..id,mapID=id} end,
 GetBestMapForUnit=function() return zone end,GetPlayerMapPosition=function() return {x=.5,y=.5} end}
""")
for item in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if item.endswith(".lua"):
        lua.execute((src / item).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local R,F,T=ns.GatherRoutes,ns.Farming,ns.Trails
local c=ns.Journey.player()
local cmd=SlashCmdList.FOREVERACCOUNTBOOK
local function click(b,mouse)
    assert(b:visible())
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick",mouse or "LeftButton")
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
end
local seen={}
assert(not R.points(nil) and not R.points({}) and not R.points("invalid") and not R.points("local"))
for _,r in ipairs(R.routes) do
    assert(r.gather and not seen[r.key] and F.route(r.key)==r)
    seen[r.key]=true
    assert(#r.points>=3 and #r.points<=6 and r.lo>=1 and r.lo<=60 and r.last>=r.rank and r.last<=300)
    local copy=R.points(r.key)
    assert(#copy==#r.points)
    for i,p in ipairs(copy) do
        assert(p.routeID==r.key and p.number==i and p.map==r.map and p.x==r.points[i][1] and p.y==r.points[i][2])
    end
    copy[1].x=-1
    assert(R.points(r.key)[1].x==r.points[1][1])
    assert(r.loop and r.risk and r.sell and #r.targets>0 and #r.title<=48)
    for _,id in ipairs(r.targets) do assert(ns.GatherData.names[id]) end
    for _,p in ipairs(r.points) do assert(p[3] and ns.Nav.copy({map=r.map,x=p[1],y=p[2]})) end
end
assert(#R.routes==42)
local count=0
for _,side in ipairs({"Horde","Alliance"}) do
    for _,name in ipairs({"Mining","Herbalism","Skinning","Fishing"}) do
        for rank=1,300 do
            local v={name=name,rank=rank,max=300}
            local a={skills={v},level=60,faction=side}
            local s=R.snapshot(a)
            assert(s.name==name and s.rank==rank and #s.gold>=2)
            local route=s.chosen.r
            assert(s.chosen.tier==0 and route.rank<=rank and route.last>=rank,name.." "..side.." "..rank)
            assert((rank==300)==(route.last==300))
            assert(not a.gatherRoute and not a.trailBook and not a.farmLog)
            count=count+1
        end
    end
end
assert(count==2400)
local cap={level=60,faction="Alliance",skills={{name="Mining",rank=225,max=225}}}
assert(R.snapshot(cap).chosen.r.key=="g_mith" and R.snapshot(cap).chosen.ready=="Train first")
cap.skills[1].rank=275;cap.skills[1].max=300;cap.level=55
assert(R.snapshot(cap).chosen.r.key=="g_rich" and R.snapshot(cap).chosen.ready=="Level 58")
cap.skills[1].rank=300;cap.level=40
assert(R.snapshot(cap).chosen.r.lo==47)
assert(not R.inBand(cap,F.route("g_mith")))
assert(R.snapshot(c).name=="Mining" and R.snapshot(c).rank==300)
local blank={faction="Alliance",level=4,gatherSkill="Skinning"}
assert(R.snapshot(blank).chosen.tier>0 and #R.nearby(blank,1429)==0)
assert(#R.nearby(c,1449)>0)
cmd("gatherroute fishing")
local f=ForeverAccountBookWindow
assert(f.head.txt=="Gather routes" and f.rows[1].record.note:match("Nat Pagle"))
cmd("maxgold mining");assert(ns.Planner.mode==2)
click(f.rows[1]);assert(f.zoneMap.circuit=="gather" and f.zoneMap.map==1449)
local key=c.gatherRoute
local r=F.route(key)
assert(r.key=="g_crater")
for _,v in ipairs(R.routes) do
    c.gatherSkill=v.skill;c.gatherRoute=v.key
    if not v.side or v.side=="Alliance" then
        local data=R.rows(c,3)
        assert(#data==#v.points and data[1].loc.map==v.map)
        local details=R.rows(c,4)
        assert(#details==8+#v.targets)
    end
end
c.gatherSkill="Mining";c.gatherRoute=key
local z=f.zoneMap
zone=1452
click(z.localMap);assert(T.summary(c).loop and #T.points(c)==#r.points)
assert(not c.fabPoint and T.points(c)[1].map==1449)
zone=1449
local prior=c.trailBook
R.saveTrail(c);assert(c.trailBook==prior)
assert(not T.importLoop(c,"Mixed",{{map=1,x=5,y=5},{map=2,x=3,y=3}}))
assert(c.trailBook==prior and T.undo(c) and #T.points(c)==0)
cmd("maxgold mining");click(f.rows[1]);click(f.zoneMap.destination)
assert(ns.Planner.mode==4 and f.rows[2].record.name=="Start timed trial")
assert(f.rows[4].record.note:match("No qualifying trial"))
click(f.rows[2]);assert(F.active(c))
now=now+120;click(f.rows[6])
now=now+90;click(f.rows[6])
now=now+30;click(f.rows[6],"RightButton")
now=now+360;money=money+100;click(f.rows[1])
assert(not F.active(c) and c.farmLog[1].elapsed==600)
assert(c.farmLog[1].travel==90 and c.farmLog[1].idle==30)
local function sample(k,seconds,net,n)
    return {key=k,start=now-seconds,finish=now,elapsed=seconds,net=net,delta={[10620]=n}}
end
local a=sample(key,600,100,10)
local b=sample(key,1200,600,20)
local short=sample(key,299,1000000,42)
local excluded=sample(key,1200,99999,30);excluded.excluded=true
local old=sample(key,600,90000,25);old.finish=now-32*86400
local closed=sample(key,600,99999,100);closed.closed=true
c.farmLog={a,b,short,excluded,old,closed,sample("g_snow",600,900,3),sample("g_snow",600,900,3)}
local x=R.results(c,r)
assert(x.runs==2 and x.reliable and x.cash==1400 and x.best==1800 and not x.estimate)
assert(R.snapshot(c).gold[1].r.key=="g_snow")
local quote={at=now,expires=now+100,count=100,price=150}
c.market={watch={},items={[10620]={samples={quote}}}}
c.gatherBasket=true
assert(R.results(c,r).estimate==9000)
assert(R.snapshot(c).gold[1].r.key==key)
quote.count=1;assert(not R.results(c,r).estimate);quote.count=100
quote.expires=now;assert(not R.results(c,r).estimate and R.results(c,r).cash==1400)
quote.expires=now+100;b.delta[12363]=1
assert(not R.results(c,r).estimate)
b.delta[12363]=nil;b.delta[10620]=-1
assert(not R.results(c,r).estimate)
c.farmLog={short};assert(not R.results(c,r).cash)
assert(not R.results(blank,r).cash)
R.review(c,key);assert(f.zoneMap.map==1449)
cmd("mark flight Camp")
assert(c.fieldSpots[1].kind=="Flight")
cmd("hour");assert(f.head.txt=="Quest session")
cmd("questsession");assert(f.head.txt=="Quest session")
cmd("session");assert(f.head.txt~="Quest session")
assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
print("PASS - 42 circuits, 2400 skill and faction combinations, real UI actions, timing, trail undo and price guards")
""")
lua.execute("""
local c=ns.Journey.player()
local f=ForeverAccountBookWindow
local n=0
local function click(b)
    assert(b and b:visible(),"hidden control")
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick","LeftButton")
end
for _,r in ipairs(ns.GatherRoutes.routes) do
    c.faction=r.side or "Horde"
    c.skills={{name=r.skill,rank=r.rank,max=300}}
    ns.GatherRoutes.review(c,r.key)
    local z=f.zoneMap
    assert(z:visible() and z.map==r.map and z.circuit=="gather",r.key)
    for i=1,#r.points do
        local b=z.buttons[i]
        assert(b.record and b:visible() and b.record.loc.number==i and b.record.loc.map==r.map and b.record.loc.routeID==r.key)
        -- Both map and legend mark the start gold and the remaining stops mint.
        local color=b.pin.cap.color
        assert(color[1]==b.n.color[1] and (color[1]>color[2])==(i==1),r.key)
        click(b)
        assert(c.fabPoint.map==r.map and c.fabPoint.x==r.points[i][1])
        n=n+1
    end
    click(z.destination)
    assert(ns.Planner.mode==4 and f.rows[1].record.name==r.title)
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
end
assert(n==206)
print("Verified route UI and manual compass at",n,"stops across",#ns.GatherRoutes.routes,"routes")
""")
lua.execute("""
local c,R,f=ns.Journey.player(),ns.GatherRoutes,ForeverAccountBookWindow
local cmd=SlashCmdList.FOREVERACCOUNTBOOK
local function click(b)
    assert(b and b:visible(),"missing control")
    b:run("OnClick","LeftButton")
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
end
local function choose(name)
    for _,b in ipairs(f.menu.entries) do
        if b.choice and b.choice.name==name then click(b);return end
    end
    error(name)
end
local function preview()
    assert(f.tools[2].kicker:GetText()=="PREVIEW MAP")
    assert(f.tools[4].sub:GetText()~="Time this route")
end
local function inactive()
    assert(f.rows[2].record.name~="Start timed trial")
    assert(not ns.Farming.active(c))
end
c.faction="Horde";c.level=32
c.skills={{name="Herbalism",rank=180,max=225}}
cmd("gatherroute herbalism")
local s=R.snapshot(c)
assert(s.automatic.r.key=="g_arathi" and s.fallback.r.key=="g_hills")
preview()
assert(f.tools[2].sub:GetText():find("Level 34"))
assert(f.tools[4].main:GetText()==s.fallback.r.title)
assert(f.rows[1].record.note:find("level 34") and f.rows[2].record.name:find("Gather now"))
assert(f.rows[3].record.name:find("Preview") and f.rows[3].record.value=="Level 34")
click(f.rows[3]);preview()
assert(f.zoneMap.map==1417 and f.zoneMap.buttons[1].record.brief:find("Level 34"))
click(f.zoneMap.destination);inactive()
click(f.rows[2]);assert(f.zoneMap.map==1424 and c.gatherRoute=="g_hills")
assert(f.zoneMap.buttons[1].record.brief:find("uncertain"))
click(f.action);choose("Recommended route")
assert(not c.gatherRoute and ns.Planner.mode==1)
click(f.filters[3]);assert(f.zoneMap.map==1417)
click(f.tools[4]);assert(f.zoneMap.map==1424)
click(f.filters[1]);assert(not c.gatherRoute)
click(f.tools[3]);preview()
assert(ns.Planner.mode==2 and f.rows[1].record.kind=="Preview" and f.rows[1].record.value=="Skill 300")
click(f.filters[4]);inactive()
cmd("gatherroute fishing");preview()
click(f.tools[1]);choose("Auto profession")
assert(not c.gatherSkill and not c.gatherRoute and R.snapshot(c).name=="Herbalism")
assert(not ns.Farming.active(c))
c.level=34;s=R.snapshot(c)
assert(s.chosen.r.key=="g_arathi" and s.chosen.tier==0 and not s.fallback)
cmd("gatherroute herbalism");click(f.filters[4])
assert(f.rows[2].record.name=="Start timed trial")
for _,side in ipairs({"Alliance","Horde"}) do
    c.faction=side;c.level=18;s=R.snapshot(c)
    assert(s.fallback.r.key==(side=="Alliance" and "g_loch" or "g_pine"))
    c.level=1;s=R.snapshot(c)
    assert(not s.fallback and not s.now)
end
assert(#ns.issues==0)
print("PASS - gathering preview warnings, earlier skill bands, trial guards and automatic selection")
""")
