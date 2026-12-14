"""Lua 5.1 dungeon hunt integration with real atlas, maps, gear, planner and journal."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="hero"}
now=1700000000
time=function() return now end
date=os.date
function ns.CurrentLanguage() return "enUS" end
function ns.Navigate(t,m,d,b) target={tab=t,mode=m,d=d,b=b} end
function CreateFrame() return {SetScript=function() end,RegisterEvent=function() end} end
""")
for name in ("LootData","BisData","Access","Goals","Gear","Catalog","Sources","Upgrades",
             "Planner","Journey","Insights","QuestData","Navigation","Guide","GuidePages",
             "Expeditions","Encounters","MapData","DungeonMaps","Hunts"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf-8-sig"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local H,J=ns.Hunts,ns.Journey
local gnome="Gnomeregan"
local amb="Dark Iron Ambassador"
local electro="Electrocutioner 6000"
local c={name="First Last",level=30,class="PRIEST",faction="Horde",zone=gnome,gear={},bags={},bank={{id=9447,count=1}},
    bookSet="Custom",bookSets={Custom={name="Custom",items={[11]={id=9447},[12]={id=9447},[16]={id=9457}}}},
    goals={{kind="item",id=9457,qty=1},{kind="item",id=7713,qty=1}},bookFav={[9457]={},[9454]={}},
    access={{name=gnome,kind="Shortcut",detail="Retrieve Workshop Key",status="Bank record"}}}
local alt={name="Other",level=60,class="WARRIOR",gear={},bags={},bank={},bookSet="Empty",bookSets={Empty={items={}}}}
ForeverAccountBookDB={characters={hero=c,alt=alt},ui={},schema=1}
local function find(rows,name)
    for _,r in ipairs(rows) do if r.name==name or r.id==name then return r end end
end
local function click(r,button) assert(r and r.action);r.action(button or "LeftButton") end
local function rows(m,owner)
    local list,info,empty=H.rows(owner or c,m)
    assert(type(info)=="string" and type(empty)=="string")
    for _,r in ipairs(list) do assert(r.name and r.note and r.kind and r.value) end
    return list
end
local function visit(start,seconds,d,b)
    return {name=d or gnome,start=start,elapsed=seconds,finish=start+seconds,bosses={[b or amb]=42}}
end
assert(#H.picks(alt)==0 and #H.picks(nil)==0 and #rows(2)==#ns.LootData)
local first=H.picks(c)[1]
assert(first.name==gnome and first.targets==3 and first.missing==3 and first.unknown==0)
assert(not first.minutes and first.runs==0 and not first.blocked)
local lib="Scarlet Monastery: Library"
assert(find(H.picks(c),lib).blocked)
assert(find(rows(1),9447).value=="1/2")
local d=first.dungeon
local b=find(d.bosses,amb)
assert(b)
H.open(c,d,b)
assert(target.tab==85 and target.mode==4)
local plan=rows(4)
assert(find(plan,9457) and not find(plan,9447) and find(plan,"Shortcut").value=="Bank record")
click(find(plan,amb));assert(target.tab==78)
local md,mb=ns.DungeonMap.selection(c);assert(md==d and mb==b)
click(find(plan,amb),"RightButton");assert(target.tab==74 and target.mode==4)
click(find(plan,9457));assert(target.tab==75 and target.mode==4)
click(find(plan,"Browse more drops"));assert(target.tab==16 and target.d==d and target.b==b)
click(find(plan,"Dungeon prep"));assert(target.tab==55)
local original=ns.Nav.set
ns.Nav.set=function(ch,p) assert(ch==c and p.map==1426 and p.x==d.x);point=p;return true end
click(find(plan,"Entrance"));assert(point.y==d.y)
ns.Nav.set=original
click(first);assert(target.tab==85 and target.mode==4 and find(rows(4),9447))
local suggested
for _,r in ipairs(rows(4)) do if r.kind=="Consider" then suggested=r;break end end
assert(suggested and suggested.id and not J.tracked(c,suggested.id))
click(suggested);assert(target.tab==35)
click(suggested,"RightButton");assert(J.tracked(c,suggested.id))
click(find(rows(1),suggested.id),"RightButton");assert(not J.tracked(c,suggested.id))
click(find(rows(1),9457),"RightButton");assert(not J.tracked(c,9457))
click(find(rows(1),9457),"RightButton");assert(J.tracked(c,9457))
local v=visit(12000,601)
v.encounters={{name=amb,id=1,result="Failed",finish=12011},{name=amb,id=1,result="Kill",finish=12042},
              {name=electro,id=2,result="Kill",finish=12240},{name=electro,id=3,result="Started",start=12300}}
v.receipts={{id=9457,encounter=1,quantity=2},{id=9457,encounter=2,quantity=9},{id=9457,encounter=0},
            {id=9447,encounter=2},{id=9447,encounter=3,quantity=4}}
local old=visit(9000,900);old.loot={9457}
local failed=visit(5000,5000);failed.encounters={{name=amb,id=4,result="Failed"}}
failed.bosses={};failed.receipts={{id=9457,encounter=4,quantity=7}}
local shared="Scarlet Monastery"
local split=visit(4000,300,shared,"Arcanist Doan")
local both=visit(3000,8000,shared,"Arcanist Doan");both.bosses.Herod=88
local ambiguous=visit(2000,0)
ambiguous.encounters={{name=amb,id=7,result="Kill"},{name=electro,id=7,result="Kill"}}
ambiguous.receipts={{id=9457,encounter=7,quantity=9}}
c.visits={v,old,failed,split,both,ambiguous}
local pick=H.picks(c)[1]
assert(pick.name==gnome and pick.runs==3 and pick.timed==2 and pick.minutes==13 and pick.visits==4)
assert(find(H.picks(c),lib).minutes==5)
local active=visit(15000,1800);active.finish=nil
J.sessions[c]={run=active}
assert(H.picks(c)[1].minutes==13 and H.picks(c)[1].runs==3)
plan=rows(4)
assert(find(plan,9457).note:find("1 receipt") and find(plan,9457).note:find("2 units"))
assert(find(plan,9447).note:find("quantity unknown"))
click(find(plan,"Time to allow"))
assert(target.mode==3 and rows(3)[1].name==gnome and rows(3)[1].note:find("2 linked"))
click(rows(3)[2],"RightButton");assert(target.tab==56 and target.mode==2)
click(rows(3)[1]);assert(rows(3)[1].name=="All targets")
assert(rows(3,alt)[1].note:find("0 kills") and not find(rows(3,alt),amb))
H.open(c,d,b);assert(rows(3)[1].name==amb)
H.open(c);assert(target.mode==1 and rows(3)[1].name=="All targets")
c.lockouts={{name=gnome,reset=now+30}}
assert(find(H.picks(c),gnome).reason=="Saved")
now=now+30;assert(not find(H.picks(c),gnome).blocked)
c.bank=nil
assert(find(H.picks(c),gnome).unknown==3 and find(H.picks(c),gnome).missing==0 and find(rows(1),9447).value=="0/2 ?")
c.bank={{id=9447,count=2},{id=9457,count=1},{id=9454,count=1}}
assert(not find(H.picks(c),gnome) and find(rows(2),gnome).kind=="Owned")
alt.goals={{kind="item",id=252782,qty=1}}
assert(find(H.picks(alt),"Ragefire Chasm").targets==1)
alt.faction="Alliance";assert(find(H.picks(alt),"Ragefire Chasm").reason=="Opposing city")
local ony=find(ns.LootData,"Onyxia's Lair")
alt.goals={{kind="item",id=ony.bosses[1].items[1].id,qty=1}}
assert(find(H.picks(alt),ony.name).reason=="Check amulet")
alt.access={{name=ony.name,kind="Attunement",status="Attuned",detail="Carried"}}
assert(not find(H.picks(alt),ony.name).blocked)
assert(#H.rows(nil,1)==0)
""")
print("Dungeon hunts passed - atlas, inventory, access, timing, receipts, wings, alt isolation and links.")
