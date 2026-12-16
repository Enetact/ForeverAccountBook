"""Render every mapped pickup, objective and turn-in in a synthetic log.

This covers missing fields and linked data, not in-game quest availability.
"""
import ast
from pathlib import Path

from lupa.lua51 import LuaRuntime

base = Path(__file__).resolve().parent
src = base.parent / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)


def fixture(file, marker):
    tree = ast.parse((base / file).read_text(encoding="utf8"))
    return next(x.value for x in ast.walk(tree) if isinstance(x, ast.Constant)
                and isinstance(x.value, str) and marker in x.value)


lua.execute(fixture("test_ui.py", "function emit(event,") +
            fixture("test_quest_analysis.py", "function UnitLevel()"))
for file in (src / "ForeverAccountBook.toc").read_text(encoding="utf8").splitlines():
    if file.endswith(".lua"):
        lua.execute((src / file).read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)

lua.execute("""
ForeverAccountBookDB={characters={},ui={},schema=1}
emit("ADDON_LOADED","ForeverAccountBook");emit("PLAYER_LOGIN");emit("PLAYER_ENTERING_WORLD")
local c=ns.Journey.player()
c.level=31;c.class="PRIEST";c.faction="Horde";c.raceToken="Troll";c.zone="Stonetalon Mountains"
c.active={};c.completed={};c.access={};c.lockouts={};c.coachMinutes=60
local Y,Q=ns.QuestAnalysis,ns.Guide
local ctx=Q.context(c,true)
local cases,links,gear,work=0,0,0,0
local stages={"Pick up","Objective","Turn in"}
for _,id in ipairs(ns.QuestIDs) do
    local q=ns.QuestIndex[id]
    local live={id=id,title=q.name,objectives={}}
    for i,o in ipairs(q.objectives or {}) do
        local line=o.line or i
        live.objectives[line]="[-] "..(o.name or "Object").." 0/"..(o.count or 1)
    end
    c.active[1]=live
    for _,stage in ipairs(stages) do
        ctx.live[id]=stage~="Pick up" and live or nil
        live.done=stage=="Turn in"
        local point=stage=="Pick up" and q.start or stage=="Turn in" and q.finish or stage=="Objective" and (q.objectives or {})[1]
        if point and point.map and point.x and point.y then
            local v={id=id,title=q.name,q=q,p=point,stage=stage,why="Test",xp=q.xp or 0,work=3,travel=1}
            local a={c=c,focus=1,plan={ctx=ctx,steps={v}}}
            local rows=Y.rows(a,7)
            assert(#rows>=4 and rows[1].note and rows[2].value=="Show map",id)
            for _,r in ipairs(rows) do
                assert(type(r.name)=="string" and type(r.note)=="string",id)
                if r.value=="See rewards" then gear=gear+1 end
                if r.name:find("Possible follow") then links=links+1 end
            end
            if stage=="Objective" then work=work+1 end
            cases=cases+1
        end
    end
    ctx.live[id]=nil
end
assert(#ns.issues==0,ns.issues[1] and ns.issues[1].message)
assert(cases>10000 and links>1000 and gear>1000 and work>1000)
print("Atlas records",#ns.QuestIDs,"mapped stage views",cases,"objective views",work,"possible links",links,"item panels",gear)
""")
