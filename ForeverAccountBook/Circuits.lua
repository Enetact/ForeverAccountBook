-- Local quest planning. Only an explicit click changes a compass target or the saved queue.
local _,ns=...
local Q,N,J,G,P=ns.Guide,ns.Nav,ns.Journey,ns.Gear,ns.Planner
local C={};ns.Circuits=C
local focus=setmetatable({},{__mode="k"})
local orders={"Turn-ins first","Upgrades first","Nearest first"}
local limits={6,12,18,24}
local radii={0,25,50,100}
local function oneOf(t,v,default)
    for _,x in ipairs(t) do if x==v then return v end end
    return default
end
local function options(c)
    local s=type(c.circuitOptions)=="table" and c.circuitOptions or {}
    return {order=oneOf(orders,s.order,orders[1]),limit=oneOf(limits,s.limit,12),
        radius=oneOf(radii,s.radius,25),legacy=s.legacy==true,leads=s.leads==true}
end
local function id(n)
    return type(n)=="number" and n>0 and n<=2147483647 and n==math.floor(n)
end
local function valid(p)
    return type(p)=="table" and id(p.map) and p.map<=100000 and
        type(p.x)=="number" and p.x>=0 and p.x<=100 and
        type(p.y)=="number" and p.y>=0 and p.y<=100 and (p.x~=0 or p.y~=0)
end
local function coord(p) return string.format("%.1f, %.1f",p.x,p.y) end
local function yards(n) return n and string.format("%.0f yd",n) or "Map order" end
local function formatGain(v) return string.format("+%.1f",v) end
local function name(v) return v.title or v.q.name end
local function pickup(ctx,q)
    local status=Q.state(ctx,q)
    if status=="Check giver" or status=="Check log" then return end
    return status
end

-- Use a private live table when the client reports completion changes between
-- collector snapshots. The guide cache and the saved character stay untouched.
local function context(c,gear)
    local base=Q.context(c,gear)
    if c~=J.player() or G.read(InCombatLockdown) or not C_QuestLog or not C_QuestLog.IsComplete then return base end
    local live={}
    for key,a in pairs(base.live) do
        local ready=G.read(C_QuestLog.IsComplete,key)
        if type(ready)=="boolean" and ready~=a.done then
            live[key]=setmetatable({done=ready},{__index=a})
        else live[key]=a end
    end
    return setmetatable({live=live},{__index=base})
end
local function resolve(ctx,q,opt,batch)
    local e=ns.QuestEligibility and ns.QuestEligibility.resolve(ctx,q.id)
    if e then
        if not e.eligible and not (opt.leads and e.status=="lead") and
            not (ctx.c~=J.player() and ctx.live[e.id] and (e.status=="objective" or e.status=="turnin")) then
            return nil,e.reason,e.q
        end
    else
        if ctx.done[q.id] and not ctx.live[q.id] then return nil,"Turned in" end
        if not ctx.live[q.id] and not Q.allowed(ctx.c,q) then return nil,"Other character" end
    end
    local actual=e and e.q or Q.root(ctx,q)
    local active=ctx.live[actual.id]
    if not active and not e then
        local issue=pickup(ctx,actual)
        if issue then return nil,issue,actual end
    end
    local p,stage=Q.destination(ctx,actual,batch)
    if not valid(p) then
        return nil,active and (active.done and "Find turn-in" or "Check objectives") or "Find giver",actual
    end
    if p.legacy and not opt.legacy then return nil,"Classic hint off",actual,p end
    if active then stage=active.done and "Turn in" or "Objective" end
    return {q=actual,p=p,stage=stage,title=active and active.title,preview=e and not e.eligible,
        source=p.legacy and "Classic hint" or p.source or "Reference",
        turn=active~=nil and active.done==true,live=active~=nil,goals={},gain=0}
end
-- Sessions share the same log freshness, prerequisite and map checks as circuits.
C.context,C.resolve=context,resolve
local function reward(ctx,key)
    local v=ctx.best[key]
    if v and v.verdict=="Upgrade" and v.gain and v.gain>0 then return v end
end
local function weight(v,order)
    if v.first then return -1 end
    if order==orders[1] and v.turn or order==orders[2] and v.gain>0 then return 0 end
    return 1
end
local function collect(c,model)
    local ctx=context(c,true)
    local pool,seen,steps,batch={}, {}, {}, {}
    local function offer(key,why,optional)
        if not id(key) or seen[key] then return end
        seen[key]=true
        local q=Q.quest(ctx,key)
        local v,reason,actual,p=resolve(ctx,q,model.opt,batch)
        if not v then
            if reason~="Turned in" and not optional then
                table.insert(model.wait,{q=q,actual=actual,reason=reason,p=p,why=why})
            end
            return
        end
        if optional and (not model.origin or v.p.map~=model.origin.map or v.q.id~=q.id
            or not q.observed or q.repeatable or q.kind=="raid" or q.kind=="dungeon" or q.kind=="pvp") then return end
        local k=v.q.id
        local existing=steps[k]
        if existing then v=existing
        else
            steps[k]=v;pool[#pool+1]=v
            v.why=why;v.index=#pool
        end
        if k~=key then v.goals[#v.goals+1]=q end
        local r=reward(ctx,key) or reward(ctx,k)
        if r and r.gain>v.gain then
            v.gear=r.name;v.gain=r.gain;v.future=key~=k and ctx.best[key]==r
        end
        return not existing
    end
    offer(c.guideWatch,"Following")
    for _,key in ipairs(c.routeQuests or {}) do offer(key,"My route") end
    for _,key in ipairs(c.questStars or {}) do offer(key,"Tracker") end
    for _,g in ipairs(c.goals or {}) do
        if g.kind=="quest" then offer(g.id,"Quest goal")
        elseif g.kind=="item" and ns.CatalogByID and id(g.id) then
            local item=ns.CatalogByID(g.id)
            local held=G.inventory(c).quantities[g.id]
            if item and item.questID and (not held or held.gear+held.bags+held.bank<(g.qty or 1)) then
                offer(item.questID,"Item goal")
            end
        end
    end
    for _,a in ipairs(c.active or {}) do offer(a.id,"Quest log") end
    if model.opt.leads and model.origin then
        local count=0
        for _,r in ipairs(Q.picks(Q.context(c),2)) do
            if offer(r.questKey,"Local lead",true) then count=count+1 end
            if count>=12 then break end
        end
    end
    return pool
end

-- Build one map at a time. Never add a distance across a portal or map change.
local function mapPool(c,model,pool)
    local view=focus[c] or {}
    local counts,largest,most={},nil,0
    for _,v in ipairs(pool) do
        local m=v.p.map
        counts[m]=(counts[m] or 0)+1
        if counts[m]>most then most=counts[m];largest=m end
    end
    local here=model.origin
    local map=counts[view.map] and view.map or here and counts[here.map] and here.map or largest or here and here.map
    model.map=map
    if here and here.map~=map then model.origin=nil end
    local pivot=model.origin
    local measured=true
    for _,v in ipairs(pool) do
        if v.p.map~=map then
            v.reason="Other map";v.switch=true;model.wait[#model.wait+1]=v
        else
            model.localList[#model.localList+1]=v
            pivot=pivot or v.p
            v.first=view.first==v.q.id
            v.tier=weight(v,model.opt.order)
            -- One projection per destination. All comparisons then use this common basis.
            local x,y,exact=N.vector(pivot,v.p)
            if not exact or not x or not y then measured=false end
            v.dx=x;v.dy=y
        end
    end
    model.measured=measured
    for _,v in ipairs(model.localList) do
        if not measured then v.dx=(v.p.x-pivot.x)*1.5;v.dy=v.p.y-pivot.y end
        if model.origin then v.range=math.sqrt(v.dx^2+v.dy^2) end
    end
end
local function distance(a,b)
    if not a or not b then return 0 end
    return math.sqrt((a.dx-b.dx)^2+(a.dy-b.dy)^2)
end
local function prefer(a,b)
    if a.tier~=b.tier then return a.tier<b.tier end
    if a.range~=b.range then return a.range<b.range end
    if a.turn~=b.turn then return a.turn==true end
    if a.live~=b.live then return a.live end
    if a.gain~=b.gain then return a.gain>b.gain end
    return a.index<b.index
end
local function group(model)
    local groups={}
    table.sort(model.localList,prefer)
    local radius=model.measured and model.opt.radius or 0
    for _,v in ipairs(model.localList) do
        local best,d
        for _,g in ipairs(groups) do
            local r=distance(v,g)
            if r<=radius and (not d or r<d) then best=g;d=r end
        end
        if not best then
            best={dx=v.dx,dy=v.dy,tier=v.tier,primary=v,members={},turnins=0,quests=0,
                map=v.p.map,x=v.p.x,y=v.p.y,name=name(v),questKey=v.q.id,gain=0}
            groups[#groups+1]=best
        end
        best.members[#best.members+1]=v
        best.turnins=best.turnins+(v.turn and 1 or 0)
        best.quests=best.quests+1
        if v.gain>best.gain then best.gain=v.gain;best.future=v.future end
        v.stop=best
    end
    return groups
end
local function order(model,groups)
    local path=model.path
    local origin=model.origin and {dx=0,dy=0}
    local at=origin
    while #groups>0 and #path<model.opt.limit do
        local index,best,len
        for i,g in ipairs(groups) do
            local n=distance(at,g)
            if not best or g.tier<best.tier or g.tier==best.tier and n<len then index=i;best=g;len=n end
        end
        table.remove(groups,index);path[#path+1]=best;at=best
    end
    -- Bounded open-path 2-opt. Reversals cannot break a priority tier or a chosen first stop.
    for pass=1,3 do
        local improved=false
        for i=1,#path-1 do
            local a=path[i-1] or origin
            for j=i+1,#path do
                if path[i].tier~=path[j].tier then break end
                local b=path[j+1]
                local before=distance(a,path[i])+distance(path[j],b)
                if distance(a,path[j])+distance(path[i],b)+.0001<before then
                    local l,r=i,j
                    while l<r do path[l],path[r]=path[r],path[l];l=l+1;r=r-1 end
                    improved=true
                end
            end
        end
        if not improved then break end
    end
    for _,g in ipairs(groups) do
        for _,v in ipairs(g.members) do
            v.reason="Stop limit";v.switch=true;model.wait[#model.wait+1]=v
        end
    end
    local total=0
    at=origin
    for i,g in ipairs(path) do
        g.number=i
        g.label=g.name..(g.quests>1 and ("  +"..(g.quests-1)) or "")
        if at and model.measured then g.distance=distance(at,g);total=total+g.distance end
        at=g
        model.turnins=model.turnins+g.turnins;model.quests=model.quests+g.quests
    end
    if origin and model.measured and #path>0 then model.distance=total end
    table.sort(model.localList,function(a,b)
        if a.range~=b.range then return a.range<b.range end
        return prefer(a,b)
    end)
end

local function first(c,v)
    focus[c]={map=v.p.map,first=v.q.id}
    ns.Navigate(87,2)
end
local function visit(c,v)
    return function(mouse)
        if mouse=="RightButton" then Q.open(c,v.q.id);return end
        if G.read(IsShiftKeyDown) then first(c,v);return end
        if c~=J.player() then Q.open(c,v.q.id);return end
        if G.read(InCombatLockdown) then P.message="Set a destination after combat.";return end
        -- Refresh the selected step before changing an existing waypoint.
        local ctx=context(c,false)
        local step=resolve(ctx,Q.quest(ctx,v.q.id),options(c))
        if step and step.preview and v.preview then
            if ns.QuestMap then ns.QuestMap.showQuest(c,v.q.id) else Q.open(c,v.q.id) end
            return
        end
        if not step or step.q.id~=v.q.id or step.p.map~=v.p.map or step.stage~=v.stage
            or math.abs(step.p.x-v.p.x)>.05 or math.abs(step.p.y-v.p.y)>.05 then
            P.message="Quest changed. Review your refreshed route before following.";return
        end
        local p=step.p
        local title=(p.legacy and "Classic hint  •  " or "")..step.stage.."  •  "..name(step)
        local ok,err=N.set(c,{map=p.map,x=p.x,y=p.y,label=title},step.q.id)
        if not ok then P.message=err end
    end
end
local function build(c)
    local model={path={},wait={},localList={},quests=0,turnins=0}
    if not c then return model end
    model.opt=options(c)
    local p=c==J.player() and N.here()
    if valid(p) then model.origin=p end
    local pool=collect(c,model)
    mapPool(c,model,pool)
    order(model,group(model))
    for _,g in ipairs(model.path) do g.action=visit(c,g.primary) end
    return model
end
function C.points(c)
    local m=build(c)
    return m.path,m.origin
end
function C.summary(c)
    local m=build(c)
    return {stops=#m.path,quests=m.quests,turnins=m.turnins,deferred=#m.wait,
        best=m.path[1] and m.path[1].name,distance=m.distance,map=m.map,preview=not m.origin}
end
function C.open(c)
    if not c then return end
    focus[c]=nil
    local m=build(c)
    ns.Navigate(87,#m.path>0 and 2 or #m.wait>0 and 3 or 1)
end

local function row(label,note,kind,value,action,icon)
    return {name=label,note=note,kind=kind,value=value,action=action,icon=icon or 134269}
end
local function rewardLine(v)
    if v.gain>0 then return (v.future and "Later gear " or "Gear ")..formatGain(v.gain) end
end
local function describe(v)
    local details={name(v).."  •  #"..v.q.id.."  •  "..v.stage.."  •  "..v.why,
        v.source.."  •  "..coord(v.p)}
    if v.gain>0 then details[#details+1]=rewardLine(v).."  •  "..(v.gear or "Estimated upgrade") end
    for i,q in ipairs(v.goals) do
        if i>3 then details[#details+1]="Plus "..(#v.goals-3).." later quests";break end
        details[#details+1]="Earlier step for  •  "..q.name.."  #"..q.id
    end
    if v.preview then details[#details+1]="Preview only. Verify this quest with the giver."
    elseif not v.live then details[#details+1]="Check availability with the giver." end
    return table.concat(details,"\n")
end
local function instructions(c)
    return (c==J.player() and "Click for directions. Right-click for steps." or "Click to inspect this character’s quest.")..
        " Shift-click to start here."
end
local function nearby(c,m)
    local out={}
    for _,v in ipairs(m.localList) do
        local g=v.stop
        local stage=v.stage..(v.p.legacy and "  •  Classic" or "")
        local value=m.measured and v.range and yards(v.range) or v.why
        local tag=g.number and ("Stop "..g.number) or "Later"
        local note=stage.."  •  "..coord(v.p).."  •  "..(rewardLine(v) or v.why)
        local r=row(name(v),note,tag,value,visit(c,v),v.turn and 132272 or 134400)
        r.extra=describe(v).."\n"..instructions(c);r.questKey=v.q.id;r.loc=v.p
        r.keywords=v.q.id.." "..(v.q.zone or "").." "..v.source
        if v.turn or v.gain>0 then r.verdict="Upgrade" end
        out[#out+1]=r
    end
    return out
end
local function stops(c,m)
    local out={}
    for i,g in ipairs(m.path) do
        local v=g.primary
        local tag=g.turnins>0 and (g.turnins.." turn-in"..(g.turnins>1 and "s" or "")) or v.stage
        if g.quests>1 then tag=tag.."  •  "..g.quests.." quests" end
        if g.gain>0 then tag=tag.."  •  "..(g.future and "Later " or "Gear ")..formatGain(g.gain) end
        if v.p.legacy then tag=tag.."  •  Classic" end
        local r=row(g.label,tag.."  •  "..coord(g),"Stop "..i,
            g.distance and yards(g.distance) or i==1 and not m.origin and "Preview" or "Map order",
            g.action,g.turnins>0 and 132272 or 134269)
        local keys,info={},{}
        for j,t in ipairs(g.members) do
            keys[#keys+1]=t.q.id.." "..name(t).." "..(t.gear or "")
            if j<=5 then info[#info+1]=describe(t) end
        end
        if g.quests>5 then info[#info+1]="See Nearby for all "..g.quests.." quests." end
        info[#info+1]=instructions(c)
        r.extra=table.concat(info,"\n");r.keywords=table.concat(keys," ")
        r.questKey=g.questKey;r.loc=g;r.origin=m.origin
        if g.turnins>0 then r.verdict="Upgrade" end
        out[#out+1]=r
    end
    return out
end
local function deferred(c,m)
    local out={}
    for _,v in ipairs(m.wait) do
        local q=v.q
        local where=valid(v.p) and N.format(v.p) or q.zone or "No coordinates"
        local kind=v.switch and "Start here" or "Inspect"
        local function view(mouse)
            if mouse=="RightButton" then Q.open(c,q.id,2)
            elseif v.switch then first(c,v)
            else Q.open(c,(v.actual or q).id) end
        end
        local r=row(name(v),where.."  •  "..v.why,v.reason,kind,view,134332)
        r.questKey=q.id;r.keywords=tostring(q.id)
        local actual=v.actual
        r.extra=(actual and actual.id~=q.id and ("Earlier step  •  "..actual.name.."  #"..actual.id.."\n") or "")..
            (v.switch and "Click to rebuild the circuit around this stop." or "Click to inspect the blocking step.")..
            "\nRight-click to review the quest chain."
        out[#out+1]=r
    end
    return out
end
local function append(c,m)
    local queued,ids={},{}
    for _,key in ipairs(c.routeQuests or {}) do queued[key]=true end
    for _,g in ipairs(m.path) do
        for _,v in ipairs(g.members) do
            if not queued[v.q.id] then ids[#ids+1]=v.q.id;queued[v.q.id]=true end
        end
    end
    if #ids==0 then P.message="No new quests to append.";return end
    if #(c.routeQuests or {})+#ids>60 then P.message="My route would exceed 60 quests. Nothing added.";return end
    c.routeQuests=c.routeQuests or {}
    for _,key in ipairs(ids) do c.routeQuests[#c.routeQuests+1]=key end
    P.message="Appended "..#ids.." quests to My route."
end
local function settings(c,m)
    local list={}
    local opt=m.opt
    local function add(label,note,value,fn,icon)
        list[#list+1]=row(label,note,"Character",value,fn,icon)
    end
    local function cycle(key,choices)
        return function()
            local current=opt[key]
            if not choices then opt[key]=not current
            else
                for i,z in ipairs(choices) do
                    if z==current then opt[key]=choices[i%#choices+1];break end
                end
            end
            c.circuitOptions=opt
        end
    end
    add("Rebuild from here","Clear the chosen start and use current quest progress.","Reroute",function() C.open(c) end)
    add("First priority","Cycle between ready turn-ins, estimated gear gains and distance.",opt.order,cycle("order",orders))
    add("Stop limit","Keep the trip short. See Deferred for stops beyond this limit.",opt.limit,cycle("limit",limits))
    add("Combine nearby quests","Use identical coordinates when map scale is missing.",
        opt.radius>0 and yards(opt.radius) or "Same point",cycle("radius",radii))
    add("Suggest local pickups","Preview up to 12 local leads. Only confirmed steps can use the compass.",
        opt.leads and "On" or "Off",cycle("leads"),134400)
    add("Allow Classic hints","Older starter and turn-in locations can differ in Forever.",
        opt.legacy and "On" or "Off",cycle("legacy"),134400)
    add("Append to My route","Add missing quest steps in circuit order. Keep the existing queue.",
        m.quests.." steps",function() append(c,build(c)) end,132620)
    add("Review My route","Manage your personal queue in its original order.",#(c.routeQuests or {}).." saved",
        function() ns.Navigate(47,1) end,134400)
    return list
end
function C.rows(c,mode)
    if not c then return {},"Choose a character.","No character selected." end
    local m=build(c)
    if mode==4 then return settings(c,m),"Changes apply to this character. Following a stop is always manual." end
    if mode==3 then
        return deferred(c,m),"Click a mapped stop to plan there, or inspect missing requirements. Right-click for the chain.",
            "No deferred steps. New quest choices can add more stops."
    end
    local label=(not m.origin and "Preview  •  " or "")..(m.map and N.zone(m.map) or "No map")
    local empty="No stops here. Review Deferred, add quests to My route or enable local pickups in Options."
    if mode==2 then
        local span=m.distance and ("  •  "..yards(m.distance).." direct") or ""
        return stops(c,m),label..span.."  •  "..instructions(c),empty
    end
    return nearby(c,m),label.."  •  "..instructions(c),empty
end
