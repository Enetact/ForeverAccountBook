"""Exercise the shared game deck, host scoring, and the actual card widgets in Lua 5.1."""
import ast
from pathlib import Path

from lupa.lua51 import LuaRuntime


here = Path(__file__).resolve().parent
src = here.parent / "ForeverAccountBook"
ui = ast.parse((here / "test_ui.py").read_text(encoding="utf8"))
mock = next(n.value for n in ast.walk(ui) if isinstance(n, ast.Constant)
            and isinstance(n.value, str) and "function emit(event," in n.value)


def client(with_atlas=True, icon=False):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(mock)
    if icon:
        lua.execute("function C_Item.GetItemIconByID(n) return n+300000 end")
    for name in ("Gear", "LootData", "SocialCards", "SocialCardViews"):
        if name != "LootData" or with_atlas:
            lua.execute((src / (name + ".lua")).read_text(encoding="utf-8-sig"),
                        "ForeverAccountBook", lua.globals().ns)
    return lua


lua = client()
lua.execute(r"""
local C=ns.SocialCards
assert(#C.themes==12 and #C.modes==10 and #C.quizModes==3 and #C.guessModes==7)
local names={"Ember-Vale","Pine-Vale","Rue-Vale"}
local a,b,c=unpack(names)
local meta={[a]={group=1},[b]={group=1},[c]={group=2}}
local function board(mode,size,seed,theme,custom)
    return assert(C.new("bingo",mode,size or 3,seed or 339,names,theme or 1,custom,meta))
end
assert(not C.new("other",1,3,1,names))
assert(not C.new("bingo",13,5,1,names))
assert(not C.new("guess",1,5,1,{}))
assert(not C.new("bingo",1,3,0,{a,a}))
assert(not C.new("bingo",1,5,1/0,names))
assert(not C.clean(" "))
assert(not C.clean("|Tfoo|t"))
assert(not C.clean("a~b") and not C.clean("a\nb") and not C.clean("\192\128"))
assert(not C.clean("\195") and not C.clean("\240\155") and not C.clean("\237\160\128"))
assert(C.clean("  Ship   shape  ")=="Ship shape" and C.clean("Étoile")=="Étoile")
local custom={"|cffff00ff","Our objective","Our objective","Find a 🐉"}
local t=board(1,5,1,1,custom)
local function find(b,label)
    for i,v in ipairs(b.cells) do if v==label then return i end end
end
assert(not find(t.cards[a],custom[1]))
assert(find(t.cards[a],custom[2]) and find(t.cards[a],custom[4]))
assert(not C.play(t,a,13) and not C.play(t,"guest",1) and not C.play(t,a,-1))
assert(not C.play(t,a,2.5) and not C.play(t,a,0/0) and not C.play(t,a,"2"))
assert(C.status(t,"guest")=="Watching")
for _,event in ipairs({"kill","loot","quest","landmark"}) do
    local u=board(1)
    local i=C.auto(u,a,event)
    assert(i and C.play(u,a,i) and not C.auto(u,a,event))
    assert(C.auto(u,b,event)==i and not C.play(u,a,i))
    assert(not C.auto(u,a,"unknown") and not C.auto(u,"guest",event))
end
for _,n in ipairs({3,5}) do
    local mid=(n*n+1)/2
    for mode=1,10 do
        for theme=1,12 do
            local u=board(mode,n,theme,theme)
            local x,y,z=u.cards[a],u.cards[b],u.cards[c]
            assert(x.marks[mid] and x.count==0 and #x.cells==n*n and #u.winners==0)
            assert(find(x,C.themes[theme][1]) and find(x,C.themes[theme][2]))
            assert((x==y)==(mode==5 or mode==6) and (y==z)==(mode==5))
            if mode==7 then assert(table.concat(x.cells,";")~=table.concat(y.cells,";")) end
            assert(C.status(u,b)=="0 / "..(n*n-1).." marked")
            local seen={}
            for _,cell in ipairs(x.cells) do assert(not seen[cell]);seen[cell]=true end
            if mode==9 then
                assert(not C.play(u,a,x.order[n+2]))
                assert(C.play(u,a,x.order[1]) and not x.hidden[x.order[n+2]])
            end
            -- Reach a legitimate completion, proving every size, theme and rule can finish.
            for step=1,n*n do
                if u.done then break end
                local i
                for j=1,n*n do if not x.marks[j] and not x.hidden[j] then i=j;break end end
                assert(i and C.play(u,a,i))
            end
            assert(u.done and u.winners[1]==a and not C.play(u,a,1) and not C.finish(u))
            assert(#u.winners==(mode==5 and 3 or mode==6 and 2 or 1))
            if mode==2 or mode==8 then assert(x.count==n*n-1) end
            if mode==1 then assert(x.count==n) end
        end
    end
    for _,rule in ipairs({
        {1,1,n+1},{1,n,n-1},{1,n,n},{4,math.floor(n/2)*n+1,1}
    }) do
        local u=board(rule[1],n)
        for k=0,n-1 do
            local i=rule[2]+rule[3]*k
            if i~=mid then assert(not u.done and C.play(u,a,i)) end
        end
        if rule[1]==4 then
            assert(not u.done)
            for k=0,n-1 do
                local i=math.ceil(n/2)+k*n
                if i~=mid then assert(not u.done and C.play(u,a,i)) end
            end
        end
        assert(u.done and #u.winners==1)
    end
    local corners=board(3,n)
    for _,i in ipairs({1,n,n*n-n+1,n*n}) do assert(not corners.done and C.play(corners,a,i)) end
    assert(corners.done and corners.cards[a].count==4)
    local hunt=C.new("hunt",1,n,123,names,1,nil,meta)
    assert(C.play(hunt,b,1) and C.play(hunt,b,2) and C.play(hunt,a,1))
    assert(C.finish(hunt) and #hunt.winners==1 and hunt.winners[1]==b)
end
-- Contributions add up only when the players share a card.
local group=board(6)
assert(C.play(group,a,1) and C.play(group,b,2) and C.play(group,c,3) and not group.done)
assert(not C.play(group,b,1) and C.play(group,b,3) and #group.winners==2)
local speed=board(8)
assert(C.play(speed,b,1) and C.play(speed,c,1) and C.finish(speed))
assert(#speed.winners==2 and speed.winners[1]==b and speed.winners[2]==c)
local partial=board(1)
assert(C.play(partial,a,1) and C.finish(partial) and #partial.winners==0)
local players,roster={},{}
for i=1,40 do players[i]="P"..i;roster[players[i]]={group=math.ceil(i/5)} end
local large=C.new("bingo",6,5,111,players,4,nil,roster)
for i=1,5 do assert(C.play(large,players[35+i],i)) end
assert(#large.winners==5 and large.winners[1]=="P36" and large.winners[5]=="P40")
local myQuestion=C.new("trivia",2,3,42,names,1)
local right=myQuestion.question.correct
assert(not C.play(myQuestion,a,0) and not C.play(myQuestion,b,5))
assert(C.play(myQuestion,a,right) and not C.play(myQuestion,a,1))
assert(C.status(myQuestion,a)=="Locked in" and C.status(myQuestion,b)=="Thinking")
assert(C.play(myQuestion,c,right) and C.play(myQuestion,b,right%4+1))
assert(#myQuestion.winners==2 and C.status(myQuestion,a)=="Correct" and C.status(myQuestion,b)=="Missed")
local u=C.new("guess",5,3,244,names,4)
assert(C.finish(u) and #u.winners==0 and C.status(u,a)=="No answer")
for _,kind in ipairs({"guess","trivia"}) do
    for mode=1,(kind=="guess" and #C.guessModes or #C.quizModes) do
        local variants,correct={},{}
        for seed=1,100 do
            local t=C.new(kind,mode,3,seed,names,1)
            local q=t.question
            assert(#q.choices==4 and q.choices[q.correct] and q.prompt and C.prompt(t))
            assert((kind=="guess")==not not q.iconId)
            local seen={}
            for _,v in ipairs(q.choices) do assert(#v>0 and not seen[v]);seen[v]=true end
            variants[q.choices[q.correct]]=true
            correct[q.correct]=true
        end
        local n=0
        for _ in pairs(variants) do n=n+1 end
        assert(n>=4 and #correct==4)
    end
end
""")

# Independent clients with cold and warm icon caches must agree on answers and layouts.
hot = client(icon=True)
deck = r"""
function deck(seed)
    local C,players=ns.SocialCards,{"One-Realm","Two-Realm"}
    local outputs={}
    for _,kind in ipairs({"guess","trivia","bingo","hunt"}) do
        for i=1,({guess=7,trivia=3,bingo=10,hunt=1})[kind] do
            local t=C.new(kind,i,5,seed,players,3,{"Dance!"})
            if t.question then
                local q=t.question
                outputs[#outputs+1]=q.prompt..q.correct..table.concat(q.choices,"/")
            else
                for _,name in ipairs(players) do outputs[#outputs+1]=table.concat(t.cards[name].cells,"/") end
            end
        end
    end
    return table.concat(outputs,"~")
end
"""
lua.execute(deck)
hot.execute(deck)
for seed in (1, 3, 12345, 20123121, 2147483646, 4294967295):
    assert lua.globals().deck(seed) == hot.globals().deck(seed)

for runtime in (lua, hot):
    runtime.execute(r"""
local C=ns.SocialCards
local root=CreateFrame("Frame",nil,UIParent)
root:SetSize(526,335)
ns.Journey={setting=function() return true end}
local function dimensions()
    for _,o in ipairs(objects) do
        if o:visible() and o.parent and o~=root then
            assert(o.x>=0 and o.y>=0 and o.w>0 and o.h>0)
            assert(o.x+o.w<=o.parent.w and o.y+o.h<=o.parent.h)
        end
    end
end
local players={"Ada","Ben"}
local clicks=0
local function render(t,name)
    return C.render(root,t,name,function(i)
        clicks=clicks+1
        assert(C.play(t,name,i))
    end)
end
for _,n in ipairs({3,5}) do
    for m=1,10 do
        local t=C.new("bingo",m,n,55,players,12)
        local f=render(t,"watching")
        local b=f.current.buttons[1]
        assert(b:visible())
        b:run("OnEnter");b:run("OnLeave");b:run("OnClick")
        assert(t.cards.Ada.count==0)
        f=render(t,"Ada")
        f.current.buttons[(n*n+1)/2]:run("OnClick")
        assert(t.cards.Ada.count==0)
        local index=t.cards.Ada.order[1]
        b=f.current.buttons[index];b:run("OnClick")
        f=render(t,"Ada");b:run("OnClick")
        assert(t.cards.Ada.count==1 and b.badge.txt:find("DONE") and f.progress:visible())
        dimensions()
    end
end
assert(clicks==20)
for i=1,7 do
    local t=C.new("guess",i,5,12+i,players,3)
    local f=render(t,"Ada")
    local p=f.current
    assert(#p.buttons==4 and p.icon:visible()==(i~=6))
    assert(not f.panes[3]:visible() and not f.panes[5]:visible())
    local i=t.question.correct
    p.buttons[i]:run("OnClick")
    render(t,"Ada")
    p.buttons[i%4+1]:run("OnClick")
    assert(t.answered==1 and not t.done and p.note.txt:find("locked"))
    assert(C.play(t,"Ben",i))
    f=render(t,"Ada")
    assert(t.done and p.icon:visible() and p.note.txt:find("Answer"))
    p.buttons[1]:run("OnClick")
    dimensions()
end
assert(clicks==27)
local count=#objects
local custom=C.new("bingo",5,3,823,players,3)
custom.style="Friday";custom.color="7ee2bc"
local view=render(custom,"Ada")
assert(view.title.txt:find("Friday") and view.title.color[1]==126/255 and view.title.color[2]==226/255)
custom.color="000000"
assert(render(custom,"Ada").title.color[1]>=.58 and C.themes[3].name=="Pirate Night")
local shapes,unique={},0
for seed=1,500 do
    local t=C.new("guess",6,3,seed,players,1)
    local k=t.question.silhouette
    if not shapes[k] then
        local p=render(t,"Ada").current
        assert(p.strips and p.strips[1]:visible() and not p.icon:visible())
        dimensions()
        for _,bar in ipairs(p.strips) do
            if bar:visible() then assert(bar.x>=18 and bar.x+bar.w<=90 and bar.y>=16 and bar.y+bar.h<=88) end
        end
        shapes[k]=true;unique=unique+1
    end
end
assert(unique==13,unique)
for i=1,100 do
    local kind=({"bingo","trivia","hunt","guess"})[1+i%4]
    local t=C.new(kind,1,math.floor(i/4)%2==0 and 3 or 5,i,players,i%12+1)
    render(t,"Ada")
end
assert(count==#objects and #ns.issues==0)
assert(not C.render(root,nil):IsShown())
""")

client(with_atlas=False).execute(r"""
local q=ns.SocialCards.new("guess",3,3,123,{"A"},1).question
assert(q.correct and #q.choices==4)
""")
print("Social cards passed: 12 themes, 10 Bingo variants, both sizes, hunts, trivia, 7 atlas modes and pooled widgets.")
