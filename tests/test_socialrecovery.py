"""Exercise network recovery with isolated Lua 5.1 clients on a simulated WoW group."""
from pathlib import Path

from lupa.lua51 import LuaRuntime


root = Path(__file__).resolve().parent.parent / "ForeverAccountBook"
modules = ("RollGames", "SocialCards", "SocialStats", "SocialRoom", "SocialNetwork")
sources = [(root / (module + ".lua")).read_text(encoding="utf-8") for module in modules]
names = ["Air Caller", "Blue Fox", "Cinder Moon", "Dawn Step", "Echo Lake"]
client_api = r"""
date=os.date
hero={name=roster("player"),class="PRIEST",raidSocial={keep=true,share=true,names=true}}
ns={build="3.4.0",Journey={clock=clock,player=function() return hero end},
    PullSummary={summary=function() return {name="Raid"} end},
    Gear={read=function(fn,...) if fn then return fn(...) end end}}
function CreateFrame()
    return {RegisterEvent=function() end,SetScript=function(f,e,fn) f[e]=fn;driver=f end}
end
function ns.Trap(_,fn,...) return fn(...) end
function fire(e,...) driver:OnEvent(e,...) end
function SendChatMessage() error("Unexpected visible chat") end
RANDOM_ROLL_RESULT="%s rolls %d (%d-%d)"
C_ChatInfo={RegisterAddonMessagePrefix=function() return 0 end,SendAddonMessage=net}
function UnitNameUnmodified(unit)
    local n=roster(unit)
    if n then return n:match("^(%S+) (.+)$") end
end
function UnitFullName(unit) local n=roster(unit);return n,"Realm" end
function UnitClass(unit) return "Priest","PRIEST" end
function GetRaidRosterInfo(i)
    local n,_,group=roster("raid"..i)
    return n,nil,group
end
function UnitIsConnected(unit) local _,online=roster(unit);return online end
function IsInRaid() return raid() end
function GetNumGroupMembers() return groupSize() end
"""


class Client:
    def __init__(self, group, index):
        self.index = index
        self.name = group.names[index]
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.api = self.lua.globals()
        self.api.clock = lambda: group.clock
        self.api.net = lambda *args: group.send(self, *args)
        self.api.roster = lambda unit: group.roster(self, unit)
        self.api.groupSize = lambda: len(group.names)
        self.api.raid = lambda: group.raid
        self.run = self.lua.execute
        self.run(client_api)
        for source in sources:
            self.run(source, "ForeverAccountBook", self.api.ns)
        self.social = self.api.ns.RaidSocial
        self.api.S = self.social
        self.run("assert(S.enable(true))")

    @property
    def room(self):
        return self.social.room

    def begin(self, kind="roll", mode=1):
        options = self.social.options()
        options.kind = kind
        options.mode = mode
        self.run("assert(S.begin())")


class Group:
    def __init__(self, count=3):
        self.names = names[:count] if count <= 5 else [f"P{i:02} Person" for i in range(count)]
        self.teams = [i // 5 + 1 for i in range(count)]
        self.raid = True
        self.offline = set()
        self.clock = 1797000000
        self.packets = []
        self.drop = lambda source, target, message: False
        self.sent = 0
        self.deliveries = 0
        self.violations = []
        self.clients = [Client(self, i) for i in range(count)]
        self.advance(4)
        host = self.clients[0]
        host.run("assert(S.host(false))")
        self.advance(3)
        for client in self.clients[1:]:
            assert client.social.join(host.name, True)[0]
        self.advance(20)
        self.verify()

    def roster(self, client, unit):
        if unit == "player":
            index = client.index
        elif unit.startswith("party"):
            index = int(unit[5:]) - 1
            if index >= client.index:
                index += 1
        else:
            index = int(unit[4:]) - 1
        if 0 <= index < len(self.names):
            return self.names[index], index not in self.offline, self.teams[index]

    def send(self, client, prefix, message, channel, recipient=None):
        # WoW calls are protected by pcall. Report violations outside the Lua stack.
        if len(message.encode("utf8")) > 238 or prefix != "FAB340":
            self.violations.append("Invalid payload or prefix")
        if message.startswith("V~"):
            if channel != "WHISPER" or recipient != client.room.host:
                self.violations.append("Ballot left the private transport")
        elif channel != ("RAID" if self.raid else "PARTY") or recipient is not None:
            self.violations.append("Unexpected channel")
        self.sent += 1
        self.packets.append((client, prefix, message, channel, recipient))
        return 0

    def advance(self, seconds):
        for step in range(int(seconds * 10)):
            if step % 10 == 0:
                self.clock += 1
            for client in self.clients:
                if client.index not in self.offline:
                    client.social.tick(0.1)
            for source, prefix, msg, channel, recipient in self.packets:
                for target in self.clients:
                    if target is source or target.index in self.offline:
                        continue
                    if recipient and recipient != target.name:
                        continue
                    if not self.drop(source, target, msg):
                        target.social.receive(prefix, msg, channel, source.name + "-Realm")
                        self.deliveries += 1
            self.packets.clear()
            assert not self.violations, self.violations

    def reload(self, index, host=0):
        old = self.clients[index].social.prefs()
        client = Client(self, index)
        client.social.prefs().nonce = old.nonce
        self.clients[index] = client
        self.advance(4)
        assert client.social.join(self.clients[host].name, True)[0]
        self.advance(20)
        return client

    def disconnect(self, index, offline=True):
        if offline:
            self.offline.add(index)
        else:
            self.offline.remove(index)
        self.event("UNIT_CONNECTION")

    def event(self, event):
        for client in self.clients:
            if client.index not in self.offline:
                client.api.fire(event)

    def verify(self):
        states = []
        for client in self.clients:
            if client.index not in self.offline:
                assert client.room and not client.room.replaying, client.name
                states.append(client.run("return S.room.host, S.room.id, table.concat(S.room.log, '\\n')"))
        assert len(set(states)) == 1, [(name, rid, len(log)) for name, rid, log in states]


def reload_bingo():
    group = Group()
    host, player, _ = group.clients
    host.begin("bingo", 2)
    group.advance(3)
    player.social.action(1)
    player.social.action(3)
    group.advance(2)
    assert host.room.game.t.cards[player.name].count == 2
    player = group.reload(1)
    group.verify()
    assert player.room.game.t.cards[player.name].count == 2
    player.social.action(4)
    group.advance(3)
    assert host.room.game.t.cards[player.name].count == 3


def missing_join():
    group = Group()
    host, player, _ = group.clients
    player.social.leave()
    group.advance(3)
    assert not host.room.members[player.name]
    lost = set()

    def drop_join(source, target, message):
        if source is player and target is host and message.startswith("J~") and not lost:
            lost.add(message)
            return True
        return False

    group.drop = drop_join
    assert player.social.join(host.name, False)[0]
    group.advance(24)
    group.verify()
    assert lost and not host.room.members[player.name].play


def deliberate_transfer():
    group = Group(4)
    original, second, third, _ = group.clients
    original.begin()
    # Drop every normal delivery of the transfer on the last two clients.
    group.drop = lambda a, b, msg: a is original and b.index >= 2 and "~M~" in msg
    original.run("assert(S.transfer('Blue Fox'))")
    group.advance(16)
    group.verify()
    second.social.native("Cinder Moon rolls 51 (1-100)", 898)
    second.social.native("Blue Fox rolls 52 (1-100)", 898)
    group.advance(3)
    assert second.room.game.t.actions == 1
    second.run("assert(S.transfer('Cinder Moon'))")
    group.advance(5)
    group.verify()
    # Replaying two historical transfers must keep the current host authoritative.
    group.reload(3, host=2)
    group.verify()
    assert third.room.host == third.name


def long_replay():
    group = Group()
    host, player, _ = group.clients
    lost = set()

    def lose_start(source, target, message):
        if source is host and target is player and "~S~" in message and not lost:
            lost.add(message)
            return True
        return False

    group.drop = lose_start
    host.begin("roll", 3)
    group.advance(2)
    assert lost
    for i in range(220):
        name = host.room.game.t.turn
        host.social.native(f"{name} rolls 100 (1-100)", i + 51)
        if i % 20 == 0:
            group.advance(5)
    group.advance(15)
    group.verify()
    assert player.room.game.t.actions == 220
    group.reload(2)
    group.advance(120)
    group.verify()


def lost_host():
    group = Group()
    original, successor, third = group.clients
    original.begin()
    group.advance(2)
    # A roster member cannot take over a room by announcing a new host.
    claim = f"H~3.4.0~{original.room.id}~300~0~Play~{original.name}"
    for client in (original, third):
        client.social.receive("FAB340", claim, "RAID", successor.name)
        assert client.room.host == original.name
    group.disconnect(0)
    group.advance(3)
    group.disconnect(0, False)
    group.advance(8)
    group.verify()
    assert not original.room.game.t.done
    group.disconnect(0)
    group.advance(24)
    group.verify()
    assert successor.room.host == successor.name and successor.room.game.cancelled
    group.disconnect(0, False)
    group.advance(30)
    group.verify()
    group.reload(0, host=1)
    group.verify()
    successor.begin()
    group.advance(5)
    group.verify()


def private_ballots():
    group = Group(4)
    host, first, second, watch = group.clients
    watch.social.role(False)
    group.advance(2)
    host.begin("vote")
    group.advance(5)
    room = host.room
    invalid = f"V~{room.id}~{room.game.id}~1~1"
    host.social.receive("FAB340", invalid, "WHISPER", first.name + "-WrongRealm")
    host.social.receive("FAB340", invalid, "RAID", first.name)
    assert not room.votes[first.name]
    host.social.action(2)
    first.social.action(2)
    second.social.action(3)
    assert not watch.social.action(3)[0]
    group.advance(3)
    assert not watch.room.votes[first.name] and room.votes[first.name] == 2
    host.social.finish()
    group.advance(3)
    group.verify()
    assert watch.room.game.t.winners[1] == first.name
    host.begin("vote")
    group.advance(3)
    first.social.action(2)
    group.advance(2)
    group.disconnect(0)
    group.advance(30)
    group.verify()
    assert first.room.game.cancelled


def combat_and_restrictions():
    group = Group()
    host, *players = group.clients
    before = group.sent
    for client in group.clients:
        client.run("C_ChatInfo.InChatMessagingLockdown=function() return true end")
        assert not client.social.paused() and not client.social.delivery()
    group.advance(20)
    assert group.sent == before
    for client in group.clients:
        client.run("C_ChatInfo.InChatMessagingLockdown=nil")
        client.run("IsEncounterInProgress=function() return true end")
        assert client.social.paused() and not client.social.delivery()
        client.run("IsEncounterInProgress=nil")
    for start, end in (("PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED"),
                       ("PLAYER_LEAVING_WORLD", "PLAYER_ENTERING_WORLD")):
        before = group.sent
        group.event(start)
        group.advance(90)
        assert not host.social.delivery() and group.sent == before
        group.event(end)
        group.advance(20)
        group.verify()
    for player in players:
        player.run("C_ChatInfo.AreOutgoingAddonChatMessagesRestricted=function() return true end")
    group.advance(70)
    host.begin("trivia")
    group.advance(4)
    for client in group.clients:
        client.social.action(1)
    group.advance(2)
    for player in players:
        player.run("C_ChatInfo.AreOutgoingAddonChatMessagesRestricted=nil")
    group.advance(30)
    group.verify()
    assert host.room.game.t.done
    host.run("C_ChatInfo.AreOutgoingAddonChatMessagesRestricted=function() return true end")
    group.advance(90)
    host.run("C_ChatInfo.AreOutgoingAddonChatMessagesRestricted=nil")
    group.advance(30)
    group.verify()


def subgroup_snapshots():
    group = Group()
    host, _, moved = group.clients
    group.teams[2] = 2
    group.event("GROUP_ROSTER_UPDATE")
    group.advance(3)
    host.begin("roll", 11)
    group.advance(3)
    group.verify()
    assert host.room.game.meta[moved.name].group == 2
    group.teams[2] = 3
    group.event("GROUP_ROSTER_UPDATE")
    group.advance(3)
    group.verify()
    assert host.room.members[moved.name].group == 3
    assert host.room.game.meta[moved.name].group == 2
    host.run("assert(S.publish('X'))")
    group.advance(1)
    group.raid = False
    group.event("GROUP_ROSTER_UPDATE")
    group.advance(6)
    group.verify()
    assert host.room.members[moved.name].group == 1
    # Replacing every other member must clear the old room and all its pending messages.
    host.run("assert(S.publish('Q~Secret quote'))")
    group.names[1:] = ["Other Player", "New Friend"]
    host.social.scan(True)
    host.run("assert(not S.room); for _,packet in ipairs(S.out) do assert(not packet[1]:find('Secret')) end")


def endurance():
    group = Group(40)
    host = group.clients[0]
    for index, kind in enumerate(["roll", "trivia", "bingo", "vote", "predict"] * 4):
        host.begin(kind, 2 if kind == "bingo" else 1)
        group.advance(3)
        for player in group.clients:
            if kind == "roll":
                line = f"{player.name} rolls {player.index + 1} (1-100)"
                host.social.native(line, player.index + index * 1000 + 10)
            elif kind == "bingo":
                for tile in [1, 2, 3]:
                    player.social.action(tile)
            elif kind == "trivia":
                player.social.action(1 + player.index % 4)
            else:
                player.social.action(player.index + 1)
        group.advance(35 if kind == "bingo" else 14)
        if kind in ("bingo", "vote"):
            host.social.finish()
        elif kind == "predict":
            host.social.finish(23)
        group.advance(4)
        assert host.room.game.t.done, (kind, index)
        group.verify()
        assert all(p.room.games == host.room.games for p in group.clients)
    assert group.deliveries > 100000
    print(f"Raid Social recovery passed, including 40 clients, 20 rounds, "
          f"{group.sent:,} simulated sends and {group.deliveries:,} recipient deliveries.")


reload_bingo()
missing_join()
deliberate_transfer()
long_replay()
lost_host()
private_ballots()
combat_and_restrictions()
subgroup_snapshots()
endurance()
