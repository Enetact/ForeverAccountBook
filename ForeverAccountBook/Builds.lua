-- Side-by-side gear planning. The comparison build only lives in this session.
-- Keep the original character object for class, training and live API checks.
local _,ns=...
local G,I,J,Q=ns.Gear,ns.Insights,ns.Journey,ns.Guide
local B={};ns.Builds=B
local mint,violet,blue,gold="6ee0c6","d8b2ff","91cafe","f0c989"
local views=setmetatable({},{__mode="k"})
local function view(c) return views[c] or {span=5} end
local function go(m) return function() ns.Navigate(125,m) end end
local function set(c,key,value,m)
    if ns.checking then return end
    local a=view(c)
    if key=="other" then a.slot=nil;a.level=nil end
    if key=="span" or key=="preview" then a.level=nil end
    a[key]=value;views[c]=a
    ns.Navigate(125,m)
end
local function label(p) return p.name.."  •  "..p.phase end
local function icon(p)
    local v=p.items[1] or p.items[16] or p.items[5]
    if v then
        local id=v.icon or G.icon(v.id)
        if id~=134400 then return id end
    end
    return p.role=="Healer" and 135907 or p.role=="Tank" and 132110 or p.role=="Caster" and 135932 or 132337
end
local function alternate(c,p)
    local plan,_,profiles=G.profile(c)
    local v=view(c)
    local first
    for _,q in ipairs(profiles) do
        if q~=p then
            if v.other==q then return q,profiles end
            if not first or first.phase~=p.phase and q.phase==p.phase then first=q end
        end
    end
    if plan~=p and plan.name~=p.name then first=plan end
    return first,profiles
end
local function style(c)
    return (c.bookStyle or "Auto")..(type(c.bookWeights)=="table" and next(c.bookWeights) and " + custom" or "")
end
function B.describe(c)
    local p,auto=G.upgradeProfile(c)
    return "Build outlook",p and ((auto and (c==J.player() and "Active " or "Saved ") or "Plan ")..label(p)) or "No build"
end
local function snapshot(c)
    local p,auto=G.upgradeProfile(c)
    local a=view(c)
    local s={p=p,active=auto and (c==J.player() and "Active" or "Saved") or "Plan",a=a,
        limit=math.min(60,(c.level or 0)+a.span)}
    if not p then return s end
    s.alt,s.profiles=alternate(c,p)
    s.left=G.compare(c,p)
    if s.alt then s.right=G.compare(c,s.alt) end
    s.future=a.preview and s.alt or p
    return s
end
local function title(p) return p.name.."  /  "..p.phase end
local function scaled(x,y) return y and y>0 and math.min(1,x/y) or 0 end
local function progress(m) return m.owned.." / "..m.total end
local function profiles(c,s)
    local out={}
    local function add(p,m)
        local current,preview=p==s.p,p==s.alt
        local role=current and s.active or preview and "Preview" or "Try build"
        local r=Q.row(p.name,p.phase.."  •  "..p.role.."  •  "..m.equipped.." equipped",role,progress(m).." owned",
            function(mouse)
                if current then ns.Navigate(125,mouse=="RightButton" and 4 or 2)
                else set(c,"other",p,mouse=="RightButton" and 4 or 2) end
            end,icon(p))
        r.progress=scaled(m.owned,m.total)
        r.accent=current and blue or preview and violet or mint
        r.extra=G.talentDetails(c).."\n"..G.talentLabel(c,c==J.player()).."\nWeighting  •  "..style(c)..
            "\nOwned counts primary targets in equipment, bags and last scanned bank. Right-click for target pairs."
        out[#out+1]=r
    end
    add(s.p,s.left)
    if s.alt then add(s.alt,s.right) end
    for _,p in ipairs(s.profiles) do if p~=s.p and p~=s.alt then add(p,G.compare(c,p)) end end
    return out,G.talentLabel(c,c==J.player()).."  •  Click to compare. Right-click for targets."
end
-- Cache only winners, never retain the full trace of another build. The
-- finder's identity changes on a rescan, level-up, respec or offer expiry.
local cache
local function usable(r)
    return r.verdict=="Upgrade" and G.labels[r.slot] and type(r.gain)=="number" and r.gain>0 and r.gain<1e9
        and type(r.score)=="number" and type(r.oldScore)=="number" and type(r.level)=="number"
end
local function scan(c,s,p,project)
    local active=I.candidates(c)
    if not cache or cache.active~=active or cache.c~=c or cache.base~=s.p or cache.weights~=c.bookWeights then
        cache={active=active,c=c,base=s.p,weights=c.bookWeights}
    end
    local key=project and "timeline" or p==s.p and "left" or "right"
    local limit=project and s.limit or c.level
    local result=cache[key]
    if result and result.p==p and result.limit==limit then return result end
    local list=active
    if project or p~=s.p then
        list=ns.UpgradeRows(c,5,nil,nil,project and limit or nil,p~=s.p and {preview=p} or nil)
    end
    result={p=p,limit=limit,best={},peak=0,levels={}}
    for _,r in ipairs(list) do
        if usable(r) and r.level>=0 and r.level<=limit and (not project or r.level>c.level) then
            local bucket=result
            if project then
                bucket=result.levels[r.level]
                if not bucket then
                    bucket={best={},peak=0,total=0}
                    result.levels[r.level]=bucket
                end
            end
            local prev=bucket.best[r.slot]
            if not prev or prev.gain<r.gain then
                bucket.best[r.slot]=r
                if not prev and project then bucket.total=bucket.total+1 end
                if r.gain>bucket.peak then bucket.peak=r.gain;bucket.top=r end
            end
        end
    end
    cache[key]=result
    return result
end
local function gained(r) return r and G.formatGain(r.gain) or "—" end
local function attach(row,v)
    row.id=v.id;row.link=v.link or "item:"..v.id;row.quality=v.quality;row.raw=v
    return row
end
-- Standard comparison and planner actions belong to the real profile.
-- Send item identity, slot and source without alternate scores or traces.
local function reference(r,slot)
    return {id=r.id,name=r.name,icon=r.icon,quality=r.quality,link=r.link or "item:"..r.id,
        level=r.level,slot=slot,questID=r.questID,source=r.source,note=r.note or r.source,
        twoHand=r.twoHand,storage=r.storage,price=r.price}
end
local function details(c,p,r,side,accent,peak)
    if not r then
        return Q.row(p.name,"No measured gain for this slot. Check the source list.",side,"No pick",nil,icon(p))
    end
    local ref=reference(r,r.slot)
    local row=Q.row(r.name,p.name.."  •  "..r.source.."  •  "..(r.delta or r.note or "Inspect tooltip"),
        side,gained(r).." pts",function() ns.ItemMenu(c,ref) end,r.icon or G.icon(r.id))
    row.extra=title(p).."\n"..(r.note or "").."\n"..(r.extra or "").."\nClick for item actions."
    row.progress=scaled(r.gain,peak);row.accent=accent
    return attach(row,ref)
end
local function target(c,p,t,side,accent)
    local v=t.target
    if not v then return Q.row(p.name,"No separate target in this build.",side,"—",nil,icon(p)) end
    local from=v.source or G.source(v)
    local ref=reference(v,t.slot)
    local row=Q.row(G.title(v),p.name.."  •  "..from,side,t.state,function() ns.ItemMenu(c,ref) end,v.icon or G.icon(v.id))
    row.extra=title(p).."\n"..from..(v.enchant and ("\nSuggested enchant  •  "..v.enchant) or "")..
        "\n"..#(v.alternates or {}).." alternate targets. Click for item actions."
    row.accent=accent
    return attach(row,ref)
end
local function drill(c,s,L,R,targets)
    local slot=s.a.slot
    local m=targets and 4 or 2
    local a,b=s.left.slots[slot],s.right.slots[slot]
    local label=G.labels[slot]
    local function back() set(c,"slot",nil,m) end
    local list={Q.row(label.."  •  "..G.title(a.worn),"Compare both builds against the same equipped gear.","Worn","All slots",back,
        a.worn and (a.worn.icon or G.icon(a.worn.id)) or 132637)}
    local function pair()
        list[#list+1]=target(c,s.p,a,s.active,blue)
        list[#list+1]=target(c,s.alt,b,"Preview",violet)
    end
    if targets then pair()
    else
        list[#list+1]=details(c,s.p,L.best[slot],s.active,blue,L.peak)
        list[#list+1]=details(c,s.alt,R.best[slot],"Preview",violet,R.peak)
        list[#list+1]=Q.row("Long-term targets","These are phase goals. Some require level 60.","Collection","All targets",
            function() set(c,"slot",nil,4) end,132620)
        pair()
    end
    list[#list+1]=Q.row("Back to all slots",title(s.p).."  vs  "..title(s.alt),label,"Back",back,134332)
    return list,targets and "Click for item actions. Hover a target for source and enchant details."
        or "Each build uses its own scale. Both retain your "..style(c).." weights. Verify item access."
end
local function compare(c,s,targets)
    local L,R
    if not targets then
        if not c.gear or not c.level then return {},"","Scan equipment outside combat to compare gains." end
        L,R=scan(c,s,s.p),scan(c,s,s.alt)
    end
    if s.a.slot then return drill(c,s,L,R,targets) end
    local out={}
    for _,slot in ipairs(G.slots) do
        local left,right=s.left.slots[slot],s.right.slots[slot]
        local a,b,l,r,value,tip
        if targets then
            a,b=left.target,right.target
            l,r=left.owned and 1 or 0,right.owned and 1 or 0
            value=(left.owned and "Yes" or left.state=="Missing" and "No" or a and "?" or "—").." / "..
                (right.owned and "Yes" or right.state=="Missing" and "No" or b and "?" or "—")
            tip=title(s.p).."  •  "..(left.state or "No target").."\n"..title(s.alt).."  •  "..(right.state or "No target")
        else
            a,b=L.best[slot],R.best[slot]
            l,r=scaled(a and a.gain or 0,L.peak),scaled(b and b.gain or 0,R.peak)
            value=gained(a).." / "..gained(b)
            tip=title(s.p).."  •  "..(a and a.note or "No gain").."\n"..title(s.alt).."  •  "..(b and b.note or "No gain")..
                "\nEach bar compares gain to the strongest slot in that build. Scores exclude procs and set bonuses."
        end
        local same=a and b and a.id==b.id and (targets or a.link==b.link)
        local first=a or b or left.worn
        local line=same and G.title(a) or (G.title(a).."  /  "..G.title(b))
        local row=Q.row(G.labels[slot],line,same and "Shared" or a and b and "Different" or a and s.active or b and "Preview" or "—",
            value,function() set(c,"slot",slot,targets and 4 or 2) end,first and (first.icon or G.icon(first.id)) or 132637)
        row.leftRatio=l;row.rightRatio=r;row.accent=same and gold or mint
        row.extra=tip.."\nWorn  •  "..G.title(left.worn).."\nClick for both items and their sources."
        row.slot=slot;out[#out+1]=row
    end
    local hint=targets and "Owned per build. ? means unseen. Click for sources."
        or "Gains per build. Bars scale separately. Click a slot for details."
    return out,s.p.name.." / "..s.alt.name.."  •  "..hint
end
local function timeline(c,s)
    if not c.gear or not c.level or c.level<1 then return {},"","Scan your level and equipment outside combat." end
    if c.level>=60 then
        return {Q.row("Level cap reached","Compare endgame targets and their sources.",s.p.name,"Targets",go(4),132620),
            Q.row("Compare gains","Compare both builds at your current level.",s.alt.name,"Side by side",go(2),132637)},
            "No higher character levels. Review each phase on the Builds tab."
    end
    local data=scan(c,s,s.future,true)
    local bucket=data.levels[s.a.level]
    local out={}
    local note=s.future.name.."  •  Today's gear and weights. Check training, availability and prerequisites."
    if bucket then
        out[1]=Q.row("Level "..s.a.level,"Top gain per position. Click an item for source actions.",s.future.name,"All levels",
            function() set(c,"level",nil,3) end,134376)
        for _,slot in ipairs(G.slots) do
            local r=bucket.best[slot]
            if r then
                local row=details(c,s.future,r,G.labels[slot],s.a.preview and violet or blue,bucket.peak)
                row.note=r.source.."  •  "..(r.location or r.note or "Check source")
                out[#out+1]=row
            end
        end
        return out,note
    end
    for level=c.level+1,s.limit do
        local v=data.levels[level]
        if v then
            local best=v.top
            local row=Q.row("Level "..level.."  •  "..G.labels[best.slot],best.name.."  •  "..best.source,
                v.total.." slots",gained(best).." pts",function() set(c,"level",level,3) end,best.icon or G.icon(best.id))
            row.progress=v.total/#G.slots;row.accent=s.a.preview and violet or blue
            row.extra=title(s.future).."\n"..(best.note or "").."\n"..(best.delta or "")..
                "\nBar shows positions with a potential gain at this level. Click to see each slot."
            out[#out+1]=row
        end
    end
    return out,note,"No measured gains at these levels. Extend the range or change builds."
end
function B.rows(c,m,s)
    s=s or snapshot(c)
    if not s.p then return {},"","No profile for this class. Scan a supported character." end
    if m==1 then return profiles(c,s) end
    if not s.alt then return {},"","A second profile is needed to compare builds." end
    if m==3 then return timeline(c,s) end
    return compare(c,s,m==4)
end
function B.toolbar(c,t,m,tile,action,menu,entry)
    local s=snapshot(c)
    local a=s.a
    local function choose()
        local options={}
        for _,p in ipairs(s.profiles or {}) do
            if p~=s.p then
                options[#options+1]=entry(label(p),function() set(c,"other",p,m==1 and 2 or m) end,icon(p),s.alt==p)
            end
        end
        if #options>0 then menu("Preview a build  •  Keeps your plan",options) end
    end
    local function levels()
        if (c.level or 0)>=60 then ns.Navigate(125,4);return end
        local list={entry("Follow "..(s.p and s.p.name or "character"),function() set(c,"preview",false,3) end,132337,not a.preview)}
        if s.alt then
            list[#list+1]=entry("Preview "..label(s.alt),function() set(c,"preview",true,3) end,icon(s.alt),a.preview)
        end
        for _,n in ipairs({5,10,60}) do
            list[#list+1]=entry(n==60 and "Through level 60" or "Next "..n.." levels",function() set(c,"span",n,3) end,134376,a.span==n)
        end
        menu("Forecast build and range",list)
    end
    local function slots()
        local mode=m==4 and 4 or 2
        local list={entry("All slots",function() set(c,"slot",nil,mode) end,132637,not a.slot)}
        for _,slot in ipairs(G.slots) do
            local v=G.inventory(c).worn[slot]
            list[#list+1]=entry(G.labels[slot],function() set(c,"slot",slot,mode) end,v and (v.icon or G.icon(v.id)) or 132637,a.slot==slot)
        end
        menu("Inspect a position",list)
    end
    local cap=(c.level or 0)>=60
    tile(1,s.active:upper(),s.p and s.p.name or "Scan first",s.p and (s.p.phase.."  •  "..progress(s.left)) or "No profile",
        s.p and icon(s.p) or 132337,go(1),blue)
    tile(2,"PREVIEW",s.alt and s.alt.name or "Choose build",s.alt and (s.alt.phase.."  •  "..progress(s.right)) or "Select profile",
        s.alt and icon(s.alt) or 136244,choose,violet)
    tile(3,m==4 and "TARGETS" or "COMPARE",G.labels[a.slot] or "All slots",style(c).." weights",132637,slots,mint)
    tile(4,cap and "ENDGAME" or "NEXT LEVELS",cap and "Phase targets" or ("To level "..s.limit),cap and "Compare ownership" or
        (s.future and s.future.name or "Choose range"),cap and 132620 or 134376,levels,gold)
    action("Tools",function()
        menu("Build tools",{entry("Change preview",choose,136244),entry("Compare a slot",slots,132637),
            entry("All gains",function() set(c,"slot",nil,2) end,132637),
            entry("All phase targets",function() set(c,"slot",nil,4) end,132620),
            entry("Forecast range",levels,134376),entry("Upgrade advisor",function() ns.Navigate(119,1) end,132620),
            entry("Reset preview",function() if not ns.checking then views[c]=nil;ns.Navigate(125,1) end end,134332)})
    end)
    return {owner=c,tab=t,data=s}
end
