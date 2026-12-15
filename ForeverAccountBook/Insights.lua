-- Build the views from observations. UI state is separate from character snapshots.
local _,ns=...
local G,P,J=ns.Gear,ns.Planner,ns.Journey
local I={cache={},recent={},undone={}}
ns.Insights=I
I.sources={"Any source","Owned","Dungeon","Quest","Craft","Auction","Vendor","Reputation","World","Raid","PvP"}
I.styles={"Auto","Solo","Healing","Damage","Tank","Mana","Survival","PvP"}
I.orders={"Recommended","Biggest gain","Lowest level","By source","Lowest price"}
I.show={"Suggestions","Gains only","Unowned","Everything","Tracked"}
I.sections={
    {"Slot finder",132620,{"Best by slot","Gear","Enchants","Saved"}},
    {"Sources",134269,{"Activity","Quest","Craft","Auction"}},
    {"Scoring",134063,{"Style","Weights","Profile","How it works"}},
    {"Dungeon guide",133739,{"This run","Bosses","Quests","Targets"}},
    {"Run history",133743,{"Session","Visits","Efficiency","Loot"}},
    {"Everywhere",133633,{"All storage","Materials","Equipment","Uses"}},
    {"Reminders",133469,{"Attention","Mail","Characters","Notices"}},
    {"Reals shopping",133785,{"Wishlist","Affordable","All prices","Balance"}},
    {"Preferences",134063,{"Display","Notices","Filters","Help"}},
    {"Comparison",132341,{"Overview","Sources","Enchants","Other gear"}},
    {"Next steps",134939,{"For you","Weak slots","Nearby","Turn-ins"}},
    {"Favorites",133784,{"Items","Recent","Characters","Pages"}}
}
for i,d in ipairs(I.sections) do P.groups[25+i]=d[3] end
function I.pref(c,key,default)
    local f=c.finder
    return f and f[key] or default
end
function I.set(c,key,value)
    c.finder=c.finder or {};c.finder[key]=value
end
local function go(tab,mode,d) return function() ns.Navigate(tab,mode,d) end end
local function row(name,note,kind,value,action)
    return {name=name,note=note,kind=kind,value=value,action=action}
end
local function stamp(t) return t and date("%d %b %H:%M",t) or "Unscanned" end
local function all() return ForeverAccountBookDB.characters end
local function localRun(c) return J.sessions[c] and J.sessions[c].run end
-- The candidate's bag or bank location says nothing about the worn item.
function I.replacement(c,r)
    local worn=G.inventory(c).worn
    local old=worn[r.slot]
    if old then return r.replaces or G.title(old),"Equipped",old end
    if not G.labels[r.slot] then return "Check slot","Unknown" end
    if not c.gear then return "Gear unknown","Unscanned" end
    if r.slot==17 and worn[16] and r.requiresMainHand then
        return r.replaces or G.title(worn[16]),"Check hands",worn[16]
    end
    return "Empty slot","Empty"
end
local function item(id,name,link,icon,quality)
    return {id=id,name=name or G.title({id=id}),link=link or "item:"..id,icon=icon,quality=quality}
end
function I.saved(c,r)
    local id=r.id
    if not id then return end
    c.bookFav=c.bookFav or {}
    if c.bookFav[id] then c.bookFav[id]=nil;P.message="Removed from favorites";return end
    local count=0;for _ in pairs(c.bookFav) do count=count+1 end
    if count>=150 then P.message="Favorite limit reached";return end
    c.bookFav[id]={id=id,name=r.name,slot=r.slot,source=r.source}
    P.message="Saved  •  "..r.name
end
function I.unpin(c,i)
    if not (c.goals and c.goals[i]) then return end
    I.undone[c]={i=i,v=table.remove(c.goals,i)}
end
function I.undo(c)
    local last=I.undone[c]
    if not last then return end
    for _,v in ipairs(c.goals) do if v.kind==last.v.kind and v.id==last.v.id then return end end
    if #c.goals<150 then table.insert(c.goals,math.min(last.i,#c.goals+1),last.v);I.undone[c]=nil end
end
function I.track(c,r)
    local i=J.tracked(c,r.id)
    if i then I.unpin(c,i);P.message="Untracked  •  Undo in My goals"
    else P.pin(c,r) end
end
function I.open(c,r)
    I.detail=r
    local rec=I.recent[c] or {};I.recent[c]=rec
    for i=#rec,1,-1 do if rec[i].id==r.id then table.remove(rec,i) end end
    table.insert(rec,1,r);if #rec>24 then table.remove(rec) end
    ns.Navigate(35,1)
end
function I.find(c,slot,source,mode)
    I.set(c,"slot",slot);I.set(c,"source",source)
    ns.Navigate(26,mode or 2)
end
function I.invalidate() I.cache={} end
-- One character's cached result set. Do not rescan thousands of items on each key stroke.
function I.candidates(c,slot,source)
    if source=="Any source" then source=nil end
    local a=I.cache
    local now=J.clock()
    local key=(slot or 0).."|"..(source or "*")
    local offers=c.offers or {}
    if a.c~=c or a.level~=c.level or a.gear~=c.gear or a.bags~=c.bags or a.bank~=c.bank or
        a.zone~=c.zone or a.talents~=c.talents or a.plan~=G.plan(c) or a.profile~=c.bookProfile or
        a.skills~=c.skills or a.reps~=c.reps or a.auction~=offers.auction or a.vendor~=offers.vendor or a.offerQuest~=offers.quest or
        a.quests~=c.completed or a.style~=c.bookStyle or a.fn~=ns.UpgradeRows or not a.untilTime or now>=a.untilTime then
        a={c=c,level=c.level,gear=c.gear,bags=c.bags,bank=c.bank,zone=c.zone,talents=c.talents,plan=G.plan(c),
            skills=c.skills,reps=c.reps,auction=offers.auction,vendor=offers.vendor,offerQuest=offers.quest,
            profile=c.bookProfile,quests=c.completed,style=c.bookStyle,untilTime=now+20,fn=ns.UpgradeRows,count=0}
        for _,bucket in ipairs({"auction","vendor"}) do
            for _,v in ipairs(offers[bucket] and offers[bucket].rows or {}) do
                if v.expires and v.expires>now then a.untilTime=math.min(a.untilTime,v.expires) end
            end
        end
        I.cache=a
    end
    if a[key] then return a[key] end
    local list=ns.UpgradeRows(c,5,slot,source)
    if not slot and not source then a[key]=list
    elseif a.count<8 then a[key]=list;a.count=a.count+1 end
    return list
end
local function sort(items,order)
    table.sort(items,function(a,b)
        if order=="Lowest price" and a.price~=b.price then return (a.price or math.huge)<(b.price or math.huge) end
        if order=="By source" and a.source~=b.source then return (a.source or "")<(b.source or "") end
        if order=="Lowest level" and a.level~=b.level then return (a.level or 999)<(b.level or 999) end
        if order=="Biggest gain" and a.gain~=b.gain then return (a.gain or -math.huge)>(b.gain or -math.huge) end
        if a.priority~=b.priority then return (a.priority or 0)>(b.priority or 0) end
        return a.name<b.name
    end)
end
local function fits(c,r,filter)
    if filter=="Gains only" then return r.verdict=="Upgrade" end
    if filter=="Unowned" then return r.source~="Owned" and not G.inventory(c).quantities[r.id] end
    if filter=="Tracked" then return J.tracked(c,r.id) or (c.bookFav and c.bookFav[r.id]) end
    return filter=="Everything" or r.verdict~="Downgrade"
end
function I.acquisition(c,r,fallback)
    local note=r.note or r.where or fallback or ""
    local verdict=r.verdict
    if r.source=="Quest" and r.questID and ns.GearCompare then
        local gate,name,inLog=ns.GearCompare.questAccess(c,r)
        if gate then
            -- Access can change while the scored candidate is cached.
            if verdict=="Upgrade" and not inLog then verdict="Potential" end
            note=gate.."   •   "..(note~="" and note or name or "Quest")
        end
    end
    return note,verdict
end
local function display(c,r)
    local v=item(r.id,r.name,r.link,r.icon,r.quality)
    v.kind=(r.source or "Item").."    •    "..(G.labels[r.slot] or r.kind or "")
    v.note,v.verdict=I.acquisition(c,r)
    v.value=v.verdict or r.value or "Review"
    if r.gain and r.verdict~="Compare" then v.value=v.value.."  "..G.formatGain(r.gain) end
    v.extra=(r.extra or "").."\nClick to compare. Right-click for actions."
    v.keywords=(r.keywords or "").." "..(r.source or "").." "..(G.labels[r.slot] or "")
    v.slot=r.slot;v.raw=r
    v.action=function(mouse)
        if mouse=="RightButton" then ns.ItemMenu(c,r) else I.open(c,r) end
    end
    return v
end
local function find(c,mode,forcedSlot)
    local slot=forcedSlot or I.pref(c,"slot")
    local source=not forcedSlot and I.pref(c,"source") or nil
    if mode==3 then return ns.EnchantRows(c,slot) end
    local filter=forcedSlot and "Everything" or I.pref(c,"filter",I.show[1])
    local order=I.pref(c,"order",I.orders[1])
    local matches,top={},{}
    for _,r in ipairs(I.candidates(c,slot,source)) do
        if fits(c,r,mode==4 and "Tracked" or filter) then
            if mode==1 and r.slot and r.verdict~="Downgrade" then
                local a=top[r.slot]
                if not a or (r.gain or -100000)>(a.gain or -100000) then top[r.slot]=r end
            elseif mode~=1 then matches[#matches+1]=r end
        end
    end
    if mode==1 then
        for _,n in ipairs(G.slots) do if top[n] then matches[#matches+1]=top[n] end end
        if order=="Recommended" then order="Biggest gain" end
    end
    sort(matches,order)
    local out={}
    for _,r in ipairs(matches) do out[#out+1]=display(c,r) end
    local empty="No matches. Try another slot or source, or choose Everything."
    if source=="Auction" then empty="Search for equipment at the auction house first. See Sources for coverage."
    elseif source=="Owned" then empty="No matching owned items. Visit the bank to include storage."
    elseif mode==4 then empty="Track or favorite an item. See Favorites for items outside your filters." end
    return out,#out..(#out==1 and " result" or " results").."  •  Click to compare. Numbers are estimated score changes.",empty
end
function I.best(c)
    local result={}
    for _,r in ipairs(I.candidates(c)) do
        if r.slot and r.verdict=="Upgrade" and r.gain and r.gain>0 then
            local old=result[r.slot]
            if not old or old.gain<r.gain then result[r.slot]=r end
        end
    end
    return result
end
local function sources(c,mode)
    if mode==1 then return ns.SourceStatus(c) end
    local a=({"","Quest","Craft","Auction"})[mode]
    local list={}
    for _,r in ipairs(I.candidates(c,nil,a)) do list[#list+1]=display(c,r) end
    return list,"Observed and catalogued gear  •  Check availability and individual requirements.", "No current comparisons. Open Activity to check data coverage."
end
local profiles={Auto="Default weights for your spec",Solo="General questing",Healing="Dungeon and raid healing",Damage="Offensive output",Tank="Threat and mitigation",Mana="Sustain and regeneration",Survival="Stamina and defense",PvP="Player combat"}
local function tuning(c,mode)
    local list={}
    if mode==1 then
        for _,style in ipairs(I.styles) do
            list[#list+1]=row(style,profiles[style],"Scoring",(c.bookStyle or "Auto")==style and "Selected" or "Choose",function()
                c.bookStyle=style;I.invalidate()
            end)
        end
        return list,"Changes apply only to this character. Custom weights take precedence."
    elseif mode==2 then
        list[1]=row("Restore defaults","Clear this character's custom weights. The selected style stays active.","Right-click","Reset",function(mouse)
            if mouse=="RightButton" then c.bookWeights=nil;I.invalidate() end
        end)
        for _,key in ipairs(ns.WeightKeys or {}) do
            local orig=ns.OriginalWeight(c,key) or 0
            local custom=c.bookWeights and c.bookWeights[key]
            local weight=custom or orig
            list[#list+1]=row(ns.StatLabels[key] or key,"Left +0.1   •   Right -0.1   •   Shift for 1   •   Alt resets",custom and "Custom" or "Preset",string.format("%.2f",weight),function(mouse)
                c.bookWeights=c.bookWeights or {}
                if IsAltKeyDown and IsAltKeyDown() then c.bookWeights[key]=nil
                else
                    local n=IsShiftKeyDown and IsShiftKeyDown() and 1 or .1
                    c.bookWeights[key]=math.max(0,math.min(100,weight+(mouse=="RightButton" and -n or n)))
                end
                I.invalidate()
            end)
        end
        return list,"Weights are estimate multipliers for each stat."
    elseif mode==3 then
        local p=G.upgradeProfile(c)
        list[1]=row("Follow active spec",G.talentDetails(c),"Planner",c.follow and "On" or "Off",function()
            c.follow=not c.follow
            if c.follow then c.bookSet=nil end
            I.invalidate()
        end)
        list[2]=row("Equipment plan","Choosing a manual profile leaves automatic planner mode.","Manual plan",G.plan(c).name,go(15))
        list[3]=row("Upgrade profile","Follows the largest committed tree when known.","Profile",p and p.name or "Unknown",go(26))
        list[4]=row("Talent details",G.talentLabel(c,c==J.player()),"Stats","Inspect",go(9))
        return list,"Choosing a custom set also suspends automatic equipment planning."
    end
    return {
        row("Score change","Sum of weighted item stats minus the equipped score. Procs and set bonuses can change the result."),
        row("Coverage","An estimate can rely on partial stats. Check the tooltip and the entire hand combination."),
        row("Percentage","Relative change in the slot's estimated score. Actual DPS and healing can differ."),
        row("Sources","An auction snapshot may expire. Verify requirements, reputation, price and availability.",nil,"Review",go(27)),
        row("Next five levels","Upcoming dungeon items have a separate view.","Upgrades","Soon",go(25,3))
    },"Compare both raw stats and weighted scores before spending gold."
end
local function metrics(c,s)
    local list={}
    if not s then return list end
    local elapsed=math.max(0,J.clock()-s.start)
    local rate=elapsed>=30 and math.floor(s.xp*3600/elapsed) or 0
    local left=math.max(0,(c.xpMax or 0)-(c.xp or 0))
    list[1]=row(s.name or "Session",s.name and "Time observed in this instance" or "Since login or interface reload","Time",J.duration(elapsed))
    list[2]=row(s.xp.." XP gained",left.." XP to next level","XP / hour",rate>0 and rate or "Collecting")
    list[3]=row("Time to level","Estimate using this session's observed pace","Estimated",rate>0 and left>0 and J.duration(left*3600/rate) or "Unknown")
    list[4]=row("Gold change","Net of income, transfers and spending","Net",J.money(s.net))
    list[5]=row("Reals change","Only changes observed in this session","Net",s.reals or "Unknown")
    list[6]=row("Deaths","Observed player deaths","Count",s.deaths)
    return list
end
function I.localTargets(c,d)
    local list,bosses={},{}
    if not d then return list,bosses end
    local matches={}
    for _,r in ipairs(ns.UpgradeRows(c,2)) do matches[r.id]=r end
    for _,b in ipairs(d.bosses) do
        local count=0
        for _,v in ipairs(b.items) do
            local hit=matches[v.id]
            if hit or J.tracked(c,v.id) or (c.bookFav and c.bookFav[v.id]) then
                local r=hit or {name=v.name,id=v.id,quality=v.quality,source="Dungeon",verdict="Saved"}
                local x=display(c,r);x.note=b.name.."   •   "..(r.note or "Tracked target")
                list[#list+1]=x;count=count+1
            end
        end
        bosses[b.name]=count
    end
    return list,bosses
end
local function guide(c,mode)
    local d=J.here(c)
    local s=localRun(c)
    if mode==1 then
        local list=metrics(c,s)
        if not s then list[1]=row("No active dungeon session","Enter an instance on the active character or plan a route below.","Routes","Nearby",go(17,3)) end
        if d then
            local matches=I.localTargets(c,d)
            list[#list+1]=row(d.name,#d.bosses.." loot sources. See bosses for your observed kills.","Comparisons",#matches,go(29,4))
            list[#list+1]=row("Dungeon quests","Review recorded turn-ins and active objectives.","Atlas","View",go(29,3))
        end
        return list,"Visit times include breaks. Only reported encounters count as kills."
    end
    if not d then return {},"Open Loot atlas to browse any instance.","No exact dungeon match for this zone. Try Loot atlas." end
    if mode==3 then
        local list,done,active={},{},{}
        for _,v in ipairs(c.completed or {}) do done[v]=true end
        for _,v in ipairs(c.active or {}) do active[v.id]=v end
        for _,v in ipairs(d.quests or {}) do
            if not v.side or v.side=="Both" or v.side==c.faction then
                local a=active[v.id]
                local state=done[v.id] and "Complete" or (a and (a.done and "Turn in" or "Active")) or "Check start"
                list[#list+1]=row(v.name,d.name.."   •   #"..v.id,v.min and ("Lv "..v.min) or "Quest",state,function()
                    local ok=ns.AddGoal(c,"quest:"..v.id);P.message=ok and "Quest tracked" or "Unable to track"
                end)
            end
        end
        return list,"Click a quest to track it. Availability depends on prerequisites."
    end
    local targets,byBoss=I.localTargets(c,d)
    if mode==4 then return targets,"Matching gear, tracked items and favorites.","No saved targets or matching items in this instance." end
    local list={}
    for _,b in ipairs(d.bosses) do
        local killed=s and s.bosses[b.name]
        local a=row(b.name,#b.items.." drops   •   "..d.name,killed and ("Killed  "..J.duration(killed)) or "Unconfirmed",byBoss[b.name].." to review",function()
            ns.Navigate(16,3,d,b)
        end)
        a.progress=killed and 1 or nil;list[#list+1]=a
    end
    return list,"Select a boss for its loot. Names must match the observed encounter."
end
local function runs(c,mode)
    local s=J.sessions[c]
    if mode==1 then
        local list=metrics(c,s)
        if s then
            list[#list+1]=row("Recent instance visits","Includes partial visits and reloads. Not a lockout counter.","Past hour",J.starts(c))
            list[#list+1]=row("Experience remaining","At the last observed level","Level "..(c.level or "?"),math.max(0,(c.xpMax or 0)-(c.xp or 0)))
        end
        return list,"XP rate requires 30 seconds of observation.","Session metrics are available on the active character."
    end
    local list,stats={},{}
    local function loot(t)
        for _,id in ipairs(t.loot) do
            local v=item(id)
            v.note=t.name.."   •   "..stamp(t.start);v.kind="Encounter";v.value="View"
            v.action=function() I.open(c,v) end
            list[#list+1]=v
        end
    end
    if mode==4 and s and s.run then loot(s.run) end
    for _,t in ipairs(c.visits or {}) do
        if mode==2 then
            list[#list+1]=row(t.name,stamp(t.start).."  •  "..t.xp.." XP  •  "..J.money(t.net).."  •  "..t.deaths.." deaths",t.kills.." kills",J.duration(t.elapsed),function() ns.Expeditions.review(c,t) end)
        elseif mode==3 then
            local g=stats[t.name] or {n=0,xp=0,elapsed=0}
            g.n=g.n+1;g.xp=g.xp+t.xp;g.elapsed=g.elapsed+t.elapsed
            stats[t.name]=g
        else loot(t) end
    end
    for name,t in pairs(stats) do
        local avg=t.xp/t.n
        local left=math.max(0,(c.xpMax or 0)-(c.xp or 0))
        local rate=math.floor(3600*t.xp/math.max(1,t.elapsed))
        local v=row(name,t.n.." visits   •   "..math.floor(avg).." XP per visit  •  "..J.duration(t.elapsed/t.n).." avg",avg>0 and math.ceil(left/avg).." to level" or "No estimate",rate.." XP/h")
        v.rate=rate;list[#list+1]=v
    end
    if mode==3 then table.sort(list,function(a,b) return a.rate>b.rate end) end
    return list,"Last 60 observed visits. Rates include partial visits. Loot uses personal encounter events.","No observations yet for this character."
end
function J.starts(c)
    local n=localRun(c) and 1 or 0
    for _,v in ipairs(c.visits or {}) do if J.clock()-v.start<3600 then n=n+1 end end
    return n
end
local function uses(c,id)
    local found={}
    if J.tracked(c,id) then found[#found+1]="Tracked goal" end
    if c.bookFav and c.bookFav[id] then found[#found+1]="Favorite" end
    for name,set in pairs(c.bookSets or {}) do
        for _,v in pairs(set.items) do if v.id==id then found[#found+1]="Set  •  "..name end end
    end
    local t=c.trade or {}
    for _,book in pairs(t.book or {}) do
        for _,r in ipairs(book.rows) do
            for _,mat in ipairs(r.mats) do
                if mat.id==id then
                    local amount=(t.plan and t.plan[r.key] or 0)*mat.count
                    found[#found+1]=r.name..(amount>0 and ("  ×"..amount.." needed") or " (recipe)")
                end
            end
        end
    end
    return found
end
I.uses=uses
local function vault(c,mode)
    local byID,rows,missing={},{},0
    for _,a in pairs(all()) do
        if not a.bankAt then missing=missing+1 end
        for _,field in ipairs({"bags","bank","gear"}) do
            local where=({bags="Bags",bank="Bank",gear="Worn"})[field]
            local stacks={}
            for _,v in ipairs(a[field] or {}) do
                local rec=stacks[v.id] or {item=v,n=0}
                rec.n=rec.n+(v.count or 1);stacks[v.id]=rec
            end
            for id,m in pairs(stacks) do
                local v=m.item
                local r=byID[id] or item(id,v.name,v.link,v.icon,v.quality)
                r.count=(r.count or 0)+m.n
                r.keywords=(r.keywords or "").." "..(v.name or "").." "..(a.realm or "")
                r.owners=r.owners or {}
                local t=({bags=a.bagAt,bank=a.bankAt,gear=a.gearAt})[field]
                r.owners[#r.owners+1]=a.name.."  •  "..where.."  ×"..m.n.."  •  "..stamp(t)
                r.worn=r.worn or field=="gear";byID[id]=r
            end
        end
    end
    for id,r in pairs(byID) do
        local equip=r.worn or G.read((C_Item or {}).IsEquippableItem or IsEquippableItem,id)
        local reason=(mode==4 or mode==2) and uses(c,id) or {}
        local useful=#reason>0
        local material=false
        for _,s in ipairs(reason) do if s:find("needed",1,true) or s:find("(recipe)",1,true) then material=true end end
        if mode==1 or mode==2 and material or mode==3 and equip or mode==4 and useful then
            table.sort(r.owners)
            r.note=reason[1] or r.owners[1]
            r.kind=#r.owners.." locations";r.value="×"..r.count
            r.extra=table.concat(r.owners,"\n").."\n"..table.concat(reason,"\n")
            r.action=function() I.open(c,r) end
            rows[#rows+1]=r
        end
    end
    table.sort(rows,function(a,b) return a.name<b.name end)
    return rows,#rows.." items  •  "..missing.." banks unscanned. Hover for owners and scan times.","No matches. Uses include saved sets, goals and recorded recipes."
end
local function attention(c,mode)
    if mode==4 then return J.notices,"Local history for this session only.","No notices yet." end
    local now=J.clock()
    local rows={}
    for key,a in pairs(all()) do
        local function add(name,note,kind,val,tab,m,by)
            local r=row(name,note,kind,val,function() ns.VisitCharacter(key,tab,m) end)
            r.by=by or math.huge
            rows[#rows+1]=r
        end
        local t=a.trade or {}
        if mode<=2 then
            for _,v in ipairs(t.mail and t.mail.rows or {}) do
                local left=v.expires-now
                if (v.money>0 or #v.items>0 or mode==2) and (mode==2 or left<172800) then
                    add(a.name.."  •  Mail",#v.items.." stacks  •  "..J.money(v.money).."  •  Checked "..stamp(t.mail.at),v.cod>0 and "COD" or "Mailbox",left<=0 and "Recheck" or J.duration(left),22,1,v.expires)
                end
            end
        end
        if mode==1 then
            if not a.bankAt then add(a.name,"Visit a personal banker to record stored items.","Personal bank","Unscanned",3,2) end
            if a.durability and a.durability<.3 then add(a.name,"Lowest observed equipped durability.","Repair",math.floor(a.durability*100).."%",14) end
            if (J.free(a) or 99)<5 then add(a.name,"General bag capacity excludes the keyring.","Bags",J.free(a).." free",3,1) end
            for _,v in ipairs(t.auctions and t.auctions.rows or {}) do
                if v.sold or (v.expires and v.expires<=now) then add(a.name,"Last auction record is sold or expired.","My auctions","Recheck",22,2);break end
            end
        elseif mode==3 then
            local rested=a.stats and a.stats["Rested XP"]
            add(a.name,"Seen "..stamp(a.updated).."  •  Bank "..stamp(a.bankAt),rested and rested.." rested XP" or "Rested unknown",J.free(a) and J.free(a).." free" or "Unscanned",1)
        end
    end
    table.sort(rows,function(a,b) if a.by~=b.by then return a.by<b.by end return a.name<b.name end)
    return rows,"Saved observations only. Visit the character and service for current information.","No reminders from scanned records."
end
local function shopping(c,mode)
    local rows,seen,prices,total={},{},{},0
    local balance=c.reals
    for _,plan in ipairs(ns.BisData[c.class] or {}) do
        for _,target in pairs(plan.items) do
            local function add(v) if v.cost and v.cost>0 then prices[v.id]=v end end
            add(target)
            for _,v in ipairs(target.alternates or {}) do add(v) end
        end
    end
    if mode==4 then
        local days=c.history and c.history.days or {}
        for i=#days,1,-1 do
            local d=days[i]
            if d.last.reals then rows[#rows+1]=row(d.date,"Observed daily balance change","Net "..string.format("%+d",d.last.reals-(d.opening.reals or d.last.reals)),d.last.reals.." Reals") end
        end
        return rows,"Net changes include spending. No activity is inferred between scans."
    end
    for id,v in pairs(prices) do
        local pinned=J.tracked(c,id)
        local owned=G.inventory(c).quantities[id]
        if pinned and not owned then total=total+v.cost end
        if (mode==1 and pinned) or (mode==2 and not owned and balance and balance>=v.cost) or mode==3 then
            local r=item(id,v.name)
            r.note=v.source or "Verify cost and vendor"
            r.kind=v.cost.." Reals";r.cost=v.cost
            r.value=owned and "Owned" or (not balance and "Unknown" or balance>=v.cost and "Affordable" or "Need "..(v.cost-balance))
            r.progress=balance and math.min(1,balance/v.cost)
            r.action=function() I.track(c,r) end;rows[#rows+1]=r
        end
    end
    table.sort(rows,function(a,b) return a.cost<b.cost end)
    return rows,"Planned "..total.." Reals   •   "..(balance and math.max(0,total-balance).." short" or "Balance unknown").."   •   Click to toggle tracking.","Use All prices to track class plan purchases."
end
local function preferences(c,mode)
    local rows,o={},J.opts()
    local function toggle(k,name,note,default,reverse)
        local selected=J.setting(k,default)
        local positive=selected
        if reverse then positive=not selected end
        rows[#rows+1]=row(name,note,"Account",positive and "On" or "Off",function()
            o[k]=not selected;ns.ApplyOptions()
        end)
    end
    if mode==1 then
        toggle("companion","Dungeon companion","Show the movable tracker in a dungeon or raid.",true)
        toggle("compact","Compact window","Use a smaller window on this installation.",false)
        toggle("large","Larger text","Increase text size. Some long descriptions may truncate.",false)
        toggle("lock","Lock position","Prevent dragging the dashboard and tracker.",false)
        toggle("contrast","High contrast","Use brighter secondary text and high-contrast labels.",false)
        toggle("tooltips","Inventory tooltip","Include known holdings and goals on item tooltips.",true)
        toggle("quiet","Hide tracker in combat","Alerts are always deferred until out of combat.",true)
        rows[#rows+1]=row("Window opacity","Cycle 100%, 90% or 80% opacity.","Account",math.floor((o.opacity or 1)*100).."%",function()
            o.opacity=o.opacity==.9 and .8 or o.opacity==.8 and 1 or .9;ns.ApplyOptions()
        end)
        toggle("remember","Restore page","Return to the last visited page after login.",false)
    elseif mode==2 then
        rows[1]=row("Delivery","Click to cycle Toast, Chat, Journal and Off. Chat is local only.","Account",o.notices or "Toast",function()
            o.notices=({Toast="Chat",Chat="Journal",Journal="Off",Off="Toast"})[o.notices or "Toast"]
        end)
        toggle("sound","Sound","Optional chime on notifications.",false)
        toggle("repeatAlerts","Repeat reminders","Off limits each unique reminder to once per session.",false)
        for _,k in ipairs(J.types) do toggle("mute"..k,k,"Toggle "..k:lower().." notifications.",false,true) end
    elseif mode==3 then
        toggle("hideDone","Hide completed goals","Keep completed goals saved.",false)
        toggle("hideOwned","Hide owned loot","Affects the dungeon atlas drop list.",false)
        toggle("onlyMine","Only suggested loot","Limit the dungeon drop list to current comparisons.",false)
        toggle("onlyTracked","Only tracked loot","Limit the dungeon drop list to tracked items and favorites.",false)
        toggle("minGear","Hide cosmetic or non-gear entries","Hide unequippable items on the Inventory grid.",false)
        rows[#rows+1]=row("Reset slot filters","Clear this character's saved finder choices.","Character","Reset",function() c.finder=nil end)
    else
        rows={
            row("Start here","Find upgrades shows the best comparison per slot. Click a card to narrow results.","Gear","Open",go(26)),
            row("Keep or replace","Select a result for its score, tradeoffs, sources and enchants.","Gear","Scoring",go(28,4)),
            row("Keep a shortlist","Right-click a result for actions. Alt-click to track. Pin what you want.","Items","Favorites",go(37)),
            row("Discover prices","Run your own equipment searches at the auction house. Check coverage in Sources.","Gear","Sources",go(27)),
            row("Character plans","Follow your active tree, or use a manual gearing plan.","Role","Profile",go(28,3)),
            row("Account basics","See commands, navigation and more help.","Help","Open",go(13)),
            row("Language","Change the language of common controls.","Settings","Open",go(24,1)),
            row("Troubleshooting","Check all screens outside combat. /faberrors prints session errors.","Checks","Run",function() ns.CheckUI() end)
        }
    end
    return rows,"Click a row to change its setting. Preferences are saved locally."
end
local function comparison(c,mode)
    local r=I.detail
    if not r then return {},"Choose a result to compare.","Open Slot finder and click a piece of gear." end
    if mode==3 then return ns.EnchantRows(c,r.slot) end
    if mode==4 then return find(c,2,r.slot) end
    local rows={}
    if mode==2 then
        local seen={}
        if r.questID then rows[1]=row("Quest guide","Review requirements, steps and any known locations.","Quest #"..r.questID,"Open",function() ns.Guide.open(c,r.questID) end) end
        for _,v in ipairs(I.candidates(c,r.slot)) do
            if v.id==r.id then
                local key=(v.source or "")..(v.note or "")
                if not seen[key] then rows[#rows+1]=display(c,v);seen[key]=true end
            end
        end
        for _,d in ipairs(ns.LootData or {}) do
            for _,b in ipairs(d.bosses) do
                for _,v in ipairs(b.items) do
                    if r.id==v.id then rows[#rows+1]=row(d.name,b.name,"Loot atlas","Open",function() ns.Navigate(16,3,d,b) end) end
                end
            end
        end
        return rows,"Observed or known sources only. Availability can change.","No additional source recorded for this item."
    end
    local replacing,state,equipped=I.replacement(c,r)
    local x=item(r.id,r.name,r.link,r.icon,r.quality)
    x.note,x.verdict=I.acquisition(c,r,r.note or G.location(c,r.id))
    x.extra=r.extra;x.kind=r.source or "Selected";x.value=x.verdict or "Inspect"
    x.action=function(mouse)
        if mouse=="RightButton" and ns.Loadouts and G.labels[r.slot] then
            ns.Loadouts.add(c,r,r.slot)
        else ns.ItemMenu(c,r) end
    end
    rows[1]=x
    local w=row("Replacing  •  "..replacing,"Select for other items in this slot.",G.labels[r.slot],state,go(35,4))
    if equipped then w.link=equipped.link;w.icon=equipped.icon end
    rows[2]=w
    local gain=row("Estimated score change",r.score and string.format("Worn %s     Candidate %.2f",r.oldScore and string.format("%.2f",r.oldScore) or "unknown",r.score) or "Compare manually using both tooltips.",
        r.percent and G.formatGain(r.percent).."% score" or "Partial data",r.gain and G.formatGain(r.gain) or "Review",go(28))
    gain.verdict=x.verdict;rows[3]=gain
    local dif=r.delta or G.delta(equipped,r)
    rows[4]=row("Why this score?",dif,"Item stats","Breakdown",function() ns.GearReasons.open(c,r) end);rows[4].extra=r.extra
    rows[5]=row("Track this item","Shows in My goals and in relevant dungeon views.","Wishlist",J.tracked(c,r.id) and "Untrack" or "Track",function() I.track(c,r) end)
    rows[6]=row("Favorite","Keep in your shortlist independently of goals.","Favorites",c.bookFav and c.bookFav[r.id] and "Remove" or "Save",function() I.saved(c,r) end)
    rows[7]=row("Where to get it",r.note or "Check the available sources and price snapshots.","Sources","Open",go(35,2))
    if r.questID then rows[7]=row("Open quest guide",x.note,"Quest #"..r.questID,"Review",function() ns.Guide.open(c,r.questID) end) end
    rows[8]=row("Enchants",r.slot and G.labels[r.slot] or "Check level and item eligibility.","Enhancements","Open",go(35,3))
    return rows,r.slot and "Right-click the candidate row to try it in Loadout lab. Scores are estimates." or "Check restrictions, procs and both hands."
end
local function nextSteps(c,mode)
    if mode==2 then return find(c,1) end
    local list={}
    if mode==3 then
        local counts={}
        for _,r in ipairs(ns.UpgradeRows(c,2)) do
            local v=G.sources()[r.id]
            if v then local d=v.dungeon;counts[d]=(counts[d] or 0)+1 end
        end
        local done={}
        for _,id in ipairs(c.completed or {}) do done[id]=true end
        for d,n in pairs(counts) do
            local quests=0
            for _,v in ipairs(d.quests or {}) do if not done[v.id] and (not v.side or v.side=="Both" or v.side==c.faction) then quests=quests+1 end end
            local v=row(d.name,quests.." related quests without recorded turn-in",d.min.." - "..d.max,n.." items",go(16,2,d))
            v.rating=n+math.min(quests,4)*.25+(d==J.here(c) and 1000 or 0)
            list[#list+1]=v
        end
        table.sort(list,function(a,b) return a.rating>b.rating end)
        return list,"Current instance first, then equipment comparisons and related quests."
    elseif mode==4 then
        for _,v in ipairs(c.active or {}) do
            if v.done then list[#list+1]=row(v.title,"Quest #"..v.id,"Ready","Turn in",function() ns.AddGoal(c,"quest:"..v.id);P.message="Quest tracked" end) end
        end
        return list,"Click to track a turn-in.","No completed active quests recorded."
    end
    local best=I.best(c)
    for _,slot in ipairs(G.slots) do
        if best[slot] then list[#list+1]=best[slot] end
    end
    sort(list,"Biggest gain")
    local action={}
    local d=J.here(c)
    if d then
        local targets=I.localTargets(c,d)
        action[1]=row(d.name,"Review current targets, kills and dungeon quests.","Here now",#targets.." items",go(29,4))
    end
    for i=1,math.min(3,#list) do action[#action+1]=display(c,list[i]) end
    if #list==0 then action[#action+1]=row("Compare gear","No estimated gains yet. Review candidates or choose a slot.","Finder","Browse",go(26,2)) end
    local done=0;for _,v in ipairs(c.active or {}) do if v.done then done=done+1 end end
    if done>0 then action[#action+1]=row("Ready to turn in","Review completed quest objectives.","Quest log",done.." ready",go(36,4)) end
    local soon=ns.UpgradeRows(c,3)
    if #soon>0 then action[#action+1]=row("Up next",soon[1].name.."  •  "..soon[1].note,"Next five levels",#soon.." items",go(25,3)) end
    local notes=attention(c,1)
    if #notes>0 then action[#action+1]=row("Account reminders",notes[1].name.."  •  "..notes[1].note,"Attention",#notes.." records",go(32)) end
    action[#action+1]=row("Quests for gear","Find active-build upgrades, prerequisites and mapped objectives.","Quest guide","Browse",go(38,3))
    action[#action+1]=row("Plan your next run","Rank nearby dungeons by useful drops and related quests.","Nearby","Open",go(36,3))
    return action,"Top comparisons use recorded gear. Check the full tooltips."
end
local function favorites(c,mode)
    local list={}
    if mode<3 then
        local data=mode==1 and c.bookFav or I.recent[c]
        if mode==1 then data=c.bookFav end
        for _,v in pairs(data or {}) do
            local r=v
            if mode==1 then
                for _,candidate in ipairs(I.candidates(c)) do if candidate.id==v.id then r=candidate;break end end
            end
            local b=display(c,r);b.note=b.note~="" and b.note or G.location(c,r.id)
            list[#list+1]=b
        end
        if mode==1 then table.sort(list,function(a,b) return a.name<b.name end) end
    elseif mode==3 then
        for key,v in pairs(all()) do
            list[#list+1]=row(v.name,"Left to visit. Right to toggle favorite.",v.class,v.favorite and "Favorite" or "Save",function(mouse)
                if mouse=="RightButton" then v.favorite=not v.favorite else ns.VisitCharacter(key,1) end
            end)
        end
    else
        for k,v in pairs(J.opts().stars or {}) do
            if v and ns.PageName(k) then list[#list+1]=row(ns.PageName(k),"Saved shortcut","Favorite","Open",go(k)) end
        end
    end
    return list,"Recent items last for this session. Favorites persist locally.","Use a result's action menu or save a page from its heading."
end
I.views={find,sources,tuning,guide,runs,vault,attention,shopping,preferences,comparison,nextSteps,favorites}
function I.rows(c,tab,mode) return I.views[tab-25](c,mode) end
function I.journal(c)
    local d=J.here(c)
    if d then return d.name,#I.localTargets(c,d).." targets here",29,4 end
    local free=J.free(c)
    if free and free<5 then return "Free bag space",free.." slots left",3,1 end
    if not c.bankAt then return "Bank unscanned","Visit a banker",32,1 end
    return "Next steps","Review",36,1
end
