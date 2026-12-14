"""Exercise worn and simulated enchants through the shared Lua 5.1 catalog."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src=Path(__file__).resolve().parents[1]/"ForeverAccountBook"
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="self"};now=700000;date=os.date
function time() return now end
function ns.CurrentLanguage() return "enUS" end
function ns.Navigate(t,m) target={t,m} end
function ns.ItemMenu(c,v) menu={c,v} end
function CreateFrame() return {SetScript=function()end, RegisterEvent=function()end} end
""")
for name in ("LootData","BisData","Access","Goals","Gear","Catalog","Enchants","Upgrades","Planner",
             "Journey","Insights","QuestData","Navigation","Guide","GuidePages","Market","Fieldwork",
             "Pack","Training","Loadouts","Enhancements"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local E,G=ns.Enhancements,ns.Gear
local c={name="Test",class="PRIEST",level=30,bookProfile="Shadow|Pre-raid",gear={},bags={},bagAt=now,bank={}}
local alt={name="Alt",class="MAGE",level=30}
ForeverAccountBookDB={characters={self=c,alt=alt},ui={}}
local function piece(slot,effect,loc)
    local id=990000+slot
    local link=effect and "item:"..id..":"..effect..":0:0"
    return {id=id,slot=slot,invType=loc or "INVTYPE_ROBE",link=link,ilvl=40,name="Item "..id}
end
local function check(list)
    for _,r in ipairs(list) do
        assert(r.name and r.note and r.kind and r.value and r.action)
    end
    return list
end
local function selectEffect(n,eid)
    E.pick(c,n)
    assert(target[1]==103 and target[2]==2)
    for _,r in ipairs(check(E.rows(c,2))) do if r.enchantID==eid then return r end end
end
assert(#E.rows(nil,1)==0)
assert(E.summary(alt).possible==0 and E.summary(alt).rows[1].status=="Unscanned")
c.gear={piece(5,0),piece(9,nil,"INVTYPE_WRIST"),piece(10,8485,"INVTYPE_HAND"),piece(8,9911,"INVTYPE_FEET"),piece(13,0)}
local a=E.summary(c)
assert(#a.rows==17 and a.possible==4 and a.slot==5)
assert(a.applied==1 and a.missing==1 and a.different==1 and a.unknown==1)
assert(a.bySlot[5].status=="Missing" and a.bySlot[13].status=="No match")
assert(a.bySlot[9].status=="Check link" and a.bySlot[10].status=="Applied")
assert(a.bySlot[8].status=="Compare" and not a.bySlot[8].planned)
assert(a.shopping==1 and a.services==1 and not a.cost and a.list[1].spellID==13663)
local earlier=assert(selectEffect(5,24))
earlier.action("LeftButton")
assert(E.summary(c).list[1].spellID==7443)
local kit=assert(selectEffect(5,8485))
kit.action("RightButton");assert(menu[1]==c and menu[2].id==252452)
kit.action("LeftButton")
assert(E.summary(c).list[1].id==252452 and not alt.enhanceGear)
selectEffect(8,8485).action("LeftButton")
a=E.summary(c)
assert(a.shopping==1 and a.services==0 and a.list[1].qty==2 and a.list[1].need==2 and not a.cost)
assert(a.bySlot[8].planned)
local sample={price=250,count=1,at=now,expires=now+10}
c.market={items={[252452]={samples={sample}}}}
c.bank={{id=252452,count=4}}
assert(E.summary(c).list[1].value=="Low supply")
sample.count=2
assert(E.summary(c).cost==500)
assert(E.summary(c).affordable==nil)
function GetMoney() return 499 end
assert(E.summary(c).affordable==false)
function GetMoney() return 500 end
assert(E.summary(c).affordable==true)
ns.key="alt";assert(E.summary(c).affordable==nil);ns.key="self"
function InCombatLockdown() return true end
assert(E.summary(c).affordable==nil)
InCombatLockdown=nil
c.bags={{id=252452,count=2}}
assert(E.summary(c).cost==0)
c.packingLists={{{id=252452,qty=1}}}
assert(E.summary(c).cost==250)
c.trade={book={Test={rows={{name="Recipe",key="a",mats={{id=252452,count=1}}}}}},plan={a=1}}
assert(E.summary(c).cost==500)
c.trade.plan.unknown=1
assert(not E.summary(c).cost)
c.trade.plan.unknown=nil
c.bagAt=now-604800;assert(not E.summary(c).cost)
c.bagAt=now
now=sample.expires;assert(not E.summary(c).cost)
sample.expires=now+15
local line=check(E.rows(c,3))[1]
line.action("LeftButton");assert(target[1]==53 and target[2]==4)
line.action("RightButton");assert(menu[2].id==252452)
local boots=E.summary(c).bySlot[8]
boots.action("RightButton");assert(E.summary(c).skipped==1 and E.summary(c).cost==250)
E.summary(c).bySlot[8].action("RightButton");assert(E.summary(c).cost==500)
-- The plan follows this particular item and active profile only.
c.gear[4].link="item:990008:8485:0:0"
assert(E.summary(c).bySlot[8].status=="Applied" and E.summary(c).cost==250)
c.level=20
assert(not selectEffect(5,8485))
c.level=30;c.bookProfile="Holy|Pre-raid"
assert(not E.summary(c).bySlot[5].explicit)
c.bookProfile="Shadow|Pre-raid"
assert(E.summary(c).bySlot[5].explicit)
c.gear[1].ilvl=13
assert(not selectEffect(5,8485) and selectEffect(5,8482))
c.gear[1].ilvl=40
-- A hypothetical chest uses the draft's equipment slot, not an item's physical bag slot.
local virtual={id=999940,slot=2,invType="INVTYPE_ROBE",classID=4,subClassID=1,level=28,link="item:999940:0:0"}
c.labDraft={slot=5,items={[5]=virtual}}
E.toggle(c)
a=E.summary(c)
assert(target[1]==103 and target[2]==1 and a.draft)
assert(a.bySlot[5].item.id==virtual.id and a.bySlot[5].worn.id==990005)
assert(virtual.slot==2 and a.bySlot[5].status=="Missing")
a.bySlot[5].action("RightButton");assert(E.summary(c).bySlot[5].status=="Skipped")
virtual.level=42;c.labDraft.future=true
assert(E.summary(c).bySlot[5].status=="Future" and not E.summary(c).bySlot[5].planned)
c.labDraft.future=false;assert(E.summary(c).bySlot[5].status=="Blocked")
E.toggle(c);assert(E.summary(c).bySlot[5].status=="Missing" and c.gear[1].id==990005)
-- An applied earlier tier is valid and kept until the player explicitly chooses another effect.
c.gear[1].link="item:990005:24:0:0"
assert(E.summary(c).bySlot[5].status=="Applied")
selectEffect(5,857).action("LeftButton")
assert(E.summary(c).bySlot[5].status=="Compare" and E.summary(c).bySlot[5].planned)
for _,rows in ipairs({E.rows(c,1),E.rows(c,2),E.rows(c,3),(E.rows(c,4))}) do check(rows) end
local tested=0
for cls,plans in pairs(ns.BisData) do
    for _,p in ipairs(plans) do
        local a={class=cls,level=60,bookProfile=p.name.."|"..p.phase,gear={}}
        for _,slot in ipairs(G.slots) do a.gear[#a.gear+1]=piece(slot,0) end
        local s=E.summary(a)
        assert(s.possible==s.missing and s.missing>=6 and not s.cost)
        for _,r in ipairs(s.rows) do
            local seen={}
            for _,offer in ipairs(r.offers) do
                assert(offer.slot==r.slot and not seen[offer.enchantID]);seen[offer.enchantID]=true
            end
        end
        tested=tested+1
    end
end
assert(tested==72)
print("PASS - enhancement choices, prior tiers, 72 profiles, slot protections, drafts and shopping reservations")
""")
