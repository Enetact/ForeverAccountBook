"""Integration of full-set simulation, GearCompare and upgrade scoring under Lua 5.1."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="player"};live={};date=os.date
function time() return 50000 end
function ns.CurrentLanguage() return "enUS" end
function ns.Navigate(t,m) target={tab=t,mode=m} end
function ns.Changed() changed=true end
function CreateFrame() return {SetScript=function() end,RegisterEvent=function() end} end
C_Item={
    GetItemInfoInstant=function(id)
        local x=live[id]
        if x then return id,"","",x.loc,0,x.cl,x.sub end
    end,
    GetItemInfo=function(id)
        local x=live[id]
        if x then return "Item "..id,"item:"..id,3,50,x.level end
    end,
    GetItemStats=function(link)
        return (live[tonumber(link:match("item:(%d+)"))] or {}).stats
    end,
    GetItemUniquenessByID=function(id)
        local x=live[id]
        if x then return x.unique,nil,x.limit,x.group end
    end,
    IsEquippableItem=function(id) return id~=990099 end
}
""")
for name in ("LootData","BisData","Access","Goals","Gear","Catalog","Sources","Upgrades","Planner","Journey",
             "Insights","QuestData","Navigation","Guide","GuidePages","GearCompare","Loadouts"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf-8-sig"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local L,G,B=ns.Loadouts,ns.Gear,ns.GearCompare
local c={name="Hero",class="PRIEST",bookProfile="Shadow|Pre-raid",level=30,faction="Horde",gear={},bags={},bank={},
         bookWeights={int=1}}
local alt={name="Other",class="ROGUE",level=30,gear={},bags={},bank={}}
ForeverAccountBookDB={characters={player=c,other=alt},ui={}}
local function item(id,slot,loc,cl,sub,n,level)
    id=990000+id
    live[id]={loc="INVTYPE_"..loc,cl=cl,sub=sub,level=level or 20,
        stats=n and {ITEM_MOD_INTELLECT_SHORT=n} or nil}
    return {id=id,slot=slot,link="item:"..id,name="Test "..id,count=1}
end
local function rows(m)
    local list,info,empty=L.rows(c,m)
    assert(type(info)=="string" and type(empty)=="string")
    for _,r in ipairs(list) do assert(r.name and r.note and r.kind and r.value) end
    return list
end
local function find(list,id)
    for _,r in ipairs(list) do if r.id==id or r.name==id then return r end end
end
local function status(slot) return L.summary(c).bySlot[slot] end
local function assertGain(n) local a=L.summary(c);assert(a.gain==n,tostring(a.gain).." vs "..n) end
local head=item(1,1,"HEAD",4,1,12)
local main=item(16,16,"WEAPON",2,4,10)
local off=item(17,17,"HOLDABLE",4,0,6)
local ring=item(11,11,"FINGER",4,0,7);live[ring.id].unique=true
local other=item(12,12,"FINGER",4,0,5)
local helm=item(2,1,"HEAD",4,1,20)
local future=item(3,1,"HEAD",4,1,35,50)
local staff=item(4,16,"2HWEAPON",2,10,21)
local armor=item(5,1,"HEAD",4,4,90)
local blade=item(6,16,"WEAPON",2,7,90)
local blank=item(7,1,"HEAD",4,1)
local newRing=item(8,11,"FINGER",4,0,11)
local bad=item(99,1,"HEAD",4,1,100);bad.source="Owned"
c.gear={head,main,off,ring,other};c.bags={helm,future,staff,armor,blade,blank,newRing}
assertGain(0);assert(#rows(1)==17 and not c.labDraft)
for i,r in ipairs(rows(1)) do assert(r.slot==G.slots[i] and r.action and not r.changed) end
rows(1)[1].action();assert(target.tab==92 and target.mode==2)
assert(find(rows(2),helm.id) and not find(rows(2),future.id))
L.future(c);local pick=rows(2);assert(find(pick,future.id))
local h=find(pick,helm.id)
B.pick(c,h.raw,1)
assert(find(rows(2),helm.id).kind=="Left pick")
h.action();assert(target.tab==92 and target.mode==1 and changed)
assertGain(8)
assert(L.summary(c).changed==1 and status(1).proposed.id==helm.id and not status(1).proposed.action)
assert(not L.add(c,armor) and not L.add(c,blade) and not L.add(c,helm,2) and not L.add(c,bad))
assert(not L.add(c,{id=99999999,slot=1}))
assertGain(8)
assert(L.add(c,staff));assertGain(13)
assert(status(17).locked and not status(17).proposed and status(17).gain==-6)
assert(not L.add(c,off,17));assertGain(13)
L.revert(c,16);assertGain(8);assert(status(17).proposed==off)
assert(not L.add(c,ring,12))
assert(L.add(c,newRing,12));assertGain(14)
assert(L.add(c,newRing,11));assertGain(18)
assert(L.summary(c).owned==4 and L.summary(c).total==5)
live[newRing.id].group=42;live[newRing.id].limit=1
assert(L.summary(c).blocked==2 and not L.summary(c).gain and not L.save(c))
L.revert(c,11);assertGain(14)
live[ring.id].group=42;live[ring.id].limit=1
assert(status(12).status=="Blocked")
L.revert(c,12);assert(not L.add(c,newRing,12));assertGain(8)
local stat=find(rows(3),"Intellect")
assert(stat and stat.delta==8 and stat.left==40 and stat.right==48)
c.bookWeights.int=2;assertGain(16)
c.bookWeights.int=0;assertGain(0)
c.bookWeights.int=1
assert(L.add(c,blank) and L.summary(c).unresolved==1 and not L.summary(c).gain)
assert(status(1).status=="Unscored")
L.undo(c);assertGain(8)
assert(L.add(c,future));assert(L.summary(c).future and status(1).status=="Future");assertGain(23)
L.future(c);assert(status(1).status=="Blocked" and not L.summary(c).gain)
L.future(c);assertGain(23)
L.clear(c,16);assertGain(13)
L.revert(c,16);assertGain(23)
assert(L.save(c,"Test set") and not c.bookSet and c.bookProfile=="Shadow|Pre-raid")
assert(not L.save(c,"Test set") and L.save(c) and c.bookSets["Lab 1"])
L.reset(c);assertGain(0)
find(rows(4),"Test set").action();assertGain(23)
assert(c.bookSets["Test set"].items[1]~=status(1).proposed)
L.seed(c,{name="Hands",items={[16]=staff}},true)
assertGain(28)
L.seed(c,{name="Hands",items={[16]=staff}})
assertGain(-19)
L.reset(c);assertGain(0)
assert(not alt.labDraft and L.summary(alt).changed==0)
assert(not L.add(alt,blade,17))
assert(L.add(alt,blade,16));assert(L.add(alt,blade,17));assert(status(17).proposed==off)
assert(L.summary({class="MAGE",level=30}).gain==nil)
assert(#L.rows(nil,1)==0)
for cls,profiles in pairs(ns.BisData) do
    local test={class=cls,level=30,gear={},bags={},bank={}}
    for _,p in ipairs(profiles) do
        L.seed(test,p)
        local s=L.summary(test)
        assert(s.total>0 and s.total<=17 and #L.rows(test,1)==17)
        assert(s.changed==s.total)
    end
end
assert(c.gear[1]==head and c.gear[2]==main and c.gear[3]==off and c.bookSet==nil)
""")
print("Loadout lab passed - all class plans, shared gear scoring, eligibility, hands, unique categories and isolation.")
