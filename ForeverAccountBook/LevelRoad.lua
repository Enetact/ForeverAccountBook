-- Level bands are planning ranges. No quest acceptance, queueing or travel.
local _,ns=...
local Q,G=ns.Guide,ns.Gear
local L={};ns.LevelRoad=L
local last,maxLeads,maxReview=13,12,36
local function band(n)
    return n>=60 and last or math.max(1,math.ceil(n/5))
end
local function level(c)
    local n=c and tonumber(c.level)
    return n and n>0 and n<=60 and math.floor(n) or 0
end
local function selected(c)
    local i=c and c.levelBand
    local start=band(level(c))
    return type(i)=="number" and i>start and i<=last and i==math.floor(i) and i or start
end
local function choose(c,i)
    local start=band(level(c))
    c.levelBand=i>start and i<=last and i or nil
end
function L.step(c,step)
    if not c or level(c)==0 or step~=1 and step~=-1 then return false end
    local i=selected(c)+step
    if i<band(level(c)) or i>last then return false end
    choose(c,i)
    return true
end
function L.reset(c) if c then c.levelBand=nil end end
local function bucket(n,i)
    local lo,hi=(i-1)*5+1,math.min(i*5,59)
    if i==last then lo,hi=60,60 end
    local current=i==band(n)
    return {index=i,lo=lo,hi=hi,current=current,endgame=i==last,level=n,
        title=n==0 and "Level unknown" or i==last and "60  •  Endgame" or ("Levels "..lo.."–"..hi),
        progress=current and (i==last and 1 or math.max(0,n-lo)/(hi-lo+1)) or 0,
        live=0,ready=0,pins=0,done=0,gains=0,leads={},routes={},ids={},zones={}}
end
local function row(name,note,kind,value,fn,icon)
    return {name=name,note=note,kind=kind,value=value,action=fn,icon=icon or 134269}
end
local function eligible(c,d)
    return not d.raid and d.min and d.max and (not d.side or d.side==c.faction)
        and not ns.Expeditions.prep.hostile(c,d)
end
local function better(a,b)
    return a.score>b.score or a.score==b.score and a.key<b.key
end
local function best(a,r)
    if not a or r.gain>a.gain or r.gain==a.gain and r.id<a.id then return r end
    return a
end
local function highlight(a,g)
    if not g or a.ids[g.id] then return end
    a.ids[g.id]=true;a.gains=a.gains+1
    a.best=best(a.best,g)
end
-- Project the two relevant sources once, never once per band. Keep the best
-- quest reward and a level-indexed set of dungeon drops, not all comparisons.
local gearMemo
local function projected(c)
    local profile=G.upgradeProfile(c)
    local plan=profile and G.plan(c)
    local qOffer=c.offers and c.offers.quest
    local m=gearMemo
    if m and m.c==c and m.level==c.level and m.class==c.class and m.faction==c.faction and
        m.profile==profile and m.plan==plan and m.talents==c.talents and m.style==c.bookStyle and
        m.gear==c.gear and m.bags==c.bags and m.bank==c.bank and m.skills==c.skills and m.reps==c.reps and
        m.completed==c.completed and m.offer==qOffer and m.fn==ns.UpgradeRows then return m end
    m={c=c,level=c.level,class=c.class,faction=c.faction,profile=profile,plan=plan,talents=c.talents,
        gear=c.gear,bags=c.bags,bank=c.bank,completed=c.completed,skills=c.skills,reps=c.reps,
        style=c.bookStyle,offer=qOffer,fn=ns.UpgradeRows,quests={},drops={}}
    if profile and c.gear and level(c)>0 and ns.UpgradeRows then
        local byName={}
        for _,d in ipairs(ns.LootData) do if eligible(c,d) then byName[d.name]=d end end
        for _,source in ipairs({"Quest","Dungeon"}) do
            local rows=ns.UpgradeRows(c,5,nil,source,60)
            for _,r in ipairs(rows) do
                if r.verdict=="Upgrade" and r.gain and r.gain>0 and r.id and r.level then
                    if source=="Quest" and r.questID then
                        m.quests[r.questID]=best(m.quests[r.questID],r)
                    elseif source=="Dungeon" then
                        -- Keep the engine's actual source, including its wing. A shared
                        -- item ID alone does not establish which route supplied a row.
                        local d=byName[(r.location or ""):match("^(.-)  •  ")]
                        if d then
                            local drops=m.drops[d] or {}
                            m.drops[d]=drops
                            local k=band(r.level)
                            drops[k]=best(drops[k],r)
                        end
                    end
                end
            end
        end
    end
    gearMemo=m
    return m
end
local function gainText(g)
    return string.format("%s  •  +%.1f pts  •  Lv %d",g.name,g.gain,g.level)
end
local function itemTip(g)
    return g and ("\nEstimated against current gear  •  "..gainText(g).."\nShift-click to compare.") or ""
end
local function compare(c,g)
    if g and G.read(IsShiftKeyDown) then ns.Insights.open(c,g);return true end
end
local function killProof(c)
    local seen={}
    for i,t in ipairs(c.visits or {}) do
        if i>60 then break end
        if (t.kills or 0)>0 then
            local d=ns.Hunts.resolve(t)
            if d then seen[d]=true end
        end
    end
    return seen
end
local function dungeons(m)
    local c=m.ctx.c
    local seen=killProof(c)
    local pins=c.dungeonShortlist or {}
    for _,d in ipairs(ns.LootData) do
        if eligible(c,d) then
            local pinned=pins[d.name]==true
            local first=math.max(m.current,band(d.min))
            local target
            for i=first,last do
                local a=m.bands[i]
                if not a or d.max<math.max(a.lo,m.level) then break end
                local g
                for k,r in pairs(m.gear.drops[d] or {}) do
                    if k<=i then g=best(g,r) end
                end
                local score=(pinned and 500 or 0)+(d.zone==c.zone and 40 or 0)
                    +(g and math.min(120,g.gain)+20 or 0)-(d.min>m.level and i==m.current and 50 or 0)
                local v={d=d,key=d.name,pinned=pinned,done=seen[d],g=g,score=score}
                a.routes[#a.routes+1]=v
                highlight(a,g)
                if not target then target=v end
            end
            if pinned then
                local a=m.bands[first] or m.bands[m.current]
                local v=target or {d=d,key=d.name,pinned=true,done=seen[d]}
                m.goalD[#m.goalD+1]=v
                a.pins=a.pins+1
                if v.done then a.done=a.done+1 end
            end
        end
    end
end
-- QuestData keeps large detail records lazy. Only use header fields for the
-- shortlist. Resolve branches only on a small set of finalists.
local function leads(m)
    local ctx=m.ctx
    local c=ctx.c
    local seen={}
    local function offer(q,pinned)
        local id=q.id
        if seen[id] then return end
        local live=ctx.live[id]
        if live or pinned then seen[id]=true end
        local done=ctx.done[id] and not live
        local access=ctx.steps[id] and ctx.steps[id].group.item
        local n=math.max(q.level or 0,q.min or 0)
        local i=live and m.current or math.max(m.current,band(n))
        local a=m.bands[i] or m.bands[m.current]
        local g=m.gear.quests[id]
        if g and g.level>a.hi then g=nil end
        if not live and not pinned then
            if done or n<1 or q.event or q.repeatable or not q.observed or not Q.allowed(c,q) then return end
            if (q.min or 0)>60 or q.max and q.max>0 and q.max<math.max(a.lo,m.level) then return end
            if n<a.lo and not (a.endgame and (n>=56 or access)) then return end
            if q.kind=="raid" and not a.endgame then return end
        end
        local here=c.zone and q.zone==c.zone
        local score=(live and (live.done and 5000 or 3000) or 0)+(pinned and 1000 or 0)+
            (access and 350 or 0)+(q.class and 125 or 0)+(here and 100 or 0)+
            (g and 60+math.min(120,g.gain) or 0)-math.abs(n-math.max(m.level,a.lo))*4
        if not live and (q.kind=="raid" or q.kind=="elite" or q.kind=="pvp" or q.kind=="dungeon") then score=score-25 end
        local limit=a.current and maxReview or maxLeads
        local worst=a.pool and a.pool[limit]
        if not pinned and not live and worst and (score<worst.score or score==worst.score and id>=worst.key) then return end
        local v={q=q,key=id,score=score,live=live,pinned=pinned,done=done,g=g,access=access}
        if pinned then
            m.goalQ[#m.goalQ+1]=v
            a.pins=a.pins+1
            if done then a.done=a.done+1 end
        end
        if done then return end
        if live then
            a.live=a.live+1
            if live.done then a.ready=a.ready+1 end
        end
        if pinned or live then
            a.leads[#a.leads+1]=v
        else
            local pool=a.pool
            if not pool then pool={};a.pool=pool end
            local pos=#pool+1
            while pos>1 and better(v,pool[pos-1]) do pool[pos]=pool[pos-1];pos=pos-1 end
            pool[pos]=v
            pool[limit+1]=nil
        end
    end
    for i,id in ipairs(c.pathPins or {}) do
        if i>24 then break end
        if type(id)=="number" then offer(Q.quest(ctx,id),true) end
    end
    for _,v in ipairs(c.active or {}) do offer(Q.quest(ctx,v.id)) end
    if m.level>0 then
        for _,id in ipairs(ns.QuestIDs) do offer(ns.QuestIndex[id]) end
    end
end

local function finish(m,a)
    local pool=a.pool or {}
    if a.current then
        -- Rerank at most 36 nearby leads. Favor actionable starts and avoid
        -- recommending a dozen later chapters of the same unfinished chain.
        local roots={}
        for _,v in ipairs(pool) do
            local state=Q.state(m.ctx,v.q)
            if state=="Check chain" then
                local id=Q.root(m.ctx,v.q).id
                v.score=v.score-(roots[id] and 900 or 50)
                roots[id]=true
            elseif state=="Check branches" or state=="Check rep" then v.score=v.score-45
            elseif state=="Check giver" and v.q.start then v.score=v.score+10 end
        end
        table.sort(pool,better)
    end
    for i=1,math.min(maxLeads,#pool) do a.leads[#a.leads+1]=pool[i] end
    a.pool=nil
    table.sort(a.leads,better)
    table.sort(a.routes,better)
    local top=0
    for _,v in ipairs(a.leads) do
        highlight(a,v.g)
        local z=v.q.zone
        if z and z~="" and z~="Unassigned" then
            a.zones[z]=(a.zones[z] or 0)+(v.live and 3 or 1)
            if a.zones[z]>top then top=a.zones[z];a.zone=z end
        end
    end
    local d=a.routes[1] and a.routes[1].d
    local q=a.leads[1]
    a.zone=a.zone or d and d.zone or "Check quest log"
    a.highlight=a.best and a.best.name or d and d.name or q and q.q.name or "Review options"
    a.quests=#a.leads;a.dungeons=#a.routes
    m.pins=m.pins+a.pins;m.done=m.done+a.done
end
local memo
local function plan(c)
    local ctx,gear=Q.context(c),projected(c)
    local n=level(c)
    local visit=c.visits and c.visits[1]
    local pins=table.concat(c.pathPins or {},",")
    local shortlist={}
    for i,d in ipairs(ns.LootData) do
        if c.dungeonShortlist and c.dungeonShortlist[d.name] then shortlist[#shortlist+1]=i end
    end
    local saved=table.concat(shortlist,",")
    if memo and memo.ctx==ctx and memo.gear==gear and memo.pinned==pins and memo.race==c.raceToken and
        memo.saved==saved and memo.visit==visit then return memo end
    local m={ctx=ctx,gear=gear,level=n,current=band(n),race=c.raceToken,bands={},pinned=pins,saved=saved,
        visit=visit,goalQ={},goalD={},pins=0,done=0}
    for i=m.current,n==0 and 1 or last do m.bands[i]=bucket(n,i) end
    leads(m)
    dungeons(m)
    for _,a in pairs(m.bands) do finish(m,a) end
    memo=m
    return m
end
local function describe(m,a)
    local c=m.ctx.c
    local progress=a.progress
    if a.current and not a.endgame and m.level>0 and c.xp and (c.xpMax or 0)>0 then
        progress=progress+math.max(0,math.min(1,c.xp/c.xpMax))/(a.hi-a.lo+1)
    end
    return {level=m.level,lo=a.lo,hi=a.hi,index=a.index,bands=last,current=m.current,title=a.title,
        endgame=a.endgame,quests=a.quests,live=a.live,ready=a.ready,dungeons=a.dungeons,gains=a.gains,
        pins=m.pins,done=m.done,zone=a.zone,highlight=a.highlight,progress=progress}
end
function L.summary(c)
    local m=plan(c or {})
    return describe(m,m.bands[selected(c)] or m.bands[m.current])
end
local function bands(c,m)
    local rows={}
    local function open(i)
        return function(mouse)
            choose(c,i)
            ns.Navigate(109,mouse=="RightButton" and 3 or 2)
        end
    end
    for i=m.current,last do
        local a=m.bands[i]
        if not a then break end
        local r=describe(m,a)
        r.current=a.current;r.selected=i==selected(c)
        r.pins=a.pins;r.done=a.done
        r.name=a.title;r.note=a.zone.."  •  "..a.highlight
        r.kind=a.quests.." quests";r.value=a.dungeons.." dungeons"
        r.icon=a.best and (a.best.icon or G.icon(a.best.id)) or 134269
        r.action=open(i)
        local d=a.routes[1]
        local q=a.leads[1]
        r.extra=(q and ((q.live and q.live.title or q.q.name).."  •  "..Q.state(m.ctx,q.q)) or "Check the quest library")
            ..(d and ("\nDungeon  •  "..d.d.name) or "")
            ..(a.best and ("\nGear estimate  •  "..gainText(a.best)) or "")
            .."\nClick for quests. Right-click for dungeons."
        r.keywords=a.zone.." "..a.highlight.." "..(d and d.d.name or "")
        rows[#rows+1]=r
    end
    return rows,"Click a level range for quests. Right-click for dungeons. Ranges are planning estimates.",
        "Scan a character to build a path."
end
local function questRow(m,v)
    local c,q,g=m.ctx.c,v.q,v.g
    local state=Q.state(m.ctx,q)
    local title=v.live and v.live.title or q.name
    local prior=state=="Check chain" and Q.root(m.ctx,q)
    local tag=v.live and (v.live.done and "Turn in" or "In log") or v.access and "Access" or
        q.class and "Class" or q.kind or "Quest"
    local area=q.zone or "Unknown zone"
    local note=area.."  •  "..(g and gainText(g) or prior and ("Check #"..prior.id.."  •  "..prior.name) or
        v.live and v.live.done and (q.finisher or "Return to giver") or q.starter or tag)
    local r=row(title,note,v.pinned and "Saved" or (q.level or 0)>0 and ("Lv "..q.level) or tag,state,
        function(mouse)
            if mouse=="RightButton" then ns.QuestPaths.pin(c,q.id)
            elseif not compare(c,g) then ns.QuestPaths.open(c,q.id) end
        end,v.live and v.live.done and 132272 or v.access and 134344 or 134400)
    r.questKey=q.id;r.gear=g
    r.extra=area.."  •  #"..q.id.."  •  "..tag.."  •  "..state..
        (prior and ("\nCheck earlier steps  •  "..prior.name) or "")..
        (v.access and ("\n"..m.ctx.steps[q.id].group.name.."  •  Check personal access") or "")..
        itemTip(g).."\nClick for Quest paths. Right-click to toggle a saved path."
    r.keywords=q.id.." "..area.." "..tag.." "..(g and g.name or "")
    if v.live and v.live.done then r.verdict="Upgrade" end
    return r
end
local function dungeonRow(c,v,goal)
    local d,g=v.d,v.g
    local range=d.min.."–"..d.max
    local status=v.done and "Boss recorded" or v.pinned and "Saved" or d.min>level(c) and "Later" or "Board"
    if goal and not v.done then status="No kill seen" end
    local r=row(d.name,(d.zone or "Check atlas").."  •  "..(g and gainText(g) or ((d.players or "?").." players")),
        "Lv "..range,status,function(mouse)
            if mouse=="RightButton" then ns.DungeonPrep.pin(c,d)
            elseif not compare(c,g) then ns.DungeonPrep.open(c,d) end
        end,133739)
    r.dungeon=d;r.gear=g
    r.extra="Suggested "..range.."  •  "..(d.players or "?").." players. Check entry and group needs."..
        (v.done and "\nAt least one boss kill in recent visit history." or "\nNo confirmed boss kill in recent visit history.")..
        (g and ("\n"..g.location) or "")..itemTip(g).."\nClick for Dungeon board. Right-click to toggle a goal."
    r.keywords=(d.zone or "").." "..(g and g.name or "").." "..(g and g.location or "")
    return r
end
local function link(name,note,tab,mode,icon)
    return row(name,note,"Planning","Open",function() ns.Navigate(tab,mode) end,icon)
end
function L.rows(c,mode)
    if not c then return {},"","Select a character first." end
    local m=plan(c)
    if mode==1 then return bands(c,m) end
    local a=m.bands[selected(c)] or m.bands[m.current]
    local rows={}
    if mode==2 then
        for _,v in ipairs(a.leads) do rows[#rows+1]=questRow(m,v) end
        return rows,a.title.."  •  Up to 12 leads plus logged or saved paths. Right-click to save.",
            "No outstanding leads in this range. See Quest paths or try another range."
    elseif mode==3 then
        for _,v in ipairs(a.routes) do rows[#rows+1]=dungeonRow(c,v) end
        return rows,a.title.."  •  Click for Dungeon board. Right-click to save. Check entry requirements.",
            "No matching dungeons in this range. Try the next band or pursue quest rewards."
    end
    for _,v in ipairs(m.goalQ) do rows[#rows+1]=questRow(m,v) end
    for _,v in ipairs(m.goalD) do rows[#rows+1]=dungeonRow(c,v,true) end
    rows[#rows+1]=link("Saved paths","Right-click quests to save them here and in Quest paths.",105,4,134400)
    rows[#rows+1]=link("Access and keys","Verify personal entry, key and attunement evidence.",6,1,134344)
    if a.endgame then
        rows[#rows+1]=link("Boss hunts","Line up targets from your gear plan and item goals.",85,1,133739)
        rows[#rows+1]=link("BiS plans","Compare your selected level 60 set with current equipment.",15,1,133705)
    else
        rows[#rows+1]=link("Quest circuit","Group nearby quest steps and plan turn-ins.",87,1,134269)
        rows[#rows+1]=link("Zone planner","Look beyond the shortlist in your level range.",46,1,134332)
    end
    rows[#rows+1]=link("My goals","Track equipment, currency and quest quantities.",11,1,132620)
    return rows,"All bands  •  "..m.done.." / "..m.pins.." saved goals have turn-ins or recent boss kills. Right-click to remove."
end
