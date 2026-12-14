"""Exercise the passive live collectors and cost model together under Lua 5.1."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
hero={name="Tester",level=60}; other={}
ForeverAccountBookDB={characters={hero=hero,other=other}}
ns={key="hero",Planner={},Trap=function(_,f,...) return true,f(...) end}
function ns.Navigate(t,m) tab=t; mode=m end
local frames={}
function CreateFrame()
    local f={events={}}
    function f:RegisterEvent(e) self.events[e]=true end
    function f:SetScript(_,fn) self.fire=fn end
    frames[#frames+1]=f
    return f
end
function fire(e,k) for _,f in ipairs(frames) do if f.events[e] then f.fire(f,e,k) end end end
clock=1750000000
date=os.date
function GetServerTime() return clock end
secret={}
function issecretvalue(x) return x==secret end
function IsShiftKeyDown() return shift end
C_Item={GetItemNameByID=function(id) return "Sample "..id end}
prices={}
function commodity(id,unit,n)
    prices[id]={{itemID=id,quantity=n or 10,unitPrice=unit,containsOwnerItem=false,containsAccountItem=false,
        owners={"PRIVATE"},auctionID=40404}}
    fire("COMMODITY_SEARCH_RESULTS_UPDATED",id)
end
C_AuctionHouse={
    GetNumCommoditySearchResults=function(id) return #prices[id] end,
    GetCommoditySearchResultInfo=function(id,i) return prices[id][i] end,
    GetNumItemSearchResults=function() return #offers end,
    GetItemSearchResultInfo=function(_,i) return offers[i] end,
}
C_TradeSkillUI={
    GetAllRecipeIDs=function() return {1} end,
    GetRecipeInfo=function(id) return {name="Spool",learned=true} end,
    GetBaseProfessionInfo=function() return {professionName="Tailoring"} end,
    GetRecipeSchematic=function()
        return {outputItemID=30,quantityMin=2,quantityMax=4,reagentSlotSchematics={
            {required=true,quantityRequired=3,reagents={{itemID=10}}},
            {required=true,quantityRequired=1,reagents={{itemID=10}}},
            {required=false,quantityRequired=5,reagents={{itemID=88}}}}}
    end,
}
function rows(t,m) local a,b=ns.MarketRows(hero,t,m) assert(#b<=75,b) return a end
function find(a,name) for _,r in ipairs(a) do if r.name==name then return r end end error(name) end
""")
for f in ("Trade", "Sources", "Market"):
    lua.execute((src / (f+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
commodity(10,50)
assert(not hero.market and not other.market)
fire("TRADE_SKILL_SHOW")
local recipe=hero.trade.book.Tailoring.rows[1]
assert(recipe.madeMin==2 and recipe.madeMax==4)
assert(#rows(54,3)==2 and rows(54,1)[1].value=="Unknown")
fire("AUCTION_HOUSE_SHOW")
commodity(10,50,3)
offers={{quantity=2,buyoutAmount=400,containsOwnerItem=false,containsAccountItem=false},
    {quantity=1,buyoutAmount=1,containsOwnerItem=false,containsAccountItem=true},
    {quantity=1,buyoutAmount=2,containsOwnerItem=true,containsAccountItem=false},
    {quantity=1,buyoutAmount=secret,containsOwnerItem=false,containsAccountItem=false}}
fire("ITEM_SEARCH_RESULTS_UPDATED",{itemID=30})
assert(hero.market.items[30].samples[1].price==200)
assert(#rows(54,3)==1 and rows(54,3)[1].kind=="Low supply")
assert(rows(54,1)[1].value=="Unknown")
commodity(10,50,4)
assert(#hero.market.items[10].samples==1)
assert(rows(54,1)[1].value=="1s 80c")
rows(54,1)[1].action()
assert(tab==54 and mode==2)
local costs=rows(54,2)
assert(find(costs,"Break-even per unit").value=="1s 06c")
find(costs,"Shopping plan").action("LeftButton")
assert(hero.trade.plan.s1==1)
shift=true;find(costs,"Shopping plan").action("LeftButton")
assert(hero.trade.plan.s1==6)
shift=false;find(costs,"Shopping plan").action("RightButton")
assert(hero.trade.plan.s1==5)
find(costs,"Shopping list").action()
assert(tab==21 and mode==3)
rows(54,4)[1].action()
assert(hero.market.fee==10 and rows(54,1)[1].value=="1s 60c")
recipe.madeMin=nil;assert(rows(54,1)[1].value=="Unknown")
recipe.madeMin=2;recipe.partial=true;assert(rows(54,1)[1].value=="Unknown")
recipe.partial=nil
fire("ITEM_SEARCH_RESULTS_UPDATED",{itemID=31,itemSuffix=-2})
assert(not hero.market.items[31])
commodity(12,secret)
assert(not hero.market.items[12])
clock=clock+360
commodity(10,125,10)
assert(#rows(53,3)==1 and rows(53,3)[1].value=="+150.0%")
assert(rows(54,1)[1].value=="-1s 40c")
rows(53,3)[1].action("RightButton")
assert(#rows(53,2)==1 and not other.market)
rows(53,2)[1].action("LeftButton")
assert(tab==53 and mode==4 and #rows(53,4)==4)
prices[10]={};fire("COMMODITY_SEARCH_RESULTS_UPDATED",10)
assert(rows(53,2)[1].kind:find("Unavailable") and rows(54,1)[1].value=="Unknown")
commodity(10,100)
fire("AUCTION_HOUSE_CLOSED")
commodity(10,1)
assert(hero.market.items[10].samples[2].price==100)
clock=clock+1801
assert(rows(53,2)[1].kind:find("Stale") and rows(54,1)[1].value=="Unknown")
fire("AUCTION_HOUSE_SHOW")
for j=1,30 do clock=clock+360;commodity(10,j) end
assert(#hero.market.items[10].samples==24)
for j=101,301 do commodity(j,1) end
assert(#rows(53,1)==180 and #rows(53,2)==1)
for j=101,150 do ns.MarketWatch(hero,j) end
assert(#rows(53,2)==40)
local function inspect(t)
    for k,v in pairs(t) do
        assert(k~="auctionID" and k~="owners" and v~="PRIVATE" and v~=secret)
        if type(v)=="table" then inspect(v) end
    end
end
inspect(hero.market)
clock=clock+30*86400
assert(#rows(53,1)==0 and #rows(53,2)==40)
commodity(10,25)
find(rows(54,4),"Clear price history").action("RightButton")
assert(#rows(53,1)==0 and #rows(53,2)==40 and hero.trade.plan.s1==5)
-- Older clients can supply yield through the classic recipe window.
fire("TRADE_SKILL_CLOSE")
C_TradeSkillUI.GetAllRecipeIDs=nil
function GetTradeSkillLine() return "Cooking" end
function GetNumTradeSkills() return 1 end
function GetTradeSkillInfo() return "Stew","easy" end
function GetTradeSkillNumMade() return 3,5 end
function GetTradeSkillNumReagents() return 1 end
function GetTradeSkillReagentInfo() return "Spice",12,2 end
function GetTradeSkillReagentItemLink() return "|Hitem:201|h[Spice]|h" end
function GetTradeSkillItemLink() return "|Hitem:202|h[Stew]|h" end
fire("TRADE_SKILL_SHOW")
commodity(201,10)
commodity(202,100)
assert(find(rows(54,1),"Stew").value=="2s 50c")
prices[201][1].timeLeftSeconds=10
fire("COMMODITY_SEARCH_RESULTS_ADDED",201)
clock=clock+10
assert(find(rows(54,1),"Stew").value=="Unknown")
ns.key="other"
commodity(201,55)
assert(other.market.items[201].samples[1].price==55 and not other.market.watch[201])
assert(hero.market.items[201].samples[1].price==10)
""")
print("PASS - passive auction history, watchlist, coverage, margins and shopping")
