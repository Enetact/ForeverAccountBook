-- Personal raid logistics. Read the collector's snapshots, never the roster or chat.
local _,ns=...
local G,J,P,R=ns.Gear,ns.Journey,ns.Planner,ns.RaidNight
local row=R.row
local view=setmetatable({},{__mode="k"})
local past=setmetatable({},{__mode="k"})
local function feedback(msg)
    R.message=msg
    R.changed()
end
local function page(t,m) return function() ns.Navigate(t,m) end end
local function fresh(at,now)
    return type(at)=="number" and at>0 and at<=now and now-at<604800
end
local function stamp(at) return at and date("%d %b %H:%M",at) or "Unknown" end
local function label(id) return id and G.title({id=id}) or "Empty" end
local function reminder(n,id,v)
    return R.task(n,"pack:"..id,"Restock "..(v.name or label(id)),
        "Check for "..(v.qty+v.reserve).." in bags, including reserve.","Next")
end
local function observe(c)
    local inv,now=G.inventory(c),J.clock()
    local t={at=now}
    if c.bags and fresh(c.bagAt or c.bagsAt,now) then
        t.bags={}
        for id,v in pairs(inv.quantities) do if v.bags>0 then t.bags[id]=v.bags end end
    end
    if c.gear and fresh(c.gearAt,now) then
        t.gear={}
        for _,slot in ipairs(G.slots) do
            local v=inv.worn[slot]
            if v then t.gear[slot]=v.id end
        end
        t.durability=c.durability
    end
    if not c.cashPaused and c==J.player() and not G.read(InCombatLockdown) then
        local value=G.read(GetMoney)
        if type(value)=="number" and value>=0 and value<1e15 and math.floor(value)==value then t.wallet=value end
    end
    return t
end
local function targets(c)
    local list={}
    local function add(v)
        local old=list[v.id]
        if not old or old.qty<v.qty then
            list[v.id]={id=v.id,name=v.name or old and old.name,qty=v.qty,reserve=0}
        end
    end
    for _,v in ipairs(P.consumables(c)) do
        if v.score==1 or c.bookSupplies and c.bookSupplies[v.id] then add(v) end
    end
    for _,v in ipairs(ns.Pack.list(c,2)) do add(v) end
    for id,v in pairs(R.book(c).packing or {}) do
        list[id]={id=id,qty=v.qty,name=v.name or list[id] and list[id].name,reserve=v.reserve,custom=true}
    end
    return list
end
local function count(t,id) return t.bags and (t.bags[id] or 0) end
local function delta(p,id)
    local a,b=count(p.first,id),count(p.last,id)
    return a and b and b-a
end
local function wallet(c,p)
    if c.cashPaused then p.first.wallet=nil;p.last.wallet=nil end
    p.net=p.first.wallet and p.last.wallet and p.last.wallet-p.first.wallet
end
function R.packStart(c,n)
    if n.closed or n.pack then return end
    local first=observe(c)
    n.pack={first=first,last=first,items=targets(c)}
    wallet(c,n.pack)
end
function R.packUpdate(c,n)
    local p=n.pack
    if not p or p.frozen or n.closed then return end
    p.last=observe(c)
    wallet(c,p)
    local a,b=p.first.gear,p.last.gear
    if a and b and a[15] then
        if a[15]~=b[15] then
            R.task(n,"gear:15","Check your usual cloak","Started with "..label(a[15])..". Review the Back slot in Outfits.","Town")
        else R.removeSuggestion(n,"gear:15") end
    end
end
-- Freeze only totals for the window. A later ledger rollover or vendor visit cannot
-- change this history. These observations do not identify the cause of a transaction.
local function spending(c,p)
    local a={income=0,spent=0,count=0,vendor=0}
    if c.repairAt and c.repairAt>=p.first.at and c.repairAt<=p.last.at then a.repair=c.repair end
    if c.cashPaused then return a end
    for _,v in ipairs(c.cashBook and c.cashBook.rows or {}) do
        if v.at>p.first.at and v.at<=p.last.at then
            if v.delta>0 then a.income=a.income+v.delta
            else
                a.spent=a.spent-v.delta
                if v.kind=="merchant" then a.vendor=a.vendor-v.delta end
            end
            a.count=a.count+1
        end
    end
    a.observed=c.cashBook~=nil
    return a
end
function R.packEnd(c,n)
    local p=n.pack
    if not p or p.frozen then return end
    -- Keep only selected item counts in the archived night. No references to live bag rows.
    for _,snap in ipairs({p.first,p.last}) do
        for id in pairs(snap.bags or {}) do if not p.items[id] then snap.bags[id]=nil end end
    end
    p.frozen=true
    p.activity=spending(c,p)
    for id,v in pairs(p.items) do
        local change=delta(p,id)
        if change and change<0 then v.unit,v.quote=ns.MarketQuote(c,id,-change,J.clock()) end
    end
    wallet(c,p)
    view[n]=nil;past[n]=nil
end

-- Override the role/kit target for this character. Zero restores that underlying suggestion.
function R.packInput(c,n,text)
    if not c or not n or n.closed or not n.pack or n.pack.frozen then return false,"Start a night first." end
    local usage="Use an item ID or link, target and optional reserve. Example: 13444 8 2"
    if type(text)~="string" or #text>1024 then return false,usage end
    local s=text:match("^%s*(.-)%s*$"):gsub("^|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    local id,name,rest=s:match("^|Hitem:(%d+)[^|]*|h%[([^|%c]+)%]|h%s+(.+)$")
    if not id then id,rest=s:gsub("^item:",""):match("^#?(%d+)%s+(.+)$") end
    if not id or (name and #name>180) then return false,usage end
    local qty,reserve=rest:match("^(%d+)%s*(%d*)$")
    qty,reserve,id=tonumber(qty),tonumber(reserve) or 0,tonumber(id)
    if not qty or id<1 or id>2147483647 or qty+reserve>99999 or qty==0 and reserve>0 then return false,usage end
    local book=R.book(c)
    local custom=book.packing or {}
    if qty>0 and not custom[id] then
        local total=0
        for _ in pairs(custom) do total=total+1 end
        if total>=24 then return false,"24 custom targets saved. Use quantity 0 to clear one." end
    end
    local old=n.pack.items[id]
    custom[id]=qty>0 and {qty=qty,reserve=reserve,name=name or old and old.name} or nil
    book.packing=next(custom) and custom or nil
    n.pack.items[id]=targets(c)[id]
    for _,task in ipairs(n.tasks) do
        if task.key=="pack:"..id and n.pack.items[id] then reminder(n,id,n.pack.items[id]);break end
    end
    view[n]=n.pack.items[id] and id or nil
    return true,qty==0 and "Custom target cleared. Role and Raid kit suggestions remain." or "Target saved for this character."
end

-- The last five matching, complete, observed runs. Gains count as zero drawdown.
local function trend(c,n,id)
    local values={}
    for _,old in ipairs(R.book(c).history or {}) do
        if old~=n and old.zone==n.zone and old.closed and old.closed<=n.started and old.liveStart
                and not old.partial and old.pack and old.pack.items[id] then
            local change=delta(old.pack,id)
            if change then values[#values+1]=math.max(0,-change) end
            if #values==5 then break end
        end
    end
    if #values==0 then return end
    table.sort(values)
    local i=math.floor((#values+1)/2)
    return math.ceil((values[i]+values[#values-i+1])/2),#values
end
local function ordered(p)
    local out={}
    for _,v in pairs(p.items) do out[#out+1]=v end
    table.sort(out,function(a,b)
        if (a.custom or false)~=(b.custom or false) then return a.custom==true end
        return a.id<b.id
    end)
    return out
end
local function attach(r,v)
    r.id=v.id;r.link="item:"..v.id
    return r
end
local function changeLine(p,id)
    local d=delta(p,id)
    return "Bags "..(count(p.first,id) or "?").." to "..(count(p.last,id) or "?").."   •   Net "..(d and string.format("%+d",d) or "?")
end

-- Manual Shopping quantities are *targets*, not quantities still to buy. Share available
-- stock with existing plans, keeping separate craft, skill and enhancement claims intact.
local function preview(c,v)
    local a=ns.Shopping.snapshot(c)
    local x=a.by[v.id]
    if a.uncertain or not a.bagFresh or (a.bank and not a.bankFresh) or (x and x.issue) then
        return nil,"Refresh stock and plans in Shopping."
    end
    local shared=x and math.max(x.pack,x.raid,x.goal-x.worn) or 0
    if (a.kit[v.id] or 0)>shared then return nil,"Review the disabled packing list in Shopping." end
    local planned=shared+(x and x.manual or 0)
    local q=G.inventory(c).quantities[v.id] or {}
    local stock=(q.bags or 0)+(a.bank and q.bank or 0)
    local reserved=(a.reserved[v.id] or 0)+(x and x.skill+x.enhance+x.craft or 0)
    local want=v.qty+v.reserve
    local need=math.max(0,want-math.max(0,stock-reserved))
    local add=need>0 and math.max(0,want-planned) or 0
    return add,("Target %d   •   Planned %d   •   Short %d"):format(want,planned,need),
        "Stock "..stock..(a.bank and " including bank" or " in bags").."   •   Reserved "..reserved
        .."\nThe Shopping target is the total stock to hold. Its Needs page subtracts current stock."
end
local function supplyDetail(c,n,v)
    local p,id=n.pack,v.id
    local title=v.name or label(id)
    local want=v.qty+v.reserve
    local rows={}
    local function put(r) rows[#rows+1]=r end
    put(row("All supplies","Back to this night's packing list.","Supplies","Back",function() view[n]=nil;R.go(c,6) end))
    put(attach(row(title,changeLine(p,id),"Target + reserve",v.qty.." + "..v.reserve,
        function() ns.BagAtlas.show(c,id,title) end,G.icon(id),"Review matching copies on other characters. Check binding before planning a transfer."),v))
    local median,samples=trend(c,n,id)
    local function edit(base,extra)
        local _,msg=R.packInput(c,n,id.." "..base.." "..extra)
        feedback(msg)
    end
    local canApply=median and median>0 and median+v.reserve<=99999 and not p.frozen
    put(row("Suggested next pack",median and ("Median net loss "..median.."   •   "..samples.." matching nights") or "No comparable complete runs yet.",
        canApply and "Set target" or "Median + reserve",median and median+v.reserve or "?",
        canApply and function() edit(median,v.reserve) end or page(23,2),134939,
        "Up to five complete visits in this raid. Bag decreases can include trades. Gains count as zero loss."))
    if not p.frozen and not n.closed then
        put(row("Base target","Click +1, right-click −1. Shift changes 5.","Character",v.qty,function(mouse)
            edit(math.max(1,math.min(99999-v.reserve,v.qty+(mouse=="RightButton" and -1 or 1)*(G.read(IsShiftKeyDown) and 5 or 1))),v.reserve)
        end))
        put(row("Extra reserve","Click +1, right-click −1.","Character",v.reserve,function(mouse)
            edit(v.qty,math.max(0,math.min(99999-v.qty,v.reserve+(mouse=="RightButton" and -1 or 1))))
        end))
        if v.custom then put(row("Clear custom target","Restore role or Raid kit defaults.","Character","Clear",function() edit(0,0) end)) end
        local add,note,extra=preview(c,v)
        put(row(add and add>0 and "Raise Shopping target" or "Review Shopping",note,"Shopping",add and add>0 and "+"..add or "Open",function()
            if not add or add==0 then return ns.Navigate(114,1) end
            local current=p.items[id]
            if n.closed or p.frozen or current~=v or preview(c,v)~=add then
                return feedback("Stock or plan changed. Review the updated target.")
            end
            ns.Shopping.add(c,v,add)
            feedback(P.message)
        end,133633,extra or note))
        put(row("Remind me next raid","Check "..want.." in bags before leaving town.","Errands","Add",function()
            local task=reminder(n,id,v)
            feedback(task and "Reminder saved." or "Review open errands first.")
        end))
    end
    put(row("Crafting and supplies","Review known recipes and saved casts.","Crafting","Recipes",page(21,1),134708))
    put(row("Market observations","Check listing age and available quantity.","Market","Prices",function() ns.MarketOpen(c,id) end,133785))
    return rows,"Edit the target here or use /fabook raid supply ID TARGET RESERVE."
end
local function supplies(c,n,p)
    local v=p.items[view[n]]
    if v then return supplyDetail(c,n,v) end
    local rows={}
    if not n.closed and not p.frozen then
        rows[#rows+1]=row("Update observations","Include current bag, equipment and wallet snapshots, even in town.",
            stamp(p.last.at),"Update",function()
                if c~=J.player() or R.paused() or n.closed or p.frozen then return end
                R.packUpdate(c,n)
                feedback("Updated from the latest available scans. Starting counts kept.")
            end,134376,"This records the latest available scans. A manual update can include activity outside the raid.")
        rows[#rows+1]=row("Add a supply target","Item ID or link, quantity and optional reserve.","Personal","Add",function() R.edit("supply") end,133633)
    end
    rows[#rows+1]=row("Raid kit and role supplies","Review the Raid packing list. This night uses its starting targets.","Raid kit","Lists",page(70,1),133633)
    for _,item in ipairs(ordered(p)) do
        local id=item.id
        local qty=count(p.last,id)
        local want=item.qty+item.reserve
        local r=row(item.name or label(id),changeLine(p,id),item.custom and "Custom" or "Target",
            (qty or "?").." / "..want,function() view[n]=id;R.go(c,6) end,G.icon(id),
            "Click for the reserve, past nights, Shopping and a restock reminder.\nItem #"..id)
        r.progress=qty and math.min(qty/want,1)
        r.accent=qty and (qty>=want and "6ee0c6" or "f0c989") or "a8bfcb"
        rows[#rows+1]=attach(r,item)
    end
    return rows,"Select a supply. Net changes include trades and transfers."
end

local function costs(c,n)
    local rows={}
    local function put(r) rows[#rows+1]=r end
    local pick
    for _,old in ipairs(R.book(c).history) do
        if old.id and old.id==past[n] and old.pack then pick=old end
    end
    local p=(pick or n).pack
    if pick or n.closed then
        put(row((pick or n).zone,"Archived   •   "..stamp((pick or n).started),"History",n.closed and "Latest" or "Current",function()
            past[n]=nil;R.go(c,7)
        end))
    end
    local net=not c.cashPaused and p.net or nil
    put(row("Wallet change",c.cashPaused and "Gold tracking paused." or
        J.money(p.first.wallet).." to "..J.money(p.last.wallet),"Net",J.money(net),page(104,1),133785))
    local activity=p.activity or spending(c,p)
    if not c.cashPaused and activity.observed then
        local income,spent,total,vendor=activity.income,activity.spent,activity.count,activity.vendor
        local check=net and income-spent==net
        put(row("Wallet activity",total.." retained changes   •   In "..J.money(income),check and "Out" or "Partial out",J.money(spent),
            page(104,3),133784,"Retained wallet changes during this window can include unrelated transactions or gaps.\nVendor outflow "..J.money(vendor).." can include purchases and repairs."))
    end
    local a,b=p.first.durability,p.last.durability
    local function pct(x) return x and math.floor(100*x).."%" or "?" end
    local quote=activity.repair
    put(row("Repair check","Lowest durability "..pct(a).." to "..pct(b),"Quote",J.money(quote),page(23,1),132485,
        "Last merchant repair quote in this time window. Check a repair vendor for current prices."))
    local subtotal,unknown,loss,list=0,0,0,{}
    for _,v in ipairs(ordered(p)) do
        local d=delta(p,v.id)
        if not d then unknown=unknown+1
        elseif d<0 then
            loss=loss-d
            local unit,why=v.unit,v.quote
            if not p.frozen then unit,why=ns.MarketQuote(c,v.id,-d,J.clock()) end
            local amount=unit and unit*(-d)
            if amount then subtotal=subtotal+amount else unknown=unknown+1 end
            list[#list+1]=attach(row(v.name or label(v.id),changeLine(p,v.id),why or "Unpriced",J.money(amount),
                function() ns.MarketOpen(c,v.id) end,G.icon(v.id)),v)
        end
    end
    put(row("Replace net bag losses",loss.." fewer units   •   "..unknown.." unknown prices or counts",
        unknown>0 and "Priced part" or "Estimate",J.money(subtotal),p.frozen and page(114,3) or function() R.go(c,6) end,133633,
        "Estimated with observed unit prices for the required quantity. Losses include trades. Never added to actual wallet changes."))
    for _,r in ipairs(list) do put(r) end
    for _,old in ipairs(R.book(c).history) do
        if old.id and old.pack and old~=pick and old~=n then
            put(row(old.zone,stamp(old.started).."   •   Review past costs","Past net",
                J.money(not c.cashPaused and old.pack.net or nil),function()
                    past[n]=old.id;R.go(c,7)
                end,134939))
        end
    end
    return rows,"Only retained changes are shown. Quotes and estimates are separate from spending."
end

local function outfits(c,n,p)
    local rows={}
    local function put(r) rows[#rows+1]=r end
    local book=R.book(c)
    local sets=c.bookSets or {}
    local names={}
    for name in pairs(sets) do names[#names+1]=name end
    table.sort(names)
    local pick=p.outfit or book.outfits and book.outfits[n.zone]
    local set=pick and sets[pick]
    local start,last=p.first.gear,p.last.gear
    if not n.closed and not p.frozen then
        put(row("Raid outfit",#names>0 and "Click to cycle saved sets for this raid." or "Create a set to use as a raid reference.",
            "Reference",set and pick or "At start",function(mouse)
                if #names==0 then return ns.Navigate(18,1) end
                local i=0
                for k,name in ipairs(names) do if name==pick then i=k end end
                local nextName=names[(i+(mouse=="RightButton" and -1 or 1))%(#names+1)]
                book.outfits=book.outfits or {}
                if not book.outfits[n.zone] and nextName then
                    local total=0
                    for _ in pairs(book.outfits) do total=total+1 end
                    if total>=20 then return feedback("Clear a raid outfit before adding another.") end
                end
                book.outfits[n.zone]=nextName
                p.outfit=nextName
                R.changed()
            end,132625,"The reference is private to this character and raid. It never changes the active gear plan."))
    else set=nil end
    put(row("Loadout lab","Inspect the current gear draft separately.","Preview","Open",page(92,1),132625))
    if not last or (not start and not set) then
        put(row("Equipment snapshot missing","No slot changes inferred.","Equipment","Check",page(14,1)))
        return rows,"A recent gear scan is required at both ends."
    end
    local changed=0
    for _,slot in ipairs(G.slots) do
        local target=set and set.items[slot] and set.items[slot].id or not set and start[slot] or nil
        local actual=last[slot]
        if (target or not set) and target~=actual then
            changed=changed+1
            local r=row(G.labels[slot],label(target).." to "..label(actual),set and "Set differs" or "Changed",
                (p.frozen or n.closed) and "Inspect" or "Remind",function()
                    if p.frozen or n.closed then return ns.Navigate(14,1) end
                    local key=slot==15 and not set and start[15] and "gear:15" or "outfit:"..slot
                    local task=R.task(n,key,"Review "..G.labels[slot],"Reference "..label(target)..". Last observed "..label(actual)..".","Town")
                    if task then task.edited=true end
                    feedback(task and "Equipment reminder saved." or "Review open errands first.")
                end,G.icon(target or actual),"Compare these item IDs. A change may be deliberate or a paired slot swap.")
            r.accent="f0c989"
            put(r)
        end
    end
    if changed==0 then put(row("No differences observed","Compared item IDs only. Enchants can differ.","Enchants","Review",page(23,3))) end
    put(row("Saved equipment sets","Manage gear sets and save worn items.","Sets","Open",page(18,1),132625))
    return rows,"Compare slot by slot. Click a difference for a reminder. Gear stays in place."
end

-- Directly match personal goals and the selected plan to the known raid without
-- evaluating every boss history on every alt.
local function aim(c,ids)
    local goals={}
    for id in pairs(c.bookFav or {}) do if ids[id] then goals[id]=1 end end
    local slots={}
    for _,v in pairs(G.plan(c).items or {}) do
        if ids[v.id] then slots[v.id]=(slots[v.id] or 0)+1;goals[v.id]=slots[v.id] end
    end
    for _,v in ipairs(c.goals or {}) do
        if v.kind=="item" and ids[v.id] then goals[v.id]=math.max(goals[v.id] or 0,v.qty or 1) end
    end
    local check=0
    local q=G.inventory(c).quantities
    for id,want in pairs(goals) do
        local v=q[id]
        if not v or v.bags+v.bank+v.gear<want then check=check+1 end
    end
    return check
end
local function alts(c,n)
    local now,ids,d=J.clock(),{},R.wing(n)
    for _,boss in ipairs(d and d.bosses or {}) do for _,v in ipairs(boss.items or {}) do ids[v.id]=true end end
    local rows={}
    for key,alt in pairs(ForeverAccountBookDB.characters or {}) do
        local reset
        for _,v in ipairs(alt.lockouts or {}) do
            if (v.name==n.zone or v.name=="The Barrow Deeps" and n.zone=="Barrow Deeps") and v.reset and v.reset>now then
                reset=math.max(reset or 0,v.reset)
            end
        end
        local known=alt.lockouts and fresh(alt.lockoutAt,now)
        local check=d and aim(alt,ids)
        local name=(alt.name or "Unknown")..(alt==c and " • Selected" or "")
        local note="Lv "..(alt.level or "?").."   •   "..(alt.realm or "?").."   •   "..(reset and "Reset "..stamp(reset) or
            known and "No save recorded" or "Check lockouts")
        local r=row(name,note,reset and "Saved" or "Verify",check and check.." to check" or "Unknown",function()
            if d then alt.dungeonChoice=d.name;ns.VisitCharacter(key,124,2)
            else ns.VisitCharacter(key,23,1) end
        end,134376,"Saved goals, favorites and selected plan items with too few recorded copies.\nLast lockout scan: "..stamp(alt.lockoutAt)
            .."\nInventory can be incomplete. Open this character's readiness checks and verify entry with your group.")
        r.accent=reset and "f0c989" or "91cafe"
        rows[#rows+1]=r
    end
    table.sort(rows,function(a,b) return a.name<b.name end)
    return rows,"Compare recorded targets and lockouts. Select a character for readiness."
end
function R.packingRows(c,n,m)
    if not c or not n then return {},"Start a night first." end
    if m==9 then return alts(c,n) end
    if not n.pack then return {row("Supply plans","No snapshot for this night.","Supplies","Open",page(23,2))},"Start a new night for snapshots." end
    if m==6 then return supplies(c,n,n.pack)
    elseif m==7 then return costs(c,n)
    else return outfits(c,n,n.pack) end
end
