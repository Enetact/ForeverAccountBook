-- Shortlist real, positive item comparisons. Never annotate shared finder rows.
local _,ns=...
local G,I,J,Q,N=ns.Gear,ns.Insights,ns.Journey,ns.Guide,ns.Nav
local A={};ns.Advisor=A
local mint,blue,gold,amber="6ee0c6","91cafe","f0c989","ffbc86"
local preferences=setmetatable({},{__mode="k"})
local presets={"Balanced","Easy first","Nearby","Big gains"}
local explanations={
    "Balance weighted gain against access, travel, group size and cost.",
    "Give extra weight to items in hand and short, affordable errands.",
    "Favor nearby quest steps and dungeon approaches when known.",
    "Sort by weighted gain. Your access and cost filters still apply."}
local last
local function prefs(c) return preferences[c] or {order=1} end
local function change(c,k,v,m)
    if ns.checking then return end
    local a=prefs(c)
    a[k]=v;a.focus=nil;preferences[c]=a;last=nil
    ns.Navigate(119,m or 1)
end
local function reset(c)
    if not ns.checking then preferences[c]=nil;last=nil;ns.Navigate(119,1) end
end
local instances={}
for _,d in ipairs(ns.LootData or {}) do instances[d.name]=d end
local function number(n) return type(n)=="number" and n==n and math.abs(n)<1e12 end
local function valid(c,r)
    return c.gear and r.id and G.labels[r.slot] and r.verdict=="Upgrade" and number(r.gain) and r.gain>0
        and number(r.score) and number(r.oldScore) and number(r.level) and r.level>=0 and r.level<=(c.level or 0)
end
local function unavailable(c,d)
    return d and ((d.min or 0)>c.level or c.faction=="Alliance" and d.zone=="Orgrimmar"
        or c.faction=="Horde" and (d.zone=="Stormwind City" or d.zone=="Ironforge"))
end
local function approach(d)
    local ref=ns.MapData and ns.MapData.instances[d.name]
    if ref and ref.zone and d.x and d.y then return {map=ref.zone,x=d.x,y=d.y} end
end
local function access(c,s,x)
    local r=x.r
    local source,where=r.source,r.location or r.note or ""
    local zone,point
    x.access="Verify source";x.effort="Check source";x.effortWeight=.6
    if source=="Owned" then
        local q=G.inventory(c).quantities[r.id]
        if not q or not q[r.storage] or q[r.storage]<=0 then return end
        local bag=r.storage=="bags"
        x.access=bag and "In bags" or "Bank record"
        x.effort=bag and "Inspect gear" or "Visit a bank"
        x.effortWeight=bag and 1.6 or 1.2
        x.travel=bag and "In hand" or "Bank";x.localStop=bag
    elseif source=="Dungeon" or source=="Raid" then
        local d=instances[where:match("^(.-)%s+•") or where:match("^(.-) / ") or where]
        if unavailable(c,d) or source=="Raid" and c.level<60 then return end
        x.d=d;x.group=true
        x.effort=d and d.players and (d.players.." players") or source
        x.effortWeight=source=="Raid" and .32 or .68
        x.access=source=="Raid" and "Check lockout" or "Check entry"
        x.check=not d or source=="Raid"
        if d then
            zone=d.zone;point=approach(d)
            if c.zone and (c.zone==d.name or d.name:find(c.zone..":",1,true)==1) then
                x.travel=s.live and "Inside" or "Saved zone";x.localStop=true
            end
        end
    elseif source=="Quest" then
        if not r.questID then return end
        local ctx=s.ctx
        local q=Q.quest(ctx,r.questID)
        local status=Q.state(ctx,q)
        if status=="Turned in" or status=="Other character" or status=="Past level" or status:find("^Needs ") then return end
        local turn=status=="Turn in"
        local first=Q.root(ctx,q)
        if not turn then
            if not Q.allowed(c,first) or (first.min or 0)>c.level or first.max and first.max>0 and first.max<c.level then return end
            local d=instances[q.zone]
            if unavailable(c,d) or unavailable(c,instances[first.zone]) or (q.kind=="raid" or first.kind=="raid") and c.level<60 then return end
            x.group=d or instances[first.zone] or q.kind=="dungeon" or q.kind=="raid" or q.kind=="elite" or q.kind=="pvp"
                or first.kind=="dungeon" or first.kind=="raid" or first.kind=="elite" or first.kind=="pvp"
            x.check=status~="In log" and (status~="Check giver" or (q.min or 0)==0 and (q.level or 0)==0)
            if (q.level or 0)>c.level+3 then x.check=true end
        end
        local _,actual
        if s.here then point,_,actual=Q.destination(ctx,q,s.batch)
        else actual=first end
        zone=(actual or q).zone
        x.access=status
        if actual and actual.id~=q.id then x.step=actual.name end
        x.effort=turn and "Claim reward" or x.group and "Group quest" or x.check and "Check steps" or "Quest"
        x.effortWeight=turn and 1.25 or x.group and .6 or status=="In log" and 1.1 or .9
    elseif source=="Craft" then
        local meta=ns.CatalogByID(r.id)
        local profession=meta and meta.profession or where:gsub(" %d+$","")
        local need=meta and meta.skillRank or tonumber(where:match(" (%d+)$"))
        local rank
        for _,v in ipairs(c.skills or {}) do if v.name==profession then rank=v.rank end end
        if meta and meta.requiresProfession and c.skills and (not rank or need and rank<need) then return end
        x.check=not rank or not need or rank<need
        x.effort="Materials";x.access=x.check and "Check crafter" or "Check recipe";x.effortWeight=.82
    elseif source=="Auction" or source=="Vendor" then
        x.access=source=="Auction" and "Check seller" or "Check stock"
        x.effort="Purchase";x.effortWeight=1
        if source=="Vendor" then zone=where:match("•%s+(.+)$") end
    elseif source=="Reputation" then
        x.check=not (r.extra or ""):find("rank met",1,true)
        x.access=x.check and "Check rank" or "Rank met"
        x.effort=x.check and "Reputation" or "Purchase";x.effortWeight=x.check and .55 or 1
    else
        x.check=true;x.effort=source=="World" and "Random drop" or "Check rank"
        x.effortWeight=.45;x.group=source=="PvP"
    end
    -- Only compare coordinates on a common map with a real scale. Zone
    -- matches on alts use the saved location, never the logged-in player.
    if not x.travel and point and s.here and point.map==s.here.map and number(point.x) and number(point.y) then
        local dx,dy,measured=N.vector(s.here,point)
        if measured then
            local yards=math.sqrt(dx*dx+dy*dy)
            x.travel=yards<500 and "Under 500 yd" or yards<1500 and "500–1500 yd" or "Over 1500 yd"
            x.localStop=yards<1500;x.near=yards<500;x.far=yards>=1500
        end
    end
    if not x.travel and zone and zone~="" and zone~="Unassigned" and zone~="location unknown" then
        x.localStop=zone==c.zone
        x.travel=x.localStop and (s.live and "Same zone" or "Saved zone") or zone
    end
    x.travel=x.travel or "Unknown"
    return true
end
local function cost(c,x)
    local r=x.r
    if r.source=="Owned" then x.cost="Owned";return end
    if r.source=="Vendor" or r.source=="Reputation" or r.source=="PvP" then
        local v=ns.CatalogByID(r.id)
        if v and v.source==r.source and number(v.cost) and v.cost>0 then x.reals=v.cost end
        x.unknown=not x.reals and (r.extra or ""):find("Check token or currency cost",1,true)~=nil
    elseif r.source=="Craft" then x.unknown=true;x.cost="Materials ?";return
    elseif r.source~="Auction" then x.cost="No list price";return end
    if number(r.price) and r.price>0 then x.price=r.price end
    local burden=0
    if x.price then
        x.cost=J.money(x.price)
        if not number(c.money) then x.unknown=true
        elseif x.price>c.money then x.over=true else burden=x.price/c.money end
    end
    if x.reals then
        x.cost=(x.cost and x.cost.." + " or "")..x.reals.." Reals"
        if not number(c.reals) then x.unknown=true
        elseif x.reals>c.reals then x.over=true else burden=math.max(burden,x.reals/c.reals) end
    end
    if not x.cost then x.cost="Price ?";x.unknown=true end
    x.burden=burden
end
local function rank(c,s,r)
    local a=s.a
    local x={r=r}
    if not access(c,s,x) or a.solo and x.group then return end
    cost(c,x)
    if (x.over and not a.stretch) or (a.known and x.unknown) or (a.strict and x.check) then return end
    local travel=x.near and 1.35 or x.far and .92 or x.localStop and 1.18 or 1
    local spend=x.over and .2 or x.unknown and .67 or 1-.5*(x.burden or 0)
    local ease=x.effortWeight*spend*(x.check and .5 or 1)
    x.weight=r.gain*(a.order==4 and 1 or a.order==3 and travel^3*ease or a.order==2 and ease^2*travel or ease*travel)
    return x
end
local function higher(x,y)
    if x.weight~=y.weight then return x.weight>y.weight end
    if x.r.gain~=y.r.gain then return x.r.gain>y.r.gain end
    if x.r.id~=y.r.id then return x.r.id<y.r.id end
    return x.index<y.index
end
local function key(r) return table.concat({r.id,r.slot,r.source,r.questID or "",r.link or "",r.storage or ""},"/") end
-- Invalidate on the finder's own gear, talents, levels, source or offer
-- changes. Also watch quest, wallet and map updates the finder does not use.
local function snapshot(c)
    local a=prefs(c)
    local live=c==J.player()
    local ctx=Q.context(c)
    local here=live and not ns.checking and N.here()
    local rows=c.gear and c.level and I.candidates(c,a.slot,a.source)
    local cell=here and (here.map.."/"..math.floor(here.x).."/"..math.floor(here.y))
    if last and last.c==c and last.live==live and last.cell==cell and last.rows==rows and last.ctx==ctx
        and last.money==c.money and last.reals==c.reals and last.untilTime>J.clock() then return last end
    local s={c=c,a=a,picks={},bySlot={},counts={},live=live,batch={},ctx=ctx,here=here,rows=rows,
        money=c.money,reals=c.reals,cell=cell,untilTime=J.clock()+5}
    if rows then
        for i,r in ipairs(rows) do
            if valid(c,r) then
                local x=rank(c,s,r)
                if x then
                    x.index=i
                    s.picks[#s.picks+1]=x
                    s.counts[r.slot]=(s.counts[r.slot] or 0)+1
                    local old=s.bySlot[r.slot]
                    if not old or higher(x,old) then s.bySlot[r.slot]=x end
                    if a.focus and key(r)==a.focus then s.focus=x end
                end
            end
        end
    end
    table.sort(s.picks,higher)
    s.focus=s.focus or s.picks[1]
    last=s
    return s
end
function A.summary(c,solo)
    local s=snapshot(c)
    if solo then
        -- Filter this itinerary only. The advisor retains the player's own
        -- preferences and reuses the same ranked snapshot on the next click.
        local top,count=nil,0
        for _,x in ipairs(s.picks) do
            if not x.group then top=top or x.r;count=count+1 end
        end
        return {top=top,count=count}
    end
    return {top=s.picks[1] and s.picks[1].r,count=#s.picks}
end
function A.describe(c)
    local p,auto=G.upgradeProfile(c)
    return "Upgrade advisor",p and ((auto and "" or "Plan • ")..p.name.."  •  "..presets[prefs(c).order]) or "Select a character"
end
local function go(m) return function() ns.Navigate(119,m) end end
local function item(c,s,x,slotMode)
    local r=x.r
    local pick=slotMode and G.labels[r.slot] or r.name
    local detail=x.over and "Over budget" or x.unknown and "Cost check" or x.check and x.access or x.cost
    local note=slotMode and (r.name.."  •  "..r.source.."  •  "..s.counts[r.slot].." choices")
        or (r.source.."  •  "..x.effort.."  •  "..x.travel.."  •  "..detail)
    local row=Q.row(pick,note,slotMode and r.source or G.labels[r.slot],G.formatGain(r.gain).." pts",function(mouse)
        if mouse=="RightButton" then
            if ns.checking then return end
            local a=prefs(c);a.focus=key(r);preferences[c]=a;last=nil;ns.Navigate(119,3)
        elseif slotMode then change(c,"slot",r.slot)
        else I.open(c,r) end
    end,r.icon or G.icon(r.id))
    row.id=r.id;row.link=r.link;row.quality=r.quality;row.raw=r;row.slot=r.slot
    row.progress=x.weight/s.picks[1].weight
    row.accent=(x.check or x.over or x.unknown) and amber or r.source=="Owned" and mint or x.localStop and blue or gold
    row.extra=(r.note or "").."\n"..x.access.."  •  "..x.travel.."  •  "..x.cost.."\nReplaces "..(r.replaces or "unknown")..
        "\n"..(slotMode and "Click for this slot." or "Click to compare.").." Right-click for ranking details."
    return row
end
local function why(c,s)
    local x=s.focus
    if not x then return {} end
    local r=x.r
    local p,auto=G.upgradeProfile(c)
    local function source()
        if r.questID then ns.QuestPaths.open(c,r.questID)
        elseif x.d then ns.DungeonPrep.open(c,x.d)
        elseif r.source=="Craft" then ns.Supplies.open(c,r.id)
        elseif r.source=="Auction" then ns.MarketOpen(c,r.id)
        elseif r.source=="Owned" then ns.BagAtlas.show(c,r.id,r.name)
        else I.open(c,r);ns.Navigate(35,2) end
    end
    local effort=x.step and ("Earlier quest  •  "..x.step) or r.note or "Check the item source."
    local wallet=x.over and "Over budget" or x.unknown and "Verify" or x.burden and "In budget" or r.source=="Owned" and "Owned" or "Check costs"
    local cash=(x.burden and ("Wallet  •  "..J.money(c.money).."  •  "..(c.reals or "?").." Reals"))
        or (r.source=="Owned" and "Check the recorded slot before changing equipment." or "Check materials, currencies, fees and availability.")
    local travel=x.travel=="In hand" and "In hand" or x.localStop and (s.live and "Nearby" or "Saved zone") or "Check route"
    local list={item(c,s,x),
        Q.row("Weighted gain",r.delta or "Inspect the new item and worn gear.",(auto and "" or "Plan • ")..(p and p.name or "?"),"Breakdown",function() ns.GearReasons.open(c,r) end,132637),
        Q.row(x.effort,effort,r.source,"Source",source,133739),
        Q.row("Access",x.access.."  •  Verify training, prerequisites and restrictions.",r.level>0 and "Lv "..r.level or "Level ?","Review",source,134332),
        Q.row("Travel",x.travel.."  •  "..(s.live and "Map or zone hint. Verify the route." or "Saved character location only."),"Location",travel,source,134269),
        Q.row(x.cost,cash,"Budget",wallet,source,133785),
        Q.row(presets[s.a.order],explanations[s.a.order],"Ranking","Filters",go(4),132620)}
    list[2].extra=r.extra;list[2].accent=mint
    list[3].extra="Group needs, random drops and uncertain sources lower priority outside Big gains."
    list[4].accent=x.check and amber or blue
    list[5].extra="Same-map distances are straight lines to the next quest point or dungeon approach. Travel time is unknown."
    list[6].accent=(x.unknown or x.over) and amber or gold
    if x.burden and not x.unknown then list[6].progress=x.over and 1 or x.burden end
    list[6].extra="The budget bar shows the larger share of recorded gold or Reals needed for this one item. Check the live price."
    list[7].extra="The first bar shows priority relative to the top visible candidate. Weighted points exclude procs and set bonuses."
    return list
end
local toggles={
    {"solo","Skip group leads","Hide known dungeon, raid, PvP and group quest sources.",133739},
    {"known","Check spending","Hide purchases with incomplete prices or balances and unpriced crafts.",133785},
    {"strict","Fewer unknowns","Skip uncertain quests, rank checks, random drops and raid leads.",134332},
    {"stretch","Include over budget","Allow known prices above your recorded gold or Reals.",133784}}
local function filters(c,s)
    local a=s.a
    local out={}
    for _,v in ipairs(toggles) do
        local k=v[1]
        local row=Q.row(v[2],v[3],"Filter",a[k] and "On" or "Off",function() change(c,k,not a[k],4) end,v[4])
        row.accent=a[k] and mint or blue;out[#out+1]=row
    end
    out[5]=Q.row(presets[a.order],explanations[a.order],"Ranking","Cycle",function() change(c,"order",a.order%#presets+1,4) end,132620)
    out[6]=Q.row("Show shortlist",(G.labels[a.slot] or "All slots").."  •  "..(a.source or "Any source"),"Picks",#s.picks.." items",go(1),132637)
    out[7]=Q.row("Reset filters","Return to all sources, all slots and balanced ranking.","Session","Reset",function() reset(c) end,134376)
    return out
end
function A.rows(c,m,s)
    s=s or snapshot(c)
    local empty=not c.gear and "Scan equipment outside combat first." or "No positive comparisons here. Try more sources or reset Filters."
    if m==3 then return why(c,s),"Review an item from Picks with right-click. Check the source before leaving.",empty end
    if m==4 then return filters(c,s),"Session filters apply to this character. Choose a slot, source or ranking above.",empty end
    local out={}
    if m==2 then
        if s.a.slot then
            out[1]=Q.row("All slots","Clear the exact position while keeping other filters.","Slot filter","Show all",
                function() change(c,"slot",nil,2) end,132637)
        end
        for _,slot in ipairs(G.slots) do
            if not s.a.slot or s.a.slot==slot then
                local x=s.bySlot[slot]
                if x then out[#out+1]=item(c,s,x,true)
                else
                    local worn=G.inventory(c).worn[slot]
                    out[#out+1]=Q.row(G.labels[slot],worn and G.title(worn) or c.gear and "Empty slot" or "Scan equipment",
                        "No pick","Compare",function() ns.GearReasons.slot(c,slot) end,worn and (worn.icon or G.icon(worn.id)) or 132637)
                end
            end
        end
        return out,"Click a slot for options. Paired items default to the weaker position. Use the slot selector to force either.",empty
    end
    for _,x in ipairs(s.picks) do
        if s.a.slot or s.bySlot[x.r.slot]==x then out[#out+1]=item(c,s,x) end
    end
    local p,auto=G.upgradeProfile(c)
    local label=p and ((auto and (s.live and "Active " or "Saved ") or "Plan ")..p.name) or "No profile"
    return out,label..(s.a.slot and "  •  All picks" or "  •  Best per slot")..". Bars show priority. Click to compare. Right-click for Why.",empty
end
function A.toolbar(c,t,m,tile,action,menu,entry)
    local s=snapshot(c)
    local a=s.a
    local function slots()
        local list={entry("All slots",function() change(c,"slot",nil,m==2 and 2 or 1) end,132637,not a.slot)}
        for _,slot in ipairs(G.slots) do
            local worn=G.inventory(c).worn[slot]
            list[#list+1]=entry(G.labels[slot],function() change(c,"slot",slot) end,worn and (worn.icon or G.icon(worn.id)) or 132637,a.slot==slot)
        end
        menu("Choose an exact position",list)
    end
    local function sources()
        local list={}
        for i,v in ipairs(I.sources) do
            list[i]=entry(v,function() change(c,"source",i>1 and v or nil) end,134269,(a.source or I.sources[1])==v)
        end
        menu("Choose a source",list)
    end
    local function ranking()
        local list={}
        for i,v in ipairs(presets) do list[i]=entry(v,function() change(c,"order",i) end,132620,i==a.order) end
        menu("Choose a priority",list)
    end
    tile(1,"SLOT",G.labels[a.slot] or "All slots",#s.picks.." candidates",132637,slots,mint)
    tile(2,"SOURCE",a.source or "Any source","Choose a source",134269,sources,blue)
    tile(3,"PRIORITY",presets[a.order],"Change ranking",132620,ranking,gold)
    local x=s.focus
    tile(4,x and "WHY THIS ITEM" or "FILTERS",x and G.labels[x.r.slot] or "Review filters",x and x.r.name or "Adjust spending",
        x and (x.r.icon or G.icon(x.r.id)) or 134332,go(x and 3 or 4),"d8b2ff")
    action("Tools",function()
        menu("Advisor tools",{entry("Filters",go(4),134332),entry("Choose a slot",slots,132637),
            entry("Change ranking",ranking,132620),entry("Change source",sources,134269),
            entry("Compare builds",function() ns.Navigate(125,1) end,136244),
            entry("Reset all filters",function() reset(c) end,134376)})
    end)
    return {owner=c,tab=t,data=s}
end
