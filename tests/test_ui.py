"""Exercise every page via the live add-on code against a small WoW frame double."""
from pathlib import Path
from lupa.lua51 import LuaRuntime
import json
import os
root = Path(__file__).resolve().parent.parent
src = root / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={}; SlashCmdList={}; UISpecialFrames={}; C_Item={}
STANDARD_TEXT_FONT="mock"; GameFontHighlight="mock"; time=os.time; date=os.date
objects={}
local m={}
local function frame(kind,name,parent)
    local o=setmetatable({kind=kind,name=name,parent=parent,events={},handlers={},shown=true,
        x=0,y=0,w=1,h=1,size=12,scale=1,txt="",align="LEFT"},{__index=m})
    if name then _G[name]=o end
    table.insert(objects,o)
    return o
end
CreateFrame=frame
function m:CreateTexture(_,layer) local o=frame("Texture",nil,self);o.layer=layer;return o end
function m:CreateFontString() return frame("Font",nil,self) end
function m:RegisterEvent(k) self.events[k]=true end
function m:SetScript(k,f) self.handlers[k]=f end
function m:run(k,...) if self.handlers[k] then return self.handlers[k](self,...) end end
function m:SetSize(w,h) self.w=w;self.h=h end
function m:SetWidth(w) self.w=w end
function m:SetHeight(h) self.h=h end
function m:GetWidth() return self.w end
function m:GetHeight() return self.h end
function m:SetPoint(p,rel,r,x,y) self.x=x;self.y=-y end
function m:SetScale(s) self.scale=s end
function m:GetScale() return self.scale end
function m:GetEffectiveScale() return self.scale end
function m:GetCenter() return self.w/2,self.h/2 end
function m:SetUnit(unit) self.unit=unit end
function m:SetFacing(angle) self.angle=angle end
function m:GetFrameLevel() return 2 end
function m:SetColorTexture(r,g,b,a) self.color={r,g,b,a or 1} end
m.SetTextColor=m.SetColorTexture
function m:SetText(t) self.txt=tostring(t or ""); self:run("OnTextChanged") end
function m:GetText() return self.txt end
function m:SetFont(_,size) self.size=size end
function m:SetTexture(t) self.texture=t end
function m:SetJustifyH(a) self.align=a end
function m:Show() self.shown=true end
function m:Hide() if self.shown then self.shown=false;self:run("OnHide") end end
function m:IsShown() return self.shown end
function m:SetShown(v) self.shown=v end
function m:visible() return self.shown and (not self.parent or self.parent:visible()) end
for _,k in ipairs({"SetWordWrap","SetJustifyV","SetAllPoints","SetTexCoord","ClearAllPoints",
    "SetClampedToScreen","SetMovable","EnableMouse","EnableMouseWheel","SetFrameStrata","SetFrameLevel",
    "RegisterForDrag","RegisterForClicks","SetFontObject","SetMaxLetters","SetAutoFocus","ClearFocus",
    "SetFocus","SetOwner","SetHyperlink","AddLine","StartMoving","StopMovingOrSizing"}) do m[k]=function() end end
UIParent=frame("Frame");UIParent:SetSize(1450,845)
Minimap=frame("Frame");Minimap:SetSize(140,140)
GameTooltip=frame("Tooltip")
function emit(event,...)
    for _,f in ipairs(objects) do if f.events[event] then f:run("OnEvent",event,...) end end
end
function UnitGUID() return alt and "a" or "b" end
function UnitClass() return "Druid","DRUID" end
function UnitRace() return "Tauren" end
function UnitFactionGroup() return "Horde" end
function UnitNameUnmodified() return alt and "Ash" or "Rowan", alt and "Dawn" or "Vale" end
function UnitXP() return 21725 end
function UnitXPMax() return 32000 end
function UnitLevel() return 46 end
function GetMoney() return alt and 300250 or 1172405 end
function GetServerTime() return 1797183546 end
function GetRealmName() return "Normal" end
function GetRealZoneText() return "Feralas" end
function IsAltKeyDown() return pin end
function GetInventoryItemID(_,slot) if slot==16 then return 901 end end
function GetInventoryItemLink() return "|Hitem:901|h[Staff]|h" end
function UnitStat(_,i) return i,i+42 end
function GetNumSavedInstances() return 0 end
C_CurrencyInfo={GetCurrencyInfo=function() return {currencyID=3469,name="Tarnished Undermine Real",quantity=48} end}
C_Container={
 GetContainerNumSlots=function(i) return (i==0 and 64) or (i==6 and 80) or 0 end,
 GetContainerItemInfo=function(i,s)
   if s>(i==6 and 24 or 54) then return end
   return {itemName=(alt and "Sun " or "Moon ").."Dust "..s,itemID=5000+s,stackCount=4,quality=s%5}
 end}
C_Bank={FetchPurchasedBankTabIDs=function() return {6} end}
C_QuestLog={GetAllCompletedQuestIDs=function() return {98325,123,234,21101,21102} end,
 GetNumQuestLogEntries=function() return 3 end,
 GetInfo=function(i) return {questID=i,title="Adventure "..i,level=44} end,IsComplete=function(i) return i==1 end,
 GetTitleForQuestID=function(id) return "Quest "..id end,
 GetQuestObjectives=function(id) return {{text="Bring the key",finished=true}} end}
""")
toc=(src / "ForeverAccountBook.toc").read_text(encoding="utf8")
assert '## SavedVariables: ForeverAccountBookDB' in toc
for module in toc.splitlines():
    if module.endswith('.lua'):
        lua.execute((src / module).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
-- Emulate a pre-1.0 SavedVariables file, including a character that stays offline.
ForeverAccountBookDB={schema=1,ui={scale=.95},characters={archive={name="Zee",realm="Normal",class="HUNTER",
    bankAt=12000,bank={{id=42,count=3}},goals={{id=100,kind="item",qty=2}}}}}
local archive=ForeverAccountBookDB.characters.archive
emit("ADDON_LOADED","ForeverAccountBook")
emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
assert(ForeverAccountBookLauncher and not ForeverAccountBookWindow)
emit("BANKFRAME_OPENED");emit("BANKFRAME_CLOSED")
alt=true;emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD");alt=false;emit("PLAYER_LOGIN")
local a=ForeverAccountBookDB.characters.a
local b=ForeverAccountBookDB.characters.b
assert(a.name=="Ash Dawn" and not a.bank and b.bankTotal==80)
cmd=SlashCmdList.FOREVERACCOUNTBOOK
cmd("")
f=ForeverAccountBookWindow
assert(f:IsShown() and #f.nav==12 and f.head.txt=="Journal")
assert(f.cards[4].value.txt=="24 / 80" and #b.access==17)
-- With the pointer still, the shared row button represents a new item after scrolling.
local savedOwner=GameTooltip.SetOwner
function GameTooltip:SetOwner(o) self.owner=o end
function GameTooltip:GetOwner() return self.owner end
f.rows[1]:run("OnEnter")
local oldTip=GameTooltip.txt
f:run("OnMouseWheel",-1)
assert(f.pages>1 and GameTooltip.txt~=oldTip and GameTooltip.txt==f.rows[1].record.name)
GameTooltip.owner=UIParent
f:run("OnMouseWheel",1)
assert(GameTooltip.txt~=oldTip)
f.rows[1]:run("OnLeave")
GameTooltip.SetOwner=savedOwner;GameTooltip.GetOwner=nil;GameTooltip.owner=nil
function click(o,button)
    assert(o:visible())
    o:run("OnEnter");o:run("OnLeave");o:run("OnClick",button or "LeftButton")
end
for i,b in ipairs(f.nav) do
    click(b);assert(f.head.txt==b.title.txt)
    f:run("OnMouseWheel",-1); f:run("OnMouseWheel",1)
    f.edit:SetText("A nonsense search"); f.edit:SetText("")
end
cmd("help");assert(f.head.txt=="Forever AccountBook")
cmd("unknown");cmd("minimap");assert(not ForeverAccountBookLauncher.shown)
cmd("reset");assert(ForeverAccountBookLauncher.shown)
cmd("find sun dust");assert(f.tiles[1].record.owner=="Ash Dawn" and f.pages==2)
click(f.tiles[1]);assert(f.player.txt=="Ash Dawn")
cmd("bank");assert(f.empty.txt:find("bank once"))
cmd("scan");assert(f.player.txt=="Rowan Vale")
cmd("bank");assert(f.tiles[24].record and not f.tiles[25].record)
cmd("gear");assert(f.tiles[1].record.item.id==901)
pin=true;click(f.tiles[1]);pin=false
assert(f.head.txt=="My goals" and f.rows[1].record.progress==1)
cmd("goal currency:3469 75");assert(f.rows[1].record.value=="48 / 75")
f.edit:SetText("quest:123");f.edit:run("OnEnterPressed");assert(f.rows[1].record.progress==1)
f.edit:SetText("5001 15"); click(f.filters[1]);assert(f.rows[1].record.value=="8 / 15")
assert(f.rows[1].record.note:find("Ash Dawn") and not a.goals)
click(f.rows[1],"RightButton");assert(#b.goals==3)
cmd("quests");assert(f.rows[1].record.note:find("Bring the key"));click(f.filters[2]);f.edit:SetText("98325")
assert(f.rows[1].record.id==98325 and not f.rows[2].record)
cmd("goals")
f.edit:SetText("|cffffffff|Hitem:5001:0:0:0|h[Moon Dust]|h|r 9");f.edit:run("OnEnterPressed")
assert(f.rows[1].record.value=="8 / 9")
click(f.rows[1],"RightButton")
cmd("history");assert(f.rows[4].record.kind=="Daily" and f.graph:visible())
for i=1,4 do click(f.filters[i]);click(f.graph.bars[1]) end
click(f.filters[1])
cmd("keys");assert(f.pages==3);click(f.nav[1]);click(f.rows[2])
assert(f.head.txt=="Characters" and f.rows[2].record.key=="b")
cmd("");assert(not f.shown)
click(ForeverAccountBookLauncher);click(f.nav[1]);assert(f.head.txt=="Journal")
-- The planner must work for an existing account as well as an empty character.
assert(#f.extra==12)
click(f.planner)
assert(f.doll:visible() and f.doll.model.unit=="player")
do
    -- A missing plan item does not mean the equipped ring or trinket is missing.
    local d,P,I=f.doll,ns.Planner,ns.Insights
    local original,mode=I.best,P.mode
    local priest={class="PRIEST",level=31,bookProfile="Shadow|Phase 1",talents={tree=1,points={22,0,0}},
        gear={{slot=11,id=910011,name="Worn ring"},{slot=13,id=910013,name="Worn trinket"}},bags={},bank={}}
    I.best=function() return {[10]={gain=.04},[18]={gain=12.7}} end
    P.mode=1;d:update(priest,false)
    assert(ns.Gear.upgradeProfile(priest).name=="Discipline" and d.plan.txt:find("Plan  •  Shadow",1,true))
    assert(d.cells[11].name.txt=="Worn ring" and d.cells[11].where.txt=="Ring 1")
    assert(d.cells[13].name.txt=="Worn trinket" and d.cells[13].where.txt=="Trinket 1")
    assert(d.cells[10].where.txt:find("+0.04",1,true) and d.cells[18].where.txt=="Ranged")
    for k=2,3 do
        P.mode=k;d:update(priest,false)
        assert(d.cells[11].where.txt:find("Missing") and d.cells[11].view==d.cells[11].r.target)
        assert(d.cells[10].where.txt:find("Missing"))
    end
    f:toolbar(priest,26)
    assert(f.tools[3].kicker.txt=="ENCHANT SPEC" and f.tools[3].main.txt=="Discipline")
    assert(f.tools[3].sub.txt=="Review profiles" and priest.bookProfile=="Shadow|Phase 1")
    f:toolbar(priest,36)
    assert(f.tools[2].kicker.txt=="SAVED BUILD" and f.tools[2].main.txt=="Discipline")
    priest.talents=nil;f:toolbar(priest,26)
    assert(f.tools[3].kicker.txt=="PLAN ONLY" and f.tools[3].main.txt=="Shadow")
    f:toolbar(priest,1)
    assert(f.tools[2].kicker.txt=="PLAN ONLY" and f.tools[2].main.txt=="Shadow")
    -- Preserve small gains in finder rows, comparison tiles and the score breakdown.
    local previous,candidates=I.detail,I.candidates
    local pick={slot=11,id=910012,name="Other ring",gain=.04,verdict="Upgrade",oldScore=14.36,score=14.40}
    I.candidates=function() return {pick} end
    assert(I.rows(priest,26,2)[1].value=="Upgrade  +0.04")
    assert(select(2,I.rows(priest,26,1)):find("^1 result "))
    local reward={slot=5,id=19129,name="Everglowing Robe",source="Quest",questID=7702,note="Searing Gorge",verdict="Upgrade",gain=2.5}
    I.candidates=function() return {reward} end
    I.detail=reward
    assert(I.rows(priest,26,1)[1].note:find("^Check access.*Quest level unknown.*Searing Gorge"))
    local oldFinder=priest.finder
    priest.finder={filter="Gains only"}
    assert(I.rows(priest,26,2)[1].value=="Potential  +2.5")
    priest.finder=oldFinder
    local questRows=I.rows(priest,35,1)
    assert(questRows[1].note:find("^Check access") and questRows[1].value=="Potential")
    assert(questRows[3].value=="+2.5" and questRows[7].value=="Review")
    f:toolbar(priest,35);assert(f.tools[3].sub.txt=="Potential")
    assert(reward.verdict=="Upgrade" and reward.gain==2.5)
    priest.active={{id=7702}}
    assert(I.rows(priest,26,1)[1].note:find("^In log"))
    assert(I.rows(priest,26,2)[1].value=="Upgrade  +2.5")
    assert(I.rows(priest,35,1)[1].value=="Upgrade")
    f:toolbar(priest,35);assert(f.tools[3].sub.txt=="Upgrade")
    priest.active=nil
    local torch={slot=17,id=1172,name="Grayson's Torch",source="Quest",questID=104,note="Westfall  •  Check both hands",verdict="Compare"}
    I.candidates=function() return {torch} end
    local torchRow=I.rows(priest,26,1)[1]
    assert(torchRow.note:find("^Min 15.*Westfall.*Check both hands") and torchRow.value=="Compare")
    I.candidates=function() return {pick} end
    I.detail=pick;f:toolbar(priest,35)
    local comparison=I.rows(priest,35,1)
    assert(comparison[2].value=="Equipped" and comparison[2].name:find("Worn ring"))
    assert(comparison[3].value=="+0.04" and f.tools[3].main.txt=="+0.04 points")
    assert(f.tools[1].sub.txt=="14.36 points" and f.tools[2].sub.txt=="14.40 points")
    assert(select(2,I.replacement(priest,{slot=12}))=="Empty")
    assert(select(2,I.replacement({},{slot=12}))=="Unscanned")
    assert(select(2,I.replacement(priest,{}))=="Unknown")
    local main={slot=16,id=910099,name="Staff"}
    local _,status,weapon=I.replacement({gear={main}},{slot=17,verdict="Future",requiresMainHand=true})
    assert(status=="Check hands" and weapon==main)
    assert(select(2,I.replacement({gear={main}},{slot=17,verdict="Compare"}))=="Empty")
    I.detail=previous;I.candidates=candidates
    I.best=original;P.mode=mode;d:update(b,true)
    f:toolbar(b,14)
    assert(d.cells[18].where.txt=="Relic")
end
click(f.doll.left);assert(f.doll.model.angle<0);click(f.doll.right)
for _,bt in pairs(f.doll.cells) do click(bt) end
for i,bt in ipairs(f.extra) do
    click(bt)
    if i~=12 then assert(f.head.txt==bt.title.txt,bt.title.txt) end
    for j=1,4 do
        if f.filters[j]:visible() then click(f.filters[j]) end
        f.edit:SetText("unused text");f.edit:SetText("")
        f:run("OnMouseWheel",-1);f:run("OnMouseWheel",1)
    end
end
cmd("doll");click(f.doll.cells[16],"RightButton")
assert(b.goals and #b.goals>=4)
click(f.filters[4]);assert(f.head.txt=="BiS plans")
click(f.rows[2]);assert(b.bookProfile:match("Feral DPS"))
click(f.rows[1]);assert(ns.Planner.mode==4)
click(f.rows[1],"RightButton");click(f.filters[1]);click(f.rows[1])
cmd("atlas");assert(f.pages==5)
click(f.rows[1]);assert(ns.Planner.mode==2)
click(f.rows[1]);assert(ns.Planner.mode==3 and f.rows[1].record.id)
cmd("loot 272999");assert(f.rows[1].record.id==272999)
click(f.rows[1]);cmd("atlas");click(f.filters[4]);assert(f.rows[1].record)
cmd("chains");click(f.rows[1]);assert(f.rows[1].record.note:find("98325"))
click(f.rows[1]);click(f.filters[4]);assert(f.rows[1].record)
cmd("sets");click(f.filters[2]);f.edit:SetText("Quest");f.edit:run("OnEnterPressed")
assert(b.bookSets.Quest.items[16].id==901)
f.edit:SetText("1 99999");f.edit:run("OnEnterPressed")
assert(b.bookSets.Quest.items[1].id==99999 and not a.bookSets)
click(f.filters[1]);click(f.rows[1],"RightButton");assert(b.bookSets.Quest)
click(f.rows[1],"RightButton");assert(not b.bookSets.Quest)
cmd("bis");click(f.rows[1]);cmd("sets");click(f.filters[3])
f.edit:SetText("Dungeon");f.edit:run("OnEnterPressed")
assert(b.bookSets.Dungeon.items[1] and b.bookSet=="Dungeon")
cmd("bis");click(f.rows[1]);assert(not b.bookSet)
cmd("alts");click(f.rows[1]);cmd("doll");assert(f.doll.fallback:visible() and not f.doll.model.shown)
cmd("scan");cmd("raid");click(f.filters[2]);click(f.rows[1],"RightButton")
assert(b.bookSupplies)
cmd("settings");click(f.rows[3]);assert(f.head.txt~="Settings")
click(f.rows[1]);assert(f.head.txt=="Settings")
cmd("rewards");assert(f.rows[1].record.id)
cmd("craft");cmd("shopping");cmd("mail");cmd("auctions");cmd("economy");cmd("storage")
cmd("farm");click(f.filters[3]);assert(f.rows[1].record)
click(f.rows[1]);assert(f.head.txt=="Loot atlas")
for class,profiles in pairs(ns.BisData) do
    for _,p in ipairs(profiles) do
        local test={class=class,gear={},bags={},bank={}}
        ns.Gear.select(test,p)
        assert(ns.Gear.plan(test)==p)
        for slot,item in pairs(p.items) do
            table.insert(test.gear,{slot=slot,id=item.id,count=1})
        end
        local m=ns.Gear.compare(test,p)
        assert(m.equipped==m.total and m.owned==m.total)
    end
end
local g=ns.Gear
local mock={gear={{slot=12,id=2}},bags={},bank={}}
local spec={items={[11]={id=2},[12]={id=2}}}
local result=g.compare(mock,spec)
assert(result.equipped==1 and result.owned==1)
mock.bank={{id=2,count=1}};result=g.compare(mock,spec)
assert(result.equipped==1 and result.owned==2)
assert(ns.Planner.points({reps={{id=529,reaction=5,value=1200,max=6000}}},{id=529},8)==37800)
cmd("bis priest");click(f.rows[3]);assert(ns.Planner.preview.name=="Shadow" and b.bookProfile:match("Balance"))
cmd("bis");click(f.rows[1]);cmd("sets");click(f.filters[3])
f.edit:SetText("Flexible");f.edit:run("OnEnterPressed")
local flexible=b.bookSets.Flexible
for key,v in pairs(flexible.items) do
    if v.alternates and v.alternates[1] then
        local swap=v.alternates[1]
        assert(g.edit(b,key.." "..swap.id))
        assert(flexible.items[key].id==swap.id and flexible.items[key].alternates[1].id==v.id)
        assert(g.edit(b,key.." "..v.id));break
    end
end
local selected=b.bookProfile
cmd("bis mage");click(f.rows[2]);assert(b.bookProfile==selected)
cmd("bis");click(f.rows[1])
cmd("atlas");click(f.filters[3]);assert(f.pages==250)
f:run("OnMouseWheel",-1);assert(f.pager.txt=="2 / 250")
cmd("loot 272999");assert(f.rows[1].record.id==272999)
cmd("raid");click(f.filters[3]);click(f.filters[4])
assert(f.rows[1].record.value=="Unavailable")
assert(archive==ForeverAccountBookDB.characters.archive and archive.bank[1].count==3 and archive.goals[1].qty==2)
C_Item.GetItemStats=function(str) return {ITEM_MOD_STAMINA_SHORT=str=="item:10" and 8 or 12} end
assert(g.delta({id=10},{id=20}):find("+4",1,true))
assert(g.enchant({link="|Hitem:504:21:0:0|h"})==21)
C_QuestLine={GetQuestLineInfo=function(id) return {questLineID=id,questLineName="A road"} end,GetQuestLineQuests=function(id) return {id,id+1} end}
ns.Capture();assert(#b.story[1].steps==2)
-- Exercise the installed diagnostic and discovery controls with a leveling character.
local prior=#(b.goals or {})
local profile=b.bookProfile
click(f.upgrades)
assert(f.head.txt=="Slot finder" and ns.Planner.mode==1)
click(f.tools[1]);assert(f.overlay.shown)
click(f.menu.entries[2]);assert(b.finder.slot==1 and ns.Planner.mode==2)
assert(f.rows[1].record and f.rows[1].record.slot==1)
click(f.rows[1]);assert(f.head.txt=="Comparison")
click(f.back);assert(f.head.txt=="Slot finder")
click(f.tools[2]);click(f.menu.entries[4]);assert(b.finder.source=="Quest")
click(f.action);assert(not b.finder)
cmd("upgrades")
assert(f.head.txt=="Upgrades" and (ns.Planner.mode==1 or ns.Planner.mode==2))
click(f.filters[2])
assert(f.rows[1].record.id)
click(f.rows[1],"RightButton")
assert(f.head.txt=="Loot atlas" and ns.Planner.dungeon)
cmd("upgrades");click(f.filters[1]);assert(ns.Planner.mode==1)
cmd("farm");assert(ns.Planner.mode==3)
cmd("check")
assert(f.head.txt=="Settings" and ns.Planner.mode==4)
assert(ns.check.total>60 and ns.check.passed==ns.check.total,ns.check.passed.."/"..ns.check.total)
assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
assert(#(b.goals or {})==prior and b.bookProfile==profile)
local first=ns.check
InCombatLockdown=function() return true end
click(f.check);assert(ns.check==first)
InCombatLockdown=nil
local save=ns.UpgradeRows
ns.UpgradeRows=function(c,m,...)
    if m==2 and ns.Planner.mode==2 then error("fixture failure") end
    return save(c,m,...)
end
click(f.check)
assert(ns.check.passed<ns.check.total and #ns.issues>=2 and ns.issues[2].section=="Upgrades / 2")
assert(ns.issues[1].section=="Atlas suggestions" and ns.issues[1].n==1)
click(f.check);assert(ns.issues[2].n==2)
ns.UpgradeRows=save
click(f.check);assert(ns.check.passed==ns.check.total)
assert(SlashCmdList.FOREVERACCOUNTBOOKERRORS)
print("PASS - diagnostics across "..ns.check.total.." views, combat guard, isolated error and recovery, upgrade navigation")
-- Exercise menus and toggles through the actual button handlers.
cmd("enchants head")
assert(f.head.txt=="Slot finder" and b.finder.slot==1 and ns.Planner.mode==3)
click(f.filters[2])
click(f.rows[1],"RightButton")
assert(f.overlay.shown)
local savedId=f.rows[1].record.id
click(f.menu.entries[3])
assert(b.bookFav[savedId] and not a.bookFav)
cmd("favorites");assert(f.rows[1].record.id==savedId)
cmd("slot feet");assert(b.finder.slot==8)
click(f.tools[3]);click(f.menu.entries[4]);assert(b.finder.filter=="Everything")
click(f.tools[4]);click(f.menu.entries[2]);assert(b.finder.order=="Biggest gain")
click(f.action);assert(not b.finder)
cmd("everywhere moon");assert(f.pages>1 and f.rows[1].record.id)
cmd("prefs");click(f.rows[3]);assert(ns.Journey.opts().large);click(f.rows[3])
click(f.filters[2]);click(f.rows[1])
assert(ns.Journey.opts().notices=="Chat")
for i=1,3 do click(f.rows[1]) end
cmd("weights");click(f.filters[2]);click(f.rows[2])
assert(b.bookWeights and next(b.bookWeights))
click(f.rows[1],"RightButton");assert(not b.bookWeights)
click(f.filters[3]);local follow=b.follow;click(f.rows[1]);assert(b.follow~=follow)
click(f.rows[1]);assert(b.follow==follow)
cmd("alerts");assert(f.head.txt=="Reminders")
cmd("reals");assert(f.head.txt=="Reals shopping")
cmd("next");assert(f.head.txt=="Next steps")
local oldZone=GetRealZoneText
IsInInstance=function() return true,"party" end
GetInstanceInfo=function() return "Gnomeregan" end
GetRealZoneText=GetInstanceInfo
ns.Capture()
local companion=ForeverAccountBookCompanion
assert(companion and companion:visible() and companion.head.txt=="Gnomeregan")
companion:run("OnUpdate",1)
cmd("tracker");assert(not companion:visible())
cmd("tracker");assert(companion:visible())
cmd("run");assert(f.head.txt=="Dungeon guide")
click(companion.rows[1]);assert(f.head.txt=="Loot atlas")
emit("BOSS_KILL",1,"Test boss")
IsInInstance=function() return false,"none" end
GetRealZoneText=oldZone
ns.Capture();assert(not companion:visible() and b.visits[1].kills==1)
cmd("runs");click(f.filters[2]);assert(f.head.txt=="Run history" and f.rows[1].record)
assert(ns.check.passed==ns.check.total and ns.issues[3]==nil,ns.issues[3] and ns.issues[3].message)
print("PASS - finder selections, favorites, enchant mode, notices, account search, weights and dungeon companion")
cmd("doll")
click(f.account)
emit("PLAYER_LOGOUT")
""")
print("PASS - load order, account selection, all account and planner tabs, Help, bank, quests, goals, inventory, search, launcher, history")
if os.getenv("ACCOUNTBOOK_RENDER"):
    def snapshot():
        result=[]
        for obj in lua.globals().objects.values():
            if obj.kind not in ("Font","Texture") or obj.layer=="HIGHLIGHT" or not obj.visible(obj):continue
            x,y=obj.x,obj.y
            p=obj.parent
            while p and p.name!="ForeverAccountBookWindow":
                x+=p.x; y+=p.y;p=p.parent
            if not p:continue
            v={k:obj[k] for k in ("w","h","kind","size","align","txt","texture")}
            v.update(x=x,y=y,color=list(obj.color.values()) if obj.color else None)
            result.append(v)
        return result
    samples=[snapshot()]
    lua.execute("""
    local days=ForeverAccountBookDB.characters.b.history.days
    for i=1,24 do
        local n=i*32010+(i%6)*54000
        table.insert(days,1,{at=1797183546-(25-i)*86400,date=os.date("%Y-%m-%d",1797183546-(25-i)*86400),
            opening={money=n,quests=8,level=40},last={money=n+50000,level=40,quests=11,reals=i}})
    end
    table.sort(days,function(a,b) return a.at<b.at end)
    """)
    for cmd in ["keys","goals","history","help","quests","alts","doll","bis","atlas","loot","raid","chains","settings","craft","economy"]:
        lua.globals().cmd(cmd)
        samples.append(snapshot())
    Path(os.environ["ACCOUNTBOOK_RENDER"]).write_text(json.dumps(samples),encoding="utf8")

