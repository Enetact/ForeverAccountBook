-- Player-authored, single-zone paths. Only a manual request can set a direction.
local _,ns=...
local N,J,P=ns.Nav,ns.Journey,ns.Planner
local T={};ns.Trails=T
local maxTrails,maxStops=8,36
local history=setmetatable({},{__mode="k"})
local filters=setmetatable({},{__mode="k"})
local function visible(x) return not (issecretvalue and issecretvalue(x)) end
local function list(t) return visible(t) and type(t)=="table" and t or {} end
local function text(s)
    if not visible(s) or type(s)~="string" then return "" end
    return s:gsub("[|%c]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$")
end
local function point(t)
    if not visible(t) then return end
    local p=N.copy(t)
    if p and (p.x~=0 or p.y~=0) then return p end
end
local function available()
    if InCombatLockdown then
        local ok,v=pcall(InCombatLockdown)
        if not ok or not visible(v) or v then return false end
    end
    if not IsInInstance then return false end
    local ok,v,k=pcall(IsInInstance)
    return ok and visible(v) and visible(k) and (v==false or v==nil and k=="none") and (not k or k=="none")
end
local function here(c)
    if c==J.player() and available() then return point(N.here()) end
end
local function result(ok,s)
    P.message=s
    return ok,s
end
local function validIndex(i,n)
    return visible(i) and type(i)=="number" and i>=1 and i<=n and i==math.floor(i)
end
local function clean(raw)
    local b={list={},selected=0}
    local names={}
    for i=1,maxTrails do
        local t=list(list(raw.list)[i])
        local name=text(t.name)
        if name~="" and #name<=48 and not names[name:lower()] then
            local a={name=name,loop=t.loop==true,points={}}
            local points=list(t.points)
            for j=1,maxStops do
                local p=point(points[j])
                if p and (#a.points==0 or a.points[1].map==p.map) then
                    a.points[#a.points+1]=p
                    if j==t.index then a.index=#a.points end
                end
            end
            a.index=a.index or (#a.points>0 and 1 or 0)
            b.list[#b.list+1]=a
            if i==raw.selected or b.selected==0 then b.selected=#b.list end
            names[name:lower()]=true
        end
    end
    return b
end
-- Saved state is replaced on each edit. Retain one previous snapshot in memory only.
local empty={list={},selected=0}
local cache=setmetatable({},{__mode="k"})
local function book(c)
    local raw=c and c.trailBook
    if type(raw)~="table" then return empty end
    if not cache[raw] then cache[raw]=clean(raw) end
    return cache[raw]
end
local function current(b) return b.list[b.selected] end
local function change(c)
    local b=clean(book(c))
    return b,current(b)
end
local function save(c,b,message,edit)
    if not c then return result(false,"Choose a character first.") end
    if b.selected~=book(c).selected then filters[c]=nil end
    if edit then history[c]=book(c) end
    c.trailBook=b
    if ns.MapPins then ns.MapPins.refresh() end
    return result(true,message)
end
function T.undo(c)
    local previous=history[c]
    if not previous then return result(false,"No recent trail edit to undo.") end
    history[c]=nil
    return save(c,previous,"Last trail edit undone. Compass unchanged.")
end
local function active(c,t)
    local p=t and t.points[t.index]
    local q=c and c.fabPoint
    return p and c==J.player() and type(q)=="table" and q.trailName==t.name and not c.guideWatch
        and p.map==q.map and p.x==q.x and p.y==q.y and p.label==q.label or false
end
local function distance(t)
    if not t or #t.points<2 then return end
    local a=t.points
    local s=0
    for i=2,#a+(t.loop and 1 or 0) do
        local dx,dy,known=N.vector(a[i-1],a[i] or a[1])
        if not known then return end
        s=s+math.sqrt(dx*dx+dy*dy)
    end
    if s>=0 and s<math.huge then return s end
end
function T.summary(c)
    local b=book(c)
    local t=current(b)
    return {name=t and t.name or "New trail",index=t and t.index or 0,count=t and #t.points or 0,
        total=#b.list,loop=t and t.loop or false,active=active(c,t),length=distance(t)}
end
function T.points(c)
    local t=current(book(c))
    local points={}
    if t then for i,p in ipairs(t.points) do points[i]=point(p) end end
    return points
end
local function choose(c,i)
    local b=change(c)
    if not b.list[i] then return result(false,"Select an existing trail.") end
    b.selected=i
    return save(c,b,"Selected  •  "..b.list[i].name.."  •  Click a stop to follow.")
end
local function create(c,name,rename)
    local b=change(c)
    if rename and not b.list[rename] then return result(false,"Choose a trail to rename.") end
    if name=="" or #name>48 or name:match("^#%d+") then
        return result(false,"Enter a name up to 48 bytes. # followed by a number is reserved for edits.")
    end
    for i,a in ipairs(b.list) do
        if a.name:lower()==name:lower() and rename~=i then
            if rename then return result(false,"A trail already has this name.") end
            return choose(c,i)
        end
    end
    if rename then
        b.list[rename].name=name
    else
        if #b.list>=maxTrails then return result(false,"Eight trails saved. Right-click one in My trails to manage it.") end
        b.selected=#b.list+1
        b.list[b.selected]={name=name,index=0,loop=false,points={}}
    end
    return save(c,b,(rename and "Renamed  •  " or "Created  •  ")..name,true)
end
local function write(c,p,replace)
    local v=point(p)
    if not v then return result(false,"Use a valid location. The map origin is unavailable.") end
    local b,t=change(c)
    if replace and (not t or not t.points[replace]) then return result(false,"Choose a stop to edit.") end
    if not t then
        t={name="Trail 1",loop=false,index=0,points={}}
        b.selected=1;b.list[1]=t
    end
    local first=t.points[1]
    if first and first.map~=v.map then
        return result(false,"This trail stays in "..N.zone(first.map)..". Create another in My trails.")
    end
    if #t.points>=maxStops and not replace then return result(false,"36 stops saved. Edit this list or start another trail.") end
    local i=replace or #t.points+1
    t.points[i]=v
    if t.index==0 then t.index=1 end
    return save(c,b,t.name.."  •  "..(replace and "Updated " or "Added ")..i.."  •  "..v.label,true)
end
function T.add(c,p) return write(c,p) end
-- Import all stops as a new editable loop, or leave the entire trail book intact.
function T.importLoop(c,name,stops)
    name=text(name)
    if not c or name=="" or #name>48 or type(stops)~="table" or #stops<2 or #stops>maxStops then
        return result(false,"Invalid route. Check the stop list.")
    end
    local b=change(c)
    for _,t in ipairs(b.list) do
        if t.name:lower()==name:lower() then return result(false,"Trail exists. Rename it before making another copy.") end
    end
    if #b.list>=maxTrails then return result(false,"Trail book full. Review your eight saved trails.") end
    local t={name=name,index=1,loop=true,points={}}
    for i,raw in ipairs(stops) do
        local p=point(raw)
        if not p or (i>1 and t.points[1].map~=p.map) then return result(false,"Check the zone and coordinates.") end
        t.points[i]=p
    end
    b.list[#b.list+1]=t;b.selected=#b.list
    return save(c,b,"Saved loop. Choose a stop or undo in Trail tools.",true)
end
function T.toggle(c)
    local b,t=change(c)
    if not t then return result(false,"Add a stop or create a trail first.") end
    t.loop=not t.loop
    return save(c,b,t.loop and "Loop on. Next wraps to the first stop." or "Loop off. Next ends at the last stop.",true)
end
function T.follow(c,i)
    local b,t=change(c)
    if not t or t.index==0 then return result(false,"Add a stop first.") end
    i=i or t.index
    if not validIndex(i,#t.points) then return result(false,"Choose a stop on this trail.") end
    if c~=J.player() or not available() then return result(false,"Choose Current and follow in the open world outside combat.") end
    local ok,why=N.set(c,t.points[i])
    if not ok then return result(false,why) end
    c.fabPoint.trailName=t.name
    t.index=i
    return save(c,b,t.name.."  •  "..i.." / "..#t.points.."  •  "..t.points[i].label)
end
function T.step(c,step)
    local t=current(book(c))
    if not t or t.index==0 then return result(false,"Add a stop first.") end
    if (c.fabPoint or c.guideWatch) and not active(c,t) then
        return result(false,"Compass in use. Click a trail stop to switch destinations.")
    end
    if step~=1 and step~=-1 then return result(false,"Choose Next or Previous.") end
    local n=#t.points
    local i=t.index+step
    if t.loop then i=(i-1)%n+1 end
    if i<1 or i>n then return result(false,i<1 and "First stop. Turn on Loop to wrap." or "Last stop. Turn on Loop to wrap.") end
    return T.follow(c,i)
end

-- The editable prefix travels with the input itself. Escape or blank input
-- leaves the next submission in normal append/create mode.
local drafts=setmetatable({},{__mode="k"})
local function edit(c,mode,i,s)
    drafts[c]={book=book(c),mode=mode,index=i}
    ns.Navigate(106,mode)
    ns.FillInput("#"..i.." "..s)
    P.message="Keep #"..i.." to update. Press Escape to cancel."
end
function T.input(c,mode,line)
    local s=text(line)
    local number,rest=s:match("^#(%d+)%s+(.*)$")
    local i=tonumber(number)
    local draft=drafts[c]
    if i then
        if not draft or draft.book~=book(c) or draft.mode~=mode or draft.index~=i then
            return result(false,"This edit expired. Open the menu again.")
        end
        s=rest
    end
    if mode==4 then return create(c,s,i) end
    if mode~=2 then return false end
    local where=here(c)
    local head,label=s:match("^(%S+)%s*(.-)$")
    if head and head:lower()=="here" then
        if not where then return result(false,"Choose Current in the open world, outside combat, with a known position.") end
        if label~="" then where.label=label end
        return write(c,where,i)
    end
    local v,err=N.parse(s,where)
    if not v then
        if not err or err:find("/fabook way",1,true) then err="Try 48.2 63.5 Fishing spot, or add a map ID before X Y." end
        return result(false,err)
    end
    return write(c,v,i)
end
function T.command(c,cmd,arg)
    local s=text(arg)
    if cmd=="trail" or cmd=="trails" then
        local ok,msg=true
        if s~="" then ok,msg=create(c,s) end
        local t=current(book(c))
        ns.Navigate(106,not ok and 4 or t and #t.points>0 and 1 or 2)
        if msg then P.message=msg;ns.Changed() end
        return ok,msg
    end
    local ok,msg
    if cmd=="trailadd" then
        if s:sub(1,1)=="#" then ok,msg=result(false,"Edit stops from the Trails menu.")
        else ok,msg=T.input(c,2,s) end
    elseif cmd=="nextstop" or cmd=="prevstop" then
        ok,msg=T.step(c,cmd=="nextstop" and 1 or -1)
    else return false end
    ns.Changed()
    if msg then print("AccountBook  •  "..msg) end
    return ok,msg
end
local function row(name,note,kind,value,fn,icon)
    return {name=name,note=note,kind=kind,value=value,action=fn,icon=icon or 134269}
end
local function option(name,fn,art) return {name=name,fn=fn,art=art} end
local function guarded(c,b,fn)
    return function(mouse)
        if book(c)~=b then return result(false,"Trail changed. Choose again.") end
        return fn(mouse)
    end
end
local function move(c,i,to)
    local b,t=change(c)
    local focused=t.points[t.index]
    local p=table.remove(t.points,i)
    if to then table.insert(t.points,to,p) end
    t.index=math.min(t.index,#t.points)
    for j,v in ipairs(t.points) do if v==focused then t.index=j;break end end
    return save(c,b,(to and ("Moved to "..to) or "Removed").."  •  "..p.label,true)
end
local function trailMenu(c,b,i)
    local t=b.list[i]
    local function safe(fn) return guarded(c,b,fn) end
    local function remove()
        local nextBook=change(c)
        table.remove(nextBook.list,i)
        if nextBook.selected>i then nextBook.selected=nextBook.selected-1 end
        nextBook.selected=math.min(nextBook.selected,#nextBook.list)
        return save(c,nextBook,"Deleted  •  "..t.name.."  •  Tools to undo.",true)
    end
    local function confirm()
        ns.Explore.menu("Delete "..t.name.." and its "..#t.points.." stops?",{
            option("Cancel",function() end),option("Delete trail",safe(remove),132212)})
    end
    ns.Explore.menu(t.name,{
        option("Open trail",safe(function() choose(c,i);ns.Navigate(106,#t.points>0 and 1 or 2) end),134269),
        option("Rename",safe(function() edit(c,4,i,t.name) end)),
        option("Add stops",safe(function() choose(c,i);ns.Navigate(106,2) end),134332),
        option("Delete trail…",safe(confirm),132212)})
end
local function stopMenu(c,b,i)
    local t=current(b)
    local p=t.points[i]
    local function safe(fn) return guarded(c,b,fn) end
    local function modify()
        edit(c,2,i,string.format("%d %.6f %.6f %s",p.map,p.x,p.y,p.label))
    end
    local choices={
        option("Follow stop",safe(function() T.follow(c,i) end),134269),
        option("Edit label or coordinates",safe(modify),134332)}
    local function offer(where,name)
        if where>=1 and where<=#t.points and where~=i then
            choices[#choices+1]=option(name,safe(function() move(c,i,where) end))
        end
    end
    offer(i-1,"Move up")
    offer(i+1,"Move down")
    if i>2 then offer(1,"Move to start") end
    if i<#t.points-1 then offer(#t.points,"Move to end") end
    choices[#choices+1]=option("Save to Places",safe(function()
        local ok,why=N.save(c,p)
        if not ok then P.message=why end
    end),134344)
    choices[#choices+1]=option("Remove stop",safe(function() move(c,i) end),132212)
    ns.Explore.menu("Stop "..i.."  •  "..p.label,choices)
end
local function addRows(c,b,t,origin)
    local out={}
    local map=t and t.points[1] and t.points[1].map
    local filter=filters[c] or "All"
    local function matches(kind) return filter=="All" or filter==kind end
    local function offer(p,kind,art,note)
        if not matches(kind) then return end
        local v=point(p)
        if not v or map and v.map~=map then return end
        local r=row(v.label,N.format(v).."  •  "..note,kind,"Add",guarded(c,b,function() T.add(c,v) end),art)
        r.extra="Copy a fixed location. Future changes to the source will leave this stop in place."
        out[#out+1]=r
    end
    if origin and (not map or map==origin.map) then
        out[1]=row("Add my position",N.format(origin).."  •  Captures your position on click.","Here","Add",
            guarded(c,b,function() T.input(c,2,"here") end))
    else
        out[1]=row("Enter coordinates above",map and ("Map "..map.." X Y and label  •  "..N.zone(map)) or
            "Include a map ID when away. Choose Current in the open world to mark here.","Custom","Type X Y",
            function() ns.FillInput(map and (map.." ") or "") end)
    end
    local function sources()
        local choices={}
        for _,kind in ipairs({"All","Compass","Place","Quest","Gather","Farm"}) do
            local choice=option(kind,function() filters[c]=kind;ns.Navigate(106,2) end)
            choice.on=kind==filter
            choices[#choices+1]=choice
        end
        ns.Explore.menu("Choose stop sources",choices)
    end
    out[2]=row("Stop sources","Show your compass, places, quest circuit, gathering notes or farm locations.",
        filter,"Choose",sources,134400)
    offer(c.fabPoint,"Compass",134269,"Current destination")
    for _,p in ipairs(list(c.places)) do offer(p,"Place",134344,"Saved place") end
    if matches("Quest") and ns.Circuits and available() then
        for _,p in ipairs(ns.Circuits.points(c)) do
            offer(p,"Quest",134400,"Quest circuit  •  Check the current step")
        end
    end
    for _,p in ipairs(list(c.fieldSpots)) do offer(p,"Gather",134206,"Gathering journal") end
    for _,r in ipairs(ns.Farming and ns.Farming.routes or {}) do
        if (not r.side or r.side==c.faction) and (not map or map==r.map) then
            for _,p in ipairs(r.points or {}) do
                offer({map=r.map,x=p[1],y=p[2],label=p[3] or r.title},"Farm",134566,r.title.."  •  Approximate")
            end
        end
    end
    if #out==2 then out[2].note="No matching locations. Try another source or enter coordinates above." end
    return out,"Type [map ID] X Y label, here label, or click a location. The first stop sets the map."
end
function T.rows(c,m)
    if not c then return {},"","Choose a character to plan a trail." end
    local b=book(c)
    local t=current(b)
    local out={}
    if m==4 then
        for i,a in ipairs(b.list) do
            local p=a.points[1]
            local state=a.loop and "Loop" or "One way"
            local status=p and (N.zone(p.map).."  •  Stop "..a.index.." of "..#a.points.."  •  "..state) or "Ready for its first stop"
            out[i]=row(a.name,status,"Trail "..i,b.selected==i and "Selected" or "Open",guarded(c,b,function(mouse)
                if mouse=="RightButton" then trailMenu(c,b,i)
                else choose(c,i);ns.Navigate(106,p and 1 or 2) end
            end))
        end
        return out,"Type a name to create or open a trail. Right-click to rename or delete.",
            "Type a trail name above or add your first stop in Add stops."
    end
    local origin=here(c)
    if m==2 then return addRows(c,b,t,origin) end
    for i,p in ipairs(t and t.points or {}) do
        local currentStop=i==t.index
        local tag=currentStop and (active(c,t) and "Following" or "Selected") or nil
        local desc=string.format("%.1f, %.1f",p.x,p.y)
        if m==3 then desc=N.format(p) end
        local r=row(p.label,desc..(tag and ("  •  "..tag) or ""),"Stop "..i,m==3 and "Edit" or "Follow",
            guarded(c,b,function(mouse)
                if m==3 or mouse=="RightButton" then stopMenu(c,b,i) else T.follow(c,i) end
            end))
        r.loc=point(p);r.loc.number=i;r.origin=origin
        r.extra=t.name.."  •  Stop "..i.." of "..#t.points.."  •  "..(t.loop and "Loop" or "One way").."\n"..N.format(p)
        out[i]=r
    end
    return out,m==3 and "Click a stop to move, edit or remove it. Tools can undo the last edit."
        or "Click a stop to follow. Right-click to edit. Use Next to advance manually.",
        "Add stops from your position, compass, quests and saved places, or choose a trail in My trails."
end
