"""Gold ledger checks with the actual Collector, Gear and Journey modules."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={}
now=1735603200
balance=100000
function date(fmt,t) return os.date("!"..fmt,t) end
function time() return now end
function GetServerTime() return now end
function GetMoney() return balance end
function UnitNameUnmodified() return "Test" end
function UnitGUID() return "hero" end
function UnitClass() return "Warrior","WARRIOR" end
function UnitLevel() return 30 end
function IsInInstance() return inside,"party" end
function GetInstanceInfo() return "Test dungeon" end
function InCombatLockdown() return combat end
function issecretvalue(v) return v=="PRIVATE" end
function IsShiftKeyDown() return shift end
function ns.Navigate(t,m) visited={t=t,m=m} end
local frames={}
function CreateFrame()
    local f={events={}}
    frames[#frames+1]=f
    function f:RegisterEvent(e) self.events[e]=true end
    function f:SetScript(k,fn) self[k]=fn end
    return f
end
function emit(e,...)
    for _,f in ipairs(frames) do if f.events[e] then f:OnEvent(e,...) end end
    if ns.issues[1] then error(ns.issues[1].section.." / "..ns.issues[1].message) end
end
""")
for module in ("Gear","Collector","Journey","Cashflow"):
    lua.execute((src/(module+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN")
local C,J=ns.Cashflow,ns.Journey
local c=J.player()
local other={name="Alt",money=831}
ForeverAccountBookDB.characters.alt=other
local function summary() return C.summary(c) end
local function money(d)
    balance=balance+d
    emit("PLAYER_MONEY")
end
local function click(m,i,button)
    local rows=C.rows(c,m)
    assert(rows[i] and rows[i].action,i)
    rows[i].action(button or "LeftButton")
end
local function reconciles()
    local a=summary()
    local bins=C.series(c)
    local n,earn,spend,net=0,0,0,0
    assert(#bins<=12)
    for i,b in ipairs(bins) do
        assert(b.name and b.extra and b.at<=b.last and b.net==b.income-b.spent)
        if i>1 then assert(b.at>=bins[i-1].at) end
        n=n+b.count;earn=earn+b.income;spend=spend+b.spent;net=net+b.net
    end
    assert(n==a.count and earn==a.income and spend==a.spent and net==a.net)
    local checks=0
    for _,t in pairs(a.categories) do checks=checks+t.count end
    assert(checks==a.count)
end
assert(c.cashBook,"Collector must call ns.Cashflow.capture after Journey")
assert(summary().known and summary().count==0 and summary().balance==balance)
assert(not C.summary(other).known and C.summary(other).balance==831)
C.capture(other,now,{},{money=1020});assert(not other.cashBook)
assert(#C.rows(c,1)<=4 and #C.rows(c,4)==6)
emit("MERCHANT_SHOW");money(-120);emit("MERCHANT_CLOSED")
emit("MAIL_SHOW");money(500)
emit("AUCTION_HOUSE_SHOW");money(-50);emit("MAIL_CLOSED")
money(-30);emit("AUCTION_HOUSE_CLOSED")
balance=balance+100;emit("QUEST_TURNED_IN",5)
inside=true;emit("ZONE_CHANGED_NEW_AREA");money(150);inside=false;emit("ZONE_CHANGED_NEW_AREA")
money(-1);money(0)
local a=summary()
assert(a.income==750 and a.spent==201 and a.count==7 and a.net==549 and not a.truncated)
assert(a.categories.merchant.spent==120 and a.categories.mail.income==500)
assert(a.categories.auction.spent==30 and a.categories.mixed.spent==50)
assert(a.categories.quest.income==100 and a.categories.instance.income==150 and a.categories.other.spent==1)
assert(#C.rows(c,3)==7)
click(2,1);assert(visited.t==104 and visited.m==2 and #C.rows(c,2)==2)
click(2,1);assert(#C.rows(c,2)==7)
click(1,2);assert(#C.rows(c,2)==2)
click(2,1)
reconciles()
-- No bridge over hidden data, character changes, logout or pause.
balance="PRIVATE";emit("PLAYER_MONEY")
balance=0;emit("PLAYER_MONEY");assert(summary().net==549)
money(29);assert(summary().net==578)
C.capture(c,now,{},{money=-5});money(301);assert(summary().net==578)
C.capture(c,now,{},{});money(-330);assert(summary().net==578)
money(10);assert(summary().net==588)
click(4,4);assert(summary().paused)
money(50000);click(4,4);money(200);assert(summary().net==588)
money(-10);assert(summary().net==578)
click(4,2);assert(summary().goal==10000)
shift=true;click(4,3);shift=nil;assert(summary().goal==110000)
click(4,3,"RightButton");assert(summary().goal==100000)
emit("PLAYER_LOGOUT");balance=150000;emit("PLAYER_LOGIN");assert(summary().net==578)
money(50);assert(summary().net==628)
C.cycle(c);C.cycle(c)
assert(summary().period=="Session" and summary().count==1 and summary().net==50)
for i=1,30 do now=now+900;money(i) end
assert(#C.series(c)==12);reconciles()
-- More events than the retained detail limit still reconcile.
for i=1,205 do money(1) end
assert(summary().count==236 and summary().truncated and #C.rows(c,2)==200)
reconciles()
C.cycle(c)
assert(summary().days==1 and summary().count==246)
now=1735689600;money(4);assert(summary().count==1 and summary().net==4)
C.cycle(c)
assert(summary().days==7 and #C.series(c)==2)
reconciles()
for i=1,39 do now=now+86400;money(i) end
assert(summary().count==7 and #C.series(c)==7)
assert(#c.cashBook.daily==30 and #c.cashBook.rows==30)
C.cycle(c)
assert(summary().days==30 and summary().count==30 and #C.series(c)==10)
reconciles()
-- Timed clear confirmation applies only to this character.
local settings=c.cashReserve
click(4,6,"RightButton");now=now+11;click(4,6,"RightButton");assert(c.cashBook)
click(4,6,"RightButton")
assert(not c.cashBook and c.cashReserve==settings and c.money==balance and not summary().known)
money(10);assert(summary().known and summary().net==0)
money(-1);assert(summary().net==-1)
assert(not other.cashBook)
-- Coalescing keeps a single resulting delta and never sums quest values separately.
local pending={}
C_Timer={After=function(_,fn) pending[#pending+1]=fn end}
balance=balance+16;emit("PLAYER_MONEY");emit("QUEST_TURNED_IN",21)
balance=balance-8;emit("PLAYER_MONEY")
assert(summary().net==-1 and #pending==1)
table.remove(pending,1)()
assert(summary().net==7 and summary().categories.quest.income==8 and summary().count==2)
C_Timer=nil
-- A rollback cannot create a negative interval or invent a later gain.
now=now-3;money(20);now=now+4;money(15)
assert(summary().net==7 and summary().count==2)
assert(#C.series(nil)==0 and not C.summary(nil).known)
reconciles()
print("PASS - ledger, fresh wallet events, context, retention, local dates, session bins, reserve, pause and isolation")
""")
