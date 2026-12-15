"""Offline Lua 5.1 checks for the manual farming coach and wallet trials."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("""
ns={key="player",Planner={}}
clock=100000
GetServerTime=function() return clock end
date=os.date
InCombatLockdown=function() return fighting end
GetMoney=function() if not blocked then return player.money end end
CreateFrame=function()
  return {RegisterEvent=function() end,SetScript=function(self,e,f) logout=f end}
end
C_Item={
  GetItemInfo=function(id) return "A","item:"..id,1,0,0,"","",20,"",0,17 end,
  IsItemDataCachedByID=function() return true end
}
player={level=30,faction="Horde",zone="Hillsbrad Foothills",money=14000,
  bags={{id=4306,count=3},{id=4306,count=1},{id=1,count=2}},bagAt=clock,bagFree=8,
  trade={auctions={rows={{id=4306,count=5,expires=clock+100},{id=4306,count=8,sold=true}}}}}
alt={level=30,faction="Alliance",money=14000,bags={},zone="Wetlands"}
ForeverAccountBookDB={characters={player=player,alt=alt}}
ns.Navigate=function(t,m) tab=t;mode=m end
ns.Nav={set=function(c,p) assert(c==player);last=p;return true end}
ns.Capture=function()
    if not stale then player.bags={unpack(player.bags)};player.bagAt=clock end
    return player
end
""")
for name in ("Gear", "Journey", "Farming"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute("""
local F=ns.Farming
local function page(t,m,c) return ns.FarmRows(c or player,t,m) end
local function find(list,name) for _,r in ipairs(list) do if r.name==name then return r end end end
local function click(r,b) assert(r and r.action);r.action(b or "LeftButton") end
local function start() click(page(43,1)[1]) end
local function stop() click(page(43,1)[1]) end
local seen={}
for _,r in ipairs(F.routes) do
    assert(not seen[r.key] and r.lo<=r.hi and r.hi<=60)
    seen[r.key]=true
    assert(r.loop and r.risk and r.sell)
    for _,p in ipairs(r.points) do
        assert(r.map>0 and p[1]>0 and p[1]<100 and p[2]>0 and p[2]<100 and p[3])
    end
end
assert(#F.routes==32)
for _,side in ipairs({"Horde","Alliance"}) do
    for n=1,60 do
        local c={level=n,faction=side}
        local choices=page(42,1,c)
        assert(#choices>=2,side.." "..n)
        for i=1,4 do
            for _,t in ipairs({42,43}) do
                local rows,info,empty=page(t,i,c)
                assert(type(info)=="string" and (#rows>0 or empty))
                for _,r in ipairs(rows) do assert(r.name and r.note and r.kind and r.value) end
            end
        end
    end
end
assert(not find(page(42,1),"Moss creeper silk"))
assert(find(page(42,1,alt),"Moss creeper silk"))
assert(not find(page(42,1),"Hillsbrad hides"))
player.skills={{name="Skinning",rank=150}}
assert(find(page(42,1),"Hillsbrad hides"))
local zone=player.zone
player.zone="The Barrens"
player.skills[1].rank=190
assert(find(page(42,1),"Hillsbrad hides").value=="Skinning 150+")
assert(find(page(42,2),"Deviate Fish circuit"))
player.zone=zone
player.skills[1].rank=150
assert(not page(43,1,alt)[1].action)
click(find(page(42,1),"Mudsnout textiles"))
assert(tab==42 and mode==3)
click(page(42,3)[4])
assert(last.map==1424 and last.x==64.1 and last.y==61.7)
local silk=find(page(42,4),"Silk Cloth")
assert(silk.note:find("4 in bags") and silk.note:find("5 listed") and silk.value:find("17c"))
for _,flag in ipairs({"stale","blocked","fighting"}) do
    _G[flag]=true;start();assert(not F.active(player));_G[flag]=false
end
start()
assert(F.active(player) and tab==43 and mode==1 and not F.active(alt))
player.money=15000;player.bags={{id=4306,count=8},{id=2,count=1}}
clock=clock+600
local session=page(43,1)
assert(session[3].value==ns.Journey.money(6000).."/h")
blocked=true;stop();assert(F.active(player));blocked=false
stop()
local t=player.farmLog[1]
assert(not F.active(player) and t.net==1000 and t.rate==6000 and t.delta[4306]==4 and t.delta[1]==-2 and t.delta[2]==1)
assert(tab==43 and mode==2 and #page(43,2)==4 and #page(43,4)==1)
start();clock=clock+1200;player.money=14000;stop()
assert(player.farmLog[1].rate==-3000 and page(43,4)[1].value==ns.Journey.money(0).."/h")
click(page(43,3)[1],"RightButton")
assert(page(43,4)[1].value==ns.Journey.money(6000).."/h")
click(page(43,3)[1],"RightButton")
start();clock=clock+14;player.money=30000;stop()
assert(not player.farmLog[1].rate and page(43,4)[1].value==ns.Journey.money(0).."/h")
click(page(43,3)[3]);assert(page(43,2)[2].value=="+4")
local oldStart=page(43,1)[1]
ns.key="alt";click(oldStart)
assert(not F.active(player) and not F.active(alt))
ns.key="player"
start();clock=clock+360;ns.Capture();logout()
assert(player.farmLog[1].closed and player.farmLog[1].excluded and not F.active(player))
for i=1,43 do start();clock=clock+301;stop() end
assert(#player.farmLog==40 and not alt.farmLog)
print("PASS - 32 farms, both factions 1-60, map and market rows, fresh endpoints, wallet, bags, history and rankings")
""")

# Recheck the installed module contract with the actual collector and waypoint adapter.
lua.execute("""
    function UnitGUID() return "player" end
    function UnitName() return "Test" end
    function UnitLevel() return 30 end
    function UnitFactionGroup() return "Horde" end
    function GetRealZoneText() return "Hillsbrad Foothills" end
    function GetMoney() return coins end
    C_Container={
        GetContainerNumSlots=function(id) return id==0 and 10 or 0 end,
        GetContainerItemInfo=function(id,s)
            if s==1 then return {itemID=4306,itemName="Silk Cloth",stackCount=qty} end
        end
    }
    coins,qty=4100,5
    ForeverAccountBookDB.schema=1
    ForeverAccountBookDB.ui={}
""")
for name in ("Collector","Navigation"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute("""
    local a=ns.FarmRows(player,42,3)
    a[4].action();assert(player.fabPoint.map==1424 and player.fabPoint.x==64.1)
    a[2].action();assert(ns.Farming.active(player))
    coins,qty,clock=4110,12,clock+600
    local b=ns.FarmRows(player,43,1)
    b[1].action()
    local t=player.farmLog[1]
    assert(t.delta[4306]==7 and t.rate==60 and t.net==10)
    print("PASS - actual Collector and Navigation module integration")
""")
