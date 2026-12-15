"""Raid postcards, pinned receipts, bingo cards, local social notes and seven-day summaries."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="player",Planner={},Navigate=function(t,m) nav=t*100+m end}
date=os.date
now=1797183546
function GetServerTime() return now end
function CreateFrame()
    return {RegisterEvent=function() end,SetScript=function() end}
end
hero={name="Hero",gear={},bags={}}
alt={name="Friend",gear={},bags={}}
idle={name="Other"}
ForeverAccountBookDB={characters={player=hero,alt=alt,idle=idle}}
secret={}
function issecretvalue(v) return v==secret end
function SendChatMessage() error("unexpected message") end
function SendAddonMessage() error("unexpected sync") end
function GetRaidRosterInfo() error("unexpected roster read") end
""")
for name in ("LootData", "BisData", "Gear", "Journey", "Social", "RaidNight", "RaidLoot", "RaidStories"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf-8-sig"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local R=ns.RaidNight
function R.go(c,m) assert(c==hero);dest=m end
function R.changed() end
ns.Encounters={item=function(c,id) assert(c==hero);focused=id end}
local b=R.book(hero)
local function night(id,at)
    return {zone="Hyjal Summit",id=id,started=at,receipts={},kills={},tasks={}}
end
local n=night(19,now-3600)
local function rows(m)
    local r,h=R.storyRows(hero,b.active,m)
    assert(#h<=76,h)
    for _,x in ipairs(r) do
        assert(type(x.name)=="string" and type(x.note)=="string")
        assert(type(x.value)=="string" and type(x.kind)=="string")
    end
    return r
end
local function find(mode,name,value)
    for _,x in ipairs(rows(mode)) do
        if (not name or x.name==name) and (not value or x.value==value) then return x end
    end
end
local function click(mode,name,value)
    local x=find(mode,name,value)
    assert(x and x.action,tostring(mode).." / "..tostring(name).." / "..tostring(value))
    x.action("LeftButton")
end
local function input(cmd,s) return R.storyInput(hero,b.active,cmd,s) end
for m=10,14 do rows(m) end
assert(not idle.raidNight and not hero.social)
assert(not input("quote","Missing"))
b.active=n
n.group=2
n.meeting="Entrance"
n.tasks={{title="Loan reminder",phase="Raid"},{title="Settled",phase="Raid",done=true}}
n.kills={Bandalar=now-2200,Later=now-1900}
assert(not input("quote",secret))
assert(input("quote","|cffff1234Fishing gear|r |Hitem:1|h[Photo]|h |Ttexture|t"))
assert(n.quote=="Fishing gear [Photo]")
assert(find(10,"Earliest saved night here"))
assert(find(10,"The story is yours"))
click(10,nil,"Cycle")
click(10,"Personal milestone")
click(10,"Personal milestone")
click(10,nil,"Pin memory")
assert(dest==11 and #b.pins==1 and b.pins[1].seal==2)
local original=b.pins[1]
assert(find(11,"Personal milestone","First raid upgrade"))
n.milestone=nil
assert(original.milestone==3)
assert(not R.storyInput(alt,nil,"story","Cross-character"))
assert(not R.storyInput(hero,night(13,now),"story","Wrong night"))
assert(not original.story)
local pressure=night(21,now)
b.active=pressure
assert(not R.storyInput(hero,pressure,"story","Stale selection"))
assert(not original.story)
b.active=n
n.quote="Edited"
n.group=4
n.kills.Bandalar=now
assert(original.quote=="Fishing gear [Photo]" and original.group==2)
assert(original.events[1].name=="Bandalar" and original.events[1].at==now-2200)
assert(input("story",string.rep("a",119).."é"))
assert(#original.story==119)
click(11,"All memories")
assert(not input("story","Needs selection"))
click(10,nil,"Open pin")
assert(#b.pins==1)
click(11,"All memories")
-- Two similar receipts must be selectable without guessing which copy was kept.
n.receipts={{id=278210,at=now-10},{id=278210,at=now-10,qty=2,boss="Bandalar"}}
R.itemStory(hero,n,278210)
assert(dest==11)
local matches={}
for _,v in ipairs(rows(11)) do if v.value=="Pin item" then matches[#matches+1]=v end end
assert(#matches==2)
matches[2].action()
assert(#b.pins==2 and b.pins[1].boss=="Bandalar" and b.pins[1].qty==2 and b.pins[1].slot==2)
click(11,nil,"Item history")
assert(focused==278210)
click(11,"All memories")
click(11,nil,"Pin item")
assert(#b.pins==3 and not b.pins[1].boss and not b.pins[1].qty)
n.receipts[1].boss="Later attribution"
assert(not b.pins[1].boss)
click(11,"All memories")
assert(not find(11,nil,"Pin item"))
click(11,nil,"Clear filter")
click(11,"Hyjal Summit","Collect")
assert(find(11,"Moonwake Bands","Receipts"))
click(11,"Moonwake Bands","Receipts")
assert(find(11,nil,"Clear filter"))
click(11,nil,"Clear filter")
-- Simulate a closed night and review its frozen quest state from the recap.
n.objectives={{name="My quest",state="Ready"}}
n.closed=now
b.history={n}
b.active=nil
click(13,nil,"Postcard")
assert(find(10,"My quest","Ready"))
click(10,nil,"Open pin")
assert(find(11,"Moment of the night").note=="Fishing gear [Photo]")
assert(not find(11,"My quest"))
click(11,"All memories")
b.history={}
assert(find(11,nil,"Postcard"))
click(11,nil,"Postcard")
assert(not find(11,"Original raid night"))
click(11,"Remove this memory")
click(11,"Keep this memory")
assert(#b.pins==3)
click(11,"Remove this memory")
click(11,nil,"Confirm")
assert(#b.pins==2 and n.kills.Bandalar==now)
b.active=night(20,now-100)
local active=b.active
for i=3,50 do b.pins[i]={night=-i,zone="Elsewhere",started=now} end
click(10,nil,"Pin memory")
assert(#b.pins==50 and ns.Planner.message:find("50 pins"))
-- Deterministic layout, local-only marks, every theme and every line.
assert(not input("bingo","not a code"))
assert(not input("bingo",string.rep("a",19)))
for _,theme in ipairs({"GUILD","FIRST","ALT","FEST","CRAFT","DRY","RAID"}) do
    local code=theme.."-12"
    assert(input("bingo",code:lower()))
    local card=R.bingo(active)
    local other=R.bingo({cardCode=code})
    local seen={}
    assert(card.code==code and card.marked==0 and card.lines==0)
    assert(card.squares[5].checked and card.squares[5].free)
    for i,x in ipairs(card.squares) do
        assert(not seen[x.label] and x.label==other.squares[i].label)
        seen[x.label]=true
    end
end
local card=R.bingo(active)
for _,x in ipairs(card.squares) do if not x.free then click(12,x.label) end end
assert(R.bingo(active).lines==8 and R.bingo(active).marked==8)
assert(input("bingo","RAID-12") and R.bingo(active).marked==8)
assert(input("bingo","GUILD-55"))
click(12,nil,"Cancel")
assert(R.bingo(active).marked==8)
assert(input("bingo","GUILD-55"))
click(12,nil,"Confirm")
assert(R.bingo(active).code=="GUILD-55" and R.bingo(active).marked==0)
click(12,nil,"Change")
assert(R.bingo(active).theme=="Holiday")
-- Handoff and thank-you notes do not start a roster history or send a whisper.
active.meeting=n.meeting
active.tasks=n.tasks
assert(find(14,"Loan reminder") and not find(14,"Settled"))
click(14,"Recent groups")
assert(nav==4504 and not hero.social)
for i=1,12 do assert(input("thanks","Thank "..i)) end
assert(not input("thanks","Overflow"))
click(14,"Thank 3")
click(14,"Remove completed note")
assert(#b.thanks==11)
hero.social={remember=true,favorites={{name="Fable",tag=3}},recent={
    {name="Fable",group="Raid",at=now},{name="Old",group="Raid",at=now-33*86400}}}
assert(find(14,"Recent groups").note:find("1 recent raid"))
assert(find(14,"Familiar faces").note:find("1 favorite"))
click(14,"Recent groups")
assert(nav==4403)
hero.social=nil
assert(not find(14,"Familiar faces"))
assert(not find(14,"Recent groups").note:find("1 recent"))
assert(#b.thanks==11)
-- Precisely one week, out-of-window and future records. No writes to other alts.
local a=R.book(alt)
a.history={night(1,now-7*86400),night(2,now-7*86400-1),night(3,now+1)}
a.history[1].pack={net=-50000}
a.history[1].loot={events={{rule="Main"},{held=true}},wishes={}}
assert(find(13,"Last 7 days  •  2 nights","1 win"))
assert(find(13,"Friend  •  1 night","-5g 00s 00c"))
alt.cashPaused=true
assert(find(13,"Friend  •  1 night","Unknown") and not idle.raidNight)
local function privacy(t)
    for _,x in pairs(t) do
        assert(x~="Fable" and x~="Old" and x~=secret)
        if type(x)=="table" then privacy(x) end
    end
end
privacy(b)
""")
print("PASS - raid postcards, rotation, receipt identity, museum, bingo, private handoffs and weekly recaps")
