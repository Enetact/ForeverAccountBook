-- Virtual 17-slot drafts. No inventory, equipment, talent or active plan changes.
local _,ns=...
local G,I,P=ns.Gear,ns.Insights,ns.Planner
local L={}
ns.Loadouts=L
local previous=setmetatable({},{__mode="k"})
local empty={slot=1,items={}}
local pair={[11]=12,[12]=11,[13]=14,[14]=13}
local function state(c) return c and c.labDraft or empty end
local function row(name,note,kind,value,action,extra,icon)
    return {name=name,note=note,kind=kind,value=value,action=action,extra=extra,icon=icon or 132637}
end
local function visit(t,m) return function() ns.Navigate(t,m) end end
local function refresh() if ns.Changed then ns.Changed() end end
local function fail(msg) P.message=msg;refresh();return nil,msg end
local function clone(s)
    local n={slot=s.slot,future=s.future,items={}}
    for _,slot in ipairs(G.slots) do n.items[slot]=s.items[slot] end
    return n
end
local function commit(c,s,msg)
    previous[c]=state(c);c.labDraft=s;P.message=msg
end
local function valid(v)
    return type(v)=="table" and type(v.id)=="number" and v.id>0 and v.id<2147483648 and math.floor(v.id)==v.id
end
-- Whitelist only item references. Candidate callbacks, cached scores and prices
-- must never enter saved variables or drive a later scoring pass.
local function ref(v)
    if not valid(v) then return end
    local x={id=v.id}
    for _,key in ipairs({"name","link","source","invType","class","faction","side","requiresProfession"}) do
        if type(v[key])=="string" and #v[key]<=512 then x[key]=v[key] end
    end
    for _,key in ipairs({"quality","icon","level","requiredLevel","classID","subClassID","questID","skillRank"}) do
        if type(v[key])=="number" then x[key]=v[key] end
    end
    if v.unique then x.unique=true end
    if v.twoHand then x.twoHand=true end
    if v.usable==false then x.usable=false end
    return x
end
local function title(v) return v and (v.name or G.title(v)) or "Empty" end
local function identical(x,y)
    if not x or not y then return not x and not y end
    if x.id~=y.id then return false end
    local function variant(i) return i.link and i.link:match("(item:%d+:[^|%s]*)") end
    local a,b=variant(x),variant(y)
    return not a or not b or a==b
end
local function chosen(s,worn,slot)
    local x=s.items[slot]
    if x==nil then return worn[slot] end
    if valid(x) then return x end
end
local function signed(n) return math.abs(n)<.005 and "0" or string.format("%+.2f",n) end
local function addStats(total,stats)
    for k,n in pairs(stats) do total[k]=(total[k] or 0)+n end
end
local function problem(a)
    if not a then return end
    if a.error or a.unknown then return a.error or a.unknown end
    if a.random and (a.source~="Game" or not (a.item.link or ""):find("item:%d+:")) then
        return "Random variant needs a readable item link."
    end
    if not a.points then return "No reliable numeric stats. Inspect the tooltip." end
    if a.partial then return "Missing weapon DPS for this role." end
end
local function conflict(rows,r)
    if not r.proposed then return end
    local a=r.fresh
    local copies=1
    for _,x in ipairs(rows) do
        if x.slot~=r.slot and x.proposed then
            if x.proposed.id==r.proposed.id and (a.unique or x.fresh.unique) then
                return "Unique item already in "..G.labels[x.slot].."."
            end
            if a.group and a.group==x.fresh.group then
                copies=copies+1
                if copies>math.min(a.limit,x.fresh.limit) then return "Unique-equipped category limit exceeded." end
            end
        end
    end
end
local function describe(c,s)
    local evaluate,w,profile=ns.LoadoutEvaluator(c)
    local a={slot=s.slot or 1,profile=profile and profile.name or "No profile",future=s.future or false,
        changed=0,unresolved=0,incomplete=0,weighted=0,total=0,owned=0,blocked=0,projected=0,
        rows={},bySlot={},old={},new={},weights=w,was=0,score=0}
    local inv=G.inventory(c)
    local counts={}
    for _,slot in ipairs(G.slots) do
        local old=inv.worn[slot]
        local locked=slot==17 and a.two
        local new=chosen(s,inv.worn,slot)
        if locked then new=nil end
        local changed=not identical(old,new)
        if not changed then new=old end
        local before=old and evaluate(old,slot,false)
        local fresh=before
        if changed then fresh=new and evaluate(new,slot,true) end
        if slot==16 then a.two=fresh and fresh.two end
        local r={slot=slot,worn=old,proposed=new,before=before,fresh=fresh,changed=changed,locked=locked,
            selected=a.slot==slot,name=G.labels[slot]}
        a.rows[#a.rows+1]=r;a.bySlot[slot]=r
        if new then
            a.total=a.total+1
            local q=inv.quantities[new.id]
            counts[new.id]=(counts[new.id] or 0)+1
            if q and counts[new.id]<=q.gear+q.bags+q.bank then a.owned=a.owned+1 end
        end
    end
    for _,r in ipairs(a.rows) do
        local before,fresh=r.before,r.fresh
        local reason=fresh and fresh.error
        if r.changed then
            reason=reason or conflict(a.rows,r)
            if fresh and fresh.future then
                a.projected=a.projected+1
                if not a.future then reason="Planning level "..fresh.level..". Enable future levels." end
            end
            if fresh and r.slot==17 and (fresh.loc=="INVTYPE_WEAPON" or fresh.loc=="INVTYPE_WEAPONOFFHAND")
                and not a.bySlot[16].proposed then reason="Choose a one-handed main weapon first." end
            a.changed=a.changed+1
        end
        local missing=reason or not c.gear and "Equipment scan unavailable." or not profile and "No scoring profile." or
            problem(fresh) or problem(before)
        if missing then a.incomplete=a.incomplete+1 end
        if reason then a.blocked=a.blocked+1 end
        r.issue=missing
        r.unresolved=(missing and (r.changed or not c.gear or not profile)) and true or false
        if r.unresolved then a.unresolved=a.unresolved+1 end
        if before and not problem(before) then addStats(a.old,before.stats);a.was=a.was+before.points end
        if fresh and not problem(fresh) and not reason then addStats(a.new,fresh.stats);a.score=a.score+fresh.points end
        if not r.unresolved then
            r.gain=r.changed and ((fresh and fresh.points or 0)-(before and before.points or 0)) or 0
            a.weighted=a.weighted+r.gain
        end
        r.status=reason and "Blocked" or r.locked and "Locked" or r.unresolved and "Unscored" or
            not r.changed and (r.worn and "Worn" or "Empty") or not fresh and "Removed" or fresh.future and "Future" or "Draft"
    end
    if a.unresolved==0 then a.gain=a.weighted end
    return a
end
function L.summary(c)
    if c then return describe(c,state(c)) end
end
function L.pick(c,slot)
    if not c or not G.labels[slot] then return end
    local s=clone(state(c));s.slot=slot;c.labDraft=s
    ns.Navigate(92,2)
end
function L.future(c)
    local s=clone(state(c));s.future=not s.future
    commit(c,s,s.future and "Include future items through level 60." or "Check against current level.")
    refresh()
end
function L.reset(c)
    commit(c,{slot=state(c).slot,items={}},"Draft follows current equipment.")
    refresh()
end
function L.undo(c)
    local last=previous[c]
    if last then
        previous[c]=nil;c.labDraft=last~=empty and last or nil;P.message="Restored the previous draft.";refresh()
    end
end
function L.revert(c,slot)
    local s=clone(state(c));slot=slot or s.slot
    if not G.labels[slot] then return end
    s.slot=slot;s.items[slot]=nil
    commit(c,s,"Following worn gear in "..G.labels[slot]..".")
    refresh()
end
function L.clear(c,slot)
    local s=clone(state(c));slot=slot or s.slot
    if not G.labels[slot] then return end
    s.slot=slot;s.items[slot]=false
    commit(c,s,"Simulating an empty "..G.labels[slot].." slot.")
    refresh()
end
function L.add(c,r,slot)
    if not c or not r then return end
    r=r.raw or r
    local item=ref(r)
    if not item then return fail("Choose an equipment item first.") end
    local evaluate=ns.LoadoutEvaluator(c)
    local base=evaluate(item,nil,false).slot
    if not base then return fail("Equipment type unknown. Inspect the item and try again.") end
    if not slot then
        local hint=r.slot
        slot=G.labels[hint] and (hint==base or hint==pair[base] or base==16 and hint==17) and hint or base
    end
    if not G.labels[slot] then return fail("Choose an equipment slot.") end
    local check=evaluate(item,slot,true)
    if check.error then return fail(check.error) end
    local s=clone(state(c));s.slot=slot;s.items[slot]=item
    if check.future then s.future=true end
    local a=describe(c,s)
    local x=a.bySlot[slot]
    if x.locked then return fail("Replace the two-handed main weapon first.") end
    if x.status=="Blocked" then return fail(x.issue) end
    commit(c,s,"Draft  •  "..G.labels[slot].."  •  "..title(item)..(check.future and "  •  Future levels on" or ""))
    ns.Navigate(92,1);return true
end


function L.seed(c,set,overlay)
    if not c or not set or not set.items then return end
    local s=overlay and clone(state(c)) or {slot=state(c).slot,items={}}
    for _,slot in ipairs(G.slots) do
        local item=ref(set.items[slot])
        if item or not overlay then s.items[slot]=item or false end
    end
    if describe(c,s).projected>0 then s.future=true end
    commit(c,s,(set.name or "Set").."  •  Review the draft. The active gear plan stays selected.")
    ns.Navigate(92,1)
end
function L.save(c,name)
    local a=L.summary(c)
    if not a then return end
    if not c.gear then return fail("Scan your equipment before saving.") end
    if a.blocked>0 then return fail("Resolve blocked slots before saving.") end
    if a.total==0 then return fail("Choose at least one item.") end
    local sets=c.bookSets or {}
    local n=0
    for _ in pairs(sets) do n=n+1 end
    if n>=20 then return fail("This character already has 20 saved sets.") end
    if not name then
        local i=1
        while sets["Lab "..i] do i=i+1 end
        name="Lab "..i
    end
    if type(name)~="string" then return fail("Enter a set name.") end
    name=name:gsub("[%c|]",""):match("^%s*(.-)%s*$")
    if #name<1 or #name>36 then return fail("Use a name of 1 to 36 bytes.") end
    if sets[name] then return fail("That set name already exists.") end
    local items={}
    for _,r in ipairs(a.rows) do
        if r.proposed then items[r.slot]=ref(r.proposed) end
    end
    sets[name]={name=name,phase="Custom",source="Loadout lab",items=items}
    c.bookSets=sets
    P.message="Saved "..name.."  •  Open saved gear sets to use it."
    refresh();return true,name
end

local function compareText(a)
    return a.gain and signed(a.gain).." pts" or a.unresolved.." unresolved"
end
local function outfit(c,a)
    for _,r in ipairs(a.rows) do
        local slot=r.slot
        r.kind=r.status
        r.note=(not c.gear and "Unknown" or title(r.worn)).."  to  "..title(r.proposed)
        r.value=r.changed and r.gain and signed(r.gain).." pts" or r.status
        local v=r.proposed or r.worn
        if v then r.id=v.id;r.icon=v.icon;r.quality=v.quality;r.link=v.link or "item:"..v.id end
        local details={r.note}
        if r.locked then table.insert(details,"The two-handed weapon occupies both hands. Its off-hand cost is included here.") end
        if r.issue then table.insert(details,r.issue) end
        if r.proposed then
            table.insert(details,G.location(c,r.proposed.id).."  •  "..(r.fresh.source or "Stats unknown"))
            if r.fresh.future then table.insert(details,"Planning level "..r.fresh.level.."  •  Current weights") end
        end
        if r.before and r.before.points then table.insert(details,string.format("Worn  •  %.2f points",r.before.points)) end
        if r.fresh and r.fresh.points then table.insert(details,string.format("Proposed  •  %.2f points",r.fresh.points)) end
        table.insert(details,"Click to choose an item. Right-click to follow worn gear.")
        r.extra=table.concat(details,"\n")
        r.action=function(mouse) if mouse=="RightButton" then L.revert(c,slot) else L.pick(c,slot) end end
    end
    return a.rows,a.profile.."  •  "..a.changed.." changes  •  "..compareText(a).."  •  Simulation only."
end
local function browse(c,slot) return function() L.pick(c,slot) end end
local function stats(c,a)
    local out={}
    local full=a.incomplete==0
    out[1]=row("Weighted change",a.profile.."  •  "..(c.bookStyle or "Auto").."  •  "..a.changed.." changes",
        "Estimate",compareText(a),visit(28,2),
        "Click for weights. Uses current talents and weights, including when comparing future equipment."..
        "\nAn unchanged slot cancels in the difference even when its stats are unknown. Procs, set bonuses and stat caps are outside this estimate.")
    out[2]=row(full and "Outfit scores" or "Partial scores",string.format("Worn %.2f  to  Draft %.2f",a.was,a.score),
        "Incomplete",a.incomplete,visit(92,1),"Each side includes only its scorable items. Incomplete totals cannot establish a net gain.")
    if not a.gain and a.changed>a.unresolved then
        out[#out+1]=row("Comparable changes",(a.changed-a.unresolved).." of "..a.changed.." changes have both scores.",
            "Subtotal",signed(a.weighted),visit(92,1),"The remaining changes could reverse this result. Inspect those slots individually.")
    end
    out[#out+1]=row("Copies recorded","Equipment, bags and last bank scan  •  Matched by item ID","On hand",a.owned.." / "..a.total,
        visit(3,1),"Each recorded copy is counted once. Variants and enchants may differ. Acquisition and quest choices need separate checks.")
    for _,r in ipairs(a.rows) do
        if r.issue then table.insert(out,row(r.name,r.issue,r.status,"Review",browse(c,r.slot))) end
    end
    local totals={}
    for _,k in ipairs(ns.WeightKeys) do
        local x,y=a.old[k] or 0,a.new[k] or 0
        if x~=0 or y~=0 then
            local weight=a.weights[k] or 0
            local r=row(ns.StatLabel(k),string.format("%.2f  to  %.2f  •  Base weight %.2f",x,y,weight),
                full and "Item stats" or "Partial",signed(y-x),visit(28,2),
                "Recognized item stats only. Weapon DPS depends on role and slot. Off-hand DPS uses half its applicable weight.")
            r.left=x;r.right=y;r.delta=y-x;r.keywords=k
            totals[#totals+1]=r
        end
    end
    table.sort(totals,function(x,y)
        if (x.delta==0)~=(y.delta==0) then return x.delta~=0 end
        return x.name<y.name
    end)
    for _,r in ipairs(totals) do table.insert(out,r) end
    return out,"Worn to draft. Recognized gear stats only. Check procs, enchants and set bonuses separately."
end
local function controls(c,a)
    local rows={
        row("Future levels","Include equipment through level 60. Keep today’s weights.","Level range",a.future and "Through 60" or "Current",function() L.future(c) end),
        row("Save as new set","Create a numbered Lab set. Keep the current plan selected.","Gear sets","Save",function() L.save(c) end),
        row("Reset draft","Follow the current equipment in every slot.","Outfit","Reset",function() L.reset(c) end)}
    if previous[c] then table.insert(rows,row("Undo last edit","Restore the previous draft for this character.","Draft","Undo",function() L.undo(c) end)) end
    return rows
end
local function presets(c,a)
    local out=controls(c,a)
    local selected=G.plan(c)
    local function add(set,label)
        local size=0
        for _,slot in ipairs(G.slots) do if set.items[slot] then size=size+1 end end
        table.insert(out,row(set.name,(set.phase or "Custom").."  •  "..size.." slots"..(set==selected and "  •  Selected plan" or ""),
            label,"Preview",function(mouse) L.seed(c,set,mouse=="RightButton") end,
            "Click to replace the draft, including empty slots. Right-click to overlay listed items only. Check restrictions in Stats."))
    end
    local names={}
    for name in pairs(c.bookSets or {}) do table.insert(names,name) end
    table.sort(names)
    for _,name in ipairs(names) do add(c.bookSets[name],"Saved set") end
    for _,set in ipairs((ns.BisData or {})[c.class] or {}) do add(set,"Class plan") end
    return out,"Click to replace all slots. Right-click to overlay a preset. Check Stats for restrictions."
end
local preview
local function later(c,slot,current)
    if not preview or preview.current~=current or preview.c~=c or preview.slot~=slot then
        preview={c=c,slot=slot,current=current,items=ns.UpgradeRows(c,5,slot,nil,60)}
    end
    return preview.items
end
local function picker(c,a)
    local slot=a.slot
    local active=a.bySlot[slot]
    local out={
        row("Follow worn gear",title(active.worn),G.labels[slot],"Revert",function() L.revert(c,slot);ns.Navigate(92,1) end),
        row("Leave this slot empty","Measure the cost of removing its item.","Simulation","Clear",function() L.clear(c,slot);ns.Navigate(92,1) end),
        controls(c,a)[1],
        row("Compare two choices","Use the comparison tool for this slot.","Compare","Open",function() ns.GearCompare.slot(c,slot) end)}
    if active.locked then
        return {row("Change main hand","The two-handed draft occupies both hands.","Off hand","Locked",browse(c,16)),
            row("Return to outfit","Keep the current draft.","Outfit","Open",visit(92,1))},
            "Replace the two-handed weapon to use the off hand."
    end
    local seen={}
    local function add(v,tag)
        if not valid(v) then return end
        local key=v.link or "item:"..v.id
        if seen[key] then return end
        seen[key]=true
        local future=v.level and v.level>(c.level or 0)
        local note=(future and "Lv "..v.level.."  •  " or "")..(v.note or v.source or "Check source")
        local r=row(title(v),note,identical(active.proposed,v) and "Selected" or tag or v.source or "Candidate",
            v.score and string.format("%.2f pts",v.score) or "Review",
            function(mouse)
                if mouse=="RightButton" and ns.ItemMenu then ns.ItemMenu(c,v) else L.add(c,v,slot) end
            end,(v.extra or "").."\nClick to preview this item. Right-click for item actions.")
        r.id=v.id;r.icon=v.icon;r.link=key;r.quality=v.quality;r.raw=v;r.keywords=v.keywords or tostring(v.id)
        table.insert(out,r)
    end
    local pairView=ns.GearCompare.views[c]
    if pairView and pairView.slot==slot and (pairView[1] or pairView[2]) then
        local x,y=ns.GearCompare.pair(c)
        if x and (a.future or (x.level or 0)<=(c.level or 0)) then add(x,"Left pick") end
        if y and (a.future or (y.level or 0)<=(c.level or 0)) then add(y,"Right pick") end
    end
    local current=I.candidates(c,slot)
    for _,v in ipairs(current) do add(v) end
    if a.future and (c.level or 60)<60 then
        for _,v in ipairs(later(c,slot,current)) do add(v,"Future") end
    end
    return out,G.labels[slot].."  •  Individual item points. Choose a piece to recalculate the entire draft."
end
function L.rows(c,m)
    if not c then return {},"","Select a character." end
    local a=L.summary(c)
    local rows,note
    if m==2 then rows,note=picker(c,a)
    elseif m==3 then rows,note=stats(c,a)
    elseif m==4 then rows,note=presets(c,a)
    else rows,note=outfit(c,a) end
    return rows,note,"No matches. Choose another slot or allow future levels."
end
