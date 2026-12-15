"""Synthetic raid nights in Lua 5.1 with real Shopping, Raid Night, market and gear code."""
import ast
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="main"}
now=1900000
wallet=100000
date=os.date
function GetServerTime() return now end
function time() return now end
function GetMoney() return wallet end
function InCombatLockdown() return combat end
function issecretvalue(v) return v==secret and secret~=nil end
function ns.CurrentLanguage() return "enUS" end
function ns.Navigate(t,m) target={tab=t,m=m} end
function ns.VisitCharacter(k,t,m) target={key=k,tab=t,m=m} end
function CreateFrame() return {SetScript=function() end,RegisterEvent=function() end} end
""")
for name in ("LootData","BisData","Access","Goals","Gear","Catalog","Enchants","Upgrades","Planner",
             "Journey","Insights","QuestData","Navigation","Guide","GuidePages","Market","Fieldwork",
             "Pack","Training","Loadouts","Enhancements","SkillRoute","Transfers","BagAtlas","Shopping",
             "RaidNight","RaidPacking"):
    lua.execute((src / (name + ".lua")).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
local R,S=ns.RaidNight,ns.Shopping
function R.changed() end
function R.go(c,m) target={mode=m} end
local function player(name)
    return {name=name,realm="Test",class="PRIEST",faction="Alliance",level=60,bookProfile="Shadow|Pre-raid",
        bags={},bagAt=now,gear={{slot=15,id=101}},gearAt=now,bank={},bankAt=now,money=wallet}
end
local c,alt=player("Test"),player("Other")
ForeverAccountBookDB={characters={main=c,other=alt},ui={}}
local function mat(id,n) return {id=id,count=n,name="Item "..id} end
local function fresh()
    local n={id=now,zone="Hyjal Summit",started=now,tasks={}}
    R.packStart(c,n)
    return n
end
local function rows(n,mode)
    local rows,hint=R.packingRows(c,n,mode)
    assert(hint and #rows>0)
    for _,r in ipairs(rows) do assert(r.name and r.note and r.action and r.kind and r.value) end
    return rows
end
local function get(n,m,key)
    for _,r in ipairs(rows(n,m)) do
        if r.name==key or r.id==key then return r end
    end
    error("No match: "..key.." in "..m)
end
local function click(n,m,key,mouse) get(n,m,key).action(mouse or "LeftButton") end
local function set(n,s) local ok,msg=R.packInput(c,n,s);assert(ok,s.." "..msg) end

-- Snapshot a prior 3.2 character. Counts and equipment must be values, never mutable references.
assert(#R.packingRows(nil,nil,6)==0)
c.bags={mat(10,7),mat(10,5),mat(50,1)}
c.packingLists={[2]={{id=10,qty=9,name="Candles"}}}
local n=fresh()
for m=6,9 do rows(n,m) end
assert(n.pack.first.bags[10]==12 and n.pack.items[10].qty==9 and n.pack.items[13444])
assert(get(n,6,10).value=="12 / 9")
assert(not alt.raidNight and not c.shopping)
for _,s in ipairs({"", "0 12","-1 3","1 3 0 0","2 1 4x","6 99999 1","2147483648 2","1 0 6",
        "|Hquest:1|h[X]|h 3","1 3 /run","|Hitem:1|h[bad|Ticon:8|t]|h 1","|Hitem:2|h[X]|h -2"}) do
    assert(not R.packInput(c,n,s),s)
end
set(n,"|cffffffff|Hitem:10:0|h[Candles]|h|r 10 2")
assert(get(n,6,10).value=="10 + 2" and n.pack.items[10].name=="Candles")
assert(c.packingLists[2][1].qty==9 and not c.bookSupplies)
click(n,6,"Base target");click(n,6,"Extra reserve","RightButton")
assert(get(n,6,10).value=="11 + 1")
set(n,"10 0")
assert(n.pack.items[10].qty==9 and not c.raidNight.packing)
set(n,"#10 10 2")
now=now+120
wallet=95000
c.cashBook={rows={{at=now-130,delta=12000},{at=now-60,delta=3500},{at=now,delta=-8500,kind="merchant"}}}
c.durability=0.4
c.repairAt=now;c.repair=1200
c.bags={mat(10,6)}
c.gear={{slot=15,id=102}}
R.packUpdate(c,n);R.packUpdate(c,n);R.packStart(c,n)
assert(n.pack.first.bags[10]==12 and n.pack.last.bags[10]==6 and n.pack.net==-5000)
assert(get(n,6,10).note:find("Net %-6"))
assert(#n.tasks==1 and n.tasks[1].key=="gear:15" and n.tasks[1].phase=="Town")
assert(get(n,8,"Back").note:find("101") and get(n,8,"Back").note:find("102"))
assert(get(n,7,"Wallet activity").value==ns.Journey.money(8500))
assert(get(n,7,"Repair check").value==ns.Journey.money(1200))
assert(get(n,7,10).value=="Unknown")
ns.MarketObserve(c,{itemID=10},{{quantity=6,buyoutAmount=600,timeLeftSeconds=150,containsOwnerItem=false,containsAccountItem=false}})
assert(get(n,7,10).value==ns.Journey.money(600))
assert(get(n,7,"Replace net bag losses").value==ns.Journey.money(600))
print("PASS - new raid snapshot, net inventory, wallet, repair quotes, market loss estimates and inputs")

-- Six in bags with a total personal goal of twelve. Our existing shopping target must
-- rise by nine from three. Shopping will then show six to buy.
assert(S.input(c,"10 3"))
local button=get(n,6,"Raise Shopping target")
assert(button.value=="+9" and button.note:find("Short 6"))
button.action();button.action()
assert(S.snapshot(c).by[10].need==6 and c.shopping.manual[10].qty==12)
assert(get(n,6,"Review Shopping").value=="Open")
click(n,6,"Remind me next raid");click(n,6,"Remind me next raid")
assert(#n.tasks==2 and n.tasks[2].phase=="Next")
click(n,6,"Extra reserve")
assert(#n.tasks==2 and n.tasks[2].detail:find("13"))
click(n,6,"Extra reserve","RightButton")
assert(n.tasks[2].detail:find("12"))
assert(S.input(c,"10 0"))
ns.Pack.set(c,10,8,"Candles")
assert(get(n,6,"Raise Shopping target").value=="+4")
button=get(n,6,"Raise Shopping target")
c.bags={mat(10,12)}
button.action()
assert(not c.shopping.manual and get(n,6,"Review Shopping").value=="Open")
c.bags={mat(10,6)};c.bagAt=now-604800
assert(get(n,6,"Review Shopping").note:find("Refresh"))
c.bagAt=now;c.bankAt=now-604800;S.toggleBank(c)
assert(get(n,6,"Review Shopping").note:find("Refresh"))
c.bankAt=now;c.bank={mat(10,6)}
assert(get(n,6,"Review Shopping").value=="Open")
S.toggleBank(c)
c.shopping.pack=false
assert(get(n,6,"Review Shopping").note:find("disabled"))
c.shopping.pack=true
c.trade={book={Alchemy={rows={{name="Potion",key="q1",output=11,madeMin=1,mats={mat(10,2)}}},at=now}},plan={q1=2}}
click(n,6,"Raise Shopping target")
assert(S.snapshot(c).by[10].qty==16 and S.snapshot(c).by[10].need==10)
assert(not alt.shopping and c.shopping.manual[10].qty==4)
print("PASS - exact purchase gap, idempotent handoff, existing kits, planned crafts and stale scans")

-- Archived snapshots and sealed market observations must never drift with later runs.
R.packEnd(c,n);n.closed=now;n.liveStart=n.started
R.packUpdate(c,n)
assert(n.pack.frozen and not n.pack.first.bags[50] and n.pack.first.bags[10]==12)
assert(not R.packInput(c,n,"10 25"))
now=now+400
assert(get(n,7,10).value==ns.Journey.money(600))
local function prior(loss)
    return {zone=n.zone,liveStart=1,closed=now-1,pack={items={[10]={}},first={bags={[10]=100}},last={bags={[10]=100-loss}}}}
end
local history={prior(200),prior(80),prior(78),n,prior(15),prior(-5),prior(9),prior(12),prior(99)}
history[1].partial=true;history[2].zone="Other";history[3].liveStart=nil
R.book(c).history=history
local nextNight=fresh()
c.cashBook.rows={};c.repairAt=now;c.repair=nil
click(nextNight,7,"Hyjal Summit")
assert(get(nextNight,7,"Wallet activity").value==ns.Journey.money(8500))
assert(get(nextNight,7,"Repair check").value==ns.Journey.money(1200))
assert(get(nextNight,7,10).value==ns.Journey.money(600))
click(nextNight,7,"Hyjal Summit")
assert(get(nextNight,7,"Wallet activity").value==ns.Journey.money(0))
click(nextNight,6,10)
local trend=get(nextNight,6,"Suggested next pack")
assert(trend.value==11 and trend.note:find("5 matching"))
trend.action()
assert(nextNight.pack.items[10].qty==9 and nextNight.pack.items[10].reserve==2)
assert(n.pack.items[10].qty==10)
assert(get(nextNight,7,"Repair check").value=="Unknown")
print("PASS - five matching visits, median plus reserve, partial exclusions and immutable history")

-- Raid references do not replace an existing draft, target or active specialization.
c.bookSets={Night={name="Night",items={[15]={id=111}},phase="Custom"}}
c.bookProfile="Shadow|Pre-raid";c.loadout={untouched=true}
click(nextNight,8,"Raid outfit")
assert(c.raidNight.outfits[n.zone]=="Night" and get(nextNight,8,"Back").note:find("111"))
assert(not c.bookSet and c.bookProfile=="Shadow|Pre-raid" and c.loadout.untouched)
click(nextNight,8,"Back");assert(#nextNight.tasks==1)
click(nextNight,8,"Raid outfit")
assert(not c.raidNight.outfits[n.zone])
c.gear={{slot=15,id=106}};R.packUpdate(c,nextNight)
assert(#nextNight.tasks==2)
c.gear={{slot=15,id=102}};R.packUpdate(c,nextNight)
assert(#nextNight.tasks==1)
click(nextNight,6,"All supplies")
wallet=80000
combat=true;click(nextNight,6,"Update observations");combat=false
assert(nextNight.pack.net==0)
click(nextNight,6,"Update observations")
assert(nextNight.pack.net==-15000)
-- Accepting the cloak reminder must not duplicate it or remove it on the following scan.
c.gear={{slot=15,id=106}};R.packUpdate(c,nextNight)
click(nextNight,8,"Back");assert(#nextNight.tasks==2)
c.gear={{slot=15,id=102}};R.packUpdate(c,nextNight);assert(#nextNight.tasks==2)
alt.goals={{kind="item",id=278210,qty=1}}
alt.lockoutAt=now;alt.lockouts={{name="Hyjal Summit",reset=now+1200}}
assert(get(n,9,"Other").kind=="Saved")
assert(tonumber(get(n,9,"Other").value:match("^%d+"))>=1)
click(n,9,"Other")
assert(target.key=="other" and target.tab==124 and alt.dungeonChoice==n.zone)
alt.lockouts[1].reset=now-1
assert(get(n,9,"Other").kind=="Verify")
local unknown={zone="Custom raid"}
click(unknown,9,"Other");assert(target.tab==23)
assert(not alt.raidNight)
print("PASS - raid outfit references, changed slots, custom instance and alt lockout checks")

-- Respect wallet privacy and restricted client results. Never invent an old bag count.
c.cashPaused=true;R.packUpdate(c,nextNight)
assert(not nextNight.pack.net and not nextNight.pack.first.wallet and not nextNight.pack.last.wallet)
c.cashPaused=false;secret=wallet
c.bagAt=now-604800;c.gearAt=nil
local partial=fresh()
assert(not partial.pack.first.wallet and not partial.pack.first.gear and not partial.pack.first.bags)
secret=nil;c.bagAt=now;c.gearAt=now
R.packUpdate(c,partial)
assert(not partial.pack.net and get(partial,6,10).note:find("Net %?"))
assert(get(partial,8,"Equipment snapshot missing"))
for i=1,23 do set(partial,(1000+i).." 1") end
assert(not R.packInput(c,partial,"9999 2"))
set(partial,"1002 0");set(partial,"9999 2")
print("PASS - paused ledger, restricted wallet, unavailable equipment, stale baselines and bounded custom targets")
""")

# Walk the actual release entry points on a small frame, including a late-page
# selection and switching between the separate raid window and the main dashboard.
ui = ast.parse((Path(__file__).parent / "test_ui.py").read_text(encoding="utf8"))
mock = next(n.value for n in ast.walk(ui) if isinstance(n,ast.Constant)
            and isinstance(n.value,str) and "function emit(event," in n.value)
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(mock)
for module in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if module.endswith(".lua"):
        lua.execute((src / module).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
UIParent:SetSize(800,600)
emit("ADDON_LOADED","ForeverAccountBook")
emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local c=ns.Journey.player()
local R,cmd=ns.RaidNight,SlashCmdList.FOREVERACCOUNTBOOK
cmd("raid start Hyjal Summit")
local f=ForeverAccountBookRaidNight
assert(f and f:IsShown() and f:GetScale()<=800/900)
local function click(o,button)
    assert(o and o:visible())
    o:run("OnEnter");o:run("OnLeave");o:run("OnClick",button or "LeftButton")
end
local function locate(key)
    while f.page>1 do click(f.prev) end
    for i=1,f.pages do
        for _,b in ipairs(f.entries) do
            local r=b.record
            if r and (r.name==key or r.id==key) then return b end
        end
        if i<f.pages then click(f.next) end
    end
    error("Missing button "..key)
end
for i=1,12 do cmd("raid supply "..(5000+i).." 10 2") end
assert(f.mode==6 and R.active(c).pack.items[5001].reserve==2)
click(locate("All supplies"));click(locate(5012))
assert(f.page==1 and f.entries[2].record.id==5012)
click(locate("Raise Shopping target"))
assert(ns.Shopping.snapshot(c).by[5012].need==8)
assert(f.footer.txt:find("extra"))
click(locate("Remind me next raid"))
click(f.nav[15]);assert(locate("Restock Item #5012"))
click(f.nav[6]);click(locate("All supplies"));click(locate("Update observations"))
click(f.nav[7]);assert(locate("Wallet change"))
click(f.nav[8]);click(locate("Loadout lab"))
assert(not f:IsShown() and ForeverAccountBookWindow:IsShown())
cmd("raid alts");click(locate("Rowan Vale • Selected"))
assert(not f:IsShown() and ForeverAccountBookWindow:IsShown())
cmd("raid leave");click(locate("Archive Hyjal Summit"),"RightButton")
assert(not R.active(c) and R.book(c).history[1].pack.frozen)
cmd("raid costs");assert(locate("Wallet change"))
print("PASS - TOC-loaded Raid Night frame, pagination, shopping confirmation, errands, dashboard and archive")
""")
