"""Exercise the raid dice rules, localized system rolls and deterministic host/client replay."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
ns={}
secret={}
function issecretvalue(value) return rawequal(value,secret) end
RANDOM_ROLL_RESULT="%s rolls %d (%d-%d)"
math.random=function() error("global RNG changed") end
function RandomRoll() error("unexpected automatic roll") end
""")
lua.execute((src/"RollGames.lua").read_text(encoding="utf8"), "ForeverAccountBook", lua.globals().ns)
lua.execute(r"""
local G=ns.RollGames
assert(#G.modes==15 and G.MAX==10000)
local function parse(msg,fmt,name)
    local n,r,l,h=G.parse(msg,fmt)
    assert(n==name and r==42 and l==1 and h==100,n or msg)
end
parse("Lickityx Split-Realm rolls 42 (1-100)",nil,"Lickityx Split-Realm")
parse("Étoile obtient un 42 (1-100)","%s obtient un %d (%d-%d)","Étoile")
parse("Вова выбрасывает 42 (1-100)","%s выбрасывает %d (%d-%d)","Вова")
parse("月影掷出了42点（1-100）","%s掷出了%d点（%d-%d）","月影")
parse("42! Spieler. [1+100]","%2$d! %1$s. [%3$d+%4$d]","Spieler")
parse("10% 1–100: 42 von Ælf","10%% %3$u–%4$u: %2$u von %1$s","Ælf")
parse("Abc rolls 42 (1-100)",nil,"Abc")
assert(not G.parse("A rolls 101 (1-100)"))
assert(not G.parse("A rolls 50 (50-50)"))
assert(not G.parse("|cffffA rolls 12 (1-100)"))
assert(not G.parse("A rolls 0 (0-100)"))
assert(not G.parse("A rolls 2 (1-100) [loot]"))
assert(not G.parse("A rolls 2 (1-100)","%s rolls %d (%3$d-%3$d)"))
assert(not G.parse("A rolls 2 (1-100)","%s rolls %q (%d-%d)"))
assert(not G.parse(string.rep("x",600).." rolls 2 (1-100)"))
assert(not G.parse(secret) and not G.parse("A rolls 2 (1-100)",secret))

local a,b,c,d="A-Realm","B-Realm","C-Realm","D-Realm"
local abc={a,b,c}
local meta={[a]={group=1,class="PRIEST"},[b]={group=1,class="MAGE"},[c]={group=2,class="MAGE"}}
local function make(mode,players,lo,hi)
    return assert(G.new(mode,lo or 1,hi or 100,players or abc,456,meta))
end
local function roll(t,name,r) assert(G.play(t,name,r,G.range(t,name))) end
local function all(t,x,y,z) roll(t,a,x);roll(t,b,y);roll(t,c,z) end
local function win(t,name) assert(t.done and #t.winners==1 and t.winners[1]==name) end
for _,args in ipairs({{0,1,10},{16,1,10},{2,-1,100},{3,20,10},{1,2,2},{1,1,10001},{1,1.2,10},{1,1,0/0}}) do
    assert(not G.new(args[1],args[2],args[3],abc,19))
end
assert(not G.new(1,1,100,{a,a},0))
assert(not G.new(1,1,100,{a,secret},0))
assert(not G.new(1,1,100,{},0))
assert(not G.new(3,1,100,{a},0))
assert(not G.new(11,1,100,{a,b},0,meta))
assert(not G.new(12,1,100,{b,c},0,meta))
assert(not G.new(12,1,100,{a,b},0,{}))
assert(not G.new(1,1,100,abc,secret))

local t=make(1,abc,20,10000)
assert(not G.play(t,d,88,20,10000))
assert(not G.play(t,a,88,1,100))
assert(not G.play(t,a,18,20,10000))
assert(not G.play(t,a,secret,20,10000))
assert(not G.play(t,a,"stand"))
assert(t.actions==0 and t.pending==3)
roll(t,a,300)
assert(not G.play(t,a,9999,20,10000))
roll(t,b,207);roll(t,c,300)
assert(t.playoff and not G.range(t,b) and t.round==2)
roll(t,c,85);roll(t,a,17);win(t,c)
assert(not G.play(t,a,100,1,100))
t=make(2);all(t,60,50,45);win(t,c)
t=make(3)
local first,second,third=unpack(t.players)
assert(not G.play(t,second,5,1,100) and t.turn==first)
roll(t,first,35);roll(t,second,2)
assert(not G.play(t,third,1,1,35))
roll(t,third,1)
assert(t.turn==first and t.cap==100 and #t.players==3 and #t.active==2)
roll(t,first,1);win(t,second)
t=make(4)
local miss=t.target==1 and 2 or 1
all(t,miss,miss,t.target);win(t,c)
t=make(5)
all(t,100,t.target,100)
if t.target==100 then all(t,1,2,1) end
win(t,b)
local seed=1
repeat t=G.new(5,1,100,abc,seed);seed=seed+1 until t.target<100
all(t,100,100,100);assert(t.done and #t.winners==0)
t=make(6)
assert(not G.play(t,a,"stand"))
roll(t,a,10);roll(t,a,8);assert(G.play(t,a,"stand"))
roll(t,b,10);roll(t,b,10);roll(t,b,10)
assert(not G.range(t,b))
roll(t,c,10);roll(t,c,10);roll(t,c,1);win(t,c)
t=make(7);all(t,10,10,10);all(t,17,28,17);win(t,b)
t=make(8)
first,second,third=unpack(t.players)
assert(t.turn==first and not G.range(t,third))
roll(t,first,12);roll(t,second,12)
assert(t.turn==first and t.playoff)
roll(t,first,13);roll(t,second,16)
assert(t.turn==second and not t.playoff)
roll(t,second,15);roll(t,third,6);win(t,second)
t=make(9);all(t,99,17,36);win(t,b)
t=make(10);all(t,1,6,5);all(t,1,6,4);all(t,1,5,6);win(t,a)
t=make(10);all(t,1,6,5);all(t,1,4,4);all(t,2,5,6);win(t,a)
t=make(11);all(t,80,60,70)
assert(t.playoff and t.pending==3)
all(t,70,20,44);assert(t.done and #t.winners==2 and t.winners[1]==a and t.winners[2]==b)
t=make(12);all(t,70,100,39);win(t,a)
t=make(13);assert(t.cut==21)
all(t,11,65,75);assert(t.cut==41 and not G.range(t,a))
roll(t,b,1);roll(t,c,14);win(t,c)
t=make(14);miss=t.target==1 and 2 or 1
all(t,miss,miss,miss);assert(not t.done)
all(t,miss,t.target,miss);win(t,b)
t=make(14)
local near=t.target>50 and t.target-1 or t.target+1
local far=t.target>50 and 1 or 100
all(t,far,far,near);all(t,far,far,far);all(t,far,far,far);win(t,c)
t=make(15);assert(t.requested==15 and t.mode<15 and t.mode==make(15).mode)

-- Even pathological repeated ties must end. A fixed cap bounds the replay log.
for mode=1,14 do
    t=make(mode)
    while not t.done do
        local played=false
        for _,name in ipairs(abc) do
            local x,y=G.range(t,name)
            if x then roll(t,name,y);played=true;break end
        end
        assert(played and t.actions<=2048)
    end
    if mode==3 then assert(t.actions==2048 and #t.winners==0) end
end

-- Explicit local button only. Hidden lockdown status and unavailable APIs fail closed.
local requested=0
function RandomRoll(x,y) assert(x==2 and y==9);requested=requested+1 end
assert(not G.roll(1,20000))
function InCombatLockdown() return true end
assert(not G.roll(2,9))
InCombatLockdown=nil
function UnitAffectingCombat() return secret end
assert(not G.roll(2,9))
UnitAffectingCombat=nil
C_ChatInfo={InChatMessagingLockdown=function() error("blocked") end}
assert(not G.roll(2,9) and requested==0)
C_ChatInfo=nil
assert(G.roll(2,9) and requested==1)
RandomRoll=nil
assert(not G.roll(2,9))
""")

games, actions = lua.execute(r"""
local G=ns.RollGames
local rng=419
local function rand(high) rng=rng*48271%2147483647;return rng%high+1 end
local total=0
local count=10000
for i=1,count do
    local size=i%100==0 and 40 or rand(7)+1
    local mode=i%15+1
    local players,meta={},{}
    for j=1,size do
        local name="Person "..j.."-Realm"
        players[j]=name
        meta[name]={group=j%8+1,class=({"DRUID","WARRIOR","ROGUE","MAGE"})[j%4+1]}
    end
    local high=({2,6,20,100,1000,10000})[rand(6)]
    local low=rand(high-1)
    local seed=rand(100000)
    local host=assert(G.new(mode,low,high,players,seed,meta))
    local peer=assert(G.new(mode,low,high,players,seed,meta))
    while not host.done do
        assert(G.prompt(peer)==G.prompt(host))
        local player=host.turn
        if not player then
            local offset=rand(size)
            for k=1,size do
                local name=players[(k+offset)%size+1]
                if G.range(host,name) then player=name;break end
            end
        end
        assert(player and not peer.done and host.actions<2048,mode)
        local lo,hi=G.range(host,player)
        local l,h=G.range(peer,player)
        assert(lo==l and hi==h and lo<hi)
        local value=lo+rand(hi-lo+1)-1
        if host.mode==6 and host.by[player].total>=16 and not host.playoff then value="stand" end
        assert(G.play(host,player,value,lo,hi))
        assert(G.play(peer,player,value,l,h))
        assert(G.status(host,player)==G.status(peer,player))
        total=total+1
    end
    assert(peer.done and host.actions==peer.actions and host.actions<2048)
    assert(host.result==peer.result and table.concat(host.winners,"|")==table.concat(peer.winners,"|"))
    local seen={}
    for _,name in ipairs(host.winners) do assert(meta[name] and not seen[name]);seen[name]=true end
    if #host.winners==0 then assert(host.mode==5 or host.mode==6) end
end
return count,total
""")
print(f"Roll games passed: {games:,} seeded games, {actions:,} decisions replayed on a second board.")
