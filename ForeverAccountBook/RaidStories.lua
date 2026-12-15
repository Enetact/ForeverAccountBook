-- Player-authored memories and personal receipts. No roster is copied into the journal.
local _,ns=...
local R,G=ns.RaidNight,ns.Gear
local mint,gold,violet,blue="6ee0c6","f0c989","d8b2ff","91cafe"
local function add(rows,name,note,kind,value,action,icon,color)
    local r=R.row(name,note,kind,value,action,icon)
    r.accent=color or blue
    rows[#rows+1]=r
    return r
end
local function stamp(at)
    return at and date("%d %b %H:%M",at) or "Time unknown"
end
local function gotoPage(c,mode) return function() R.go(c,mode) end end
local function tell(s)
    R.message=s
    if ns.Planner then ns.Planner.message=s end
    R.changed()
end
local function count(t)
    local k=0
    for _ in pairs(t or {}) do k=k+1 end
    return k
end
local function quantity(n,word)
    return n.." "..word..(n==1 and "" or "s")
end
local function index(t,v)
    for i,x in ipairs(t or {}) do if x==v then return i end end
end
local function area(n) return n.zone or "Raid" end
local function nights(book)
    local a={}
    if book then
        if book.active then a[1]=book.active end
        for _,v in ipairs(book.history or {}) do
            if v~=book.active then a[#a+1]=v end
        end
    end
    return a
end
-- Browsing history never switches the real active night. The view expires on reload.
local state=setmetatable({},{__mode="k"})
local function view(c)
    state[c]=state[c] or {}
    return state[c]
end
local function pins(book) return book.pins or {} end
local function selected(c,book)
    local v=view(c)
    if v.pin and not index(book.pins,v.pin) then v.pin=nil end
    return v.pin
end

-- Same short code on two clients gives the same card. No global random state or messages.
local themes={
    {"RAID","Raid night","Take a group photo","Welcome a newcomer"},
    {"GUILD","Anniversary","Recall a guild first","Wear a guild tabard"},
    {"FEST","Holiday","Wear a festive outfit","Pick a holiday song"},
    {"FIRST","First timers","Introduce yourself","Share a travel tip"},
    {"ALT","Alt night","Share an alt story","Show a second outfit"},
    {"CRAFT","Professions","Compare recipes","Offer a spare craft"},
    {"DRY","No loot","Name a tiny victory","Plan a return visit"}
}
local squares={"Remember a quote","Help with a quest","Share a consumable","Thank the organizer",
    "Try a funny costume","Find a photo spot","Wave to a friend","Pin a memory","Meet a new player",
    "Tell a raid story","Cheer a first visit","Plan the next outing"}
local lines={{1,2,3},{4,5,6},{7,8,9},{1,4,7},{2,5,8},{3,6,9},{1,5,9},{3,5,7}}
local function theme(code)
    local prefix=code:match("^([A-Z]+)")
    for i,v in ipairs(themes) do if prefix==v[1] then return i,v end end
    return 1,themes[1]
end
function R.bingo(n)
    local code=n and n.cardCode or "RAID"
    local checked=n and n.cardChecks or {}
    local i,t=theme(code)
    local a={code=code,theme=t[2],themeIndex=i,marked=0,lines=0,squares={}}
    local seed=1
    for k=1,#code do seed=(seed*131+code:byte(k))%2147483647 end
    local function shuffle(b)
        for j=#b,2,-1 do
            seed=(seed*48271)%2147483647
            local p=seed%j+1
            b[j],b[p]=b[p],b[j]
        end
    end
    local pool={unpack(squares)}
    shuffle(pool)
    local list={t[3],t[4],unpack(pool,1,6)}
    shuffle(list)
    for j=1,9 do
        local free=j==5
        a.squares[j]={label=free and "Free space" or list[j<5 and j or j-1],
            checked=free or checked[j]==true,free=free}
        if not free and checked[j] then a.marked=a.marked+1 end
    end
    for _,l in ipairs(lines) do
        if a.squares[l[1]].checked and a.squares[l[2]].checked and a.squares[l[3]].checked then
            a.lines=a.lines+1
        end
    end
    return a
end
local function setCard(n,code)
    if code~=(n.cardCode or "RAID") then
        n.cardCode=code;n.cardChecks=nil
    end
end
local function bingoRows(c,n,rows)
    local a=R.bingo(n)
    local v=view(c)
    local pending=v.cardNight==n and v.code
    local nextCode=pending or themes[a.themeIndex%#themes+1][1]
    local banner=add(rows,pending and ("Switch to "..pending.." and clear marks?") or (a.theme.."  •  "..a.code),
        pending and ("Switch to "..pending.." and clear marks?") or
        "Cycle theme or type /fabook raid bingo CODE",
        a.lines>0 and ("Bingo!  "..quantity(a.lines,"line")) or (a.marked.." / 8 marked"),
        pending and "Confirm" or "Change",function()
            if pending or a.marked==0 then
                setCard(n,nextCode);v.code=nil;v.cardNight=nil
            else v.cardNight=n;v.code=nextCode end
            R.changed()
        end,134939,gold)
    banner.progress=a.marked/8
    if pending then
        add(rows,"Keep my current card","All marks stay private.","Card","Cancel",function()
            v.code=nil;v.cardNight=nil;R.changed()
        end)
    end
    for j,b in ipairs(a.squares) do
        local position=string.char(65+math.floor((j-1)/3))..((j-1)%3+1)
        local act
        if not b.free then
            act=function()
                if (n.cardCode or "RAID")~=a.code then return end
                v.code=nil;v.cardNight=nil
                n.cardChecks=n.cardChecks or {}
                n.cardChecks[j]=not n.cardChecks[j] or nil
                R.changed()
            end
        end
        local r=add(rows,b.label,b.free and "Center square" or "Optional activity during a break",
            position,b.free and "Free" or b.checked and "Marked" or "Mark",act,b.checked and 134344 or 133739,
            b.free and gold or b.checked and mint or blue)
        r.square=j
    end
    return "Match codes with friends. Each player marks their own card."
end

local stamps={
    {"Campfire",135805},{"First visit",134269},{"Guild night",132485},{"Favorite",134344},
    {"New outfit",132637},{"Farewell",134376},{"Big catch",133639}
}
local milestones={"Choose","First clear","First raid upgrade","Set complete","First in this role",
    "First with friends","Guild milestone","Personal best"}
local itemNames={}
for _,d in ipairs(ns.LootData or {}) do
    if d.raid then
        for _,boss in ipairs(d.bosses or {}) do
            for _,item in ipairs(boss.items or {}) do itemNames[item.id]=item.name end
        end
    end
end
local function itemName(id) return itemNames[id] or G.title({id=id}) end
local function itemRow(rows,id,note,kind,value,act)
    local r=add(rows,itemName(id),note,kind,value,act,G.icon(id),violet)
    r.id=id;r.keywords=tostring(id)
    return r
end

-- A pin owns a snapshot, never a reference to an expiring night or a character table.
local function capture(n,receipt,slot)
    local b=R.bingo(n)
    local p={zone=area(n),started=n.started,night=n.id,group=n.group,quote=n.quote,
        partial=n.partial,seal=n.seal or 1,milestone=n.milestone,observed=count(n.kills),drops=#(n.receipts or {}),
        wins=R.winCount(n),lines=b.lines,events={},objectives={}}
    for i,q in ipairs(n.objectives or {}) do
        p.objectives[i]={name=q.name,state=q.state}
    end
    local order={}
    for boss,at in pairs(n.kills or {}) do
        order[#order+1]={name=boss,at=at}
    end
    table.sort(order,function(x,y)
        if x.at==y.at then return x.name<y.name end
        return x.at<y.at
    end)
    for i=1,math.min(3,#order) do p.events[i]=order[i] end
    if receipt then
        p.id=receipt.id;p.at=receipt.at;p.boss=receipt.boss;p.qty=receipt.qty;p.slot=slot
    end
    return p
end
local function findPin(book,n,receipt,slot)
    for _,p in ipairs(pins(book)) do
        if p.night==n.id and p.started==n.started and p.zone==area(n) and
            ((not p.id and not receipt) or (receipt and p.id==receipt.id and
            p.at==receipt.at and p.slot==slot)) then return p end
    end
end
local function showPin(c,p)
    local v=view(c)
    v.pin=p;v.remove=nil;v.whenOpened=R.active(c)
    R.go(c,11)
end
local function pin(c,book,n,receipt,slot)
    local p=findPin(book,n,receipt,slot)
    if not p then
        if #pins(book)>=50 then return tell("50 pins saved. Remove a memory before saving another.") end
        p=capture(n,receipt,slot)
        book.pins=book.pins or {}
        table.insert(book.pins,1,p)
    end
    showPin(c,p)
end
local function summary(p)
    return p.observed.." seen  •  "..quantity(p.drops,"receipt").."  •  "..quantity(p.wins,"win").." marked"
end
local function showPost(c,book,n)
    local v=view(c)
    v.deleteArchive=nil
    v.archive=n~=book.active and n or nil
    v.returnNight=book.active
    R.go(c,10)
end
function R.archiveView(c) return view(c).archive end
local function postcard(c,book,n,rows)
    local v=view(c)
    if v.archive and (v.returnNight~=book.active or not index(book.history,v.archive)) then v.archive=nil end
    if v.archive then
        n=v.archive
        add(rows,"Viewing an archived night",stamp(n.started).."  •  Saved at departure",
            "Archive","Back",function()
                v.archive=nil;v.deleteArchive=nil
                if book.active then R.changed() else R.go(c,13) end
            end,134376)
    end
    if not n then
        add(rows,"Archived nights","Choose a previous postcard from Recap.","Archive","Recap",gotoPage(c,13),134376)
        add(rows,"My raid museum","Read pinned stories or add a note.","Private","Museum",gotoPage(c,11),133739)
        return "Open Recap for history or start a raid night."
    end
    local p=capture(n)
    local s=stamps[p.seal] or stamps[1]
    local saved=findPin(book,n)
    add(rows,p.zone.."  •  "..stamp(p.started),summary(p),n.partial and "Partial" or "Postcard",
        saved and "Open pin" or "Pin memory",function() pin(c,book,n) end,s[2],gold)
    add(rows,s[1],n.quote or (v.archive and "Saved stamp" or "Save a moment with /fabook raid quote TEXT"),"Stamp","Cycle",function()
        n.seal=p.seal%#stamps+1;R.changed()
    end,s[2],violet)
    add(rows,"Personal milestone","Click to cycle your own labels. Pin a copy to keep it.","Manual",
        milestones[n.milestone or 1],function()
            local nextChoice=(n.milestone or 1)%#milestones+1
            n.milestone=nextChoice>1 and nextChoice or nil
            R.changed()
        end,134344,gold)
    if not v.archive then
        add(rows,"Moment of the night","Your quote stays on this character. New pins copy it.",
            "Private",n.quote and "Edit" or "Add quote",function() R.edit("quote") end,133739)
    end
    if n.quote then
        add(rows,"Remove quote","Pinned copies stay unchanged.","Private","Clear",function()
            n.quote=nil;R.changed()
        end,133739)
    end
    local previous,seen=0,{}
    for _,old in ipairs(book.history or {}) do
        if area(old)==p.zone and old~=n and (old.started or 0)<(n.started or 0) then
            previous=previous+1
            for boss in pairs(old.kills or {}) do seen[boss]=true end
        end
    end
    add(rows,previous==0 and "Earliest saved night here" or "Night "..(previous+1).." in saved history",
        (n.group and ("Group "..n.group.."  •  ") or "")..quantity(p.lines,"bingo line"),
        "Archive","Recap",gotoPage(c,13),134939,mint)
    for _,e in ipairs(p.events) do
        add(rows,e.name,stamp(e.at),seen[e.name] and "Observed" or "First in history","Seen",nil,133741,mint)
    end
    if p.drops==0 then
        add(rows,"The story is yours","No personal receipts recorded. A quote can be enough.","Private","Museum",
            gotoPage(c,11),133739)
    else
        for j,x in ipairs(n.receipts) do
            local savedItem=findPin(book,n,x,j)
            itemRow(rows,x.id,(x.boss or "Boss unknown").."  •  "..stamp(x.at),
                "#"..j.."  •  "..(x.qty and ("×"..x.qty) or "Qty ?"),savedItem and "Open pin" or "Pin item",
                function() pin(c,book,n,x,j) end)
        end
    end
    for _,q in ipairs(p.objectives) do
        add(rows,q.name,"Quest snapshot when archived","Objective",q.state or "Unknown",nil,134344)
    end
    if v.archive then
        local ready=v.deleteArchive==n
        add(rows,ready and "Confirm removing this night?" or "Remove archived night",
            "Removes its notes and errands. Museum pins and original visits stay intact.","Archive",
            ready and "Confirm" or "Review",function()
                local i=index(book.history,n)
                if ready and v.deleteArchive==n and i then
                    table.remove(book.history,i)
                    v.archive=nil;v.deleteArchive=nil;R.go(c,13)
                else v.deleteArchive=n;R.changed() end
            end,133739)
        if ready then
            add(rows,"Keep this night","Return to this postcard.","Archive","Cancel",function() v.deleteArchive=nil;R.changed() end)
        end
    end
    return "Local notes. Firsts use retained Raid Night records for this location."
end

function R.itemStory(c,n,id)
    if not c or not id then return end
    local v=view(c)
    v.item=id;v.pin=nil;v.remove=nil
    R.go(c,11)
end
local function pinDetail(c,book,p,rows)
    local v=view(c)
    local s=stamps[p.seal] or stamps[1]
    add(rows,"All memories",p.zone.."  •  "..stamp(p.started),"Snapshot","Back",
        function() v.pin=nil;v.remove=nil;R.changed() end,s[2],gold)
    if p.id then
        itemRow(rows,p.id,(p.boss or "Boss unknown").."  •  "..stamp(p.at),
            p.qty and ("×"..p.qty) or "Qty ?","Item history",function() ns.Encounters.item(c,p.id) end)
    end
    add(rows,s[1],summary(p),p.partial and "Partial" or "Recorded",p.group and ("Group "..p.group) or "Raid",nil,s[2])
    if p.milestone then
        add(rows,"Personal milestone","Marked by you when saving this memory.","Manual",
            milestones[p.milestone],nil,134344,gold)
    end
    if p.quote then add(rows,"Moment of the night",p.quote,"Snapshot","Quote",nil,133739,violet) end
    add(rows,"Story behind this memory",p.story or "Type /fabook raid story TEXT while viewing a pin.",
        "Private",p.story and "Edit" or "Add text",function() R.edit("story") end,133739)
    if p.story then
        add(rows,"Clear story","Remove the written note on this pin only.","Private","Clear",function()
            p.story=nil;R.changed()
        end,133739)
    end
    for _,e in ipairs(p.events) do add(rows,e.name,stamp(e.at),"Observed","Seen",nil,133741,mint) end
    for _,q in ipairs(p.objectives or {}) do
        add(rows,q.name,"Quest snapshot when archived","Objective",q.state or "Unknown",nil,134344)
    end
    for _,n in ipairs(nights(book)) do
        if n.id==p.night and n.started==p.started and area(n)==p.zone then
            add(rows,"Original raid night","Review the current unpinned record.","Journal","Open",
                function() showPost(c,book,n) end,134376)
            break
        end
    end
    local ready=v.remove==p
    add(rows,ready and "Delete this snapshot?" or "Remove this memory","Leaves your original raid and loot history intact.",
        "This pin",ready and "Confirm" or "Remove",function()
            local i=index(book.pins,p)
            if ready and v.remove==p and i then
                table.remove(book.pins,i);v.pin=nil;v.remove=nil
            else v.remove=p end
            R.changed()
        end,133739)
    if ready then
        add(rows,"Keep this memory","Cancel deletion.","This pin","Cancel",function() v.remove=nil;R.changed() end)
    end
    return "Snapshot of a night. A matching item ID does not prove the same copy."
end
local function collection(c,book,rows)
    local v=view(c)
    local observed={}
    for _,n in ipairs(nights(book)) do
        for _,x in ipairs(n.receipts or {}) do observed[x.id]=true end
    end
    for _,p in ipairs(pins(book)) do if p.id then observed[p.id]=true end end
    for _,d in ipairs(ns.LootData or {}) do
        if d.raid then
            local total,have,ids=0,0,{}
            for _,boss in ipairs(d.bosses or {}) do
                for _,item in ipairs(boss.items or {}) do
                    if not ids[item.id] then
                        ids[item.id]=true;total=total+1
                        if observed[item.id] then have=have+1 end
                    end
                end
            end
            local row=add(rows,d.name,"Atlas item types with a saved raid receipt or pin",
                have.." / "..total,v.shelf==d.name and "Collapse" or "Collect",function()
                    v.shelf=v.shelf~=d.name and d.name or nil
                    R.changed()
                end,133639,mint)
            if total>0 then row.progress=have/total end
            if v.shelf==d.name then
                for _,boss in ipairs(d.bosses or {}) do
                    for _,item in ipairs(boss.items or {}) do
                        local id=item.id
                        itemRow(rows,id,boss.name.."  •  Possible source",
                            observed[id] and "Receipt" or "No record",observed[id] and "Receipts" or "Sources",
                            function()
                                if observed[id] then R.itemStory(c,book.active,id)
                                else ns.Encounters.item(c,id) end
                            end)
                    end
                end
            end
        end
    end
end
local function museum(c,book,rows)
    local v=view(c)
    local p=selected(c,book)
    if p and v.whenOpened==book.active then return pinDetail(c,book,p,rows) end
    v.pin=nil
    local unique={}
    for _,x in ipairs(pins(book)) do if x.id then unique[x.id]=true end end
    local id=v.item
    if id then
        itemRow(rows,id,"Filtering by item type across retained raids","Museum","Clear filter",function()
            v.item=nil;R.changed()
        end)
    else
        add(rows,"My raid museum",count(unique).." item types pinned  •  Save memories in Postcard",
            #pins(book).." / 50","Journal",gotoPage(c,10),133739,gold)
    end
    local list={}
    for _,x in ipairs(pins(book)) do
        if not id or x.id==id then list[#list+1]=x end
    end
    table.sort(list,function(a,b)
        if a.zone~=b.zone then return a.zone<b.zone end
        return (a.started or 0)>(b.started or 0)
    end)
    for _,x in ipairs(list) do
        local callback=function() showPin(c,x) end
        if x.id then
            itemRow(rows,x.id,x.zone.."  •  "..stamp(x.at),"Pinned","Story",callback)
        else
            add(rows,x.zone.."  •  "..stamp(x.started),x.story or x.quote or summary(x),
                "Pinned","Postcard",callback,(stamps[x.seal] or stamps[1])[2],gold)
        end
    end
    if id then
        for _,n in ipairs(nights(book)) do
            for j,x in ipairs(n.receipts or {}) do
                if x.id==id and not findPin(book,n,x,j) then
                    itemRow(rows,id,area(n).."  •  "..(x.boss or "Boss unknown").."  •  "..stamp(x.at),
                        "Receipt "..j,"Pin item",function() pin(c,book,n,x,j) end)
                end
            end
        end
        add(rows,"Open personal loot history","Other receipts and possible sources.","History","Open",
            function() ns.Encounters.item(c,id) end,133639)
    else collection(c,book,rows) end
    return "Only explicit pins survive archive rotation. Choose a receipt to pin."
end

local function recap(c,book,rows)
    local now=ns.Journey.clock()
    local cut=now-7*86400
    local total,wins,kills,receipts=0,0,0,0
    local people={}
    for key,who in pairs((ForeverAccountBookDB or {}).characters or {}) do
        local x={key=key,name=who.name or "Character",visits=0,kills=0,wins=0,receipts=0,net=0,known=0}
        for _,n in ipairs(nights(who.raidNight)) do
            if n.started and n.started>=cut and n.started<=now then
                x.visits=x.visits+1;x.kills=x.kills+count(n.kills)
                x.wins=x.wins+R.winCount(n);x.receipts=x.receipts+#(n.receipts or {})
                if not who.cashPaused and n.pack and n.pack.net then
                    x.net=x.net+n.pack.net;x.known=x.known+1
                end
            end
        end
        if x.visits>0 then
            total=total+x.visits;wins=wins+x.wins;kills=kills+x.kills;receipts=receipts+x.receipts
            people[#people+1]=x
        end
    end
    table.sort(people,function(a,b) return a.name<b.name end)
    add(rows,"Last 7 days  •  "..quantity(total,"night"),kills.." seen  •  "..quantity(receipts,"personal receipt"),
        quantity(#people,"character"),quantity(wins,"win"),nil,134376,gold)
    for _,x in ipairs(people) do
        local note=x.kills.." seen  •  "..quantity(x.receipts,"receipt").."  •  "..quantity(x.wins,"win")
        local net=x.known>0 and ns.Journey.money(x.net) or "Unknown"
        add(rows,x.name.."  •  "..quantity(x.visits,"night"),note,
            "Net ("..x.known.."/"..x.visits..")",net,nil,133785,mint)
    end
    for _,n in ipairs(nights(book)) do
        add(rows,area(n).."  •  "..stamp(n.started),
            count(n.kills).." seen  •  "..quantity(#(n.receipts or {}),"receipt")..(n.partial and "  •  Partial" or ""),
            n==book.active and "Active" or "Archive","Postcard",
            function() showPost(c,book,n) end,133739)
    end
    return "Saved nights by start time. Net uses known wallet changes only."
end

local function friends(c,book,n,rows)
    local enabled=c.social and c.social.remember
    local recent,favorites=0,0
    if enabled then
        -- People applies the same expiry to recent teammates. Never persist another copy.
        ns.SocialRows(c,44,3)
        local known={}
        for _,r in ipairs(c.social.favorites or {}) do known[r.name]=true end
        for _,r in ipairs(c.social.recent or {}) do
            if r.group=="Raid" then
                recent=recent+1
                if known[r.name] then favorites=favorites+1 end
            end
        end
    end
    add(rows,"Recent groups",enabled and (quantity(recent,"recent raid contact").."  •  Review or favorite") or
        "Off for this character. Review the privacy options.","Privacy",enabled and "People" or "Options",
        function() if enabled then ns.Navigate(44,3) else ns.Navigate(45,4) end end,132485)
    add(rows,"My favorites","Use the Raid tag in People to remember teammates.","Private",
        #(c.social and c.social.favorites or {}).." saved",function() ns.Navigate(44,4) end,134344)
    if enabled then
        add(rows,"Familiar faces",quantity(favorites,"favorite").." last seen in a raid within 30 days.",
            "Opt-in","Review",function() ns.Navigate(44,3) end,132485,mint)
    end
    if n then
        add(rows,"Standby handoff",n.meeting or "Agree on a meeting spot before changing groups.",
            n.group and ("Group "..n.group) or "Group ?","Catch up",gotoPage(c,2),134269,gold)
        add(rows,"Ask the lead",n.duty or "Confirm your assignment and which encounters the group has cleared.",
            "Manual","Reminder",nil,133739)
        for _,t in ipairs(n.tasks or {}) do
            if not t.done and t.phase=="Raid" then
                add(rows,t.title,t.detail or "Review before leaving.","Handoff","Review",gotoPage(c,15),133739)
            end
        end
    end
    add(rows,"Thank-you reminders","Type /fabook raid thanks TEXT. Names you type stay in local notes.",
        "Private",#(book.thanks or {}).." / 12",function() R.edit("thanks") end,133739,gold)
    for _,x in ipairs(book.thanks or {}) do
        add(rows,x.text,x.zone.."  •  "..stamp(x.at),"Manual",x.done and "Undo" or "Done",function()
            x.done=not x.done or nil;R.changed()
        end,134344,x.done and mint or blue)
        if x.done then
            add(rows,"Remove completed note",x.text,"Private","Remove",function()
                local i=index(book.thanks,x)
                if i and x.done then table.remove(book.thanks,i);R.changed() end
            end,133739)
        end
    end
    return "Private notes stay separate from People. No messages are sent."
end

function R.storyInput(c,n,cmd,text)
    local m=({quote=10,story=11,bingo=12,thanks=14})[cmd]
    if not c or not m then return false,"Choose a journal command." end
    if c~=ns.Journey.player() or n~=R.active(c) or R.paused() then
        return false,"Reopen the current character's journal outside combat."
    end
    local book=R.book(c)
    local v=view(c)
    local s=R.clean(text,120)
    if not s or s=="" then return false,"Enter text after "..cmd.."." end
    if cmd=="quote" then
        if v.archive and v.returnNight==n and index(book.history,v.archive) then
            return false,"Return from the archived postcard to add a quote to tonight."
        end
        if not n or n~=book.active then return false,"Start a raid night first." end
        v.archive=nil;n.quote=s
    elseif cmd=="story" then
        local p=selected(c,book)
        if not p or v.whenOpened~=book.active then return false,"Open a pin in Museum first." end
        p.story=s
    elseif cmd=="thanks" then
        if #(book.thanks or {})>=12 then return false,"Remove a completed thank-you first." end
        book.thanks=book.thanks or {}
        table.insert(book.thanks,1,{text=s,at=ns.Journey.clock(),zone=n and area(n) or "Personal"})
    else
        local code=s:upper()
        if not n then return false,"Start a raid night first." end
        if #code>18 or not code:match("^[A-Z0-9%-]+$") then
            return false,"Use 1 to 18 letters, digits or hyphens."
        end
        if R.bingo(n).marked>0 and (n.cardCode or "RAID")~=code then
            v.code=code;v.cardNight=n
            return true,"Confirm the card change on Bingo.",m
        end
        setCard(n,code);v.code=nil;v.cardNight=nil
    end
    return true,"Saved locally.",m
end
function R.storyRows(c,n,mode)
    local rows={}
    if not c then return rows,"Choose a character first." end
    local book=R.book(c)
    local hint
    if mode==10 then hint=postcard(c,book,n,rows)
    elseif mode==11 then hint=museum(c,book,rows)
    elseif mode==12 and n then hint=bingoRows(c,n,rows)
    elseif mode==13 then hint=recap(c,book,rows)
    elseif mode==14 then hint=friends(c,book,n,rows) end
    return rows,hint or "Start a raid night first."
end
