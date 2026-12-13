"""Offline Lua 5.1 journal tests. No installed client files are required."""
import sys
from pathlib import Path
root = Path(__file__).resolve().parent.parent
from lupa.lua51 import LuaRuntime

src = root / 'ForeverAccountBook'
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("ns={}; date=function(fmt, when) return os.date('!'..fmt,when) end")
lua.compile((src / 'History.lua').read_text(encoding='utf8'))(src.name,lua.globals().ns)
lua.execute(r"""
local now = 1700000000
local a={level=29, money=54321,reals=10,completed={17,18},
         gear={{slot=16,id=1,name="Old"}},
         reps={{name="Village",standing="Neutral",value=2999}},
         skills={{name="Skill",rank=58,max=75}},bags={{name="Never copy"}}}
local b={level=4}
assert(#ns.History(a)==0)
local function record()
    ns.Record(a,now)
    now=now+1
end
record()
assert(a.history.bags==nil and #a.history.events==0)
local rows=ns.History(a)
assert(#rows==1 and rows[1].value=="5g 43s 21c" and rows[1].note:match("Reals 0"))
for i=1,100 do record() end
assert(#ns.History(a)==1)
ns.Record(b,now)
assert(#ns.History(b)==1 and ns.History(b)[1].note:find("Reals ?",1,true))
assert(ns.History(b)[1].value=="?")
a.money=44301
a.reals=0
a.level=30
a.completed={17,18,24}
a.gear={{slot=16,id=2,name=string.rep("魔",40)}}
a.reps={{name="Village",standing="Friendly",value=5}}
a.skills={{name="Skill",rank=59,max=75}}
record()
rows=ns.History(a)
assert(#rows==5)
assert(rows[1].kind=="Daily")
assert(rows[1].note:find("-1g 0s 20c",1,true))
assert(rows[1].note:find("Reals -10",1,true))
assert(rows[1].note:find("Levels +1",1,true))
assert(rows[1].note:find("Quests +1",1,true))
assert(rows[2].kind=="Reputation" and rows[2].value=="Friendly")
assert(rows[3].kind=="Skill" and rows[3].value=="+1")
assert(rows[4].kind=="Gear" and rows[4].name==string.rep("魔",12).."...")
assert(rows[5].kind=="Level")
for i=60,75 do a.skills[1].rank=i; record() end
a.skills[1].max=150
record()
rows=ns.History(a)
assert(#rows==5 and rows[1].kind=="Skill" and rows[1].value=="+17")
assert(rows[1].note:find("75 to 150",1,true))
a.gear={}
record()
a.gear={{slot=16,id=1,name="Old"}}
record()
assert(#ns.History(a)==4)
now=now+86400
a.money=54301
a.reals=15
a.completed={17,18,24,32}
record()
rows=ns.History(a)
assert(rows[1].kind=="Daily" and rows[1].note:find("Reals +15",1,true))
assert(rows[1].note:find("+1g 0s 0c",1,true))
assert(rows[1].note:find("Quests +1",1,true))
assert(#a.history.days==2 and a.history.days[1].last.reals==0)
for day=1,110 do
    now=now+86400
    a.money=day*100
    a.skills[1].rank=75+day
    record()
end
assert(#a.history.days==30 and #a.history.events==60)
rows=ns.History(a)
assert(#rows==90 and rows[1].kind=="Daily" and rows[1].value=="1g 10s 0c")
assert(#ns.History(b)==1)
for _, row in ipairs(rows) do
    assert(type(row.name)=="string" and #row.name<42)
    assert(type(row.note)=="string" and #row.note<85)
    assert(type(row.value)=="string" and #row.value<18)
    assert(type(row.kind)=="string")
end
""")
print("PASS - Lua 5.1 journal isolation, daily balances and deltas, changes, deduplication, ordering, limits, UTF-8")
