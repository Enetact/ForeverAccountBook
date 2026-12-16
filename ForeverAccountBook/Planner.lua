-- Navigation state is ephemeral. Persist only an explicit selection or goal.
local _,ns=...
local G=ns.Gear
local P={mode=1,slot=1}
ns.Planner=P
local groups={
 [14]={"Worn","Target","Compare","Profiles"},
 [15]={"Plans","Progress","Missing","Choices"},
 [16]={"Instances","Bosses","Drops","Quests"},
 [17]={"Targets","Alternates","Nearby","Pinned"},
 [18]={"Saved sets","Save gear","Copy plan","Edit slot"},
 [19]={"Chains","Steps","Next","Pinned"},
 [20]={"Rewards","Available","Locked","Farm plan"},
 [21]={"Recipes","Materials","Shopping"},
 [22]={"Mail","Auctions","Storage","Economy"},
 [23]={"Checklist","Supplies","Enchants","Resists"},
 [24]={"Language","Profiler","About","Checks"},
 [25]={"Now","Dungeons","Soon","At 60"}
}
P.groups=groups
local trade={[21]={"recipes","materials","shopping"},[22]={"mail","auctions","storage","economy"}}
function P.reset(tab)
    P.analysis=nil
    P.preview=nil;P.browse=nil;P.mode=1;P.boss=nil;P.dungeon=nil;P.chain=nil;P.slot=1;P.message=nil;P.confirm=nil
end
function P.choose(c,t,i)
    P.message=nil;P.confirm=nil
    if t==14 and i==4 then return ns.Navigate(15) end
    if t==15 and i==1 then P.browse=nil;P.preview=nil end
    if t==15 and i==4 and not P.slot then P.slot=1 end
    if t==16 and i==1 then P.dungeon=nil;P.boss=nil end
    if t==16 and i==2 then P.boss=nil end
    if t==19 and i==1 then P.chain=nil end
    P.mode=i
end
function P.submit(c,s)
    if P.mode==1 then return end
    local ok,err
    if P.mode==4 then ok,err=G.edit(c,s)
    else ok,err=G.save(c,s,P.mode==2) end
    P.message=ok and ("Saved  •  "..c.bookSet) or err
    if ok then P.mode=4 end
    return ok
end
local function itemRow(v,note,kind,value,action)
    return {name=v.name or ("Item #"..v.id),note=note,kind=kind,value=value,id=v.id,
        icon=v.icon,link=v.link or "item:"..v.id,keywords=v.id,action=action}
end
function P.pin(c,v)
    local ok,err=G.pin(c,v.id)
    P.message=ok and ("Tracking  •  "..G.title(v)) or err
end
local function snapshot(c)
    local p=G.plan(c)
    return p,G.compare(c,p)
end
local function planRows(c,mode)
    local p,m=snapshot(c)
    local list={}
    if P.preview then p=P.preview;m=G.compare(c,p) end
    if mode==1 then
        if P.browse=="*" then
            for name,profiles in pairs(ns.BisData) do
                list[#list+1]={name=name,note="Pre-raid and Phase 1",kind=#profiles.." plans",value="Browse",action=function()
                    P.browse=name;P.preview=nil;return true
                end}
            end
            table.sort(list,function(a,b) return a.name<b.name end)
            return list,"Choose a class to preview its plans. Only your own class can set a profile."
        end
        local class=P.browse or c.class
        local profiles=ns.BisData[class] or {}
        for _,v in ipairs(profiles) do
            local x=G.compare(c,v)
            list[#list+1]={name=(p==v and "•  " or "")..v.name,note=(v.role or "").."    •    "..(v.source or "Community").."    •    "..x.equipped.." equipped",
                kind=v.phase,value=x.owned.." / "..x.total.." owned",progress=x.total>0 and x.owned/x.total or nil,
                action=function()
                    if class==c.class then P.preview=nil;G.select(c,v) else P.preview=v end
                    P.mode=2;return true
                end}
        end
        if class==c.class then
            list[#list+1]={name="Follow active spec",note="Use the committed tree for equipment, routes and prep. Manual plans stay saved.",kind=G.talentDetails(c),value=c.follow and "Following" or "Enable",action=function()
                c.follow=not c.follow
                if c.follow then c.bookSet=nil end
                return true
            end}
        end
        list[#list+1]={name="Browse all classes",note="Inspect plans without changing your character.",kind="9 classes",value="Open",action=function() P.browse="*";return true end}
        return list,(class or "Character").."   •   Select a profile or browse other classes at the end of this list."
    end
    local title=(P.preview and ("Preview  /  "..P.browse.."  /  ") or "")..p.name.."  /  "..p.phase.."    •    "..m.equipped.." equipped    •    "..m.owned.." of "..m.total.." owned"
    if mode==4 then
        local row=m.slots[P.slot]
        local v=row and row.target
        if v then
            local opts={v}
            for _,a in ipairs(v.alternates or {}) do opts[#opts+1]=a end
            for i,a in ipairs(opts) do
                local r=itemRow(a,G.source(a),i==1 and "Target" or ("Alternate "..(i-1)),G.location(c,a.id),function(mouse)
                    if mouse=="RightButton" and c.bookSet and not P.preview then
                        local ok,err=G.edit(c,P.slot.." "..a.id)
                        P.message=ok and "Set updated" or err
                    else P.pin(c,a) end
                end)
                r.extra="Worn  •  "..G.title(row.worn).."\n"..G.delta(row.worn,a)
                list[#list+1]=r
            end
        end
        return list,G.labels[P.slot].."    •    "..p.name..(c.bookSet and not P.preview and "   •   Right-click to make this the target." or "    •    Click to track. Hover for stat differences."),"Choose a target slot from Progress."
    end
    local price=0
    for _,slot in ipairs(G.slots) do
        local row=m.slots[slot]
        local v=row.target
        if v and (mode==2 or not row.owned) then
            if not row.owned and type(v.cost)=="number" then price=price+v.cost end
            local r=itemRow(v,G.source(v),G.labels[slot],row.state,function(mouse)
                if mouse=="RightButton" then P.pin(c,v) else P.slot=slot;P.mode=4;return true end
            end)
            r.extra="Worn  •  "..G.title(row.worn).."\n"..G.delta(row.worn,v).."\nClick for choices. Right-click to track."
            r.progress=row.state=="Equipped" and 1 or (row.owned and .5 or nil)
            list[#list+1]=r
        end
    end
    return list,title..(price>0 and "   •   "..price.." Reals" or ""),"All recorded targets collected."
end
local function contains(s,q)
    return q=="" or tostring(s or ""):lower():find(q,1,true)
end
local function itemSearch(v,q)
    return contains(v.name,q) or contains(v.id,q) or contains(v.slot,q)
end
-- Build the immutable search index once. Only construct interactive cells for
-- the eight drops on the current page, even for an unfiltered Atlas search.
local allDrops,lastDrops
local function drops(q)
    if not allDrops then
        allDrops={}
        for _,d in ipairs(ns.LootData or {}) do
            for _,b in ipairs(d.bosses) do
                for _,v in ipairs(b.items) do
                    local key=table.concat({d.name,d.zone or "",b.name,b.id or "",v.id,v.name,v.slot or ""}," "):lower()
                    allDrops[#allDrops+1]={drop=v,b=b,d=d,search=key}
                end
            end
        end
    end
    if q=="" and not P.dungeon and not P.boss then return allDrops end
    if lastDrops and lastDrops.q==q and lastDrops.b==P.boss and lastDrops.d==P.dungeon then return lastDrops.items end
    local result={}
    for _,r in ipairs(allDrops) do
        if (not P.dungeon or P.dungeon==r.d) and (not P.boss or P.boss==r.b) and contains(r.search,q) then
            result[#result+1]=r
        end
    end
    lastDrops={q=q,b=P.boss,d=P.dungeon,items=result}
    return result
end
function P.dropRow(c,entry)
    local v=entry.drop
    local flag=P.targets and P.targets[v.id]
    local suggestion=P.matches and P.matches[v.id]
    local tag=flag==true and "Target" or flag and "Alternate" or suggestion and ("Compare  •  "..suggestion.value) or v.slot or "Loot"
    local r=itemRow(v,entry.d.name.."   /   "..entry.b.name,tag,G.location(c,v.id),function() P.pin(c,v) end)
    r.extra="Item #"..v.id..(v.level and "   •   Requires "..v.level or "").."\nClick to track on "..c.name
    if suggestion then
        r.extra=r.extra.."\n"..suggestion.extra:gsub("\nClick to track.*","")
    end
    if v.level then r.note=r.note.."   •   Lv "..v.level end
    r.quality=v.quality
    return r
end
local function atlas(c,mode,q)
    local list={}
    local _,m=snapshot(c)
    local wanted=m.targets
    P.targets=wanted
    P.matches={}
    if (mode==2 or mode==3) and ns.UpgradeRows then
        local ok,rows=ns.Trap("Atlas suggestions",ns.UpgradeRows,c,2)
        if ok then for _,r in ipairs(rows) do P.matches[r.id]=r end end
    end
    if mode==3 then
        local info=P.boss and (P.dungeon.name.."   /   "..P.boss.name) or P.dungeon and P.dungeon.name or "All instances"
        list=drops(q)
        if P.boss and #P.boss.items==0 then return list,info,"No verified loot list yet. Check the encounter in game." end
        return list,info.."   •   "..#list.." results   •   Click to track loot","No results in this selection. Use Instances to start again."
    end
    for _,d in ipairs(ns.LootData or {}) do
        if not P.dungeon or P.dungeon==d then
            local region=(d.zone or "")..(d.x and d.y and ("  •  "..d.x..", "..d.y) or "")
            local zoneMatch=contains(d.name,q) or contains(region,q)
            local n,bis,found=0,0,zoneMatch
            if mode==4 then
                local done={}
                for _,id in ipairs(c.completed or {}) do done[id]=true end
                for _,quest in ipairs(d.quests or {}) do
                    if (not quest.side or quest.side=="Both" or quest.side==c.faction) and (zoneMatch or itemSearch(quest,q)) then
                        list[#list+1]={name=quest.name,note=d.name.."   •   #"..quest.id,kind=quest.min and "Level "..quest.min or "Quest",
                            value=done[quest.id] and "Complete" or "Track",action=function()
                                local ok,err=ns.AddGoal(c,"quest:"..quest.id)
                                P.message=ok and "Quest added to goals" or err
                            end}
                    end
                end
            else
                for _,b in ipairs(d.bosses) do
                    local match=zoneMatch or contains(b.name,q) or contains(b.id,q)
                    local target,possible=0,0
                    if not P.boss or P.boss==b then
                        for _,v in ipairs(b.items) do
                            n=n+1
                            if wanted[v.id]==true then target=target+1;bis=bis+1 end
                            if P.matches[v.id] then possible=possible+1 end
                            if not match and itemSearch(v,q) then match=true end
                        end
                        if match then found=true end
                        if mode==2 and match then
                            list[#list+1]={name=b.name,note=d.name,kind=possible>0 and possible.." to compare" or target>0 and target.." plan targets" or b.extra and "Bonus source" or "Boss",value=#b.items==0 and "Unverified" or #b.items.." drops",
                                action=function() P.dungeon=d;P.boss=b;P.mode=3;return true end}
                        end
                    end
                end
                if mode==1 and found then
                    local levels=d.min and ("Level "..d.min..(d.max and d.max~=d.min and "–"..d.max or "")) or "Instance"
                    list[#list+1]={name=d.name,note=region.."   •   "..#d.bosses.." sources   •   "..n.." drops",
                        kind=d.raid and "Raid" or levels,value=bis>0 and (bis.." targets") or (#(d.quests or {}).." quests"),
                        action=function() P.dungeon=d;P.boss=nil;P.mode=2;return true end}
                end
            end
        end
    end
    local info=P.boss and (P.dungeon.name.."   /   "..P.boss.name) or P.dungeon and P.dungeon.name or "All instances"
    if mode==4 then return list,info.."   •   Related quests may span wings. Click to track.","No related quests in this selection." end
    return list,info.."    •    "..#list.." results    •    ".."Select a row to explore","No results in this selection. Use Instances to start again."
end
local function routes(c,mode)
    local list={}
    local p,m=snapshot(c)
    if mode==3 then
        for _,d in ipairs(ns.LootData or {}) do
            local level=c.level or 0
            if (d.min or 1)<=level+2 and (d.max or 60)>=level-2 then
                list[#list+1]={name=d.name,note=d.zone,kind=#d.bosses.." sources",value="Lv "..(d.min or "?").."–"..(d.max or "?"),action=function()
                    ns.Navigate(16,2,d)
                end}
            end
        end
        table.sort(list,function(a,b)
            if a.name==c.zone or b.name==c.zone then return a.name==c.zone and b.name~=c.zone end
            return a.name<b.name
        end)
        return list,"Suggested levels within two levels of "..(c.level or "?")..". Verify entry requirements.","No nearby ranges in this catalogue."
    end
    local groups,locations={},G.sources()
    local function add(v)
        local a=locations[v.id]
        local name=a and a.dungeon.name or v.source or "Other sources"
        local g=groups[name] or {name=name,d=a and a.dungeon,items={},seen={}}
        if g.seen[v.id] then return end
        g.seen[v.id]=true
        g.items[#g.items+1]=(a and a.boss.name.."  •  " or "")..G.title(v)
        groups[name]=g
    end
    if mode==4 then
        for _,g in ipairs(c.goals or {}) do if g.kind=="item" then add(g) end end
    else
        for _,slot in ipairs(G.slots) do
            local s=m.slots[slot]
            if not s.owned and s.target then
                if mode==2 then
                    for _,a in ipairs(s.target.alternates or {}) do if not G.inventory(c).quantities[a.id] then add(a) end end
                else add(s.target) end
            end
        end
    end
    for _,g in pairs(groups) do
        local d=g.d
        local available=d and d.min and (c.level or 0)>=d.min
        list[#list+1]={name=g.name,note=g.items[1],extra=table.concat(g.items,"\n"),
            kind=d and ("Level "..(d.min or "?")) or "Other source",value=#g.items.." items",
            score=(available and 10000 or 0)+#g.items,action=d and function() ns.Navigate(16,3,d) end}
    end
    table.sort(list,function(a,b) if a.score==b.score then return a.name<b.name end return a.score>b.score end)
    return list,p.name.."   •   Grouped by source. Hover for the full list, click an instance to explore.","No matching items to farm."
end
local function sets(c,mode)
    local list={}
    if mode==4 then
        local s=c.bookSet and c.bookSets and c.bookSets[c.bookSet]
        if s then
            for _,slot in ipairs(G.slots) do
                local v=s.items[slot]
                list[#list+1]={name=slot.."  •  "..G.labels[slot],note=G.title(v),kind=s.name,value=v and G.location(c,v.id) or "Empty",id=v and v.id,
                    action=function() ns.FillInput(slot.." ") end}
            end
        end
        return list,"Select a slot, add an item ID or link, then press Enter. Zero clears it.","Select a custom set or copy a gear plan first."
    end
    for name,s in pairs(c.bookSets or {}) do
        local m=G.compare(c,s)
        list[#list+1]={name=(s==G.plan(c) and "•  " or "")..name,note=s.source,kind=m.owned.." owned",value=m.equipped.." / "..m.total.." worn",
            action=function(mouse)
                if mouse=="RightButton" then
                    if P.confirm==s then
                        c.bookSets[s.name]=nil;if c.bookSet==s.name then c.bookSet=nil end
                        P.confirm=nil;P.message="Set removed."
                    else P.confirm=s;P.message="Right-click the same row again to remove "..s.name end
                    return
                end
                c.bookSet=s.name;c.follow=false;P.confirm=nil;P.mode=4;return true
            end}
    end
    table.sort(list,function(a,b) return a.name<b.name end)
    return list,mode==1 and "Choose a set to edit. Right-click twice to remove. Select Plans to exit custom mode." or "Type a new name and press Enter. These plans never equip gear.","Save equipped gear or copy the selected plan to start."
end

local function chains(c,mode)
    local rows,live,done,pinned={},{},{},{}
    for _,v in ipairs(c.active or {}) do live[v.id]=v end
    for _,id in ipairs(c.completed or {}) do done[id]=true end
    for _,g in ipairs(c.goals or {}) do if g.kind=="quest" then pinned[g.id]=true end end
    local function show(id,name,kind,detail,depth)
        local v=live[id]
        local state=done[id] and "Turned in" or v and (v.done and "Turn in" or "Active") or pinned[id] and "Pinned" or (c.completed and "Pending" or "Unknown")
        local title=v and v.title or G.read(C_QuestLog and C_QuestLog.GetTitleForQuestID,id) or name
        rows[#rows+1]={name=(depth or "")..title,note=detail.."    •    #"..id,kind=kind,value=state,progress=done[id] and 1 or nil,
            action=function(mouse)
                if mouse=="RightButton" and ns.Guide then ns.Guide.open(c,id,2);return end
                local ok,err=ns.AddGoal(c,"quest:"..id)
                P.message=ok and "Tracking quest #"..id or err
            end}
    end
    if mode==4 then
        for id in pairs(pinned) do show(id,"Quest #"..id,"Goal","Quest log") end
        table.sort(rows,function(a,b) return a.name<b.name end)
    else
        for _,g in ipairs(ns.Chains(c)) do
            local n,first=0,nil
            for i,s in ipairs(g.steps) do if done[s[1]] then n=n+1 elseif not first then first=i end end
            if mode==1 then
                rows[#rows+1]={name=g.name,note=first and g.steps[first][2] or "All recorded steps complete",
                    kind=g.kind or "Discovered",value=n.." / "..#g.steps,progress=n/#g.steps,keywords=g.steps[1][1],
                    action=function() P.chain=g.name;P.mode=2;return true end}
            elseif mode==2 and (not P.chain or P.chain==g.name) then
                for i,s in ipairs(g.steps) do
                    local prev=i>1 and g.steps[i-1][1]
                    local desc=g.name..(prev and ("   •   After #"..prev) or "   •   Start")
                    show(s[1],s[2],i.." / "..#g.steps,desc,(i==1 and "●  " or (i==#g.steps and "└  " or "├  ")))
                end
            elseif mode==3 and first then
                local step=g.steps[first]
                show(step[1],step[2],first.." / "..#g.steps,g.name)
            end
        end
    end
    return rows,"Click a step to track. Right-click for the quest guide.","No quest steps for the selection."
end

local rankNames={"Hated","Hostile","Unfriendly","Neutral","Friendly","Honored","Revered","Exalted"}
local spans={36000,3000,3000,3000,6000,12000,21000}
local function standing(c,g)
    for _,v in ipairs(c.reps or {}) do
        if (g.id and g.id==v.id) or g.name==v.name then
            if v.reaction then return v.reaction,v.value,v.max end
            for i,n in ipairs(rankNames) do if n==v.standing or _G["FACTION_STANDING_LABEL"..i]==v.standing and v.standing then return i,v.value,v.max end end
        end
    end
end
function P.points(c,g,to)
    local rank,v,max=standing(c,g)
    if not rank then return end
    if rank>=to then return 0 end
    if not v or not max or max<=0 then return end
    local left=math.max(0,max-v)
    for i=rank+1,to-1 do left=left+(spans[i] or 0) end
    return left
end
local function rewards(c,mode)
    local list={}
    for _,g in ipairs(ns.Rewards) do
        if g.side=="Neutral" or c.faction==g.side then
            local nextReward
            for _,v in ipairs(g.items) do
                local need=P.points(c,g,v.rank)
                if mode==1 or mode==2 and need==0 or mode==3 and need and need>0 or mode==4 and need~=0 and not nextReward then
                    local rank=_G["FACTION_STANDING_LABEL"..v.rank] or rankNames[v.rank]
                    local r=itemRow(v,g.name.."   •   "..g.route,rank,need==0 and "Rank met" or (need and need.." rep" or "Unknown"),function() P.pin(c,v) end)
                    if mode==4 then r.name=g.name; r.note=g.route.."   •   "..v.name;nextReward=true end
                    r.extra="Rank requirement only. Check current availability in game.\nClick to track this reward."
                    r.need=need or 1000000
                    list[#list+1]=r
                end
            end
        end
    end
    if mode==4 then table.sort(list,function(a,b) if a.need==b.need then return a.name<b.name end return a.need<b.need end) end
    return list,"Selected rewards   •   Rank alone does not guarantee vendor stock. Click to track.","No qualifying recorded standings."
end
local supplies={
    {13446,"Major Healing Potion",5},{13444,"Major Mana Potion",5,"Mana"},
    {13510,"Flask of the Titans",1,"Tank"},{13455,"Greater Stoneshield Potion",3,"Tank"},
    {13512,"Flask of Supreme Power",1,"Caster"},{13511,"Flask of Distilled Wisdom",1,"Healer"},
    {250937,"Major Spellblasting Potion",3,"Caster"},{250943,"Major Frenzy Potion",3,"Physical"},
    {13457,"Greater Fire Protection Potion",3,"Fire"},{13458,"Greater Nature Protection Potion",3,"Nature"},
    {13456,"Greater Frost Protection Potion",3,"Frost"},{13459,"Greater Shadow Protection Potion",3,"Shadow"},
    {13461,"Greater Arcane Protection Potion",3,"Arcane"}
}
local function readiness(c,mode)
    local list={}
    local plan,m=snapshot(c)
    local p=G.profile(c)
    if c.follow then p=G.upgradeProfile(c) end
    local role=p and p.role or "Any"
    local inv=G.inventory(c)
    local function add(name,note,kind,value,progress)
        list[#list+1]={name=name,note=note,kind=kind,value=value,progress=progress}
    end
    if mode==1 then
        add("Level 60","Suggested level for the launch raids","Character",c.level,c.level and c.level/60)
        add(plan.name,plan.phase.."  •  Personal plan, optional for entry","Equipped",m.equipped.." / "..m.total,m.total>0 and m.equipped/m.total or nil)
        for _,v in ipairs(c.access or {}) do
            if v.kind=="Attunement" or v.kind=="Raid entry" or v.name=="Vord'anaar Prison" then add(v.name,v.detail,v.kind,v.status,v.progress) end
        end
        local n=0
        for _,v in ipairs(c.lockouts or {}) do
            if v.reset>time() then n=n+1;add(v.name,date("%d %b %H:%M",v.reset),"Lockout","Saved") end
        end
        if n==0 then add("Instance lockouts","Last recorded instance list","Raid info",c.lockouts and "None recorded" or "Unscanned") end
    elseif mode==2 then
        for _,s in ipairs(supplies) do
            local v={id=s[1],name=s[2]}
            local q=inv.quantities[v.id]
            local n=c.bags and (q and q.bags or 0)
            local goal=c.bookSupplies and c.bookSupplies[v.id] or s[3]
            local use=s[4]
            local relevant=not use or role==use or use=="Physical" and (role=="Melee" or role=="Ranged") or use=="Mana" and c.class~="WARRIOR" and c.class~="ROGUE"
            local r=itemRow(v,"Bank  •  "..(c.bank and (q and q.bank or 0) or "?").."     Click to pin. Right-click adjusts target.",use or "All roles",n and n.." / "..goal or "Unscanned",function(mouse)
                if mouse=="RightButton" then
                    c.bookSupplies=c.bookSupplies or {}
                    local delta=IsShiftKeyDown and IsShiftKeyDown() and -1 or 1
                    c.bookSupplies[v.id]=math.max(1,math.min(99,goal+delta))
                else
                    local ok,err=ns.AddGoal(c,"item:"..v.id.." "..goal)
                    P.message=ok and "Goal saved" or err
                end
            end)
            r.qty=goal;r.progress=n and math.min(1,n/goal);r.score=relevant and 1 or 0
            list[#list+1]=r
        end
        table.sort(list,function(a,b) if a.score==b.score then return a.name<b.name end return a.score>b.score end)
        return list,role.."   •   Suggestions. Right-click +1, Shift-right-click −1. Counts show bags."
    elseif mode==3 then
        for _,slot in ipairs({1,2,3,15,5,9,10,7,8,16,17}) do
            local w=inv.worn[slot]
            local id=G.enchant(w)
            local target=plan.items[slot]
            local hint=target and target.enchant
            if w or target then
                local row={name=G.labels[slot],note=G.title(w)..(hint and "  •  "..hint or ""),kind="Enchant field",
                    value=not w and "Empty" or (not id and "Unknown" or (id==0 and "None seen" or "#"..id)),
                    progress=id and id>0 and 1 or nil,link=w and w.link,id=w and w.id}
                list[#list+1]=row
            end
        end
        return list,"Item-link enchant IDs only. Check eligibility and the exact effect in the tooltip."
    elseif mode==4 then
        for _,school in ipairs({"Fire","Nature","Frost","Shadow","Arcane","Holy"}) do
            local n=c.stats and c.stats[school.." resistance"]
            add(school,"Effective value last observed with gear and buffs.","Resistance",n or "Unavailable")
        end
        return list,"Compare with the encounter your group is preparing for. No fixed threshold assumed."
    end
    return list,"Preparation checklist   •   Current quest evidence, selected plan and unexpired saves."
end

function P.consumables(c) return readiness(c,2) end
local function settings(mode)
    local list={}
    if mode==1 then
        for _,l in ipairs(ns.LocaleChoices) do
            local selected=(ForeverAccountBookDB.ui.language or "auto")==l.code
            list[#list+1]={name=l.name,note=l.code,kind="Interface",value=selected and "Selected" or "Choose",
                action=function() ns.SetLanguage(l.code); ns.Relabel() end}
        end
        return list,"Navigation and common controls. Full descriptions and catalogue details use English."
    elseif mode==2 then
        local m=ns.Timing or {}
        local function sample(name,t)
            t=t or {}
            list[#list+1]={name=name,note="Latest  •  "..string.format("%.2f ms",t.last or 0),kind=(t.n or 0).." runs",value=string.format("%.2f ms peak",t.max or 0)}
        end
        sample("Visible interface",m.render);sample("Character collector",m.collect)
        list[#list+1]={name="Runtime clock",note="Opening this page does not turn on game-wide profiling.",value=debugprofilestop and "Available" or "Unavailable"}
        return list,"Elapsed time while the game clock is available. Samples reset on reload."
    end
    return {
        {name="Forever AccountBook",note=ns.ClientBuild(),value=ns.build},
        {name="Local records",note="Log in on each character. Visit bank, mail, auctions and professions to update snapshots."},
        {name="Plans",note="Class, role and phase recommendations. Inspect gear before spending currency."},
        {name="Data sources",note="WoW Forever Progress, Forever Quest Log, WoW Forever Tavern, Wowhead and Blizzard."},
        {name="Storage",note="Personal items count toward your plan. Mail, guild and shared tabs stay separate."},
    },"Use /fabook help for general controls."
end
function P.list(c,tab,query)
    local mode=P.mode
    local a,b,d
    if tab==14 then return {},"Select a slot. Shift-click for replacements. Right-click to track.",""
    elseif tab==15 then a,b,d=planRows(c,mode)
    elseif tab==16 then return atlas(c,mode,query)
    elseif tab==17 then a,b,d=routes(c,mode)
    elseif tab==18 then a,b,d=sets(c,mode)
    elseif tab==19 then a,b,d=chains(c,mode)
    elseif tab==20 then a,b,d=rewards(c,mode)
    elseif trade[tab] then a,b,d=ns.TradeRows(c,trade[tab][mode])
    elseif tab==23 then a,b,d=readiness(c,mode)
    elseif tab==24 and mode==4 then a,b,d=ns.Health(c)
    elseif tab==24 then a,b,d=settings(mode)
    elseif tab==25 then
        if not ns.UpgradeRows then
            return {},"Missing module","Restart the game once to load the upgrade module."
        end
        a,b,d=ns.UpgradeRows(c,mode)
    end
    return a or {},b or "",d or "No observations yet."
end
