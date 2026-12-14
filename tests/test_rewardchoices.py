"""Real upgrade and loadout scoring on synthetic reward dialogs under Lua 5.1."""
from pathlib import Path
import ast
from lupa.lua51 import LuaRuntime

here=Path(__file__).parent
src=here.parent/"ForeverAccountBook"
lua=LuaRuntime(unpack_returned_tuples=True)
tree=ast.parse((here/"test_ui.py").read_text(encoding="utf8"))
mock=next(n.value for n in ast.walk(tree) if isinstance(n,ast.Constant) and isinstance(n.value,str) and "function emit(event," in n.value)
lua.execute(mock+r"""
ns.key="hero"
function ns.Navigate(t,m) target={t,m} end
function ns.VisitCharacter(k,t,m) assert(k==ns.key);ns.Navigate(t,m) end
function ns.Changed() draws=(draws or 0)+1 end
function ns.CurrentLanguage() return "enUS" end
function InCombatLockdown() return fighting end
function issecretvalue(v) return v=="SECRET" end
local db={}
function C_Item.GetItemInfoInstant(id)
    local r=db[id]
    if r then return id,"","",r.type,135932,4,r.type=="INVTYPE_FINGER" and 0 or 1 end
end
function C_Item.GetItemInfo(link)
    local i=type(link)=="number" and link or tonumber(link:match("item:(%d+)"))
    local r=db[i]
    if r and not delayed then return r.name,nil,3,50,r.level,nil,nil,1,r.type,135932,r.price,4,1 end
end
function C_Item.GetItemStats(l)
    local row=db[tonumber(l:match("item:(%d+)"))]
    if row and row.int then return {ITEM_MOD_INTELLECT_SHORT=row.int} end
end
function item(i,slot,stat,level,price,count,kind)
    local t={id=i,name="Item "..i,link="item:"..i,slot=slot,int=stat,level=level,price=price,count=count or 1,type=kind or "INVTYPE_HEAD"}
    db[i]=t;return t
end
function GetQuestItemInfo(kind,i)
    local v=dialog[kind][i]
    if delayed and i==1 then return "SECRET",nil,1,nil,true,"SECRET" end
    return v.name,135932,v.count,3,v.usable,v.id
end
function GetQuestItemLink(kind,i)
    if delayed then return end
    return dialog[kind][i].link
end
function GetQuestID() return dialog.id end
function GetTitleText() return dialog.title end
function GetNumQuestChoices() return #dialog.choice end
function GetNumQuestRewards() return #dialog.reward end
function GetRewardMoney() return 800 end
function GetRewardXP() return 1000 end
local function no() error("Unexpected change") end
GetQuestReward=no;EquipItemByName=no;CompleteQuest=no
queue={}
C_Timer={After=function(_,fn) queue[#queue+1]=fn end}
""")
for name in ("LootData","BisData","Access","Goals","Gear","Catalog","Sources","Upgrades","Planner","Journey",
             "Insights","Loadouts","RewardChoices"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local R=ns.RewardChoices
local ui={box=function(p) return p:CreateTexture() end,label=function(p) return p:CreateFontString() end,
    button=function(p,x,y,w,h,title,fn)
        local b=CreateFrame("Button",nil,p);b.cap=b:CreateFontString();b.bg=b:CreateTexture()
        b:SetScript("OnClick",fn);return b
    end,paint=function() end,visible=function(b,on) b:SetShown(on) end,color=function() end,
    icon=function(b) return b:CreateTexture() end,tip=function() end,hideTip=function() end}
R.install(ui)
local c={class="PRIEST",level=30,bookWeights={int=1},talents={points={0,0,21},tree=3},
    gear={item(990001,1,5,20,50),item(990002,11,12,20,50,1,"INVTYPE_FINGER"),item(990003,12,6,20,30,1,"INVTYPE_FINGER")},
    bags={},bank={}}
local alt={class="MAGE",gear={},level=30}
ForeverAccountBookDB={characters={hero=c,alt=alt},ui={}}
local function clean()
    assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
end
assert(not R.summary(c).live and #R.rows(c,1)==0)
dialog={id=1234,title="A quest",choice={item(990011,1,11,30,200),item(990012,1,18,35,75),
    item(990013,1,nil,0,150,4,""),item(990014,1,10,30,0,1,"INVTYPE_FINGER")},
    reward={item(990015,1,16,30,900)}}
emit("QUEST_COMPLETE");clean()
local a=R.summary(c)
assert(a.live and a.recent==1 and a.choices==4 and a.guaranteed==1 and a.upgrades==2)
assert(a.items[1].gain==6 and a.items[2].future==35 and a.items[4].slot==12 and a.items[4].gain==4)
assert(a.topVendor==600 and a.money==800 and not ForeverAccountBookRewards)
assert(#R.rows(c,1)==4 and R.rows(c,1)[3].note:find("Top vendor"))
assert(not c.labDraft and #R.rows(alt,3)==0)
R.toggle(c);clean()
local panel=ForeverAccountBookRewards
assert(panel:visible() and panel.cells[2].score.txt=="Lv 35")
panel.cells[2]:run("OnClick")
assert(target[1]==98 and target[2]==2 and R.rows(c,2)[1].id==990012)
assert(R.rows(c,2)[5].id==990015)
panel:run("OnDragStart");panel:run("OnDragStop");assert(c.rewardX)
panel.dismiss:run("OnClick");assert(not panel:visible())
emit("QUEST_COMPLETE");assert(panel:visible() and #c.rewardOffers==1)
fighting=true;emit("PLAYER_REGEN_DISABLED");assert(not panel:visible() and not R.summary(c).live)
dialog.id=4321;emit("QUEST_COMPLETE");assert(#c.rewardOffers==1)
fighting=false;delayed=true;emit("QUEST_COMPLETE");clean()
assert(not a.items[1].x.usable and not R.summary(c).items[1].x.id and #queue==1)
delayed=false;table.remove(queue,1)();assert(R.summary(c).upgrades==2 and #c.rewardOffers==2)
emit("QUEST_FINISHED");assert(not panel:visible())
delayed=true;dialog.id=601;emit("QUEST_COMPLETE")
dialog.id=602;delayed=false;emit("QUEST_COMPLETE")
local n=draws;table.remove(queue,1)();assert(draws==n and c.rewardOffers[1].id==602)
emit("QUEST_FINISHED")
R.rows(c,3)[2].action();assert(R.summary(c).offer.id==601)
dialog.choice[1].usable=false;dialog.choice[1].price="SECRET";emit("QUEST_COMPLETE");clean()
assert(not R.summary(c).topVendor and R.summary(c).items[1].status=="Check use")
dialog.id=603;panel:run("OnUpdate",1)
assert(not R.summary(c).live and not panel:visible())
dialog.id=604;emit("QUEST_COMPLETE")
R.rows(c,4)[4].action("RightButton")
assert(not c.rewardOffers and R.summary(c).live)
table.remove(queue,#queue)();assert(not c.rewardOffers)
dialog.choice={};dialog.id=700;emit("QUEST_COMPLETE")
assert(not panel:visible() and #R.rows(c,1)==0 and R.rows(c,2)[2].id==990015)
for i=1,35 do dialog.id=700+i;emit("QUEST_COMPLETE") end
assert(#c.rewardOffers==24 and c.rewardOffers[1].id==735 and c.rewardOffers[24].id==712)
emit("QUEST_TURNED_IN")
R.rows(c,4)[2].action();R.rows(c,4)[4].action("LeftButton");assert(#c.rewardOffers==24)
R.rows(c,4)[4].action("RightButton");assert(not c.rewardOffers and not R.summary(c).offer)
emit("QUEST_COMPLETE");assert(not c.rewardOffers and R.summary(c).live)
emit("QUEST_FINISHED");assert(not R.summary(c).offer)
GetNumQuestChoices=nil;GetNumQuestRewards=nil;GetTitleText=nil;GetQuestID=nil;emit("QUEST_COMPLETE");clean()
assert(not R.summary(c).live)
print("PASS - turn-in choices, vendor stacks, gear, guaranteed rewards, delayed data, combat, history and isolation")
""")
