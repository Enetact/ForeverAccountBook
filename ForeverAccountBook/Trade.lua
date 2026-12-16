-- Passive observations only. No queries, transactions or interactions with game controls.
local _,ns=...
local trades=C_TradeSkillUI or {}
local bank,containers=C_Bank or {},C_Container or {}
local ah=C_AuctionHouse or {}
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f,g,h=pcall(fn,...)
    if not ok then return end
    if issecretvalue and (issecretvalue(a) or issecretvalue(b) or issecretvalue(c) or issecretvalue(d)
        or issecretvalue(e) or issecretvalue(f) or issecretvalue(g) or issecretvalue(h)) then return end
    return a,b,c,d,e,f,g,h
end
local function num(x)
    if (not issecretvalue or not issecretvalue(x)) and type(x)=="number" and x==x and x>=0 and x<1e18 then return x end
end
local function str(x)
    if (not issecretvalue or not issecretvalue(x)) and type(x)=="string" and x~="" then return x end
end
local function fromLink(s) return str(s) and tonumber(s:match("item:(%d+)")) end
local function item(id,qty,link,icon,name)
    id=num(id) or fromLink(link)
    if not id or id<1 or not num(qty) or qty<1 then return end
    link=str(link)
    return {id=id,count=qty,link=link,icon=num(icon) or str(icon),
        name=str(name) or (link and link:match("%[(.-)%]"))}
end
local names={}
local function itemName(i)
    if i.name then return i.name end
    if not names[i.id] then
        names[i.id]=str(read(C_Item and C_Item.GetItemNameByID,i.id)) or
            str(read(C_Item and C_Item.GetItemInfo or GetItemInfo,i.id))
    end
    return names[i.id] or ("Item #"..i.id)
end
local function stamp(t) return t and date("%d %b %H:%M",t) or "Unseen" end
local function gold(v)
    if not v then return "Unknown" end
    local a=math.abs(v)
    return (v<0 and "-" or "")..math.floor(a/10000).."g "..(math.floor(a/100)%100).."s "..(a%100).."c"
end

-- Only learned, personal recipes. Preserve the previous profession on partial loads.
local function modern()
    if read(trades.IsTradeSkillLinked) or read(trades.IsTradeSkillGuild)
        or read(trades.IsNPCCrafting) or read(trades.IsDataSourceChanging)
        or read(trades.IsTradeSkillReady)==false then return end
    local ids=read(trades.GetAllRecipeIDs)
    local base=read(trades.GetBaseProfessionInfo) or read(trades.GetChildProfessionInfo)
    local _,fallback=read(trades.GetTradeSkillLine)
    local name=base and str(base.professionName) or str(fallback)
    if not name and ids and ids[1] then
        local p=read(trades.GetProfessionInfoByRecipeID,ids[1])
        if p then name=str(p.professionName) end
    end
    if type(ids)~="table" or not name then return end
    local list,seen={},{}
    for _,id in ipairs(ids) do
        local v=read(trades.GetRecipeInfo,id)
        if not num(id) or not v or v.learned==nil then return end
        if v.learned and not seen[id] then
            seen[id]=true
            local sch=read(trades.GetRecipeSchematic,id,false)
            if not sch or not sch.reagentSlotSchematics then return end
            local r={name=str(v.name) or str(sch.name) or ("Recipe #"..id),icon=num(v.icon) or num(sch.icon),
                key="s"..id,output=num(sch.outputItemID),madeMin=num(sch.quantityMin),madeMax=num(sch.quantityMax),mats={}}
            for _,s in ipairs(sch.reagentSlotSchematics) do
                if s.required~=false then
                    local choices=s.reagents or {}
                    local id=choices[1] and choices[1].itemID
                    local m=item(id,s.quantityRequired)
                    if m then r.mats[#r.mats+1]=m else r.partial=true end
                    if #choices>1 then r.choices=true end
                end
            end
            list[#list+1]=r
        end
    end
    return name,list
end
local function classic()
    if read(IsTradeSkillLinked) or read(IsTradeSkillGuild) then return end
    local name=read(GetTradeSkillLine)
    local size=read(GetNumTradeSkills)
    if not str(name) or not num(size) then return end
    local list={}
    for i=1,size do
        local title,kind=read(GetTradeSkillInfo,i)
        if not title then return end
        if kind~="header" and kind~="subheader" then
            local n=read(GetTradeSkillNumReagents,i)
            if not num(n) then return end
            local low,high=read(GetTradeSkillNumMade,i)
            local r={name=title,key="c"..name.."/"..title,icon=num(read(GetTradeSkillIcon,i)),madeMin=num(low),madeMax=num(high),
                output=fromLink(read(GetTradeSkillItemLink,i)),mats={}}
            for j=1,n do
                local label,icon,qty=read(GetTradeSkillReagentInfo,i,j)
                local link=read(GetTradeSkillReagentItemLink,i,j)
                local m=item(nil,qty,link,icon,label)
                if not m then return end
                r.mats[#r.mats+1]=m
            end
            list[#list+1]=r
        end
    end
    return name,list
end
local function recipes(t,now)
    local n,rows
    if trades.GetAllRecipeIDs and trades.GetRecipeSchematic then n,rows=modern() else n,rows=classic() end
    if not n or #rows==0 then return end
    t.book=t.book or {}
    t.book[n]={rows=rows,at=now}
    return true
end

-- Mail records deliberately omit sender, subject, text and recipient.
local function mail(t,now)
    local n,total=read(GetInboxNumItems)
    if not num(n) or (n==0 and total and total>0) or read(C_Mail and C_Mail.IsCommandPending) then return end
    local rows={}
    for i=1,n do
        local _,_,_,_,money,cod,days,attachments=read(GetInboxHeaderInfo,i)
        if not num(days) or not num(money) or not num(cod) then return end
        local r={money=money,cod=cod,expires=now+math.floor(days*86400),items={}}
        if attachments and attachments~=0 then
            for j=1,(ATTACHMENTS_MAX_RECEIVE or 16) do
                local name,id,texture,count=read(GetInboxItem,i,j)
                if id or name then
                    local v=item(id,count,read(GetInboxItemLink,i,j),texture,name)
                    if not v then return end
                    r.items[#r.items+1]=v
                end
            end
            if #r.items==0 or (num(attachments) and #r.items~=attachments) then return end
        end
        rows[#rows+1]=r
    end
    t.mail={rows=rows,at=now,total=num(total) or n}
    return true
end
local function auctions(t,now)
    if read(ah.HasFullOwnedAuctionResults)==false then return end
    local src=read(ah.GetOwnedAuctions)
    local n=read(ah.GetNumOwnedAuctions)
    if type(src)~="table" then
        if not num(n) then return end
        src={}
        for i=1,n do
            local entry=read(ah.GetOwnedAuctionInfo,i)
            if not entry then return end
            src[i]=entry
        end
    end
    if n and #src~=n then return end
    local rows={}
    for _,a in ipairs(src) do
        local v=item(a.itemKey and a.itemKey.itemID,a.quantity,a.itemLink)
        if not v then return end
        v.buyout=num(a.buyoutAmount)
        v.bid=num(a.bidAmount)
        v.sold=a.status==1
        v.expires=num(a.timeLeftSeconds) and now+a.timeLeftSeconds
        rows[#rows+1]=v
    end
    t.auctions={rows=rows,at=now}
    return true
end

-- One shared record per account. Require positive permission and every tab.
local function shared(t,now,db)
    local account=Enum and Enum.BankType and Enum.BankType.Account
    if not account or not read(bank.CanViewBank,account) then return end
    local tabs=read(bank.FetchPurchasedBankTabIDs,account)
    if not tabs or #tabs==0 or not containers.GetContainerItemInfo then return end
    local rows,seen={},{}
    for _,tab in ipairs(tabs) do
        local size=read(containers.GetContainerNumSlots,tab)
        if not num(size) or size==0 or seen[tab] then return end
        seen[tab]=true
        local used=0
        for s=1,size do
            local v=containers.GetContainerItemInfo(tab,s)
            if issecretvalue and issecretvalue(v) then return end
            if v then
                local r=item(v.itemID,v.stackCount,v.hyperlink,v.iconFileID,v.itemName)
                if not r then return end
                r.tab=tab
                rows[#rows+1]=r
                used=used+1
            end
        end
        local free=read(containers.GetContainerNumFreeSlots,tab)
        if free~=size-used then return end
    end
    db.sharedStock={rows=rows,at=now}
    return true
end
local function guildKey(c)
    local name,_,_,realm=read(GetGuildInfo,"player")
    if str(name) then return (str(realm) or c.realm or "").."/"..name end
end
local function guild(t,now,db,c)
    if read(C_GuildBank and C_GuildBank.IsGuildBankEnabled)==false then return end
    local k=guildKey(c)
    local tab=read(GetCurrentGuildBankTab)
    if not k or not num(tab) or tab<1 or not GetGuildBankItemInfo or not GetGuildBankItemLink then return end
    local name,_,allowed=read(GetGuildBankTabInfo,tab)
    if not allowed or not str(name) then
        if allowed==false and db.guildStock and db.guildStock[k] then
            db.guildStock[k][tab]=nil
            return true
        end
        return
    end
    local rows={}
    for i=1,(MAX_GUILDBANK_SLOTS_PER_TAB or 98) do
        local texture,count=GetGuildBankItemInfo(tab,i)
        if issecretvalue and (issecretvalue(texture) or issecretvalue(count)) then return end
        if texture then
            local v=item(nil,count,read(GetGuildBankItemLink,tab,i),texture)
            if not v then return end
            rows[#rows+1]=v
        end
    end
    db.guildStock=db.guildStock or {}
    db.guildStock[k]=db.guildStock[k] or {}
    db.guildStock[k][tab]={rows=rows,at=now,name=name}
    t.guild=k
    return true
end

local open,pending,queued={},{},false
local scan={recipes=recipes,mail=mail,auctions=auctions,shared=shared,guild=guild}
local function flush()
    queued=false
    local db=ForeverAccountBookDB
    local c=db and db.characters and db.characters[ns.key]
    local now=read(GetServerTime) or read(time)
    if not c or not now or read(InCombatLockdown) then return end
    local todo,changed=pending,false
    pending={}
    c.trade=c.trade or {}
    for key in pairs(todo) do
        if open[key] then
            local trap=ns.Trap or function(_,fn,...) return pcall(fn,...) end
            local ok,done=trap("Trade "..key,scan[key],c.trade,now,db,c)
            if ok and done then changed=true end
        end
    end
    if changed and ns.Journey then
        ns.Trap("Trade reminders",ns.Journey.trade,c)
        ns.Journey.flush()
    end
    if changed and ns.Changed then ns.Changed() end
end
local modes={
    TRADE_SKILL_SHOW="+recipes",TRADE_SKILL_CLOSE="-recipes",TRADE_SKILL_LIST_UPDATE="recipes",
    TRADE_SKILL_DATA_SOURCE_CHANGED="recipes",TRADE_SKILL_DATA_SOURCE_CHANGING="resetRecipes",
    TRADE_SKILL_NAME_UPDATE="recipes",
    MAIL_SHOW="!mail",MAIL_CLOSED="-mail",MAIL_INBOX_UPDATE="mail",
    AUCTION_HOUSE_SHOW="!auctions",AUCTION_HOUSE_CLOSED="-auctions",OWNED_AUCTIONS_UPDATED="auctions",
    BANKFRAME_OPENED="+shared",BANKFRAME_CLOSED="-shared",PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED="shared",
    BAG_UPDATE_DELAYED="shared",BANK_TABS_CHANGED="shared",
    GUILDBANKFRAME_OPENED="!guild",GUILDBANKFRAME_CLOSED="-guild",GUILDBANKBAGSLOTS_CHANGED="guild",
    PLAYER_REGEN_ENABLED="resume",PLAYER_LOGIN="identity",PLAYER_GUILD_UPDATE="identity",PLAYER_LOGOUT="logout"
}
local events=CreateFrame("Frame")
for event in pairs(modes) do pcall(events.RegisterEvent,events,event) end
events:SetScript("OnEvent",function(_,event)
    local mode=modes[event]
    if mode=="logout" then open,pending={},{};return end
    if mode=="resetRecipes" then pending.recipes=nil;return end
    if mode=="identity" then
        local db=ForeverAccountBookDB
        local c=db and db.characters and db.characters[ns.key]
        if c and c.trade and GetGuildInfo then c.trade.guild=guildKey(c) end
        return
    end
    if mode~="resume" then
        local op,key=mode:sub(1,1),mode:sub(2)
        if op=="-" then open[key],pending[key]=nil,nil; return end
        if op=="!" then open[key],pending[key]=true,nil; return end
        if op=="+" then open[key]=true else key=mode end
        if not open[key] then return end
        pending[key]=true
    end
    if queued or not next(pending) then return end
    queued=true
    if C_Timer and C_Timer.After then C_Timer.After(.3,flush) else flush() end
end)

-- Materials are pooled once per item ID then allocated to the whole plan.
-- Guild goods, listings, attachments and worn items never count towards stock.
local function inventory(db,c)
    local stock,partial={},false
    local function add(source,label,own)
        if not source then partial=true; return end
        for _,v in ipairs(source) do
            local i=stock[v.id] or {total=0,own=0,holders={}}
            stock[v.id]=i
            i.total=i.total+v.count
            if own then i.own=i.own+v.count end
            i.holders[label]=(i.holders[label] or 0)+v.count
        end
    end
    for _,a in pairs(db.characters) do
        local label=a.name..(a.realm and (" ("..a.realm..")") or "")
        add(a.bags,label.." bags",a==c)
        add(a.bank,label.." bank",a==c)
    end
    if db.sharedStock then add(db.sharedStock.rows,"Shared",false) end
    return stock,partial
end
local function change(t,key)
    return function(mouse)
        t.plan=t.plan or {}
        local n=read(IsShiftKeyDown) and 5 or 1
        local qty=(t.plan[key] or 0)+(mouse=="RightButton" and -n or n)
        t.plan[key]=qty>0 and math.min(999,qty) or nil
    end
end
function ns.AdjustCraftPlan(c,key,button)
    if c.trade and key then change(c.trade,key)(button) end
end
local function crafts(c,db,t,mode)
    local rows,needs={},{}
    local stock,partial
    if mode~="recipes" then stock,partial=inventory(db,c) end
    local plans,incomplete=0,0
    for profession,list in pairs(t.book or {}) do
        for _,r in ipairs(list.rows) do
            local qty=t.plan and t.plan[r.key] or 0
            if qty>0 then plans=plans+1 end
            if mode=="recipes" then
                local parts={}
                for _,m in ipairs(r.mats) do parts[#parts+1]=m.count.." × "..itemName(m) end
                local note=#parts>0 and table.concat(parts,", ") or "No item reagents recorded"
                if r.partial then note=note.."  •  Check additional requirements" end
                if r.choices then note=note.."  •  First reagent option" end
                rows[#rows+1]={name=r.name,kind=profession,value=qty>0 and (qty.." crafts") or "+ Plan",
                    note=note.."  •  "..stamp(list.at),icon=r.icon,action=change(t,r.key),keywords=r.key.." "..(r.output or "")}
            elseif qty>0 then
                if r.partial or r.choices then incomplete=incomplete+1 end
                for _,m in ipairs(r.mats) do
                    local want=needs[m.id] or {item=m,n=0,recipes={}}
                    want.n=want.n+m.count*qty
                    want.recipes[#want.recipes+1]=r.name.." ×"..qty
                    needs[m.id]=want
                end
            end
        end
    end
    if mode=="recipes" then
        table.sort(rows,function(a,b)
            if a.kind~=b.kind then return a.kind<b.kind end
            return a.name<b.name
        end)
        return rows,"Click to add a craft. Right-click to subtract. Hold Shift for five.",
            "Open a learned crafting profession to record its recipes."
    end
    for id,w in pairs(needs) do
        local s=stock[id] or {own=0,total=0,holders={}}
        local short=math.max(0,w.n-s.total)
        if mode=="materials" or short>0 then
            local owners={}
            for name,n in pairs(s.holders) do owners[#owners+1]=name.." ×"..n end
            table.sort(owners)
            table.sort(w.recipes)
            local summary=s.own.." here  •  "..s.total.." account  •  "..w.n.." required"
            if #owners>0 then summary=summary.."\n"..table.concat(owners,", ") end
            rows[#rows+1]={name=itemName(w.item),kind="Item #"..id,link=w.item.link,icon=w.item.icon,
                note=summary.."\n"..table.concat(w.recipes,", "),progress=math.min(1,s.total/w.n),
                value=short>0 and ("Need "..short) or (s.own>=w.n and "Covered" or "Transfer")}
        end
    end
    table.sort(rows,function(a,b) if a.progress~=b.progress then return a.progress<b.progress end;return a.name<b.name end)
    local hint=partial and "Unscanned storage. Check totals before buying." or "Recorded stock only. Check binding and transfer limits."
    if incomplete>0 then hint="Some plans use first-choice or partial reagents. Verify in game." end
    local empty=plans==0 and "Select a recipe to start a plan." or
        (incomplete>0 and "Check special requirements in the profession window." or "No missing recorded reagents.")
    return rows,hint,empty
end

local function commerce(t,mode)
    local data,rows=t[mode],{}
    if not data then
        return rows,"Recorded only while visiting the service.",mode=="mail" and
            "Open your mailbox and wait for it to load." or "Open My Auctions to record your listings."
    end
    local info="Last scan  •  "..stamp(data.at)
    if mode=="mail" then info=info.."  •  "..#data.rows.." / "..data.total.." loaded  •  Read only. No mail or gold is moved." end
    for i,r in ipairs(data.rows) do
        local expires=r.expires and "  •  Expires "..stamp(r.expires) or ""
        if mode=="mail" then
            local items={}
            for _,v in ipairs(r.items) do items[#items+1]=itemName(v).." ×"..v.count end
            local label=(r.cod>0 and "COD "..gold(r.cod) or "Attached "..gold(r.money))
            rows[#rows+1]={name=items[1] or ("Message #"..i),note=label..expires.."\n"..table.concat(items,", "),
                kind="Inbox #"..i,value=#items.." stacks",icon=r.items[1] and r.items[1].icon}
        else
            local price=(r.buyout and r.buyout>0) and r.buyout or r.bid
            rows[#rows+1]={name=itemName(r).." ×"..r.count,kind=r.sold and "Sold" or (r.expires and r.expires<=(read(GetServerTime) or read(time) or 0)) and "Refresh" or "Listed",
                note="Bid "..gold(r.bid).."  •  Buyout "..gold(r.buyout)..expires,
                value=gold(price),link=r.link,keywords=tostring(r.id)}
        end
    end
    return rows,info,"No entries at the last scan."
end
local function storage(db,t)
    local rows={}
    local function add(data,name)
        if not data then return end
        for _,v in ipairs(data.rows) do
            rows[#rows+1]={name=itemName(v),note=stamp(data.at).."  •  Item #"..v.id,icon=v.icon,link=v.link,
                kind=v.tab and ("Shared bag "..v.tab) or name,value="×"..v.count}
        end
        if #data.rows==0 then rows[#rows+1]={name=name,note=stamp(data.at),kind="Observed",value="Empty"} end
    end
    add(db.sharedStock,"Shared vault")
    local g=t.guild and db.guildStock and db.guildStock[t.guild]
    for _,tab in pairs(g or {}) do add(tab,"Guild • "..tab.name) end
    return rows,"Visible shared tabs and visited guild tabs only. Last observations.",
        "No shared or guild tabs recorded. Availability depends on your realm."
end
local function economy(db)
    local rows={}
    local total,n,days=0,0,{}
    for _,a in pairs(db.characters) do
        if a.money then total=total+a.money;n=n+1 end
        for _,day in ipairs((a.history and a.history.days) or {}) do
            if day.last.money and day.opening.money then
                local d=days[day.date] or {n=0,net=0,people={}}
                local delta=day.last.money-day.opening.money
                d.net=d.net+delta
                d.n=d.n+1
                d.people[#d.people+1]=a.name.." "..gold(delta)
                days[day.date]=d
            end
        end
    end
    for dateKey,d in pairs(days) do
        table.sort(d.people)
        rows[#rows+1]={name=dateKey,kind=d.n.." observed",value=gold(d.net),note=table.concat(d.people,"   •   ")}
    end
    table.sort(rows,function(a,b) return a.name>b.name end)
    while #rows>30 do table.remove(rows) end
    table.insert(rows,1,{name="Account cash",kind=n.." balances",value=gold(n>0 and total or nil),
        note="Last known character balances. Excludes mail, listings and shared funds."})
    return rows,"Net change across observed characters. Offline transfers can lag.",""
end

function ns.TradeRows(c,mode)
    local db=ForeverAccountBookDB
    if not c or not db or not db.characters then return {},"","No character data." end
    c.trade=c.trade or {}
    if mode=="mail" or mode=="auctions" then return commerce(c.trade,mode) end
    if mode=="storage" then return storage(db,c.trade) end
    if mode=="economy" then return economy(db) end
    return crafts(c,db,c.trade,mode)
end
