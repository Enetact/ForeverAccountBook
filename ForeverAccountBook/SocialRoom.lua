-- Deterministic room events. Replays and live traffic enter through the same reducer.
local _,ns=...
local S,C,G,J=ns.RaidSocial,ns.SocialCards,ns.RollGames,ns.Journey
local int,safe,has=S.integer,S.safe,S.has
function S.fields(s)
    local t={}
    for v in (s.."~"):gmatch("(.-)~") do t[#t+1]=v end
    return t
end
function S.makeRoom(host,id)
    return {host=host,id=id,members={},scores={},history={},log={},seq=0,games=0,theme=1,
        votes={},custom={},pending={},expected=0,started=J.clock(),requests={}}
end
-- The WoW clients in one group can have different collation locales.
function S.before(a,b)
    for i=1,math.min(#a,#b) do
        local x,y=a:byte(i),b:byte(i)
        if x~=y then return x<y end
    end
    return #a<#b
end
function S.lineup(r)
    local names={}
    for n,m in pairs(r.members) do
        if m.play then names[#names+1]=n end
    end
    table.sort(names,S.before)
    return names
end
function S.modes(kind)
    if kind=="roll" then return G.modes elseif kind=="predict" then return S.forecasts
    elseif kind=="vote" then return S.ballots elseif kind=="trivia" then return C.quizModes
    elseif kind=="hunt" then return C.huntModes elseif kind=="guess" then return C.guessModes end
    return C.modes
end
function S.label(kind,mode)
    local v=S.modes(kind)[mode]
    return type(v)=="table" and v.name or v
end
local function start(r,f)
    local kind=f[2]
    if not has(S.kinds,kind) or r.game and not r.game.t.done then return false,"Finish the current game first." end
    local mode=int(f[3],1,#S.modes(kind))
    local lo,hi=int(f[4],1,9999),int(f[5],2,10000)
    local size,theme,seed=int(f[6],3,5),int(f[7],1,#C.themes),int(f[8],1,2147483646)
    local seconds=int(f[10],0,3600)
    if not mode or not lo or not hi or lo>=hi or (size~=3 and size~=5) or not theme or not seed or not seconds then
        return false,"Check the range and game settings."
    end
    local names=S.lineup(r)
    if #names==0 then return false,"Choose Play first." end
    local meta={}
    for _,n in ipairs(names) do
        meta[n]=r.members[n]
        if meta[n].guest and kind~="trivia" and (kind~="roll" or mode==6 or mode==15) then return false,"Guests can play Trivia or roll games except Blackjack and Mystery." end
    end
    local t,err
    if kind=="roll" then t,err=G.new(mode,lo,hi,names,seed,meta)
    elseif kind=="predict" or kind=="vote" then t={answers={},winners={},count=0}
    else t,err=C.new(kind,mode,size,seed,names,theme,r.custom,meta) end
    if not t then return false,err end
    r.theme=theme
    r.style=safe(f[12],30) and f[12] or nil
    r.color=f[13] and f[13]:match("^%x%x%x%x%x%x$") or nil
    t.style=r.style;t.color=r.color
    local label=S.label(kind,kind=="roll" and t.mode or mode)
    if (kind=="vote" or kind=="predict") and mode==#S.modes(kind) and safe(f[11],64) then label=f[11] end
    r.game={kind=kind,mode=mode,id=r.seq+1,players=names,t=t,meta=meta,points=f[9]=="1",label=label,
        seconds=seconds,rolls={},stage=0}
    r.votes={};r.custom={};r.seenLines={};r.requests={}
    return true
end
function S.prompt(g)
    local t=g.t
    if g.cancelled then return "Cancelled • no points" end
    if g.kind=="roll" then return G.prompt(t) end
    if g.kind=="vote" then return t.done and t.count.." votes counted" or "Nominate one player • the host sees your vote" end
    if g.kind=="predict" then
        if t.done then return "Actual result  "..t.target end
        return t.locked and "Predictions locked • waiting for result" or "One number each • closest wins"
    end
    return C.prompt(t)
end
function S.status(g,n)
    if not g.meta[n] then return "Watching" end
    if g.kind=="roll" then return G.status(g.t,n)
    elseif g.kind=="predict" then return tostring(g.t.answers[n] or "Waiting")
    elseif g.kind=="vote" then return g.t.done and ((g.t.answers[n] or 0).." votes") or "Candidate" end
    return C.status(g.t,n)
end
local function apply(r,f)
    local op,n=f[1],f[2]
    local g=r.game
    if op=="J" then
        if not safe(n,88) or not f[3] or not f[3]:match("^%u+$") or #f[3]>16 or not int(f[4],1,8) then return false end
        if not r.members[n] then
            local count=0
            for _ in pairs(r.members) do count=count+1 end
            if count>=40 then return false,"Room full." end
        end
        r.members[n]={class=f[3],group=tonumber(f[4]),play=f[5]=="1",remember=f[6]=="1",guest=f[7]=="1"}
    elseif op=="L" then
        if not n or not r.members[n] then return false end
        r.members[n]=nil
    elseif op=="M" then
        if not r.members[n] or r.members[n].guest or g and g.kind=="vote" and not g.t.done then return false,"Close voting before changing host." end
        r.host=n
    elseif op=="D" then
        if not safe(n,26) or #r.custom>=24 then return false end
        r.custom[#r.custom+1]=n
    elseif op=="B" then r.custom={}
    elseif op=="S" then return start(r,f)
    elseif op=="Q" then
        if not safe(n,96) then return false end
        r.quote=n
    elseif op=="F" then
        if not int(n,0,9999) or not int(f[3],0,9999) or not int(f[4],0,999999) then return false end
        r.shared={kills=tonumber(n),attempts=tonumber(f[3]),elapsed=tonumber(f[4])}
    elseif op=="Z" then r.closed=true
    elseif not g or g.t.done then return false,"No open round."
    elseif op=="X" then
        g.cancelled=true;g.t.done=true;g.t.winners={}
        S.push(r.history,{title="Cancelled • "..g.label,winners={},kind="cancel",round=g.id},60)
    elseif op=="K" and g.kind=="predict" then g.t.locked=true
    elseif op=="R" and g.kind=="roll" and g.meta[n] then
        local x=f[3]=="stand" and "stand" or tonumber(f[3])
        local lo,hi=tonumber(f[4]),tonumber(f[5])
        local ok,reason=G.play(g.t,n,x,lo,hi)
        if not ok then return false,reason end
        if x~="stand" then g.rolls[#g.rolls+1]={name=n,roll=x,lo=lo,hi=hi} end
    elseif op=="A" and g.meta[n] then
        local x=int(f[3],0,999999)
        if not x or g.kind=="roll" or g.kind=="vote" then return false end
        if g.kind=="predict" then
            if g.t.locked or g.t.answers[n] then return false,"Predictions are final." end
            g.t.answers[n]=x;g.t.count=g.t.count+1
            if g.t.count==#g.players then g.t.locked=true end
        else
            local ok,err=C.play(g.t,n,x)
            if not ok then return false,err end
        end
    elseif op=="E" then
        if g.kind=="roll" then return false,"Finish rolling or cancel this game." end
        if g.kind=="predict" or g.kind=="vote" then
            local best
            if g.kind=="predict" then
                if not g.t.locked or not int(n,0,999999) then return false,"Lock first, then enter the result." end
                g.t.target=tonumber(n)
            else
                local counts=S.fields((n or ""):gsub(",","~"))
                if #counts~=#g.players then return false end
                local total=0
                for _,v in ipairs(counts) do if not int(v,0,40) then return false end;total=total+tonumber(v) end
                if total>#g.players then return false end
                g.t.count=total
                for i,name in ipairs(g.players) do g.t.answers[name]=tonumber(counts[i]) end
            end
            for _,name in ipairs(g.players) do
                local x=g.t.answers[name]
                if x and (g.kind=="predict" or x>0) then
                    local d=g.kind=="predict" and -math.abs(x-g.t.target) or x
                    if not best or d>best then best=d;g.t.winners={} end
                    if best==d then g.t.winners[#g.t.winners+1]=name end
                end
            end
            g.t.done=true
        else C.finish(g.t) end
    else return false,"Action unavailable." end
    if g and g.t.done and not g.scored and not g.cancelled then S.score(r,g) end
    return true
end
function S.reduce(r,line)
    if r.closed or #line>183 or line:find("[|%z\1-\31\127]") then return false end
    local ok,reason=apply(r,S.fields(line))
    if ok then r.seq=r.seq+1;r.log[r.seq]=line end
    return ok,reason
end
function S.options()
    local p=S.prefs()
    if not p.setup then p.setup={kind="roll",mode=1,lo=1,hi=100,size=3,theme=1,points=true,seconds=0,custom={}} end
    return p.setup
end
function S.timeLeft()
    local r=S.room
    if r and r.game and r.timer then return math.max(0,math.ceil(r.timer)) end
end
function S.begin()
    local r,o=S.room,S.options()
    if not r or r.host~=S.me then return false,"Host a table first." end
    if r.game and not r.game.t.done then return false,"Finish or cancel the open game first." end
    if r.sharedMode and not S.delivery() then return false,"Wait for group messaging before starting a round." end
    if r.seq>4000 then return false,"Start a fresh room for more games." end
    if o.kind=="bingo" and o.mode==8 and o.seconds==0 then o.seconds=120 end
    for _,n in ipairs(S.lineup(r)) do
        if o.kind=="trivia" and r.members[n].guest and not S.prefs().guestQuiz then
            return false,"Enable Guest trivia replies in Privacy, then read the question to guests."
        end
        if n~=S.me and (not S.roster[n] or S.roster[n].online==false) then return false,"Remove absent players first." end
    end
    local ok,why=S.publish("B")
    if not ok then return false,why end
    if o.kind=="bingo" then
        for _,v in ipairs(o.custom) do
            ok,why=S.publish("D~"..v)
            if not ok then return false,why end
        end
    end
    local seed=(J.clock()*13+r.seq*173)%2147483646+1
    local label=(o.kind=="predict" or o.kind=="vote") and o.mode==#S.modes(o.kind) and o.question or ""
    ok,why=S.publish(table.concat({"S",o.kind,o.mode,o.lo,o.hi,o.size,o.theme,seed,o.points and 1 or 0,o.seconds,label,o.themeName or "",o.color or ""},"~"))
    if ok then r.timer=o.seconds>0 and o.seconds or nil;r.seenLines={} end
    return ok,why
end
function S.finish(value)
    local r=S.room;local g=r and r.game
    if not g or g.t.done or S.me~=r.host then return false,"Only the host can close a round." end
    if g.kind=="vote" then
        local tally={}
        for i in ipairs(g.players) do tally[i]=0 end
        for _,i in pairs(r.votes) do tally[i]=tally[i]+1 end
        return S.publish("E~"..table.concat(tally,","))
    elseif g.kind=="predict" then
        if not g.t.locked then return S.publish("K") end
        if not int(value,0,999999) then return false,"Enter the actual result, 0 to 999999." end
        return S.publish("E~"..value)
    end
    return S.publish("E")
end
-- Guests can answer a hosted trivia question by typing one letter in this party or raid.
-- Keep no chat text and never send a question on the player's behalf.
function S.guestAnswer(event,msg,sender)
    local r=S.room;local g=r and r.game
    if not g or g.kind~="trivia" or g.t.done or r.host~=S.me or S.paused() or not S.prefs().guestQuiz then return end
    if issecretvalue and (issecretvalue(msg) or issecretvalue(sender)) then return end
    if type(msg)~="string" or not msg:match("^[AaBbCcDd]$") then return end
    local n=S.resolve(sender)
    if n and g.meta[n] and g.meta[n].guest and r.members[n] then
        return S.publish("A~"..n.."~"..(msg:upper():byte()-64))
    end
end
function S.native(msg,id)
    local r=S.room;local g=r and r.game
    if not g or g.kind~="roll" or r.host~=S.me or g.t.done or S.paused() then return end
    if issecretvalue and issecretvalue(id) then return end
    local name,x,lo,hi=G.parse(msg)
    if not name then return end
    local n=S.resolve(name)
    if not n or not g.meta[n] then return end
    if id and id~=0 then
        if r.seenLines[id] then return end
        r.seenLines[id]=true
    end
    local ok,why=S.publish(table.concat({"R",n,x,lo,hi},"~"))
    if not ok then S.info=S.short(n).." • "..(why or "Roll skipped") end
    return ok,why
end
