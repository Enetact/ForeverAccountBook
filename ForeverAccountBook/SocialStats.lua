-- Only observations made in a room the player chose to join. No account identifiers on the wire.
local _,ns=...
local S={kinds={"roll","bingo","trivia","guess","hunt","predict","vote"},
    titles={roll="Roll games",bingo="Bingo",trivia="Trivia",guess="Guess the item",hunt="Scavenger hunt",predict="Predictions",vote="Ballot"},
    ballots={"Raid MVP","Most helpful","Funniest raider","Best dressed","Best leader","Best save","Most patient","Most generous","Best newcomer","Quote of the night","Custom award"},
    forecasts={"Attempts until the next kill","Bosses defeated","Highest roll out of 100","Perfect rolls","Minutes in the visit","Wishlist drops","Bingo winners","Custom question"}}
ns.RaidSocial=S
local J=ns.Journey
function S.prefs()
    local c=J.player()
    if not c then return {} end
    if type(c.raidSocial)~="table" then c.raidSocial={} end
    return c.raidSocial
end
function S.safe(v,len)
    return type(v)=="string" and #v>0 and #v<=len and not v:find("[~|%z\1-\31\127]") and v:find("%S")~=nil
end
function S.short(name) return (name or ""):match("^[^-]+") or "?" end
function S.integer(x,a,b)
    local n=tonumber(x)
    if n and n>=a and n<=b and math.floor(n)==n then return n end
end
function S.push(t,value,limit)
    t[#t+1]=value
    while #t>0 and #t>limit do table.remove(t,1) end
end
function S.has(names,n)
    for i,v in ipairs(names or {}) do if v==n then return i end end
end
function S.blank()
    return {games=0,wins=0,points=0,run=0,best=0,loss=0,worst=0,comeback=0,ones=0,perfect=0,rolls=0,sum=0,
        normal=0,n100=0,sum100=0,freq={},last={},byKind={},byMode={},second=0,target=0,noHigh=0,dry=0,high=0,highBest=0}
end
local function result(b,g,name)
    local win=S.has(g.t.winners,name)
    local key=g.kind=="roll" and g.t.mode or nil
    local prize=g.points and (win and 10 or 1) or 0
    b.games=b.games+1;b.points=b.points+prize
    if win then
        b.wins=b.wins+1;b.run=b.run+1;b.best=math.max(b.run,b.best)
        b.comeback=math.max(b.comeback,b.loss);b.loss=0
        b.byKind[g.kind]=(b.byKind[g.kind] or 0)+1
        if key then b.byMode[key]=(b.byMode[key] or 0)+1 end
    else
        b.run=0;b.loss=b.loss+1;b.worst=math.max(b.worst,b.loss)
    end
    for _,v in ipairs(g.rolls) do
        if v.name==name then
            local norm=(v.roll-v.lo)/(v.hi-v.lo)
            b.rolls=b.rolls+1;b.sum=b.sum+norm
            if v.roll==v.hi then b.perfect=b.perfect+1 end
            if v.roll==1 then b.ones=b.ones+1 end
            if norm>=.9 then b.high=b.high+1;b.noHigh=0 else b.high=0;b.noHigh=b.noHigh+1 end
            b.highBest=math.max(b.highBest,b.high);b.dry=math.max(b.dry,b.noHigh)
            S.push(b.last,math.floor(norm*100+.5),100)
            if v.lo==1 and v.hi==100 then
                b.n100=b.n100+1;b.sum100=b.sum100+v.roll;b.max100=math.max(b.max100 or 0,v.roll)
                b.min100=math.min(b.min100 or 101,v.roll);b.freq[v.roll]=(b.freq[v.roll] or 0)+1
                if win then b.winning=b.winning or {};b.winning[v.roll]=(b.winning[v.roll] or 0)+1 end
            end
        end
    end
    -- Only the final high-roll playoff determines the runner-up. Equal runners
    -- share second place, irrespective of the order their rolls arrived.
    if key==1 and not win and #g.t.winners==1 and g.t.active and S.has(g.t.active,name) then
        local runner
        for _,n in ipairs(g.t.active) do
            if n~=g.t.winners[1] then runner=math.max(runner or 0,g.t.by[n].value) end
        end
        if runner and g.t.by[name].value==runner then b.second=b.second+1 end
    end
    if win and (key==4 or key==5) then b.target=b.target+1 end
end
function S.average(b,count)
    local sum,n=0,math.min(count,#b.last)
    for i=#b.last-n+1,#b.last do sum=sum+b.last[i] end
    return n>0 and math.floor(sum/n+.5).."%" or "—"
end
-- Compare mean roll positions with other rollers in this board only.
-- Each tie contributes half a rank. No percentile for a solo roller.
function S.percentile(rows,name)
    local me=rows[name]
    if not me or me.rolls==0 then return end
    local rank,n=0,0
    for key,b in pairs(rows) do
        if key~=name and b.rolls>0 then
            n=n+1
            local gap=me.sum/me.rolls-b.sum/b.rolls
            if math.abs(gap)<1e-10 then rank=rank+.5
            elseif gap>0 then rank=rank+1 end
        end
    end
    if n>0 then return math.floor(100*rank/n+.5) end
end
function S.period(stamp,mode)
    local day=math.floor(stamp/86400)
    if mode=="week" then return math.floor((day+4-(S.prefs().resetDay or 1)) / 7) end
    if mode=="month" then return date("!%Y-%m",stamp) end
    if mode=="season" then return math.floor(day/91) end
    return 1
end
local function boardFor(key,at)
    local p=S.prefs();p.boards=p.boards or {}
    local id=S.period(at,key)
    local b=p.boards[key]
    if not b or b.id~=id then
        if b and key~="all" then
            local winner=S.ranked(b.rows)[1]
            if winner and b.rows[winner].points>0 then
                p.hall=p.hall or {}
                S.push(p.hall,{name=winner,points=b.rows[winner].points,period=key,at=b.at},24)
            end
        end
        b={rows={},id=id,at=at,order={}};p.boards[key]=b
    end
    return b
end
function S.board(key)
    if key=="night" then return S.room and S.room.scores or {} end
    return boardFor(key,J.clock()).rows
end
function S.ranked(rows)
    local list={}
    for n in pairs(rows) do list[#list+1]=n end
    table.sort(list,function(a,b)
        local x,y=rows[a],rows[b]
        if x.points~=y.points then return x.points>y.points end
        if x.wins~=y.wins then return x.wins>y.wins end
        if S.before then return S.before(a,b) end
        return a<b
    end)
    return list
end
-- Room events arrive in strict sequence. One watermark per recently played
-- room covers the entire log, even when a long session is replayed from zero.
local function remember(p,id,seq)
    p.seen=p.seen or {}
    for i=#p.seen,1,-1 do
        local mark=p.seen[i]
        if mark.id==id then
            if seq<=mark.seq then return false end
            table.remove(p.seen,i)
            break
        end
    end
    S.push(p.seen,{id=id,seq=seq},64)
    return true
end
local function permitted(p,r,g,n)
    local member=r.members[n]
    return n==S.me or (p.names and member and not member.guest and member.remember and g.meta[n].remember)
end
function S.score(r,g)
    if g.scored or not g.t.done then return end
    g.scored=true
    local own=S.has(g.players,S.me)
    local p=S.prefs()
    if g.kind~="vote" then
        r.games=r.games+1
        for _,n in ipairs(g.players) do
            r.scores[n]=r.scores[n] or S.blank();result(r.scores[n],g,n)
        end
    end
    S.push(r.history,{title=g.label,winners=g.t.winners,kind=g.kind,round=g.id},60)
    if not own or g.kind=="vote" or not p.keep then return end
    if not remember(p,r.id,g.id) then return end
    for _,period in ipairs({"all","week","month","season"}) do
        local b=boardFor(period,J.clock())
        for _,n in ipairs(g.players) do
            if permitted(p,r,g,n) then
                if not b.rows[n] then
                    if #b.order>=100 then
                        local old=table.remove(b.order,b.order[1]==S.me and 2 or 1)
                        b.rows[old]=nil
                    end
                    b.rows[n]=S.blank();b.order[#b.order+1]=n
                end
                result(b.rows[n],g,n)
            end
        end
    end
    p.nights=p.nights or {}
    local night=p.nights[#p.nights]
    if not night or night.id~=r.id then
        local raid=ns.PullSummary.summary()
        night={id=r.id,at=J.clock(),zone=raid.active and raid.name or "Social",stats=S.blank()}
        S.push(p.nights,night,30)
    end
    result(night.stats,g,S.me)
    if not p.names then return end
    p.rivals=p.rivals or {}
    for _,n in ipairs(g.players) do
        if n~=S.me and permitted(p,r,g,n) then
            local rr=p.rivals[n]
            if not rr then
                local count,old=0,nil
                for a,v in pairs(p.rivals) do count=count+1;if not old or v.last<p.rivals[old].last then old=a end end
                if count>=80 then p.rivals[old]=nil end
                rr={mine=0,other=0,games=0,ties=0};p.rivals[n]=rr
            end
            rr.games=rr.games+1;rr.last=J.clock()
            local w1,w2=S.has(g.t.winners,S.me),S.has(g.t.winners,n)
            if w1 and w2 then rr.ties=rr.ties+1 elseif w1 then rr.mine=rr.mine+1 elseif w2 then rr.other=rr.other+1 end
        end
    end
end
local awards={{"Lord of the Dice","roll"},{"The Chosen One","perfect"},{"Natural ones","ones"},{"Luck of the Titans","average"},
    {"King of the Hill","best"},{"Bingo Champion","bingo"},{"Runner-up","second"},{"The Comeback","comeback"},
    {"On target","target"},{"Trivia Master","trivia"},{"Treasure Hunter","hunt"},{"Item Expert","guess"},{"Oracle","predict"},{"Champion","points"}}
function S.awards(r)
    local out={}
    if not r then return out end
    for _,a in ipairs(awards) do
        local best,names=0,{}
        for n,v in pairs(r.scores) do
            local k=a[2]
            local x=k=="average" and (v.rolls>0 and math.floor(100*v.sum/v.rolls+.5) or 0) or v[k] or v.byKind[k] or 0
            if x>best then names={};best=x end
            if x>0 and x==best then names[#names+1]=n end
        end
        table.sort(names,S.before)
        if best>0 then out[#out+1]={title=a[1],winners=names,value=best} end
    end
    for _,a in ipairs(r.history) do if a.kind=="vote" then out[#out+1]=a end end
    return out
end
function S.saveCard()
    local p=S.prefs();local r=S.room
    if not r then return end
    local b=ns.PullSummary.summary()
    local totals=r.shared or b
    local c={zone=b.active and b.name or "Social",at=J.clock(),bosses=totals.kills or 0,attempts=totals.attempts or 0,
        theme=r.theme or 1,quote=r.quote,games=r.games,awards={},elapsed=totals.elapsed or 0,fromHost=r.shared~=nil}
    for _,a in ipairs(S.awards(r)) do
        local names={}
        for _,n in ipairs(a.winners) do
            if n==S.me or (p.names and r.members[n] and not r.members[n].guest and r.members[n].remember) then
                names[#names+1]=S.short(n)
            end
        end
        if #names>0 then c.awards[#c.awards+1]=a.title.."  •  "..table.concat(names,", ") end
    end
    p.cards=p.cards or {};S.push(p.cards,c,S.integer(p.retention,1,100) or 20)
    return true,"Postcard saved locally."
end
function S.forget()
    local p=S.prefs()
    p.cards,p.nights,p.hall,p.boards,p.rivals=nil,nil,nil,nil,nil
    -- Keep anonymous watermarks so replaying old events cannot restore erased results.
    if S.room then remember(p,S.room.id,S.room.seq) end
end

local function prepared(pack)
    local bags=pack and pack.first and pack.first.bags
    if not bags or not pack.items then return false end
    local goals=0
    for id,v in pairs(pack.items) do
        local qty=(v.qty or 0)+(v.reserve or 0)
        if qty>0 then
            if (bags[id] or 0)<qty then return false end
            goals=goals+1
        end
    end
    return goals>0
end

-- Computed locally from the current character's retained snapshots. These
-- rows never enter the room log, postcard award list or addon messages.
function S.highlights()
    local c=J.player() or {}
    local book=c.raidNight or {}
    local out={}
    local function add(title,note,icon) out[#out+1]={title=title,note=note,icon=icon} end
    local marks,complete,receipts,packed,dragon=0,0,0,0,false
    local function visit(n)
        if not n then return end
        marks=marks+#(n.marks or {})
        if not n.liveStart then return end
        if n.closed and not n.partial then complete=complete+1 end
        if n.zone=="Onyxia's Lair" and n.kills and n.kills.Onyxia then dragon=true end
        if prepared(n.pack) then packed=packed+1 end
        receipts=receipts+#(n.receipts or {})
    end
    visit(book.active)
    for _,n in ipairs(book.history or {}) do visit(n) end
    local function onyxia(v)
        return v and v.name=="Onyxia's Lair" and v.bosses and v.bosses.Onyxia
    end
    if J.sessions and J.sessions[c] and onyxia(J.sessions[c].run) then dragon=true end
    for _,v in ipairs(c.visits or {}) do if onyxia(v) then dragon=true end end
    local pins=#(book.pins or {})
    local cards=#(c.raidSocial and c.raidSocial.cards or {})
    if marks>0 then add("The Explorer","Raid map landmarks saved   •   "..marks,134269) end
    if pins>0 then add("The Historian","Memories pinned in the Museum   •   "..pins,133741) end
    if cards>0 then add("The Archivist","Social postcards saved   •   "..cards,134376) end
    if complete>=3 then add("Veteran Raider","Complete linked nights in the archive   •   "..complete,132485) end
    if dragon then add("Dragon Slayer","Recorded a kill in Onyxia's Lair.",132272) end
    if packed>0 then add("Always Prepared","Starting bags covered targets and reserves   •   "..packed,134344) end
    if receipts>0 then add("Treasure Hunter","Personal loot receipts on linked nights   •   "..receipts,133739) end
    if #out==0 then
        add("Try The Explorer","Alt-click a supported raid map to pin a landmark.",134269)
        add("Try The Historian","Pin a Raid Night postcard in the Museum.",133741)
        add("Try Veteran Raider","Archive three complete linked nights   •   "..complete.." / 3",132485)
    end
    return out
end
