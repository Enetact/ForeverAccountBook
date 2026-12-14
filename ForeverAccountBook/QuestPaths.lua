-- A path is evidence of related quests, never a guarantee of availability.
local _,ns=...
local Q,G,J,I,P=ns.Guide,ns.Gear,ns.Journey,ns.Insights,ns.Planner
local H={};ns.QuestPaths=H
H.filters={"Quest log","Gear gains","Access","Nearby level"}
local function title(ctx,q) return ctx.live[q.id] and ctx.live[q.id].title or q.name end
local function valid(ctx,id)
    return id and (ctx.live[id] or ctx.steps[id] or ns.QuestIndex[id])
end
local function focus(ctx)
    local c=ctx.c
    for _,id in ipairs({c.pathQuest or 0,Q.selected[c] or 0,c.guideWatch or 0}) do
        if valid(ctx,id) then return id end
    end
    if c.active and c.active[1] then return c.active[1].id end
end
local function saved(c,id)
    for i,n in ipairs(c.pathPins or {}) do if n==id then return i end end
end
function H.pin(c,id)
    local ctx=Q.context(c)
    local list,index=c.pathPins or {},saved(c,id)
    if not index and not valid(ctx,id) then return end
    if index then table.remove(list,index);P.message="Removed from saved paths."
    elseif #list>=24 then P.message="24 paths saved. Right-click one in Saved to remove it.";return
    else table.insert(list,1,id);P.message="Saved quest path." end
    c.pathPins=list
end
function H.open(c,id)
    if id and not valid(Q.context(c),id) then
        ns.Navigate(105,1);P.message="No matching quest ID in this character's log or reference.";ns.Changed();return
    end
    local previous=c.pathQuest
    if id then c.pathQuest=id end
    ns.Navigate(105,id and 2 or 1)
    if ns.PrevPath then ns.PrevPath(previous) end
end
local function links(q,up)
    local a=up and q.parents or not up and q.children
    if a and #a>0 then return a end
    local k=up and q.prev or not up and q.next
    if type(k)=="number" and k>0 then return {k} end
    return {}
end
local function graph(ctx,id)
    local nodes,seen,depths={},{},{}
    local clipped=false
    local function put(n,depth,from)
        if seen[n] or n<=0 then return end
        if #nodes>=120 or math.abs(depth)>48 then clipped=true;return end
        local q=Q.quest(ctx,n)
        if n~=id and not ctx.live[n] and not Q.allowed(ctx.c,q) then return end
        local node={q=q,depth=depth,from=from}
        nodes[#nodes+1]=node;seen[n]=node
        depths[depth]=(depths[depth] or 0)+1
        return node
    end
    local anchor=put(id,0)
    local recorded=ctx.steps[id]
    if recorded then
        for k,v in ipairs(recorded.group.steps) do put(v[1],k-recorded.index) end
    else
        for _,up in ipairs({true,false}) do
            local work={anchor}
            local i=1
            while i<=#work do
                local base=work[i]
                for _,key in ipairs(links(base.q,up)) do
                    local node=put(key,base.depth+(up and -1 or 1),base.q.id)
                    if node then work[#work+1]=node end
                end
                i=i+1
            end
        end
    end
    table.sort(nodes,function(a,b)
        if a.depth~=b.depth then return a.depth<b.depth end
        return a.q.id<b.q.id
    end)
    local count,done,branches=0,0,false
    for _,v in ipairs(nodes) do
        v.branch=depths[v.depth]>1
        if v.branch or (not recorded and (#links(v.q,true)>1 or #links(v.q,false)>1)) then branches=true end
        v.state=Q.state(ctx,v.q)
        if v.state=="Turned in" then done=done+1 end
        if ctx.live[v.q.id] then count=count+1 end
    end
    return {title=title(ctx,anchor.q),nodes=nodes,id=id,done=done,live=count,total=#nodes,branches=branches,
        order=recorded and recorded.group.name,clipped=clipped,root=Q.root(ctx,anchor.q)}
end
local function positive(v) return v and v.verdict=="Upgrade" and v.gain and v.gain>0 end
local memo={}
local function plan(c)
    local ctx=Q.context(c,true)
    local id=focus(ctx)
    local limit=c.pathAhead and c.level and c.level<60 and 60 or nil
    if memo.ctx==ctx and memo.id==id and memo.limit==limit and memo.gear==ctx.gear then return memo end
    local a=id and graph(ctx,id) or {nodes={},title="Select a quest",live=0,total=0,done=0}
    a.ctx=ctx;a.gear=ctx.gear;a.limit=limit;a.gains={};a.items={};a.count=0
    local function index(pool)
        for _,r in ipairs(pool) do
            if r.questID and r.id then
                local k=r.questID
                a.items[k]=a.items[k] or {};a.items[k][r.id]=r
                if positive(r) and (not a.gains[k] or a.gains[k].gain<r.gain) then a.gains[k]=r end
            end
        end
    end
    index(a.gear)
    if limit then index(ns.UpgradeRows(c,5,nil,"Quest",limit)) end
    for i,v in ipairs(a.nodes) do
        if v.q.id==id then a.position=i end
        if a.gains[v.q.id] and v.state~="Turned in" then a.count=a.count+1 end
    end
    memo=a
    return a
end
function H.summary(c)
    local a=plan(c)
    return {id=a.id,position=a.position,title=a.title,total=a.total,done=a.done,live=a.live,count=a.count,branches=a.branches,
        pinned=saved(c,a.id),limit=a.limit,mode=H.filters[c.pathMode] or H.filters[1]}
end
local function queued(c,id)
    for _,n in ipairs(c.routeQuests or {}) do if n==id then return true end end
end
local function targets(c,a,query,pins)
    local list,seen={},{}
    local ctx=a.ctx
    local term=(query or ""):lower():match("^%s*(.-)%s*$")
    local number=tonumber(term:match("^#?(%d+)$") or "")
    local mode=c.pathMode or 1
    local function include(id,source,rank)
        if pins and not valid(ctx,id) then
            list[#list+1]={name="Saved quest #"..id,questKey=id,kind="Saved",value="Unavailable",icon=134332,
                note="Outside the current log and reference. Right-click to remove.",
                action=function(mouse) if mouse=="RightButton" then H.pin(c,id) end end}
            return
        end
        if not valid(ctx,id) or seen[id] then return end
        local q=Q.quest(ctx,id)
        if not pins and not ctx.live[id] and not Q.allowed(c,q) then return end
        local s=Q.state(ctx,q)
        local v=a.gains[id]
        if s=="Turned in" then v=nil end
        local note=(source or q.zone or "Quest").."   •   "..Q.lv(q).."   •   #"..id
        local r=Q.qrow(ctx,q,note,v and G.labels[v.slot] or s,v and string.format("+%.1f pts",v.gain) or "Path")
        r.rank=rank or 0
        if v then r.note=v.name.."   •   "..note;r.verdict="Upgrade" end
        if saved(c,id) then r.name="* "..r.name end
        r.extra=title(ctx,q).."   •   "..s.."\n"..note.."\nClick for the path. Right-click to toggle a saved path. Ctrl-click for World Map."
        r.action=function(mouse) if mouse=="RightButton" then H.pin(c,id) else H.open(c,id) end end
        list[#list+1]=r;seen[id]=true
    end
    if pins then
        for _,id in ipairs(c.pathPins or {}) do include(id) end
        return list,"Saved on this character. Right-click a path to remove it.","Right-click targets to save up to 24 paths."
    elseif term~="" then
        if number then include(number)
        else
            local function match(id)
                local q=Q.quest(ctx,id)
                if title(ctx,q):lower():find(term,1,true) or (q.zone or ""):lower():find(term,1,true) then include(id) end
            end
            for _,v in ipairs(c.active or {}) do match(v.id) end
            for _,id in ipairs(ns.QuestIDs) do
                if #list>=120 then break end
                match(id)
            end
        end
        return list,"Character search   •   First 120 matching quests. Click for the path.","No matching reference or logged quest."
    elseif mode==2 then
        for id,r in pairs(a.gains) do
            if not ctx.done[id] or ctx.live[id] then include(id,nil,r.gain) end
        end
    elseif mode==3 then
        for _,g in ipairs(ns.Chains(c)) do
            if g.steps and #g.steps>0 then include(g.steps[#g.steps][1],g.name) end
        end
    elseif mode==4 then
        for _,r in ipairs(Q.picks(ctx,1)) do
            if r.questKey then include(r.questKey,nil,r.score) end
            if #list>=80 then break end
        end
    else
        for _,v in ipairs(c.active or {}) do include(v.id,nil,v.done and 2 or 1) end
        if #list==0 then
            for _,r in ipairs(Q.picks(ctx,1)) do
                if r.questKey then include(r.questKey,nil,r.score) end
                if #list>=12 then break end
            end
            return list,"No logged quests. Showing nearby leads. Search any name, zone or ID.","Search the reference or open your quest log."
        end
    end
    table.sort(list,function(x,y) if x.rank~=y.rank then return x.rank>y.rank end;return x.questKey<y.questKey end)
    return list,"Click for the path. Right-click to save. Search by name, zone or ID.","No matches. Try a different target list or level range."
end
local function path(c,a)
    local rows={}
    for i,v in ipairs(a.nodes) do
        local q=v.q
        local gain=a.gains[q.id]
        local r=Q.qrow(a.ctx,q)
        r.number=i;r.active=q.id==a.id;r.branch=v.branch;r.state=v.state
        r.kind=v.branch and "Branch" or r.active and "Target" or v.depth<0 and "Earlier" or "Later"
        r.value=v.state;r.inRoute=queued(c,q.id)
        r.note=Q.lv(q).."   •   "..(q.zone or "Unknown zone").."   •   #"..q.id
        if gain and v.state~="Turned in" then r.gain=string.format("+%.1f pts",gain.gain);r.note=r.note.."   •   "..gain.name end
        r.extra=r.note..(v.from and "\nLinked to "..title(a.ctx,Q.quest(a.ctx,v.from)) or "").."\n"..v.state
            .."\nClick for details. Right-click to toggle My route. Shift-click to check directions. Ctrl-click for World Map."
        r.action=function(mouse)
            if ns.QuestMap and ns.QuestMap.modified(mouse) then ns.QuestMap.showQuest(c,q.id)
            elseif mouse=="RightButton" then Q.queue(c,q.id)
            elseif G.read(IsShiftKeyDown) then
                if v.state=="Turned in" or v.state=="Check branches" then P.message="Inspect this step before navigating."
                else Q.follow(c,q.id) end
            else Q.open(c,q.id,1) end
        end
        rows[i]=r
    end
    local hint=a.clipped and "Large path trimmed. Open a later step to continue." or a.order and a.order.."   •   Recorded order. Verify parallel steps."
        or a.branches and "Branches are related alternatives. Check live requirements." or "Click for steps. Shift-click for directions. Right-click toggles My route."
    return rows,hint,"Choose a target, search by quest ID or use Quest details."
end
local function rewards(c,a)
    local list={}
    for _,node in ipairs(a.nodes) do
        local q=node.q
        local seen,choice={},{}
        for _,id in ipairs(q.choices or {}) do choice[id]=true end
        local function add(id)
            if seen[id] then return end
            seen[id]=true
            local v=a.items[q.id] and a.items[q.id][id]
            local x=ns.CatalogByID(id) or {id=id}
            local name=v and v.name or G.title(x)
            local why=node.state=="Turned in" and "Turned in" or v and v.level and v.level>(c.level or 0) and "Lv "..v.level or node.state
            local hit=node.state~="Turned in" and positive(v)
            local r=Q.row(name,title(a.ctx,q).."   •   "..why,choice[id] and "Choice" or "Reward",hit and string.format("+%.1f pts",v.gain) or "Inspect",
                function(mouse)
                    if mouse=="RightButton" then H.open(c,q.id)
                    elseif v then I.open(c,v) else Q.open(c,q.id,3) end
                end,G.icon(id))
            r.id=id;r.link="item:"..id;r.raw=v;r.keywords=q.id.." "..name;r.quality=x.quality
            r.verdict=hit and "Upgrade" or nil;r.extra=(v and v.extra or "Check the live reward offer.").."\nRight-click to focus this quest's path."
            list[#list+1]=r
        end
        for _,id in ipairs(q.rewards or {}) do add(id) end
        for _,id in ipairs(q.choices or {}) do add(id) end
        for id in pairs(a.items[q.id] or {}) do add(id) end
    end
    return list,"Path order   •   Right-click to focus the source quest. Verify rewards in game.","No item rewards recorded for this path."
end
function H.rows(c,m,query)
    local a=plan(c)
    if m==1 or m==4 then return targets(c,a,query,m==4) end
    if m==2 then return path(c,a) end
    return rewards(c,a)
end
