"""WoW Forever passive trade snapshots and planning, simulated with Lua 5.1."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

source=(Path(__file__).resolve().parent.parent/"ForeverAccountBook"/"Trade.lua").read_text(encoding="utf8")
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="a", Changed=function() updates=(updates or 0)+1 end}
date=os.date
local a={name="A",realm="Normal",money=9000,bags={{id=10,count=2}},bank={{id=10,count=1}}}
local b={name="B",realm="Normal",money=3000,bags={{id=10,count=3}},bank={}}
a.history={days={{date="2026-01-02",opening={money=8000},last={money=9000}}}}
b.history={days={{date="2026-01-02",opening={money=3500},last={money=3000}}}}
ForeverAccountBookDB={characters={a=a,b=b}}
function CreateFrame()
    listener={RegisterEvent=function() end,SetScript=function(self,kind,fn) self.fire=fn end}
    return listener
end
function event(e) listener:fire(e) end
function GetServerTime() return 1767326400 end
function InCombatLockdown() return combat end
function IsShiftKeyDown() return shift end
function issecretvalue(x) return x=="!secret!" end
function rows(mode) return ns.TradeRows(a,mode) end
C_TradeSkillUI={
    GetAllRecipeIDs=function() return {1,2,3} end,
    IsTradeSkillLinked=function() return linked end,
    GetBaseProfessionInfo=function() return {professionName="Tailoring"} end,
    GetRecipeInfo=function(id) return {name="Craft "..id,learned=id<3} end,
    GetRecipeSchematic=function(id)
        if broken then return end
        local slots={{required=true,quantityRequired=id*2,reagents={{itemID=10}}},
                     {required=false,quantityRequired=1,reagents={{itemID=25}}}}
        if id==2 then slots[3]={required=true,quantityRequired=3,reagents={{itemID=11}}} end
        return {reagentSlotSchematics=slots}
    end
}
C_Item={GetItemNameByID=function(id) return id==10 and "Silk" or "Thread" end}
function GetInboxNumItems() return 2,3 end
function GetInboxHeaderInfo(i) return nil,nil,"private sender","private subject",i==2 and 555 or 0,i==1 and 200 or 0,2,i==1 and 1 or nil end
function GetInboxItem(i,j) if j==2 and not loading then return "Silk",10,3,12 end end
C_AuctionHouse={
    HasFullOwnedAuctionResults=function() return not partial end,
    GetNumOwnedAuctions=function() return 1 end,
    GetOwnedAuctionInfo=function(i) return {itemKey={itemID=10},quantity=12,buyoutAmount=10200,status=0,timeLeftSeconds=600} end
}
Enum={BankType={Account=2}}
C_Bank={CanViewBank=function(t) return t==2 and not blocked end,FetchPurchasedBankTabIDs=function() return {15} end}
C_Container={
    GetContainerNumSlots=function() return 2 end,
    GetContainerItemInfo=function(tab,s) if s==1 then return {stackCount=4,itemID=10} end end,
    GetContainerNumFreeSlots=function() return halfloaded and 0 or 1 end
}
function GetCurrentGuildBankTab() return 1 end
function GetGuildInfo() return "Makers" end
function GetGuildBankTabInfo() return "Shared",1,true end
function GetGuildBankItemInfo(tab,i) if i==1 then return 555,99 end end
function GetGuildBankItemLink(tab,i) return "|Hitem:10|h[Silk]|h" end
""")
lua.compile(source)("ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local a=ForeverAccountBookDB.characters.a
local b=ForeverAccountBookDB.characters.b
for _,mode in ipairs({"mail","auctions","storage","recipes","materials","shopping"}) do
    local r,i,e=rows(mode)
    assert(#r==0 and i and e)
end
event("TRADE_SKILL_LIST_UPDATE")
assert(#rows("recipes")==0)
linked=true
event("TRADE_SKILL_SHOW")
assert(#rows("recipes")==0)
linked=false
event("TRADE_SKILL_LIST_UPDATE")
local r=rows("recipes")
assert(#r==2 and r[2].note:find("Thread"))
broken=true
event("TRADE_SKILL_LIST_UPDATE")
assert(#rows("recipes")==2)
r[1].action("LeftButton")
r[2].action("LeftButton")
assert(#rows("materials")==2)
local shopping=rows("shopping")
assert(#shopping==1 and shopping[1].name=="Thread" and shopping[1].value=="Need 3")
assert(rows("materials")[2].value=="Transfer")
shift=true
r[1].action("LeftButton")
assert(rows("shopping")[2].value=="Need 10")
r[1].action("RightButton")
shift=false
assert(#rows("shopping")==1)
r[2].action("RightButton")
assert(#rows("shopping")==0 and #ns.TradeRows(b,"materials")==0)
event("MAIL_SHOW")
assert(#rows("mail")==0)
combat=true
event("MAIL_INBOX_UPDATE")
assert(#rows("mail")==0)
combat=false
event("PLAYER_REGEN_ENABLED")
local messages,foot=rows("mail")
assert(#messages==2 and foot:find("2 / 3"))
assert(messages[1].note:find("COD") and not messages[1].note:find("private"))
assert(messages[2].note:find("5s 55c"))
local saved=a.trade.mail
loading=true
event("MAIL_INBOX_UPDATE")
assert(saved==a.trade.mail)
event("MAIL_CLOSED")
event("AUCTION_HOUSE_SHOW")
partial=true
event("OWNED_AUCTIONS_UPDATED")
assert(#rows("auctions")==0)
partial=false
event("OWNED_AUCTIONS_UPDATED")
assert(rows("auctions")[1].value=="1g 2s 0c")
event("AUCTION_HOUSE_CLOSED")
r[1].action("LeftButton")
r[1].action("LeftButton")
r[1].action("LeftButton")
assert(rows("shopping")[1].value=="Need 2")
event("GUILDBANKFRAME_OPENED")
event("GUILDBANKBAGSLOTS_CHANGED")
assert(#rows("storage")==1 and #rows("shopping")==1)
event("GUILDBANKFRAME_CLOSED")
blocked=true
event("BANKFRAME_OPENED")
assert(#rows("storage")==1)
blocked=false
event("BAG_UPDATE_DELAYED")
assert(#rows("storage")==2 and #rows("shopping")==0)
assert(#ns.TradeRows(b,"storage")==1)
local prev=ForeverAccountBookDB.sharedStock
halfloaded=true
event("PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED")
assert(prev==ForeverAccountBookDB.sharedStock)
event("BANKFRAME_CLOSED")
halfloaded=false
event("BAG_UPDATE_DELAYED")
assert(prev==ForeverAccountBookDB.sharedStock)
local eco=rows("economy")
assert(#eco==2 and eco[1].value=="1g 20s 0c" and eco[2].value=="0g 5s 0c")
event("TRADE_SKILL_CLOSE")
C_TradeSkillUI.GetAllRecipeIDs=nil
function GetTradeSkillLine() return "Cooking" end
function GetNumTradeSkills() return 1 end
function GetTradeSkillInfo(i) return "Pie","easy" end
function GetTradeSkillNumReagents(i) return 1 end
function GetTradeSkillReagentInfo() return "Flour",44,2 end
function GetTradeSkillReagentItemLink() return "|Hitem:101|h[Flour]|h" end
event("TRADE_SKILL_SHOW")
assert(#rows("recipes")==3 and rows("recipes")[1].name=="Pie")
event("PLAYER_LOGOUT")
""")
print("PASS - learned recipes, plans, alt materials, mail privacy, auctions, vaults, account net changes")

