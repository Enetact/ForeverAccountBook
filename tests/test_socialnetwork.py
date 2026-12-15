"""Play through the real event adapter with independent Lua clients and a simulated WoW group."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

root = Path(__file__).resolve().parents[1] / "ForeverAccountBook"
sources = [(root / (m+".lua")).read_text(encoding="utf8") for m in
           ("Gear","Journey","RollGames","SocialCards","SocialStats","SocialRoom","SocialNetwork")]
deliveries, sent, votes = 0, 0, 0
for count in (2, 5, 10, 20, 40):
    people=[f"Tester{i:02d} Vale" for i in range(count)]
    clients=[]
    queue=[]
    stamp=1797331000
    def clock():
        return stamp
    def send(sender,prefix,msg,ch,target=None):
        assert prefix=="FAB340" and len(msg.encode())<=238
        assert ch in ("PARTY","RAID","WHISPER") and "PRIVATE" not in msg
        assert ("V~" == msg[:2]) == (ch=="WHISPER")
        if target: assert target==people[0] and ch=="WHISPER"
        queue.append((sender,prefix,msg,ch,target))
        return 0
    def run(code):
        for c in clients:
            c.execute(code)
    def pump(steps=20):
        global stamp, deliveries,sent,votes
        for step in range(steps):
            if step%5==0: stamp+=1
            run('S.tick(0.2)')
            while queue:
                n,p,m,ch,target=queue.pop(0)
                sent+=1
                if target: votes+=1
                for j,c in enumerate(clients):
                    if people[j]!=n and (not target or people[j]==target):
                        c.globals().incoming(p,m,ch,n)
                        deliveries+=1
    for index,person in enumerate(people):
        lua=LuaRuntime(unpack_returned_tuples=True)
        clients.append(lua)
        gl=lua.globals()
        gl.GetServerTime=clock
        gl.deliver=send
        gl.roster=lua.table_from(people)
        gl.position=index+1
        lua.execute(r'''
ns={key="hero"}; time=os.time; date=os.date; frames={}
hero={name=roster[position],notes="PRIVATE",gold=1234567,raidSocial={keep=true,names=true,share=true}}
ForeverAccountBookDB={characters={hero=hero},ui={}}
function CreateFrame()
    local f={e={}};frames[#frames+1]=f
    function f:RegisterEvent(e) self.e[e]=true end
    function f:SetScript(k,fn) self[k]=fn end
    return f
end
function emit(e,...) for _,f in ipairs(frames) do if f.e[e] then f:OnEvent(e,...) end end end
function incoming(...) emit("CHAT_MSG_ADDON",...) end
function InCombatLockdown() return fighting end
function IsInRaid() return #roster>5 or convert end
function IsInGroup() return true end
function GetNumGroupMembers() return #roster end
function GetRaidRosterInfo(i) return roster[i],0,math.ceil(i/5) end
function UnitNameUnmodified(u)
    local i=u=="player" and position or tonumber(u:match("(%d+)"))
    if u:find("party") and i>=position then i=i+1 end
    return roster[i]:match("^(%S+) (.+)$")
end
function UnitClass(u) local n=UnitNameUnmodified(u);return n,n=="Tester00" and "PRIEST" or "MAGE" end
function UnitIsConnected() return true end
function SendChatMessage() error("No ordinary chat") end
function issecretvalue(v) return v==private end
private={}
C_ChatInfo={RegisterAddonMessagePrefix=function(p) assert(p=="FAB340");return 0 end,
    SendAddonMessage=function(...) return deliver(hero.name,...) end,
    AreOutgoingAddonChatMessagesRestricted=function() return blocked end}
RANDOM_ROLL_RESULT="%s rolls %d (%d-%d)"
ns.PullSummary={summary=function() return {active=true,attempts=9,kills=4,elapsed=1234,name="Synthetic visit"} end}
''')
        for src in sources: lua.execute(src,"ForeverAccountBook",gl.ns)
        lua.execute('S=ns.RaidSocial; assert(S.enable(true)); o=S.options(); assert(S.me==hero.name)')
    host=clients[0]
    pump()
    run('assert(S.peers[roster[position%#roster+1]].compatible);assert(S.channel==((#roster>5) and "RAID" or "PARTY"))')
    host.execute("assert(S.host(false))")
    pump()
    run('if position>1 then assert(S.join(roster[1],true)) end')
    pump(22+count*3)
    run('r=S.room;assert(#S.lineup(r)==#roster and not r.replaying, position.." "..r.seq)')
    if count==5:
        run('convert=true;emit("GROUP_ROSTER_UPDATE")')
        pump()
        run('assert(S.channel=="RAID" and S.room==r);convert=false;emit("GROUP_ROSTER_UPDATE")')
        pump()
        run('assert(S.channel=="PARTY" and S.room==r)')
    run('''
local seq=r.seq
incoming(S.prefix,"E~"..r.id.."~"..(seq+1).."~Z",S.channel,"Stranger")
incoming(S.prefix,"E~"..r.id.."~"..(seq+1).."~Z","GUILD",roster[1])
incoming(S.prefix,private,S.channel,roster[1])
incoming(S.prefix,string.rep("D",255),S.channel,roster[1])
incoming("OTHER","D",S.channel,roster[1])
incoming(S.prefix,"H~1.0~0~0~99999",S.channel,roster[1])
assert(not r.closed and seq==r.seq)
''')
    def start(k,i,extra=""):
        host.execute(f'o.kind="{k}";o.mode={i};o.seconds=0;{extra} assert(S.begin())')
        pump(20)
        run(f'assert(r.game.kind=="{k}" and r.game.id=={host.eval("r.game.id")} and not r.replaying)')
    def same():
        target=host.eval('r.seq.."|"..r.games.."|"..table.concat(r.game.t.winners,",")')
        for c in clients:
            assert c.eval('r.seq.."|"..r.games.."|"..table.concat(r.game.t.winners,",")')==target
            c.execute('assert(r.game.t.done);for _,v in ipairs(ns.issues) do error(v.section.." "..v.message) end')
    start("roll",1,"o.hi=97")
    run('emit("PLAYER_REGEN_DISABLED");emit("CHAT_MSG_SYSTEM","Tester00 Vale rolls 96 (1-97)")')
    pump(8)
    run('assert(#r.game.rolls==0);emit("PLAYER_REGEN_ENABLED")')
    pump()
    host.execute('''
emit("CHAT_MSG_SYSTEM","Tester00 Vale rolls 96 (1-100)")
assert(#r.game.rolls==0)
for i,n in ipairs(roster) do
    local m=n.." rolls "..i.." (1-97)"
    for twice=1,2 do emit("CHAT_MSG_SYSTEM",m,"","","","","","","","","",i) end
end
assert(#r.game.rolls==#roster and r.game.t.winners[1]==roster[#roster])
''')
    pump(10+count*2)
    same()
    start("bingo",5,'o.theme=6;o.size=5;o.custom={"Fish together","Borrow a book"}')
    run('assert(r.game.t.cards[hero.name].cells[1]==r.game.t.cards[roster[1]].cells[1])')
    for square in range(1,6):
        clients[(square-1)%count].execute(f'assert(S.action({square}))')
        pump(5)
    same()
    run('assert(#r.game.t.winners==#roster)')
    for kind,mode in (("trivia",2),("guess",4),("hunt",1),("predict",1),("vote",1)):
        start(kind,mode)
        if kind=="vote":
            run('assert(S.action(1));assert(not S.action(2))')
        elif kind in ("trivia","guess"):
            run('assert(S.action(position==1 and r.game.t.question.correct or r.game.t.question.correct%4+1))')
        else:
            run('assert(S.action(position%3+1))')
        pump(20+count*2)
        if kind in ("predict","vote","hunt"):
            host.execute('assert(S.finish(2))')
            pump()
        same()
        if kind=="vote":
            run('assert(r.game.t.count==#roster and r.game.t.winners[1]==roster[1]);if position>1 then assert(not next(r.votes)) end')
        elif kind in ("trivia","guess"):
            run('assert(#r.game.t.winners==1 and r.game.t.winners[1]==roster[1])')
    host.execute('assert(S.publish("Q~Team highlight"));assert(S.publish("F~4~9~1234"))')
    pump()
    run('assert(S.saveCard());assert(S.prefs().cards[1].quote=="Team highlight");assert(S.board("all")[hero.name].games==6)')
    start("bingo",8,"o.seconds=30")
    clients[-1].execute("assert(S.action(1))")
    pump(5)
    run('fighting=true; emit("PLAYER_REGEN_DISABLED")')
    pump(200)
    run('assert(not r.game.t.done); fighting=false; emit("PLAYER_REGEN_ENABLED")')
    pump(180)
    same()
    run('assert(r.game.t.winners[1]==roster[#roster])')
    run('blocked=true;assert(not S.delivery())')
    pump(11)
    run('blocked=false;assert(S.enable(false));assert(not S.room and not S.channel and #S.out==0)')
    pump(40)
    run('assert(#S.out==0 and not next(S.peers) and #ns.issues==0)')
    if count==5:
        host.execute("""
assert(S.host(true));assert(S.guest(roster[2]));o.kind='trivia';o.mode=1;o.seconds=0
assert(not S.begin())
S.prefs().guestQuiz=true;assert(S.begin());local t=S.room.game.t
emit('CHAT_MSG_PARTY','A',roster[3]);emit('CHAT_MSG_PARTY','answer A',roster[2])
emit('CHAT_MSG_PARTY',private,roster[2]);assert(t.answered==0)
emit('CHAT_MSG_PARTY','B',roster[2]);emit('CHAT_MSG_PARTY','A',roster[2])
assert(t.answers[roster[2]]==2 and t.answered==1)
assert(S.action(1));assert(t.done and #S.out==0 and #ns.issues==0)
""")
    print(f"PASS • {count} clients, gameplay, membership, permissions, combat, replay and standings")
assert votes==sum(n-1 for n in (2,5,10,20,40))
print(f"PASS • {sent} sends, {deliveries} deliveries and {votes} host-only ballots")
