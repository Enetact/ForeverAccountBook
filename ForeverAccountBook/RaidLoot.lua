-- A personal ledger, independent of loot windows, rolls and the character's
-- permanent equipment plans. Only an explicit win note changes the allowance.
local _,ns=...
local R,G,J=ns.RaidNight,ns.Gear,ns.Journey
local maxWishes,maxEvents=24,60
local nextRule={Main="Off-spec",["Off-spec"]="Exempt",Exempt="Main"}
local browse=setmetatable({},{__mode="k"})
local function ledger(n)
    return n and n.loot or {wishes={},events={}}
end
local function commit(n,l)
    n.loot=l
    R.changed()
end
local function tell(text)
    R.message=text
    R.changed()
end
local function find(list,id)
    for i,x in ipairs(list) do if x.id==id then return x,i end end
end
local function total(l)
    local all,spent=0,0
    for _,e in ipairs(l.events) do
        if not e.held then
            all=all+1
            if e.rule=="Main" then spent=spent+1 end
        end
    end
    return all,spent
end
function R.winCount(n)
    local all=total(ledger(n))
    return all
end
function R.allowance(n)
    local l=ledger(n)
    if l.limit then
        local _,spent=total(l)
        return math.max(0,l.limit-spent)
    end
end
local function selectItem(n,l,id)
    local wish=find(l.wishes,id)
    l.id=id;l.rule=wish and wish.rule or "Main"
    l.reserved=wish and wish.reserved or nil
    l.otherSlot=nil
    n.loot=l
end
function R.lootInput(c,n,text)
    local msg="Use /fabook raid item followed by an item ID or a single item link."
    if not c or not n or n.closed or R.paused() or c~=J.player() or R.active(c)~=n then
        return nil,"Choose your active raid night outside combat."
    end
    if issecretvalue and issecretvalue(text) or type(text)~="string" or #text>1024 then return nil,msg end
    local s=text:match("^%s*(.-)%s*$"):gsub("^|c%x%x%x%x%x%x%x%x",""):gsub("|r$","")
    -- Retain only the numeric identity. Never store chat text, colors or link names.
    local raw=s:match("^#?(%d+)$") or s:match("^item:(%d+)$") or
        s:match("^|Hitem:(%d+):[^|]*|h%[[^|]+%]|h$") or s:match("^|Hitem:(%d+)|h%[[^|]+%]|h$")
    local id=tonumber(raw)
    if not id or id<1 or id>2147483647 then return nil,msg end
    selectItem(n,ledger(n),id)
    return true
end

local function item(id)
    local v=ns.CatalogByID and ns.CatalogByID(id)
    local atlas=G.sources()[id]
    return v or atlas and atlas.item or {id=id}
end
local function name(id)
    local v=item(id)
    return v.name or G.title(v)
end
local function attach(r,id)
    local v=item(id)
    r.id=id;r.quality=v.quality;r.icon=v.icon or G.icon(id);r.link="item:"..id
    return r
end
local function sources(d)
    local map,order={},{}
    for _,b in ipairs(d and d.bosses or {}) do
        for _,v in ipairs(b.items or {}) do
            local list=map[v.id]
            if not list then
                list={};map[v.id]=list;order[#order+1]=v.id
            end
            if list[#list]~=b then list[#list+1]=b end
        end
    end
    return map,order
end
local function sourceText(c,n,list)
    if not list then return "Source unconfirmed here" end
    local b=list[1]
    local label=b.extra and "Extra source" or R.status(c,n,b.name)
    return b.name.."  •  "..label..(#list>1 and ("  +"..(#list-1).." more") or "")
end
local function ruleText(v)
    return v.rule..(v.reserved and "  •  SR" or "")
end
local function choose(c,n,l,id)
    return function()
        selectItem(n,l,id)
        R.go(c,3)
        return true
    end
end
local function toggleWish(n,l,id)
    local _,i=find(l.wishes,id)
    if i then
        table.remove(l.wishes,i)
    elseif #l.wishes<maxWishes then
        l.wishes[#l.wishes+1]={id=id,rule=l.id==id and l.rule or "Main",reserved=l.id==id and l.reserved or nil}
    else
        tell("Remove a wish first. This night has 24 pins.")
        return
    end
    commit(n,l)
end
local function wishlist(c,n,l)
    local d=R.wing(n)
    local map,order=sources(d)
    local rows,seen={},{}
    local focus=d and browse[n]
    local function scope(b)
        return function() browse[n]=b;R.go(c,4);return true end
    end
    if d then
        rows[1]=R.row(focus and "All wishes and drops" or "Browse by source",
            focus and "Back to priorities, personal receipts and the full atlas." or "Pick a boss or another loot source.",
            d.name,focus and "Back" or "Choose",scope(not focus or nil),134269)
        if focus==true then
            for _,boss in ipairs(d.bosses) do
                rows[#rows+1]=R.row(boss.name,"Show only this source.",boss.extra and "Extra" or R.status(c,n,boss.name),
                    #(boss.items or {}).." items",scope(boss),133741)
            end
            return rows,"Select a source. Unknown means no confirmed kill or personal clear note."
        elseif focus then
            rows[2]=R.row(focus.name,"Select a different source.","Source","Change",scope(true),133741)
            order={}
            for _,v in ipairs(focus.items or {}) do order[#order+1]=v.id end
        end
    end
    local function add(id,tag,note,extra)
        if seen[id] then return end
        if focus then
            local match=false
            for _,b in ipairs(map[id] or {}) do if b==focus then match=true end end
            if not match then return end
        end
        seen[id]=true
        local focus=choose(c,n,l,id)
        local r=R.row(name(id),note,tag,"Consider",function(mouse)
            if mouse=="RightButton" then toggleWish(n,l,id) else return focus() end
        end,nil,extra.."\nClick to review. Right-click to pin or unpin for tonight.")
        if tag:sub(1,1)=="#" then r.accent="f0c989" end
        rows[#rows+1]=attach(r,id)
    end
    for i,w in ipairs(l.wishes) do
        add(w.id,"#"..i.."  •  "..ruleText(w),sourceText(c,n,map[w.id]),"Personal priority "..i)
    end
    -- A receipt gives a way to find an item, never a reason to count a win.
    local receipts=R.receipts and R.receipts(c,n) or n.receipts or {}
    for i=#receipts,1,-1 do
        local id=receipts[i].id
        if id then add(id,"Receipt",sourceText(c,n,map[id]),"Personal receipt. Check the actual award rules.") end
    end
    local plan=G.plan(c)
    local planned=G.compare(c,plan).targets
    local p,auto=G.upgradeProfile(c)
    local active=auto and p~=plan and G.compare(c,p).targets
    local function offer(id,tag)
        local b=focus or map[id][1]
        local v=item(id)
        local where=b.name..(#map[id]>1 and ("  +"..(#map[id]-1)) or "")
        local note=where.."  •  "..(type(v.slot)=="string" and v.slot or G.labels[v.slot] or "Atlas")
        add(id,tag,note,d.name.."  •  "..G.location(c,id).."\nAtlas entry. Check level and class requirements.")
    end
    for _,id in ipairs(order) do
        local tag=J.tracked(c,id) and "Goal" or (c.bookFav or {})[id] and "Favorite" or
            planned[id]==true and "Plan" or active and active[id]==true and "Active spec"
        if tag then offer(id,tag) end
    end
    for _,id in ipairs(order) do offer(id,"Atlas") end
    rows[#rows+1]=R.row("Choose by ID or item link","Enter a number or link below, or use /fabook raid item 278210.",
        #l.wishes.." / "..maxWishes.." pinned","Enter",function() R.edit("item") end,133741)
    return rows,"Click to consider. Right-click toggles a pin for tonight."
end

-- Corrections reference a unique entry, even when two identical items were
-- received. An old action cannot remove another copy after the list changes.
local function taskKey(e) return "loot:"..e.uid end
local function remove(n,l,e)
    for i,v in ipairs(l.events) do
        if e==v then
            table.remove(l.events,i)
            if not e.held then R.removeSuggestion(n,taskKey(e)) end
            commit(n,l)
            return
        end
    end
end
local function record(n,l,held)
    if #l.events>=maxEvents then
        tell("This night has 60 notes. Undo a note to make room.")
        return
    end
    l.serial=(l.serial or 0)+1
    local e={id=l.id,uid=l.serial,at=J.clock(),held=held,rule=l.rule,reserved=l.reserved}
    l.events[#l.events+1]=e
    if not held then
        local v=item(e.id)
        local slot=G.labels[v.slot]
        local label=slot and ("Review "..slot:lower().." gear") or "Review loot"
        local t=R.task(n,taskKey(e),label,name(e.id).."  •  Check inventory, saved sets and enchant options.","Town")
        if not t then R.message="Win recorded. No room in the departure list." end
    end
    commit(n,l)
end
local function history(rows,n,l)
    for i=#l.events,1,-1 do
        local e=l.events[i]
        local stamp=date("%H:%M",e.at).."  •  #"..e.uid
        local note=e.held and "Preference only. Click to undo." or "Click to change the rule. Use Undo below to remove this win."
        local r=R.row(name(e.id),note,stamp,e.held and "Saved win" or ruleText(e),function()
            if e.held then remove(n,l,e)
            else e.rule=nextRule[e.rule];commit(n,l) end
        end)
        r.eventUID=e.uid
        rows[#rows+1]=attach(r,e.id)
        if not e.held then
            rows[#rows+1]=R.row("Undo win #"..e.uid,name(e.id),"Win note","Remove",function()
                remove(n,l,e)
            end,132307)
        end
    end
end
local function loot(c,n,l)
    local rows={}
    local function add(...)
        local r=R.row(...)
        rows[#rows+1]=r
        return r
    end
    local id=l.id
    local map=sources(R.wing(n))
    local _,spent=total(l)
    local left=R.allowance(n)
    local function page(mode) return function() R.go(c,mode);return true end end
    if id then
        attach(add(name(id),sourceText(c,n,map[id]).."  •  "..G.location(c,id),"Candidate","Compare",page(5)),id)
    else
        add("Choose a drop","Browse this raid, personal receipts and tonight's pins.","Wishlist","Open",page(4),133741)
    end
    add("Main-spec limit",spent.." counted  •  Click +1, right-click −1. Off after 10.",
        l.limit and ("Limit "..l.limit) or "Personal rule",left and (left.." left") or "No limit",function(mouse)
        local nextLimit=((l.limit or 0)+(mouse=="RightButton" and -1 or 1))%11
        l.limit=nextLimit>0 and nextLimit or nil
        commit(n,l)
    end,133639)
    if id then
        local wish,index=find(l.wishes,id)
        local function label()
            if wish then wish.rule=l.rule;wish.reserved=l.reserved end
            commit(n,l)
        end
        local effect=l.rule~="Main" and "Does not count against your main-spec limit." or
            not left and "No limit tracked." or left==0 and "This exceeds your personal limit." or
            left==1 and "This would use your last main-spec win." or ((left-1).." main-spec wins would remain.")
        add("Rule for this item","Cycle main, off-spec or exempt. Earlier wins stay unchanged.",
            "Next note",ruleText(l),function() l.rule=nextRule[l.rule];label() end,134939)
        local last=l.events[#l.events]
        local duplicate=last and last.id==id and not last.held
        local seq=l.serial
        local win=add(duplicate and "Record another copy" or "Record a win",effect,"Personal note",duplicate and "Add copy" or "Record",
            function() if l.serial==seq and l.id==id then record(n,l) end end,132272)
        win.accent=l.rule=="Main" and left and left<=1 and "f0c989" or "6ee0c6"
        add("Save my win","Mark a preference to hold out. No pass or roll is sent.","Preference","Hold",function()
            if l.serial==seq and l.id==id then record(n,l,true) end
        end,134376)
        local shown=0
        for i,w in ipairs(l.wishes) do
            if w.id~=id and shown<2 then
                local note=sourceText(c,n,map[w.id]).."  •  "..ruleText(w)
                attach(add(name(w.id),note,"Other wish #"..i,"Consider",choose(c,n,l,w.id)),w.id).accent="f0c989"
                shown=shown+1
            end
        end
        add(wish and "Unpin this wish" or "Pin for tonight",name(id),"Wishlist",index and ("Remove #"..index) or "Add",
            function() toggleWish(n,l,id) end,133741)
        if index and index>1 then
            add("Raise priority","Move this wish up one place. Right-click to put it first.","Rank #"..index,"Move up",function(mouse)
                if l.wishes[index]==wish then
                    table.remove(l.wishes,index)
                    table.insert(l.wishes,mouse=="RightButton" and 1 or index-1,wish)
                    commit(n,l)
                end
            end,134269)
        end
        add("Personal soft reserve","Private SR label. Main wins still count. Pin to remember.",
            "Candidate",l.reserved and "SR on" or "SR off",function() l.reserved=not l.reserved or nil;label() end,133639)
        add("Change candidate","Open Wishlist or enter an item ID or link below.",
            #l.wishes.." pinned","Browse",page(4),133741)
    end
    history(rows,n,l)
    return rows,"Personal notes only. Review, correct or undo recorded wins below."
end

-- Reuse the real evaluator for the same equipment slot in both builds. The
-- trace carries the alternate profile without replacing the active gear plan.
local function profiles(c,l)
    local p,auto=G.upgradeProfile(c)
    if not p then return end
    local saved,_,all=G.profile(c)
    local others,pick={},1
    for _,v in ipairs(all) do
        if v.name~=p.name and v.phase==p.phase then
            others[#others+1]=v
            if v.name==l.alt or not l.alt and saved.name==v.name then pick=#others end
        end
    end
    return p,auto,others[pick],others[pick%math.max(1,#others)+1]
end
local function score(c,id,p,slot,source)
    if not (c.gear and slot and p and source) then return end
    local rows=ns.UpgradeRows(c,5,slot,source,nil,{preview=p})
    return find(rows,id)
end
local function compare(c,n,l)
    local rows={}
    local function add(...)
        local r=R.row(...)
        rows[#rows+1]=r
        return r
    end
    local id=l.id
    local function back() R.go(c,3);return true end
    if not id then
        add("Choose an item","Select a drop in Wishlist or enter /fabook raid item with an ID.","Wishlist","Open",
            function() R.go(c,4);return true end,133741)
        return rows,"Choose a candidate for a read-only comparison."
    end
    local v=item(id)
    local slot=G.labels[v.slot] and v.slot
    local paired=slot==11 or slot==13
    if paired and l.otherSlot then slot=slot+1 end
    local p,auto,alt,other=profiles(c,l)
    local inv=G.inventory(c)
    local worn=inv.worn[slot]
    local source=v.source or (G.sources()[id] and "Raid")
    local plan=G.compare(c,G.plan(c)).targets[id]
    local goal=plan==true and "Plan target" or plan and "Alternate target" or J.tracked(c,id) and "Goal" or "Candidate"
    attach(add(name(id),goal.."  •  "..G.location(c,id).."  •  Click to return to the decision.",G.labels[slot] or "Unknown slot","Loot",back),id)
    local function rating(build,side,cycle)
        if not build then return end
        local r=score(c,id,build,slot,source)
        local gain=r and r.gain
        local valid=gain and (r.verdict=="Upgrade" or r.verdict=="Downgrade" or r.verdict=="Sidegrade")
        local note=r and r.delta or "Check level, eligibility, source and equipment scan."
        local result=valid and (G.formatGain(gain).." pts") or "Check item"
        local x=add(build.name.."  •  "..build.phase,note,side,result,cycle,135932,r and r.extra or note)
        x.gain=valid and gain or nil;x.verdict=valid and r.verdict or "Compare"
        x.accent=valid and (gain>0 and "6ee0c6" or gain<0 and "ff9c87" or "91cafe") or "adbfcb"
        x.profile=build.name
        return r
    end
    local measured=rating(p,auto and (J.player()==c and "Active" or "Saved") or "Plan")
    rating(alt,"Click to cycle",function() l.alt=other.name;commit(n,l) end)
    if not p then add("No build available","Check class and talent information.","Scoring","Unavailable",nil,135932) end
    local current=not c.gear and "Unscanned" or worn and G.title(worn) or slot and "Empty slot" or "Unknown slot"
    local detail=measured and measured.replaces or current
    local e=G.enchant(worn)
    local existing=e and (e==0 and "Unenchanted" or ("Effect #"..e)) or "Check enchant"
    local wornRow=add("Currently worn",detail.."  •  "..existing,G.labels[slot] or "Unknown",paired and "Swap slot" or "Equipment",
        function()
            if paired then l.otherSlot=not l.otherSlot or nil;commit(n,l)
            else ns.Navigate(14) end
        end,132637)
    if worn then attach(wornRow,worn.id);wornRow.link=worn.link or wornRow.link end
    local q=inv.quantities[id] or {}
    local function count(k) return c[k] and (q[k] or 0) or "?" end
    add("Inventory","Equipped "..count("gear").."  •  Bags "..count("bags").."  •  Last bank "..count("bank"),
        "Saved scans","Inspect",function() ns.Pack.open(c,id) end,133633)
    local sets={}
    for key,set in pairs(c.bookSets or {}) do
        local equipped,after,displaced=0,0,false
        for _,s in ipairs(G.slots) do
            local old=inv.worn[s]
            local goal=set.items and set.items[s]
            if goal then
                local wearing=old and old.id==goal.id
                local removed=s==slot or s==17 and v.twoHand
                if wearing then equipped=equipped+1 end
                if s==slot and goal.id==id or not removed and wearing then after=after+1
                elseif wearing then displaced=true end
            end
        end
        if displaced then
            sets[#sets+1]={key=key,equipped=equipped,after=after}
        end
    end
    table.sort(sets,function(a,b) return a.key<b.key end)
    add("Saved set check",#sets>0 and sets[1].key or (slot and c.gear and "No known conflict. Check set bonuses in the game." or "Scan gear and check the item slot."),
        "Worn in sets",tostring(#sets),nil,132637,"Saved outfits using a displaced item. Scores exclude procs and set bonuses.")
    for _,s in ipairs(sets) do
        local min=l.keep and l.keep[s.key]
        local warning=min and s.after<min
        local note=s.equipped.." to "..s.after.." matching slots. Click to cycle a personal minimum."
        local r=add(s.key,note,warning and "Below minimum" or "Personal tag",min and ("Keep "..min) or "Set minimum",function()
            l.keep=l.keep or {}
            for key in pairs(l.keep) do if not c.bookSets[key] then l.keep[key]=nil end end
            local target=min and min-1 or s.equipped
            l.keep[s.key]=target>0 and target or nil
            commit(n,l)
        end,132637,note.."\nCounts exact saved outfit slots. These are personal tags, not game set bonuses.")
        r.accent=warning and "f0c989" or "91cafe"
    end
    if measured and ns.EnchantRows then
        local candidate={id=id,slot=slot,name=name(id)}
        local choices=ns.EnchantRows(c,slot,{candidate},true)
        local offered={}
        for _,x in ipairs(choices) do
            local kind=x.id and "Item" or "Service"
            if not offered[kind] then
                local quote,status
                if x.id and ns.MarketQuote then quote,status=ns.MarketQuote(c,x.id,1,J.clock()) end
                local price=quote and J.money(quote) or x.id and (status or "Unpriced") or "Ask enchanter"
                add(x.enhancement,x.effect.."  •  "..x.provider,kind,price,x.id and function() ns.MarketOpen(c,x.id) end or nil,
                    x.icon or 136244,x.extra.."\nActive profile. A price is for one replacement item only.")
                offered[kind]=true
            end
        end
    end
    local d=R.wing(n)
    local map=sources(d)
    for _,b in ipairs(map[id] or {}) do
        add(b.name,d.name.."  •  Entrance view if no floor is known.",b.extra and "Extra" or R.status(c,n,b.name),
            "Map",function() ns.DungeonMap.open(c,d,b) end,134269)
    end
    add("Item history","Check personal receipts for this item. A receipt alone does not spend a win.",
        "Personal","Inspect",function() ns.Encounters.item(c,id) end,133741)
    add("Item memories","Open your museum for this item. Choose a receipt if copies are ambiguous.",
        "Private","Museum",function() R.itemStory(c,n,id) end,134939)
    return rows,"Estimated points exclude procs and set bonuses. Click the alternate build to cycle."
end
function R.lootRows(c,n,mode)
    if not c or not n then return {},"Start a raid night first." end
    local render=mode==4 and wishlist or mode==5 and compare or loot
    local rows,hint=render(c,n,ledger(n))
    for _,r in ipairs(rows) do
        local run=r.action
        if run then
            r.action=function(mouse)
                if ns.checking or R.paused() or n.closed or c~=J.player() or R.active(c)~=n then return end
                return run(mouse)
            end
        end
    end
    return rows,hint
end
