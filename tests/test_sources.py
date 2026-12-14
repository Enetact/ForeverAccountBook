"""Passive Forever source collectors and mixed live/catalog behavior under Lua 5.1."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
c={level=60,faction="Horde",active={{id=12,title="Active"}},completed={13}}
ns={key="test",Trap=function(_,f,...) return f(...) end}
ForeverAccountBookDB={characters={test=c}}
now=1200000
function GetServerTime() return now end
function CreateFrame()
    return {RegisterEvent=function() end,SetScript=function(_,_,fn) send=function(...) fn(nil,...) end end}
end
local types={[1]="HEAD",[2]="FINGER",[3]="WAIST",[4]="HOLDABLE",[5]="WEAPON",[6]="NECK",[7]="ROBE"}
local function id(v) return type(v)=="string" and tonumber(v:match("item:(%d+)")) or v end
C_Item={
 GetItemInfoInstant=function(item)
    local i=id(item)
    if i==99 then return i,nil,nil,"" end
    if not types[i] then return nil end
    return i,"","", "INVTYPE_"..types[i],1,i==5 and 2 or 4,1
 end,
 GetItemInfo=function(item)
    local i=id(item)
    if types[i] then return "Item "..i,"item:"..i,3,47,30 end
 end
}
secret={}
function issecretvalue(v) return v==secret end
key={itemID=1,itemLevel=52}
browse={{itemKey=key,minPrice=55,totalQuantity=2,containsOwnerItem=false},
    {itemKey={itemID=6},minPrice=65,totalQuantity=2,containsOwnerItem=true},
    {itemKey={itemID=7},minPrice=secret,totalQuantity=4,containsOwnerItem=false},
    {itemKey={itemID=2},minPrice=4,totalQuantity=4},
    {itemKey={itemID=99},minPrice=5,totalQuantity=4,containsOwnerItem=false}}
list={{itemLink="item:1",quantity=1,buyoutAmount=100,containsOwnerItem=false,containsAccountItem=false},
    {itemLink="item:1",quantity=1,buyoutAmount=50,containsOwnerItem=false,containsAccountItem=false,timeLeftSeconds=90},
    {itemLink="item:1",quantity=1,buyoutAmount=1,containsOwnerItem=false,containsAccountItem=true}}
C_AuctionHouse={
 GetBrowseResults=function() return browse end,
 GetNumItemSearchResults=function(k) assert(k==key) return #list end,
 GetItemSearchResultInfo=function(k,i) return list[i] end
}
function GetMerchantNumItems() return 2 end
function GetMerchantItemLink(i) return "item:"..(i+1) end
C_MerchantFrame={GetItemInfo=function(i) return {price=420,numAvailable=i==1 and -1 or 0,hasExtendedCost=true} end}
function UnitName(unit) return "Smith" end
function GetRealZoneText() return "Town" end
function GetNumQuestLogRewards(i) assert(i==12) return 1 end
function GetNumQuestLogChoices(i) assert(i==12) return 1 end
function GetQuestLogItemLink(k,i,q) assert(i==1 and q==12) return k=="reward" and "item:3" or "item:4" end
function GetQuestID() return 22 end
function GetTitleText() return "Preview" end
function GetNumQuestChoices() return 1 end
function GetQuestItemInfo(k,i) return "Enchanted",nil,1,3,true,5 end
""")
lua.execute((src / "Sources.lua").read_text(encoding="utf-8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
local function rows(slot) return ns.SourceItems(c,60,slot) end
send("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
assert(#rows()==0)
send("AUCTION_HOUSE_SHOW")
send("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
assert(#rows()==1 and rows()[1].price==55 and rows()[1].level==30)
send("ITEM_SEARCH_RESULTS_UPDATED",key)
assert(#rows()==1 and rows()[1].price==50 and rows()[1].invType=="INVTYPE_HEAD")
send("AUCTION_HOUSE_CLOSED")
send("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
assert(rows()[1].price==50)
now=now+91
assert(#rows()==0)
send("MERCHANT_SHOW")
assert(#rows()==1 and #rows(12)==1 and rows(11)[1].price==420)
assert(rows(11)[1].extra:find("token") and rows(11)[1].where:find("Smith"))
send("QUEST_LOG_UPDATE")
assert(#rows()==3 and rows(6)[1].questID==12 and rows(17)[1].extra:find("choose"))
send("QUEST_COMPLETE")
assert(#rows()==4 and #rows(17)==2 and #rows(16)==1)
assert(#ns.SourceItems({level=60},60)==0)
send("QUEST_FINISHED")
assert(#rows()==3)
send("QUEST_TURNED_IN",12)
assert(#rows()==1)
now=now+604801
assert(#rows()==0)
c.trade={book={Tailoring={at=now,rows={{name="Dress",output=7},{name="Thread",output=99}}}}}
ns.Rewards={{name="Friends",side="Neutral",items={{id=6,name="Pendant",rank=6}}},
    {name="Other",side="Alliance",items={{id=2,name="Ring",rank=5}}}}
ns.LootData={{name="Raid",min=60,raid=true,bosses={{name="Boss",items={
    {id=8,name="Axe",level=60,slot="Axe Two-Hand"},{id=9,name="Quest",slot="Quest Item"}}}}}}
local data={{id=10,name="Ring",slot=11,level=40,source="World"},{id=11,slot=1,level=1,source="Quest",questID=13}}
ns.CatalogItems=function() return data end
assert(#rows()==4 and #rows(5)==1 and rows(5)[1].source=="Craft")
assert(#rows(16)==1 and rows(16)[1].subClassID==1 and rows(16)[1].twoHand)
assert(rows(2)[1].source=="Reputation" and #rows(12)==1)
assert(#ns.SourceItems(c,29)==0 and #ns.SourceItems(c,40)==3)
assert(rows(12)[1]==data[1] and data[1].name=="Ring")
assert(#ns.SourceItems(c,60,nil,"Craft")==1 and #ns.SourceItems(c,60,nil,"Raid")==1)
assert(#ns.SourceItems(c,60,nil,"Quest")==0 and #ns.SourceItems(c,60,nil,nil,41)==1)
rows(5)[1].name="Changed"
assert(rows(5)[1].name=="Item 7")
local s,info=ns.SourceStatus(c)
assert(#s>=6 and #info<=75 and s[2].value=="1" and s[3].value=="0")
""")
print("Sources passed under Lua 5.1")
