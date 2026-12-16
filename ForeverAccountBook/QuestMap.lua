-- The native World Map belongs to the player. Only explicit clicks and slash
-- commands open it. The preview is an AccountBook overlay, never a user pin.
local _,ns=...
local Q,J,N,M,P=ns.Guide,ns.Journey,ns.Nav,ns.MapPins,ns.Planner
local read=ns.Gear.read
local W={}
ns.QuestMap=W
local watch
local function integer(n,limit)
    return not (issecretvalue and issecretvalue(n)) and type(n)=="number" and
        n>=1 and n<=limit and n==math.floor(n)
end
local function message(s)
    P.message=s
    print("Forever AccountBook  •  "..s)
end
local function refuse(s)
    message(s)
    return false
end
local function available(c)
    if not c or c~=J.player() then return false,"Choose Current to use the World Map." end
    if not M.outdoors() then return false,"Use the World Map outdoors after combat." end
    return true
end
function W.modified(mouse)
    return mouse=="LeftButton" and read(IsControlKeyDown) and not read(IsShiftKeyDown) and not read(IsAltKeyDown)
end
local function point(p)
    local v=N.copy(p)
    if v and (v.x~=0 or v.y~=0) then return v end
end
-- Resolve at click time. A chain may have moved on since the row was drawn.
local function resolve(ctx,id,allowZone,batch)
    if not integer(id,2147483647) or not (ctx.live[id] or ns.QuestIndex[id] or ctx.steps[id]) then
        return nil,"Quest unavailable. Choose a quest in the log or guide."
    end
    local q=Q.quest(ctx,id)
    if not ctx.live[id] and not Q.allowed(ctx.c,q) then return nil,"Check quest eligibility in the guide." end
    local raw,step,actual=Q.destination(ctx,q,batch)
    if not actual then return nil,step end
    local a=ctx.live[actual.id]
    if not a and not Q.allowed(ctx.c,actual) then return nil,"Check the prerequisite in the guide." end
    local p=point(raw)
    local map=p and p.map or (allowZone and a and N.questZone(actual.id))
    if not map then return nil,step.."  •  No verified location. Check Steps and the quest log." end
    local name=a and a.title or actual.name or ("Quest #"..actual.id)
    if p then
        p.label=(raw.legacy and "Classic hint  •  " or "")..step.."  •  "..name
        p=N.copy(p)
    end
    return {map=map,p=p,actual=actual.id,logged=a~=nil,ready=a and a.done==true or false,step=step,name=name}
end
local function open(c,map,d,id)
    local ok,why=available(c)
    if not ok then return refuse(why) end
    if not integer(map,100000) then return refuse("No verified zone. Try the Activity map.") end
    local api=C_Map or {}
    if api.GetMapInfo then
        local info=read(api.GetMapInfo,map)
        if type(info)~="table" or (issecretvalue and issecretvalue(info.mapID)) or
            (info.mapID~=nil and info.mapID~=map) then return refuse("Map unavailable. Try the Activity map.") end
    end
    local fn=OpenWorldMap or api.OpenWorldMap
    if type(fn)~="function" then return refuse("This client cannot open the World Map here. Try the Activity map.") end
    local called,result=pcall(fn,map)
    local f=WorldMapFrame
    if not called or (issecretvalue and issecretvalue(result)) or result==false or not f or
        not read(f.IsVisible or f.IsShown,f) or read(f.GetMapID,f)~=map then
        return refuse("Could not confirm the requested zone. Check the World Map or use the Activity map.")
    end
    watch=nil
    if d and d.guidance then
        local marked,reason=M.previewLevel(c,d.guidance,map,d.page,d.live)
        if marked then
            watch={guidance=true}
            message(N.zone(map).."  •  "..(d.live and "Guidance" or "Preview").."  •  Page "..d.page.."/"..d.pages..
                "  •  Route numbers. + shows extra stops."..(d.pages>1 and "  /fabook questmap next" or ""))
        else
            M.previewQuest(c,nil)
            message(reason or "Route markers unavailable.")
        end
    elseif d and d.lens then
        local marked,reason=M.previewLens(c,d.points)
        if marked then
            watch={lens=d.lens,route=M.lensPreview(c)}
            local count=#d.points
            message(N.zone(map).."  •  "..count..(count==1 and " quest pin" or " quest pins").." numbered as in Quest lens.")
        else
            M.previewQuest(c,nil)
            message(reason or "Quest markers unavailable.")
        end
    elseif d and d.points then
        local marked,reason=M.previewRoute(c,d.points)
        message(marked and (N.zone(map).."  •  "..#d.points.." stops. Start at gold 1.") or
            (reason or "Route markers unavailable.").."  •  See Route map for stops.")
    elseif d and d.p then
        local marked,reason=M.previewQuest(c,d.p)
        if marked and id then
            watch={id=id,actual=d.actual,logged=d.logged,point=M.previewing(c)}
        end
        message((marked and "!  " or (reason or "No marker.").."  •  ")..d.p.label.."  •  "..N.format(d.p))
    else
        M.previewQuest(c,nil)
        if d then message(d.name.."  •  Zone only. No verified coordinates.") end
    end
    local win=ForeverAccountBookWindow
    if win and read(win.IsShown,win) then read(win.Hide,win) end
    return true
end
function W.show(c,map)
    return open(c,map)
end
-- An explicit preview may use the candidate plan before starting. Never
-- acquire the compass, change a Blizzard pin, or automatically open a map.
function W.showLevel(c,map,page)
    if ns.checking then return false end
    local ok,why=available(c)
    if not ok then return refuse(why) end
    local r=ns.LevelRoute
    local active=r and r.current and r.current(c)
    local plan=active or (r and r.preview and r.preview(c))
    if not plan or not plan.steps or not plan.steps[1] then return refuse("No confirmed stops. Check the log.") end
    if map==nil then
        for _,s in ipairs(plan.steps) do
            local p=point(s.p)
            if p then map=p.map;break end
        end
    end
    if not integer(map,100000) then return refuse("No mapped steps. Open the quest log.") end
    local _,pages=M.levelPage(plan,map,1)
    if pages==0 then return refuse("No mapped steps in this zone.") end
    if page=="next" then
        page=(watch and watch.guidance and watch.map==map and watch.page or 0)%pages+1
    end
    if page==nil then page=1 end
    if not integer(page,pages) then return refuse("Choose a mapped page.") end
    local shown=open(c,map,{guidance=plan,page=page,pages=pages,live=active~=nil})
    if shown and watch and watch.guidance then watch.map=map;watch.page=page end
    return shown
end
function W.showRoute(c,map,points)
    if not integer(map,100000) or (issecretvalue and issecretvalue(points)) or
        type(points)~="table" or #points<3 or #points>6 then
        return refuse("Choose a gathering route with three to six stops.")
    end
    local stops={}
    for i=1,#points do
        local raw=points[i]
        local p=not (issecretvalue and issecretvalue(raw)) and point(raw)
        if not p or p.map~=map or (raw.number~=nil and (not integer(raw.number,6) or raw.number~=i)) then
            return refuse("Check the route coordinates and order at stop "..i..".")
        end
        stops[i]=p
    end
    return open(c,map,{points=stops})
end
function W.showPoint(c,raw,label)
    local p=point(raw)
    if not p then return refuse("This stop has no verified coordinates.") end
    if label then p.label=label;p=N.copy(p) end
    return open(c,p.map,{p=p})
end
function W.showQuest(c,id)
    local ok,why=available(c)
    if not ok then return refuse(why) end
    local d,reason=resolve(Q.context(c),id,true)
    if not d then return refuse(reason) end
    return open(c,d.map,d,id)
end
-- An entire filtered page is one preview. Never reuse an old number for a
-- different quest after a hand-in, a prerequisite change or a waypoint move.
local function matches(ctx,record,batch)
    if type(record.loc)~="table" then return end
    local d=resolve(ctx,record.questKey,false,batch)
    local p=d and d.p
    local a=record.loc
    if p and a and d.actual==record.actual and d.step==record.step and p.map==a.map and
        p.x==a.x and p.y==a.y and d.logged==record.logged and d.ready==record.ready then
        p.style=record.style
        return p
    end
end
function W.showLens(c,map,records)
    if ns.checking then return false end
    local ok,why=available(c)
    if not ok then return refuse(why) end
    if not integer(map,100000) or type(records)~="table" or #records<1 or #records>6 then
        return refuse("Choose a populated zone in Quest lens.")
    end
    local ctx,points,lens,batch=Q.context(c),{},{},{}
    for i,r in ipairs(records) do
        local p=type(r)=="table" and matches(ctx,r,batch)
        if not p or p.map~=map then return refuse("Quest details changed. Refresh Quest lens and try again.") end
        points[i]=p
        lens[i]={questKey=r.questKey,actual=r.actual,step=r.step,logged=r.logged,ready=r.ready,loc=p}
    end
    return open(c,map,{points=points,lens=lens})
end
-- The player may close, pan away, abandon or finish while the map is up.
-- Never move them to another map or reactivate a dismissed marker.
function W.refresh(c)
    if not watch or c~=J.player() then return end
    if watch.guidance then
        if not M.levelPreview(c) then watch=nil end
        return
    end
    if watch.lens then
        if not watch.route or M.lensPreview(c)~=watch.route then watch=nil;return end
        local ctx,batch=Q.context(c),{}
        for _,entry in ipairs(watch.lens) do
            if not matches(ctx,entry,batch) then
                watch=nil;M.previewQuest(c,nil);return
            end
        end
        return
    end
    local old=M.previewing(c)
    if not old or old~=watch.point then watch=nil;return end
    local d=resolve(Q.context(c),watch.id,false)
    if not d or not d.p or d.map~=old.map or d.actual~=watch.actual or (watch.logged and not d.logged) then
        watch=nil;M.previewQuest(c,nil);return
    end
    watch.logged=d.logged
    if old.x~=d.p.x or old.y~=d.p.y or old.label~=d.p.label then
        if M.previewQuest(c,d.p) then watch.point=M.previewing(c) else watch=nil end
    end
end
function W.row(c,id)
    local ok,why=available(c)
    local d
    if ok then d,why=resolve(Q.context(c),id,true) end
    local p=d and d.p
    local note=p and (p.label.."  •  "..N.format(p)) or d and (N.zone(d.map).."  •  Zone only") or why
    local r=Q.row("Show next step on World Map",note,"World Map",p and "Preview" or d and "Zone" or "Unavailable",
        function() W.showQuest(c,id) end,134269)
    r.extra=note
    if d then
        r.extra=note..(p and "\nThe gold ! marks your next step. Your compass and Blizzard waypoint stay unchanged." or "")..
            "\nClose the map and type /fabook to return."
    end
    return r
end
local function here(c)
    local ok,why=available(c)
    if not ok then return refuse(why) end
    local map=read(C_Map and C_Map.GetBestMapForUnit,"player")
    return W.show(c,map)
end
local function picks(c)
    local ctx=Q.context(c)
    local best,rank,n,batch,notes=nil,0,0,{},{}
    local here=point(N.here())
    local map=here and here.map or read(C_Map and C_Map.GetBestMapForUnit,"player")
    local nearest=math.huge
    for _,a in ipairs(c.active or {}) do
        local d=resolve(ctx,a.id,true,batch)
        if d and d.p then
            n=n+1
            local score=(a.id==c.guideWatch and 8 or 0)+(d.map==map and 4 or 0)+(a.done and 2 or 1)
            local dist
            if here and d.map==map then
                local _,yards=N.bearing(here,d.p)
                dist=yards
            end
            if score>rank or (score==rank and dist and dist<nearest) then
                best,rank,nearest=a.id,score,dist or math.huge
            end
            local step=d.p.label:match("^Classic hint") and "Classic hint" or d.step
            notes[a.id]=step.."  •  "..N.format(d.p)..(dist and string.format("  ~%.0f yd",dist) or "")
        elseif d then
            notes[a.id]=N.zone(d.map).."  •  Zone only"
        end
    end
    return best,n,notes,nearest
end
function W.command(c,cmd,arg)
    if cmd=="worldmap" then return here(c) end
    if cmd=="questpins" then
        if arg=="" then ns.Navigate(91,1);return end
        if arg~="on" and arg~="off" then return refuse("Use /fabook questpins on or off.") end
        local ok,why=(arg=="on" and M.enableQuests or M.disableQuests)(c)
        if not ok then return refuse(why) end
        message(arg=="on" and "World Map quest pins enabled." or "Quest log pins hidden.")
        ns.Changed()
        return true
    end
    local ok,why=available(c)
    if not ok then return refuse(why) end
    if arg=="" then
        if ns.LevelRoute and ns.LevelRoute.current and ns.LevelRoute.current(c) then return W.showLevel(c) end
        local id=c.guideWatch or Q.selected[c] or picks(c)
        if id then return W.showQuest(c,id) end
        return refuse("Select a quest or use /fabook questmap <quest ID>.")
    end
    if arg=="next" then return W.showLevel(c,watch and watch.guidance and watch.map or nil,"next") end
    if not arg:match("^%d+$") then return refuse("Use /fabook questmap <quest ID>.") end
    return W.showQuest(c,tonumber(arg))
end
function W.toolbar(c,tile)
    local ok=available(c)
    local best,n,notes,nearest
    if ok then best,n,notes,nearest=picks(c) end
    local o=type(c.mapLayers)=="table" and c.mapLayers or {}
    local enabled=o.world==true and (o.quests=="Both" or o.quests=="World")
    tile(1,"WORLD MAP",ok and "My zone" or "Unavailable","Current player outdoors",134269,function() here(c) end)
    tile(2,"QUEST PINS",enabled and "World on" or "World off","Manage map layers",132620,function() ns.Navigate(91,1) end,"f0c989")
    tile(3,"MAPPED STEPS",n and (n.." / "..#(c.active or {})) or "Current only","Browse Activity map",134400,function() ns.ActivityMap.filter(c,"quest") end,"91cafe")
    local nextTitle=nearest and nearest<math.huge and string.format("Preview  ~%.0f yd",nearest) or "Preview"
    tile(4,"NEXT STEP",best and nextTitle or "Quest guide",best and Q.context(c).live[best].title or "Find a quest",132272,function()
        if best then W.showQuest(c,best) else ns.Navigate(38,1) end
    end,"d8b2ff")
    return notes
end
