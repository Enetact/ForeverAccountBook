-- Per-character, visit-scoped journal. No roster, recipient, item link or chat text is saved.
local _,ns=...
local G,J,Q=ns.Gear,ns.Journey,ns.Guide
local E={}
ns.Encounters=E
local row=Q.row
local selected=setmetatable({},{__mode="k"})
local selectedItem=setmetatable({},{__mode="k"})
local cache
local function visible(v) return not issecretvalue or not issecretvalue(v) end
local function positive(v)
    if visible(v) and type(v)=="number" and v>0 and v<2147483648 and v==math.floor(v) then return v end
end
local function text(v)
    if visible(v) and type(v)=="string" and v~="" and #v<=255 and not v:find("[%c|]") then return v end
end
local function localRun(c)
    local s=J.sessions[c]
    return c==J.player() and s and s.run or nil
end
local function recipient(c,who,classFile)
    -- The collector builds c.name from both parts of the current character's
    -- Forever name. Never fall back to the first name or strip a foreign realm.
    if not text(who) or not text(c.name) or not visible(classFile) then return false end
    if text(classFile) and c.class and classFile:upper()~=c.class then return false end
    if who==c.name then return true end
    local realm=G.read(GetNormalizedRealmName)
    return (text(c.realm) and who==c.name.."-"..c.realm) or (text(realm) and who==c.name.."-"..realm)
end
local function receipt(c,t,enc,id,quantity,who,classFile,now)
    if not positive(id) or not recipient(c,who,classFile) then return end
    local n=positive(quantity)
    local list=t.receipts or {}
    -- No stable event GUID. Coalesce only exact repeats in a single server second.
    for i=#list,1,-1 do
        local x=list[i]
        if x.at~=now then break end
        if x.id==id and x.quantity==n and x.encounter==enc then return end
    end
    if #list>=60 or #t.loot>=60 then t.receiptsLimited=true;cache=nil;return end
    list[#list+1]={id=id,quantity=n,encounter=enc,at=now}
    t.receipts=list
    t.loot[#t.loot+1]=id
    cache=nil
end
local function bossEvent(t,event,id,name,difficulty,size,outcome,now)
    if not text(name) then return end
    local start=event=="ENCOUNTER_START"
    local kill=event=="BOSS_KILL"
    if not start and not kill then
        if event~="ENCOUNTER_END" or not visible(outcome) or (outcome~=1 and outcome~=0) then return end
        kill=outcome==1
    end
    local result=start and "Started" or kill and "Kill" or "Failed"
    local list=t.encounters or {}
    local prior
    for i=#list,1,-1 do
        local e=list[i]
        if e.name==name and (not id or not e.id or id==e.id) then prior=e;break end
    end
    local x
    if prior and prior.result=="Started" and (not start or prior.start==now) then
        x=prior
    elseif prior and prior.result==result and not start and (kill or prior.finish==now) then
        -- ENCOUNTER_END and BOSS_KILL can describe one success in either order.
        -- A fresh ENCOUNTER_START always creates a separate attempt.
        x=prior
    else
        if #list>=80 then t.encountersLimited=true;cache=nil;return end
        x={name=name}
        list[#list+1]=x;t.encounters=list
    end
    x.id=x.id or id
    x.difficulty=x.difficulty or positive(difficulty)
    x.size=x.size or positive(size)
    x.result=result
    if start then x.start=now else x.finish=x.finish or now end
    if kill and not t.bosses[name] then
        -- Preserve the original first-kill split for the 2.3 run report.
        t.bosses[name]=math.max(0,now-t.start);t.kills=t.kills+1
    end
    cache=nil
end
-- Journey owns the event registrations, visit boundaries and logout flush.
function E.record(c,t,event,enc,b,third,fourth,fifth,sixth)
    if not t or t~=localRun(c) then return end
    local id=positive(enc)
    local now=J.clock()
    if event=="ENCOUNTER_LOOT_RECEIVED" then
        receipt(c,t,id,b,fourth,fifth,sixth,now)
    else
        bossEvent(t,event,id,b,third,fourth,fifth,now)
    end
end

local atlas,byBoss,byItem={},{},{}
for _,d in ipairs(ns.LootData or {}) do
    for _,b in ipairs(d.bosses or {}) do
        local a={d=d,b=b}
        atlas[b]=a
        byBoss[b.name]=byBoss[b.name] or {}
        table.insert(byBoss[b.name],a)
        for _,v in ipairs(b.items or {}) do
            local sources=byItem[v.id] or {}
            sources[#sources+1]={d=d,b=b,item=v};byItem[v.id]=sources
        end
    end
end
local function bossKey(instance,name) return (instance or "").."\n"..name end
local function sourceFor(instance,name)
    if not instance then return end
    local selectedSource
    for _,v in ipairs(byBoss[name] or {}) do
        local instanceName=v.d.name
        if instance==instanceName then return v end
        local shared=instanceName:find(instance..":",1,true)==1 or
            (instance=="Blackrock Spire" and instanceName:find("Blackrock Spire",1,true)) or
            (instance=="The Stockades" and instanceName=="The Stockade") or
            (instance=="Deadmines" and instanceName=="The Deadmines") or
            (instance=="The Barrow Deeps" and instanceName=="Barrow Deeps") or
            (instance=="Sunken Temple" and instanceName=="The Temple of Atal'Hakkar")
        if shared then
            if selectedSource then return end
            selectedSource=v
        end
    end
    return selectedSource
end
local function keyFor(t,name)
    local a=sourceFor(t.name,name)
    return bossKey(a and a.d.name or t.name,name),a
end
local function stamp(at) return at and date("%d %b %H:%M",at) or "Time unknown" end
local function number(n,s) return n.." "..s..(n==1 and "" or "s") end
local function visit(c,t) return function() ns.Expeditions.review(c,t) end end
local function drops(a) return function() ns.Navigate(16,3,a.d,a.b) end end
local function when(e) return e.finish or e.start end
local function duration(e)
    if e.start and e.finish and e.finish>=e.start then return e.finish-e.start end
end
local function addBoss(data,t,e)
    local key,source=keyFor(t,e.name)
    local g=data.boss[key]
    if not g then
        g={name=e.name,key=key,instance=t.name,source=source,kills=0,failed=0,unknown=0,events={},loot={}}
        data.boss[key]=g;table.insert(data.groups,g)
    end
    local v={t=t,e=e,g=g,at=when(e)}
    table.insert(data.events,v);table.insert(g.events,v)
    if e.result=="Kill" then
        g.kills=g.kills+1;data.kills=data.kills+1
        local seconds=duration(e)
        if seconds then g.best=math.min(g.best or seconds,seconds) end
    elseif e.result=="Failed" then g.failed=g.failed+1;data.failed=data.failed+1
    else g.unknown=g.unknown+1 end
    return g
end
local function addItem(data,t,e,boss)
    local g=data.item[e.id]
    if not g then
        g={id=e.id,quantity=0,unknown=0,loot={}}
        data.item[e.id]=g;table.insert(data.items,g)
    end
    local v={t=t,e=e,at=e.at or t.start,boss=boss}
    table.insert(data.loot,v);table.insert(g.loot,v)
    if boss then table.insert(boss.loot,v) end
    if e.quantity then g.quantity=g.quantity+e.quantity else g.unknown=g.unknown+1 end
    if e.legacy then data.legacy=data.legacy+1 end
end
local function loadVisit(data,t)
    local ids,won={},{}
    if t.receiptsLimited or t.encountersLimited then data.limited=true end
    if t.encounters then
        for _,e in ipairs(t.encounters) do
            local g=addBoss(data,t,e)
            local id=e.id
            if id then
                if ids[id]==nil then ids[id]=g elseif ids[id]~=g then ids[id]=false end
                if e.result=="Kill" then won[id]=true end
            end
        end
    else
        -- Older records have first-kill offsets only. Never manufacture a pull time.
        for name,offset in pairs(t.bosses or {}) do
            if text(name) and type(offset)=="number" and offset>=0 then
                addBoss(data,t,{name=name,result="Kill",finish=t.start and t.start+offset,legacy=true})
            end
        end
    end
    if t.receipts then
        for _,e in ipairs(t.receipts) do
            -- An item ID, chronological adjacency or an atlas entry cannot prove
            -- its source. Join only a unique positive event ID inside this visit.
            local g=e.encounter and won[e.encounter] and ids[e.encounter] or nil
            addItem(data,t,e,g)
        end
    else
        for _,id in ipairs(t.loot or {}) do if positive(id) then addItem(data,t,{id=id,legacy=true}) end end
    end
end
local function newest(a,b)
    local x,y=a.at or 0,b.at or 0
    if x~=y then return x>y end
    return (a.e.name or tostring(a.e.id))<(b.e.name or tostring(b.e.id))
end
local function dataFor(c)
    local run=localRun(c)
    local first=c.visits and c.visits[1]
    if cache and cache.owner==c and cache.run==run and cache.visits==c.visits and cache.first==first and cache.n==#(c.visits or {}) then return cache end
    local a={owner=c,run=run,visits=c.visits,first=first,n=#(c.visits or {}),kills=0,failed=0,legacy=0,
        groups={},events={},loot={},items={},item={},boss={}}
    if run then loadVisit(a,run) end
    for i,t in ipairs(c.visits or {}) do
        if i>60 then break end
        if t~=run then loadVisit(a,t) end
    end
    table.sort(a.events,newest);table.sort(a.loot,newest)
    for _,g in ipairs(a.groups) do table.sort(g.events,newest);table.sort(g.loot,newest) end
    for _,g in ipairs(a.items) do table.sort(g.loot,newest) end
    table.sort(a.groups,function(x,y)
        if x.kills~=y.kills then return x.kills>y.kills end
        if #x.events~=#y.events then return #x.events>#y.events end
        return x.key<y.key
    end)
    table.sort(a.items,function(x,y)
        if #x.loot~=#y.loot then return #x.loot>#y.loot end
        return x.id<y.id
    end)
    cache=a
    return a
end


local function wants(c)
    local targets,list={},{}
    local function add(id,tag,name)
        if not positive(id) then return end
        local v=targets[id]
        if not v then v={id=id,kind=tag};targets[id]=v;list[#list+1]=v end
        v.name=v.name or name
    end
    for _,g in ipairs(c.goals or {}) do if g.kind=="item" then add(g.id,"Goal",g.name) end end
    for id,v in pairs(c.bookFav or {}) do add(id,"Favorite",type(v)=="table" and v.name or nil) end
    for _,v in pairs(G.plan(c).items or {}) do add(v.id,"Gear plan",v.name) end
    local rank={Goal=1,Favorite=2,["Gear plan"]=3}
    table.sort(list,function(a,b)
        if a.kind~=b.kind then return rank[a.kind]<rank[b.kind] end
        return a.id<b.id
    end)
    return list,targets
end
function E.summary(c)
    if not c then return end
    local a=dataFor(c)
    local targets=wants(c)
    local matches=0
    for _,v in ipairs(targets) do if byItem[v.id] then matches=matches+1 end end
    return {kills=a.kills,failed=a.failed,drops=#a.loot,items=#a.items,bosses=#a.groups,
        targets=#targets,atlasTargets=matches,legacy=a.legacy,limited=a.limited or false}
end
function E.item(c,id)
    if not c or not positive(id) then return end
    selectedItem[c]=id;ns.Navigate(75,4)
end
local function selectBoss(c,g)
    selected[c]={key=g.key,name=g.name,instance=g.instance,source=g.source}
    ns.Navigate(74,4)
end
function E.open(c,boss,dungeon)
    if not c then return end
    local name=type(boss)=="table" and boss.name or boss
    if not text(name) then return end
    local instance=type(dungeon)=="table" and dungeon.name or dungeon
    local source=atlas[boss] or sourceFor(instance,name)
    if not instance and not source and #(byBoss[name] or {})==1 then source=byBoss[name][1] end
    if source then instance=source.d.name end
    if not instance then
        for _,g in ipairs(dataFor(c).groups) do
            if g.name==name then
                if instance then instance=nil;break end
                instance=g.instance
            end
        end
    end
    selectBoss(c,{key=bossKey(instance,name),name=name,source=source,instance=instance})
end
local function itemRow(c,id,note,kind,value,action,fallback)
    local a=(byItem[id] or {})[1]
    local v=(ns.CatalogByID and ns.CatalogByID(id)) or (a and a.item) or {}
    local r=row(v.name or fallback or "Item #"..id,note,kind,value)
    r.id=id;r.link="item:"..id;r.icon=v.icon;r.quality=v.quality
    r.keywords=tostring(id)
    r.action=function(mouse)
        if mouse=="RightButton" then ns.Insights.track(c,r)
        elseif action then action() else E.item(c,id) end
    end
    r.extra=(action and "Click to open. " or "Click for item sources. ").."Right-click to "..(J.tracked(c,id) and "remove the goal." or "track as a goal.")
    return r
end
local function bossInfo(g)
    return number(g.kills,"kill").."  •  "..g.failed.." failed"..(g.unknown>0 and "  •  "..g.unknown.." unresolved" or "")
end
local function timeLabel(e)
    local seconds=duration(e)
    return seconds and J.duration(seconds) or e.legacy and "Legacy" or "Untimed"
end
local function eventRow(c,v,detail)
    local e,g=v.e,v.g
    local subject=e.result=="Started" and "Unresolved" or e.result
    local note=stamp(v.at).."  •  "..(v.t.name or "Instance unknown")
    if e.size then note=note.."  •  Group of "..e.size end
    local r=row(detail and subject or g.name,note,detail and "Visit" or subject,timeLabel(e),function(mouse)
        if detail or mouse=="RightButton" then ns.Expeditions.review(c,v.t) else selectBoss(c,g) end
    end,133741)
    r.extra=(detail and "Click to review this visit." or "Click for boss details. Right-click to review this visit.")..
        (e.id and "\nEncounter #"..e.id or "")..(e.difficulty and "  •  Difficulty #"..e.difficulty or "")..
        (e.legacy and "\nOriginal run split. No start time recorded." or e.result=="Started" and "\nNo conclusion observed." or "")
    return r
end
local function receiptRow(c,v,detail)
    local e=v.e
    local src=v.boss and v.boss.name or e.legacy and "Legacy visit" or "Boss unknown"
    local note=src.."  •  "..(v.t.name or "Instance unknown").."  •  "..stamp(v.at)
    local value=e.quantity and "×"..e.quantity or "Qty ?"
    local r=itemRow(c,e.id,note,detail and "Visit" or e.legacy and "Legacy" or "Received",value,detail and visit(c,v.t))
    r.extra=(e.legacy and "Old item ID only. Visit start shown. Recipient and source unverified." or
        (e.encounter and "Encounter #"..e.encounter or "Encounter ID unavailable")..
        (v.boss and " matched to a kill in this visit." or ". No matching unique kill recorded."))..
        "\n"..(detail and "Click for run review. " or "")..r.extra
    return r
end
local function itemCount(g)
    if not g then return "No record" end
    if g.unknown==0 then return "×"..g.quantity end
    return g.quantity>0 and "≥"..g.quantity or "Qty ?"
end
local function targetRow(c,a,v,source)
    local g=a.item[v.id]
    local label=source and source.b.name.."  •  "..source.d.name or number(#(byItem[v.id] or {}),"atlas source")
    local r=itemRow(c,v.id,label.."  •  "..(g and number(#g.loot,"record") or "No receipt"),v.kind,G.location(c,v.id),
        source and function() E.open(c,source.b) end,v.name)
    r.extra=(source and "Possible atlas source. Click for boss details. " or "Ownership uses the last inventory snapshot. ")..r.extra
    return r
end
local function details(c,a,rows,targets)
    local sel=selected[c] or (a.events[1] and a.events[1].g)
    if not sel then return end
    local g=a.boss[sel.key]
    local source=sel.source or (g and g.source)
    local note=(sel.instance or "Instance unknown").."  •  "..(g and bossInfo(g) or "No observed attempts")
    rows[1]=row(sel.name,note,"Best kill",g and g.best and J.duration(g.best) or "Untimed",source and drops(source),133741)
    rows[1].extra="Best duration requires both a start and a successful finish."..(source and " Click to open the loot atlas." or "")
    if source then
        rows[#rows+1]=row("Open loot atlas",source.d.name.."  •  Listed possibilities, independent of your history.","Atlas",
            number(#source.b.items,"item"),drops(source),133639)
        for _,v in ipairs(source.b.items) do
            local target=targets[v.id]
            if target then rows[#rows+1]=targetRow(c,a,target) end
        end
    end
    if g then
        for _,v in ipairs(g.loot) do rows[#rows+1]=receiptRow(c,v) end
        for _,v in ipairs(g.events) do rows[#rows+1]=eventRow(c,v,true) end
    end
end
local function sources(c,a,rows,targets)
    local id=selectedItem[c] or (a.loot[1] and a.loot[1].e.id)
    if not id then return end
    local g=a.item[id]
    local tracked=J.tracked(c,id)
    local target=targets[id]
    local r=itemRow(c,id,G.location(c,id).."  •  "..number(g and #g.loot or 0,"record"),target and target.kind or "History",itemCount(g),nil,target and target.name)
    r.action=function() ns.Insights.track(c,r) end
    r.extra=tracked and "Click to remove this goal. Undo is available in My goals." or "Click to track this item as a goal."
    rows[1]=r
    for _,v in ipairs(byItem[id] or {}) do
        rows[#rows+1]=row(v.b.name,v.d.name.."  •  Possible source only","Atlas","Open",drops(v),133639)
    end
    if g then for _,v in ipairs(g.loot) do rows[#rows+1]=receiptRow(c,v,true) end end
end


function ns.EncounterRows(c,t,m)
    local rows={}
    if not c then return rows,"","Select a character." end
    local a=dataFor(c)
    local targets,index=wants(c)
    local info,empty
    if t==74 then
        info=number(a.kills,"kill").."  •  "..a.failed.." failed  •  "..#a.groups.." bosses"
        empty="No boss reports yet. Enter a dungeon or raid with the addon enabled."
        if m==1 then
            for _,v in ipairs(a.events) do rows[#rows+1]=eventRow(c,v) end
            info=info.."  •  Click for details. Right-click for run review."
        elseif m==2 then
            for _,g in ipairs(a.groups) do
                local r=row(g.name,(g.instance or "Instance unknown").."  •  "..bossInfo(g),"Best kill",g.best and J.duration(g.best) or "Untimed",
                    function() selectBoss(c,g) end,133741)
                r.extra=number(#g.loot,"matching receipt").."  •  Latest report "..stamp(g.events[1].at).."\nBest kill includes timed attempts only."
                rows[#rows+1]=r
            end
        elseif m==3 then
            for _,v in ipairs(targets) do
                for _,source in ipairs(byItem[v.id] or {}) do rows[#rows+1]=targetRow(c,a,v,source) end
            end
            info="Atlas matches for goals, favorites and selected gear plan  •  Click for boss details."
            empty="No atlas matches. Track a dungeon drop or choose another gear plan."
        else
            details(c,a,rows,index)
            info="Observed attempts and personal loot matched by encounter ID  •  Click attempts for run review."
            empty="Select a boss in the atlas or Targets."
        end
    else
        info=number(#a.loot,"record").."  •  "..number(#a.items,"item").."  •  Right-click an item to toggle its goal."
        empty="No recorded loot yet. Only personally matched encounter reports are added."
        if m==1 then
            for _,v in ipairs(a.loot) do rows[#rows+1]=receiptRow(c,v) end
        elseif m==2 then
            for _,g in ipairs(a.items) do
                local r=itemRow(c,g.id,number(#g.loot,"record").."  •  Last "..stamp(g.loot[1].at),G.location(c,g.id),itemCount(g))
                if g.unknown>0 then r.extra=g.unknown.." with unknown quantity.\n"..r.extra end
                rows[#rows+1]=r
            end
        elseif m==3 then
            for _,v in ipairs(targets) do rows[#rows+1]=targetRow(c,a,v) end
            info="Goals, favorites and selected plan  •  Ownership uses saved gear, bags and bank."
            empty="Track an item or select a gear plan to see its history."
        else
            sources(c,a,rows,index)
            info="Click the first row to toggle a goal, an atlas entry for drops, or a receipt for run review."
            empty="Choose an item from Recent, By item or Goals."
        end
        if a.legacy>0 then info=info.."  •  "..a.legacy.." legacy, unverified" end
    end
    if a.limited then info="Visit limit reached  •  "..info end
    return rows,info,empty
end
