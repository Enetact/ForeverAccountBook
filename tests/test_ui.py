"""Exercise every page via the live add-on code against a small WoW frame double."""
from pathlib import Path
from lupa.lua51 import LuaRuntime
import json
import os
root = Path(__file__).resolve().parent.parent
src = root / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={}; SlashCmdList={}; UISpecialFrames={}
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
function m:GetWidth() return self.w end
function m:GetHeight() return self.h end
function m:SetPoint(p,rel,r,x,y) self.x=x;self.y=-y end
function m:SetScale(s) self.scale=s end
function m:GetScale() return self.scale end
function m:GetEffectiveScale() return self.scale end
function m:GetCenter() return self.w/2,self.h/2 end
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
emit("PLAYER_LOGOUT")
""")
print("PASS - load order, account selection, all 12 tabs, Help, bank, quests, goals, inventory, search, launcher, history")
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
    for cmd in ["keys","goals","history","help","quests","alts"]:
        lua.globals().cmd(cmd)
        samples.append(snapshot())
    Path(os.environ["ACCOUNTBOOK_RENDER"]).write_text(json.dumps(samples),encoding="utf8")

