-- Explanations are regenerated from the actual upgrade evaluator. No score,
-- item callback, filter or preview profile is saved to the character record.
local _,ns=...
local R={};ns.GearReasons=R
local G,I,J=ns.Gear,ns.Insights,ns.Journey
local views=setmetatable({},{__mode="k"})
local function view(c)
    if not views[c] then views[c]={slot=0,source="Any source",saved=false,ahead=false} end
    return views[c]
end
local function go(t,m) return function() ns.Navigate(t,m) end end
local function recognized(s)
    for _,source in ipairs(I.sources) do if source==s then return source end end
end
local function fmt(n)
    if not n then return "?" end
    if n~=0 and math.abs(n)<.00005 then return string.format("%.3g",n) end
    return (string.format("%.4f",n):gsub("%.?0+$",""))
end
local function signed(n)
    return n and ((n>0 and "+" or "")..fmt(n)) or "Review"
end
local function row(name,note,kind,value,fn,icon)
    return {name=name,note=note,kind=kind,value=value,action=fn,icon=icon or 134063}
end
function R.slot(c,n)
    if n~=0 and not G.labels[n] then return end
    local v=view(c)
    v.slot=n;v.ref=nil;ns.Navigate(113,1)
end
function R.source(c,s)
    local v=view(c)
    v.source=recognized(s) or "Any source";v.ref=nil;ns.Navigate(113,1)
end
function R.toggle(c)
    local v=view(c)
    if v.ref and G.labels[v.ref.slot] then v.slot=v.ref.slot end
    v.saved=not v.saved
    ns.Navigate(113,v.ref and 2 or 1)
end
function R.future(c)
    local v=view(c)
    v.ahead=not v.ahead and (c.level or 60)<60
    if not v.ahead and v.ref and (v.ref.level or 0)>(c.level or 0) then v.ref=nil end
    ns.Navigate(113,v.ref and 2 or 1)
end
local function selectItem(c,r)
    view(c).ref={id=r.id,name=r.name,source=recognized(r.source),link=r.link,questID=r.questID,slot=r.slot,level=r.level}
    ns.Navigate(113,2)
end
function R.open(c,r)
    if not c then return end
    r=r and (r.raw or r)
    if not r or not r.id then ns.Navigate(113,1);return end
    local v=view(c)
    -- Preserve the current preview when the menu was opened on a visible candidate.
    if r.explanation and (v.slot==0 or v.slot==r.slot) and (v.source=="Any source" or v.source==r.source)
        and (v.ahead or not r.explanation.projected) then selectItem(c,r);return end
    if not G.labels[r.slot] or r.bag or r.invType and not r.verdict then
        local item=ns.LoadoutEvaluator(c)(r)
        local copy={}
        for k,x in pairs(r) do copy[k]=x end
        if item.slot~=11 and item.slot~=13 then copy.slot=item.slot else copy.slot=nil end
        r=copy
    end
    v.slot=G.labels[r.slot] and r.slot or 0
    v.source="Any source";v.saved=false
    v.ahead=type(r.level)=="number" and r.level>(c.level or 60)
    selectItem(c,r)
end
local function same(r,ref,other)
    return r.id==ref.id and (not ref.source or r.source==ref.source) and (not ref.questID or r.questID==ref.questID)
        and (not ref.link or ref.link=="item:"..r.id or r.link==ref.link)
        and (other or not G.labels[ref.slot] or ref.slot==r.slot)
end

-- The trace contains exact per-item inputs. Retain one result set, expiring
-- with offers or a changed gear, talent, source, profile or weight snapshot.
local cache
local function stamp(c,v)
    local offers=c.offers or {}
    local k={c=c,slot=v.slot,source=v.source,saved=v.saved,ahead=v.ahead,level=c.level,class=c.class,
        profile=c.bookProfile,plan=G.plan(c),style=c.bookStyle,talents=c.talents,active=G.upgradeProfile(c),
        bags=c.bags,gear=c.gear,bank=c.bank,reps=c.reps,skills=c.skills,quests=c.completed,zone=c.zone,
        faction=c.faction,auction=offers.auction,quest=offers.quest,vendor=offers.vendor,cache=I.cache,current=J.player()}
    for _,key in ipairs(ns.WeightKeys) do k["w_"..key]=c.bookWeights and c.bookWeights[key] end
    return k
end
local function matches(a,b)
    for k,v in pairs(a) do if b[k]~=v then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
local function pool(c,v)
    local now=J.clock()
    local k=stamp(c,v)
    if cache and cache.at<=now and now<cache.expires and matches(cache.key,k) then return cache end
    local t={saved=v.saved}
    local items,_,empty=ns.UpgradeRows(c,5,v.slot,v.source,nil,t)
    if v.ahead and (c.level or 60)<60 then
        for _,r in ipairs(ns.UpgradeRows(c,5,v.slot,v.source,60,t)) do items[#items+1]=r end
    end
    local expires=now+20
    for _,offer in ipairs({k.auction or {},k.vendor or {}}) do
        for _,r in ipairs(offer.rows or {}) do
            if r.expires and r.expires>now then expires=math.min(expires,r.expires) end
        end
    end
    cache={key=k,at=now,expires=expires,items=items,t=t,empty=empty}
    return cache
end
local function reason(r)
    local e=r.explanation
    if e.pair then return e.pair end
    if not r.oldScore then return "Equipped stats are unavailable. Scan gear and inspect the tooltip." end
    if not r.score then return "Item stats are unavailable. Check its exact bonus and tooltip." end
    if e.old.partial or e.fresh.partial then return "Weapon DPS is missing. Points cover known stats only." end
    if e.unknown then return "Check item type and training requirements before buying." end
    if e.fresh.random or e.old.random then return "Random bonuses can change the comparison. Inspect the exact item." end
    if e.projected then return "Future requirement. Uses today's equipment and weights." end
end
local function contribution(a,k,w)
    if a.hands then
        local x=contribution(a.hands[1],k,w)
        local y=contribution(a.hands[2],k,w)
        return x+y
    end
    local factor=k=="dps" and (a.dpsFactor or 0) or w[k] or 0
    return (a.stats[k] or 0)*factor,factor
end
local function breakdown(c,s,r,t)
    local e=r.explanation
    local a,b=e.old,e.fresh
    local high=0
    s.origin=a.source.." to "..b.source
    s.warning=reason(r)
    s.available=r.gain~=nil
    s.sum=0
    for _,k in ipairs(ns.WeightKeys) do
        local x,y=a.stats[k] or 0,b.stats[k] or 0
        if x~=0 or y~=0 then
            local old=contribution(a,k,t.weights)
            local new,w=contribution(b,k,t.weights)
            local points=s.available and new-old or nil
            local custom=c.bookWeights and c.bookWeights[k]
            local rate=type(custom)=="number" and custom>=0 and custom<=100 and "Custom" or "Profile"
            local m=fmt(a.points and x).." to "..fmt(b.points and y)
            local text=m.."   •   weight "..fmt(w)
            local note="Weight   "..fmt(w).."   •   "..rate
            if k=="dps" and a.hands then
                text=m.."   •   Both hands"
                local mh,oh=a.hands[1],a.hands[2]
                note=note.."\nOld main   "..fmt(mh.stats[k] or 0).." × "..fmt(mh.dpsFactor or 0)..
                    "\nOld off hand   "..fmt(oh.stats[k] or 0).." × "..fmt(oh.dpsFactor or 0)
            elseif k=="dps" and r.slot==17 then
                note=note.."\nOff-hand DPS uses half the applicable weapon weight."
            end
            local z=row(ns.StatLabels[k] or k,text,rate,points and signed(points).." pts" or "Review",go(28,2))
            z.key=k;z.old=x;z.new=y;z.delta=y-x;z.weight=w
            z.points=points;z.before=a.points and old;z.after=b.points and new
            z.extra=z.name.."   •   "..text.."\n"..note.."\nWeighted   "..fmt(z.before).." to "..fmt(z.after)..
                "\n"..(s.warning or s.origin).."\nClick to inspect scoring weights."
            if points then s.sum=s.sum+points;high=math.max(high,math.abs(points)) end
            s.rows[#s.rows+1]=z
        end
    end
    s.max=high>0 and high or 1
    for _,z in ipairs(s.rows) do z.ratio=(z.points or 0)/s.max end
    table.sort(s.rows,function(x,y)
        if math.abs(x.ratio)~=math.abs(y.ratio) then return math.abs(x.ratio)>math.abs(y.ratio) end
        return x.key<y.key
    end)
    if not s.available then s.sum=nil
    elseif s.gain==0 and math.abs(s.sum)>1e-9 then s.warning="The scorer treats differences below 0.005 points as a tie." end
end
local function model(c)
    local v=view(c)
    local a=pool(c,v)
    local profile=a.t.profile
    local s={slot=v.slot,label=G.labels[v.slot] or "All slots",profile=profile and profile.name or "No profile",
        mode=v.saved and "Saved plan" or "Active",saved=v.saved,style=c.bookStyle or "Auto",
        automatic=a.t.automatic,source=v.source,ahead=v.ahead and (c.level or 60)<60,
        count=#a.items,rows={},max=1,available=false,verdict="Review",replaces="Unknown"}
    local chosen
    for _,r in ipairs(a.items) do
        if not v.ref or same(r,v.ref) then chosen=r;break end
    end
    s.name=chosen and chosen.name or v.ref and v.ref.name or "Choose a candidate"
    if chosen then
        s.item=chosen;s.gain=chosen.gain;s.old=chosen.oldScore;s.new=chosen.score;s.replaces=chosen.replaces
        local access,verdict=I.acquisition(c,chosen)
        s.verdict=chosen.explanation.projected and "Future" or verdict
        breakdown(c,s,chosen,a.t)
        if s.verdict=="Potential" and not s.warning then s.warning=access end
    elseif v.ref then s.warning="This item is no longer in this comparison. Choose a current candidate."
    else s.warning=a.empty or "Select a candidate." end
    return s,a
end
function R.summary(c)
    if c then return (model(c)) end
end

local function candidates(c,s,a)
    local out={}
    for _,r in ipairs(a.items) do
        local verdict=r.explanation.projected and "Future" or r.verdict
        local text=r.explanation.projected and "Lv "..r.level.."   •   " or ""
        local x=row(r.name,text..r.source.."   •   "..r.replaces,G.labels[r.slot],
            r.gain and signed(r.gain).." pts" or verdict,function(mouse)
                if mouse=="RightButton" then ns.ItemMenu(c,r) else selectItem(c,r) end
            end,r.icon or G.icon(r.id))
        x.raw=r;x.id=r.id;x.link=r.link;x.quality=r.quality;x.slot=r.slot;x.gain=r.gain
        x.verdict=verdict;x.selected=r==s.item;x.source=r.source;x.questID=r.questID
        x.keywords=r.keywords.." "..r.note
        x.extra=r.extra.."\nClick to explain. Right-click for item actions."
        out[#out+1]=x
    end
    return out,s.profile.."   •   "..s.style.."   •   Click to explain points. Choose a slot to include lower scores.",a.empty
end
local paired={[11]=12,[12]=11,[13]=14,[14]=13,[16]=17,[17]=16}
local function otherPosition(c,s,r)
    local n=paired[r.slot]
    if not n or r.twoHand then return end
    local range=r.explanation.projected and 60 or nil
    for _,x in ipairs(ns.UpgradeRows(c,5,n,r.source,range,{saved=s.saved})) do
        if same(x,r,true) then
            local line=row("Try "..G.labels[n],x.replaces.."   •   "..(reason(x) or x.delta),
                x.explanation.projected and "Future" or x.verdict,signed(x.gain),function()
                    view(c).slot=n;selectItem(c,x)
                end,132637)
            line.extra=x.extra;line.gain=x.gain;line.slot=n
            return line
        end
    end
end
local function sources(c,s)
    local r=s.item
    if not r then return {},s.warning,"Select an item in Candidates." end
    local list={}
    local function add(x) list[#list+1]=x;return x end
    local function inspect() I.open(c,r) end
    local q=add(row(r.name,r.location or r.note,r.source,r.level and "Lv "..r.level or "Inspect",inspect,r.icon or G.icon(r.id)))
    q.id=r.id;q.link=r.link;q.extra=r.extra;q.quality=r.quality
    local other=otherPosition(c,s,r)
    if other then add(other) end
    if r.questID then
        local id=r.questID
        local ctx=ns.Guide.context(c)
        local quest=ns.Guide.quest(ctx,id)
        local status=ns.Guide.state(ctx,quest)
        add(row(quest.name,"Quest #"..id.."   •   "..(quest.min and quest.min>0 and "Minimum "..quest.min or "Check prerequisites"),
            "Quest path",status,function() ns.QuestPaths.open(c,id) end,134400))
    end
    local a=G.sources()[r.id]
    local d=r.explanation.dungeon or a and a.dungeon
    if d then
        local where=a and a.dungeon==d and a.boss.name or d.zone
        add(row(d.name,where.."   •   Check access and group requirements.","Dungeon board","Prepare",
            function() ns.DungeonPrep.open(c,d) end,133739))
    end
    local inv=G.inventory(c).quantities[r.id] or {}
    add(row("Account stock","Bags "..(c.bags and (inv.bags or 0) or "?").."   •   Bank "..(c.bank and (inv.bank or 0) or "?")..
        "   •   Worn "..(c.gear and (inv.gear or 0) or "?"),"Bag atlas",G.location(c,r.id),
        function() ns.BagAtlas.show(c,r.id,r.name) end,133633))
    if r.source=="Craft" then
        add(row("Craft routes","Check learned recipes, material costs and binding.","Professions","Review",
            function() ns.Supplies.open(c,r.id) end,134708))
    end
    if r.price or r.source=="Auction" then
        add(row("Observed price","Check quantity, availability and current price before spending.",
            r.source,r.price and J.money(r.price) or "Unknown",function() ns.MarketOpen(c,r.id) end,133785))
    end
    add(row("All recorded sources","Inspect other known offers and boss drops.","Comparison","Open",
        function() I.open(c,r);ns.Navigate(35,2) end,134269))
    add(row("Other choices","Compare other candidates for this exact position.",G.labels[r.slot],"Browse",
        function() R.slot(c,r.slot) end,132637))
    return list,"Source records are leads. Item and acquisition requirements can differ."
end
local function options(c,s,a)
    local r=s.item
    local p=G.profile(c)
    local active=G.upgradeProfile(c)
    local list={
        row("Comparison profile","Active   "..(active and active.name or "?").."   •   Saved   "..(p and p.name or "?"),
            s.mode,"Switch",function() R.toggle(c) end),
        row("Talent split",G.talentLabel(c,J.player()==c),"Character","Review",go(28,3)),
        row("Style",s.profile.."   •   "..(a.t.role or "Unknown").." scoring",s.style,"Change",go(28,1)),
        row("Custom weights","Overrides apply to both profiles, including explicit zeroes.","Scoring","Inspect",go(28,2)),
        row("Planning range","Later items use current gear and weights.",s.ahead and "Through 60" or "Current",
            (c.level or 60)<60 and "Switch" or "At cap",function() R.future(c) end),
        row("Comparison limits","Procs, set bonuses and rotations can change real performance.","Estimates","Review",go(28,4))
    }
    if r then
        list[#list+1]=row("Replacing",s.replaces,G.labels[r.slot],"Candidates",go(113,1))
        list[#list+1]=row("Weighted points",fmt(s.old).." to "..fmt(s.new).."   •   "..s.origin,s.verdict,
            signed(s.gain),go(113,2))
        if s.warning then list[#list+1]=row("Review this comparison",s.warning,"Limits","Inspect",go(113,3)) end
        if r.slot==16 or r.slot==17 then
            list[#list+1]=row("Plan both hands","Inspect a complete weapon swap before changing your equipment.",
                "Loadout lab","Open",go(92,1),132637)
        end
        list[#list+1]=row("Compare two candidates","Select a second item for this slot.","Compare gear","Choose",
            function() ns.GearCompare.pick(c,r,1) end,132637)
    end
    return list,"Profile previews are local to this view. Editing weights or styles affects all scoring for this character."
end
R.snapshot=model
function R.rows(c,m,context,state)
    if not c then return {},"","Choose a character." end
    local s,a=context,state
    if not s or not a then s,a=model(c) end
    if m==2 then
        return s.rows,s.warning or s.replaces.."   •   "..fmt(s.old).." to "..fmt(s.new).." weighted points",
            s.warning or "No recorded stats for this comparison."
    elseif m==3 then return sources(c,s)
    elseif m==4 then return options(c,s,a) end
    return candidates(c,s,a)
end
