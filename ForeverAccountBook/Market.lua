-- Sample loaded AH details only. Saved records hold aggregate prices, never auction or seller IDs.
local _,ns=...
local A,I=C_AuctionHouse or {},C_Item or {}
local MAX_ITEMS,MAX_WATCH,MAX_SAMPLES=180,40,24
local TTL,LIFE=1800,30*86400
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and not (issecretvalue and issecretvalue(v)) then return v end
end
local function public(x) return not (issecretvalue and issecretvalue(x)) end
local function num(x)
    if public(x) and type(x)=="number" and x>=0 and x<1e14 and x==math.floor(x) then return x end
end
local function positive(x) if num(x) and x>0 then return x end end
local function str(x)
    if public(x) and type(x)=="string" and #x>0 and #x<=180 and not x:find("[|%c]") then return x end
end
local function now() return positive(read(GetServerTime)) or positive(read(time)) end
local function storage(c)
    c.market=c.market or {items={},watch={}}
    return c.market
end
local function cachedName(id)
    if read(I.IsItemDataCachedByID,id)==false then return end
    return str(read(I.GetItemNameByID or I.GetItemInfo or GetItemInfo,id))
end
local function itemName(m,id)
    local v=m.items[id]
    return (v and v.name) or str(m.watch[id]) or cachedName(id) or ("Item #"..id)
end
local function prune(m,t,adding)
    local count,oldest,key=0,nil,nil
    for id,v in pairs(m.items) do
        local samples=v.samples
        while #samples>0 and t-samples[1].at>=LIFE do table.remove(samples,1) end
        if #samples==0 then m.items[id]=nil
        else
            count=count+1
            if not m.watch[id] and (not oldest or samples[#samples].at<oldest) then
                oldest,key=samples[#samples].at,id
            end
        end
    end
    if adding and not m.items[adding] and count>=MAX_ITEMS and key then m.items[key]=nil end
end
local function standard(key)
    if not public(key) or type(key)~="table" then return end
    for _,field in ipairs({"itemSuffix","battlePetSpeciesID"}) do
        local n=key[field]
        if not public(n) or (n~=nil and n~=0) then return end
    end
    return positive(key.itemID)
end
local function consider(r,id,commodity)
    if not public(r) or type(r)~="table" or not public(r.containsOwnerItem) or r.containsOwnerItem~=false
       or not public(r.containsAccountItem) or r.containsAccountItem~=false then return end
    local count=positive(r.quantity)
    if not count then return end
    local price
    if commodity then
        if not public(r.itemID) or (r.itemID~=nil and r.itemID~=id) then return end
        if not public(r.numOwnerItems) or (r.numOwnerItems~=nil and r.numOwnerItems~=0) then return end
        price=positive(r.unitPrice)
    else
        if not public(r.itemKey) or (r.itemKey~=nil and standard(r.itemKey)~=id) then return end
        if not public(r.containsSocketedItem) or r.containsSocketedItem then return end
        local total=positive(r.buyoutAmount)
        if total then price=math.ceil(total/count) end
    end
    if not price or not public(r.timeLeftSeconds) then return end
    local left=r.timeLeftSeconds
    if left~=nil and not positive(left) then return end
    return price,count,math.min(TTL,left or TTL)
end
local function record(c,id,rows,commodity)
    local t=now()
    if not t or not id then return end
    local best
    for _,r in ipairs(rows) do
        local price,count,left=consider(r,id,commodity)
        if price and (not best or price<best.price) then
            best={at=t,price=price,count=count,expires=t+left,kind=commodity and "Commodity" or "Buyout"}
        elseif price and price==best.price then
            best.count=best.count+count
            best.expires=math.min(best.expires,t+left)
        end
    end
    if not best then
        local v=c.market and c.market.items[id]
        if v then v.missing=t end
        return
    end
    local m=storage(c)
    prune(m,t,id)
    local v=m.items[id] or {samples={}}
    m.items[id]=v
    v.name=v.name or cachedName(id)
    v.missing=nil
    local a=v.samples
    -- Multiple result fragments in the same five minutes replace an observation.
    if #a>0 and math.floor(t/300)==math.floor(a[#a].at/300) then a[#a]=best
    else a[#a+1]=best end
    if #a>MAX_SAMPLES then table.remove(a,1) end
end
function ns.MarketObserve(c,key,rows)
    record(c,standard(key),rows,false)
end
function ns.MarketCommodities(c,id)
    if not positive(id) then return end
    local n=num(read(A.GetNumCommoditySearchResults,id))
    if not n then return end
    local rows={}
    for i=1,math.min(n,300) do rows[#rows+1]=read(A.GetCommoditySearchResultInfo,id,i) end
    if #rows>0 or n==0 then record(c,id,rows,true) end
end

local function gold(n)
    if not n then return "Unknown" end
    local v=math.abs(n)
    local sign=n<0 and "-" or ""
    if v>=10000 then return sign..string.format("%dg %02ds %02dc",math.floor(v/10000),math.floor(v/100)%100,v%100) end
    if v>=100 then return sign..string.format("%ds %02dc",math.floor(v/100),v%100) end
    return sign..v.."c"
end
local function age(t,at)
    local d=math.max(0,t-at)
    if d<60 then return "now" end
    if d<3600 then return math.floor(d/60).."m ago" end
    if d<86400 then return math.floor(d/3600).."h ago" end
    return math.floor(d/86400).."d ago"
end
local function quote(m,id,t,qty)
    local v=m.items[id]
    local s=v and v.samples[#v.samples]
    if not s then return nil,"Unseen" end
    if v.missing then return nil,"Unavailable",s end
    if t<s.at or t>=s.expires then return nil,"Stale",s end
    if qty and s.count<qty then return nil,"Low supply",s end
    return s.price,"Fresh",s
end
-- Other planners can use the same expiry and quantity checks as Craft margins.
function ns.MarketQuote(c,id,quantity,at)
    if not c or not c.market or not c.market.items or not positive(id) then return nil,"Unseen" end
    return quote(c.market,id,at or now() or 0,quantity)
end
local function row(name,note,kind,value,action)
    return {name=name,note=note,kind=kind,value=value,action=action}
end
local function say(s) if ns.Planner then ns.Planner.message=s end end
local selected,recipe={},{}
function ns.MarketWatch(c,id,name)
    if not c or not positive(id) then return end
    local m=storage(c)
    if m.watch[id] then m.watch[id]=nil;say("Removed from watchlist") return end
    local n=0
    for _ in pairs(m.watch) do n=n+1 end
    if n>=MAX_WATCH then say("Watchlist full. Right-click an item to remove it.") return end
    m.watch[id]=str(name) or cachedName(id) or true
    say("Watching item #"..id)
    return true
end
function ns.MarketOpen(c,id)
    if not c or not positive(id) then return end
    selected[c]=id
    ns.Navigate(53,4)
end
local function attach(r,c,id)
    r.id=id;r.link="item:"..id;r.keywords=tostring(id)
    r.icon=read(I.GetItemIconByID or GetItemIcon,id)
    r.action=function(mouse)
        if mouse=="RightButton" then ns.MarketWatch(c,id) else ns.MarketOpen(c,id) end
    end
    return r
end
local function trend(v)
    local a=v.samples
    local latest=a[#a]
    local low,high=a[1].price,a[1].price
    for _,s in ipairs(a) do low=math.min(low,s.price);high=math.max(high,s.price) end
    local delta=(latest.price/a[1].price-1)*100
    return #a>1 and string.format("%+.1f%%",delta) or "One sample",low,high,delta
end
-- Chart and dated rows use the same retained observations. Equal spacing
-- indicates successive samples, which may be hours or days apart.
function ns.MarketChart(c)
    local id=selected[c]
    local m=c.market
    local v=m and m.items[id]
    if not v or #v.samples==0 then return end
    local list={}
    for i,s in ipairs(v.samples) do
        list[i]={title=date("%d %b %H:%M",s.at),value=s.price,
            note=gold(s.price).." per unit  •  "..s.count.." at this price  •  "..s.kind}
    end
    local _,status,s=quote(m,id,now() or 0)
    return list,"Unit asks  •  "..itemName(m,id),status.."  •  Last "..gold(s.price)
end
local function history(c,m,t,mode)
    local out={}
    if mode==4 then
        local id=selected[c]
        if not id then return {},"Select a market item to inspect prices.","Open Latest or Watchlist first." end
        local _,status=quote(m,id,t)
        local v=m.items[id]
        local name=itemName(m,id)
        out[1]=row(name,"Item #"..id.."  •  Click to change watchlist membership.",status,
            m.watch[id] and "Unwatch" or "Watch",function() ns.MarketWatch(c,id,name) end)
        out[1].icon=read(I.GetItemIconByID or GetItemIcon,id) or 133785
        if v then
            local change,lo,hi=trend(v)
            out[2]=row("Range per unit","Low "..gold(lo).."  •  High "..gold(hi),"First to latest",change)
            for i=#v.samples,1,-1 do
                local x=v.samples[i]
                local note=x.kind.."  •  "..x.count.." units observed at this price  •  "..age(t,x.at)
                out[#out+1]=row(date("%d %b %H:%M",x.at),note,i==#v.samples and status or "History",gold(x.price))
            end
        end
        return out,"Open this item's AH results to refresh. Up to 24 samples over 30 days."
    end
    for id in pairs(mode==2 and m.watch or m.items) do
        local v=m.items[id]
        local _,status,s=quote(m,id,t)
        if mode~=3 or v and #v.samples>=2 then
            local name=itemName(m,id)
            local change,lo,hi,delta
            if v then change,lo,hi,delta=trend(v) end
            local note=s and (s.kind.."  •  "..age(t,s.at).."  •  "..s.count.." at low  •  "..change)
                or "Search this item at the auction house."
            if mode==3 then note=gold(lo).." to "..gold(hi).."  •  "..#v.samples.." samples  •  "..age(t,s.at) end
            local r=attach(row(name,note,(m.watch[id] and "★ " or "")..status,
                mode==3 and change or gold(s and s.price)),c,id)
            r.score=mode==3 and math.abs(delta) or s and s.at or 0
            out[#out+1]=r
        end
    end
    table.sort(out,function(a,b) return a.score>b.score or (a.score==b.score and a.id<b.id) end)
    return out,mode==3 and "Oldest to newest retained unit price. Click for observation times." or
        "Per unit. Click for history. Right-click to toggle watch. Stale after 30m.",
        mode==2 and "Right-click a market item or recipe input to watch it." or
        mode==3 and "Collect at least two samples in separate five-minute windows." or
        "Open an item’s auction search results for a buyout or commodity price."
end

local fees={0,5,10,15}
local function estimate(m,t,r,profession)
    local e={recipe=r,profession=profession,cost=0,known=0,parts={},fee=m.fee or 5}
    local needs={}
    for _,mat in ipairs(r.mats or {}) do
        if positive(mat.id) and positive(mat.count) then
            if not needs[mat.id] then
                local part={id=mat.id,qty=0,name=mat.name}
                needs[mat.id]=part
                e.parts[#e.parts+1]=part
            end
            needs[mat.id].qty=needs[mat.id].qty+mat.count
        else e.reason="Check inputs" end
    end
    for _,p in ipairs(e.parts) do
        p.price,p.state,p.sample=quote(m,p.id,t,p.qty)
        if p.price then
            e.cost=e.cost+p.qty*p.price
            e.known=e.known+1
        end
    end
    local low=positive(r.madeMin)
    if positive(r.output) then e.price,e.state,e.sample=quote(m,r.output,t) end
    if r.partial or #e.parts==0 then e.reason="Check inputs"
    elseif e.known~=#e.parts then e.reason="Input prices"
    elseif not low or (positive(r.madeMax) and r.madeMax<low) then e.reason="Yield unknown"
    elseif not e.price then e.reason=e.state and ("Output "..e.state:lower()) or "No output" end
    if not e.reason then
        e.gross=low*e.price
        e.cut=math.ceil(e.gross*e.fee/100)
        e.net=e.gross-e.cut-e.cost
        e.breakEven=math.ceil(e.cost*100/((100-e.fee)*low))
    end
    e.cover=e.known.." / "..#e.parts
    return e
end
local function allRecipes(c,m,t)
    local list={}
    for prof,book in pairs(c.trade and c.trade.book or {}) do
        for _,r in ipairs(book.rows or {}) do
            local e=estimate(m,t,r,prof)
            e.at=book.at
            list[#list+1]=e
        end
    end
    table.sort(list,function(a,b)
        if a.net~=b.net then return (a.net or -math.huge)>(b.net or -math.huge) end
        if a.known~=b.known then return a.known>b.known end
        return a.recipe.name<b.recipe.name
    end)
    return list
end
local function priceNote(p,t)
    if not p.sample then return "No usable sample" end
    return gold(p.sample.price).." each  •  "..p.sample.count.." at low  •  "..age(t,p.sample.at)
end
local function costs(c,m,t,e)
    local r=e.recipe
    local rows={}
    local made=positive(r.madeMin)
    local output=made and tostring(made) or "?"
    if made and positive(r.madeMax) and r.madeMax>made then output=output.."–"..r.madeMax end
    rows[1]=row(r.name,e.profession.."  •  Yield "..output.."  •  "..e.fee.."% fee  •  "..(e.at and age(t,e.at) or "Scan profession"),
        "Per craft",e.reason or gold(e.net))
    rows[1].icon=r.icon
    if positive(r.output) then
        rows[#rows+1]=attach(row("Output  •  "..itemName(m,r.output),priceNote(e,t),e.state,gold(e.price)),c,r.output)
    end
    rows[#rows+1]=row("Priced reagents",r.partial and "Additional requirements unknown. Verify recipe." or
        (r.choices and "First listed option per required slot." or "Replacement value, including materials already owned."),
        e.cover.." inputs",gold(e.known>0 and e.cost or nil))
    for _,p in ipairs(e.parts) do
        local name=p.name or itemName(m,p.id)
        rows[#rows+1]=attach(row(p.qty.." × "..name,priceNote(p,t),p.state,gold(p.price and p.price*p.qty)),c,p.id)
    end
    if e.net then
        rows[#rows+1]=row("Expected sale","Gross "..gold(e.gross).."  •  Fee "..gold(e.cut),"After fee",gold(e.gross-e.cut))
        rows[#rows+1]=row("Break-even per unit","Minimum output count. No deposit loss or relisting costs.","Sale price",gold(e.breakEven))
    else
        rows[#rows+1]=row("Margin unavailable","Refresh item searches and reopen the profession to verify output and inputs.","Check",e.reason)
    end
    rows[#rows+1]=row("Shopping plan","Left +1 craft  •  Right −1  •  Shift for 5. Verify recipe options.", "Planned",
        tostring(c.trade.plan and c.trade.plan[r.key] or 0),function(button) ns.AdjustCraftPlan(c,r.key,button) end)
    rows[#rows+1]=row("Shopping list","Review missing recorded materials across your planned crafts.","Crafting","View",function() ns.Navigate(21,3) end)
    return rows,"Click for prices. Right-click to watch. Estimates use minimum yield."
end
local function missing(c,m,t,all)
    local out,byID={},{}
    local function add(id,state,kind,name)
        if not positive(id) or state=="Fresh" then return end
        local r=byID[id]
        if not r then
            r=attach(row(name or itemName(m,id),"",state,"Watch"),c,id)
            byID[id]=r
            r.score=0
            out[#out+1]=r
        end
        r.score=r.score+1
        r[kind]=true
    end
    for _,e in ipairs(all) do
        local r=e.recipe
        add(r.output,e.state,"output")
        for _,p in ipairs(e.parts) do add(p.id,p.state,"input",p.name) end
    end
    for _,r in ipairs(out) do
        r.note=(r.input and r.output and "Input and output" or r.input and "Reagent" or "Output")..
            "  •  "..r.score.." uses  •  Open AH details to refresh."
        r.value=m.watch[r.id] and "Watching" or "Unwatched"
    end
    table.sort(out,function(a,b) return a.score>b.score or a.score==b.score and a.id<b.id end)
    return out,"Missing prices across known recipes. Right-click an item to watch it.",
        "No missing item prices. Check Recipes for yield and coverage limitations."
end
local function assumptions(c,m)
    local rows={
        row("Estimated selling fee","Click to cycle 0, 5, 10 or 15%. Verify the fee for this auction house.","Per character",
            (m.fee or 5).."%",function()
                for i,v in ipairs(fees) do
                    if v==(m.fee or 5) then storage(c).fee=fees[i%#fees+1] break end
                end
            end),
        row("Price source","Lowest eligible unit ask among the first 300 loaded results. No sale history.","Data","Observed"),
        row("Availability","Prices expire in 30 minutes or sooner. A later empty result invalidates the quote.","Cutoff","30 min"),
        row("Reagents","Price every required item at replacement cost. First listed alternative only.","Inventory","All inputs"),
        row("Supply","Insufficient units at the low price block estimates. Stacks may require buying extra.","Coverage","One craft"),
        row("Yield","Minimum known yield times the observed unit ask, less a rounded-up fee and materials.","Estimate","Per craft"),
        row("Excluded","Optional inputs, tools, binding, skill limits, labor, failed sales and deposits.","Check","In game"),
        row("Clear price history","Right-click to forget all sampled prices. Watches and plans stay saved.","Character","Clear",function(button)
            if button=="RightButton" and c.market then c.market.items={} end
        end),
    }
    return rows,"Estimates assume a sale. Refresh the market and confirm the recipe first."
end
function ns.MarketRows(c,tab,mode)
    if not c then return {},"","Select a character." end
    local m=c.market or {items={},watch={}}
    local t=now() or 0
    prune(m,t)
    if tab==53 then return history(c,m,t,mode) end
    if mode==4 then return assumptions(c,m) end
    local all=allRecipes(c,m,t)
    if #all==0 then return {},"Known personal recipes only.","Open a learned profession to record recipes." end
    if mode==3 then return missing(c,m,t,all) end
    if mode==2 then
        for _,e in ipairs(all) do if e.recipe.key==recipe[c] then return costs(c,m,t,e) end end
        return costs(c,m,t,all[1])
    end
    local rows={}
    for _,e in ipairs(all) do
        local r=e.recipe
        local note=e.profession.."  •  "..e.cover.." inputs priced"
        if e.known>0 then note=note.."  •  Subtotal "..gold(e.cost) end
        if r.choices then note=note.."  •  First option" end
        local a=row(r.name,note,e.reason or (e.net>=0 and "Estimated gain" or "Estimated loss"),
            gold(e.net),function() recipe[c]=r.key;ns.Navigate(54,2) end)
        a.icon=r.icon
        a.keywords=e.profession.." "..(r.output or "").." "..r.key
        rows[#rows+1]=a
    end
    return rows,"Estimated per craft after "..(m.fee or 5).."% fee. Select a recipe to check costs."
end
