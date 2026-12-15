-- Read-only game maps and Classic reference floors. A reference key is never a UI map ID.
local _,ns=...
local read,N,J,Q=ns.Gear.read,ns.Nav,ns.Journey,ns.Guide
local D={};ns.DungeonMap=D
local instances,floors=ns.MapData.instances,ns.MapData.floors
local states=setmetatable({},{__mode="k"})
local names,unique={},{}
for _,d in ipairs(ns.LootData) do
    local r=instances[d.name]
    if r then
        names[d.name]=d
        if unique[r.id]==nil then unique[r.id]=d else unique[r.id]=false end
    end
end

local function safe(v) return not (issecretvalue and issecretvalue(v)) end
local function range(n,max)
    return safe(n) and type(n)=="number" and n>=0 and n<=max
end
local function positive(n,max) return range(n,max) and n>0 and n==math.floor(n) end
local function coord(p) return string.format("%.1f, %.1f",p.x,p.y) end
local function currentID(c)
    if not c or c~=J.player() or read(InCombatLockdown) or not GetInstanceInfo then return end
    local ok,_,kind,_,_,_,_,_,id=pcall(GetInstanceInfo)
    if ok and safe(kind) and (kind=="raid" or kind=="party") and positive(id,100000) then return id end
end
local function here(c)
    if c==J.player() and not read(InCombatLockdown) then
        local p=N.here()
        if p and positive(p.map,100000) and range(p.x,100) and range(p.y,100) then return p end
    end
end
local function interior(c,d,p)
    if not p or currentID(c)~=instances[d.name].id or p.map==instances[d.name].zone then return end
    local info=read(C_Map and C_Map.GetMapInfo,p.map)
    if type(info)=="table" and safe(info.mapType) and (info.mapType==4 or info.mapType==5) then
        return p.map
    end
end
local function find(t,k)
    for i,x in ipairs(t) do if k==x then return i end end
end
local function boss(d,b)
    local key=type(b)=="table" and (b.id or b.name) or b
    if key then
        for _,v in ipairs(d.bosses) do if key==v.name or key==v.id then return v end end
    end
end
local function point(c,d,b)
    if not b then return end
    local r=instances[d.name]
    local data=type(c.dungeonPins)=="table" and c.dungeonPins[d.name]
    local p=type(data)=="table" and data[b.id or b.name]
    if type(p)=="table" and range(p.x,100) and range(p.y,100) and
        (find(r.floors,p.floor) or (positive(p.floor,100000) and p.floor~=r.zone)) then
        return {floor=p.floor,x=p.x,y=p.y,source="personal"}
    end
    return r.pins[b.id]
end
local function defaultDungeon(c)
    local match=unique[currentID(c)]
    if match then return match end
    local first
    for _,d in ipairs(ns.LootData) do
        if names[d.name] then
            first=first or d
            if c.level and c.level>=d.min and c.level<=d.max and
                not (c.faction=="Alliance" and d.zone=="Orgrimmar") and
                not (c.faction=="Horde" and (d.zone=="Ironforge" or d.zone=="Stormwind City")) then return d end
        end
    end
    return first
end
local function choose(c,d,b)
    local ref=instances[d.name]
    local p=point(c,d,b)
    local floor=p and p.floor or interior(c,d,here(c)) or ref.floors[1] or "entrance"
    states[c]={d=d,b=b,floor=floor}
    return states[c]
end
function D.open(c,dungeon,who)
    if not c then return end
    local d=names[type(dungeon)=="table" and dungeon.name or dungeon]
    if d then choose(c,d,boss(d,who)) end
    ns.Navigate(78,d and 2 or 1)
end
local function raidMarks(c,d)
    local n=ns.RaidNight and ns.RaidNight.active(c)
    if n and d==ns.RaidNight.wing(n) then return n.marks end
end
function D.raidMark(c,d,floor)
    if not raidMarks(c,d) or not instances[d.name] then return end
    local s=choose(c,d)
    s.floor=floor
    ns.Navigate(78,2)
end
local function state(c) return states[c] or choose(c,defaultDungeon(c)) end
function D.selection(c)
    if not c then return end
    local s=state(c)
    return s.d,s.b
end
local function setPin(c,s,b,k,x,y)
    if not b or not find(s.d.bosses,b) or not range(x,100) or not range(y,100) then return end
    if type(c.dungeonPins)~="table" then c.dungeonPins={} end
    local key=s.d.name
    if type(c.dungeonPins[key])~="table" then c.dungeonPins[key]={} end
    c.dungeonPins[key][b.id or b.name]={floor=k,x=x,y=y}
    s.b=b;s.floor=k;s.message="Personal pin saved  •  Shift-right-click its row to reset."
    return true
end
local function saveHere(c,s,b)
    if not b then s.message="Select a boss in the list first.";return end
    local p=here(c)
    local map=interior(c,s.d,p)
    if not map then
        s.message="No matching dungeon position. Try Shift-click on a Classic floor."
        return
    end
    return setPin(c,s,b,map,p.x,p.y)
end
local function resetPin(c,s,b)
    local p=point(c,s.d,b)
    if p and p.source=="personal" then
        c.dungeonPins[s.d.name][b.id or b.name]=nil
        local orig=point(c,s.d,b)
        s.floor=orig and orig.floor or instances[s.d.name].floors[1] or "entrance"
        s.b=b;s.message="Personal pin removed."
    else s.message="This entry has no personal pin." end
end
local function floorTitle(k)
    if k=="entrance" then return "Approach" end
    if type(k)=="number" then return N.zone(k).."  #"..k end
    return floors[k].title
end
-- Native World Map IDs apply only to the recorded outdoor approach. Interior
-- floor keys, including numeric-looking strings, stay inside this atlas.
local function exact(d)
    return names[type(d)=="table" and d.name or d]
end
function D.approach(c,wing)
    local d=exact(wing)
    if not d or not c or c~=J.player() or not ns.QuestMap then return false end
    local ref=instances[d.name]
    if not positive(ref.zone,100000) or not range(d.x,100) or not range(d.y,100)
        or (d.x==0 and d.y==0) then return false end
    return ns.QuestMap.showPoint(c,{map=ref.zone,x=d.x,y=d.y,label=d.name.." approach"})
end
function D.openQuests(c,wing)
    local d=exact(wing)
    if not c or not d then return false end
    if not states[c] or states[c].d~=d then choose(c,d) end
    ns.Navigate(78,4)
    return true
end
-- Match only explicit monster objective IDs in this exact wing. Quest item
-- numbers, localized names and other wings sharing an instance ID cannot join.
local function targets(ctx,d,id)
    local q=ns.QuestIndex[id]
    local live=ctx.live[id]
    if not q or (live and live.done) or (not live and ctx.done[id]) or not Q.allowed(ctx.c,q) then return end
    local linked
    for _,v in ipairs(d.quests) do
        if v.id==id and (not ctx.c.faction or v.side~="Horde" and v.side~="Alliance" or v.side==ctx.c.faction) then
            linked=true;break
        end
    end
    if not linked then return end
    local results,seen
    for i,o in ipairs(q.objectives or {}) do
        local line=live and live.objectives and live.objectives[o.line or i]
        if o.kind=="monster" and positive(o.id,2147483647) and not (line and line:sub(1,3)=="[+]")
            and not (seen and seen[o.id]) then
            local b=boss(d,o.id)
            local p=point(ctx.c,d,b)
            if p then
                results=results or {};seen=seen or {};seen[o.id]=true
                results[#results+1]={boss=b,loc=p,title=floorTitle(p.floor)}
            end
        end
    end
    return results
end
function D.linkQuest(c,wing,r)
    local d=exact(wing)
    local id=r.questKey
    if not c or not d or not id then return end
    local matches=targets(Q.context(c),d,id)
    if not matches then return end
    local lines={"Alt-click to focus a matching floor. Check your log and the layout in Forever."}
    for _,v in ipairs(matches) do
        lines[#lines+1]=v.boss.name.."  •  "..v.title.."  •  "..coord(v.loc)..
            (v.loc.source=="personal" and "  •  Personal pin" or "  •  Classic hint")
    end
    local first=matches[1]
    r.floorTargets=matches
    r.note="Alt-click  •  "..first.boss.name.."  /  "..first.title..(#matches>1 and "  +"..(#matches-1) or "").."  •  "..r.note
    r.extra=(r.extra or r.note).."\n"..table.concat(lines,"\n")
    local action=r.action
    r.action=function(mouse)
        if mouse~="LeftButton" or not read(IsAltKeyDown) or read(IsShiftKeyDown) then return action(mouse) end
        local fresh=targets(Q.context(c),d,id)
        if not fresh then ns.Planner.message="Quest changed. Review the logged objectives.";return end
        local previous=states[c]
        local nextTarget=fresh[1]
        if previous and previous.d==d and previous.quest==id then
            for i,v in ipairs(fresh) do
                if previous.b==v.boss then nextTarget=fresh[i%#fresh+1];break end
            end
        end
        local selected=choose(c,d,nextTarget.boss)
        selected.quest=id
        selected.message="Quest #"..id.."  •  "..nextTarget.boss.name.."  •  "..
            (nextTarget.loc.source=="personal" and "Personal pin" or "Classic hint")
        ns.Navigate(78,2)
    end
end
local function levels(c,s)
    local r=instances[s.d.name]
    local a={"entrance"}
    for _,key in ipairs(r.floors) do a[#a+1]=key end
    local current=interior(c,s.d,here(c))
    if current then a[#a+1]=current end
    for _,v in ipairs(raidMarks(c,s.d) or {}) do
        if positive(v.floor,100000) and not find(a,v.floor) then a[#a+1]=v.floor end
    end
    for _,b in ipairs(s.d.bosses) do
        local p=point(c,s.d,b)
        if p and type(p.floor)=="number" and not find(a,p.floor) then a[#a+1]=p.floor end
    end
    if not find(a,s.floor) then s.floor=a[1] end
    return a
end
local function row(name,note,kind,value,action,extra,icon)
    return {name=name,note=note,kind=kind,value=value,action=action,extra=extra,icon=icon or 134269}
end
local function dungeonRow(c,d)
    local r=instances[d.name]
    local hints,count,keys=0,0,{}
    for _,b in ipairs(d.bosses) do
        if point(c,d,b) then hints=hints+1 end
        if not b.extra then count=count+1 end
        keys[#keys+1]=b.name.." "..(b.id or "")
    end
    local function visit(mouse)
        if mouse=="RightButton" and ns.Expeditions then ns.Expeditions.open(c,d) else D.open(c,d) end
    end
    local note=d.zone.."  •  Lv "..d.min.."–"..d.max.."  •  "..count.." bosses"
    local info=d.players.." players  •  "..#d.quests.." linked quests\nApproach  "..d.zone.."  "..coord(d)
    if #r.floors>0 then info=info.."\nClassic reference. The Forever layout may differ."
    else info=info.."\nEntrance and full loot list. No verified interior map." end
    local v=row(d.name,note,d.raid and "Raid" or "Dungeon",#r.floors>0 and
        (#r.floors.." floor"..(#r.floors~=1 and "s" or "").."  •  "..hints.." pins") or "Entrance",visit,
        info.."\nClick for map. Right-click for preparation.",d.raid and 133739 or 134269)
    v.keywords=r.id.." "..table.concat(keys," ");v.dungeon=d
    return v
end
local descriptions={journal="Classic journal",group="Shared encounter",spawn="Legacy spawn",personal="Personal pin"}
local function inspect(s,b,p)
    s.b=b;s.message=nil
    if p then s.floor=p.floor end
    ns.Navigate(16,3,s.d,b)
end
local function bossRow(c,s,b,index,mode)
    local d=s.d
    local p=point(c,d,b)
    local detail=p and floorTitle(p.floor) or "Unmapped"
    local origin=p and descriptions[p.source] or "No known position"
    local count=#b.items
    local itemText=count>0 and (count.." drop"..(count~=1 and "s" or "")) or "Loot unknown"
    local tips={d.name,origin..(p and ("  •  "..detail.."  "..coord(p)) or "")}
    if p and p.source~="personal" then tips[#tips+1]="Legacy location. Check the layout in Forever." end
    local keys={b.id or "",d.name}
    for i,v in ipairs(b.items) do
        if i<=3 then tips[#tips+1]=v.name end
        keys[#keys+1]=v.id.." "..v.name
    end
    tips[#tips+1]="Click to focus. Right-click to inspect loot."
    if p and p.source=="personal" then tips[#tips+1]="Shift-right-click to remove your pin." end
    local function selectBoss(mouse)
        if mouse=="RightButton" then
            if read(IsShiftKeyDown) then resetPin(c,s,b)
            else inspect(s,b,p) end
        elseif mode==3 then D.open(c,d,b)
        else
            s.b=b;s.message=nil
            if p then s.floor=p.floor end
        end
    end
    local r=row(b.name,itemText.."  •  "..detail,origin,b.extra and "Extra source" or "Boss",selectBoss,
        table.concat(tips,"\n"),b.extra and 133633 or 133739)
    r.boss=b;r.loc=p;r.index=index;r.keywords=table.concat(keys," ")
    return r
end
local function questRows(c,d)
    local ctx=Q.context(c,false)
    local rows={}
    for _,v in ipairs(d.quests) do
        local id=v.id
        local q=ns.QuestIndex[id] or v
        local side=v.side
        if (not c.faction or side~="Alliance" and side~="Horde" or side==c.faction) and Q.allowed(c,q) then
            local state=Q.state(ctx,q)
            local function view(mouse) Q.open(c,id,mouse=="RightButton" and 2 or 1) end
            local note=q.starter or q.zone or d.name
            local live=ctx.live[id]
            if live and live.done then note=q.finisher or "Turn in" end
            local r=row(q.name,note,"#"..id,state,view,
                d.name.."\n"..(q.zone or d.zone).."  •  "..(side or "Check faction")..
                "\nMay involve other wings or outside steps. Click for details. Right-click for chain.",134400)
            r.questKey=id;r.order=live and 1 or ctx.done[id] and 3 or 2
            D.linkQuest(c,d,r)
            rows[#rows+1]=r
        end
    end
    table.sort(rows,function(a,b)
        if a.order~=b.order then return a.order<b.order end
        return a.questKey<b.questKey
    end)
    return rows,d.name.."  •  Click for steps. Alt-click linked floors. Right-click for chain.",
        "No linked quests for this character. Check your quest log."
end
function D.rows(c,m)
    local rows={}
    if not c then return rows,"Choose a character.","No character available." end
    if m==1 then
        for _,d in ipairs(ns.LootData) do
            if instances[d.name] then rows[#rows+1]=dungeonRow(c,d) end
        end
        return rows,"Choose a map. Right-click to prepare a run. Classic layouts may differ.","No matching instances."
    end
    local s=state(c)
    if m==4 then return questRows(c,s.d) end
    if m==2 then levels(c,s) end
    for i,b in ipairs(s.d.bosses) do rows[i]=bossRow(c,s,b,i,m) end
    if m==2 then
        local function rank(r)
            if r.boss==s.b then return 0 end
            if r.loc and r.loc.floor==s.floor then return 1 end
            return 2
        end
        table.sort(rows,function(a,b)
            local x,y=rank(a),rank(b)
            if x~=y then return x<y end
            return a.index<b.index
        end)
        return rows,"Select a boss or right-click for loot. Shift-click a Classic floor to place a personal pin.",
            "No matching bosses. Clear the search."
    end
    return rows,s.d.name.."  •  Click to focus the map or right-click for loot.","No matching loot sources."
end

-- File IDs for the historical floors were checked against Forever's interface
-- manifest. Native map layers are validated separately on the installed client.
local w,h=486,324
local function layer(key)
    if floors[key] then return floors[key].files,1002,668,256,256 end
    local api=C_Map or {}
    local layers=read(api.GetMapArtLayers,key)
    if type(layers)~="table" or not safe(layers[1]) or type(layers[1])~="table" then return end
    local t=layers[1]
    return read(api.GetMapArtLayerTextures,key,1),t.layerWidth,t.layerHeight,t.tileWidth,t.tileHeight
end
local function drawTiles(f,key)
    local files,lw,lh,tw,th=layer(key)
    if type(files)~="table" or not positive(lw,100000) or not positive(lh,100000)
        or not positive(tw,100000) or not positive(th,100000) then return end
    local cols,rows=math.ceil(lw/tw),math.ceil(lh/th)
    local n=cols*rows
    if n>48 then return end
    for i=1,n do
        if not positive(files[i],2147483647) then return end
        local x,y=(i-1)%cols*tw,math.floor((i-1)/cols)*th
        local width,height=math.min(tw,lw-x),math.min(th,lh-y)
        local t=f.tiles[i] or f.surface:CreateTexture(nil,"BORDER")
        f.tiles[i]=t
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT",f.surface,"TOPLEFT",x*w/lw,-y*h/lh)
        t:SetSize(width*w/lw,height*h/lh)
        if t:SetTexture(files[i])==false then return end
        t:SetTexCoord(0,width/tw,0,height/th)
        t:Show()
    end
    return true
end
local function showMap(f,key)
    local token=type(key)=="number" and read(C_Map and C_Map.GetMapArtID,key)
    if f.key==key and f.token==token then return true end
    for _,t in ipairs(f.tiles) do t:Hide() end
    f.key=nil
    local ok,done=pcall(drawTiles,f,key)
    if ok and done then f.key=key;f.token=token;return true end
    for _,t in ipairs(f.tiles) do t:Hide() end
end
local function place(o,surface,p,r)
    local x=math.min(w-r,math.max(r,p.x*w/100))
    local y=math.min(h-r,math.max(r,p.y*h/100))
    o:ClearAllPoints()
    o:SetPoint("CENTER",surface,"TOPLEFT",x,-y)
    return x,y
end
local function destination(c,s)
    local d=s.d
    local ok,err=N.set(c,{map=instances[d.name].zone,x=d.x,y=d.y,label=d.name.." approach"})
    s.message=ok and ("Compass  •  "..d.zone.."  "..coord(d)) or err
end
function D.make(parent,ui)
    local at,box,label,button,visible=ui.at,ui.box,ui.label,ui.button,ui.visible
    local gold,mint,ink,dim="f0c989","6ee0c6","ecf4f7","adbfcb"
    local f=at(CreateFrame("Frame",nil,parent),parent,222,230,784,389)
    box(f,0,0,784,389,"102433")
    f.title=label(f,10,2,476,26,14,ink)
    f.side=label(f,509,2,186,26,12,gold)
    f.status=label(f,10,357,484,27,12,dim)
    f.empty=label(f,515,56,238,200,14,dim)
    f.empty:SetWordWrap(true)
    f.surface=at(CreateFrame("Button",nil,f),f,8,31,w,h)
    local s=f.surface
    f.tiles={};f.entries={}
    box(s,0,0,w,h,"0b1d2b")
    for i=1,9 do
        box(s,w*i/10,0,1,h,"1c3447")
        box(s,0,h*i/10,w,1,"1c3447")
    end
    local function bind(btn,text)
        btn:SetScript("OnEnter",function(self)
            local name,extra=text()
            if name then ui.tip(self,name,extra) end
        end)
        btn:SetScript("OnLeave",ui.hideTip)
    end
    local function changeFloor(step)
        local a=levels(f.c,f.state)
        local i=find(a,f.state.floor)
        f.state.floor=a[(i-1+step)%#a+1]
        f.state.message=nil
        ui.first()
    end
    f.prev=button(f,504,358,35,26,"<",function() changeFloor(-1) end)
    f.next=button(f,543,358,35,26,">",function() changeFloor(1) end)
    f.questLinks=button(f,699,2,77,26,"Quests",function()
        ui.hideTip();D.openQuests(f.c,f.state.d)
    end)
    local function worldApproach(mouse)
        if ns.QuestMap and ns.QuestMap.modified(mouse) then
            ui.hideTip()
            if not D.approach(f.c,f.state.d) then
                f.state.message=f.c~=J.player() and "Choose Current for the World Map." or "Preview the approach outdoors after combat."
                ui.draw()
            end
            return true
        end
    end
    f.entry=button(f,582,358,87,26,"Entrance",function(_,mouse)
        if worldApproach(mouse) then return end
        f.state.floor="entrance";f.state.message=nil;ui.first()
    end)
    f.save=button(f,673,358,103,26,"Save here",function()
        if saveHere(f.c,f.state,f.state.b) then ui.first() else ui.draw() end
    end)
    bind(f.questLinks,function() return "Wing quests","Inspect linked quests. Alt-click a floor hint to focus its boss." end)
    bind(f.entry,function() return "Approach","Show the outdoor map. Ctrl-click for the World Map. Click E for the compass." end)
    bind(f.prev,function() return "Previous map","Cycle floors and the outdoor approach." end)
    bind(f.next,function() return "Next map","Cycle floors and the outdoor approach." end)
    bind(f.save,function()
        return "Save your position","Select a boss first. Requires a matching instance and an exposed dungeon position.\n"..
            "Shift-click a Classic floor to place a marker manually. Shift-right-click a row to remove it."
    end)
    s:SetScript("OnClick",function(self)
        local st=f.state
        local mark=read(IsAltKeyDown) and raidMarks(f.c,st.d)
        if not mark and not read(IsShiftKeyDown) then return end
        if not mark and not st.b then st.message="Select a boss in the list first.";ui.draw();return end
        if not mark and not floors[st.floor] then st.message="Manual placement requires a Classic floor.";ui.draw();return end
        local x,y=read(GetCursorPosition)
        local left,top,scale=read(self.GetLeft,self),read(self.GetTop,self),read(self.GetEffectiveScale,self)
        if not x or not y or not left or not top or not scale or scale<=0 then return end
        if mark then
            local ok=ns.RaidNight.mark(f.c,st.d,st.floor,(x/scale-left)*100/w,(top-y/scale)*100/h)
            st.message=ok and "Saved in Raid Night  •  Field notes" or "Check pin limit, current character and combat."
            ui.draw()
            return
        end
        if setPin(f.c,st,st.b,st.floor,(x/scale-left)*100/w,(top-y/scale)*100/h) then ui.first() end
    end)
    f.portal=button(s,0,0,25,25,"E",function(_,mouse)
        if worldApproach(mouse) then return end
        destination(f.c,f.state);ui.draw()
    end)
    bind(f.portal,function() return f.state.d.name,f.state.d.zone.."  "..coord(f.state.d).."\nClick for compass. Ctrl-click for World Map." end)
    ui.color(f.portal.bg,"5f4323");ui.paint(f.portal.cap,gold)
    f.landmarks={}
    local function showMarks(c,d,k)
        local marks=raidMarks(c,d)
        for i=1,8 do
            local p=marks and marks[i]
            local pin=f.landmarks[i]
            if p and p.floor==k then
                if not pin then
                    pin=button(s,0,0,25,24,"R"..i,function() ns.RaidNight.go(f.c,16) end)
                    ui.color(pin.bg,"245755")
                    bind(pin,function() return pin.mark.label,"Raid Night  •  "..coord(pin.mark).."  •  Field notes" end)
                    f.landmarks[i]=pin
                end
                pin.mark=p;place(pin,s,p,13);pin:Show()
            elseif pin then pin.mark=nil;pin:Hide() end
        end
    end
    local function addRow(i)
        local function pick(_,mouse)
            local r=f.entries[i].record
            if not r then return end
            ui.hideTip();r.action(mouse)
            if mouse~="RightButton" or read(IsShiftKeyDown) then ui.first() end
        end
        local function loot()
            local r=f.entries[i].record
            if r then ui.hideTip();inspect(f.state,r.boss,r.loc) end
        end
        local b=button(f,503,31+(i-1)*54,273,51,"",pick)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        f.entries[i]=b
        b.n=label(b,4,4,25,42,14,gold,tostring(i),"CENTER")
        b.name=label(b,32,2,234,23,13,ink)
        b.note=label(b,32,25,234,21,12,dim)
        b.pin=button(s,0,0,24,24,tostring(i),loot)
        box(b.pin,0,0,24,2,gold);box(b.pin,0,22,24,2,gold)
        bind(b,function() if b.record then return b.record.name,b.record.extra end end)
        bind(b.pin,function()
            if b.record then
                return b.record.name,b.record.kind.."  "..coord(b.record.loc).."\nClick for loot."..
                    (b.stack or "")
            end
        end)
    end
    for i=1,6 do addRow(i) end
    f.marker=at(CreateFrame("Frame",nil,s),s,0,0,11,11)
    box(f.marker,0,0,11,11,"041520")
    box(f.marker,2,2,7,7,mint)
    function f:position()
        local p=here(self.c)
        local k=self.state.floor
        local map=k=="entrance" and instances[self.state.d.name].zone or k
        local same=p and p.map==map and (k=="entrance" or interior(self.c,self.state.d,p)==map)
        visible(self.marker,same)
        if same then place(self.marker,s,p,6) end
        self.status:SetText(self.state.message or (self.legend..(same and ("   •   You  "..coord(p)) or "")))
    end
    f:SetScript("OnUpdate",function(self,dt)
        self.elapsed=(self.elapsed or 0)+dt
        if self.state and self.state.message then
            self.noticeTime=(self.noticeTime or 0)+dt
            if self.noticeTime>=5 then self.state.message=nil;self.noticeTime=0 end
        end
        if self.state and self.elapsed>=.5 then self.elapsed=0;self:position() end
    end)
    function f:update(c,list,offset,empty)
        self.c=c;self.state=state(c)
        if self.notice~=self.state.message then self.notice=self.state.message;self.noticeTime=0 end
        local st=self.state
        local a=levels(c,st)
        local d,k=st.d,st.floor
        local ref=instances[d.name]
        local approach=k=="entrance"
        local native=type(k)=="number"
        local art=showMap(self,approach and ref.zone or k)
        showMarks(c,d,k)
        visible(self.portal,approach)
        visible(self.prev,#a>1);visible(self.next,#a>1)
        if approach then
            place(self.portal,s,d,13)
            self.legend=(art and "Approach" or "Approach grid").."  •  "..d.zone.."  "..coord(d).."  •  E for compass"
        elseif native then self.legend=art and "Client map  •  Personal pins" or "Client coordinate grid"
        else self.legend=(art and "Classic reference" or "Classic grid").."  •  Forever layout may differ" end
        local title=approach and "Approach" or floorTitle(k)
        self.title:SetText(d.name..(d.name~=title and ("   /   "..title) or ""))
        local meta=approach and (#a>1 and "Approach" or "Entrance only") or native and "Client map"
            or ("Floor "..find(ref.floors,k).." / "..#ref.floors)
        self.side:SetText(meta.."   •   "..#list.." loot sources")
        self.empty:SetText(#list==0 and (empty or "No bosses.") or "")
        local used={}
        for i,b in ipairs(self.entries) do
            local r=list[offset+i]
            b.record=r;b.stack=nil
            visible(b,r);b.pin:Hide()
            if r then
                local selected=st.b==r.boss
                local pin=r.loc
                local on=pin and pin.floor==k
                local tint=pin and pin.source=="personal" and mint or gold
                ui.color(b.bg,selected and "24524e" or "172f40")
                ui.paint(b.n,on and tint or dim)
                b.n:SetText(tostring(i));b.name:SetText(r.name);b.note:SetText(r.note)
                if on then
                    local x,y=place(b.pin,s,pin,12)
                    local match
                    for _,v in ipairs(used) do
                        if math.abs(x-v.x)<23 and math.abs(y-v.y)<23 then match=v;break end
                    end
                    if match then
                        local caption=match.i.."+"
                        match.b.pin.cap:SetText(caption);b.n:SetText(caption)
                        match.b.stack=(match.b.stack or "\nAlso here. Use the list for loot.").."\n"..r.name
                    else
                        b.pin.cap:SetText(tostring(i));ui.paint(b.pin.cap,tint)
                        ui.color(b.pin.bg,selected and "21594f" or "0c2635")
                        b.pin:Show()
                        used[#used+1]={x=x,y=y,i=i,b=b}
                    end
                end
            end
        end
        self:position()
    end
    f:Hide()
    return f
end
