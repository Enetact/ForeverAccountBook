"""Exercise Forever AccountBook access records in Lua 5.1 without a WoW client."""

import sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
src = root / "ForeverAccountBook"

from lupa.lua51 import LuaRuntime


def test_access():
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute("ns={}")
    lua.execute((src / "Access.lua").read_text(encoding="utf-8-sig"), "ForeverAccountBook", lua.globals().ns)
    lua.execute("""
local function get(c, row)
    local t = ns.Access(c)
    assert(#t==17)
    for _, data in ipairs(t) do
        assert(data.name and data.status and data.detail and data.kind)
        assert(data.progress==nil or data.progress >= 0 and data.progress <= 1)
    end
    return t[row or 1]
end
assert(get({}).status == 'Check faction')
assert(get({faction='Horde'}).status == 'Unknown')
local h={faction='Horde',completed={},bags={},gear={}}
assert(get(h).status=='0/15 quests')
assert(get(h).detail:match('Blood and Thunder'))
h.completed={98325}
assert(get(h).detail:match('Warlord'))
h.active={{id=4903,title='LBRS',done=false}}
assert(get(h).status=='Active')
h.active[1].done=true
assert(get(h).status=='Turn in' and get(h).detail=='LBRS')
h.bags={{id=16309}}
assert(get(h).status=='Attuned')
h.bags={};h.gear={{id=16309}}
assert(get(h).status=='Attuned')
h.gear={};h.bank={{id=16309}}
assert(get(h).status=='Bank record')
h.bank={};h.completed={6602}
assert(get(h).status=='Quest done')
local a={faction='Alliance',completed={},bags={{id=7146}},gear={}}
assert(get(a).status=='0/16 quests')
assert(get(a).detail:match('Dragonkin'))
assert(get(a,3).status=='Carried')
assert(get(a,2).detail:match('Alarming'))
a.completed={92432}
assert(get(a,2).status=='Check key')
a.bags={{id=277507}}
assert(get(a,2).status=='Carried')
a.bags={{id=277172},{id=277175},{id=277174}}
a.bank={{id=277172},{id=277178},{id=277179}}
assert(get(a,15).status=='5/5 seen')
a.bags={{id=277154}}
assert(get(a,15).status=='Gem found')
a.bags={{id=277136}}
assert(get(a,15).status=='Carried')
a.completed=nil
C_QuestLog={IsQuestFlaggedCompleted=function(id) return id==6502 end}
assert(get(a).status=='Quest done')
C_QuestLog={IsQuestFlaggedCompleted=function(id) error('not available') end}
assert(get(a).status=='Unknown')

-- Check each item separately so an ID assigned to the wrong door fails.
local items = {16309,277507,7146,6893,7733,267089,9240,17191,11000,11140,18249,12344,13704,12382,277136}
for row, item in ipairs(items) do
    local c = {faction='Alliance', completed={}, bags={{id=item}}}
    local result = get(c, row)
    assert(result.status == (row==1 and 'Attuned' or 'Carried') and result.progress == 1)
    c.bags, c.bank = {}, {{id=item}}
    assert(get(c, row).status == 'Bank record')
end
for row=16,17 do
    local result = get({}, row)
    assert(result.kind == 'Raid entry' and result.status == 'No attune')
end
""")


if __name__ == "__main__":
    test_access()
    print("Lua 5.1 access fixtures passed for all 17 entries.")
