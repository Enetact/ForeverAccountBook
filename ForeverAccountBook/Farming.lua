-- Suggested scouting areas and manual timed comparisons. No movement or economic actions.
local _,ns=...
local G,J=ns.Gear,ns.Journey
local F={routes={}}
ns.Farming=F
local index,selection,running,view={},{},{},{}
local items={
 [2589]="Linen Cloth",[2592]="Wool Cloth",[4306]="Silk Cloth",[4338]="Mageweave Cloth",[14047]="Runecloth",
 [2770]="Copper Ore",[2771]="Tin Ore",[2772]="Iron Ore",[3858]="Mithril Ore",[10620]="Thorium Ore",
 [2447]="Peacebloom",[765]="Silverleaf",[2450]="Briarthorn",[3355]="Wild Steelbloom",[3357]="Liferoot",
 [8846]="Gromsblood",[13463]="Dreamfoil",[13467]="Icecap",[6522]="Deviate Fish",
 [3182]="Spider's Silk",[1081]="Crisp Spider Meat",
 [2319]="Medium Leather",[4234]="Heavy Leather",
 [7068]="Elemental Fire",[7078]="Essence of Fire",[12820]="Winterfall Firewater",
}
local A,H="Alliance","Horde"
local function route(key,title,lo,hi,side,zone,map,points,targets,loop,risk,sell,skill,rank)
    local r={key=key,title=title,lo=lo,hi=hi,side=side,zone=zone,map=map,points=points,
        targets=targets,loop=loop,risk=risk,sell=sell,skill=skill,rank=rank}
    index[key]=r
    F.routes[#F.routes+1]=r
end
-- Approximate outdoor landmarks, in percent. They are not guaranteed spawns or paths.
route("local","Quest circuit",1,60,nil,"Your current area",nil,{}, {},
 "Take two nearby quests in the same direction. Loot each target and turn both in on the way back.",
 "Check quest level and group tags. At cap use unfinished quests only. Stop if travel dominates.",
 "Compare reward tooltips before choosing. Keep upgrades, vendor surplus and list useful unbound materials.")
route("north","Northshire pocket money",1,12,A,"Elwynn Forest",1429,{{52.4,39.3,"Northshire Valley"}},{2589},
 "Start on local quests. As you level, alternate kobolds and the outer Defias camp, then return to the abbey.",
 "Avoid deep caves and skip enemies above your level. Keep an open retreat to the road.",
 "Sell gray drops at each turn-in. Save linen until you can compare its price with bandages.")
route("trials","Valley vendor loop",1,13,H,"Durotar",1411,{{44.5,64.1,"Valley of Trials"}},{},
 "Pair your first quests with nearby boars and scorpids. Complete a short circle back to the quest hub.",
 "Stay outside the cave until the quests lead there. Drink or eat before repeating.",
 "Sell gray parts. Check white meats against cooking needs before vendoring them.")
route("copperA","Elwynn copper",7,18,A,"Elwynn Forest",1429,{{42.8,65.3,"Goldshire"},{38,85.4,"Fargodeep Mine"}},{2770},
 "Turn on mineral tracking. Search rock outcrops south of town and sweep the slopes outside the mine.",
 "Bring a mining pick. Skip contested tunnels and double back on the opposite slope.",
 "Compare equal quantities of ore and smelted bars. Save rough stone separately for engineers.","Mining",1)
route("copperH","Durotar copper",7,18,H,"Durotar",1411,{{53.4,42.3,"Razor Hill"},{45.1,45.1,"Razormane Grounds"}},{2770},
 "Follow rocky ground west from town with mineral tracking on. Check slopes on the return leg.",
 "Bring a pick. Stop before the quillboar packs if you cannot clear a safe approach.",
 "Test a small copper lot first. Compare the same input as bars and keep rough stone separate.","Mining",1)
route("linenA","Jangolode linen",13,21,A,"Westfall",1436,{{43.8,20.7,"Jangolode Mine"}},{2589},
 "Clear single Defias and kobolds outside the mine. Return to the road after one sweep of the entrance.",
 "Watch for runners and respawns behind you. If quest groups arrive, move along the outer hills.",
 "Combine small cloth stacks. Compare raw linen with the bolt yield in your recipe book.")
route("linenH","Oasis linen",14,22,H,"The Barrens",1413,{{46.8,39.4,"Lushwater Oasis"}},{2589},
 "Work around the outer centaur camps. Pull away from patrols and return by the shoreline.",
 "Keep a clear route north. Do not follow a fleeing enemy through another pack.",
 "Save linen and greens. Check usable upgrades before comparing vendor value with a listing.")
route("herbs","Barrens herbs",15,26,H,"The Barrens",1413,{{52,30,"The Crossroads"},{44.8,23.1,"The Forgotten Pools"}},{2447,765,2450},
 "Sweep the grass and brush northwest of town. Track herbs and return along a parallel strip of open ground.",
 "Start with Peacebloom and Silverleaf. Only add Briarthorn at skill 70. Avoid occupied camps.",
 "Price each herb separately. List small lots suitable for a few potions before a large batch.","Herbalism",1)
route("deviate","Deviate Fish circuit",18,36,nil,"The Barrens",1413,{{46.8,39.4,"Lushwater Oasis"},{55,42.9,"The Stagnant Oasis"}},{6522},
 "Bring a pole and lures. Try ten casts along a clear bank, then compare a second oasis.",
 "Move if nearby beasts interrupt your casts. Alliance players should avoid Horde guards and hubs.",
 "Compare raw Deviate Fish with cooked output only if you know the recipe. Include the lure cost.","Fishing",1)
route("gnolls","Mosshide wool",22,32,A,"Wetlands",1437,{{57.5,73.5,"Thelgen Rock area"}},{2592,2589},
 "Look for Mosshide groups on open ground. Clear the outer packs one by one before checking the return path.",
 "Keep runners away from camp centers. Skip the busiest packs when questers need them.",
 "Separate wool from linen. Check gems and greens individually before vendoring the rest.")
route("fields","Hillsbrad wool",26,34,H,"Hillsbrad Foothills",1424,{{32.8,36.7,"Hillsbrad Fields"}},{2592,2589},
 "Work the outside of the fields. Target isolated hostile humanoids and make a short loop back to the road.",
 "Stay clear of guards and buildings. If patrols overlap, move east to Durnholde.",
 "Price wool first. Keep linen as a separate lot and compare cloth demand against current deposits.")
route("keep","Durnholde cloth",23,33,nil,"Hillsbrad Foothills",1424,{{79.7,39.8,"Durnholde Keep"}},{2592,2589},
 "Check for Syndicate members on the perimeter. Pull to ground you already cleared and loop around the approach.",
 "Avoid bridge congestion and prison objectives. Swap to Mudsnouts when you outlevel this camp.",
 "Keep wool, linen and unbound greens. Sell grays on the return journey to include travel time.")
route("spiders","Moss creeper silk",24,35,A,"Hillsbrad Foothills",1424,{{53.6,66.4,"Spider sweep east"},{50.2,75,"Spider sweep south"}},{3182,1081},
 "Make a shallow arc between these two areas looking for Forest Moss Creepers. Check the return leg before waiting.",
 "Poison adds recovery time. Stay clear of the shore packs. Horde players should avoid nearby Southshore guards.",
 "Compare Spider's Silk and cooking meat separately. Vendor gray parts. Do not budget for a rare drop.")
route("tin","Wetlands tin",24,35,A,"Wetlands",1437,{{57.5,73.5,"Thelgen foothills"}},{2771},
 "With mineral tracking active, follow the southern rock line west, then return across the nearby foothills.",
 "Check each node's skill requirement. Skip caves, cliffs and the higher-level eastern approaches.",
 "Compare raw tin with a bronze batch after accounting for the copper. Save coarse stone separately.","Mining",65)
route("mud","Mudsnout textiles",28,37,nil,"Hillsbrad Foothills",1424,{{64.1,61.7,"Nethander Stead"}},{2592,4306},
 "Scout the open fields for Mudsnout gnolls. Pull a single enemy away from its neighbors and clear a half-circle.",
 "Work from the eastern edge if approaching as Horde. Watch for patrols and keep clear of Southshore.",
 "Record wool and silk separately because the level bands overlap. Check ten kills before committing to a long lap.")
route("bear","Hillsbrad hides",29,37,nil,"Hillsbrad Foothills",1424,{{48.4,32,"Darrow Hill"}},{2319},
 "Track down individual skinnable bears on the hillsides. Finish looting each corpse before skinning it.",
 "Carry a skinning knife. Check the corpse for the exact rank. Skip high-level beasts or town guards.",
 "Price medium leather separately from hides. Compare the raw stack with the input cost of leatherworking.","Skinning",150)
route("northfold","Northfold silk",33,42,nil,"Arathi Highlands",1417,{{32.9,27.1,"Northfold Manor"}},{4306},
 "Clear Syndicate stragglers outside the fences. Move between the field and the road as packs respawn.",
 "Avoid the buildings when solo. If another group controls the farm, try the Stranglethorn ruins.",
 "Test a silk lot for tailors. Hold valuable green equipment until you can compare similar listings.")
route("iron","Arathi iron",33,45,nil,"Arathi Highlands",1417,{{32.9,27.1,"Northfold foothills"}},{2772},
 "Use the manor as a landmark. Sweep the rocky northern boundary with mineral tracking on and reverse at blocked terrain.",
 "Bring a pick. Ignore nodes in guarded compounds. Skip higher-rank deposits until trained.",
 "Check the price of one ore against one bar. Count gems separately before choosing the next lap.","Mining",125)
route("steel","Arathi wild herbs",33,45,nil,"Arathi Highlands",1417,{{32.9,27.1,"Northern hillside"}},{3355},
 "Use herb tracking along the northern hills outside the manor. Walk the lower slope back to your start.",
 "Check the terrain before approaching a steep node. Leave the fenced camp alone.",
 "Compare a small Wild Steelbloom lot with the sizes used in potion recipes. Keep other herbs separate.","Herbalism",115)
route("flats","Shimmering Flats hides",35,44,nil,"Thousand Needles",1441,{{74.6,74.4,"The Shimmering Flats"}},{4234,2319},
 "Circle open ground near the racetrack. Choose skinnable beasts you can kill without resting after every pull.",
 "Bring a knife. Check higher-level corpses for their rank. Leave a clear path back to the track.",
 "Sort heavy and medium leather separately. Vendor gray parts and count the return leg.","Skinning",175)
route("ruins","Bloodscalp silk",37,45,nil,"Stranglethorn Vale",1434,{{29.3,19.1,"Bal'lal Ruins"}},{4306},
 "Look for Bloodscalp trolls along the edge of the ruins. Pull out of sight of ranged packs before engaging.",
 "Check levels and patrols first. Avoid faction hubs and skip tightly grouped casters.",
 "Save silk and check green weapon vendor values. Compare one small listing with your deposit before posting more.")
route("life","Stranglethorn river herbs",38,48,nil,"Stranglethorn Vale",1434,{{40.8,18.4,"Lake Nazferiti"}},{3357},
 "Follow the waterline with herb tracking on. Check both banks where you can cross without swimming into enemies.",
 "Avoid crocolisks and guarded approaches. Choose one clear bank if the opposite side is busy.",
 "Test a small Liferoot lot for potion makers. Compare against the cost of crafting from your own stock.","Herbalism",150)
route("sail","Bloodsail cloth",45,53,nil,"Stranglethorn Vale",1434,{{23.6,52.8,"Bloodsail Compound"},{26.7,74.8,"Booty Bay"}},{4338,4306},
 "Scout the pirate shore and pull single humanoids away from their camp. Finish the trial after a vendor stop in town.",
 "Check faction goals before killing pirates. Avoid ships, grouped enemies and neutral guards in combat.",
 "Measure Mageweave separately from silk. Look up unbound recipes and equipment before selling.")
route("dune","Dunemaul Mageweave",48,57,nil,"Tanaris",1446,{{40.5,56,"Dunemaul Compound"},{52.1,27,"Gadgetzan"}},{4338},
 "Clear the outer ogres in one direction, starting with lone melee targets. Include the ride back to a merchant.",
 "Pull casters out of sight and avoid the cave. Leave enough space for respawns behind you.",
 "Check Mageweave in tailoring-sized batches. Compare vendor proceeds from gray weapons with the time spent returning.")
route("mith","Tanaris mithril",47,57,nil,"Tanaris",1446,{{52.1,27,"Gadgetzan"},{53.6,45.8,"Broken Pillar"}},{3858},
 "Scout the rocky outskirts of the desert from Gadgetzan. Use the pillar to orient the return leg and check outcrops.",
 "Carry a pick. Avoid elite areas and long detours for a node you cannot safely reach.",
 "Check mithril ore and bar prices per unit. Put solid stone and gems in their own lots.","Mining",175)
route("grom","Felwood Gromsblood",53,60,nil,"Felwood",1448,{{50.9,81.3,"Emerald Sanctuary"},{41,85.7,"Jadefire Glen"}},{8846},
 "Sweep the approach to the demon camps with herb tracking on, then return along a different hillside.",
 "Stop at the perimeter if the camp is dense. Clear patrols before gathering and avoid caster chains.",
 "Check flask and potion demand before posting Gromsblood. Compare several small lots across play times.","Herbalism",250)
route("corin","Corin's Runecloth",57,60,nil,"Eastern Plaguelands",1423,{{53.3,57.3,"Corin's Crossing"},{71.9,50.3,"Light's Hope Chapel"}},{14047},
 "Scout loose undead on the outside of town. Pull one at a time and return to the chapel for a vendor pass.",
 "Avoid the center, patrols and clustered casters. Stop if recovery or repair costs rise.",
 "Compare Runecloth demand with the value of saved bandages. Check unbound greens one by one.")
route("dream","Plaguelands Dreamfoil",57,60,nil,"Eastern Plaguelands",1423,{{71.9,50.3,"Light's Hope Chapel"}},{13463},
 "Leave the chapel on open ground with herbs tracked. Sweep the outskirts of clear fields and return by the road.",
 "Avoid town centers and dense undead. Skip nodes guarded by elites or multiple casters.",
 "Check demand before raid times. Price Dreamfoil by unit and reserve personal consumable materials.","Herbalism",270)
route("ice","Winterspring Icecap",58,60,nil,"Winterspring",1452,{{61.5,37,"Everlook"},{53.5,40.5,"Lake Kel'Theril"}},{13467},
 "Start with a sweep of open snow outside Everlook. Use the lake as a turning point and return on another line.",
 "Stay outside the undead ruins and check for roaming threats. Avoid long waits for a single herb.",
 "Test a small Icecap listing before posting a full stack. Compare equivalent potion inputs after fees.","Herbalism",290)
route("thori","Winterspring thorium",58,60,nil,"Winterspring",1452,{{61.5,37,"Everlook"}},{10620},
 "Use Everlook as your base. Check cliff bases outside town with mineral tracking up, then reverse along the next ridge.",
 "Bring a mining pick. Check the rank of each vein. Rich veins can require more skill. Skip caves if solo.",
 "Price thorium, gems and dense stone separately. Compare short circuits with a larger loop at the same time of day.","Mining",245)

route("plume","Fire Plume elementals",56,60,nil,"Un'Goro Crater",1449,{{50,49.3,"Fire Plume Ridge"}},{7068,7078},
 "Check the lower ridge for Scorching Elementals. Try ten isolated pulls before committing to a longer circuit.",
 "Watch for roaming threats. Check fire resistance or immunity with a single pull. Switch farms if kill times drag.",
 "Compare Elemental Fire and Essence of Fire separately. Record a run with no rare drops before estimating demand.")
route("ursa","Winterfall supplies",59,60,nil,"Winterspring",1452,{{67.1,34.1,"Winterfall Village"},{61.5,37,"Everlook"}},{12820},
 "Scout the outer Winterfall groups east of Everlook. Pull single Ursa and Shaman targets onto clear ground.",
 "Check levels before pulling. Interrupt casters where possible and avoid the chief and grouped guards.",
 "Check Firewater demand around raid times. Keep the Empty Firewater Flask separate for its quest.")

local function label(r) return r.title.."  •  "..r.zone end
local function row(name,note,kind,value,action,extra)
    return {name=name,note=note,kind=kind,value=value,action=action,extra=extra}
end
local function go(t,m) return function() ns.Navigate(t,m) end end
local function current(c) return c and c==J.player() end
local function status(msg)
    if ns.Planner then ns.Planner.message=msg end
end
function F.active(c) return current(c) and running[c]~=nil end
local function stock(list)
    local counts={}
    for _,v in ipairs(list or {}) do
        if v.id then counts[v.id]=(counts[v.id] or 0)+(v.count or 1) end
    end
    return counts
end
local function itemNames(r)
    local names={}
    for _,id in ipairs(r.targets) do names[#names+1]=items[id] end
    return #names>0 and table.concat(names," / ") or "Quest rewards and vendor goods"
end
local function totalRate(net,elapsed)
    if elapsed<300 then return end
    local rate=net*3600/elapsed
    return rate<0 and math.ceil(rate-.5) or math.floor(rate+.5)
end
local function hourly(x) return x and J.money(x).."/h" or "Under 5 min" end
local function skill(c,r)
    if not r.skill then return true,"No training" end
    if r.gather and ns.GatherRoutes then return ns.GatherRoutes.trained(c,r) end
    for _,v in ipairs(c.skills or {}) do
        if v.name==r.skill and v.rank then
            return v.rank>=r.rank,r.skill.."  "..v.rank.."/"..r.rank
        end
    end
    return false,"Check "..r.skill.." "..r.rank
end
local function rankHistory(c)
    local out,by={},{}
    for _,trial in ipairs(c.farmLog or {}) do
        if not trial.excluded and trial.elapsed>=300 and index[trial.key] then
            local x=by[trial.key]
            if not x then
                x={route=index[trial.key],n=0,net=0,elapsed=0}
                out[#out+1]=x;by[trial.key]=x
            end
            x.n=x.n+1;x.net=x.net+trial.net;x.elapsed=x.elapsed+trial.elapsed
        end
    end
    for _,x in ipairs(out) do x.rate=totalRate(x.net,x.elapsed) end
    table.sort(out,function(a,b)
        if a.rate~=b.rate then return a.rate>b.rate end
        if a.elapsed~=b.elapsed then return a.elapsed>b.elapsed end
        return a.route.key<b.route.key
    end)
    for i,x in ipairs(out) do x.place=i end
    return out,by
end
local function recommendations(c,all)
    local level=c.level or 1
    local here=current(c) and G.read(C_Map and C_Map.GetBestMapForUnit,"player")
    local rows={}
    local _,by=rankHistory(c)
    for _,r in ipairs(F.routes) do
        local trained,req=skill(c,r)
        local same=r.map and (here==r.map or c.zone==r.zone)
        local party=not r.side or c.faction==r.side
        local ready=party and level>=r.lo and trained
        local fit=(level<=r.hi or same) and (not r.gather or ns.GatherRoutes.inBand(c,r))
        local hist=by[r.key]
        if all or (ready and fit) then
            local why=not party and (r.side.." route") or level<r.lo and ("Later at "..r.lo)
                or not trained and req or same and "In zone" or level>r.hi and "Lower level"
                or r.skill and (r.skill.." "..r.rank.."+") or "Level fit"
            local score=(same and 45 or 0)+(r.skill and 12 or 0)-math.abs(level-(r.lo+r.hi)/2)
            if hist and hist.n>=2 and hist.elapsed>=1200 then
                score=score+(hist.rate>0 and math.max(3,16-hist.place) or hist.rate<0 and -8 or 0)
            end
            if r.key=="local" then score=-100 end
            rows[#rows+1]={r=r,score=score,why=why,hist=hist,req=req}
        end
    end
    if not all then table.sort(rows,function(a,b)
        if a.score~=b.score then return a.score>b.score end
        return a.r.key<b.r.key
    end) end
    return rows
end
local function selected(c)
    return index[selection[c]] or (running[c] and index[running[c].key]) or recommendations(c,false)[1].r
end
local function open(c,r)
    return function() selection[c]=r.key;ns.Navigate(42,3) end
end
local function point(c,r,p)
    if not current(c) then return end
    return function()
        if not current(c) then return end
        if not ns.Nav or not ns.Nav.set then status("Directions unavailable. Use the map coordinates.");return end
        local ok,why=ns.Nav.set(c,{map=r.map,x=p[1],y=p[2],label=p[3]})
        status(ok and ("Direction set  •  "..p[3]) or why or "Check your zone map.")
    end
end

-- Capture XP only from fresh, uncapped endpoints. Cached character XP can be stale.
local function experience()
    local level=G.read(UnitLevel,"player")
    local xp=G.read(UnitXP,"player")
    local cap=G.read(UnitXPMax,"player")
    if type(level)=="number" and level>0 and level<60 and type(xp)=="number"
        and type(cap)=="number" and xp>=0 and xp<cap then
        return {level=level,xp=xp,cap=cap}
    end
end
local function xpChange(a,b)
    if not a or not b then return end
    if b.level==a.level and a.cap==b.cap and b.xp>=a.xp then return b.xp-a.xp end
    if b.level==a.level+1 then return a.cap-a.xp+b.xp end
end

-- Fresh endpoints matter. A blocked scan must not silently reuse the old bag count.
local function endpoint(c,closing)
    if not current(c) then return end
    local before=c.bags
    if not closing then
        if G.read(InCombatLockdown) or not ns.Capture or ns.Capture()~=c or c.bags==before then return end
    end
    local now=J.clock()
    local money=G.read(GetMoney)
    if not c.bags or not c.bagAt or math.abs(now-c.bagAt)>2 or type(money)~="number" then return end
    return {at=now,money=money,counts=stock(c.bags),experience=experience()}
end
local function changes(a,b)
    local diff={}
    for id,n in pairs(b) do
        local d=n-(a[id] or 0)
        if d~=0 then diff[id]=d end
    end
    for id,n in pairs(a) do if not b[id] then diff[id]=-n end end
    return diff
end
local function split(run,at)
    local since=math.max(0,at-(run.phaseAt or run.at))
    return (run.travel or 0)+(run.phase=="Travel" and since or 0),
        (run.idle or 0)+(run.phase=="Idle" and since or 0)
end
local function snapshot(run,finish)
    local travel,idle=split(run,finish.at)
    local elapsed=math.max(0,finish.at-run.at)
    local net=finish.money-run.money
    return {key=run.key,start=run.at,finish=finish.at,elapsed=elapsed,net=net,rate=totalRate(net,elapsed),
        travel=travel,idle=idle,phase=run.phase or "Gather",
        zone=run.zone,level=run.level,xp=xpChange(run.experience,finish.experience),delta=changes(run.counts,finish.counts)}
end
local function start(c,r)
    if not current(c) or running[c] then return end
    local a=endpoint(c)
    if not a then status("Need fresh money and bags. Retry outside combat.");return end
    a.key=r.key;a.zone=c.zone;a.level=c.level
    running[c]=a;view[c]=nil;selection[c]=r.key
    ns.Navigate(43,1)
end
local function stop(c,closing)
    local run=running[c]
    if not current(c) or not run then return end
    local b=endpoint(c,closing)
    if not b or b.at<run.at then
        if not closing then status("No fresh end scan. Trial still running. Retry outside combat.") end
        return
    end
    local saved=snapshot(run,b)
    saved.closed=closing or nil
    saved.excluded=closing or nil
    c.farmLog=c.farmLog or {}
    table.insert(c.farmLog,1,saved)
    if #c.farmLog>40 then table.remove(c.farmLog) end
    running[c]=nil;view[c]=saved
    if not closing then ns.Navigate(43,2) end
end
-- Collector.lua is loaded first. Only close on logout when the final bag scan is fresh.
if CreateFrame then
    local watch=CreateFrame("Frame")
    watch:RegisterEvent("PLAYER_LOGOUT")
    watch:SetScript("OnEvent",function()
        local c=J.player()
        if c and running[c] then stop(c,true) end
    end)
end
local function live(c)
    local run=running[c]
    if not run or not current(c) then return end
    return snapshot(run,{at=J.clock(),money=c.money or run.money,counts=stock(c.bags)})
end
local function trialRow(c,r)
    if not current(c) then return row("View only","Log in on this character to time a trial.","Character","Offline") end
    if running[c] then return row("Trial in progress",index[running[c].key].title,"Farm log","Open",go(43,1)) end
    local ok,req=skill(c,r)
    local issue=r.side and c.faction~=r.side and (r.side.." route") or (c.level or 1)<r.lo and ("Suggested level "..r.lo) or not ok and req
    if issue then return row("Check requirements",issue..". Choose another route or use Quest circuit.","For you","Browse",go(42,1)) end
    return row("Start timed trial",label(r),"Wallet + bags","Start",function() start(c,r) end,
        "Start on location. End at the same point for a fair comparison. Stop before logging out.")
end
local function listRoutes(c,all)
    local out={}
    for _,v in ipairs(recommendations(c,all)) do
        local r=v.r
        local more=v.req.."  •  "..(r.side or "Either faction").."\n"..r.loop.."\n"..r.risk.."\n"..r.sell
        if v.hist then more=more.."\nYour wallet  •  "..hourly(v.hist.rate).." over "..v.hist.n.." trials." end
        local line=row(r.title,r.zone.."  •  "..itemNames(r),"Lv "..r.lo.."–"..r.hi,v.why,open(c,r),more)
        line.keywords=r.skill or "No profession"
        out[#out+1]=line
    end
    return out,all and "Browse every route. Levels are suggestions. Click for steps and map points."
        or "Matches zone, training and level. Personal results matter after two trials and 20 minutes."
end
local function routeView(c,r)
    local _,req=skill(c,r)
    local out={row(r.title,r.zone.."  •  "..(r.side or "Either faction"),"Lv "..r.lo.."–"..r.hi,req),
        trialRow(c,r),row("What to collect",itemNames(r),"Markets","Compare",go(42,4),r.sell)}
    for i,p in ipairs(r.points) do
        out[#out+1]=row(i.."  •  "..p[3],r.zone.."  •  Landmark, check the terrain first.",
            string.format("%.1f, %.1f",p[1],p[2]),current(c) and "Direction" or "Map",point(c,r,p),r.loop)
    end
    out[#out+1]=row("Run the loop",r.loop,"Approach","Scout",nil,r.loop)
    out[#out+1]=row("Watch for",r.risk,"Risk","Check",nil,r.risk)
    out[#out+1]=row("After the run",r.sell,"Markets","Open",go(42,4),r.sell)
    out[#out+1]=row("Before starting","Clear space and note travel costs. Keep spare room for unexpected drops.",
        "Bag space",J.free(c) and (J.free(c).." free") or "Scan bags")
    local added=0
    for _,v in ipairs(recommendations(c,false)) do
        if v.r~=r and added<2 then
            added=added+1
            out[#out+1]=row("Alternative  •  "..v.r.title,label(v.r),v.why,"Route",open(c,v.r),v.r.loop)
        end
    end
    return out,"Hover any step for the full instructions. Directions point to landmarks only."
end
local function vendor(id)
    local api=C_Item or {}
    if api.IsItemDataCachedByID and not G.read(api.IsItemDataCachedByID,id) then return end
    local fn=api.GetItemInfo or GetItemInfo
    if fn then return G.read(function() return (select(11,fn(id))) end) end
end
local function market(c,r)
    local out={row(r.title,r.sell,"Route","View",open(c,r),r.sell)}
    local counts=stock(c.bags)
    local seen=c.trade and c.trade.auctions
    for _,id in ipairs(r.targets) do
        local own=0
        for _,v in ipairs(seen and seen.rows or {}) do
            if id==v.id and not v.sold and (not v.expires or v.expires>J.clock()) then own=own+(v.count or 1) end
        end
        local price=vendor(id)
        if type(price)~="number" or price<0 then price=nil end
        local note=(counts[id] or 0).." in bags  •  "..(seen and (own.." listed at last AH scan") or "Listings unscanned")
        local line=row(items[id],note,"Vendor each",price and J.money(price) or "Check tooltip",nil,r.sell)
        line.id=id;line.link="item:"..id;out[#out+1]=line
    end
    out[#out+1]=row("1  •  Check the market","Compare similar lots per unit. A listed price does not prove a completed sale.","Auction","Research")
    out[#out+1]=row("2  •  Price your time","Compare expected proceeds after fees and lost deposits with the instant vendor payout.","Costs","Compare")
    out[#out+1]=row("3  •  Test demand","Post one modest lot first. Hold extra stock if the first listing expires.","Sell","Recheck")
    out[#out+1]=row("4  •  Compare trials","Collect unrelated mail outside the trial. Keep unsold materials out of wallet earnings.","Farm log","Rankings",go(43,4))
    return out,"Vendor quotes use cached game data. Check current listings and final prices at the auction house."
end

local function formatTrial(t)
    return date("%d %b %H:%M",t.start).."  •  "..J.duration(t.elapsed).."  •  "..J.money(t.net).." wallet"
end
local function inspect(c,t)
    return function() view[c]=t;ns.Navigate(43,2) end
end
local function session(c)
    local t=live(c)
    local out={}
    if t then
        out[1]=row("Stop and save trial",index[t.key].title,"Elapsed",J.duration(t.elapsed),function()
            if running[c] and running[c].at==t.start then stop(c,false) end
        end)
        out[2]=row("Wallet change","Includes expenses, sales, mail and any other wallet movement.","Net",J.money(t.net))
        out[3]=row("Current pace","Based on elapsed time. Includes downtime and travel.","Net per hour",hourly(t.rate))
        out[4]=row("Bag changes","Review item increases and decreases since the start.","Loot","Inspect",inspect(c,nil))
        out[5]=row("Active route",t.zone or "Unknown starting zone","Started",date("%H:%M",t.start),open(c,index[t.key]))
        if index[t.key].gather then
            local run=running[c]
            out[#out+1]=row("Timing  •  "..t.phase,"Click to cycle Gather, Travel and Idle. Right-click to resume gathering.",
                "Travel / Idle",J.duration(t.travel).." / "..J.duration(t.idle),function(mouse)
                    if running[c]~=run or not current(c) then return end
                    local now=J.clock()
                    if now<(run.phaseAt or run.at) then return end
                    run.travel,run.idle=split(run,now);run.phaseAt=now
                    run.phase=mouse=="RightButton" and "Gather" or t.phase=="Gather" and "Travel" or t.phase=="Travel" and "Idle" or "Gather"
                end,"Manual time split. Rates always include all elapsed time.")
        end
    else
        local r=selected(c)
        out[1]=trialRow(c,r)
        out[2]=row("Change route",label(r),"Gold farms","Browse",go(42,1))
        out[3]=row("Recent trials","Inspect individual wallet and bag results.","History",#(c.farmLog or {}),go(43,3))
    end
    out[#out+1]=row("Keep the sample clean","Avoid unrelated trades or mail. Use the same vendor stop and travel rules for each run.","Timing","15–30 min")
    out[#out+1]=row("Compare your routes","A trial needs five minutes to rank. Exclude a distorted run with a right-click in History.","Personal","Rankings",go(43,4))
    return out,"Wallet change includes every transaction. Finish outside combat before logging out."
end
local function loot(c)
    local t=view[c] or live(c) or (c.farmLog and c.farmLog[1])
    if not t then return {},"Inspect changes between the starting and ending bag scans.","No trial yet. Start one in Session." end
    local r=index[t.key]
    local out={row(r and r.title or "Saved route",formatTrial(t),"Wallet",hourly(t.rate),r and open(c,r))}
    if running[c] and view[c] then out[#out+1]=row("Return to active trial","Show current bag differences.","Session","Live",inspect(c,nil)) end
    local ids={}
    for id in pairs(t.delta) do ids[#ids+1]=id end
    table.sort(ids,function(a,b)
        if t.delta[a]~=t.delta[b] then return t.delta[a]>t.delta[b] end
        return a<b
    end)
    if #ids==0 then out[#out+1]=row("No net bag changes","Items sold or consumed before the scan can cancel out.","Bags","Unchanged") end
    for _,id in ipairs(ids) do
        local n=t.delta[id]
        local v=row(items[id] or G.title({id=id}),n>0 and "Net increase in bags" or "Sold, moved, equipped or consumed",
            n>0 and "Added" or "Removed",string.format("%+d",n))
        v.id=id;v.link="item:"..id;out[#out+1]=v
    end
    return out,"Net stack count by item ID. Transfers and purchases count too. Unsold loot has no wallet value."
end
local function history(c)
    local out={}
    for _,t in ipairs(c.farmLog or {}) do
        local r=index[t.key]
        local more="Started in "..(t.zone or "unknown zone").." at level "..(t.level or "?").."."
        if t.closed then more=more.." Closed at logout." end
        local function choose(mouse)
            if mouse=="RightButton" then
                if current(c) and t.elapsed>=300 then t.excluded=not t.excluded end
            else inspect(c,t)() end
        end
        out[#out+1]=row(r and r.title or "Saved route",formatTrial(t),
            t.elapsed<300 and "Short" or t.excluded and "Excluded" or "Counted",hourly(t.rate),choose,more)
    end
    return out,"Last 40 per character. Click to inspect loot. Right-click to exclude or restore a ranked trial.",
        "No saved trials. Choose a route and start the timer."
end
local function rankings(c)
    local out={}
    for _,x in ipairs(rankHistory(c)) do
        local note=x.n.." trials  •  "..J.duration(x.elapsed).."  •  "..J.money(x.net).." net"
        out[#out+1]=row(x.place.."  •  "..x.route.title,note,
            (x.n<2 or x.elapsed<1200) and "Early" or "Repeated",hourly(x.rate),open(c,x.route),
            "Total wallet change divided by total hours. Includes costs and any unrelated payments.")
    end
    return out,"Personal wallet per hour. Longer runs count proportionally. Click a route to try it again.",
        "Finish a trial lasting at least five minutes to record your first rate."
end
-- A gathering circuit uses the same timed wallet, bag and XP endpoints.
function F.registerGather(r,names)
    assert(not index[r.key] and r.skill and r.map and r.points[1])
    for _,id in ipairs(r.targets) do items[id]=items[id] or assert(names[id]) end
    index[r.key]=r
    F.routes[#F.routes+1]=r
end
function F.gatherTrial(c,key)
    local r=index[key]
    if r and r.gather then return trialRow(c,r) end
end
-- Share the same level, skill, faction, exclusion and freshness rules with Focus.
function F.recommend(c) return recommendations(c,false)[1] end
function F.review(c,key,mode)
    if index[key] then selection[c]=key;ns.Navigate(42,mode==4 and 4 or 3) end
end
function F.trial(c,t) inspect(c,t)() end
function F.rates(c) return rankHistory(c) end
function F.route(key) return index[key] end
function F.vendor(id) return vendor(id) end
function F.hour(net,seconds) return totalRate(net,seconds) end
function ns.FarmRows(c,tab,mode)
    if tab==42 then
        if mode==3 then return routeView(c,selected(c)) end
        if mode==4 then return market(c,selected(c)) end
        return listRoutes(c,mode==2)
    end
    if mode==2 then return loot(c) end
    if mode==3 then return history(c) end
    if mode==4 then return rankings(c) end
    return session(c)
end
