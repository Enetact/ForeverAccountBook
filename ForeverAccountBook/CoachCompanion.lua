-- Personal context for the four Smart leveling panes. The only persistent
-- additions are corrections the player explicitly records on this character.
local _,ns=...
local C={}; ns.CoachCompanion=C
local J,G,R,Q,N,E=ns.Journey,ns.Gear,ns.LevelRoute,ns.Guide,ns.Nav,ns.QuestEligibility
local B,I=ns.Expeditions.prep,ns.Insights
local mint,gold,blue,violet,dim="6ee0c6","f0c989","91cafe","d8b2ff","a8bfcb"
local function go(tab,mode) return function() ns.Navigate(tab,mode or 1) end end
local function lens(c,id) return function() ns.QuestLens.open(c,id) end end
local function age(at)
    local now=J.clock()
    return type(at)=="number" and at>0 and now>=at and (J.duration(now-at).." ago") or "unknown"
end
local function visibleGoal(s,id)
    return not (s.state.skip[id] or s.exclusions["q"..id])
end
local function fresh(c,s)
    return c==J.player() and s.ctx.liveList==c.active and s.ctx.finished==c.completed
        and s.ctx.level==c.level and c.active and c.completed
end

local function welcome(c,s,put)
    local run=s.run
    if not (run and run.reconnected and run.paused) then return end
    local last=c.fabTurnins and c.fabTurnins[1]
    local title=last and last.title
    local step=s.steps[1]
    local note=step and ns.QuestAnalysis.instruction(c,step)
        or (s.left<=0 and "Review time before starting your next trip." or "Review your log and possible quests.")
    local r=put("Welcome back  •  "..J.duration(run.seconds).." played",note,
        (run.quests or 0).." handed in","Trip details",go(120,3),134376,blue)
    r.extra=(title and ("Last recorded hand-in • "..title.." • "..age(last.at)) or "No recent hand-in recorded.")..
        "\nOld directions are not reused. Check the current log before continuing."
end

-- Keep turn-ins and outstanding objectives distinct. A visit does not prove
-- that the group finished that wing or earned any particular quest credit.
local function afterDungeon(c,s,put)
    if s.inside then return end
    local wing=s.state.visited or s.run and s.run.instance
    local d=wing and B.lookup(wing)
    if not d then return end
    local ready,active,first,work,seen=0,0,nil,nil,{}
    for _,q in ipairs(d.quests or {}) do
        if not seen[q.id] and s.ctx.live[q.id] and visibleGoal(s,q.id) then
            seen[q.id]=true
            local e=E.resolve(s.ctx,q.id)
            if e.status=="turnin" then ready=ready+1;first=first or q.id
            elseif e.status=="objective" then active=active+1;work=work or q.id end
        end
    end
    local id=first or work
    if not id then return end
    local r=put("After "..d.name,(first and "Turn in " or "Still open • ")..Q.quest(s.ctx,id).name,
        ready.." ready  •  "..active.." open","Quest details",lens(c,id),133739,first and gold or violet)
    r.extra="Related quests still in your log. Double-check the wing and remaining objectives before returning."
end

-- Short out-and-back option while waiting. Only use already-planned outdoor
-- work, count the trip back to the starting point and leave a minute to regroup.
local function whileWaiting(c,s,put)
    if not s.wing or s.inside or s.state.visited==s.wing.name or not s.origin
        or s.state.skip.visit or s.run and s.run.paused or s.wait<=0 or s.left<=0 then return end
    if not s.state.waiting and s.block~="Waiting for a party" then return end
    local spent=s.state.waiting and s.run and s.run.times and s.run.times.wait or 0
    local limit=math.min(s.left,s.wait-spent/60)
    local v=s.steps[1]
    if limit<=1 or not v or not v.id or (v.stage~="Objective" and v.stage~="Turn in") then return end
    local dist=ns.RouteSolver.distance(s.origin,v.p)
    if not dist or not v.work or not s.speed or s.speed<=0 then return end
    local minutes=math.ceil(dist*2/s.speed+v.work+1)
    if minutes>limit then return end
    local r=put("While waiting  •  "..s.wing.name,v.title,
        "Return to this spot","~"..minutes.."m round trip",lens(c,v.id),134376,mint)
    r.extra="Assumes direct travel both ways, this task and 1 minute to regroup.\n"..
        "Your wait setting is an estimate. Confirm departure with your group. No additional XP is counted."
end

local function questReward(c,s,put)
    if not s.gear or not c.gear then return end
    local best
    for _,v in ipairs(s.steps) do
        local r=v.id and s.ctx.best[v.id]
        if r and r.verdict=="Upgrade" and r.slot and (r.gain or 0)>0 and (not best or r.gain>best.gain) then best=r end
    end
    if not best then return end
    local slot=G.labels[best.slot] or "Gear"
    local replaces=I.replacement(c,best)
    local r=put("Reward to watch  •  "..best.name,slot.."  •  Compare with "..replaces,
        "Estimated score",G.formatGain(best.gain).." pts",function(mouse)
            if mouse=="RightButton" then Q.open(c,best.questID,3) else I.open(c,best) end
        end,best.icon or G.icon(best.id),mint)
    r.upgrade=best
    r.extra=Q.quest(s.ctx,best.questID).name.."\n"..G.talentLabel(c,c==J.player())..
        "\nClick to compare and review enchants. Right-click for the full reward choice. Confirm rewards in game."
end

local function party(c,s,put)
    local group=ns.RaidSocial and ns.RaidSocial.questSync(c)
    if not group or not group.enabled or group.peers<1 then return end
    local same
    for _,v in ipairs(s.steps) do
        if v.id and group.same[v.id] and (not same or group.same[v.id]>group.same[same]) then same=v.id end
    end
    if same then
        local r=put("Shared route  •  "..Q.quest(s.ctx,same).name,
            group.same[same].." matching reports  •  "..group.peers.." received","Party","Review",lens(c,same),132485,mint)
        r.extra="Matches active or ready stages only. Individual objective counts may differ. Missing replies are unknown."
    end
    if not s.slots or s.slots==0 then return end
    -- Untrusted peer IDs only select existing local atlas entries. Resolve the
    -- highest-count candidates locally before suggesting a catch-up step.
    local leads={}
    for id,n in pairs(group.reported or {}) do
        local q=ns.QuestIndex[id]
        if q and not s.ctx.live[id] and not s.ctx.done[id] and visibleGoal(s,id) and q.observed
            and Q.allowed(c,q) and q.kind~="raid" and (s.elite or q.kind~="elite" and q.kind~="group" and q.kind~="pvp") then
            leads[#leads+1]={id=id,n=n}
        end
    end
    table.sort(leads,function(a,b) if a.n~=b.n then return a.n>b.n end;return a.id<b.id end)
    for i=1,math.min(8,#leads) do
        local x=leads[i]
        local e=E.resolve(s.ctx,x.id)
        local q=e.q
        if q and visibleGoal(s,e.id) and q.kind~="raid" and (s.elite or q.kind~="elite" and q.kind~="group" and q.kind~="pvp")
            and (e.status=="offer" or e.status=="lead" or e.status=="turnin" or e.status=="objective") then
            local prefix=e.status=="offer" and "Offered here" or e.status=="turnin" and "Turn in" or
                e.status=="objective" and "Finish" or "Check giver"
            local r=put("Catch up  •  "..ns.QuestIndex[x.id].name,prefix.." • "..q.name,
                x.n.." active reports",e.id~=x.id and "Earlier step" or "Check",lens(c,e.id),134332,violet)
            r.extra="Reported by your group within two minutes. Your own prerequisites apply. This does not change your route."
            break
        end
    end
end
local function town(c,s,put)
    local shop=ns.Shopping.summary(c)
    if shop.missing>0 or shop.unknown>0 then
        local r=put("Town checklist",shop.units.." units short  •  "..shop.unknown.." unknown  •  "..shop.unpriced.." unpriced",
            "Shopping","Review",go(114),133633,gold)
        r.extra=(shop.bank and "Bank included when fresh" or "Bag stock only").." • Bank scan "..age(c.bankAt)..
            "\nCheck stock and prices before buying. Your shopping list stays unchanged."
    end
    local skill
    for _,v in ipairs(c.skills or {}) do
        if v.name and v.max and v.rank and v.max>0 and v.max<300 and v.rank>=v.max then skill=v;break end
    end
    if skill then
        put("Check trainer  •  "..skill.name,"Check your level and the next training tier.",
            "Current skill cap",skill.rank.." / "..skill.max,function() ns.Training.open(c,skill.name) end,134566,gold)
    end
    local bank,block
    if s.wing then
        for _,v in ipairs(c.access or {}) do
            if B.applicable(s.wing,v.name) and v.status~="No attune" and v.status~="Attuned" and v.status~="Carried" then
                if v.status=="Bank record" then bank=v else block=block or v end
            end
        end
    end
    if bank or block then
        local check=bank or block
        local r=put("Before "..s.wing.name,check.detail or check.status or "Review requirements.",
            check.kind or "Access",bank and "Check bank" or "Readiness",
            bank and go(3,2) or function() ns.Readiness.open(c,s.wing) end,134344,gold,check.progress)
        r.extra=bank and ("The item was last seen in the bank. Verify it manually. Bank scan "..age(c.bankAt))
            or "Verify access, your group and lockouts before traveling."
    end
    local count,extra,first=0,0
    for _,v in ipairs(s.errands) do
        if v.gather then count=count+1;extra=extra+v.extra;first=first or v end
    end
    if first then
        local r=put("Gathering detours",count.." possible stops  •  "..(J.free(c) or "?").." free slots",
            "Extra travel + work",string.format("~%.1f min",extra),function() ns.GatherRoutes.review(c,first.gather) end,134566,mint)
        r.extra="Fits the current detour allowance at your recorded skill. Direct travel only. Nodes are not guaranteed."
    end
end

-- The only project candidates are held quests and live offers. Tracking adds
-- a quest goal for the next plan without replacing the compass or trip.
local function projectStep(c,s,id)
    if not fresh(c,s) or G.read(InCombatLockdown) or not visibleGoal(s,id) then return end
    local e=E.resolve(s.ctx,id)
    if not e.eligible or e.id~=id or (e.status=="offer" and (E.capacity(c) or 0)<1) then return end
    local q=e.q
    if e.status~="turnin" and (q.kind=="raid" or (not s.elite and
        (q.kind=="group" or q.kind=="elite" or q.kind=="pvp"))) then return end
    if e.status=="objective" and s.ctx.live[id].partial then return end
    return e
end
local function projectCard(c,s,r,id,detail,valid)
    local e=id and projectStep(c,s,id)
    if not e then
        r.extra=r.note.."\nNo confirmed quest to track here yet. Review requirements, your log and open offers."
        return
    end
    local function tracked()
        for _,g in ipairs(c.goals or {}) do if g.kind=="quest" and g.id==id then return true end end
    end
    local original=r.action
    r.extra=r.note.."\n"..e.reason.."\nClick to add a quest goal for your next plan. Right-click for details. Your current directions stay in place."
    r.note=e.q.name.."  •  "..detail
    r.kind=e.step
    r.value=tracked() and "Tracked" or "Track"
    r.questKey=id
    r.action=function(mouse)
        if c~=J.player() or G.read(InCombatLockdown) then return end
        if mouse=="RightButton" or tracked() then return original(mouse) end
        local current=R.current(c)
        local nextStep=projectStep(c,s,id)
        local skipped=ns.SessionPlan.preferences(c)
        if (current and current~=s) or skipped["q"..id] or R.options(c).elite~=s.elite or
                not nextStep or nextStep.status~=e.status or not valid() then
            ns.Planner.message="Project changed. Check the latest quest list.";return
        end
        Q.pin(c,id)
        if tracked() then
            R.tripState(c).preview=nil
            r.value="Tracked"
            ns.Planner.message="Goal added for the next plan  •  "..e.q.name
        end
    end
end
local function repGain(q,name)
    local text=q.reputation or ""
    if text:find(" %-") then return end
    for faction,n in text:gmatch("([^,]+) %+(%d+)") do
        if faction:gsub("^%s+","")==name and tonumber(n)>0 then return tonumber(n) end
    end
end
local function projects(c,s,put)
    if not s.cap then return end
    local access
    for _,v in ipairs(c.access or {}) do
        if v.kind=="Attunement" and v.status~="Attuned" and v.status~="Carried" and v.status~="No attune"
            and (not access or (v.progress or 0)>(access.progress or 0)) then access=v end
    end
    if access then
        local first
        if access.status~="Bank record" then
            for _,chain in ipairs(ns.Chains(c)) do
                if chain.name==access.name then
                    for _,step in ipairs(chain.steps) do
                        local e=E.resolve(s.ctx,step[1])
                        if e.status~="done" then
                            if visibleGoal(s,e.id) and visibleGoal(s,step[1]) then first=e.id end
                            break
                        end
                    end
                    break
                end
            end
        end
        local r=put("Attunement  •  "..access.name,access.detail or "Check known steps.",access.status or "Access",
            first and "Quest chain" or "Review",first and lens(c,first) or go(6),134344,violet,access.progress)
        local records,status=c.access,access.status
        projectCard(c,s,r,first,"Attunement",function() return records==c.access and access.status==status end)
    end
    local rep=ns.Renown.summary(c)
    local repID,gain,reward
    local function consider(id)
        local q=ns.QuestIndex[id]
        if not q then return end
        local n=rep.nearest and repGain(q,rep.nearest)
        local item=s.gear and c.gear and s.ctx.best[id]
        if not n and not item or not projectStep(c,s,id) then return end
        if n and (not gain or n>gain) then repID,gain=id,n end
        if item and item.name and item.questID==id and item.verdict=="Upgrade" and item.slot and
            (item.gain or 0)>(reward and reward.gain or 0) then reward=item end
    end
    for _,a in ipairs(c.active or {}) do consider(a.id) end
    for _,id in ipairs(E.offers(c)) do consider(id) end
    if rep.nearest and rep.id then
        local r=put("Next rank  •  "..rep.nearest,rep.remaining.." reputation left  •  Check linked quests.",
            "Closest surveyed rank","Quests",function() ns.Renown.open(c,rep.id,2) end,133743,blue)
        projectCard(c,s,r,repID,"+"..(gain or 0).." base rep",function() return ns.Renown.summary(c).id==rep.id end)
    end
    local profile,live=G.upgradeProfile(c)
    local r=put("Level 60  •  Gear upgrades",profile and ((live and "Current talents" or "Saved plan").." • "..profile.name.." • Review slots and sources.")
        or "Check gear, talents and available upgrades.",s.wing and "Wing selected" or "Upgrade advisor",
        "By slot",go(119,2),132637,mint)
    projectCard(c,s,r,reward and reward.questID,reward and reward.name,function()
        local item=Q.context(c,true).best[reward.questID]
        return item and item.id==reward.id and item.verdict=="Upgrade" and (item.gain or 0)>0
    end)
    if not s.gear then r.extra="Enable Prefer upgrades in Options to look for a quest upgrade. Click for slot details." end
end

local function personalPace(c,s,put)
    if s.cap then return end
    local sample=s.calibration or 0
    if sample>=3 then
        put("Personal travel pace",sample.." measured legs in this zone and movement mode.",
            "Travel estimate",math.floor(s.speed+.5).." yd/min",nil,134269,mint)
    end
    -- Compare like-for-like forecasts only. A single large hand-in or a
    -- partial/reconnected trip should not set an expected leveling speed.
    local delta,actual,projected={},{},{}
    local _,build=G.read(GetBuildInfo)
    local size=math.max(1,tonumber((G.read(GetNumGroupMembers))) or 1)
    for _,v in ipairs(ns.Activity.history(c)) do
        if v.ended and not v.incomplete and not v.interrupted and not v.discarded and not v.continuous
            and v.origin==s.map and s.map and v.mode==s.style and v.wing==(s.wing and s.wing.name)
            and v.patch==tostring(build or "local") and v.size==size
            and math.abs((v.level or 0)-(c.level or 0))<=3 and v.seconds>=60 and v.rate
            and v.forecast and v.forecast>0 and v.planned and v.planned>0 then
            local expected=v.forecast*60/v.planned
            actual[#actual+1]=v.rate
            projected[#projected+1]=expected
            delta[#delta+1]=v.rate/expected
        end
    end
    if #delta<3 then return end
    local function median(t)
        table.sort(t)
        local mid=math.floor((#t+1)/2)
        return (t[mid]+t[#t+1-mid])/2
    end
    local pct=math.floor(median(delta)*100+.5)
    local r=put("Forecast check  •  "..#delta.." trips",
        math.floor(median(actual)+.5).." XP/h measured  •  "..math.floor(median(projected)+.5).." XP/h planned",
        "Typical result",pct.."% of estimate",nil,134376,pct<80 and gold or mint)
    r.extra="Medians of measured pace, opening forecast and each trip's ratio. Same build, area, mode, wing and party size, within three levels. Excludes interrupted, discarded and rolling trips. The plan may have changed while playing."
end

-- Personal field notes are evidence for the player, never a new atlas entry or
-- an automatic override. Revalidate the exact active step at the moment of use.
local function corrections(c,s,put)
    local v=s.steps[1]
    local saved=type(c.levelCorrections)=="table" and c.levelCorrections or {}
    if v and v.id and (v.stage=="Turn in" or v.stage=="Objective") and R.current(c)==s then
        local function mark()
            if not fresh(c,s) or R.current(c)~=s or s.steps[1]~=v or not ns.MapPins.outdoors() or G.read(UnitOnTaxi,"player") then
                ns.Planner.message="Check your active outdoor route again.";return
            end
            local ctx=ns.Circuits.context(c)
            local e=E.resolve(ctx,v.id)
            if not e.eligible or e.id~=v.id or e.status~=(v.stage=="Turn in" and "turnin" or "objective") then
                ns.Planner.message="Quest changed. Review the new step.";return
            end
            -- A multi-objective quest may advance without changing stage.
            local marker=Q.destination(ctx,e.q)
            if not marker or marker.floor or marker.legacy or marker.map~=v.p.map or
                    marker.x~=v.p.x or marker.y~=v.p.y then
                ns.Planner.message="Marker changed. Check the new stop first.";return
            end
            local here=N.here()
            if not here or v.p.map~=here.map or v.p.floor then
                ns.Planner.message="Check the destination map before saving a correction.";return
            end
            -- Keep only coordinates, source and date. Never store user, NPC
            -- or party identity, client identifiers, chat or mutable route data.
            local function point(p) return {map=p.map,x=p.x,y=p.y} end
            local notes=type(c.levelCorrections)=="table" and c.levelCorrections or {}
            for i,item in ipairs(notes) do
                if item.id==v.id and item.stage==v.stage and item.old and item.old.map==v.p.map and
                    item.old.x==v.p.x and item.old.y==v.p.y then table.remove(notes,i);break end
            end
            table.insert(notes,1,{id=v.id,stage=v.stage,at=J.clock(),old=point(v.p),found=point(here),source=v.source})
            if #notes>24 then table.remove(notes) end
            c.levelCorrections=notes
            ns.Planner.message="Saved a personal correction. Your directions are unchanged."
        end
        local r=put("Found it elsewhere?  •  "..v.title,
            "Save your current location for comparison. This leaves the trail alone.",
            "On this character","Record here",mark,134269,blue)
        r.extra="Use at the actual location. A newer observation replaces the same marker. Keeps the last 24 local notes."
    end
    for _,item in ipairs(saved) do
        local old,found=N.copy(item.old),N.copy(item.found)
        if item.id and item.stage and old and found then
            local function detail(mouse)
                if c~=J.player() or c.levelCorrections~=saved then return end
                for i,note in ipairs(saved) do
                    if note==item then
                        if mouse=="RightButton" then
                            table.remove(saved,i)
                            ns.Planner.message="Removed the personal correction."
                        else ns.QuestMap.showPoint(c,found,"Personal observation") end
                        return
                    end
                end
            end
            local r=put("Your note  •  "..Q.quest(s.ctx,item.id).name,N.format(found).."  •  "..age(item.at),
                item.stage,"Preview",detail,134269,dim)
            r.extra="Original • "..N.format(old).." • "..(item.source or "Route")..
                "\nPersonal observation • "..N.format(found).."\nClick to preview your location. Right-click to remove this note."
        end
    end
end

function C.rows(c,s,out,append,mode)
    if not c or not s or s.refreshing or not s.ctx or s.ctx.c~=c then return end
    local function put(...) return append(out,...) end
    if c~=J.player() then
        if mode==1 then put("Saved character","Last scan "..age(c.updated).."  •  Switch characters to follow this route.",
            "Snapshot","Roster",go(2),134376,dim) end
        return
    end
    if mode==1 then
        welcome(c,s,put)
        if fresh(c,s) then
            afterDungeon(c,s,put)
            whileWaiting(c,s,put)
            questReward(c,s,put)
        end
        projects(c,s,put)
    elseif mode==2 then
        if fresh(c,s) then party(c,s,put) end
        town(c,s,put)
    elseif mode==3 then personalPace(c,s,put)
    elseif mode==4 then corrections(c,s,put) end
end
