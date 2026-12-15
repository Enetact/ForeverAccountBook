"""Offline consistency and sample checks using the live pack's Lua 5.1 reader."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook" / "QuestData.lua"
lua = LuaRuntime(unpack_returned_tuples=True)
ns = lua.table()
lua.execute(src.read_text(encoding="utf8"), "ForeverAccountBook", ns)
lua.globals().ns = ns
lua.execute(r"""
local list,index=ns.QuestIDs,ns.QuestIndex
local function contains(t,n)
    for _,v in ipairs(t) do if v==n then return true end end
end
local function unique(t)
    local seen={}
    for _,v in ipairs(t) do assert(type(v)=="number" and v>0 and not seen[v]);seen[v]=true end
end
local maps,levels={},{}
local function point(p)
    assert(type(p.map)=="number" and p.map>0 and p.zone and p.label)
    assert(p.x>0 and p.x<100 and p.y>0 and p.y<100)
    assert(p.source=="Classic" or p.source=="EG Link" or p.source=="EverlookDB" or p.source=="Polestar")
    assert(p.legacy==(p.source=="Classic"))
    assert(not maps[p.map] or maps[p.map]==p.zone)
    maps[p.map]=p.zone
end
assert(#list==6863 and not index[99999999])
assert(not index[7].class and not index[7].race and rawget(index[7],"objectives")==nil)
local starts,ends,classicS,classicF,items,tasks,pins,chains,edges,observed,repeats=0,0,0,0,0,0,0,0,0,0,0
for i,id in ipairs(list) do
    local q=index[id]
    assert(id>(list[i-1] or 0) and q.id==id and q.name~="" and q.zone~="")
    assert(q.min>=0 and q.min<=60 and q.level>=0 and q.level<=60)
    levels[q.level]=true
    assert(not q.faction or q.faction=="Horde" or q.faction=="Alliance")
    if q.class then assert(q.classes[q.class]) end
    if q.observed then observed=observed+1 end
    if q.repeatable then repeats=repeats+1;assert(q.cadence) end
    if q.start then
        starts=starts+1;point(q.start)
        if q.start.legacy then classicS=classicS+1 end
    end
    if q.finish then
        ends=ends+1;point(q.finish)
        if q.finish.legacy then classicF=classicF+1 end
    end
    unique(q.parents);unique(q.children);unique(q.rewards)
    if q.prev or q.next then chains=chains+1 end
    assert(q.prev==q.parents[1] and q.next==q.children[1])
    for _,n in ipairs(q.children) do
        edges=edges+1
        assert(n~=id and contains(index[n].parents,id))
    end
    for _,n in ipairs(q.parents) do assert(n~=id and contains(index[n].children,id)) end
    if #q.rewards>0 then items=items+1 end
    for _,v in ipairs(q.choices) do assert(contains(q.rewards,v)) end
    for _,v in ipairs(q.guaranteed) do assert(contains(q.rewards,v)) end
    for _,t in ipairs(q.objectives) do
        tasks=tasks+1
        assert(t.name and t.id>0 and t.count>0 and t.line>0 and t.kind)
        if t.map then pins=pins+1;point(t) else assert(not t.x and not t.y) end
    end
end
for i=1,60 do assert(levels[i]) end
assert(starts==4467 and ends==4730 and classicS==1092 and classicF==1198)
assert(tasks==5539 and pins==2203 and items==2596)
assert(chains==4214 and edges==3465 and observed==5543 and repeats==604)
-- Preserve all valid Twilight Text objectives and the unrelated recipe-mail repeatable.
assert(not index[8319] and not contains(list,8319))
local secret=index[8318]
assert(secret.name=="Secret Communication" and not secret.repeatable)
assert(#secret.children==0 and not secret.next and not secret.step and not secret.steps)
assert(index[8323].next==8324 and index[8324].prev==8323 and index[8324].repeatable)
for _,id in ipairs({8318,8323,8324}) do
    local task=index[id].objectives[1]
    assert(task.kind=="item" and task.id==20404 and task.count==10)
end
assert(index[7].start.map==1429 and index[7].starter=="Marshal McBride")
assert(index[7].objectives[1].id==6 and index[7].objectives[1].count==10 and index[7].objectives[1].map==1429)
assert(index[92460].name=="Coming of Age" and index[92460].start.map==2521)
assert(index[93786].start.map==2548)
assert(index[2].startItem==16305 and not index[2].start)
assert(index[1052].prev==261 and index[1052].next==1053 and index[1052].start.map~=index[1052].finish.map)
local ravager=index[261].objectives[1]
assert(ravager.map==1443 and ravager.x==58.34 and ravager.y==90.51)
assert(index[339].objectives[4].map==1434 and not index[962].objectives[1].map)
assert(index[5944].start.legacy and #index[5944].choices==5 and contains(index[5944].rewards,15411))
assert(index[31].class=="DRUID" and index[31].faction=="Horde" and index[5061].faction=="Alliance")
assert(index[792].classes.PRIEST and not index[792].class and not index[792].classes.WARLOCK)
assert(index[79090].cadence=="daily" and index[8193].cadence=="weekly" and index[171].event)
assert(index[1036].repReq:find("Booty Bay",1,true))
""")
print("Quest reference OK, 6,863 quests, 3,465 chain edges and 11,400 position records.")

