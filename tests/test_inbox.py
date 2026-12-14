"""Journal delivery, retention and quiet hours using Lua 5.1 and a simulated local clock."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
local midnight=20000*86400+6*3600
function at(h,m,s) return midnight+h*3600+(m or 0)*60+(s or 0) end
-- Simulate a client clock six hours behind UTC regardless of the test machine's locale.
function date(fmt,t) return os.date("!"..fmt,t-21600) end
now=at(12)
function GetServerTime() return now end
function InCombatLockdown() return combat end
function CreateFrame() return {SetScript=function() end,RegisterEvent=function() end} end
function SendChatMessage() error("No message sends expected") end
SOUNDKIT={IG_MAINMENU_OPTION_CHECKBOX_ON=88}
sounds,flashes,lines=0,0,0
function PlaySound(id) assert(id==88);sounds=sounds+1 end
local report=print
function print(text)
    assert(text:find("AccountBook",1,true))
    lines=lines+1
end
function pass(msg) report("PASS - "..msg) end
ns={key="me",Explore={}}
function ns.Toast(kind,note) flashes=flashes+1;lastToast=note end
function ns.Explore.menu(title,entries) menu=entries end
function ns.Navigate(t,m) page=t;mode=m end
function ns.PageName(n) return "Page "..n end
function ns.PageIcon(n) return n end
function ns.ApplyOptions() end
main={name="Main"};alt={name="Alt"}
ForeverAccountBookDB={characters={me=main,other=alt},ui={}}
""")
for name in ("Gear","Planner","Journey","Insights","Inbox"):
    lua.execute((src / (name + ".lua")).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
local A,J=ns.Inbox,ns.Journey
local function row(rows,name)
    for _,r in ipairs(rows) do if r.name==name then return r end end
    error(name.." not found")
end
local function opt(name,button) row(A.rows(main,4),name).action(button or "LeftButton") end
local function pref(name) row(ns.Insights.rows(main,34,2),name).action() end
local function category(name,button) row(A.rows(main,3),name).action(button or "LeftButton") end
local function notify(kind,note,key) J.notify(kind,note,key);J.flush() end
for m=1,4 do
    local rows,info,empty=A.rows(main,m)
    assert(info and (#rows>0 or empty))
end
assert(not main.noticeInbox and not main.noticePrefs and not alt.noticeInbox)
assert(#A.rows(main,3)==#J.types and #J.types==14)
assert(A.summary(main).delivery=="Toast" and not A.summary(main).quiet)
A.capture(main,"Other","Unexpected",now)
A.capture(main,"Gear",false,now)
A.capture(main,"Gear","Unknown timestamp",false)
A.capture(nil,"Gear","No character",now)
assert(not main.noticeInbox)
pref("Sound")
notify("Gear","Bag item","bag-item")
assert(flashes==1 and sounds==1 and lines==0 and A.summary(main).unread==1)
local first=A.rows(main,1)[1]
assert(first.target=="Page 96" and first.unread)
first.action("RightButton")
assert(A.summary(main).unread==0 and #A.rows(main,1)==0)
A.rows(main,2)[1].action("RightButton")
assert(A.summary(main).unread==1)
first.action("LeftButton")
assert(page==96 and mode==1 and A.summary(main).unread==0)
-- Reminder deduplication happens before history coalescing.
now=now+100
notify("Gear","Bag item","bag-item")
assert(main.noticeInbox[1].count==1 and flashes==1)
pref("Repeat reminders")
notify("Gear","Bag item","bag-item")
assert(main.noticeInbox[1].count==2 and flashes==2 and A.summary(main).unread==1)
now=now+59
notify("Gear","Bag item","bag-item")
assert(main.noticeInbox[1].count==2)
now=now+1
notify("Gear","Bag item","bag-item")
assert(main.noticeInbox[1].count==3 and flashes==3)
now=now+300
notify("Gear","Bag item")
assert(main.noticeInbox[1].count==4 and #main.noticeInbox==1)
now=now+301
notify("Gear","Bag item")
notify("Bags","Bag item")
assert(#main.noticeInbox==3 and main.noticeInbox[1].kind=="Bags")
A.mark(main)
assert(#A.rows(main,1)==0 and #A.rows(main,2)==3)
notify("Timer","Time budget reached. Open /fabook timer")
A.rows(main,1)[1].action()
assert(page==90)
notify("Timer","Two ready   /fabook calendar")
A.rows(main,1)[1].action()
assert(page==99)
pass("Journal categories, deduplication, five-minute grouping, read state and timer destinations")

-- Account preferences are enforced before the journal or saved Inbox receives an event.
local before=A.summary(main).total
local soundBefore=sounds
pref("Delivery");assert(A.summary(main).delivery=="Chat")
notify("Goal","Tracked item")
assert(lines==1 and sounds==soundBefore+1)
pref("Delivery");assert(A.summary(main).delivery=="Journal")
local flashBefore=flashes
notify("Goal","Tracked item two")
assert(lines==1 and flashes==flashBefore)
pref("Delivery");assert(A.summary(main).delivery=="Off")
soundBefore=sounds
local notices=#J.notices
notify("Goal","Disabled")
assert(A.summary(main).total==before+2 and #J.notices==notices and sounds==soundBefore)
category("Goal");assert(page==34 and mode==2 and not main.noticePrefs)
pref("Delivery");pref("Gear")
notify("Gear","Account mute")
assert(A.summary(main).total==before+2 and row(A.rows(main,3),"Gear").value=="Account off")
ns.key="other";notify("Gear","Account mute")
assert(not alt.noticeInbox)
ns.key="me";pref("Gear")
category("Gear")
assert(A.silent(main,"Gear",now) and not A.silent(alt,"Gear",now))
notify("Gear","Saved quietly")
assert(A.summary(main).total==before+3 and flashes==flashBefore and sounds==soundBefore)
assert(row(A.rows(main,3),"Gear").value=="Quiet")
category("Gear","RightButton")
assert(page==96 and A.silent(main,"Gear",now))
ns.key="other";notify("Gear","On alt");ns.key="me"
assert(alt.noticeInbox[1].note=="On alt" and flashes==flashBefore+1 and sounds==soundBefore+1)
category("Gear")
assert(not A.silent(main,"Gear",now))
opt("Keep recent notices")
local total=A.summary(main).total
notify("Gear","Toast only")
assert(A.summary(main).total==total and lastToast=="Toast only" and J.notices[1].note=="Toast only")
opt("Keep recent notices")
opt("Account preferences");assert(page==34 and mode==2)
pass("Account delivery and mutes, independent character silence, journal history and recording controls")

opt("Quiet hours")
assert(A.summary(main).label=="22:00 - 08:00")
assert(not A.quiet(main,at(21,59,59)) and A.quiet(main,at(22)))
assert(A.quiet(main,at(23,59,59)) and A.quiet(main,at(0)))
assert(A.quiet(main,at(7,59,59)) and not A.quiet(main,at(8)))
assert(not A.quiet(alt,at(23)))
-- Start 22 -> 23 -> 00 -> 01. Resume advances past the start to avoid equal hours.
opt("Start quiet hours");opt("Start quiet hours");opt("Start quiet hours")
assert(A.quiet(main,at(1)) and not A.quiet(main,at(0,59,59)) and not A.quiet(main,at(8)))
for i=1,7 do opt("Resume notices","RightButton") end
assert(main.noticePrefs.endHour==0)
opt("Resume notices")
assert(main.noticePrefs.endHour==2 and A.quiet(main,at(1,59)) and not A.quiet(main,at(2)))
opt("Start quiet hours")
assert(main.noticePrefs.startHour==3)
opt("Start quiet hours","RightButton")
assert(main.noticePrefs.startHour==1)
now=at(1,30)
A.snooze(main,15)
assert(A.summary(main).paused==at(1,45) and A.summary(main).label=="Until 01:45")
now=at(1,45)
assert(not A.summary(main).paused and A.summary(main).quiet)
opt("Quiet hours");assert(not A.summary(main).quiet)
opt("Temporary pause")
assert(A.summary(main).paused==now+3600 and A.quiet(main,now+3599) and not A.quiet(main,now+3600))
opt("Temporary pause");assert(not A.summary(main).quiet)
now=at(16)
combat=true
J.notify("Level","Queued before pause")
J.flush();assert(#J.pending==1)
A.snooze(main,30)
combat=false;flashBefore=flashes;soundBefore=sounds
J.flush();assert(#J.pending==0 and flashes==flashBefore and sounds==soundBefore)
notify("Gear","While paused")
assert(#J.pending==0 and main.noticeInbox[1].note=="While paused")
now=now+1800
J.flush()
assert(flashes==flashBefore and sounds==soundBefore and not A.summary(main).quiet)
notify("Gear","After pause")
assert(flashes==flashBefore+1 and sounds==soundBefore+1)
pass("Local overnight and daytime schedules, boundary minutes, temporary quiet, combat queue recheck and no replay")

for i=1,100 do
    now=now+1
    J.notify(J.types[1+(i-1)%#J.types],"Event "..i)
end
assert(#J.pending==6 and #J.notices==30)
assert(A.summary(main).total==80 and A.summary(main).unread==80)
assert(main.noticeInbox[1].note=="Event 100" and main.noticeInbox[80].note=="Event 21")
for _,kind in ipairs(J.types) do assert(row(A.rows(main,3),kind).kind~="0 unread") end
A.mark(main)
assert(A.summary(main).unread==0 and A.summary(alt).unread==1)
opt("Clear saved history")
assert(menu and #menu==2);menu[1].fn()
assert(#main.noticeInbox==80)
opt("Clear saved history");menu[2].fn()
assert(not main.noticeInbox and #alt.noticeInbox==1 and main.noticePrefs and #J.notices==30)
pass("Bounded 80-entry history, all categories, mark-all and confirmed character-only clearing")
""")

# The onscreen companion has a separate queue after Journal delivery.
lua.execute((src / "Workbench.lua").read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
local toast
local function noop() end
function CreateFrame()
    return {SetSize=noop,SetFrameStrata=noop,SetPoint=noop,RegisterEvent=noop,
        Show=function(self) self.on=true end, Hide=function(self) self.on=false end,
        IsShown=function(self) return self.on end,
        SetScript=function(self,k,f) self[k]=f;if k=="OnUpdate" then toast=self end end}
end
ns.InstallCompanion({box=noop,label=function()
    return {SetText=function(self,s) self.text=s end}
end})
local J,A=ns.Journey,ns.Inbox
J.pending={}
main.noticePrefs={schedule=true}
now=at(21,59,59)
J.notify("Gear","First")
J.notify("Bags","Second")
J.flush()
assert(toast:IsShown() and toast.note.text=="First")
now=at(22)
toast:OnUpdate(1)
assert(not toast:IsShown() and A.summary(main).unread==2)
now=at(32)
J.notify("Goal","Third")
J.notify("Bags","Skip this one")
J.notify("Level","Next visible")
J.flush()
assert(toast.note.text=="Third")
main.noticePrefs.silent={Bags=true}
toast:OnUpdate(6)
assert(toast:IsShown() and toast.note.text=="Next visible")
J.notify("Gear","Waiting")
J.flush()
A.snooze(main,15)
toast:OnUpdate(.1)
assert(not toast:IsShown())
A.snooze(main,nil)
J.notify("Quest","After quiet")
J.flush()
assert(toast.note.text=="After quiet")
J.opts().notices="Off"
toast:OnUpdate(.1)
assert(not toast:IsShown())
pass("Visible and queued popups honor quiet hours, muted categories, temporary pauses and account delivery")
""")
