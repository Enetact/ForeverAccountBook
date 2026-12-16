"""Independent WoW clients, sharing only explicitly queued quest snapshots."""
import ast
from pathlib import Path

from lupa.lua51 import LuaRuntime

here = Path(__file__).resolve().parent
src = here.parent / "ForeverAccountBook"
mock = ast.parse((here / "test_socialnetwork.py").read_text(encoding="utf8"))
fixture = next(n.value for n in ast.walk(mock) if isinstance(n, ast.Constant)
               and isinstance(n.value, str) and "function incoming(" in n.value)
names = ["Tester00 Vale", "Tester01 Vale", "Tester02 Vale"]
clients, messages, quest_packets = [], [], []
clock = 1797112000


def deliver(sender, prefix, data, channel, target):
    assert channel in ("PARTY", "RAID") and not target and prefix == "FAB340"
    assert "PRIVATE" not in data and len(data.encode()) <= 238
    if data.startswith("Q1~"):
        quest_packets.append((channel, data))
    messages.append((sender, prefix, data, channel))
    return 0


def all_clients(code):
    for lua in clients:
        lua.execute(code)


def pump():
    for _ in range(12):
        all_clients("S.tick(.2)")
        while messages:
            sender, prefix, data, channel = messages.pop(0)
            for i, lua in enumerate(clients):
                if sender != names[i]:
                    lua.globals().incoming(prefix, data, channel, sender)


for index, name in enumerate(names):
    lua = LuaRuntime(unpack_returned_tuples=True)
    clients.append(lua)
    g = lua.globals()
    g.GetServerTime = lambda: clock
    g.roster = lua.table_from(names)
    g.position = index + 1
    g.deliver = deliver
    lua.execute(fixture)
    for mod in ("Gear", "Journey", "RollGames", "SocialCards", "SocialStats", "SocialRoom", "SocialNetwork"):
        lua.execute((src / f"{mod}.lua").read_text(encoding="utf8"), "ForeverAccountBook", g.ns)
    lua.execute(r"""
        S=ns.RaidSocial
        hero.active={{id=777,title="PRIVATE",done=position==1},{id=800+position,done=false}}
        hero.questAt=GetServerTime()
        function qs(a) return S.questSync(hero,a) end
        emit("PLAYER_LOGIN")
        assert(not qs("toggle").enabled and #S.out==0 and not S.prefs().enabled)
        assert(S.enable(true) and not qs().enabled)
    """)

one, two, three = clients
pump()
one.execute('assert(qs("toggle").enabled and #S.out==0)')
two.execute('assert(qs("toggle").enabled and #S.out==0)')
one.execute('assert(qs("send").note:find("Queued"));qs("send");assert(#S.out==1)')
pump()
assert quest_packets == [("PARTY", "Q1~777R,801A")]
two.execute(r"""
    local q=qs()
    assert(q.peers==1 and q.matches[777]==1 and not q.matches[801])
    assert(q.ready[777]==1 and not q.same[777])
    assert(q.reported[801]==1 and not q.reported[777])
    assert(not S.questSync({},"send").enabled and #S.out==0)
    assert(qs("send").note:find("Queued"))
""")
three.execute('assert(not qs().enabled and qs("toggle").peers==0);qs("send")')
pump()
one.execute("assert(qs().matches[777]==2 and not qs().ready[777])")
two.execute("assert(qs().same[777]==1 and qs().ready[777]==1)")
three.execute("assert(qs().peers==1 and qs().same[777]==1)")
assert len(quest_packets) == 3

clock += 11
two.execute(r"""
    local bad={"Q1~", "Q1~777A,", "Q1~,777A", "Q1~777A,777R", "Q1~777A~", "Q1~0A",
        "Q1~777Z", "Q1~01R", "Q1~777A,10000000A", "Q1~777A,1.2R", "Q1~777A|foo"}
    for _,packet in ipairs(bad) do incoming(S.prefix,packet,"PARTY",roster[1]) end
    for _,ch in ipairs({"RAID","WHISPER","GUILD"}) do incoming(S.prefix,"Q1~777A",ch,roster[1]) end
    incoming(S.prefix,"Q1~777A","PARTY","Stranger")
    incoming(S.prefix,private,"PARTY",roster[1])
    assert(qs().ready[777]==1 and qs().peers==2)
    S.peers[roster[1]].compatible=false
    incoming(S.prefix,"Q1~777A","PARTY",roster[1])
    assert(qs().peers==1)
    S.peers[roster[1]].compatible=true
    incoming(S.prefix,"Q1~777R","PARTY",roster[1])
    incoming(S.prefix,"Q1~777A","PARTY",roster[1])
    assert(qs().ready[777]==1)
    blocked=true;qs("send");blocked=false;assert(#S.out==0)
    emit("PLAYER_REGEN_DISABLED");qs("send");assert(#S.out==0);emit("PLAYER_REGEN_ENABLED")
""")
pump()
one.execute(r"""
    qs("send");assert(#S.out==1)
    assert(not qs("toggle").enabled and #S.out==0 and qs().peers==0 and not next(qs().reported))
    qs("toggle");qs("send");assert(#S.out==0)
""")
two.execute('qs("send");emit("PLAYER_REGEN_DISABLED");assert(#S.out==0);emit("PLAYER_REGEN_ENABLED")')
three.execute('qs("send");hero.active[1].done=true')
pump()
assert len(quest_packets) == 3
for _ in range(11):
    clock += 12
    pump()
all_clients("assert(qs().enabled and qs().peers==0 and not next(qs().matches) and not next(qs().reported))")
one.execute('qs("send")')
all_clients('convert=true;emit("GROUP_ROSTER_UPDATE")')
pump()
assert len(quest_packets) == 3
all_clients('assert(not qs().enabled and S.channel=="RAID");qs("toggle")')
two.execute(r"""
    hero.active={{id=private},{id=0},{id=1,done=private},{id=3.5}}
    for i=1,35 do hero.active[#hero.active+1]={id=9000000+i,done=true} end
    qs("send")
""")
pump()
assert quest_packets[-1] == ("RAID", "Q1~" + ",".join(f"{9000000+i}R" for i in range(1, 26)))
one.execute('assert(qs().peers==1 and not next(qs().matches))')
clock += 11
one.execute('qs("send")')
clock += 6
pump()
assert len(quest_packets) == 4
one.execute('qs("send");emit("PLAYER_LOGOUT");assert(not qs().enabled and #S.out==0)')
two.execute('emit("PLAYER_LOGIN");assert(not qs().enabled and qs().peers==0)')
three.execute('roster={hero.name};position=1;emit("GROUP_ROSTER_UPDATE");S.tick(1);assert(not qs().enabled and not S.channel)')
all_clients('assert(S.enable(false) and #S.out==0 and not qs().enabled and #ns.issues==0)')
print("PASS - manual party and raid matching, stages, privacy, expiry, rate limits, queue safety and exit")
