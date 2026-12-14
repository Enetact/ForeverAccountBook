"""Optional full-level matrix. Uses synthetic input and never reads game files."""
from pathlib import Path
import runpy
from time import perf_counter
root=Path(__file__).resolve().parent.parent
lua=runpy.run_path(str(root/'tests/test_ui.py'))['lua']
start=perf_counter()
lua.execute('''
local tested,rendered,dungeon,soon,available,first=0,0,0,0,0,{}
local c=ForeverAccountBookDB.characters.b
local flags=#ns.issues
local views=ns.check.total
assert(views==441,"Unexpected UI coverage: "..views)
for class,profiles in pairs(ns.BisData) do
    for _,p in ipairs(profiles) do
        for _,faction in ipairs({"Alliance","Horde"}) do
            local alt={name="Tester",class=class,faction=faction,gear={},bags={},bank={},bookProfile=p.name.."|"..p.phase}
            for level=1,60 do
                alt.level=level
                local list=ns.UpgradeRows(alt,2)
                local upcoming=ns.UpgradeRows(alt,3)
                assert(#ns.UpgradeRows(alt,1)==0)
                assert(#ns.UpgradeRows(alt,4)>=16)
                for _,t in ipairs({list,upcoming}) do
                    local ids={}
                    for _,r in ipairs(t) do
                        assert(not ids[r.id] and r.value and r.kind and r.extra, class.." "..level.." "..r.name)
                        ids[r.id]=true
                        if faction=="Alliance" then assert(not r.note:find("^Ragefire Chasm")) end
                        if faction=="Horde" then assert(not r.note:find("^The Stockade  ")) end
                        local need=tonumber(r.extra:match("Requires level (%d+)"))
                        assert(need<=level+(t==list and 0 or 5))
                    end
                end
                if level==60 then assert(#upcoming==0) end
                if #list>0 then available=available+1 end
                if #list>0 then first[class]=math.min(first[class] or 60,level) end
                tested=tested+1
                dungeon=dungeon+#list
                soon=soon+#upcoming
            end
        end
        c.class=class;c.level=30;c.zone="Gnomeregan";c.bookProfile=p.name.."|"..p.phase;c.bookSet=nil
        cmd("check")
        assert(#ns.issues==flags and ns.check.passed==ns.check.total)
        rendered=rendered+ns.check.total
    end
end
assert(tested==8640 and rendered==72*views,"Expected 8640 plans and "..72*views.." views, got "..tested.." plans and "..rendered.." views")
print("Level, faction, plan combinations",tested,"with current candidates",available,"dungeon/soon rows",dungeon,soon,"views rendered",rendered)
for class,v in pairs(first) do print(class,v) end
''')
print("Runtime seconds",round(perf_counter()-start,2))
