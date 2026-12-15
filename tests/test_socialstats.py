"""Exercise actual social room events, awards, local retention and both sides of name consent."""
from pathlib import Path

from lupa.lua51 import LuaRuntime

src = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r"""
now=1797183546; date=os.date
active={name="Hyjal Summit",attempts=6,kills=4,elapsed=1500,active=true}
hero={name="Jade-Vale"};alt={name="Wisp-Dawn"};logged=hero
ns={Journey={player=function() return logged end,clock=function() return now end},
    PullSummary={summary=function() return active end}}
""")
for name in ("RollGames", "SocialCards", "SocialStats", "SocialRoom"):
    lua.execute((src / (name + ".lua")).read_text(encoding="utf-8-sig"), "ForeverAccountBook", lua.globals().ns)

lua.execute(r"""
local S=ns.RaidSocial
local me,other,hushed=hero.name,"Iris-Vale","Quiet-Vale"
S.me=me
local function count(t)
    local n=0
    for _ in pairs(t or {}) do n=n+1 end
    return n
end
local function hasText(t,text)
    if type(t)=="string" then return t:find(text,1,true) end
    if type(t)=="table" then
        for k,v in pairs(t) do
            if hasText(k,text) or hasText(v,text) then return true end
        end
    end
    return false
end
local function event(line)
    local ok,why=S.reduce(S.room,line)
    assert(ok,line.." rejected: "..tostring(why))
end
local function member(n,consent,play)
    event("J~"..n.."~MAGE~1~"..(play==false and 0 or 1).."~"..(consent and 1 or 0).."~0")
end
local function open(id,includeQuiet)
    S.room=S.makeRoom(me,id)
    member(me,true);member(other,true)
    if includeQuiet then member(hushed,false) end
    return S.room
end
local function begin(kind,mode,lo,hi,points)
    event(table.concat({"S",kind,mode or 1,lo or 1,hi or 100,3,4,981,points==false and 0 or 1,0,""},"~"))
    return S.room.game
end
local function action(n,x) event("A~"..n.."~"..x) end
local function roll(n,x,lo,hi)
    event(table.concat({"R",n,x,lo or 1,hi or 100},"~"))
end
local function high(x,y,lo,hi,points)
    local g=begin("roll",1,lo,hi,points)
    roll(me,x,lo,hi);roll(other,y,lo,hi)
    assert(g.t.done and g.scored)
end
local p=S.prefs()
assert(not p.keep and not p.names and not p.share and not alt.raidSocial)
assert(not S.saveCard() and next(S.board("night"))==nil and #S.awards()==0)
assert(S.safe("Аня",24) and not S.safe("bad~split",24))
assert(S.average(S.blank(),25)=="—")
local rank={A={rolls=2,sum=1},B=S.blank()}
assert(not S.percentile(rank,"A") and not S.percentile(rank,"B"))
rank.C={rolls=4,sum=2}
assert(S.percentile(rank,"A")==50)
rank.D={rolls=1,sum=.1};rank.E={rolls=1,sum=.1}
assert(S.percentile(rank,"C")==83 and S.percentile(rank,"D")==17)
rank.F={rolls=20,sum=20}
assert(S.percentile(rank,"F")==100 and not S.percentile(rank,"ghost"))
local first=open("room0")
high(40,80)
assert(first.games==1 and first.scores[other].points==10 and first.scores[me].points==1)
assert(not p.nights and not p.boards and not p.rivals and not p.seen)
p.keep=true
high(99,44)
assert(p.boards.all.rows[me].wins==1 and not p.boards.all.rows[other])
assert(not p.rivals and #p.nights==1 and p.nights[1].zone=="Hyjal Summit")
assert(not hasText(p,"Iris"))
p.names=true
local room=open("room1",true)
local g=begin("roll",1)
roll(me,60);roll(hushed,100)
assert(not g.scored and not room.scores[me])
roll(other,2)
assert(room.scores[me].second==1 and room.scores[hushed].perfect==1)
assert(p.rivals[other].games==1 and not p.rivals[hushed])
assert(not hasText(p,"Quiet"))
event("Q~Campfire and stories")
event("S~vote~1~1~100~3~3~9~1~0~")
event("E~1,1,1")
assert(room.games==1 and #room.history==2 and room.scores[me].games==1)
assert(S.saveCard())
local card=p.cards[1]
assert(card.games==1 and card.theme==3 and card.zone=="Hyjal Summit" and card.attempts==6)
assert(card.elapsed==1500 and card.bosses==4 and card.quote==room.quote and hasText(card,"Iris"))
assert(hasText(card,"Jade") and not hasText(card,"Quiet"))
-- Revoke a name before a second save. The first card remains an independent snapshot.
member(other,false)
event("Q~A second quote")
assert(S.saveCard() and not hasText(p.cards[2],"Iris") and p.cards[1].quote~=room.quote)
event("F~5~9~1600")
assert(S.saveCard())
local shared=p.cards[3]
assert(shared.fromHost and shared.bosses==5 and shared.attempts==9 and shared.elapsed==1600)
event("F~6~11~1980")
assert(shared.attempts==9 and not p.cards[1].fromHost)
event("L~"..hushed)
local before=p.rivals[other].games
high(1,100)
assert(p.rivals[other].games==before and not hasText(p,"Quiet"))
-- Permission is required at the start and finish of the game.
member(other,true)
begin("roll")
roll(me,14);member(other,false);roll(other,98)
assert(p.rivals[other].games==before)
begin("roll")
roll(me,11);member(other,true);roll(other,45)
assert(p.rivals[other].games==before)
-- The decisive playoff earns second place; equal runners share it.
local playoff=open("playoff",true)
begin("roll");roll(other,100);roll(hushed,100);roll(me,100)
roll(other,9);roll(me,98);roll(hushed,92)
assert(playoff.scores[hushed].second==1 and playoff.scores[other].second==0)
begin("roll");roll(other,96);roll(hushed,96);roll(me,100)
assert(playoff.scores[hushed].second==2 and playoff.scores[other].second==1)
event("L~"..hushed)
-- Watching, cancelled rounds and ballot results must not pollute personal scores.
member(me,true,false)
local total=p.boards.all.rows[me].games
begin("roll");roll(other,55)
assert(total==p.boards.all.rows[me].games)
member(me,true)
begin("bingo");event("X")
assert(total==p.boards.all.rows[me].games and playoff.history[#playoff.history].kind=="cancel")
assert(#S.awards(room)>0)

-- Controlled sequence spanning different bounds, ties, no-points and target games.
hero.raidSocial={}
p=S.prefs();p.keep=true;p.names=true
room=open("room2")
high(1,90)
high(10,19,10,20)
high(100,1)
high(91,90)
high(20,1,1,20,false)
local v=S.board("night")[me]
assert(v.games==5 and v.wins==3 and v.points==22 and v.byKind.roll==3 and v.byMode[1]==3)
assert(v.run==3 and v.best==3 and v.loss==0 and v.worst==2 and v.comeback==2)
assert(v.ones==1 and v.perfect==2 and v.second==2 and v.rolls==5)
assert(v.noHigh==0 and v.high==3 and v.highBest==3 and v.dry==2)
assert(v.n100==3 and v.min100==1 and v.max100==100 and v.sum100==192)
assert(v.freq[1]==1 and v.freq[91]==1 and v.freq[100]==1 and not v.freq[20])
assert(v.winning[91]==1 and v.winning[100]==1 and not v.winning[1])
assert(math.abs(v.sum-(2+90/99))<1e-9)
assert(#v.last==5 and S.average(v,1)=="100%" and S.average(v,5)=="58%")
assert(S.average(v,25)=="58%" and S.average(v,50)=="58%" and S.average(v,100)=="58%")
for _,key in ipairs({"week","month","season","all"}) do
    local w=S.board(key)[me]
    assert(w~=v and w.points==v.points and w.games==5 and w.wins==3)
end
assert(p.rivals[other].mine==3 and p.rivals[other].other==2 and p.rivals[other].ties==0)
local wc=begin("roll",4).t.target
roll(me,wc);roll(other,wc==1 and 100 or 1)
assert(v.target==1 and v.byMode[4]==1)
begin("bingo",5)
action(me,1);action(other,2);action(me,3)
assert(v.byKind.bingo==1 and p.rivals[other].ties==1)
for _,kind in ipairs({"trivia","guess"}) do
    local q=begin(kind).t.question
    action(other,q.correct%4+1)
    action(me,q.correct)
    assert(v.byKind[kind]==1)
end
begin("hunt");action(me,1);event("E")
begin("predict");action(me,7);action(other,2);event("E~8")
assert(v.byKind.hunt==1 and v.byKind.predict==1)
local awards=S.awards(room)
local titles={}
for _,a in ipairs(awards) do
    titles[a.title]=true
    assert(a.value>0 and #a.winners>0)
end
for _,k in ipairs({"Lord of the Dice","The Chosen One","Natural ones","Luck of the Titans",
    "King of the Hill","Bingo Champion","Runner-up","The Comeback","On target","Trivia Master",
    "Treasure Hunter","Item Expert","Oracle","Champion"}) do assert(titles[k],k) end
local completed=v.games
S.score(room,room.game)
assert(v.games==completed and #room.history==completed)
-- A rematerialized room can replay without duplicating saved personal statistics.
local replay=S.makeRoom(me,room.id)
for _,line in ipairs(room.log) do assert(S.reduce(replay,line)) end
assert(replay.games==completed and replay.scores[me].points==v.points)
assert(S.board("all")[me].games==completed and #p.nights==1 and p.nights[1].stats.games==completed)
assert(#p.seen==1 and p.seen[1].id==room.id and p.seen[1].seq==room.game.id)
for i=1,105 do high(100,1) end
assert(#v.last==100 and #room.history==60 and S.average(v,100)=="100%")
assert(S.ranked({A={points=9,wins=1},B={points=9,wins=2},C={points=9,wins=2}})[1]=="B")
local tied={["Étoile"]=S.blank(),["Zag"]=S.blank(),["Arlo"]=S.blank()}
for _,x in pairs(tied) do x.points=7 end
assert(table.concat(S.ranked(tied),",")=="Arlo,Zag,Étoile")
assert(table.concat(S.awards({scores=tied,history={}})[1].winners,",")=="Arlo,Zag,Étoile")
-- Midnight boundaries use UTC. Epoch day zero is a Thursday, day four is Monday.
p.resetDay=1
assert(S.period(4*86400-1,"week")+1==S.period(4*86400,"week"))
p.resetDay=2
assert(S.period(5*86400-1,"week")+1==S.period(5*86400,"week"))
assert(S.period(31*86400-1,"month")=="1970-01" and S.period(31*86400,"month")=="1970-02")
assert(S.period(91*86400-1,"season")+1==S.period(91*86400,"season"))
assert(S.period(0,"all")==S.period(now,"all"))
logged=alt;S.me=alt.name
assert(next(S.board("all"))==nil and not S.prefs().rivals and not S.prefs().keep)
logged=hero;S.me=me
assert(S.prefs()==p and S.board("all")[me].games==completed+105)

-- Hall of Fame honors the standings tie-breaks, including identical points and different win counts.
local rows=S.board("week")
rows[me].points,rows[other].points=12,12
rows[me].wins,rows[other].wins=4,2
assert(S.ranked(rows)[1]==me)
now=now+7*86400
assert(not next(S.board("week")) and p.hall[1].name==me and p.hall[1].points==12)
-- Archive limits and snapshots are independent. Shrinking the card limit must take effect.
p.retention=20
for i=1,23 do
    event("Q~Moment "..i)
    assert(S.saveCard())
end
assert(#p.cards==20 and p.cards[1].quote=="Moment 4")
p.retention=40
for i=1,24 do S.saveCard() end
assert(#p.cards==40)
p.retention=5
event("Q~Latest")
assert(S.saveCard() and #p.cards==5 and p.cards[1].quote=="Moment 23" and p.cards[5].quote=="Latest")
for i=1,35 do
    now=now+7*86400
    open("week"..i)
    high(85,45)
end
assert(#p.hall==24 and #p.nights==30 and p.nights[1].id=="week6")
assert(S.board("all")[me].games==completed+105+35)
assert(S.board("week")[me].games==1 and S.board("season")[me].games<=13)
assert(S.board("month")[me].games<=5)
-- Respect per-period and rival caps while retaining the logged-in player.
active={active=false}
for i=1,108 do
    now=now+1
    local n="Newfriend"..i
    S.room=S.makeRoom(me,"new"..i)
    member(me,true);member(n,true)
    begin("roll")
    roll(me,99);roll(n,1)
end
assert(#p.boards.all.order==100 and count(S.board("all"))==100)
assert(#p.seen==64 and p.seen[64].id=="new108")
assert(S.board("all")[me] and not S.board("all")["Newfriend1"] and S.board("all")["Newfriend108"])
assert(count(p.rivals)==80 and not p.rivals["Newfriend1"] and p.rivals["Newfriend108"])
assert(p.nights[#p.nights].zone=="Social")
-- A long session must also replay idempotently after exceeding 1,024 games.
room=open("long")
for i=1,1025 do high(20,60) end
local wins=S.board("all")[other].wins
local replayLong=S.makeRoom(me,room.id)
for _,line in ipairs(room.log) do assert(S.reduce(replayLong,line)) end
assert(replayLong.games==1025 and S.board("all")[other].wins==wins and #p.seen==64)
-- Forgetting history must survive the room's catch-up stream. New rounds can still score.
room=open("erase")
for i=1,365 do high(1,55) end
assert(room.seq>1024)
S.forget()
assert(not p.boards and not p.nights and not p.hall and not p.cards and not p.rivals and not hasText(p,"Newfriend"))
assert(p.keep and #p.seen<=64)
local rebuilt=S.makeRoom(me,room.id)
for _,line in ipairs(room.log) do assert(S.reduce(rebuilt,line)) end
assert(not p.boards and not p.nights and not p.rivals)
high(90,85)
assert(S.board("all")[me].games==1 and p.rivals[other].games==1)
-- The local trophy view reads observed data only. Manual reports and an
-- unknown bag snapshot never award a kill or packing achievement.
local function highlights()
    local result={}
    for _,v in ipairs(S.highlights()) do
        assert(type(v.icon)=="number" and #v.note<70 and not result[v.title])
        result[v.title]=v.note
    end
    return result
end
assert(count(highlights())==3 and not hero.raidNight)
local n={zone="Onyxia's Lair",reported={Onyxia=123},liveStart=now,pack={first={},items={}}}
local journal={active=n,history={{closed=11,partial=true,liveStart=10},{closed=90},{closed=40,liveStart=30}}}
hero.raidNight=journal
local h=highlights()
assert(h["Try The Explorer"] and h["Try Veteran Raider"]:find("1 / 3"))
assert(not h["Dragon Slayer"] and not h["Always Prepared"])
n.pack.items[15]={qty=5,reserve=1};n.pack.first.bags={[15]=5}
n.marks={{x=41,y=35}}
journal.pins={{zone="Barrow Deeps"}}
assert(S.saveCard())
h=highlights()
assert(h["The Explorer"] and h["The Historian"] and h["The Archivist"])
assert(not h["Veteran Raider"] and not h["Always Prepared"])
journal.history[4]={closed=49,liveStart=39}
journal.history[5]={closed=72,liveStart=62}
n.pack.first.bags[15]=6;n.receipts={{id=1}};n.kills={Onyxia=now}
h=highlights()
assert(count(h)==7 and h["Veteran Raider"] and h["Always Prepared"] and h["Dragon Slayer"] and h["Treasure Hunter"])
logged=alt
assert(count(highlights())==3 and not alt.raidNight)
ns.Journey.sessions={[alt]={run={name="Onyxia's Lair",bosses={Onyxia=0}}}}
assert(highlights()["Dragon Slayer"])
ns.Journey.sessions={}
alt.visits={{name="Onyxia's Lair",bosses={Onyxia=0}}}
assert(highlights()["Dragon Slayer"])
""")
print("Raid Social statistics, awards, UTC standings, retention, erasure replay, rivals and privacy passed.")
