"""Offline Lua 5.1 checks for Farm analysis, using only synthetic farm trials."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
clock=1740000000
date=os.date
CreateFrame=function() return {RegisterEvent=function() end,SetScript=function() end} end
GetServerTime=function() return clock end
ns={key="main",Planner={}}
main={level=32,bags={},faction="Horde",money=30000}
alt={level=40,faction="Horde"}
ForeverAccountBookDB={characters={main=main,alt=alt}}
ns.Navigate=function(t,m) tab=t;mode=m end
ns.MarketOpen=function(c,id) assert(c==main);market=id end
GetItemInfo=function(id) if id==4306 then return "Silk Cloth" end end
GetMoney=function() return main.money end
UnitLevel=function() return main.level end
UnitXP=function() return xp end
UnitXPMax=function() return cap end
ns.Capture=function()
    main.bagAt=clock
    main.bags={unpack(main.bags)}
    return main
end
""")
for name in ("Gear", "Journey", "Farming", "FarmReview"):
    lua.execute((src/(name + ".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute("""
local R,F=ns.FarmReview,ns.Farming
local function page(m,c)
    local rows,info,empty=R.rows(c or main,m)
    assert(type(info)=="string" and (#rows>0 or empty))
    for _,r in ipairs(rows) do assert(r.name and r.note and r.kind and r.value) end
    return rows
end
for i=1,4 do page(i) end
assert(R.summary(nil).runs==0 and #R.rows(nil,1)==0)
assert(not main.farmLog and not alt.farmLog)
local function sample(key,age,elapsed,net,gain,delta,excluded)
    return {key=key,finish=clock-age,start=clock-age-elapsed,elapsed=elapsed,net=net,
        xp=gain,delta=delta,excluded=excluded}
end
local day=86400
main.farmLog={
    sample("mud",1,600,2000,200,{[4306]=2}),
    sample("northfold",3,600,-1000,0,{[4306]=4}),
    sample("mud",9*day,1800,9000,nil,{[4306]=-1,[2589]=3}),
    sample("mud",7*day,600,2000,100,{}),
    sample("mud",2*day,40,999999,999999,{[4306]=50}),
    sample("mud",3*day,3600,999999,999999,{[4306]=10},true),
    sample("local",40*day,300,100,0,{}),
    sample("retired",day,600,1,nil,{})
}
local a=R.summary(main)
assert(a.metricKey=="net" and a.period=="All saved" and a.locations==3)
assert(a.total==8 and a.runs==5 and a.partial==2 and a.excluded==1)
assert(a.route=="mud" and a.best=="Mudsnout textiles" and a.weighted==ns.Journey.money(11169).."/h")
local routes=page(1)
local lead=routes[1]
assert(#routes==3 and lead.rate==15600 and lead.elapsed==3000 and lead.runs==3)
assert(lead.materials==2 and lead.progress==1 and lead.status=="Repeated")
assert(lead.consistency=="2/3 close" and lead.low==12000 and lead.high==18000)
assert(lead.xp==nil and lead.xpRuns==2 and lead.partialCount==1 and lead.excluded==1)
assert(lead.delta==ns.Journey.money(0).."/h" and lead.median==12000)
assert(routes[3].rate==-6000 and routes[3].verdict=="Downgrade")
lead.action("RightButton")
assert(tab==42 and mode==3 and ns.FarmRows(main,42,3)[1].name=="Mudsnout textiles")
lead.action()
assert(tab==110 and mode==2 and R.summary(main).filter=="Mudsnout textiles")
assert(R.summary(main).selectedRuns==3 and R.summary(main).selectedTotal==5)
local runs=page(2)
assert(#runs==5 and runs[1].delta==lead.delta and runs[2].partial and runs[3].excluded)
assert(runs[4].delta==ns.Journey.money(-6000).."/h" and not runs[5].delta)
runs[1].action()
assert(tab==43 and mode==2 and ns.FarmRows(main,43,2)[2].value=="+2")
runs[1].action("RightButton")
assert(tab==42 and mode==3)
local material=page(3)
assert(#material==2)
local silk=material[1].id==4306 and material[1] or material[2]
assert(silk.runs==3 and silk.rate==1.2 and silk.progress==1/3)
silk.action("RightButton")
assert(market==4306 and R.summary(main).metricKey=="net")
silk.action()
a=R.summary(main)
assert(tab==110 and mode==1 and a.metricKey=="item" and a.itemName=="Silk Cloth" and not a.filter)
assert(a.route=="northfold" and page(1)[1].rate==24)
assert(page(1)[2].rate==1.2 and page(1)[3].rate==0)
assert(R.summary(alt).metricKey=="net" and not alt.farmLog)
R.cycle(main);R.cycle(main)
a=R.summary(main)
assert(a.metricKey=="xp" and a.runs==4 and a.partial==3 and a.excluded==1 and a.itemName==nil)
assert(page(1)[1].rate==900 and page(1)[1].xp==300 and page(1)[2].rate==0)
assert(page(2)[7].status=="No XP scan")
R.cycle(main)
assert(R.summary(main).metricKey=="positive" and R.summary(main).weighted=="80%")
assert(page(1)[1].consistency=="3/3 positive")
R.window(main)
assert(R.summary(main).total==6 and R.summary(main).runs==3)
R.window(main)
assert(R.summary(main).total==7 and R.summary(main).runs==4)
R.window(main,"RightButton")
assert(R.summary(main).period=="7 days" and R.summary(alt).period=="All saved")
page(4)[3].action("RightButton")
assert(R.summary(main).minimum==30 and R.summary(main).runs==0)
page(4)[6].action()
assert(R.summary(main).minimum==5 and not R.summary(main).itemName)
assert(main.farmLog[3].delta[4306]==-1 and main.farmLog[6].excluded and #main.farmLog==8)
page(1)[1].action();R.clear(main)
assert(#page(2)==8 and not R.summary(main).filter)
alt.farmLog={sample("local",60,300,300,nil,{}),sample("local",600,600,400,nil,{})}
alt.farmLog[1].zone="Arathi Highlands"
alt.farmLog[2].zone="Wetlands"
assert(R.summary(alt).locations==2 and R.summary(alt).route=="local")
page(1,alt)[1].action()
assert(R.summary(alt).filter:find("Arathi Highlands") and #page(2,alt)==1)
assert(not R.summary(main).filter)
R.clear(alt)
alt.farmLog={false,{},sample("local",3,600,400,nil,nil)}
assert(R.summary(alt).runs==1 and R.summary(alt).partial==2 and #page(3,alt)==0)
for i=1,4 do page(i,alt) end
alt.farmLog={}
for i=1,45 do alt.farmLog[i]=sample("mud",i,300,-i,nil,{}) end
assert(R.summary(alt).runs==40 and page(1,alt)[1].rate<0)
assert(R.summary(main).runs==5)
print("PASS - weighted rates, missing vs zero, dates, exclusions, item comparisons, per-route history, filters and isolation")

-- Real start/stop path. Check fresh snapshot reads and cap or ambiguous XP.
F.review(main,"mud")
local function timed(level,a,b,capA,capB,nextLevel)
    main.level=level;xp=a;cap=capA
    ns.FarmRows(main,43,1)[1].action()
    assert(F.active(main))
    clock=clock+600
    main.level=nextLevel or level;xp=b;cap=capB
    ns.FarmRows(main,43,1)[1].action()
    assert(not F.active(main))
    return main.farmLog[1].xp
end
assert(timed(32,300,500,5000,5000)==200)
assert(timed(32,300,300,5000,5000)==0)
assert(timed(32,4900,100,5000,5500,33)==200)
assert(timed(32,4900,100,5000,5500,34)==nil)
assert(timed(32,4900,100,5000,5000)==nil)
assert(timed(32,300,700,nil,5000)==nil)
assert(timed(32,300,nil,5000,5000)==nil)
assert(timed(59,4000,0,5000,1000,60)==nil)
assert(timed(60,0,0,1000,1000)==nil)
issecretvalue=function(x) return x==777 end
assert(timed(32,777,900,5000,5000)==nil)
print("PASS - captured XP for ordinary, zero and single-level gains, skipped missing, capped and ambiguous endpoints")
""")

# Verify the production toolbar integrates with the selected character's analysis.
lua.execute('ns.Planner.groups={};ns.PageIcon=function() return 1 end')
lua.execute((src / "Track.lua").read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute("""
local function controls()
    local ops={}
    ns.Track.toolbar(main,110,1,function(i,title,value,note,icon,action)
        assert(value and title and note and icon)
        ops[i]=action
    end,function(title,action) ops[5]=action end)
    return ops
end
local a=controls()
a[1]()
assert(tab==110 and mode==1 and ns.FarmReview.summary(main).metricKey=="xp")
a[2]()
assert(ns.FarmReview.summary(main).period=="7 days")
a[3]()
assert(tab==110 and mode==2)
ns.Track.rows(main,110,1)[1].action()
assert(ns.FarmReview.summary(main).filter)
controls()[5]()
assert(not ns.FarmReview.summary(main).filter)
a[4]()
assert(tab==110 and mode==4)
a[5]()
assert(tab==42 and mode==1)
assert(ns.Track.describe(main,110))
print("PASS - Track controls, options, metric, period, filter and routes")
""")

# Exercise the actual card handlers with the same frame double as test_ui.
ui = ast.parse(Path(__file__).with_name("test_ui.py").read_text(encoding="utf8"))
mock = next(n.value for n in ast.walk(ui)
            if isinstance(n, ast.Constant) and isinstance(n.value, str) and "function emit(event," in n.value)
frames = LuaRuntime(unpack_returned_tuples=True)
frames.execute(mock)
for module in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if module.endswith(".lua"):
        frames.execute((src / module).read_text(encoding="utf8"), "ForeverAccountBook", frames.globals().ns)
frames.execute(r"""
ForeverAccountBookDB={schema=1,ui={},characters={}}
emit("ADDON_LOADED","ForeverAccountBook")
emit("PLAYER_LOGIN")
emit("PLAYER_ENTERING_WORLD")
local function click(b,mouse)
    assert(b:visible())
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick",mouse or "LeftButton")
end
SlashCmdList.FOREVERACCOUNTBOOK("farmstats")
local f=ForeverAccountBookWindow
assert(f.head.txt=="Farm analysis")
local R=ns.FarmReview
local main=ns.Journey.player()
local now=GetServerTime()
local function sample(key,age,elapsed,net,gain,delta,excluded)
    return {key=key,finish=now-age,start=now-age-elapsed,elapsed=elapsed,net=net,
        xp=gain,delta=delta,excluded=excluded}
end
main.farmLog={
    sample("mud",1,600,2000,200,{[4306]=2}),
    sample("northfold",3,600,-1000,0,{[4306]=4}),
    sample("mud",9*86400,1800,9000,nil,{[4306]=-1,[2589]=3}),
    sample("mud",7*86400,600,2000,100,{}),
    sample("mud",2*86400,40,999999,999999,{[4306]=50}),
    sample("mud",3*86400,3600,999999,999999,{[4306]=10},true),
    sample("local",40*86400,300,100,0,{}),
    sample("retired",86400,600,1,nil,{})
}
local function clean()
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].section.." / "..ns.issues[1].message)
end
for i=1,4 do
    ns.Navigate(110,i)
    assert(f.head.txt=="Farm analysis")
    f:run("OnMouseWheel",-1)
    f:run("OnMouseWheel",1)
    f.edit:SetText("Unlikely search")
    f.edit:SetText("")
    clean()
end
ns.Navigate(110,3)
click(f.rows[1])
assert(R.summary(main).metricKey=="item" and ns.Planner.mode==1)
for i=1,4 do
    click(f.tools[1])
    assert(ns.Planner.mode==1)
    clean()
end
local farm=f.trackPages[110]
local b=farm.cards[1]
assert(b:visible() and b.title.txt==b.record.name and b.value.txt==b.record.value)
click(b,"RightButton")
assert(f.head.txt=="Gold farms")
ns.Navigate(110,1)
click(farm.cards[1])
assert(R.summary(main).filter and ns.Planner.mode==2)
clean()
click(farm.cards[1])
assert(f.head.txt=="Farm log")
clean()
print("PASS - fully loaded mock UI, farmstats entry, all views, search, item, filter, metric, drill-down")
""")
