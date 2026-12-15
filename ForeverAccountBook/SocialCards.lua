-- One ordered stream of player choices drives all cards. Never seed Lua's global RNG.
local _,ns=...
local C={}
ns.SocialCards=C

-- Each festival contributes two signature objectives, a crest and an award title.
C.themes={
    {name="Tavern Night",r=1,g=.74,b=.39,icon=135805,title="Innkeeper",hint="Share a story over supper.", "Sit by a fire","Tell a tall tale"},
    {name="Goblin Games",r=.56,g=.95,b=.56,icon=133785,title="Deal Maker",hint="Bring your best bargain.", "Spot a gadget","Share a bargain"},
    {name="Pirate Night",r=1,g=.65,b=.50,icon=134269,title="Quartermaster",hint="Hunt for a hidden trove.", "Find a chest","Name your ship"},
    {name="Darkmoon Carnival",r=.89,g=.65,b=1,icon=134939,title="Ringmaster",hint="Show a festival trick.", "Cheer a trick","Find a costume"},
    {name="Dragon Slayer",r=1,g=.53,b=.38,icon=132272,title="Scale Keeper",hint="Trade tales of dragons.", "Name a dragon","Spot a scale"},
    {name="Frostbound",r=.61,g=.87,b=1,icon=135846,title="Frost Walker",hint="Explore the frozen north.", "See a frost spell","Find a blue gem"},
    {name="Shadow Council",r=.74,g=.63,b=1,icon=136096,title="Secret Keeper",hint="Give your group a code name.", "Spot a shadow","Solve a riddle"},
    {name="Royal Tournament",r=1,g=.83,b=.43,icon=132485,title="Crown Bearer",hint="Salute a worthy rival.", "Bow to a rival","Choose a motto"},
    {name="Guild Anniversary",r=.47,g=.94,b=.81,icon=133741,title="Guild Laureate",hint="Remember a guild first.", "Spot a tabard","Recall a first"},
    {name="Hardcore Night",r=1,g=.59,b=.61,icon=134344,title="The Unshaken",hint="Celebrate a narrow escape.", "Bring a potion","Share a close call"},
    {name="Seasonal Holidays",r=.65,g=.93,b=.61,icon=134376,title="Gift Bearer",hint="Dress for the occasion.", "Find a present","Pick a festive song"},
    {name="Random Chaos",r=1,g=.63,b=.84,icon=134400,title="Wildcard",hint="Invent your own ritual.", "Invent a dance","Name a mascot"}
}
C.modes={"Classic","Blackout","Four Corners","Cross","Cooperative","Group","Individual","Speed","Mystery","Boss"}
C.quizModes={"Mixed","Easy","Expert"}
C.guessModes={"Icon","Dungeon","Boss","Level","Slot","Silhouette","Profession"}
C.huntModes={"Scavenger hunt"}
local rules={
    "Finish a row, column or diagonal.", "Mark every square.", "Mark the four corners.",
    "Fill the middle row and column.", "Build one line together.", "First subgroup with a line wins.",
    "Unique cards. Make a line.", "Most marks when time runs out.", "A mark reveals a clue. Make a line.",
    "Use this boss attempt to make a line."
}
local milestones={kill="Boss defeated",loot="Receive loot",quest="Finish a quest",landmark="Mark a landmark"}
local common={
    "Group photo","Help a newcomer","Share a meal","Spot a pet","Find a banner","Hear a joke",
    "Plan a return","Spot a mount","Pin a memory","See a summon","Wave at a friend","Hear a cheer",
    "See a portal","Take a break","Name a rival","Try a costume","Spot a cloak","Thank the host",
    "Tell a story","First time here","Name a drop","Spot a recipe","Meet a healer","Offer a tip",
    "Find a flower","Spot a rare item","Recall a wipe","Enter a raid","New outfit","Dance together",
    "Pack a snack","Spy a shield","Study a map","Learn a name","Hear a pun","Spot a staff"
}
local boss={
    "Spot the boss","Check your gear","Know your duty","Spot a marker","Find the exit","Share a tip",
    "Win a first pull","Name a drop","Review a pull","Check your bags","Learn a trick","See a spell",
    "See a shield","Visit the arena","Break a record","Plan a pull","Save a note","Survive the pull",
    "See an upgrade","Spot a pet","Take a photo","Find the tank","Watch a heal","Hear a call",
    "Compare attempts","Choose a goal","Thank a healer","Spot a cast","Share a story","See a banner"
}
local hunt={
    "Find a vendor","Visit an inn","Find a chest","Spot a torch","Find a bridge","See a waterfall",
    "Find a mailbox","Spot a hearth","Locate a forge","Find an anvil","See a campfire","Spot a statue",
    "Find a fountain","Spot a boat","Find a trainer","Catch a fish","Visit a bank","Reach a tower",
    "Visit a stable","Find a dock","Spot a barrel","Find a sign","Spot a guard","Cross a river",
    "Spot a rare item","Find a cave","See a portal","Visit a city","Find a well","Find a ruin"
}
local function integer(x,lo,hi)
    return type(x)=="number" and x>=lo and x<=hi and x==math.floor(x)
end
local function generator(seed)
    seed=seed%2147483646+1
    return function(limit)
        seed=seed*48271%2147483647
        return seed%limit+1
    end
end
local function shuffle(list,rand)
    for i=#list,2,-1 do
        local j=rand(i)
        list[i],list[j]=list[j],list[i]
    end
    return list
end

-- User squares are plain strings. Reject malformed or truncated UTF-8 rather than
-- letting a control byte, texture link or incomplete code point reach a font string.
function C.clean(s)
    if type(s)~="string" or #s>26 or s:find("[~|%z\1-\31\127]") then return end
    local i=1
    while i<=#s do
        local b=s:byte(i)
        local n=b<128 and 1 or b>=194 and b<=223 and 2 or b>=224 and b<=239 and 3 or b>=240 and b<=244 and 4
        if not n or i+n-1>#s then return end
        for j=i+1,i+n-1 do
            local c=s:byte(j)
            if c<128 or c>191 then return end
        end
        local c=s:byte(i+1)
        if (b==224 and c<160) or (b==237 and c>159) or (b==240 and c<144) or (b==244 and c>143) then return end
        i=i+n
    end
    s=s:gsub("^ +",""):gsub(" +$",""):gsub(" +"," ")
    if s~="" then return s end
end

local function makeBoard(t,rand,custom)
    local n=t.size
    local center=(n*n+1)/2
    local theme=C.themes[t.theme]
    local b={cells={},marks={[center]=true},count=0,hidden={},order={}}
    local selected,used={},{}
    local function add(s)
        if s and #selected<n*n-1 and not used[s] then
            used[s]=true
            selected[#selected+1]=s
        end
    end
    if type(custom)=="table" then
        for i=1,math.min(#custom,n*n-1) do add(C.clean(custom[i])) end
    end
    add(theme[1]);add(theme[2])
    local tasks=t.kind=="hunt" and hunt or t.mode==10 and boss or common
    if tasks~=hunt then add(milestones.kill);add(milestones.loot) end
    if tasks~=boss then add(milestones.landmark);add(milestones.quest) end
    local pool=shuffle({unpack(tasks)},rand)
    for _,label in ipairs(pool) do add(label) end
    shuffle(selected,rand)
    for i=1,n*n do
        if i==center then b.cells[i]="Free space"
        else
            b.cells[i]=selected[i<center and i or i-1]
            b.order[#b.order+1]=i
        end
    end
    if t.mode==9 then
        shuffle(b.order,rand)
        b.visible=n+1
        for j=b.visible+1,#b.order do b.hidden[b.order[j]]=true end
    end
    b.group={}
    return b
end
local function complete(t,b)
    local n,m=t.size,b.marks
    if t.kind=="hunt" or t.mode==2 or t.mode==8 then return b.count==n*n-1 end
    if t.mode==3 then return m[1] and m[n] and m[n*n-n+1] and m[n*n] end
    local function line(start,step)
        for k=0,n-1 do if not m[start+step*k] then return false end end
        return true
    end
    if t.mode==4 then return line(n*math.floor(n/2)+1,1) and line(math.ceil(n/2),n) end
    for k=0,n-1 do if line(k*n+1,1) or line(k+1,n) then return true end end
    return line(1,n+1) or line(n,n-1)
end

-- Hand-written questions alternate with prompts generated from the bundled
-- Forever atlas. Never depend on localized item cache hits to build a deck.
local easy={
    {"Cities","Which capital houses the Stockade?","Stormwind City","Orgrimmar","Darnassus","Ironforge"},
    {"Geography","Where would you go to enter the Deadmines?","Westfall","Tanaris","Durotar","Duskwood"},
    {"Raids","Which dragon has a lair in Dustwallow Marsh?","Onyxia","Azuregos","Ysera","Alexstrasza"},
    {"Professions","Who turns bolts of linen cloth into robes?","Tailors","Engineers","Miners","Herbalists"},
    {"Professions","Which skill gathers Peacebloom for alchemists?","Herbalism","Skinning","Fishing","Mining"},
    {"Classes","Which class can learn Power Word: Fortitude?","Priest","Rogue","Hunter","Warrior"},
    {"Classes","Which class can learn to conjure water?","Mage","Shaman","Druid","Paladin"},
    {"Classes","Who can turn into a bear with Bear Form?","Druid","Warlock","Priest","Shaman"},
    {"Classes","Which class has the skill Pick Lock?","Rogue","Priest","Hunter","Mage"},
    {"Classes","What does a warlock use to summon a party member?","Ritual of Summoning","Fade","Feign Death","Charge"},
    {"Factions","Which of these is a Horde capital?","Orgrimmar","Ironforge","Stormwind","Darnassus"},
    {"Factions","Which of these is an Alliance capital?","Ironforge","Undercity","Thunder Bluff","Orgrimmar"},
    {"Lore","Which group is associated with Edwin VanCleef?","Defias Brotherhood","Argent Dawn","Scarlet Crusade","Cenarion Circle"},
    {"Lore","What is the name of the World Tree on Mount Hyjal?","Nordrassil","Teldrassil","Andrassil","Vordrassil"},
    {"Forever","Which raid shares a zone with Barrow Deeps?","Hyjal Summit","Onyxia's Lair","Alcaz Prison","The Stockade"},
    {"Dungeons","Which dungeon is known for the Druids of the Fang?","Wailing Caverns","Gnomeregan","Uldaman","Maraudon"},
    {"Quests","Which of these quest titles names a Westfall dish?","Westfall Stew","Sweet Amber","A Fishy Peril","Gold Dust Exchange"},
    {"Currency","How much copper is one gold worth?","10,000","1,000","100","100,000"}
}
local expert={
    {"Quests","Who offers Gold Dust Exchange in Elwynn Forest?","Remy Two Times","Marshal Dughan","Guard Thomas","Verna Furlbrow"},
    {"Quests","Which item does Bounty on Murlocs require?","Torn Murloc Fin","Stringy Vulture Meat","Gold Dust","Murloc Eye"},
    {"Quests","Who sends you to turn in Report to Goldshire?","Marshal McBride","Marshal Dughan","Sven Yorgen","Guard Thomas"},
    {"Quests","Which quest begins at a half-eaten body in Elwynn?","Discover Rolf's Fate","A Fishy Peril","The Night Watch","Find the Lost Guards"},
    {"Quests","Which plant part does Grimbooze need in Sweet Amber?","A Sycamore Branch","Peacebloom","Silverleaf","Swiftthistle"},
    {"Quests","Who gives The Night Watch in Duskwood?","Commander Althea Ebonlocke","Salma Saldean","Sven Yorgen","Guard Thomas"},
    {"Reputation","Which city gains reputation from Gold Dust Exchange?","Stormwind","Ironforge","Darnassus","Undercity"},
    {"Forever","What raid size does the atlas list for Hyjal Summit?","20","10","25","40"},
    {"Forever","What raid size does the atlas list for Barrow Deeps?","10","15","20","40"},
    {"Forever","Where does the atlas place Shaper's Terrace?","Un'Goro Crater","Searing Gorge","Azshara","Badlands"},
    {"Forever","Where does the atlas place Krol'dok Stronghold?","Riverglades","Alterac Mountains","The Barrens","Westfall"},
    {"Forever","Which instance lists Chillhowl?","Barrow Deeps","Hyjal Summit","Onyxia's Lair","Blackmaw Hold"},
    {"Forever","Who drops the Crown of the Hollow Queen in the atlas?","Chillhowl","Bandalar","Elder Tangleclaw","The Wild King"},
    {"Forever","Which Hyjal Summit encounter lists Dreampiercer?","Bandalar","Ancient of Decay","The Wild King","Council of Thorns"},
    {"Forever","Which claw appears on Bandalar's loot table?","Eskhandar's Left Claw","Eskhandar's Right Claw","Claw of the Black Drake","Claw of Celebras"},
    {"Forever","Which boss guards the Hall of Thanes?","Magmatus","Kresh","Gilnid","Bazzalan"},
    {"Dungeons","Which keep is home to Fenrus the Devourer?","Shadowfang Keep","The Stockade","Ragefire Chasm","The Hall of Thanes"},
    {"Dungeons","Where is the entrance to the Drowned City recorded?","Stranglethorn Vale","Swamp of Sorrows","Desolace","Wetlands"}
}
local trades={Alchemy=true,Blacksmithing=true,Engineering=true,Leatherworking=true,Tailoring=true,Enchanting=true,Cooking=true}
local slots={Head=true,Shoulder=true,Chest=true,Hands=true,Waist=true,Legs=true,Feet=true,Wrist=true,Neck=true,
    Finger=true,Trinket=true,Back=true,Shield=true}
local function equipSlot(s)
    for k in (s or ""):gmatch("%a+") do if slots[k] then return k end end
end
local atlas
local function sourceData()
    if atlas then return atlas end
    atlas={items={},recipes={},bosses={},slots={},zones={}}
    local names={}
    for _,d in ipairs(ns.LootData or {}) do
        atlas.zones[#atlas.zones+1]=d
        for _,boss in ipairs(d.bosses or {}) do
            if not boss.extra then atlas.bosses[#atlas.bosses+1]={boss=boss.name,place=d.name} end
            for _,item in ipairs(boss.items or {}) do
                names[item.name]=(names[item.name] or 0)+1
                if trades[item.slot] and names[item.name]==1 and item.name:find(": ") then
                    atlas.recipes[#atlas.recipes+1]={name=item.name,trade=item.slot,id=item.id}
                end
            end
        end
    end
    for _,d in ipairs(ns.LootData or {}) do
        for _,boss in ipairs(d.bosses or {}) do
            for _,item in ipairs(boss.items or {}) do
                if not boss.extra and names[item.name]==1 and item.level and item.slot and #item.name<=38 then
                    local entry={boss=boss.name,place=d.name,name=item.name,id=item.id,level=tostring(item.level),slot=equipSlot(item.slot)}
                    atlas.items[#atlas.items+1]=entry
                    if entry.slot then atlas.slots[#atlas.slots+1]=entry end
                end
            end
        end
    end
    return atlas
end
local function pack(rand,category,prompt,answers,explain,id)
    local answer=answers[1]
    local q={category=category,prompt=prompt,choices=shuffle(answers,rand),explain=explain or "",iconId=id}
    for i,s in ipairs(q.choices) do if s==answer then q.correct=i end end
    return q
end
local function quiz(mode,rand)
    local hard=mode==3 or (mode==1 and rand(2)==1)
    local list=hard and expert or easy
    local row=list[rand(#list)]
    return pack(rand,row[1].."   /   "..(hard and "Expert" or "Easy"),row[2],{row[3],row[4],row[5],row[6]})
end
local function alternatives(pool,target,field,rand,silhouette)
    local v=target[field]
    local choices={v}
    local seen={[v]=true}
    local slotsUsed=silhouette and {[target.slot]=true}
    local first=rand(#pool)
    -- Mix unrelated sources, then fall back to an ordered scan for sparse categories.
    for k=0,#pool+10 do
        local item=pool[k<10 and rand(#pool) or (first+k-11)%#pool+1]
        local s=item[field]
        if s and not seen[s] and (not slotsUsed or not slotsUsed[item.slot])
                and (field~="name" or s:sub(1,1)~=v:sub(1,1)) then
            choices[#choices+1]=s
            seen[s]=true
            if slotsUsed then slotsUsed[item.slot]=true end
            if #choices==4 then return choices end
        end
    end
end
local function question(kind,mode,rand)
    local a=sourceData()
    if kind=="trivia" then
        local choice=rand(4)
        if choice==1 and mode~=2 and #a.bosses>3 then
            local v=a.bosses[rand(#a.bosses)]
            local choices=alternatives(a.bosses,v,"place",rand)
            if choices then return pack(rand,"Encounters   /   Expert","Which instance lists "..v.boss.." in the atlas?",choices) end
        elseif choice==2 and mode~=3 and #a.zones>3 then
            local v=a.zones[rand(#a.zones)]
            local choices=alternatives(a.zones,v,"zone",rand)
            if choices then return pack(rand,"Travel   /   Easy","Which zone contains "..v.name.."?",choices) end
        end
        return quiz(mode,rand)
    end
    local pool=mode==7 and a.recipes or (mode==5 or mode==6) and a.slots or a.items
    if #pool<4 then return quiz(1,rand) end
    local v=pool[rand(#pool)]
    local field=({"name","place","boss","level","slot","name","trade"})[mode]
    local choices=alternatives(pool,v,field,rand,mode==6)
    if not choices then return quiz(1,rand) end
    local clue=({
        "Name this item from "..(v.place or "the atlas")..".",
        "Which instance lists "..v.name.."?",
        "Which boss drops "..v.name.."?",
        "What level does the atlas list for "..v.name.."?",
        "Which gear slot fits "..v.name.."?",
        "Match the outline and the missing letters.",
        "Which profession uses "..v.name.."?"
    })[mode]
    local answer=v.trade or (v.boss.."   /   "..v.place)
    local q=pack(rand,C.guessModes[mode].."   /   Loot atlas",clue,choices,answer,v.id)
    if mode==1 then q.hint="First letter   "..v.name:sub(1,1)
    elseif mode==6 then
        q.hint=v.name:sub(1,1)..v.name:sub(2):gsub("[a-zA-Z]","_")
        q.silhouette=v.slot
    end
    return q
end

function C.new(kind,mode,size,seed,players,theme,custom,metadata)
    local modes=kind=="bingo" and C.modes or kind=="hunt" and C.huntModes or
        kind=="trivia" and C.quizModes or kind=="guess" and C.guessModes
    if not modes or type(players)~="table" or #players<1 or #players>40 then return nil,"Check players or game." end
    if not integer(mode,1,#modes) then return nil,"Unknown game mode." end
    if not integer(seed,0,4294967295) then return nil,"Check the game seed." end
    local t={players={},members={},kind=kind,mode=mode,size=size==5 and 5 or 3,theme=integer(theme,1,#C.themes) and theme or 1,
        cards={},answers={},answered=0,done=false,winners={},seed=seed}
    for i,name in ipairs(players) do
        if type(name)~="string" or name=="" or t.members[name] then return nil,"Check the player list." end
        t.players[i]=name
        t.members[name]=true
    end
    if kind=="trivia" or kind=="guess" then
        t.question=question(kind,mode,generator(seed))
    else
        local teams={}
        for i,name in ipairs(t.players) do
            local group=metadata and metadata[name] and metadata[name].group
            local key=mode==5 and 0 or (mode==6 and integer(group,1,8) and group or name)
            if not teams[key] then
                -- Salt individual and subgroup cards with a stable position, never a locale-specific name hash.
                local salt=mode==7 and i or mode==6 and (type(key)=="number" and key or 8+i) or 0
                teams[key]=makeBoard(t,generator(seed+salt*8191),custom)
            end
            local b=teams[key]
            t.cards[name]=b
            b.group[#b.group+1]=name
        end
        t.preview=t.cards[t.players[1]]
    end
    return t
end

function C.auto(t,name,event)
    local b=t and not t.done and t.cards[name]
    if b and milestones[event] then
        for i,label in ipairs(b.cells) do
            if label==milestones[event] and not b.marks[i] and not b.hidden[i] then return i end
        end
    end
end

function C.finish(t)
    if not t or t.done then return false,"Already finished." end
    local best=0
    for _,name in ipairs(t.players) do
        local score=0
        if t.question then
            if t.answers[name]==t.question.correct then score=1 end
        elseif t.mode==8 or t.kind=="hunt" then
            score=t.cards[name].count
        elseif complete(t,t.cards[name]) then score=1 end
        if score>best then t.winners={};best=score end
        if score>0 and score==best then t.winners[#t.winners+1]=name end
    end
    t.done=true
    return true
end
function C.play(t,name,value)
    if not t or t.done then return false,"This game has ended." end
    if not t.members[name] then return false,"Spectators cannot play." end
    if t.question then
        if not integer(value,1,4) then return false,"Choose A, B, C or D." end
        if t.answers[name] then return false,"Your answer is locked." end
        t.answers[name]=value;t.answered=t.answered+1
        if t.answered==#t.players then C.finish(t) end
    else
        local b=t.cards[name]
        if not integer(value,1,#b.cells) then return false,"Choose a square." end
        if b.marks[value] then return false,"Already marked." end
        if b.hidden[value] then return false,"Mark an open square to reveal a clue." end
        b.marks[value]=true;b.count=b.count+1
        if b.visible and b.visible<#b.order then
            b.visible=b.visible+1
            b.hidden[b.order[b.visible]]=nil
        end
        if complete(t,b) then C.finish(t) end
    end
    return true
end
function C.status(t,name)
    if not t.members[name] then return "Watching" end
    if t.question then
        local choice=t.answers[name]
        if t.done then return not choice and "No answer" or choice==t.question.correct and "Correct" or "Missed" end
        return choice and "Locked in" or "Thinking"
    end
    local b=t.cards[name]
    return b.count.." / "..(#b.cells-1).." marked"
end
function C.prompt(t)
    if t.question then
        if t.done then return "Answer  "..string.char(64+t.question.correct).."   •   "..t.question.choices[t.question.correct] end
        return t.answered.." of "..#t.players.." answered. Choose once."
    end
    if t.done then return #t.winners==0 and "Round closed." or (#t.winners==1 and "One winner" or #t.winners.." winners") end
    if t.kind=="hunt" then return "Find all clues or lead when the host closes." end
    return rules[t.mode]
end
