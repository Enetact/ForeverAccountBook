-- Financial observations and personal bests stay character-local in account SavedVariables.
local _,ns=...
local G,J,I,P=ns.Gear,ns.Journey,ns.Insights,ns.Planner
local R={};ns.Progress=R
local function stamp(t) return t and date("%d %b %H:%M",t) or "Unknown" end
local function go(t,m) return function() ns.Navigate(t,m) end end
local function row(name,note,kind,value,action,icon)
    return {name=name,note=note,kind=kind,value=value,action=action,icon=icon or 133785}
end
local function ratio(x,y) if x and y and y>0 then return math.min(1,math.max(0,x/y)) end end
local function ageOK(t,now) return t and t<=now and now-t<604800 end

-- Wallet totals never include the indicative value of inventory.
R.scopes={"All characters","Same realm","Realm + faction","Selected only"}
R.periods={7,14,30}
function R.scope(c) return R.scopes[c.wealthScope] and c.wealthScope or 1 end
function R.days(c) return R.periods[c.wealthPeriod] or 7 end
local function included(c,a)
    local s=R.scope(c)
    if a==c or s==1 then return true end
    if s==4 or not c.realm or c.realm~=a.realm then return false end
    return s==2 or c.faction and c.faction==a.faction
end
function R.balances(c)
    local now=J.clock()
    local v={wallet=0,reals=0,count=0,tokens=0,stale=0,list={}}
    for key,a in pairs(ForeverAccountBookDB.characters or {}) do
        if included(c,a) then
            if a.money~=nil then v.wallet=v.wallet+a.money;v.count=v.count+1 end
            if a.reals~=nil then v.reals=v.reals+a.reals;v.tokens=v.tokens+1 end
            if a.money==nil or not ageOK(a.moneyAt,now) then v.stale=v.stale+1 end
            v.list[#v.list+1]={c=a,key=key}
        end
    end
    table.sort(v.list,function(x,y)
        local a,b=x.c,y.c
        if a.money~=b.money then return (a.money or -1)>(b.money or -1) end
        return tostring(x.key)<tostring(y.key)
    end)
    return v
end
local function stock(a,key,now,list)
    local items={}
    for _,area in ipairs({"bags","bank"}) do
        if ageOK(area=="bags" and a.bagAt or area=="bank" and a.bankAt,now) then
            for _,v in ipairs(a[area] or {}) do
                if v.isBound==false and v.id and v.id~=226404 and v.itemClass==7 and (not v.equipLoc or v.equipLoc=="" or v.equipLoc=="INVTYPE_NON_EQUIP_IGNORE") then
                    local x=items[v.id] or {qty=0,item=v}
                    items[v.id]=x;x.qty=x.qty+(v.count or 1)
                end
            end
        end
    end
    local amount,covered,total=0,0,0
    for id,v in pairs(items) do
        local quote,why=ns.MarketQuote(a,id,v.qty,now)
        local value=quote and quote*v.qty
        total=total+1
        if value then amount=amount+value;covered=covered+1 end
        local r=row(G.title(v.item),(a.name or "Character").."   •   "..v.qty.." recorded   •   "..(quote and J.money(quote).." each" or why),
            "Trade goods",value and J.money(value) or "Unpriced",function() ns.VisitCharacter(key,53,1);ns.MarketOpen(a,id) end,v.item.icon or G.icon(id))
        r.id=id;r.link=v.item.link or "item:"..id;r.amount=value
        r.extra="Bank and bag observations under seven days old. Unbound trade goods only. Listing references exclude fees, demand and reservations."
        list[#list+1]=r
    end
    return amount,covered,total
end
local function changes(c,v)
    local rows,observed,net={},0,0
    local period=R.days(c)
    local now=J.clock()
    for _,entry in ipairs(v.list) do
        local a=entry.c
        local first,last
        for _,day in ipairs(a.history and a.history.days or {}) do
            if day.at and day.at>=now-period*86400 and day.at<=now and day.last and day.last.money~=nil then
                first=first or day;last=day
            end
        end
        local delta=first and last~=first and last.last.money-first.last.money or nil
        if delta then net=net+delta;observed=observed+1 end
        local r=row(a.name,delta and (first.date.."  to  "..last.date.."   •   "..(a.realm or "Saved")) or "Need two dated observations in this window",
            period.." days",delta and J.money(delta) or "Unknown",function() ns.VisitCharacter(entry.key,12) end,134332)
        r.verdict=delta and delta~=0 and (delta>0 and "Upgrade" or "Downgrade") or nil
        rows[#rows+1]=r
    end
    return rows,observed.." comparable   •   "..(observed>0 and J.money(net).." net" or "No change data").."   •   Observation dates differ. Transfers can distort totals."
end
function R.wealth(c,m)
    local now=J.clock()
    local rows,amount,priced,total={},0,0,0
    local v=R.balances(c)
    if m==2 then return changes(c,v) end
    for _,entry in ipairs(v.list) do
        local a=entry.c
        if m==1 then
            local r=row(a.name or "Character",(a.realm or "Unknown realm").."   •   "..(a.faction or "?"),
                a.reals~=nil and a.reals.." Reals" or "Reals unknown",J.money(a.money),function() ns.VisitCharacter(entry.key,4) end)
            r.at=a.moneyAt;r.realm=a.realm;r.level=a.level;r.faction=a.faction
            r.extra="Wallet observed "..stamp(a.moneyAt).."\nReals observed "..stamp(a.realsAt).."\nClick to open this character's currencies."
            r.progress=ratio(a.money,v.wallet);r.share=r.progress and string.format("%.1f%%",r.progress*100) or "—"
            r.old=not ageOK(a.moneyAt,now)
            rows[#rows+1]=r
        elseif m==3 then
            local z,n,k=stock(a,entry.key,now,rows)
            amount=amount+z;priced=priced+n;total=total+k
        else
            local r=row(a.name,"Bags   "..stamp(a.bagAt).."   •   Bank   "..stamp(a.bankAt),ageOK(a.moneyAt,now) and "Wallet recent" or "Check wallet",
                ageOK(a.bagAt,now) and ageOK(a.bankAt,now) and "Recent" or "Refresh",function() ns.VisitCharacter(entry.key,69) end,133633)
            r.extra="Wallet   "..stamp(a.moneyAt).."\nReals   "..stamp(a.realsAt).."\nRecent means under seven days. Log in and open the bank to refresh."
            rows[#rows+1]=r
        end
    end
    if m==3 then
        table.sort(rows,function(a,b)
            if a.amount~=b.amount then return (a.amount or -1)>(b.amount or -1) end
            return a.name<b.name
        end)
        return rows,priced.." / "..total.." priced   •   "..(priced>0 and J.money(amount) or "Unknown").." in listed goods. Separate from gold.",
            "Scan unbound trade goods and inspect auctions. Refresh bags and bank within seven days."
    end
    return rows,m==1 and "Bars show share of recorded gold. Click a character to inspect currencies." or "Review the age of each observation. Click for inventory."
end

local goals={
    {key="level",name="Character level",title="Level",steps={10,20,30,40,50,60},page=51,icon=133743},
    {key="quests",name="Recorded turn-ins",title="Quests",steps={10,50,100,250,500,1000},page=5,icon=134332},
    {key="gold",name="Wallet balance",title="Gold",steps={1,10,50,100,500,1000},page=94,icon=133785},
    {key="reals",name="Reals held",title="Reals",steps={1,10,25,50,100},page=33,icon=133784},
    {key="skill",name="Highest skill rank",title="Skill",steps={75,150,225,300},page=93,icon=134708},
    {key="rare",name="Rare or better worn",title="Rare slots",steps={1,5,10,15,17},page=14,icon=132637},
    {key="epic",name="Epic or better worn",title="Epic slots",steps={1,3,5,10,15,17},page=92,icon=133741},
    {key="exalted",name="Exalted standings",title="Exalted",steps={1,3,5,10},page=66,icon=132485},
    {key="instances",name="Distinct instances",title="Instances",steps={1,5,10,20,30},page=85,icon=133739}
}
local function record(m,g,val,t)
    if not val or val<0 then return end
    local best=m.best[g.key]
    if best and best.n>=val then return end
    m.best[g.key]={n=val,at=t}
    for _,n in ipairs(g.steps) do
        local id=g.key..n
        if val>=n and not m.earned[id] then m.earned[id]=t end
    end
end
local visits=setmetatable({},{__mode="k"})
function R.capture(c,now,flags,recent)
    if c~=J.player() then return end
    if recent and recent.money~=nil then c.moneyAt=now end
    if recent and recent.wallet and recent.reals~=nil then c.realsAt=now end
    local m=c.bookRecords or {best={},earned={},instances={}}
    c.bookRecords=m
    local v={level=c.level,quests=c.completed and #c.completed,gold=c.money and math.floor(c.money/10000),reals=c.reals}
    if c.skills then
        v.skill=0
        for _,a in ipairs(c.skills) do v.skill=math.max(v.skill,a.rank or 0) end
    end
    if c.gear then
        v.rare=0;v.epic=0
        for _,a in ipairs(c.gear) do
            if G.labels[a.slot] and a.quality and a.quality>=3 then
                v.rare=v.rare+1
                if a.quality>=4 then v.epic=v.epic+1 end
            end
        end
    end
    if c.reps then
        v.exalted=0
        for _,a in ipairs(c.reps) do if a.reaction==8 then v.exalted=v.exalted+1 end end
    end
    local n=#(c.visits or {})
    local newest=c.visits and c.visits[n]
    local prior=visits[c]
    if not prior or prior.last~=newest or prior.first~=(c.visits and c.visits[1]) or prior.count~=n then
        for _,run in ipairs(c.visits or {}) do
            if (run.kills or 0)>0 then
                local dungeon=ns.Hunts.resolve(run)
                if dungeon then m.instances[dungeon.name]=true end
            end
        end
        visits[c]={last=newest,first=c.visits and c.visits[1],count=n}
    end
    v.instances=0;for _ in pairs(m.instances) do v.instances=v.instances+1 end
    for _,g in ipairs(goals) do record(m,g,v[g.key],now) end
    if c.inboxTips and not G.read(InCombatLockdown) then R.inbox(c) end
end
function R.awards(c,m)
    local book=c.bookRecords or {best={},earned={}}
    local out,got,total={},0,0
    for _,g in ipairs(goals) do
        local best=book.best[g.key]
        local v=best and best.n
        local n,nextGoal=0,nil
        for _,threshold in ipairs(g.steps) do
            total=total+1
            local at=book.earned[g.key..threshold]
            if at then
                got=got+1;n=n+1
                if m==3 then
                    local r=row(g.name.."   •   "..threshold,"First recorded   •   "..stamp(at),g.title,"Reached",go(g.page),g.icon)
                    r.at=at;r.verdict="Upgrade";out[#out+1]=r
                end
            elseif not nextGoal then nextGoal=threshold end
        end
        if m==1 or m==2 and nextGoal or m==4 then
            local target=nextGoal or g.steps[#g.steps]
            local r=row(g.name,best and "Best recorded   •   "..stamp(best.at) or "Log in to collect this record",g.title,
                v and (m==4 and tostring(v) or (v.." / "..target)) or "Unknown",go(g.page),g.icon)
            r.progress=ratio(v,target);r.earned=n;r.possible=#g.steps;r.cap=not nextGoal
            r.extra="Personal thresholds   •   "..table.concat(g.steps," / ").."\nDates show first observation. Earlier gameplay may predate the record."
            if g.key=="instances" then r.extra=r.extra.."\nCounts distinct atlas locations with a recorded boss kill in a completed visit." end
            out[#out+1]=r
        end
    end
    if m==3 then table.sort(out,function(a,b) if a.at~=b.at then return a.at>b.at end;return a.name<b.name end) end
    return out,got.." / "..total.." reached   •   First recorded dates. Open a category for details.",
        m==2 and "All recorded thresholds reached." or "No milestones recorded yet.",got,total
end

-- Check only owned items. Dismissals belong to this level and build.
local cache=setmetatable({},{__mode="k"})
local function context(c)
    local t=c.talents or {}
    local p=G.upgradeProfile(c)
    local weights={}
    for k,v in pairs(c.bookWeights or {}) do weights[#weights+1]=k.."="..tostring(v) end
    table.sort(weights)
    return table.concat({c.level or 0,p and p.name or "",p and p.phase or "",c.bookProfile or "",c.bookSet or "",
        t.group or 0,table.concat(t.points or {},"/"),c.bookStyle or "",table.concat(weights,",")},"|")
end
local function valid(c,a)
    return a and a.gear==c.gear and a.bags==c.bags and a.bankItems==c.bank and a.talents==c.talents
        and a.hidden==c.inboxHidden and a.skills==c.skills and a.weights==c.bookWeights
        and a.src==ns.UpgradeRows and a.level==c.level and a.style==c.bookStyle and a.profile==c.bookProfile
        and a.plan==G.plan(c) and a.context==context(c)
end
local buckets={"ready","bank","later","dismissed"}
function R.inbox(c)
    local a=cache[c]
    if valid(c,a) and J.clock()<a.untilTime then return a end
    a={ready=0,bank=0,later=0,dismissed=0,lists={{},{},{},{}},byID={},gear=c.gear,bags=c.bags,bankItems=c.bank,
        talents=c.talents,hidden=c.inboxHidden,skills=c.skills,weights=c.bookWeights,src=ns.UpgradeRows,level=c.level,
        style=c.bookStyle,profile=c.bookProfile,context=context(c),plan=G.plan(c),untilTime=J.clock()+20}
    cache[c]=a
    if not c.gear or not c.level or G.read(InCombatLockdown) then cache[c]=nil;return a end
    local hidden={}
    if c.inboxContext==a.context then
        for _,key in ipairs(c.inboxHidden or {}) do hidden[key]=true end
    end
    local function scan(ceiling)
        local rows=ns.UpgradeRows(c,5,nil,"Owned",ceiling)
        for _,r in ipairs(rows) do
            if r.storage and r.verdict=="Upgrade" and r.gain and r.gain>0 then
                local key=r.slot..":"..(r.link or r.id)
                local i=hidden[key] and 4 or ceiling and 3 or r.storage=="bank" and 2 or 1
                local info={raw=r,key=key,bucket=i,future=ceiling~=nil}
                a[buckets[i]]=a[buckets[i]]+1
                table.insert(a.lists[i],info)
                if a.byID[r.id]==nil then a.byID[r.id]=info else a.byID[r.id]=false end
            end
        end
    end
    scan()
    if c.level<60 then scan(60) end
    table.sort(a.lists[3],function(x,y)
        if x.raw.level~=y.raw.level then return x.raw.level<y.raw.level end
        return x.raw.gain>y.raw.gain
    end)
    return a
end
function R.restore(c) c.inboxContext=nil;c.inboxHidden=nil;cache[c]=nil end
local function toggle(c,info)
    local keys,ctx={},context(c)
    if c.inboxContext==ctx then
        for _,v in ipairs(c.inboxHidden or {}) do if v~=info.key then keys[#keys+1]=v end end
    end
    if info.bucket~=4 then keys[#keys+1]=info.key end
    if #keys>80 then table.remove(keys,1) end
    c.inboxHidden=keys;c.inboxContext=ctx
end
function R.inboxRows(c,m)
    local a=R.inbox(c)
    local out={}
    for _,info in ipairs(a.lists[m]) do
        local item=info.raw
        local r={}
        for k,v in pairs(item) do r[k]=v end
        r.raw=item
        r.kind=G.labels[r.slot]
        r.note=(info.future and "Level "..item.level.."   •   " or "")..(item.location or item.storage)
        r.value=string.format("+%.1f pts",item.gain)
        r.action=function(mouse)
            if mouse=="RightButton" then toggle(c,info) else I.open(c,item) end
        end
        out[#out+1]=r
    end
    local action=m==4 and "restore" or "dismiss"
    local empty=not c.gear and "Log in to scan equipment." or m==2 and not c.bankAt and "Open the bank to scan stored gear."
        or m==4 and "No current recommendations dismissed." or "No scored upgrades found here. Check unscored items in Upgrades."
    local profile,auto=G.upgradeProfile(c)
    local label=(auto and "" or "Plan only   •   ")..(profile and profile.name or "Unknown")
    return out,label.."   •   "..(m==2 and "Bank "..stamp(c.bankAt).."   •   " or "").."Compare gear. Right-click to "..action..".",empty
end
-- Stale data can schedule one deferred refresh. Never score items inside a tooltip callback.
local pending
function R.tooltip(tip,c,id)
    if not c.inboxTips or c~=J.player() or G.read(InCombatLockdown) then return end
    local a=cache[c]
    local current=valid(c,a)
    if (not current or J.clock()>=a.untilTime) and not pending and C_Timer and C_Timer.After then
        pending=true
        C_Timer.After(.2,function()
            pending=nil
            if c==J.player() and c.inboxTips and not G.read(InCombatLockdown) then ns.Trap("Gear tips",R.inbox,c) end
        end)
    end
    if not current then return end
    local v=a.byID[id]
    if not v or v.bucket==4 then return end
    local r=v.raw
    local s=v.future and "At level "..r.level or v.bucket==2 and "Bank copy" or "Bag copy"
    tip:AddLine(s.."   •   "..G.labels[r.slot]..string.format("   +%.1f estimated points",r.gain),.47,.9,.71,true)
end
