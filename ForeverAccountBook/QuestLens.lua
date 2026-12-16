-- Quest lens uses Guide's eligibility, waypoint and reward evidence. Only
-- explicit filter changes are saved. Preview pages never become compass routes.
local _,ns=...
local Q,J,N,G,M,W=ns.Guide,ns.Journey,ns.Nav,ns.Gear,ns.MapPins,ns.QuestMap
local L={}
ns.QuestLens=L
local gold,mint,blue,purple,ink,dim="f0c989","6ee0c6","91cafe","d8b2ff","ecf4f7","a8bfcb"
local colors={ready=gold,log=blue,gain=mint,earlier=purple,lead=ink}
local views=setmetatable({},{__mode="k"})
local switches={
    {"ready","Turn-ins","Show the last step of completed objectives in your log.",true,132272,gold},
    {"log","Objectives","Show unfinished quests in your log with a known next stop.",true,134332,blue},
    {"lead","New quests","Show level-fit leads and earlier pickups. Check the giver first.",true,134331,ink},
    {"group","Group content","Include elite, group, dungeon and raid leads.",true,133739,purple},
    {"hints","Classic hints","Include older reference positions. Live waypoints always take priority.",true,134269,gold},
    {"gains","Upgrades only","Limit pins to positive, scored upgrades for this character.",false,132637,mint}
}
local function pref(c)
    local raw=type(c.questLens)=="table" and c.questLens or {}
    local o={changes=0}
    for _,info in ipairs(switches) do
        local k=info[1]
        o[k]=info[4]
        if type(raw[k])=="boolean" then o[k]=raw[k] end
        if o[k]~=info[4] then o.changes=o.changes+1 end
    end
    return o
end
local function state(c)
    local v=views[c] or {}
    if not ns.checking then views[c]=v end
    return v
end
local function go(m) return function() ns.Navigate(121,m) end end
local function valid(id) return type(id)=="number" and id>0 and id<2147483648 and math.floor(id)==id end
local function title(ctx,q)
    local a=ctx.live[q.id]
    return a and a.title or q.name or "Quest #"..q.id
end
local function gain(r) return G.formatGain(r.gain).." pts" end
-- Check each reward option separately. The largest theoretical gain can be
-- ineligible while a second item from the same quest is a usable upgrade.
local function rewardEligible(ctx,q)
    if ctx.live[q.id] then return true end
    if ns.QuestEligibility then
        local e=ns.QuestEligibility.resolve(ctx,q.id)
        if not e.eligible and e.status~="lead" then return false end
    end
    local l=ctx.c.level or 0
    return not ctx.done[q.id] and Q.allowed(ctx.c,q) and q.observed and not q.event and
        (q.min or 0)<=l and (not q.max or q.max<=0 or q.max>=l) and (q.level or 0)>0 and q.level<=l+3
end
local function upgraded(ctx,id)
    if ctx.c.gear and ctx.byQuest[id] and rewardEligible(ctx,Q.quest(ctx,id)) then return M.upgrade(ctx,id) end
end
local function marker(ctx,q,batch)
    local raw,step,actual=Q.destination(ctx,q,batch)
    local p=N.copy(raw)
    if not p or p.x==0 and p.y==0 or not actual then return end
    local a=ctx.live[actual.id]
    if not a and not Q.allowed(ctx.c,actual) then return end
    p.legacy=raw.legacy
    p.source=raw.source
    return p,step,actual,a
end
local function group(q)
    return q.kind=="elite" or q.kind=="group" or q.kind=="dungeon" or q.kind=="raid"
end
local function node(ctx,q)
    local id=q.id
    local condition=Q.state(ctx,q)
    local v=upgraded(ctx,id)
    local accent=condition=="Turned in" and mint or condition=="Turn in" and gold or condition=="In log" and blue or
        (condition=="Check chain" or condition=="Check branches") and purple or condition=="Other character" and dim or ink
    local desc=Q.lv(q).."  •  "..(q.zone or "Unassigned").."  •  #"..id
    local r=Q.row(title(ctx,q),desc,q.kind or "Quest",condition,nil,v and (v.icon or G.icon(v.id)) or ctx.live[id] and 134332 or 134331)
    r.questKey=id;r.accent=accent;r.upgrade=v
    r.extra=desc.."\n"..condition..(v and "\n"..v.name.."  •  "..gain(v) or "")
    if ns.QuestEligibility then
        local e=ns.QuestEligibility.resolve(ctx,id)
        if e.reason~=condition then r.extra=r.extra.."\n"..e.reason end
    end
    r.keywords=desc.." "..(v and v.name or "").." "..(q.starter or "")
    return r
end
local function zoneRows(s)
    local ctx,c,o=s.ctx,s.ctx.c,s.options
    local here=c==J.player() and M.outdoors() and N.here()
    local current=here and here.map or (c==J.player() and M.outdoors() and G.read(C_Map and C_Map.GetBestMapForUnit,"player"))
    local zones,seen,batch={},{},{}
    local function add(id)
        if seen[id] or not valid(id) then return end
        seen[id]=true
        local q=Q.quest(ctx,id)
        local v=upgraded(ctx,id)
        if o.gains and not v or not o.group and group(q) then return end
        local p,step,actual,a=marker(ctx,q,batch)
        if not p or not o.hints and p.legacy or not o.group and group(actual) then return end
        local stage=a and (a.done and "ready" or "log") or "lead"
        if not o[stage] then return end
        local earlier=actual.id~=id
        local style=stage=="ready" and "ready" or earlier and "earlier" or v and "gain" or stage
        local z=zones[p.map]
        if not z then
            z={id=p.map,name=N.zone(p.map),rows={},gains=0}
            zones[p.map]=z;s.zones[#s.zones+1]=z
        end
        local r=node(ctx,q)
        local hint=p.legacy and "Classic hint" or step
        local coords=string.format("%.1f, %.1f",p.x,p.y)
        local why=earlier and ("First  •  "..title(ctx,actual)) or (a and a.done and "Turn in" or hint)
        local sub=v and (gain(v).."  •  "..v.name) or (why.."  •  "..coords)
        r.loc=p;r.actual=actual.id;r.logged=a~=nil;r.ready=a and a.done==true or false
        r.step=step;r.style=style;r.accent=colors[style]
        r.note=sub;r.kind=why;r.keywords=r.keywords.." "..z.name.." "..why.." "..hint
        local source=p.legacy and "Classic hint" or p.source or "Reference"
        r.extra=r.extra.."\n"..why.."  •  "..z.name.."  "..coords.."  •  "..source.."\nClick for branches. Right-click for quest details. Ctrl-click for World Map."
        r.action=function(mouse)
            if W.modified(mouse) then W.showQuest(c,id)
            elseif mouse=="RightButton" then Q.open(c,id)
            else L.open(c,id) end
        end
        r.rank=(stage=="ready" and 8 or 0)+(v and 4 or 0)+(a and 2 or 0)+(earlier and 0 or 1)
        if here and here.map==p.map then r.distance=((here.x-p.x)*1.5)^2+(here.y-p.y)^2 end
        if v then z.gains=z.gains+1 end
        z.rows[#z.rows+1]=r
    end
    for id in pairs(ctx.live) do add(id) end
    for _,r in ipairs(Q.picks(ctx,1)) do add(r.questKey) end
    if c.gear then
        for id in pairs(ctx.byQuest) do if not seen[id] and upgraded(ctx,id) then add(id) end end
    end
    table.sort(s.zones,function(a,b) return a.name<b.name or a.name==b.name and a.id<b.id end)
    local z=zones[s.view.zone] or zones[current]
    if not z and not current and c.zone then
        for _,item in ipairs(s.zones) do if item.name==c.zone then z=item;break end end
    end
    if not z then
        for _,item in ipairs(s.zones) do
            if not z or #item.rows>#z.rows then z=item end
        end
    end
    if z then
        s.zone=z;s.here=here and here.map==z.id and here or nil
        table.sort(z.rows,function(a,b)
            if a.rank~=b.rank then return a.rank>b.rank end
            if a.distance~=b.distance then return a.distance<b.distance end
            return a.questKey<b.questKey
        end)
    end
    return z and z.rows or {}
end
local function rewards(s)
    local ctx,c=s.ctx,s.ctx.c
    local rows={}
    if not c.gear then return rows end
    for id,choices in pairs(ctx.byQuest) do
        local q=Q.quest(ctx,id)
        if rewardEligible(ctx,q) then
            local how=Q.state(ctx,q)
            local e=ns.QuestEligibility and ns.QuestEligibility.resolve(ctx,id)
            local blocked=e and (not e.eligible or e.id~=id) or how=="Check branches" or how=="Check chain"
            for _,v in pairs(choices) do
                if v.verdict=="Upgrade" and v.gain and v.gain>0 then
                    local r=Q.row(v.name,title(ctx,q).."  •  "..how,G.labels[v.slot] or "Gear",gain(v),function(mouse)
                        if W.modified(mouse) then W.showQuest(c,id)
                        elseif mouse=="RightButton" then L.open(c,id)
                        elseif G.read(IsShiftKeyDown) then Q.open(c,id,3)
                        else ns.Insights.open(c,v) end
                    end,v.icon or G.icon(v.id))
                    r.questKey=id;r.raw=v;r.verdict=blocked and "Future" or "Upgrade"
                    r.accent=blocked and purple or mint
                    r.keywords=table.concat({q.zone or "",id,v.id,q.kind or ""}," ")
                    r.extra=Q.lv(q).."  •  #"..id.."  •  "..(q.zone or "Unassigned").."\nCompare the item. Right-click for branches. Shift-click for all rewards.\nCtrl-click to preview the next step on the World Map."
                    rows[#rows+1]=r
                end
            end
        end
    end
    table.sort(rows,function(a,b)
        if a.verdict~=b.verdict then return a.verdict=="Upgrade" end
        if a.raw.gain~=b.raw.gain then return a.raw.gain>b.raw.gain end
        if a.questKey~=b.questKey then return a.questKey<b.questKey end
        return a.raw.id<b.raw.id
    end)
    return rows
end
function L.open(c,id)
    if ns.checking or not c or not valid(id) then return end
    local v=state(c)
    if v.focus~=id then v.previous=v.focus;v.focus=id end
    ns.Navigate(121,3)
end
local function branches(s)
    local ctx,c=s.ctx,s.ctx.c
    local id=s.view.focus or Q.selected[c] or c.guideWatch or (c.active and c.active[1] and c.active[1].id)
    if not valid(id) then
        local first=Q.picks(ctx,1)[1]
        id=first and first.questKey
    end
    if not valid(id) then return {} end
    local q=Q.quest(ctx,id)
    local seen,out={[id]=true},{}
    local step=ctx.steps[id]
    s.focus=node(ctx,q)
    s.focus.kind=step and step.group.name or q.kind or "Quest"
    s.focus.action=function() Q.open(c,id) end
    s.focus.extra=s.focus.extra.."\nClick for quest details."
    local p,status,actual=marker(ctx,q,{})
    s.focus.loc=p
    s.focus.hint=actual and (actual.id==id and status or "First  •  "..title(ctx,actual)) or s.focus.value
    s.focus.detail=p and Q.location(p) or (q.starter or "Check the quest guide for details.")
    local function add(k,earlier,recorded)
        if not valid(k) or seen[k] then return end
        seen[k]=true
        local r=node(ctx,Q.quest(ctx,k))
        r.kind=earlier and "Prior" or "Next"
        r.extra=r.extra.."\n"..(recorded and "Recorded step" or "Linked quest").."  •  Branches can be alternatives.\nClick to explore. Right-click for details."
        r.action=function(mouse)
            if W.modified(mouse) then W.showQuest(c,k)
            elseif mouse=="RightButton" then Q.open(c,k)
            else L.open(c,k) end
        end
        out[#out+1]=r
    end
    for _,k in ipairs(q.parents or {}) do add(k,true) end
    add(q.prev,true)
    if step then add(step.before,true,true) end
    s.prior=#out
    for _,k in ipairs(q.children or {}) do add(k,false) end
    add(q.next,false)
    if step then
        local nextPair=step.group.steps[step.index+1]
        if nextPair then add(nextPair[1],false,true) end
    end
    s.after=#out-s.prior
    return out
end
local function reset(c)
    if ns.checking then return end
    c.questLens=nil;state(c).zone=nil
    ns.Navigate(121,1)
end
local function filters(s)
    local c=s.ctx.c
    local out={}
    for _,v in ipairs(switches) do
        local key,on=v[1],s.options[v[1]]
        local r=Q.row(v[2],v[3],"Map filter",on and "On" or "Off",function()
            if ns.checking then return end
            local o=pref(c)
            o[key]=not o[key];o.changes=nil
            c.questLens=o
        end,v[5])
        r.accent=on and v[6] or dim
        r.progress=on and 1 or 0
        out[#out+1]=r
    end
    out[#out+1]=Q.row("Restore defaults","Show all level-fit pins and return to automatic zone selection.","Map filters","Reset",function() reset(c) end,134269)
    return out
end
function L.snapshot(c,m)
    local s={ctx=Q.context(c,m~=4 and c.gear~=nil),mode=m,options=pref(c),view=state(c),zones={}}
    if m==1 then
        s.rows=zoneRows(s)
        s.info="Click a number for branches. Right-click for quest details. Ctrl-click for World Map."
        s.empty="No pins match. Try another zone or change your filters."
    elseif m==2 then
        s.rows=rewards(s)
        s.info="All zones. Compare a reward or right-click for branches. Purple marks a chain to check."
        s.empty=c.gear and "No scored quest upgrades. Check the guide for unscored rewards." or "Log in on this character to record equipment."
    elseif m==3 then
        s.rows=branches(s)
        s.info="Click a link to explore. Right-click for details. Branches can be alternatives."
        s.empty=s.focus and "No direct links recorded. Check the giver for other requirements." or "Choose a quest on the map or in the guide."
    else
        s.rows=filters(s)
        s.info="Filters affect the Quest lens map for this character. Rewards always cover all zones."
    end
    return s
end
function L.rows(c,m,s)
    if not c then return {},"Choose a character.","No character selected." end
    s=s and (s.data or s)
    if not s or s.mode~=m or s.ctx.c~=c then s=L.snapshot(c,m) end
    return s.rows,s.info,s.empty
end
function L.describe(c)
    local ready=0
    local active=c and c.active or {}
    for _,a in ipairs(active) do if a.done then ready=ready+1 end end
    return #active.." in log",ready.." ready to turn in",#active>0 and ready/#active or nil
end
local function zoneMenu(s,menu,entry,start)
    local function choose(id)
        s.view.zone=id
        ns.Navigate(121,1)
    end
    local list={entry("Automatic zone",function() choose(nil) end,134269,not s.view.zone)}
    local function more(n) return function() zoneMenu(s,menu,entry,n) end end
    if start>1 then list[#list+1]=entry("Previous zones",more(start-23)) end
    for i=start,math.min(start+22,#s.zones) do
        local z=s.zones[i]
        list[#list+1]=entry(z.name.."  •  "..#z.rows,function() choose(z.id) end,134269,s.zone==z)
    end
    if #s.zones>=start+23 then list[#list+1]=entry("More zones",more(start+23)) end
    menu("Choose a zone   •   Matching pins",list)
end
local function logMenu(s,menu,entry,start)
    local c=s.ctx.c
    local log=c.active or {}
    local list={
        entry("World Map pin settings",function() ns.Navigate(91,1) end,134269),
        entry("Browse quest guide",function() ns.Navigate(39,1) end,134332)
    }
    local function more(n) return function() logMenu(s,menu,entry,n) end end
    if start>1 then list[#list+1]=entry("Previous quests",more(start-22)) end
    for i=start,math.min(start+21,#log) do
        local a=log[i]
        if valid(a.id) then
            list[#list+1]=entry(a.title or ("Quest #"..a.id),function() L.open(c,a.id) end,
                a.done and 132272 or 134331,s.focus and s.focus.questKey==a.id)
        end
    end
    if #log>=start+22 then list[#list+1]=entry("More quests",more(start+22)) end
    menu("Explore any logged quest   •   "..#log.." in log",list)
end
function L.toolbar(c,t,m,tile,action,menu,entry)
    local s=L.snapshot(c,m)
    if m==1 then
        tile(1,"ZONE",s.zone and s.zone.name or "Choose zone",#s.zones.." zones  •  Select",134269,function() zoneMenu(s,menu,entry,1) end,blue)
    else
        tile(1,"QUEST LENS","Map","See numbered pins",134269,go(1),blue)
    end
    tile(2,"GEAR",m==2 and (#s.rows.." upgrades") or "Rewards",m==1 and ((s.zone and s.zone.gains or 0).." leads in zone") or "Compare all zones",132637,go(2),mint)
    tile(3,"CHAINS",m==3 and s.focus and s.focus.name or "Branches",m==3 and s.focus and (s.prior.." prior  •  "..s.after.." next") or "Explore linked quests",134332,go(3),purple)
    tile(4,"MAP FILTERS",s.options.changes==0 and "Default" or (s.options.changes.." changed"),"Edit pin visibility",132620,go(4),gold)
    action("Log",function() logMenu(s,menu,entry,1) end)
    return {owner=c,tab=t,data=s}
end
