"""Offline Lua 5.1 checks for recommendations and character isolation."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parent.parent / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute('''
ns={key="player",Planner={}}
live={}
C_Item={
   GetItemInfoInstant=function(i)
       local t=live[i]
       if t then return i,"","",t.loc,0,t.cl,t.sub end
   end,
   GetItemInfo=function(i)
       local t=live[i]
       if t then return "Example "..i,"item:"..i,3,50,t.level end
   end,
   GetItemStats=function(l) return (live[tonumber(l:match("item:(%d+)"))] or {}).stats end,
   IsEquippableItem=function(i) return i~=90007 end
}
''')
for name in ("Gear","Goals","BisData","LootData","Upgrades"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute('''
local function find(t,id)
    for _,r in ipairs(t) do if r.id==id then return r end end
end
local c={level=30,class="PRIEST",bookProfile="Discipline|Pre-raid",faction="Horde",gear={},bags={},bank={}}
ForeverAccountBookDB={characters={player=c}}
local function item(n,loc,cl,sub,stat,amount,level)
    local i=90000+n
    live[i]={loc="INVTYPE_"..loc,cl=cl,sub=sub,level=level or 29,stats={["ITEM_MOD_"..stat.."_SHORT"]=amount}}
    return {id=i,slot=n,bag=2,count=1,name="Equipment "..i,link="item:"..i}
end
c.gear={
    item(1,"HEAD",4,1,"INTELLECT",12),
    item(11,"FINGER",4,0,"INTELLECT",9),
    item(12,"FINGER",4,0,"INTELLECT",2),
    item(16,"WEAPON",2,4,"INTELLECT",10),
    item(17,"HOLDABLE",4,0,"INTELLECT",10)
}
c.bags={
    item(2,"HEAD",4,1,"INTELLECT",10),
    item(3,"HEAD",4,1,"INTELLECT",16),
    item(4,"HEAD",4,4,"INTELLECT",100),
    item(5,"HEAD",4,1,"INTELLECT",100,31),
    item(6,"WEAPON",2,7,"INTELLECT",100),
    item(7,"HEAD",4,1,"INTELLECT",100),
    item(8,"2HWEAPON",2,10,"INTELLECT",15),
    item(9,"2HWEAPON",2,10,"INTELLECT",21),
    item(10,"FINGER",4,0,"INTELLECT",3)
}
c.bank={item(13,"SHOULDER",4,1,"INTELLECT",8)}
local now=ns.UpgradeRows(c,1)
for _,i in ipairs({3,9,10,13}) do assert(find(now,90000+i),i) end
for _,i in ipairs({2,4,5,6,7,8}) do assert(not find(now,90000+i),i) end
assert(find(now,90010).kind=="Ring 2" and find(now,90013).note:match("Bank"))
local to=ns.UpgradeRows(c,2)
local soon=ns.UpgradeRows(c,3)
local holy={class="PRIEST",bookProfile="Holy|Pre-raid",zone="Gnomeregan",level=30,faction="Horde",gear={}}
local localDrops=ns.UpgradeRows(holy,2)
assert(localDrops[1].note:match("^Gnomeregan"))
assert(find(localDrops,9457))
-- A saved Holy plan must not bias current Shadow recommendations.
holy.talents={tree=3,points={0,0,21},group=2}
local active,header=ns.UpgradeRows(holy,4)
assert(find(active,19309) and header:match("Shadow") and holy.bookProfile=="Holy|Pre-raid")
assert(ns.Gear.talentLabel(holy,true):match("0/0/21"))
assert(ns.Gear.talentLabel(holy,false):match("Saved"))
holy.talents={tree=2,points={0,21,0},group=1}
local _,changed=ns.UpgradeRows(holy,2)
assert(changed:match("Holy"))
holy.gear={item(16,"2HWEAPON",2,10,"INTELLECT",15)}
local paired=false
for _,r in ipairs(ns.UpgradeRows(holy,3)) do
    if r.kind=="Off hand" then
        assert(r.extra:find("two%-handed") and not r.extra:find("Empty slot"))
        paired=true
    end
end
assert(paired)
local wand=assert(find(to,273043))
assert(wand.note:find("Arcanic Enigma") and wand.value:find("31.18"))
assert(find(soon,7713) and not find(to,7713) and not find(soon,273043))
wand.action("LeftButton");assert(c.goals[1].id==273043)
ns.Navigate=function(t,m,d) assert(t==16 and m==3 and d.name=="City of Dalaran");visited=true end
wand.action("RightButton");assert(visited)
c.bags={{id=273043,slot=1,count=1,bag=0}}
assert(not find(ns.UpgradeRows(c,2),273043))
c.bookProfile="Shadow|Pre-raid"
local endgame=ns.UpgradeRows(c,4)
assert(#endgame==17 and find(endgame,19309))
c.level=60
c.bank={{id=18372,name="Blade of the New Moon",count=1,slot=1,bag=6}}
assert(find(ns.UpgradeRows(c,1),18372).value=="Plan target")
assert(#ns.UpgradeRows(c,3)==0)
C_Item.GetItemInfoInstant=nil;C_Item.GetItemInfo=nil;C_Item.GetItemStats=nil
local seen=0
for class,profiles in pairs(ns.BisData) do
    for _,p in ipairs(profiles) do
        local alt={class=class,level=30,gear={},bookProfile=p.name.."|"..p.phase}
        local list=ns.UpgradeRows(alt,2)
        assert(#list>0,p.name)
        assert(#ns.UpgradeRows(alt,4)>=16)
        local ids={}
        for _,r in ipairs(list) do
            assert(not ids[r.id] and r.kind and r.name)
            ids[r.id]=true
        end
        seen=seen+1
    end
end
assert(seen==72)
print("PASS - 72 upgrade plans, role comparisons, bank, class and level filters, 2H and paired rings, pin and dungeon navigation")
''')

