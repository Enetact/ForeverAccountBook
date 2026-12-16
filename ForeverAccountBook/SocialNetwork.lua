-- Group traffic only, except player-requested ballots delivered directly to the current host.
-- Never echo into chat. Stop sending on lockdown, character change, group exit or opt-out.
local _,ns=...
local S,J,read=ns.RaidSocial,ns.Journey,ns.Gear.read
local PREFIX="FAB340"
S.prefix=PREFIX
local now=J.clock
local function hidden(v) return issecretvalue and issecretvalue(v) end
local function blocked(fn)
    if not fn then return false end
    local ok,x=pcall(fn)
    return not ok or hidden(x) or x
end
function S.paused()
    return S.transition or S.combat or blocked(InCombatLockdown) or blocked(IsEncounterInProgress)
end
local function canSend()
    return not S.paused() and not blocked(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown)
        and not blocked(C_ChatInfo and C_ChatInfo.AreOutgoingAddonChatMessagesRestricted)
end
local function senderAPI() return C_ChatInfo and C_ChatInfo.SendAddonMessage end
-- Quest sharing lives only for this group and this login. The group transport
-- is public to its members. Opting in to receive never sends a quest list.
local sharing,shareAfter,loginAt
local function cancelQuests()
    for i=#S.out,1,-1 do
        if S.out[i].questAt then table.remove(S.out,i) end
    end
end
local function stopSharing()
    sharing=nil
    cancelQuests()
end
function S.delivery()
    return S.owner~=nil and S.owner==J.player() and S.prefs().enabled==true and S.channel~=nil
        and senderAPI()~=nil and canSend()
end
local function clear()
    sharing,shareAfter=nil,nil
    S.room=nil;S.peers={};S.roster={};S.out={};S.rates={};S.auto={};S.lines={}
    S.wait=0;S.last=0;S.channel=nil;S.me=nil;S.info=nil;S.owner=J.player()
    S.hello=nil;S.failures=0;S.turn=nil;S.voted=nil;S.rescan=nil
end
clear()
function S.dirty() S.redraw=true end
local function queue(msg,target)
    if not S.prefs().enabled or not S.channel or #msg>238 or #S.out>=256 or S.owner~=J.player() then return false end
    S.out[#S.out+1]={msg,target}
    return true
end
local function questPeer(name,stamp)
    local p,d=S.peers[name],S.roster[name]
    return name~=S.me and d and d.online and p and p.compatible and p.seen<=stamp and stamp-p.seen<=60
end
local function questList(c)
    local ids,lines={},{}
    if not c.active or (loginAt and (not c.questAt or c.questAt<loginAt-1)) then return ids end
    for _,q in ipairs(c.active) do
        local id=not hidden(q.id) and S.integer(q.id,1,9999999)
        if id and not ids[id] and not hidden(q.done) then
            ids[id]=q.done==true and "R" or "A"
            if #lines<25 then lines[#lines+1]=id..ids[id] end
        end
    end
    return ids,#lines>0 and ("Q1~"..table.concat(lines,",")) or nil
end
local function receiveQuests(n,data,stamp)
    if not sharing or S.paused() or not questPeer(n,stamp) then return end
    local previous=sharing[n]
    if previous and stamp-previous.at<10 then return end
    local ids,count={},0
    for item in (data:sub(4)..","):gmatch("(.-),") do
        local digits,stage=item:match("^([1-9]%d*)([AR])$")
        if not digits or #digits>7 or count>=25 then return end
        local id=tonumber(digits)
        if ids[id] then return end
        ids[id]=stage
        count=count+1
    end
    if count>0 then
        sharing[n]={at=stamp,ids=ids}
        S.dirty()
    end
end
local function pruneQuests(stamp)
    if not sharing then return end
    for n,p in pairs(sharing) do
        if not questPeer(n,stamp) or p.at>stamp or stamp-p.at>=120 then sharing[n]=nil;S.dirty() end
    end
end
function S.questSync(c,action)
    local out={enabled=false,matches={},ready={},same={},reported={},peers=0,note="Join a group and enable discovery in Party."}
    if not c or c~=J.player() or S.owner~=c or not S.channel or not S.prefs().enabled then return out end
    if action=="toggle" and sharing then
        stopSharing()
    elseif S.rescan or S.paused() then
        out.enabled=sharing~=nil
        out.note="Matching paused until the group is available."
        return out
    elseif action=="toggle" then sharing={} end
    if not sharing then
        out.note="Matching off. Enable to receive. Send shares IDs and stages with the group."
        return out
    end
    local stamp=now()
    local own,msg=questList(c)
    pruneQuests(stamp)
    out.enabled=true
    for _,p in pairs(sharing) do
        out.peers=out.peers+1
        for id,stage in pairs(p.ids) do
            -- Local, anonymous count of active objectives, including catch-up
            -- leads outside our own log. Never infer a missing player's stage.
            if stage=="A" then out.reported[id]=(out.reported[id] or 0)+1 end
            if own[id] then
                out.matches[id]=(out.matches[id] or 0)+1
                if stage=="R" then out.ready[id]=(out.ready[id] or 0)+1 end
                if stage==own[id] then out.same[id]=(out.same[id] or 0)+1 end
            end
        end
    end
    out.note=out.peers.." reports • Expire in 2 min. Send shares up to 25 IDs and stages with the group."
    if action=="send" then
        if not msg then out.note="No current quests to share."
        elseif shareAfter and stamp<shareAfter then out.note="Send again in "..(shareAfter-stamp).."s."
        elseif not S.delivery() or not queue(msg) then out.note="Unable to queue. Try again when group chat is available."
        else
            S.out[#S.out].questAt=stamp
            shareAfter=stamp+10
            out.note="Queued IDs and stages for the current "..S.channel:lower().."."
        end
    end
    return out
end
function S.flush()
    if #S.out==0 or S.rescan or not canSend() then return end
    if not S.prefs().enabled or S.owner~=J.player() or not S.channel then S.out={};return end
    local m=S.out[1]
    local dst=m[2]
    if m.questAt then
        local age=now()-m.questAt
        local _,current=questList(J.player())
        if not sharing or dst or age<0 or age>5 or m[1]~=current then table.remove(S.out,1);return end
    end
    local r=S.room
    if dst then
        local g=r and r.game
        local mark=g and "V~"..r.id.."~"..g.id.."~"
        if not g or r.closed or dst~=r.host or g.kind~="vote" or g.t.done or m[1]:sub(1,#mark)~=mark then
            table.remove(S.out,1);return
        end
        if not S.roster[dst] or not S.roster[dst].online then
            table.remove(S.out,1);S.voted=nil;S.info="Host unavailable • try voting again.";S.dirty();return
        end
    end
    local sender=senderAPI()
    if not sender then S.info="Messaging unavailable • try a local table.";S.out={};return end
    local ok,result=pcall(sender,PREFIX,m[1],dst and "WHISPER" or S.channel,dst)
    if ok and not hidden(result) and (result==0 or result==true) then
        table.remove(S.out,1);S.failures=0
    else
        S.failures=(S.failures or 0)+1
        S.wait=math.min(5,S.failures)
        S.info="Delivery unavailable • waiting for group chat.";S.dirty()
        if S.failures>=5 then
            if dst then S.voted=nil;S.info="Vote delivery failed • try again." end
            table.remove(S.out,1);S.failures=0
        end
    end
end
function S.resolve(sender)
    if hidden(sender) or not S.safe(sender,128) then return end
    if S.roster[sender] then return sender end
    local found
    for name,d in pairs(S.roster) do
        if sender==d.full or sender==d.first or sender==d.qualified then
            if found then return end
            found=name
        end
    end
    return found
end
local function present(unit,idx)
    local a,b=read(UnitNameUnmodified or UnitName,unit)
    local full,realm=read(UnitFullName,unit)
    local _,class=read(UnitClass,unit)
    local n=S.safe(a,48) and (a..(S.safe(b,48) and " "..b or "")) or full
    if not S.safe(n,88) then return end
    local group=1
    if idx then
        local _,_,v=read(GetRaidRosterInfo,idx);group=S.integer(v,1,8) or 1
    end
    if not S.safe(realm,48) then realm=read(GetNormalizedRealmName) end
    local alias=S.safe(full,88) and (full..(S.safe(realm,48) and "-"..realm or "")) or n
    if not S.roster[n] or idx then
        S.roster[n]={class=S.safe(class,16) and class or "UNKNOWN",group=group,first=a,full=alias,qualified=S.safe(realm,48) and n.."-"..realm,
            online=read(UnitIsConnected,unit)~=false}
    end
    return n
end
local function announce(priority)
    local r=S.room
    local h=r and r.host==S.me and r.sharedMode and not r.closed
    local role=r and r.sharedMode and r.members[S.me]
    -- Repeat only this client's own handoff. The recipient may have dropped
    -- the original event and cannot accept an unsigned change of host.
    local forward=r and not h and r.sharedMode and not r.closed and r.forward
    local sent=queue(table.concat({"H",ns.build,h and r.id or "-",h and r.seq or 0,
        h and S.timeLeft() or 0,role and (role.play and "Play" or "Watch") or "Lobby",
        h and r.predecessor or "-",forward and r.id or "-",forward or 0,
        forward and r.log[forward]:sub(3) or "-"},"~"))
    if priority and sent then table.insert(S.out,1,table.remove(S.out)) end
    return sent
end
local member
function S.scan(force,guests)
    if not J.player() then return end
    if S.owner~=J.player() then clear() end
    if S.paused() then S.rescan=true;return end
    S.rescan=nil
    local old,channel=S.roster,S.channel
    S.roster={}
    S.me=present("player") or J.player().name
    if not S.safe(S.me,88) then S.me=nil;S.channel=nil;S.out={};stopSharing();return end
    S.roster[S.me]=S.roster[S.me] or {class=J.player().class or "UNKNOWN",group=1,online=true}
    local enabled=S.prefs().enabled
    local players=enabled or guests or (S.room and S.room.guests)
    local raid=players and read(IsInRaid)
    local count=players and S.integer(read(GetNumGroupMembers),2,40)
    S.channel=enabled and count and (raid and "RAID" or "PARTY") or nil
    if count then
        for i=1,(raid and count or count-1) do present((raid and "raid" or "party")..i,raid and i) end
    end
    local change=false;local common=false
    for n in pairs(old) do if not S.roster[n] then change=true elseif n~=S.me then common=true end end
    for n in pairs(S.roster) do if not old[n] then change=true end end
    for n in pairs(S.peers) do if not S.roster[n] then S.peers[n]=nil;S.rates[n]=nil end end
    if not S.channel or channel~=S.channel or change then stopSharing() else pruneQuests(now()) end
    local r=S.room
    if not count or change and not common then
        S.out={}
        if r and r.sharedMode then S.room=nil;r=nil;S.info="Group changed • the shared table closed." end
    end
    if r and r.host==S.me and not r.closed then
        -- New snapshots control the next lineup. An active game keeps its original teams.
        local refresh={}
        for n,m in pairs(r.members) do
            local d=S.roster[n]
            if d and d.online and (d.class~=m.class or d.group~=m.group) then refresh[#refresh+1]=n end
        end
        for _,n in ipairs(refresh) do
            local m=r.members[n]
            member(n,m.play,m.remember,m.guest)
        end
    end
    if enabled and count and (force or change) then
        queue("D");announce();S.last=now()
    end
    S.dirty()
end
local registered
function S.enable(on)
    local c=J.player()
    if not c then return false end
    if on and not registered then
        local fn=C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix
        local ok,res=pcall(fn,PREFIX)
        if not ok or hidden(res) or not (res==true or res==0 or res==1) then
            return false,"Addon messaging is unavailable. Local play still works."
        end
        registered=true
    end
    clear()
    S.prefs().enabled=on and true or false
    S.scan(true)
    return true,on and "Discovery on • group members can see your version." or "Discovery off • local play only."
end
local function broadcast(r,i)
    return queue("E~"..r.id.."~"..i.."~"..r.log[i])
end
local function update(r,old)
    local g=r.game
    if g and g~=old then S.auto={};S.voted=nil end
    if g and (g.t.done or g.t.locked) then r.timer=nil end
    local turn=g and not g.t.done and g.t.turn
    if turn==S.me and turn~=S.turn and S.prefs().sound and not r.replaying then
        read(PlaySound,8959,"SFX")
    end
    S.turn=turn;S.dirty()
end
function S.publish(line)
    local r=S.room
    if not r or r.host~=S.me or S.paused() or S.owner~=J.player() then return false,"Host unavailable or paused." end
    if r.sharedMode and #S.out>=250 then return false,"Let messages catch up." end
    if r.seq>=6400 then return false,"Table limit reached. Start a new table." end
    local old=r.game
    local ok,err=S.reduce(r,line)
    if not ok then return false,err end
    if r.sharedMode then
        broadcast(r,r.seq)
        if line:match("^S~") or line:match("^J~") then S.last=now()-10 end
    end
    update(r,old)
    return true
end
member=function(n,play,remember,guest)
    local d=S.roster[n]
    if not d or not d.online then return false,"Player unavailable." end
    return S.publish(table.concat({"J",n,d.class,d.group,play and 1 or 0,remember and 1 or 0,guest and 1 or 0},"~"))
end
function S.host(localOnly)
    if S.room and not S.room.closed then return false,"Leave the existing table first." end
    S.scan(false,localOnly)
    if not S.me or S.paused() then return false,"Wait until you are out of combat." end
    if not localOnly and not S.delivery() then
        return false,"Enable sync and join a party or raid, or choose Local."
    end
    local p=S.prefs();p.serial=((p.serial or 0)+1)%10000
    local hash=1
    for i=1,#S.me do hash=(hash*33+S.me:byte(i))%999983 end
    S.room=S.makeRoom(S.me,now().."."..hash.."."..p.serial)
    S.room.sharedMode=not localOnly;S.room.guests=localOnly;S.room.onlineAt=now()
    local ok,err=member(S.me,true,p.share)
    if not ok then S.room=nil;return false,err end
    if not localOnly then announce() end
    return true,localOnly and "Local table • only you" or "Table open • choose a game after your friends join."
end
function S.request()
    local r=S.room
    if not r or r.host==S.me or not r.sharedMode then return end
    if queue("Y~"..r.id.."~"..(r.seq+1)) then r.requested=now() end
end
function S.join(n,play)
    local p=S.peers[n]
    if not p or not p.id or not p.compatible or not S.roster[n] or not S.roster[n].online
        or not S.delivery() then return false,"No compatible open table." end
    if S.room and not S.room.closed and S.room.id~=p.id then return false,"Leave your current table first." end
    local r=S.room
    announce()
    if not r or r.closed then
        r=S.makeRoom(n,p.id);r.sharedMode=true;r.expected=p.seq;r.joinSeq=p.seq;r.replaying=true;S.room=r
    end
    S.dirty()
    local ok=queue("J~"..r.id.."~"..(play and 1 or 0).."~"..(S.prefs().share and 1 or 0))
    if ok then
        r.joinPlay=play and "1" or "0";r.joinAttempts=1
        S.request()
    end
    return ok,ok and "Joining • next round if underway." or "Let the queue clear and join again."
end
function S.role(play)
    local r=S.room
    if not r then return false end
    if r.host==S.me then return member(S.me,play,S.prefs().share) end
    r.joinPlay=play and "1" or "0"
    return queue("J~"..r.id.."~"..(play and 1 or 0).."~"..(S.prefs().share and 1 or 0))
end
function S.guest(n)
    local r=S.room
    if not r or n==S.me or (r.members[n] and not r.members[n].guest) then return false end
    if r.members[n] then return S.publish("L~"..n) end
    return member(n,true,false,true)
end
function S.leave()
    local r=S.room
    if r and r.host==S.me and not r.closed and r.sharedMode then
        local ok,err=S.publish("Z")
        if not ok then return false,err end
    elseif r and r.sharedMode and not r.closed then queue("L~"..r.id) end
    S.room=nil;S.auto={};S.dirty()
    if S.channel then announce() end
    return true,"Table left."
end
local function play(n,x)
    local r=S.room;local g=r.game
    if not g or g.t.done or not g.meta[n] or not r.members[n] then return false,"Wait for your next round." end
    if g.kind=="vote" then
        local i=S.integer(x,1,#g.players)
        if i and not r.votes[n] then r.votes[n]=i;S.dirty();return true,"Vote recorded." end
        return false,"One vote per player."
    end
    if x=="stand" then return S.publish("R~"..n.."~stand") end
    if not S.integer(x,0,999999) then return false,"Check your answer." end
    return S.publish("A~"..n.."~"..x)
end
function S.action(x)
    local r=S.room;local g=r and r.game
    if not g or g.t.done or not g.meta[S.me] or S.paused() or r.replaying then return false,"Watching • join the next round." end
    if g.kind=="vote" and S.voted==g.id then return false,"Already voted." end
    if x~="stand" and not S.integer(x,0,999999) then return false,"Check your choice." end
    local ok,msg
    if r.host==S.me then ok,msg=play(S.me,x)
    else
        local vote=g.kind=="vote"
        local p=S.prefs();local seq=(p.nonce or 0)%999999+1;p.nonce=seq
        ok=queue(table.concat({vote and "V" or "A",r.id,g.id,seq,x},"~"),vote and r.host or nil)
        msg=ok and "Sent to host • waiting for the table." or "Try again when chat is available."
    end
    if ok and g.kind=="vote" then S.voted=g.id end
    return ok,msg
end
local function receiveLine(r,i,line)
    if not i or i<=r.seq or i>6400 or #line>183 then return end
    r.expected=math.max(r.expected,i)
    if i-r.seq<=128 then r.pending[i]=line end
    local old=r.game
    while r.pending[r.seq+1] do
        local j=r.seq+1
        local v=r.pending[j];r.pending[j]=nil
        local source=r.host
        if not S.reduce(r,v) then S.info="Table data incomplete • requesting a replay.";break end
        -- A historical transfer belongs in the log. Only a new transfer may redirect live traffic.
        if j<=(r.joinSeq or 0) then r.host=source end
    end
    r.replaying=r.seq<r.expected
    if not r.replaying then r.requested=nil end
    update(r,old)
    if r.replaying and not r.requested then S.request() end
end
-- Prefer the same responding member on every client. A participant's ordinary
-- discovery heartbeat never grants hosting powers.
local function successor(r)
    local best
    for n,m in pairs(r.members) do
        local p=S.peers[n]
        if n~=r.host and not m.guest and S.roster[n] and S.roster[n].online and
            (n==S.me or p and p.compatible and now()-p.seen<=60) and (not best or S.before(n,best)) then best=n end
    end
    return best
end
local function heartbeat(n,f)
    local id=f[3]
    local seq=S.integer(f[4],0,6400)
    if not S.safe(f[2],24) or not id or #id>24 or (id~="-" and not id:match("^%d+%.%d+%.%d+$")) or not seq then return end
    local peer=S.peers[n]
    S.peers[n]={seen=now(),version=f[2],role=(f[6]=="Watch" or f[6]=="Play") and f[6] or "Lobby",
        compatible=f[2]==ns.build,id=id~="-" and id or nil,seq=seq,replayAt=peer and peer.replayAt}
    local r=S.room
    if r and r.sharedMode and not r.closed and r.host==n and r.id==f[8] and f[2]==ns.build
        and S.safe(f[10],88) and S.roster[f[10]] then
        receiveLine(r,S.integer(f[9],1,6400),"M~"..f[10])
    elseif r and r.sharedMode and not r.closed and r.id==id and f[2]==ns.build then
        -- The previous host can return with an older copy after an election.
        -- Trust only the eligible successor of that exact room and former host.
        local recovering=r.absent or r.host==S.me and r.recoveryUntil and now()<=r.recoveryUntil
        if recovering and r.host~=n and f[7]==r.host and seq>r.seq and successor(r)==n then
            r.host=n;r.absent=nil;r.pending={};r.joinSeq=seq;r.from=nil;r.requested=nil
            r.recoveryUntil=nil
            S.out={};S.info="Host changed • catching up with "..S.short(n)
        end
        if r.host~=n then S.dirty();return end
        r.absent=nil
        r.expected=math.max(r.expected,seq)
        if seq>r.seq then r.replaying=true;if not r.requested or now()-r.requested>=3 then S.request() end end
        local sec=S.integer(f[5],0,3600)
        if sec and sec>0 and r.game and not r.game.t.done then r.timer=sec end
    end
    S.dirty()
end
function S.receive(prefix,data,channel,sender)
    if hidden(prefix) or hidden(data) or hidden(channel) or hidden(sender) or prefix~=PREFIX or
        not S.channel or S.owner~=J.player() or not S.prefs().enabled or type(data)~="string" or #data>238 or data:find("[|%z\1-\31\127]") then return end
    if S.rescan then
        if S.paused() then return end
        S.scan()
        if not S.channel then return end
    end
    local n=S.resolve(sender)
    if not n or n==S.me or not S.roster[n].online then return end
    local whisper=data:sub(1,2)=="V~"
    if channel~=(whisper and "WHISPER" or S.channel) then return end
    local stamp=now()
    local z=S.rates[n]
    if not z or stamp~=z.at then z={at=stamp,total=0};S.rates[n]=z end
    z.total=z.total+1;if z.total>32 then return end
    if data:sub(1,3)=="Q1~" then receiveQuests(n,data,stamp);return end
    if data=="D" then
        if not S.hello or stamp-S.hello>=3 then announce();S.hello=stamp end
        return
    end
    local f=S.fields(data);local op=f[1]
    if op=="H" then heartbeat(n,f);return end
    local r=S.room
    if not r or r.closed or not r.sharedMode or f[2]~=r.id then return end
    if n==r.host and op=="E" then
        local line=data:match("^E~[^~]+~%d+~(.+)$")
        if line then receiveLine(r,S.integer(f[3],1,6400),line) end
        return
    end
    if r.host~=S.me or S.paused() then return end
    local peer=S.peers[n]
    if not peer or not peer.compatible then return end
    if op=="Y" and #f==3 and (r.members[n] or r.predecessor==n) then
        local i=S.integer(f[3],1,r.seq)
        if i and (not peer.replayAt or stamp-peer.replayAt>=2) then
            peer.replayAt=stamp;r.from=math.min(r.from or i,i)
        end
    elseif op=="J" and #f==4 and f[3]:match("^[01]$") and f[4]:match("^[01]$") then
        local m=r.members[n]
        r.requests[n]=nil
        if not m or m.play~=(f[3]=="1") or m.remember~=(f[4]=="1") or m.guest then member(n,f[3]=="1",f[4]=="1") end
    elseif op=="L" and #f==2 then S.publish("L~"..n)
    elseif (op=="A" or op=="V") and #f==5 and r.game and r.game.id==tonumber(f[3]) and (r.game.kind=="vote")==whisper then
        local nonce=S.integer(f[4],1,999999)
        -- Distinct moves can arrive out of order. Each round admits at most
        -- 24 different marks, one ballot or one answer per player.
        local requests=r.requests[n] or {}
        if nonce and not requests[nonce] and play(n,f[5]) then
            requests[nonce]=true;r.requests[n]=requests
        end
    end
end
function S.transfer(n)
    if not S.roster[n] or not S.roster[n].online or not S.peers[n] or not S.peers[n].compatible then return false,"Choose a connected player." end
    local ok,msg=S.publish("M~"..n)
    if ok then S.last=0;S.room.forward=S.room.seq end
    return ok,msg
end
local function elect(r)
    local h=S.roster[r.host]
    if not S.delivery() or (h and h.online and S.peers[r.host] and now()-S.peers[r.host].seen<=60) then r.absent=nil;return end
    r.absent=r.absent or now()
    if now()-r.absent<8 then return end
    local nextHost=successor(r)
    if not nextHost or nextHost==S.me and r.replaying then return end
    local was=r.host
    r.host=nextHost;r.absent=nil;r.predecessor=was;r.forward=nil;S.last=0
    S.info="Host changed • "..S.short(r.host)
    if r.host==S.me then
        -- Private votes cannot transfer. Cancel games which cannot finish
        -- because a required roller has disconnected.
        if r.game and not r.game.t.done and (r.game.kind=="vote" or
            r.game.kind=="roll" and r.game.meta[was] and r.game.t.by[was].ready) then S.publish("X") end
        S.publish("L~"..was)
    end
    S.dirty()
end
function S.tick(dt)
    if S.owner~=J.player() then clear();return end
    if S.paused() then return end
    if S.rescan then S.scan() end
    local r=S.room
    if S.channel then
        if now()-S.last>=12 and canSend() then
            announce(now()-S.last>=55);S.last=now()
            for n,p in pairs(S.peers) do if now()-p.seen>60 then S.peers[n]=nil;S.dirty() end end
            pruneQuests(now())
        end
        if r and r.sharedMode and not r.closed then
            if S.delivery() then
                if r.onlineAt and now()-r.onlineAt>=8 then r.recoveryUntil=now()+18 end
                r.onlineAt=now()
            end
            if r.host==S.me then
                if r.from and #S.out<12 then
                    for _=1,5 do
                        if r.from>r.seq then r.from=nil;break end
                        broadcast(r,r.from);r.from=r.from+1
                    end
                end
            else
                elect(r)
                if r.replaying and S.delivery() and (not r.requested or now()-r.requested>=5) then
                    -- A room's history can only be requested by its members. Repeat
                    -- the player's own join if that first packet never arrived.
                    if r.seq==0 and r.joinPlay and r.joinAttempts<3 then
                        announce()
                        queue("J~"..r.id.."~"..r.joinPlay.."~"..(S.prefs().share and 1 or 0))
                        r.joinAttempts=r.joinAttempts+1
                    end
                    S.request()
                end
            end
        end
        S.wait=S.wait-dt
        if S.wait<=0 then S.wait=.16;S.flush() end
    end
    if r and not r.closed and r.game and not r.game.t.done and not r.replaying and (not r.sharedMode or S.delivery()) then
        if r.timer then
            local was=S.timeLeft();r.timer=math.max(0,r.timer-dt)
            if was~=S.timeLeft() then S.dirty() end
            if r.host==S.me and r.timer<=0 then
                r.timer=nil
                if r.game.kind=="roll" then S.publish("X") else S.finish() end
            end
        end
        if S.prefs().auto and (r.game.kind=="bingo" or r.game.kind=="hunt") and #S.auto>0 then
            local i=ns.SocialCards.auto(r.game.t,S.me,table.remove(S.auto,1))
            if i then S.action(i) end
        end
    end
    if S.redraw and S.refresh then S.redraw=nil;S.refresh() end
end
function S.milestone(event)
    if S.room and S.room.game and S.prefs().auto and not S.room.game.t.done and #S.auto<10 then S.auto[#S.auto+1]=event end
end
local driver=CreateFrame("Frame")
local function onEvent(_,event,...)
    if event=="PLAYER_LOGIN" then
        loginAt=now()
        clear()
        if S.prefs().enabled then S.enable(true) end
    elseif event=="PLAYER_LOGOUT" then stopSharing()
    elseif event=="PLAYER_REGEN_DISABLED" then cancelQuests();S.combat=true;if S.hide then S.hide() end
    elseif event=="PLAYER_REGEN_ENABLED" then S.combat=false;S.rescan=true
    elseif event=="PLAYER_LEAVING_WORLD" then
        cancelQuests();S.transition=true;S.rescan=true;if S.hide then S.hide() end
    elseif event=="PLAYER_ENTERING_WORLD" then S.transition=nil;S.rescan=true
    elseif event=="GROUP_ROSTER_UPDATE" or event=="UNIT_CONNECTION" then cancelQuests();S.rescan=true
    elseif event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then S.dirty()
    elseif event=="CHAT_MSG_ADDON" then S.receive(...)
    elseif event=="CHAT_MSG_SYSTEM" then S.native((...),select(11,...))
    elseif event=="QUEST_TURNED_IN" then S.milestone("quest")
    elseif S.room and (event=="CHAT_MSG_PARTY" or event=="CHAT_MSG_PARTY_LEADER" or
        event=="CHAT_MSG_RAID" or event=="CHAT_MSG_RAID_LEADER") then S.guestAnswer(event,...) end
end
for _,e in ipairs({"PLAYER_LOGIN","PLAYER_LOGOUT","PLAYER_LEAVING_WORLD","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED",
        "CHAT_MSG_PARTY","CHAT_MSG_PARTY_LEADER","CHAT_MSG_RAID","CHAT_MSG_RAID_LEADER",
        "GROUP_ROSTER_UPDATE","UNIT_CONNECTION","CHAT_MSG_ADDON","CHAT_MSG_SYSTEM","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED","QUEST_TURNED_IN"}) do
    pcall(driver.RegisterEvent,driver,e)
end
driver:SetScript("OnEvent",function(...) ns.Trap("Social events",onEvent,...) end)
local elapsed=0
driver:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt
    if elapsed<.085 then return end
    local step=elapsed;elapsed=0
    if S.room or S.redraw or S.channel or S.rescan and J.player() and J.player().raidSocial and J.player().raidSocial.enabled then
        ns.Trap("Social messages",S.tick,step)
    end
end)
