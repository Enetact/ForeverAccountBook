-- Fresh wallet observations only. Context describes where a change was seen.
local _,ns=...
local G,J=ns.Gear,ns.Journey
local C={};ns.Cashflow=C
local maxRows,maxDays=200,30
local sessions=setmetatable({},{__mode="k"})
local selected=setmetatable({},{__mode="k"})
local periods={{"Today",1},{"7 days",7},{"30 days",30},{"Session",0}}
local labels={merchant="At vendor",auction="At auction",mail="At mailbox",quest="With turn-in",
    instance="In instance",mixed="Mixed context",other="Unclassified"}
local icons={merchant=133784,auction=133785,mail=133633,quest=134332,instance=133739}
local function valid(x)
    return (not issecretvalue or not issecretvalue(x)) and type(x)=="number" and x>=0 and x<1e15 and math.floor(x)==x
end
-- Day-of-year plus the days through the previous year. Keep local calendar
-- ranges stable through daylight-saving transitions and leap days.
local function day(at)
    local y=tonumber(date("%Y",at))-1
    return 365*y+math.floor(y/4)-math.floor(y/100)+math.floor(y/400)+tonumber(date("%j",at))
end
local function stamp(at) return date("%d %b %H:%M",at) end
local function signed(n) return (n>0 and "+" or "")..J.money(n) end
local function totals(at) return {at=at,income=0,spent=0,net=0,count=0} end
local function add(t,other)
    for _,k in ipairs({"income","spent","net","count"}) do t[k]=t[k]+other[k] end
end
local function update(t,delta,kind)
    t.net=t.net+delta;t.count=t.count+1
    if delta>0 then t.income=t.income+delta else t.spent=t.spent-delta end
    if kind then
        t.categories=t.categories or {}
        local cat=t.categories[kind] or totals()
        t.categories[kind]=cat;update(cat,delta)
    end
end
local function fold(dst,t)
    add(dst,t)
    for kind,src in pairs(t.categories or {}) do
        local cat=dst.categories[kind] or totals()
        dst.categories[kind]=cat;add(cat,src)
    end
end
local function point(bins,key,at)
    local t=bins[#bins]
    if not t or t.key~=key then t=totals(at);t.key=key;bins[#bins+1]=t end
    t.last=at
    return t
end
-- No event arguments, recipients or merchant identities are recorded.
local windows={}
local opens,closes={},{}
local frame=CreateFrame("Frame")
for kind,prefix in pairs({merchant="MERCHANT",auction="AUCTION_HOUSE",mail="MAIL"}) do
    local show,close=prefix.."_SHOW",prefix.."_CLOSED"
    local ok,registered=pcall(frame.RegisterEvent,frame,close)
    if ok and registered~=false then
        opens[show]=kind;closes[close]=kind
        pcall(frame.RegisterEvent,frame,show)
    end
end
for _,e in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LOGOUT"}) do pcall(frame.RegisterEvent,frame,e) end
frame:SetScript("OnEvent",function(_,event)
    if opens[event] then windows[opens[event]]=true
    elseif closes[event] then windows[closes[event]]=nil
    else
        windows={}
        local c=J.player()
        if c and event=="PLAYER_LOGOUT" then sessions[c]=nil end
    end
end)
local function context(flags,s,run)
    local kind=flags and flags.completed and "quest"
    for k in pairs(windows) do
        if kind then return "mixed" end
        kind=k
    end
    return kind or (run and s.run==run and "instance") or "other"
end
local function removeOld(rows,first)
    local i=1
    while rows[i] and rows[i].key<first do i=i+1 end
    if i==1 then return end
    local n=#rows
    for k=i,n do rows[k-i+1]=rows[k] end
    for k=n-i+2,n do rows[k]=nil end
end
local function sessionPoint(s,now)
    local block=math.floor((now-s.at)/900)
    local list=s.bins
    local t=point(list,block,now)
    if #list>12 then
        -- Roll older blocks together so the chart still reconciles to the session.
        local a=table.remove(list,1)
        add(list[1],a);list[1].at=a.at
    end
    return t
end
function C.capture(c,now,flags,recent)
    if not c or c~=J.player() then return end
    local s=sessions[c]
    local money=recent and recent.money
    if c.cashPaused or not valid(now) or not valid(money) or G.read(InCombatLockdown) then
        if s then s.balance=nil;s.run=nil end
        return
    end
    local book=c.cashBook or {rows={},daily={},serial=0}
    local last=book.daily[#book.daily]
    local key=day(now)
    if last and (last.last>now or last.key>key) then
        if s then s.balance=nil;s.run=nil end
        return
    end
    local journal=J.sessions[c]
    if not s or s.journal~=journal then
        book.serial=book.serial+1
        s=totals(now);s.bins={};s.id=book.serial;s.journal=journal
        sessions[c]=s
    end
    c.cashBook=book
    if not last or last.key<key then
        removeOld(book.daily,key-maxDays+1)
        removeOld(book.rows,key-maxDays+1)
    end
    local d=point(book.daily,key,now)
    local block=sessionPoint(s,now)
    local run=journal and journal.run
    if s.balance and money~=s.balance then
        local delta=money-s.balance
        local kind=context(flags,s,run)
        update(s,delta,kind);update(d,delta,kind);update(block,delta)
        if #book.rows>=maxRows then table.remove(book.rows,1) end
        book.rows[#book.rows+1]={at=now,key=key,session=s.id,kind=kind,delta=delta,balance=money}
    end
    s.balance=money;s.run=run;s.last=now
end

local function period(c) return periods[c.cashPeriod] or periods[2] end
function C.cycle(c,mouse)
    local step=mouse=="RightButton" and -1 or 1
    c.cashPeriod=1+((periods[c.cashPeriod] and c.cashPeriod or 2)-1+step)%#periods
    selected[c]=nil
end
local function model(c)
    c=c or {}
    local range=period(c)
    local now=J.clock()
    local a=totals()
    a.period=range[1];a.days=range[2];a.paused=c.cashPaused or false;a.known=false
    a.goal=c.cashReserve;a.balance=valid(c.money) and c.money or nil
    a.categories={};a.rows={};a.bins={};a.truncated=false
    local book=c.cashBook
    if not book then return a end
    local first=day(now)-a.days+1
    local s=sessions[c]
    if a.days==0 then
        if not s or c~=J.player() or s.last>now then return a end
        fold(a,s);a.known=true
        for _,b in ipairs(s.bins) do
            local bin=point(a.bins,b.key,b.at)
            bin.last=b.last;add(bin,b)
        end
    else
        local width=math.ceil(a.days/12)
        for _,d in ipairs(book.daily) do
            if d.key>=first and d.last<=now then
                a.known=true;fold(a,d)
                local bin=point(a.bins,math.floor((d.key-first)/width),d.at)
                bin.last=d.last;add(bin,d)
            end
        end
    end
    if a.known then
        for i=#book.rows,1,-1 do
            local x=book.rows[i]
            if x.at<=now and (a.days==0 and x.session==s.id or a.days>0 and x.key>=first) then
                a.rows[#a.rows+1]=x
            end
        end
        a.truncated=a.count>#a.rows
    end
    return a
end
function C.summary(c) return model(c) end
function C.series(c)
    local a=model(c)
    for _,b in ipairs(a.bins) do
        b.name=date(a.days==0 and "%H:%M" or "%d %b",b.at)
        b.extra=stamp(b.at).." to "..stamp(b.last).."\n"..b.count.." observed changes"
            .."\nIn   "..J.money(b.income).."\nOut   "..J.money(b.spent).."\nNet   "..signed(b.net)
    end
    return a.bins
end

local function row(name,note,kind,value,action,icon)
    return {name=name,note=note,kind=kind,value=value,action=action,icon=icon or 133785}
end
local function go(m) return function() ns.Navigate(104,m) end end
local function details(c,key)
    return function() selected[c]=key;ns.Navigate(104,2) end
end
local function balance(r,n)
    r.verdict=n>0 and "Upgrade" or n<0 and "Downgrade" or nil
    return r
end
local function amount(a) return "In  "..J.money(a.income).."    •    Out  "..J.money(a.spent) end
local function reserve(c,a)
    local target=a.goal
    if not target then return row("Set a reserve","Save toward a mount, spell training or gear.","Options","Choose",go(4),133784) end
    local gap=a.balance and target-a.balance
    local r=row("Gold reserve",J.money(target).." target   •   "..(gap and (gap>0 and J.money(gap).." left" or "Reached") or "Check wallet"),
        "After reserve",gap and J.money(math.max(0,-gap)) or "Unknown",go(4),133784)
    r.progress=gap and math.min(a.balance/target,1) or nil
    return r
end
local function summaryRows(c,a)
    local rows={}
    if a.known then
        rows[1]=balance(row("Recorded changes",amount(a),a.count.." changes",signed(a.net),details(c)),a.net)
        local biggest
        for _,x in ipairs(a.rows) do if not biggest or math.abs(x.delta)>math.abs(biggest.delta) then biggest=x end end
        if biggest then
            rows[2]=balance(row("Largest saved change",stamp(biggest.at).."   •   "..labels[biggest.kind],
                "Changes",signed(biggest.delta),details(c,biggest.kind),icons[biggest.kind]),biggest.delta)
        end
    else
        local note=a.days==0 and c~=J.player() and "Session totals are available on the active character." or
            a.paused and "Resume recording in Options." or "Log in for a wallet sample. Try a longer range."
        rows[1]=row("No observation",note,"Ledger","Options",go(4),134063)
    end
    rows[#rows+1]=reserve(c,a)
    rows[#rows+1]=row("Review categories","A context can contain several events or unrelated transfers.","Breakdown","Open",go(3),134939)
    return rows,a.paused and "Recording paused. Open Options to resume." or "Wallet changes can combine events. Check Categories for context."
end
local function categories(c,a)
    local rows={}
    for k,t in pairs(a.categories) do
        local r=balance(row(labels[k],amount(t),t.count.." changes",signed(t.net),details(c,k),icons[k]),t.net)
        r.extra="Open retained details for this context.\nThe recorded location cannot establish the cause of a wallet change."
        rows[#rows+1]=r
    end
    table.sort(rows,function(x,y) return x.name<y.name end)
    return rows,"Read only. Labels show where a change was observed. AccountBook never moves gold.","No recorded wallet changes for this period."
end
local function changes(c,a)
    local active=selected[c]
    local rows={}
    if active then rows[1]=row("Show all contexts","Selected   •   "..labels[active],"Filter","Clear",function() selected[c]=nil;return true end,134063) end
    for _,x in ipairs(a.rows) do
        if not active or x.kind==active then
            local r=balance(row(stamp(x.at),"Wallet   "..J.money(x.balance-x.delta).."   to   "..J.money(x.balance),
                labels[x.kind],signed(x.delta),details(c,x.kind),icons[x.kind]),x.delta)
            r.extra="Observed change between two fresh balances. Multiple events may have been combined.\nClick to filter by context."
            rows[#rows+1]=r
        end
    end
    if active and #rows==1 then return rows,"No retained details in this context. Clear the filter to see other changes." end
    return rows,a.truncated and "Some older details rolled off. Daily and session totals include them." or
        "Newest first. Select a row to isolate its context.","No wallet changes recorded in this range."
end
local goals={0,1,5,10,25,50,100,250,500,1000,2500,5000,10000}
local pending=setmetatable({},{__mode="k"})
local function options(c,a)
    local rows={}
    rows[1]=row("Period","Click to advance. Right-click for the previous period.","Range",a.period,function(mouse) C.cycle(c,mouse) end)
    local gold=math.floor((a.goal or 0)/10000)
    local function save(n) c.cashReserve=n>0 and math.min(n,10000)*10000 or nil end
    rows[2]=row("Reserve target","Cycle gold targets. Right-click to step back. Zero turns it off.","Reserve",
        a.goal and gold.."g" or "Off",function(mouse)
            if mouse=="RightButton" then
                for i=#goals,1,-1 do if goals[i]<gold then save(goals[i]);return end end
                save(goals[#goals])
            else
                for _,n in ipairs(goals) do if n>gold then save(n);return end end
                save(0)
            end
        end,133784)
    rows[3]=row("Adjust reserve","Add 1g or subtract with right-click. Shift changes 10g.","Wallet",J.money(a.balance),function(mouse)
        local step=G.read(IsShiftKeyDown) and 10 or 1
        save(gold+(mouse=="RightButton" and -step or step))
    end)
    rows[4]=row("Record changes","A pause breaks the measuring interval. Resume with a fresh scan.","This character",
        a.paused and "Off" or "On",function()
            c.cashPaused=not c.cashPaused
            if sessions[c] then sessions[c].balance=nil;sessions[c].run=nil end
        end,134063)
    rows[5]=row("Account wealth","Open the saved balance overview for all characters.","Wealth","Open",function() ns.Navigate(94) end)
    local confirm=pending[c] and pending[c]>J.clock()
    rows[6]=row("Clear gold ledger",confirm and "Right-click again within 10 seconds. Keeps your reserve and account history."
        or "Right-click twice to clear this character's gold ledger only.","Local data",confirm and "Confirm" or "Clear",function(mouse)
        if mouse~="RightButton" then pending[c]=nil;return end
        local now=J.clock()
        if not pending[c] or pending[c]<=now then pending[c]=now+10;return end
        sessions[c]=nil;selected[c]=nil;pending[c]=nil;c.cashBook=nil
    end,134063)
    return rows,"Reserve is a guide only. Spending and buying remain under your control."
end
function C.rows(c,m)
    if not c then return {},"","Choose a character." end
    local a=model(c)
    if m==2 then return changes(c,a)
    elseif m==3 then return categories(c,a)
    elseif m==4 then return options(c,a) end
    return summaryRows(c,a)
end
