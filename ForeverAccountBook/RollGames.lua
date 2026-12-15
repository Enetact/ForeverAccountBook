-- Replayable game state. Only G.roll, called from a player's button, asks WoW to roll.
local _,ns=...
local G={MAX=10000}
ns.RollGames=G
G.modes={
    {name="High Roll",hint="Highest wins. Only tied leaders roll again."},
    {name="Low Roll",hint="Lowest wins. Only tied leaders roll again."},
    {name="Death Roll",hint="Points only. Each roll sets the cap. A 1 eliminates you and resets it."},
    {name="Closest Number",hint="Land nearest the target shown before the first roll."},
    {name="Without Going Over",hint="Get as close as possible without exceeding the target."},
    {name="Blackjack 21",hint="Roll 1–10, hit again or stand. Closest to 21 without busting wins."},
    {name="Last Raider Standing",hint="The lowest rolls go out each round. A full tie plays again."},
    {name="King of the Hill",hint="Highest of two holds the hill and faces the next challenger."},
    {name="Lucky Seven",hint="Land nearest a number ending in 7."},
    {name="Dice Poker",hint="Roll 1–6 three times. Three of a kind beats a pair, then high sum."},
    {name="Team Roll",hint="The raid subgroup with the highest average wins."},
    {name="Class Wars",hint="The class with the highest average wins."},
    {name="Progressive Elimination",hint="Meet the rising cutoff to survive. If everyone misses, high rolls stay."},
    {name="Perfect Roll",hint="Hit the exact target. Three attempts each, then closest wins."},
    {name="Mystery Rules",hint="Reveal a surprise game when the round opens."}
}

local function visible(x) return not issecretvalue or not issecretvalue(x) end
local function int(x,lo,hi)
    return visible(x) and type(x)=="number" and x>=lo and x<=hi and math.floor(x)==x
end
local function validRange(lo,hi)
    return int(lo,1,G.MAX-1) and int(hi,lo+1,G.MAX)
end
local function validName(x)
    return visible(x) and type(x)=="string" and #x>0 and #x<=128 and not x:find("[|%z\1-\31\127]")
end

-- Localize with RANDOM_ROLL_RESULT. Indexed substitutions can change capture order.
-- Accept only the four expected slots, and anchor the entire system line.
local function compile(fmt)
    local pat,order,used={"^"},{},{}
    local i=1
    while i<=#fmt do
        local c=fmt:sub(i,i)
        if c=="%" and fmt:sub(i+1,i+1)~="%" then
            local pos,kind=fmt:sub(i):match("^%%([1-4])%$([sdu])")
            if not pos then kind=fmt:sub(i+1,i+1) end
            local slot=tonumber(pos) or #order+1
            if used[slot] or slot>4 or (slot==1 and kind~="s")
                or (slot~=1 and kind~="d" and kind~="u") then return end
            used[slot]=true
            order[#order+1]=slot
            pat[#pat+1]=slot==1 and "(.+)" or "(%d+)"
            i=i+(pos and 4 or 2)
        else
            pat[#pat+1]=c:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])","%%%1")
            i=i+(c=="%" and 2 or 1)
        end
    end
    if #order==4 then return table.concat(pat).."$",order end
end
local lastFormat,pattern,slots
function G.parse(message,fmt)
    if not visible(message) or not visible(fmt) or type(message)~="string" or #message>512 then return end
    if not fmt then fmt=RANDOM_ROLL_RESULT end
    if not visible(fmt) or type(fmt)~="string" or #fmt>256 then return end
    if lastFormat~=fmt then
        pattern,slots=compile(fmt)
        lastFormat=fmt
    end
    if not pattern then return end
    local captures={message:match(pattern)}
    if #captures~=4 then return end
    local fields={}
    for i,slot in ipairs(slots) do fields[slot]=captures[i] end
    local name=fields[1]
    local roll,lo,hi=tonumber(fields[2]),tonumber(fields[3]),tonumber(fields[4])
    if validName(name) and validRange(lo,hi) and int(roll,lo,hi) then return name,roll,lo,hi end
end

local function blocked(fn,...)
    if not fn then return false end
    local ok,result=pcall(fn,...)
    return not ok or not visible(result) or result
end
function G.roll(lo,hi)
    if not validRange(lo,hi) then return false,"Choose a range within 1–10000." end
    if blocked(InCombatLockdown) or blocked(UnitAffectingCombat,"player")
        or blocked(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown) then
        return false,"Wait until combat and chat restrictions end."
    end
    if type(RandomRoll)~="function" then return false,"Use /roll "..lo.." "..hi end
    local ok,result=pcall(RandomRoll,lo,hi)
    if not ok or not visible(result) or result==false then return false,"Roll unavailable." end
    return true
end

-- Neither card targets nor turn order depend on the global RNG or table iteration.
local function draw(t,n)
    t.seed=(t.seed*48271)%2147483647
    return 1+t.seed%n
end
local function nextRound(t,players)
    t.active=players
    t.pending=#players
    t.round=t.round+1
    for _,name in ipairs(players) do
        local p=t.by[name]
        p.ready=true
        p.value=nil
        p.status="Ready"
        p.dice=nil
        p.total=0
    end
end
local function duel(t)
    t.turn=t.king
    nextRound(t,{t.king,t.players[t.challenger]})
end
local function finish(t,names,result)
    t.done=true
    t.turn=nil
    t.winners=names
    t.result=result
end

function G.new(mode,lo,hi,players,seed,meta)
    if not int(mode,1,#G.modes) then return nil,"Choose a game." end
    if not validRange(lo,hi) then return nil,"Use a minimum below the maximum within 1–10000." end
    if not visible(players) or type(players)~="table" or #players==0 or #players>40 then return nil,"Invite 1–40 players." end
    if not int(seed,0,9007199254740991) then return nil,"Invalid game code." end
    local t={requested=mode,players={},by={},lo=lo,hi=hi,seed=seed%2147483646+1,round=0,
        done=false,winners={},actions=0,ties=0}
    if mode==15 then
        local choices=#players==1 and {1,2,4,5,6,9,10,14} or {1,2,3,4,5,6,7,8,9,10,13,14}
        mode=choices[draw(t,#choices)]
    end
    t.mode=mode
    if #players<2 and (mode==3 or mode==7 or mode==8 or mode==13) then
        return nil,"Invite at least two players."
    end
    local teams,teamCount={},0
    for i=1,#players do
        local name=players[i]
        if not validName(name) or t.by[name] then return nil,"Check for missing or duplicate names." end
        t.players[i]=name
        local p={status="On deck"}
        t.by[name]=p
        if mode==11 or mode==12 then
            local info=visible(meta) and type(meta)=="table" and meta[name]
            if not visible(info) or type(info)~="table" then return nil,"Missing roster entry." end
            if mode==11 then
                if not int(info.group,1,8) then return nil,"Need each player's subgroup." end
                p.team="G"..info.group
            else
                if not validName(info.class) or #info.class>18 or not info.class:match("^[A-Z]+$") then
                    return nil,"Need each player's class."
                end
                p.team=info.class
            end
            if not teams[p.team] then teams[p.team]=true;teamCount=teamCount+1 end
        end
    end
    if (mode==11 or mode==12) and teamCount<2 then
        return nil,mode==11 and "Invite two subgroups." or "Invite two classes."
    end
    if mode==3 or mode==8 then
        for i=#players,2,-1 do
            local j=draw(t,i)
            t.players[j],t.players[i]=t.players[i],t.players[j]
        end
    end
    if mode==8 then
        t.king,t.challenger=t.players[1],2
        duel(t)
    else
        nextRound(t,{unpack(t.players)})
        if mode==3 then t.cap,t.turn=hi,t.players[1] end
        if mode==4 or mode==5 or mode==14 then t.target=lo-1+draw(t,hi-lo+1) end
        if mode==13 then t.cut=lo+math.ceil((hi-lo)/5) end
    end
    return t
end

function G.range(t,name)
    local p=t and visible(name) and t.by[name]
    if not p or not p.ready or t.done or (t.turn and t.turn~=name) then return end
    if t.playoff then return 1,100 end
    if t.mode==3 then return 1,t.cap end
    if t.mode==6 then return 1,10 end
    if t.mode==10 then return 1,6 end
    return t.lo,t.hi
end
function G.status(t,name)
    local p=t and visible(name) and t.by[name]
    if not p then return "Watching" end
    return (p.team and p.team.." " or "")..p.status
end
function G.prompt(t)
    local m=t.mode
    if t.done then return t.result or "Finished" end
    if t.turn then
        local lo,hi=G.range(t,t.turn)
        return t.turn.." rolls "..lo.."–"..hi
    end
    if t.playoff then return "Playoff • high roll wins • 1–100" end
    if m==13 then return "Stay in with "..t.cut.." or higher" end
    if m==14 then return "Hit "..t.target.." • attempt "..t.round.."/3" end
    if m==4 or m==5 then return "Target "..t.target..(m==5 and " • stay under or equal" or " • closest wins") end
    if m==6 then return "Roll 1–10 or stand after a hit" end
    if m==10 then return "Three rolls each • 1–6" end
    return G.modes[m].name.." • "..t.pending.." left to roll"
end

local function death(t,name,roll)
    local active=t.active
    local i=t.turnIndex or 1
    if roll==1 then
        t.by[name].ready=false
        t.by[name].status="Out • 1"
        table.remove(active,i)
        if #active==1 then finish(t,{active[1]},"Last survivor");return end
        t.cap=t.hi
        t.round=t.round+1
    else
        t.cap=roll
        i=i+1
    end
    t.turnIndex=active[i] and i or 1
    t.turn=active[t.turnIndex]
end

local function poker(p,n)
    p.dice=p.dice or {}
    p.dice[#p.dice+1]=n
    p.status=table.concat(p.dice," · ")
    if #p.dice<3 then return end
    local a,b,c=unpack(p.dice)
    local pair=a==b and a or (a==c and a or (b==c and b))
    if a==b and b==c then
        p.status="Triple "..a
        return 200+a
    end
    if pair then
        p.status=p.status.." • pair"
        return 50+pair*7+a+b+c-2*pair
    end
    return a+b+c
end

-- Compare averages using integer cross-products, preserving every player on tied teams.
local function teamLeaders(t)
    local teams,best={},nil
    for _,name in ipairs(t.active) do
        local p=t.by[name]
        local a=teams[p.team] or {sum=0,count=0}
        teams[p.team]=a
        a.sum=a.sum+p.value
        a.count=a.count+1
    end
    for _,a in pairs(teams) do
        if not best or a.sum*best.count>best.sum*a.count then best=a end
    end
    local winners,team,tie={}
    for _,name in ipairs(t.active) do
        local p=t.by[name]
        local a=teams[p.team]
        p.status=p.value.." / "..string.format("%.1f",a.sum/a.count)
        if a.sum*best.count==best.sum*a.count then
            if team and team~=p.team then tie=true end
            team=p.team
            winners[#winners+1]=name
        end
    end
    return winners,tie
end

local function leaders(t)
    local best,names=nil,{}
    for _,name in ipairs(t.active) do
        local value=t.by[name].value
        if value then
            if not best or value>best then names={};best=value end
            if value==best then names[#names+1]=name end
        end
    end
    return names,#names>1
end
local function decide(t,names,tie)
    if not tie then
        finish(t,names,#names>0 and "Finished" or "No qualifying roll")
    elseif t.ties>=4 then
        finish(t,names,"Shared win")
    else
        t.ties=t.ties+1
        t.playoff=true
        nextRound(t,names)
    end
end

local function elimination(t)
    local remaining={}
    local low=t.hi
    for _,name in ipairs(t.active) do low=math.min(low,t.by[name].value) end
    local cut=t.cut or low+1
    for _,name in ipairs(t.active) do
        local p=t.by[name]
        if p.value>=cut then remaining[#remaining+1]=name else p.status="Out • "..p.value end
    end
    if #remaining==0 then
        remaining=leaders(t)
        for _,name in ipairs(remaining) do t.by[name].status=tostring(t.by[name].value) end
    end
    if #remaining==1 then finish(t,remaining,"Last standing");return end
    if t.cut then
        if t.cut==t.hi then decide(t,remaining,true);return end
        t.cut=math.min(t.hi,t.cut+math.ceil((t.hi-t.lo)/5))
    elseif #remaining==#t.active then
        t.ties=t.ties+1
        if t.ties>=4 then finish(t,remaining,"Shared win");return end
    else
        t.ties=0
    end
    nextRound(t,remaining)
end

local function crown(t)
    local winners,tie=leaders(t)
    if tie and t.ties<4 then
        t.ties=t.ties+1
        t.playoff=true
    else
        -- Four tied playoffs defend the incumbent, allowing queued challengers in.
        local winner=winners[1]
        local loser=winner==t.king and t.players[t.challenger] or t.king
        t.by[loser].status="Out • "..t.by[loser].value
        t.king=winner
        if t.challenger==#t.players then finish(t,{winner},"King of the Hill");return end
        t.challenger=t.challenger+1
        t.playoff=nil
        t.ties=0
    end
    duel(t)
end

local function conclude(t)
    local m=t.mode
    if m==8 then crown(t)
    elseif m==11 or m==12 then decide(t,teamLeaders(t))
    elseif t.playoff then decide(t,leaders(t))
    elseif m==7 or m==13 then elimination(t)
    elseif m==14 then
        local names,tie=leaders(t)
        if t.by[names[1]].value==0 or t.round==3 then decide(t,names,tie)
        else nextRound(t,t.active) end
    else decide(t,leaders(t)) end
end

function G.play(t,name,roll,lo,hi)
    if not t or t.done then return false,"Game closed." end
    if not validName(name) or not t.by[name] then return false,"Spectator roll." end
    local x,y=G.range(t,name)
    if not x then return false,t.turn and "Out of turn." or "Already rolled or out." end
    if not visible(roll) then return false,"Hidden roll." end
    local m,p=t.mode,t.by[name]
    local stand=roll=="stand"
    if stand then
        if m~=6 or t.playoff or p.total==0 then return false,"Roll first." end
    else
        if not validRange(lo,hi) or lo~=x or hi~=y then return false,"Expected "..x.."–"..y.."." end
        if not int(roll,x,y) then return false,"Invalid result." end
        p.status=tostring(roll)
    end
    t.actions=t.actions+1
    -- A bounded replay can finish even if players keep matching the Death Roll cap.
    if t.actions>=2048 then finish(t,{},"Action limit • draw");return true end
    if m==3 then death(t,name,roll);return true end
    local value=roll
    if not t.playoff then
        if m==2 then value=-roll
        elseif m==4 then value=-math.abs(t.target-roll)
        elseif m==5 and roll>t.target then value=nil;p.status="Over • "..roll
        elseif m==6 then
            if not stand then p.total=p.total+roll end
            p.status=tostring(p.total)
            if p.total<21 and not stand then p.status=p.status.." • hit or stand";return true end
            if p.total>21 then p.status="Bust • "..p.total;value=nil else value=p.total end
        elseif m==9 then
            local delta=(roll-7)%10
            value=-math.min(delta,10-delta)
        elseif m==10 then
            value=poker(p,roll)
            if not value then return true end
        elseif m==14 then
            p.best=math.min(p.best or G.MAX,math.abs(roll-t.target))
            value=-p.best
            p.status=roll.." • best gap "..p.best
        end
    end
    p.value=value
    p.ready=false
    t.pending=t.pending-1
    if t.pending==0 then conclude(t)
    elseif m==8 then t.turn=t.players[t.challenger] end
    return true
end
