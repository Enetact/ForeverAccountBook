"""Bag atlas views, using production Lua 5.1 inventory code and synthetic snapshots."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src=Path(__file__).resolve().parents[1]/"ForeverAccountBook"
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={key="player"};date=os.date;now=1797183546
function time() return now end
function CreateFrame() return {SetScript=function()end, RegisterEvent=function()end} end
function ns.Navigate(t,m) page={t,m} end
function ns.VisitCharacter(k,t,m) visited={k,t,m} end
function ns.FillInput(q) search=q end
""")
for name in ("Gear","Planner","Journey","BagAtlas"):
    lua.execute((src/(name+".lua")).read_text(encoding="utf8"),"ForeverAccountBook",lua.globals().ns)
lua.execute(r"""
local B=ns.BagAtlas
local function stack(bag,slot,id,n)
    return {id=id,slot=slot,bag=bag,name=id==101 and "Rune [Blue]" or "Token",link="item:"..id,count=n,quality=2}
end
local c={name="Scout",realm="A",gear={stack(nil,14,101,1)},gearAt=now,
    bags={stack(0,3,101,2),stack(1,2,101,4),stack(-2,1,202,1)},bagAt=now,
    bagLayout={{id=0,size=4,used=1},{id=1,size=3,used=1},{id=-2,size=2,keyring=true,used=1}},
    bagTotal=9,bagFree=6,keySlots=2,keysUsed=1,bank={stack(14,2,101,5),stack(12,1,1010,8)},
    bankLayout={{id=14,size=3,used=1},{id=12,size=2,used=1}},bankAt=now,bankTotal=5,bankFree=3}
c.bags[1].isBound=true
local alt={name="Scout",realm="B",bags={stack(1,4,101,3)},bank={stack(15,2,101,2)},gear={},
    bagAt=now,bankAt=now-604800,gearAt=now}
local worn={name="Worn",gear={stack(nil,13,101,1)}}
local empty={name="Empty"}
ForeverAccountBookDB={characters={player=c,alt=alt,worn=worn,empty=empty},ui={}}
-- Empty scans must not imply empty slots or ownership.
assert(#B.rows(empty,1)==0 and #B.rows(empty,2)==0)
assert(#B.rows(empty,3)==0 and #B.rows(empty,4)==0)
assert(B.summary(empty).total==0 and not B.summary(empty).item)
-- Complete layouts preserve sparse positions, the zero backpack ID and the keyring.
local bins,full=B.bins(c,1)
assert(full and #bins==3 and bins[1].id==0 and bins[1].used==1 and not bins[1].slots[1])
assert(bins[1].slots[3]==c.bags[1] and bins[3].name=="Keyring")
local rows=B.rows(c,1)
assert(#rows==9 and rows[1].first and rows[1].empty and not rows[1].action)
assert(rows[3].id==101 and rows[3].number==3 and rows[3].kind=="Backpack" and rows[3].extra:find("Bound"))
assert(rows[5].first and rows[6].bag==1 and rows[8].kind=="Keyring" and rows[9].empty)
assert(#B.rows(c,1," #101 ")==2 and #B.rows(c,1,"[BLUE]")==2)
assert(#B.rows(c,1,"#10")==0 and #B.rows(c,1,"empty slot")==0)
local bank=B.rows(c,2)
assert(#bank==5 and bank[2].kind=="Tab 1" and bank[2].bag==14 and bank[4].kind=="Tab 2")
assert(#B.rows(c,2,"101")==1 and #B.rows(c,2,"1010")==1)
B.filter(c,1,0)
assert(page[1]==111 and page[2]==1 and #B.rows(c,1)==4 and #B.rows(c,2)==5)
B.filter(c,2,12)
assert(page[2]==2 and #B.rows(c,2)==2 and B.summary(c,2).filter==12)
assert(#B.rows(c,1,"101")==1 and #B.rows(c,2,"101")==0)
B.filter(c,1,-2);assert(#B.rows(c,1)==2)
B.filter(c,1,999);assert(#B.rows(c,1)==9 and B.summary(c,1).filter==nil)
B.filter(c,2,nil)
-- Click a stack, combine counts by item ID across storage and owners, keep realms distinct.
rows[3].action("LeftButton")
local s=B.summary(c)
assert(s.item.id==101 and s.bags==6 and s.bank==5 and s.gear==1)
assert(s.total==18 and s.owners==3 and s.unknown==2 and s.stale==1)
assert(not s.marked and s.count==0 and B.rows(c,1)[6].selected)
local owners=B.rows(c,3)
assert(#owners==3 and owners[1].value==12 and owners[2].value==5 and owners[3].value==1)
assert(owners[1].kind=="Selected" and owners[2].name:find("B") and owners[3].note:find("Bank %?"))
B.filter(alt,1,822);B.filter(alt,2,912)
owners[2].action("LeftButton")
assert(visited[1]=="alt" and visited[2]==111 and visited[3]==1 and search=="#101")
assert(B.summary(alt).item.id==101 and B.summary(alt,1).filter==nil and B.summary(alt,2).filter==912)
owners[2].action("RightButton")
assert(visited[1]=="alt" and visited[2]==111 and visited[3]==2 and B.summary(alt,2).filter==nil)
owners[3].action("LeftButton")
assert(visited[1]=="worn" and visited[2]==3 and visited[3]==3)
-- Older scans retain occupied positions. Corrupt or mismatched layouts cannot invent space.
local old,info=B.rows(alt,1)
assert(#old==1 and old[1].number==4 and info:find("Occupied"))
assert(#B.rows(alt,2)==1 and B.rows(alt,2)[1].number==2)
local broken={bagTotal=4,bagLayout={{id=0,size=4}},bags={stack(0,3,10,1),stack(0,3,11,1)}}
local function fallback()
    local _,ok=B.bins(broken,1)
    assert(not ok and #B.rows(broken,1)==#broken.bags)
end
fallback()
broken.bags[2].slot=5;fallback()
broken.bags[2].slot=4;broken.bagTotal=7;fallback()
broken.bagLayout={{id=0,size=4},{id=0,size=3}};fallback()
-- Watches are per character and per item, survive disappearance and never mutate a stored stack.
rows[3].action("RightButton")
assert(B.summary(c).marked and B.summary(c).count==1 and #B.rows(alt,4)==0)
assert(B.rows(c,1)[6].watched and B.rows(c,4)[1].value==18)
rows[6].action("RightButton");assert(#B.rows(c,4)==0)
B.mark(c,{id=787878,name="Missing"})
assert(B.rows(c,4)[1].value==0)
B.rows(c,4)[1].action("LeftButton")
assert(page[1]==111 and page[2]==3 and #B.rows(c,3)==0)
B.rows(c,4)[1].action("RightButton");assert(#B.rows(c,4)==0)
for id=1,37 do B.mark(c,{id=id,name="Watch "..id}) end
assert(#B.rows(c,4)==36 and B.rows(c,4)[1].id==36)
B.rows(c,4)[1].action("RightButton");B.mark(c,{id=37})
assert(#B.rows(c,4)==36 and B.rows(c,4)[1].id==37)
assert(c.bags[1].count==2 and c.bags[2].count==4 and c.bank[1].count==5)
-- General bag capacity excludes empty keyring positions.
assert(B.summary(c).bagFree==5 and B.summary(c).bankFree==3)
broken.bagTotal=4;broken.bagLayout={{id=0,size=4}}
broken.bags[2].slot=2.5;fallback()
broken.bags[2].slot="2";fallback()
local single={bags={{id=111,name="Legacy item"}}}
assert(B.rows(single,1)[1].value==1)
print("PASS - bag atlas sparse layouts, legacy records, filters, keyring, owners, watches and unscanned alts")
""")
