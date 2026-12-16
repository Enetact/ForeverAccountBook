"""Exercise the collector against isolated, synthetic Forever API results."""
import sys
from pathlib import Path
root=Path(__file__).resolve().parent.parent
from lupa.lua51 import LuaRuntime
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns = {
  Changed=function() changes=(changes or 0)+1 end,
  Access=function(c)
    return {{name='A',kind='Key',status='Accessible',detail=c.bank and "Scanned" or "Unseen",progress=1}}
  end
}
function CreateFrame()
    frame={RegisterEvent=function() end, SetScript=function(s,k,fn) s[k]=fn end}
    return frame
end
C_Timer={After=function(delay,fn) assert(not runLater); runLater=fn end}
function send(event,...)
    frame:OnEvent(event,...)
end
function flush()
    if runLater then local fn=runLater; runLater=nil; fn() end
end
now=1111111111
function GetServerTime() return now end
function UnitGUID() return alt and "Player-91-B" or "Player-91-A" end
function UnitNameUnmodified() if alt then return "Another","Alt" end return "An","Example" end
function GetRealmName() return "Normal" end
function UnitClass() return "Priest","PRIEST" end
function UnitRace() return "Troll" end
function UnitFactionGroup() return "Horde" end
function UnitLevel() return 30 end
function UnitXP() return 30 end
function UnitXPMax() return 100 end
function GetRealZoneText() return "Dalaran" end
function GetMoney() return alt and 0 or 21987 end
function UnitStat(_,i) return i,i*10 end
function GetSpellBonusDamage(i) return i*11 end
function UnitHealthMax() return 999 end
function GetNumSavedInstances() return 1 end
function GetSavedInstanceInfo(i) return "Temple",456,7200,1,true,false,0,false,5,"Normal",5,3 end
function GetProfessions() return 8,nil,nil,nil,11,12 end
function GetProfessionInfo(i) return "Skill "..i,2991,i*3,75 end
function GetInventoryItemID(_,slot) if slot==16 then return 789 end end
function GetInventoryItemLink(_,slot) return "|Hitem:789|h[Demo Rod]|h" end
function InCombatLockdown() return busy end
function issecretvalue(v) return v=="~SECRET~" end
Enum={BagIndex={ReagentBag=5,Keyring=-1,CharacterBankTab_1=6,CharacterBankTab_2=7,AccountBankTab_1=15},BankType={Character=0}}
C_Bank={
    CanViewBank=function(t) assert(t==0); return not hidden end,
    FetchPurchasedBankTabIDs=function(t) return {6,7} end
}
C_Container={
    GetContainerNumSlots=function(id) if id>5 then bankScans=(bankScans or 0)+1 end
        if id==7 and incomplete then return 0 end
        return ({[0]=4,[-1]=1,[6]=4,[7]=8,[15]=16})[id] or 0 end,
    GetContainerItemInfo=function(id,s)
        if s==1 and not alt then
            if id==6 and secret then return "~SECRET~" end
            return {itemID=id==0 and 226404 or 123+id,itemName="Item "..id,stackCount=id==0 and 4 or 1,iconFileID=123}
        end
    end
}
C_QuestLog={
 GetNumQuestLogEntries=function() return 4,2 end,
 GetInfo=function(i) return {questID=i,title="Q"..i,level=20,isHidden=i==1,isHeader=i==2} end,
 IsComplete=function(id) return id==4 end,
 GetAllCompletedQuestIDs=function() return {8,10,5,8} end
}
C_CurrencyInfo={
 GetCurrencyInfo=function(i) if i==3469 and not fallback then return {currencyID=i,name="Real",quantity=alt and 0 or 27, maxQuantity=165} end end,
 GetCurrencyListSize=function() return 2 end,
 GetCurrencyListInfo=function(i) if i==1 then return {isHeader=true} else return {currencyID=995,name="Badge",quantity=12} end end
}
C_Reputation={
 GetNumFactions=function() return 2 end,
 GetFactionDataByIndex=function(i) return {isHeader=i==1,name="Troll",currentStanding=14000,currentReactionThreshold=9000,nextReactionThreshold=21000,reaction=6} end
}
FACTION_STANDING_LABEL6="Honored"
""")
loader=lua.compile((root/"ForeverAccountBook"/"Collector.lua").read_text(encoding='utf8'))
loader("ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
send("ADDON_LOADED","ForeverAccountBook")
assert(ForeverAccountBookDB.schema==1 and not next(ForeverAccountBookDB.characters))
send("PLAYER_LOGIN")
send("PLAYER_ENTERING_WORLD")
send("PLAYER_MONEY")
assert(changes==1)
flush()
assert(changes==2)
local c=ForeverAccountBookDB.characters[ns.key]
assert(c.updated==now and c.name=="An Example" and c.realm=="Normal")
assert(c.money==21987 and c.reals==27 and #c.currencies==2)
assert(c.level==30 and c.xp==30 and c.xpMax==100 and c.zone=="Dalaran")
assert(c.class=="PRIEST" and c.race=="Troll" and c.faction=="Horde")
assert(c.bagAt==now and c.bagTotal==5 and c.bagFree==3 and c.bags[1].count==4 and c.bags[2].bag==-1)
assert(not c.bankAt and not c.bank and not bankScans and c.access[1].detail=="Unseen")
assert(c.stats.Spirit==50 and c.stats["Shadow damage"]==66)
assert(#c.gear==1 and c.gear[1].name=="Demo Rod")
assert(c.reps[1].standing=="Honored" and c.reps[1].value==5000 and c.reps[1].max==12000)
assert(#c.skills==3 and c.skills[3].name=="Skill 12")
assert(#c.completed==3 and c.completed[1]==5 and c.completed[3]==10)
assert(#c.active==2 and c.active[1].done==false and c.active[2].done==true)
assert(c.lockouts[1].reset==now+7200 and c.lockouts[1].progress==3 and c.lockouts[1].total==5)
send("BANKFRAME_OPENED")
flush()
assert(c.bankAt==now and c.bankTotal==12 and c.bankFree==10 and #c.bank==2 and c.access[1].detail=="Scanned")
assert(#c.bagLayout==2 and c.bagLayout[1].size==4 and c.bagLayout[2].keyring and c.bagLayout[2].used==1)
assert(#c.bankLayout==2 and c.bankLayout[1].id==6 and c.bankLayout[2].size==8)
local bank,layout=c.bank,c.bankLayout
now=now+1
incomplete=true
ns.Capture()
assert(c.bank==bank and c.bankLayout==layout)
incomplete=false
secret=true
ns.Capture()
assert(c.bank==bank and c.bankLayout==layout)
secret=false
hidden=true
ns.Capture()
assert(c.bank==bank)
hidden=false
send("BANKFRAME_CLOSED")
local scans=bankScans
fallback=true
send("BAG_UPDATE_DELAYED")
flush()
assert(c.bank==bank and c.bankAt==now-1 and bankScans==scans)
assert(c.reals==4 and c.realSource=="Bag item 226404")
busy=true
now=now+1
ns.Capture()
assert(c.updated==now-1)
busy=false
send("PLAYER_REGEN_ENABLED")
flush()
assert(c.updated==now)
alt=true
fallback=false
local b=ns.Capture()
assert(b~=c and b.reals==0 and b.money==0 and b.name=="Another Alt" and not b.bank and #b.bags==0)
assert(c.money==21987 and c.bank==bank)
C_QuestLog.GetAllCompletedQuestIDs=nil
C_CurrencyInfo.GetCurrencyInfo=nil
ns.Capture()
assert(b.completed[1]==5 and b.reals==nil)
C_CurrencyInfo.GetCurrencyListInfo=function(i)
    if i==2 then return {currencyID=5001,name="Tarnished Undermine Real",quantity=51} end
end
ns.Capture()
assert(b.reals==51 and b.realSource=="Currency 5001")
local prior=ForeverAccountBookDB
ForeverAccountBookDB={schema=2}
assert(not ns.Capture() and not ForeverAccountBookDB.characters)
ForeverAccountBookDB=prior
-- Empty objective arrays with zero levels can be a transient log. Preserve a
-- dated clue, never carry counts or completion into the new observation.
local q=C_QuestLog
q.GetNumQuestLogEntries=function() return 1,1 end
q.GetInfo=function() return {questID=6393,title="Elemental War",level=31} end
q.GetQuestObjectives=function() return {{text="Items 3/10",numFulfilled=3,numRequired=10,finished=false}} end
ns.Capture()
assert(b.questRead=="complete" and b.active[1].counts[1].have==3)
local previousAt=b.questAt
now=now+10
q.GetInfo=function() return {questID=6393,title="Elemental War",level=0} end
q.GetQuestObjectives=function() return {} end
ns.Capture()
local a=b.active[1]
assert(b.questRead=="partial" and a.partial and not a.done and not a.counts and #a.objectives==0)
assert(a.previousHint.at==previousAt and a.previousHint.text:find("3/10"))
local n=0
while runLater do n=n+1;assert(n<=4);flush() end
assert(n==4 and b.questRead=="partial")
q.IsComplete=function() return true end
ns.RetryQuestScan();flush()
assert(b.questRead=="complete" and b.active[1].done and not b.active[1].previousHint)
local saved=b.active
q.GetInfo=function() error("log pending") end
ns.Capture()
assert(b.active==saved and b.questRead=="unavailable")
send("PLAYER_LOGOUT");flush()
assert(not runLater and b.active==saved)
""")
print("PASS - Lua 5.1 collector, bank cache, alt isolation, wallet fallback, sections, throttling, unavailable values")
