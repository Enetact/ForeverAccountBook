"""Character-local journal, real route previews and Farm log arithmetic in Lua 5.1."""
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
now=1797183546;zone=1449;px=.50;py=.50;ore=1;stone=1
function GetServerTime() return now end
function InCombatLockdown() return combat end
function IsInInstance() return instance,"none" end
function issecretvalue(x) return x=="SECRET" end
function GetProfessions() return 11 end
function GetProfessionInfo() return "Bergbau",1,300,300,1,0,186 end
function UnitLevel() return 60 end
function m:IsVisible() return self:visible() end
function m:GetMapID() return self.map end
function m:GetCanvas() return self.canvas end
function m:GetCanvasScale() return 1 end
function m:SetParent(p) self.parent=p end
WorldMapFrame=CreateFrame("Frame")
WorldMapFrame.canvas=CreateFrame("Frame",nil,WorldMapFrame)
WorldMapFrame.canvas:SetSize(1000,700)
WorldMapFrame:Hide()
function OpenWorldMap(map) WorldMapFrame.map=map;WorldMapFrame:Show() end
C_Map={GetMapInfo=function(id) return {name="Zone "..id,mapID=id} end,
    GetBestMapForUnit=function() return zone end,
    GetPlayerMapPosition=function() return {x=px,y=py} end,
    GetMapWorldSize=function() return 3000,2000 end}
function C_Container.GetContainerItemInfo(b,s)
    if b~=0 or s>2 then return end
    return {itemName="Ore",itemID=s==1 and 10620 or 12365,stackCount=s==1 and ore or stone,quality=1}
end
""")
for item in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if item.endswith(".lua"):
        lua.execute((src / item).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)

lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local H,R,T=ns.Harvest,ns.Profits,ns.Trails
local c=ns.Journey.player()
local other={skills={{name="Fishing",rank=1}}}
local function check(c,tab,mod)
    for m=1,4 do
        local tiles={}
        local context=mod.toolbar(c,tab,m,function(i,name,value,note,icon,fn,accent)
            assert(name and value and note and icon and type(fn)=="function" and accent)
            tiles[i]=fn
        end,function(label,fn) assert(label=="Tools" and type(fn)=="function") end)
        assert(#tiles==4 and context.owner==c and context.tab==tab)
        local rows,help,empty=mod.rows(c,m,context.data)
        assert(help and (#rows>0 or empty))
        for _,r in ipairs(rows) do
            assert(r.name and r.note and r.kind and r.value and r.icon)
            assert(not r.progress or (r.progress>=0 and r.progress<=1))
            assert(not r.signedRatio or (r.signedRatio>=-1 and r.signedRatio<=1))
            assert(r.accent:match("^%x%x%x%x%x%x$"))
        end
    end
end
ns.checking=true
check(c,122,H);check(c,123,R)
assert(not H.record(c,true) and not H.command(c,"hit"))
ns.checking=nil
assert(not c.harvestLog and not c.farmLog and not c.trailBook)
assert(H.describe(c)=="Mining")
assert(not H.record(other,true) and not other.harvestLog)
local selected=ns.SelectedCharacter
ns.SelectedCharacter=function() return other end
assert(not H.record(c,true))
ns.SelectedCharacter=selected
combat=true;assert(not H.record(c,true))
combat="SECRET";assert(not H.record(c,true));combat=nil
instance=true;assert(not H.command(c,"sample"));instance=nil
px=0;py=0;assert(not H.record(c,true))
px="SECRET";assert(not H.record(c,true))
px=.50;py=.50
assert(not H.command(c,"hit miss") and not H.record(c,nil) and not H.record(c,true,"Unknown"))
assert(H.command(c,"mining sample") and not c.harvestLog)
ore=4;now=now+5
emit("BAG_UPDATE_DELAYED")
assert(not c.harvestLog)
assert(H.command(c,"hit"))
local first=c.harvestLog[1]
assert(first.qty==3 and first.id==10620 and first.hit and first.skill=="Mining")
assert(not H.record(c,false) and #c.harvestLog==1)
now=now+5;px=.501
assert(H.record(c,false))
local s=H.snapshot(c)
assert(#s.spots==1 and s.hits==1 and s.n==2 and s.spots[1].units==3)
assert(H.command(c,"undo") and c.harvestLog[1]==first and not H.command(c,"undo"))
now=now+5;px=.34
assert(H.command(c,"sample"));ore=5;stone=2
assert(H.record(c,true) and not c.harvestLog[1].qty)
now=now+5;px=.22
assert(H.command(c,"sample"));now=now+91;ore=7
assert(H.record(c,true) and not c.harvestLog[1].qty)
now=now+5;px=.75
assert(H.command(c,"sample"));px=.77;ore=9
assert(H.record(c,true) and not c.harvestLog[1].qty)
now=now+5;px=.79
local capture=ns.Capture;ns.Capture=function() return c end
assert(not H.command(c,"sample"));ns.Capture=capture
assert(H.record(c,false))
s=H.snapshot(c)
assert(#s.loop==4 and #s.spots==5 and s.loop[1].p.x==77)
assert(s.loop[2].p.x==50 and s.loop[3].p.x==34 and s.loop[4].p.x==22)
for i,p in ipairs(s.points) do assert(p.number==i and p.map==1449) end
local markers,preview=nil,ns.MapPins.previewRoute
function ns.MapPins.previewRoute(who,points)
    markers=points
    return preview(who,points)
end
assert(H.command(c,"map") and WorldMapFrame.map==1449 and #markers==4)
WorldMapFrame:Hide()
assert(not c.trailBook and not c.fabPoint)
local oldNavigate=ns.Navigate
local destination
ns.Navigate=function(t,m) destination=t*10+m end
local circuit=H.rows(c,3,s)
assert(#circuit==5)
circuit[1].action("RightButton")
assert(T.summary(c).loop and #T.points(c)==4 and destination==1061)
local book=c.trailBook
circuit[1].action("RightButton")
assert(c.trailBook==book)
zone=1452;now=now+5
assert(H.record(c,true))
s=H.snapshot(c)
assert(#s.history==6 and #s.loop==1 and s.map==1452 and not H.command(c,"map"))
assert(H.command(c,"herbs miss") and H.snapshot(c).skill=="Herbalism")
assert(H.snapshot(c).n==1 and #H.snapshot(c).loop==0)
assert(H.command(c,"mining") and destination==1221)
check(c,122,H);check(other,122,H)
assert(not other.harvestLog)
for i=1,245 do
    now=now+5;px=.01*(1+i%80)
    assert(H.record(c,i%3~=0))
end
assert(#c.harvestLog==240 and #H.snapshot(c).loop==6)
local tail=c.harvestLog[240]
now=now+10
assert(H.record(c,false) and #c.harvestLog==240)
assert(H.command(c,"undo") and c.harvestLog[240]==tail and #c.harvestLog==240)
check(c,122,H)
assert(not c.farmLog and R.snapshot(c).selected.runs==0)

local function trial(key,ago,sec,net,qty)
    return {key=key,finish=now-ago,start=now-ago-sec,elapsed=sec,net=net,zone="Valley",
        delta={[10620]=qty},travel=10,idle=20,rate=ns.Farming.hour(net,sec)}
end
local a=trial("g_crater",0,600,4000,2)
local b=trial("g_crater",600,1800,-1000,3)
local d=trial("g_rich",2400,600,-4000,2)
local excluded=trial("g_rich",3000,600,20000,99);excluded.excluded=true
local closed=trial("g_rich",3600,600,10000,12);closed.closed=true
local short=trial("g_rich",4200,90,4000,12)
local old=trial("g_rich",31*86400,600,500,2)
local future=trial("g_rich",-600,600,900,4)
local duplicate=trial("g_rich",1,600,500,5)
c.farmLog={d,a,a,b,duplicate,excluded,closed,short,old,future,"bad"}
local quote={at=now,expires=now+600,count=6,price=100}
c.market={items={[10620]={samples={quote}}}}
local x=R.snapshot(c)
assert(x.skipped==5 and x.outside==1 and x.overlap==2)
assert(x.selected.runs==3 and x.selected.elapsed==3000 and x.selected.net==-1000)
assert(x.selected.cash==-1200 and x.selected.units==7 and not x.selected.estimate)
assert(x.items[1].status=="Low supply" and not x.groups.g_crater.estimate)
quote.count=7
x=R.snapshot(c)
local g=x.groups.g_crater
assert(g.reliable and g.cash==4500 and g.estimate==500 and g.material==750)
assert(g.latest==24000 and g.before==-2000 and g.trend==26000)
assert(x.selected.estimate==700 and x.selected.material==840 and x.selected.net==-1000)
assert(x.selected.travel==30 and x.selected.idle==60)
assert(not x.groups.g_rich.reliable and x.groups.g_rich.trend==nil)
check(c,123,R);check(other,123,R)
local rows=R.rows(c,1,x)
assert(rows[2].signedRatio>0 and rows[3].signedRatio==-1)
local mats=R.rows(c,3,x)
mats[2].action()
assert(destination==1233 and R.snapshot(c).selected.estimate==665)
assert(R.snapshot(other).fee==0)
rows[2].action()
assert(destination==1234 and R.snapshot(c).selected.runs==2)
local tiles={}
R.toolbar(c,123,4,function(i,_,_,_,_,fn) tiles[i]=fn end,function() end)
tiles[4]();assert(R.snapshot(c).selected.runs==3)
tiles[1]();assert(R.snapshot(c).selected.runs==4)
tiles[1]();assert(R.snapshot(c).days==7)
quote.expires=now
assert(R.snapshot(c).items[1].status=="Stale" and not R.snapshot(c).selected.estimate)
quote.expires=now+600
d.delta[10620]=-1;x=R.snapshot(c)
assert(x.selected.decrease and not x.selected.estimate and x.selected.net==-1000)
d.delta=nil;x=R.snapshot(c)
assert(x.selected.missing==1 and not x.selected.estimate and x.selected.cash==-1200)
d.delta={bad="bad"};check(c,123,R)
local la=trial("local",0,600,1000,50)
local lb=trial("local",600,600,2000,80);lb.zone="Hills"
c.farmLog={la,lb};x=R.snapshot(c)
assert(#x.routes==2 and not x.selected.material and x.selected.units==0)
c.farmLog={a,b};assert(not a.excluded and not b.excluded)
ns.Navigate=oldNavigate
assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
print("Harvest checks, world map, bounded history and profit comparisons passed.")
""")

lua.execute(r"""
local function click(b,mouse)
    assert(b and b:visible())
    b:run("OnEnter");b:run("OnLeave");b:run("OnClick",mouse or "LeftButton")
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
end
local c=ns.Journey.player()
local cmd=SlashCmdList.FOREVERACCOUNTBOOK
cmd("harvest")
assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
local f=ForeverAccountBookWindow
assert(f.head.txt=="Gathering journal" and f.tools[1].main.txt=="Mining")
local cards=f.coachList.cards
assert(cards[2].record.value=="Log hit")
now=now+5;px=.90
click(cards[2]);assert(c.harvestLog[1].x==90 and c.harvestLog[1].hit)
click(cards[5]);assert(c.harvestLog[1].x~=90)
click(f.tools[1]);click(f.menu.entries[2])
assert(f.tools[1].main.txt=="Herbalism")
cmd("harvest mining")
for i=2,4 do click(f.filters[i]);assert(cards[1].record and cards[1]:visible()) end
click(f.filters[3]);assert(cards[7]:visible())
click(cards[1]);assert(WorldMapFrame.map==1452 and not f:IsShown())
WorldMapFrame:Hide()
cmd("profits")
assert(f.head.txt=="Farm profits" and cards[2].record.signedRatio==1)
click(cards[2]);assert(ns.Planner.mode==4)
assert(cards[2].delta:visible() and cards[3].delta:visible())
assert(cards[2].track.layer=="BORDER" and cards[2].mid.layer=="ARTWORK" and cards[3].delta.layer=="ARTWORK")
assert(cards[2].record.signedRatio>0 and cards[3].record.signedRatio<0)
click(f.tools[4]);assert(ns.Planner.mode==1)
click(f.filters[2]);assert(cards[1].record.signedRatio==1)
click(f.filters[3]);assert(cards[3].record.id==10620)
click(cards[2]);assert(cards[2].record.value=="15% fee")
click(f.action);click(f.menu.entries[3]);assert(ns.Planner.mode==1 and cards[2].record.kind=="Estimate / h")
click(f.filters[4]);click(cards[2]);assert(ns.Planner.mode==2)
assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
print("Gathering journal and Farm profits UI, filters, overlays and signed charts passed.")
""")
