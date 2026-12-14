"""Lua 5.1 bag review tests using Collector, Gear, Journey and Pack with simulated item data."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={Planner={},Guide={}}
date=os.date
clock=1000000
function GetServerTime() return clock end
function UnitGUID() return "Player-One" end
function UnitName() return "Test" end
function UnitClass() return "Priest","PRIEST" end
function GetRealmName() return "Realm" end
function UnitFactionGroup() return "Horde" end
function CreateFrame()
    frame={RegisterEvent=function() end, SetScript=function(s,k,fn) s[k]=fn end}
    return frame
end
function issecretvalue(v) return v=="secret" end
function ns.Navigate(t,m) nav=t;mode=m end
function ns.FillInput(s) input=s end
function merchant() error("unexpected interaction") end
UseContainerItem=merchant;SellCursorItem=merchant;DeleteCursorItem=merchant
items={}
C_Container={
    GetContainerNumSlots=function(bag) return bag==0 and 16 or 0 end,
    GetContainerItemInfo=function(bag,slot) return items[slot] end,
    GetContainerItemQuestInfo=function(bag,slot)
        local v=items[slot]
        return {isQuestItem=v.quest or false,questID=v.questID,isActive=false}
    end,
    PickupContainerItem=merchant,UseContainerItem=merchant
}
local function id(x)
    if type(x)=="number" then return x end
    return tonumber(x:match("item:(%d+)"))
end
C_Item={
    GetItemInfoInstant=function(k)
        return k,"","","",0,k==7 and 7 or 15,0
    end,
    GetItemInfo=function(x)
        local k=id(x)
        if k==12 then return end
        if k==17 then error("unavailable") end
        return "Item "..k,"item:"..k,k==7 and 1 or 0,1,1,"","",k==19 and "secret" or 20,"",1,
            k==14 and "secret" or k==15 and 0 or 25,k==7 and 7 or 15,k==16 and 2 or 0,0,0,nil,k==18
    end
}
function make(n,count)
    return {itemID=n,quality=n==7 and 1 or 0,hyperlink="|Hitem:"..n..":0:0|h[Item "..n.."]|h",
        stackCount=count or 1,hasNoValue=false,isLocked=false,isBound=false,hasLoot=false,isReadable=false}
end
items={make(11,3),make(12),make(13),make(14),make(15),make(16),make(17),make(18),make(19),make(20),
    make(7,5),make(7,6),make(7,9),make(21),make(22)}
items[3].quest=true;items[10].isLocked="secret";items[14].hasLoot=true;items[15].questID="secret"
""")
for name in ("Gear", "Journey", "Pack", "Collector", "BagReview"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
frame:OnEvent("ADDON_LOADED","ForeverAccountBook")
frame:OnEvent("PLAYER_LOGIN")
local c=ns.Journey.player()
local B=ns.BagReview
assert(c.bags and #c.bags==15 and c.bags[1].vendorClear and c.bags[3].bagHold=="Quest item")
assert(not c.bags[10].stackClear and not c.bags[15].vendorClear)
local function find(rows,id)
    for _,v in ipairs(rows) do if v.id==id then return v end end
end
local s=B.summary(c)
assert(s.free==1 and s.total==16 and s.combine==2 and s.possible==3 and not s.stale)
assert(s.review==1 and s.value==75 and s.uncertain==6,s.uncertain)
for m=1,4 do
    local rows,hint,empty=B.rows(c,m)
    assert(#rows>0 and #hint<=85)
    for _,r in ipairs(rows) do assert(r.action and r.name and r.kind and r.value and r.note) end
end
local review=B.rows(c,3)
assert(review[1].id==11 and review[1].amount==75)
assert(find(review,12).kind=="Unknown")
for _,k in ipairs({7,13,15,16,18,21}) do assert(find(B.rows(c,4),k),k) end
review[1].action()
assert(nav==69 and input=="11" and ns.Pack.view(c).area==1)
review[1].action("RightButton")
assert(B.kept(c,11) and not B.summary(c).value)
local merge=B.rows(c,2)[1]
assert(merge.id==7 and merge.saving==2 and #merge.moves==2)
merge.action("RightButton")
assert(B.kept(c,7) and B.summary(c).combine==0)
find(B.rows(c,4),7).action()
assert(not B.kept(c,7) and B.summary(c).combine==2)
local other={name="Alt",realm=c.realm,faction=c.faction,bags={},bagAt=clock}
ForeverAccountBookDB.characters.Alt=other
assert(not B.kept(other,11))
find(B.rows(c,4),11).action()
other.goals={{kind="item",id=11}}
assert(not B.summary(c).value)
other.realm="Other";assert(B.summary(c).value==75)
c.bags[1].isBound=true;assert(not B.summary(c).value);c.bags[1].isBound=false
c.bank={{id=11,count=77}};assert(B.summary(c).value==75)
local backed=c.bags
c.bags={backed[1]}
for _,p in ipairs({
    {"goals",{{kind="item",id=11}}},
    {"packingLists",{[4]={{id=11}}}},
    {"bookFav",{[11]={}}},
    {"labDraft",{items={[1]=false,[2]={id=11}}}},
    {"bookSets",{{items={[1]={id=11}}}}},
    {"trade",{book={a={rows={{mats={{id=11}}}}}}}},
    {"gear",{{slot=1,id=11}}}
}) do
    c[p[1]]=p[2];assert(not B.summary(c).value,p[1]);c[p[1]]=nil
end
for _,k in ipairs({7146,277507,277154,226404}) do
    c.bags={{id=k,count=3,bag=0,slot=1,quality=0,itemClass=15,vendorClear=true,isBound=false}}
    assert(B.summary(c).keep==1 and not B.summary(c).value)
end
c.bags={backed[1]}
for _,k in ipairs({2,4,7,12,13}) do
    backed[1].itemClass=k;assert(B.summary(c).keep==1 and not B.summary(c).value)
end
backed[1].itemClass=15
B.toggle(c,11);c.bags={};assert(find(B.rows(c,4),11).manual);B.toggle(c,11)
c.bags={backed[11],backed[12],backed[13]}
for _,pair in ipairs({{"link","item:7:4:0"},{"isBound",true},{"isBound",nil},{"bag",-1},{"stackClear",nil},{"count",25},{"link",nil}}) do
    local old=c.bags[3][pair[1]];c.bags[3][pair[1]]=pair[2]
    assert(B.summary(c).combine==1,pair[1])
    c.bags[3][pair[1]]=old
end
c.goals={{kind="item",id=7}};assert(B.summary(c).combine==0);c.goals=nil
c.bagAt=clock-604800;assert(B.summary(c).combine==0 and B.summary(c).stale)
c.bagAt=clock
for a=1,20,3 do for b=1,20,3 do for d=1,20,3 do
    c.bags[1].count=a;c.bags[2].count=b;c.bags[3].count=d
    local n=3-math.ceil((a+b+d)/20)
    assert(B.summary(c).combine==n)
    local actual={[11]=a,[12]=b,[13]=d}
    for _,r in ipairs(B.rows(c,2)) do
        for _,step in ipairs(r.moves) do
            local i,j,q=step:match("0/(%d+).-0/(%d+).-×(%d+)")
            i,j,q=tonumber(i),tonumber(j),tonumber(q)
            actual[i]=actual[i]-q;actual[j]=actual[j]+q
            assert(i~=j and actual[i]>=0 and actual[j]<=20)
        end
    end
    local emptied=0
    for _,v in pairs(actual) do if v==0 then emptied=emptied+1 end end
    assert(emptied==n)
end end end
local t={}
assert(not B.summary(t).scanned and not B.summary(t).free and not B.kept(t,1))
assert(not B.toggle(t,0) and not B.toggle(t,0.1) and not B.toggle(t,"secret"))
for i=1,200 do assert(B.toggle(t,i)) end
assert(not B.toggle(t,201))
C_Container.GetContainerItemQuestInfo=nil
local row={quality=0,bag=0,slot=1}
B.observe(row,make(11));assert(not row.vendorClear)
C_Item.GetItemInfo=nil
assert(B.summary(c).combine==0)
assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
print("PASS - Bag review, 343 merge simulations, price and quest gates, stack variants, protections and isolation")
""")
