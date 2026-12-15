"""Raid loot decisions in Lua 5.1 with the shipped raid atlas and gear evaluator."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="self"}
date=os.date
function time() return 1797183546 end
function ns.CurrentLanguage() return "enUS" end
function ns.Navigate(t,m) target={t,m} end
function ns.FillInput(s) input=s end
function CreateFrame() return {RegisterEvent=function() end,SetScript=function() end} end
function InCombatLockdown() return combat end
function issecretvalue(v) return v=="hidden" end
function RollOnLoot() error("roll attempted") end
function SendChatMessage() error("chat attempted") end
function EquipItemByName() error("equip attempted") end
""")
for name in ("LootData","BisData","Rewards","Access","Goals","Gear","Catalog","Enchants","Sources",
             "Upgrades","Planner","Journey","Insights","Navigation","Guide","Market","Encounters",
             "MapData","DungeonMaps","Pack","RaidNight","RaidLoot","RaidStories"):
    lua.execute((src / (name + ".lua")).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)

lua.execute(r"""
local R=ns.RaidNight
local bands,robe,wand=278210,278236,278226
local c={name="Player",class="PRIEST",faction="Alliance",raceToken="Human",level=60,
    talents={points={0,10,41},tree=3},bookProfile="Holy|Pre-raid",zone="Mount Hyjal",bags={},active={},
    gear={{id=990001,name="Worn bracers",link="item:990001:999",slot=9,level=30,stats={int=6,spi=3},
        invType="INVTYPE_WRIST",classID=4,subClassID=1}},
    bookSets={Travel={items={[9]={id=990001}}}},bookFav={[robe]=true},goals={{kind="item",id=wand}},
    completed={},loadout={untouched=true}}
local alt={name="Alt",class="MAGE",level=60}
ForeverAccountBookDB={characters={self=c,other=alt},ui={}}
function R.go(ch,m) assert(ch==c);jump=m end
function R.changed() changed=true end
function R.packStart() end
assert(R.start(c,"Hyjal Summit"))
local n=R.active(c)
local function rows(m)
    local a,h=R.lootRows(c,n,m)
    assert(h and #a>0)
    for _,r in ipairs(a) do
        assert(r.name and r.note and r.kind and r.value and r.icon and r.extra,"incomplete row")
    end
    return a
end
local function get(m,key,what)
    for _,r in ipairs(rows(m)) do if r[what or "name"]==key then return r end end
    error("Missing "..tostring(key).." in mode "..m)
end
local function click(k,m,field,mouse)
    local r=get(m or 3,k,field)
    assert(r.action,k)
    r.action(mouse or "LeftButton")
end
local function pin(id) click(id,4,"id","RightButton") end
local function pick(id) click(id,4,"id");assert(n.loot.id==id and jump==3) end
assert(not R.allowance(n) and R.winCount(n)==0 and not R.allowance(nil) and R.winCount(nil)==0)
assert(#R.lootRows(c,nil,3)==0)
assert(#rows(4)>100 and #rows(5)==1 and not n.loot)
click("Choose a drop");assert(jump==4)
click("Browse by source",4);click("Bandalar",4)
local scoped=rows(4)
assert(#scoped>4 and #scoped<30 and get(4,bands,"id"))
for _,r in ipairs(scoped) do assert(r.id~=wand) end
click("All wishes and drops",4)
assert(get(4,wand,"id"))
for _,bad in ipairs({"","hidden","1 2","0","-2","2147483648","item:1|h","|Hitem:123abc|h[Bad]|h",
    "name |Hitem:123|h[Ignore]|h","|Hspell:278210|h[Ignore]|h",string.rep("5",1025)}) do
    assert(not R.lootInput(c,n,bad) and not n.loot)
end
assert(R.lootInput(c,n,"|cffa335ee|Hitem:278210:0:0|h[Untrusted name]|h|r"))
assert(get(3,bands,"id").name=="Moonwake Bands")
pin(robe);pin(bands);pin(wand)
pick(wand);click("Raise priority")
assert(n.loot.wishes[2].id==wand)
click("Raise priority",3,nil,"RightButton")
assert(n.loot.wishes[1].id==wand)
pick(bands)
click("Personal soft reserve")
assert(n.loot.wishes[3].reserved)
assert(get(3,"Other wish #1","kind").id==wand and get(3,"Other wish #2","kind").id==robe)
click("Main-spec limit");assert(R.allowance(n)==1)
assert(get(3,"Record a win").note:find("last main"))
click("Save my win");assert(R.allowance(n)==1 and R.winCount(n)==0 and #n.tasks==0)
click("Saved win",3,"value");assert(#n.loot.events==0)
local action=get(3,"Record a win").action
action();action()
assert(R.allowance(n)==0 and R.winCount(n)==1 and #n.tasks==1)
assert(n.tasks[1].phase=="Town" and n.loot.events[1].reserved)
n.receipts={{id=bands},{id=bands},{id=990190}}
assert(get(4,990190,"id").kind=="Receipt")
assert(R.winCount(n)==1 and R.allowance(n)==0)
assert(get(3,2,"eventUID").value=="Main  •  SR")
click(2,3,"eventUID")
assert(R.allowance(n)==1 and R.winCount(n)==1)
assert(get(3,2,"eventUID").value=="Off-spec  •  SR")
click(2,3,"eventUID")
assert(n.loot.events[1].rule=="Exempt" and R.allowance(n)==1)
click("Record another copy")
assert(R.winCount(n)==2 and R.allowance(n)==0 and #n.tasks==2)
local undo=get(3,"Undo win #3").action
n.tasks[1].edited=true
undo();undo()
assert(R.allowance(n)==1 and #n.tasks==1 and R.winCount(n)==1)
click("Undo win #2")
assert(#n.tasks==1 and n.tasks[1].edited and R.winCount(n)==0)
click("Rule for this item");click("Record a win")
assert(R.allowance(n)==1 and R.winCount(n)==1 and n.loot.events[1].rule=="Off-spec")
click("Main-spec limit",3,nil,"RightButton")
assert(R.allowance(n)==nil)
click("Compare",3,"value");assert(jump==5)
local primary=get(5,"Shadow","profile")
local second=get(5,"Holy","profile")
assert(primary.kind=="Active" and primary.gain and second.gain and primary.gain~=second.gain)
assert(get(5,"Saved set check").note=="Travel")
click("Travel",5)
assert(get(5,"Travel").kind=="Below minimum" and get(5,"Travel").value=="Keep 1")
click("Travel",5);assert(get(5,"Travel").kind=="Personal tag")
assert(get(5,"Service","kind").value=="Ask enchanter")
assert(get(5,"Inventory").note:find("bank ?",1,true))
click("Inventory",5);assert(target[1]==69 and input==tostring(bands))
click("Item memories",5);assert(jump==11)
click("Item history",5);assert(target[1]==75 and target[2]==4)
click("Currently worn",5);assert(target[1]==14)
click("Holy",5,"profile");assert(get(5,"Discipline","profile"))
click("Bandalar",5)
local d,b=ns.DungeonMap.selection(c)
assert(d.name=="Hyjal Summit" and b.name=="Bandalar")
assert(c.bookProfile=="Holy|Pre-raid" and c.talents.tree==3 and c.loadout.untouched)
assert(c.bookFav[robe] and #c.goals==1 and c.goals[1].id==wand and not c.shopping)
c.talents={tree=2,points={0,51,0}}
assert(get(5,"Holy","profile").kind=="Active")
local savedGear=c.gear;c.gear=nil
assert(not get(5,"Holy","profile").gain)
c.gear=savedGear
assert(R.lootInput(c,n,"#278236"))
local offers=ns.EnchantRows(c,5,{{id=robe,slot=5}},true)
for _,offer in ipairs(offers) do
    if offer.id then
        local sample={at=time()-1,expires=time()+100,count=2,price=23000}
        c.market={items={[offer.id]={samples={sample}}}}
        assert(get(5,"Item","kind").value=="2g 30s 00c")
        sample.expires=time()
        assert(get(5,"Item","kind").value=="Stale")
        break
    end
end
assert(c.market,"Expected at least one kit")
assert(R.lootInput(c,n,"item:278519"))
assert(get(5,"Currently worn").kind=="Ring 1")
click("Currently worn",5);assert(get(5,"Currently worn").kind=="Ring 2")
n.kills["Bandalar"]=true
table.insert(d.bosses,{name="Additional source",items={{id=bands,name="Moonwake Bands"}}})
local count=0
for _,r in ipairs(rows(4)) do if r.id==bands then count=count+1 end end
assert(count==1)
pick(bands)
assert(get(5,"Additional source").kind=="Unknown" and get(5,"Bandalar").kind=="Seen")
n.reported["Additional source"]=true
assert(get(5,"Additional source").kind=="Reported")
table.remove(d.bosses)
combat=true
local before=R.winCount(n)
click("Personal note",3,"kind")
assert(not R.lootInput(c,n,"99") and R.winCount(n)==before)
combat=false
ns.key="other"
click("Personal note",3,"kind");assert(R.winCount(n)==before and not alt.raidNight)
ns.key="self"
assert(R.lootInput(c,n,"990190"))
assert(get(5,"Unknown slot","kind") and not get(5,"Holy","profile").gain)
n.zone="Custom";assert(#rows(4)>0 and #rows(5)>0)
for i=1,64 do
    assert(R.lootInput(c,n,tostring(800000+i)))
    click("Pin for tonight");click("Record a win")
end
assert(#n.loot.events==60 and #n.loot.wishes==24 and #n.tasks==24)
assert(not c.shopping and c.loadout.untouched and #n.receipts==3)

-- Sweep each atlas entry once, rotating across all supported classes. A
-- missing score is valid for ineligible gear. Every source must still open.
n.receipts={}
c.gear={};c.talents=nil;c.bookProfile=nil;c.bookSets=nil;c.goals=nil;c.bookFav=nil
local classes={}
for class in pairs(ns.BisData) do classes[#classes+1]=class end
table.sort(classes)
local tested,compared=0,0
for _,raid in ipairs(ns.LootData) do
    if raid.raid then
        n.zone=raid.name;n.loot=nil
        click("Browse by source",4)
        for _,boss in ipairs(raid.bosses) do
            click(boss.name,4)
            local list=rows(4)
            for _,r in ipairs(list) do
                if r.id then
                    c.class=classes[tested%#classes+1]
                    tested=tested+1
                    r.action("LeftButton")
                    local scores=rows(5)
                    assert(scores[1].id==r.id)
                    local count=0
                    for _,v in ipairs(scores) do
                        if v.gain then assert(math.abs(v.gain)<100000);count=count+1 end
                    end
                    if count==2 then compared=compared+1 end
                end
            end
            click("Change",4,"value")
        end
        click("All wishes and drops",4)
    end
end
assert(tested>=290 and compared>0 and #classes>=9)
""")
print("Raid loot rules, receipt isolation, priorities, gear comparison, maps and undo passed.")
