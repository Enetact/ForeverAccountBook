-- WoW Forever, build 1.60.1.71346. Facts and selection policy in docs/Catalog.md.
local _,ns=...
-- Effect IDs are scoped to the target. Kits use item ID with effect ID in field 9.
-- Name, effect, provider, item, player level, item level, recipe hint, spell, kit effect.
local book={
    neck={
        [856]={"Enchant Necklace - Strength","Strength +5","Enchanting 210",nil,nil,nil,"Formula #249496 / Alynsia",1249019},
        [904]={"Enchant Necklace - Agility","Agility +5","Enchanting 210",nil,nil,nil,"Formula #249504 / Alynsia",1249059},
        [925]={"Enchant Necklace - Deflection","Defense +5","Enchanting 210",nil,nil,nil,"Formula #249505 / Alynsia",1249060},
        [8218]={"Enchant Necklace - Spell Power","+6 Spell Power","Enchanting 210",nil,nil,nil,"Formula #249502 / Alynsia",1249057},
        [8219]={"Enchant Necklace - Healing Power","Healing Spells +11, Damage Spells +4","Enchanting 210",nil,nil,nil,"Formula #249503 / Alynsia",1249058},
    },
    chest={
        [41]={"Enchant Chest - Inferior Stamina","Stamina +2","Enchanting 15",nil,nil,nil,"Trainer",7420},
        [24]={"Enchant Chest - Minor Intellect","Intellect +2","Enchanting 20",nil,nil,nil,"Formula #6342 / Jessara Cordell",7443},
        [246]={"Enchant Chest - Lesser Intellect","Intellect +3","Enchanting 80",nil,nil,nil,"Formula #6346 / Kithas",7776},
        [254]={"Enchant Chest - Stamina","Stamina +4","Enchanting 120",nil,nil,nil,"Trainer",7857},
        [843]={"Enchant Chest - Intellect","Intellect +4","Enchanting 145",nil,nil,nil,"Trainer",13607},
        [847]={"Enchant Chest - Minor Stats","All Stats +1","Enchanting 150",nil,nil,nil,"Trainer",13626},
        [850]={"Enchant Chest - Greater Stamina","Stamina +6","Enchanting 160",nil,nil,nil,"Trainer",13640},
        [857]={"Enchant Chest - Greater Intellect","Intellect +6","Enchanting 185",nil,nil,nil,"Trainer",13663},
        [866]={"Enchant Chest - Lesser Stats","All Stats +2","Enchanting 200",nil,nil,nil,"Trainer",13700},
        [908]={"Enchant Chest - Superior Stamina","Stamina +8","Enchanting 220",nil,nil,nil,"Trainer",13858},
        [913]={"Enchant Chest - Superior Intellect","Intellect +8","Enchanting 230",nil,nil,nil,"Trainer",13917},
        [928]={"Enchant Chest - Stats","All Stats +3","Enchanting 245",nil,nil,nil,"Trainer",13941},
        [1892]={"Enchant Chest - Major Stamina","+10 Stamina","Enchanting 275",nil,nil,nil,"Formula #16221 / Qia",20026},
        [1893]={"Enchant Chest - Major Intellect","Intellect +10","Enchanting 290",nil,nil,nil,"Formula #16242 / Scarlet Enchanter",20028},
    },
    feet={
        [66]={"Enchant Boots - Minor Stamina","Stamina +3","Enchanting 125",nil,nil,nil,"Formula #6376",7863},
        [247]={"Enchant Boots - Minor Agility","Agility +3","Enchanting 125",nil,nil,nil,"Formula #6377 / Nata Dawnstrider",7867},
        [254]={"Enchant Boots - Lesser Stamina","Stamina +4","Enchanting 170",nil,nil,nil,"Trainer",13644},
        [852]={"Enchant Boots - Stamina","Stamina +5","Enchanting 215",nil,nil,nil,"Trainer",13836},
        [911]={"Enchant Boots - Minor Speed","+4% movement speed","Enchanting 225",nil,nil,nil,"Trainer",13890},
        [8737]={"Enchant Boots - Speed","+8% movement speed","Enchanting 280",nil,nil,nil,"Formula #289560 / Alynsia",1328948},
        [929]={"Enchant Boots - Greater Stamina","Stamina +7","Enchanting 260",nil,nil,nil,"Formula #16215 / Seasoned Irondeep Explorer",20020},
    },
    wrist={
        [41]={"Enchant Bracer - Inferior Stamina","Stamina +2","Enchanting 20",nil,nil,nil,"Trainer",7418},
        [246]={"Enchant Bracer - Minor Intellect","Intellect +3","Enchanting 70",nil,nil,nil,"Formula #249474 / Vile Fin Tidehunter",1248458},
        [247]={"Enchant Bracer - Minor Agility","Agility +3","Enchanting 80",nil,nil,nil,"Trainer",7779},
        [248]={"Enchant Bracer - Minor Strength","Strength +3","Enchanting 80",nil,nil,nil,"Formula #6347 / Wild Buck",7782},
        [8208]={"Enchant Bracer - Minor Healing Power","Healing Spells +8, Damage Spells +3","Enchanting 90",nil,nil,nil,"Formula #249475 / Dark Strand Cultist",1248459},
        [254]={"Enchant Bracer - Lesser Stamina","Stamina +4","Enchanting 130",nil,nil,nil,"Trainer",13501},
        [823]={"Enchant Bracer - Lesser Strength","Strength +4","Enchanting 140",nil,nil,nil,"Formula #11101 / Dalria",13536},
        [8204]={"Enchant Bracer - Lesser Agility","Agility +4","Enchanting 140",nil,nil,nil,"Formula #249486 / Gorhak",1248460},
        [925]={"Enchant Bracer - Lesser Deflection","Defense +5","Enchanting 170",nil,nil,nil,"Formula #11163 / Micha Yance",13646},
        [856]={"Enchant Bracer - Strength","Strength +5","Enchanting 180",nil,nil,nil,"Trainer",13661},
        [904]={"Enchant Bracer - Agility","Agility +5","Enchanting 190",nil,nil,nil,"Formula #249488 / Mage Hunter",1248497},
        [8209]={"Enchant Bracer - Lesser Healing Power","Healing Spells +16, Damage Spells +6","Enchanting 205",nil,nil,nil,"Formula #249489 / Gorhak",1248498},
        [905]={"Enchant Bracer - Intellect","Intellect +5","Enchanting 210",nil,nil,nil,"Trainer",13822},
        [923]={"Enchant Bracer - Deflection","Defense +7","Enchanting 235",nil,nil,nil,"Formula #11223 / Banalash",13931},
        [927]={"Enchant Bracer - Greater Strength","Strength +7","Enchanting 240",nil,nil,nil,"Trainer",13939},
        [1887]={"Enchant Bracer - Greater Agility","Agility +7","Enchanting 240",nil,nil,nil,"Formula #249514 / Deadwood Gardener",1248500},
        [929]={"Enchant Bracer - Greater Stamina","Stamina +7","Enchanting 245",nil,nil,nil,"Formula #11225 / Enslaved Archaeologist",13945},
        [1883]={"Enchant Bracer - Greater Intellect","Intellect +7","Enchanting 255",nil,nil,nil,"Formula #16214 / Vilebranch Shadowcaster",20008},
        [1885]={"Enchant Bracer - Superior Strength","Strength +9","Enchanting 295",nil,nil,nil,"Formula #16246 / Deadwind Warlock",20010},
        [7656]={"Enchant Bracer - Superior Agility","+9 Agility","Enchanting 295",nil,nil,nil,"Formula #249524 / Maleki the Pallid",1248599},
        [1886]={"Enchant Bracer - Superior Stamina","Stamina +9","Enchanting 300",nil,nil,nil,"Formula #16251 / Nathanos Blightcaller",20011},
        [2566]={"Enchant Bracer - Healing Power","Healing Spells +24","Enchanting 300",nil,nil,nil,"Formula #19447 / Argent Quartermaster Hasana",23802},
        [7665]={"Enchant Bracer - Greater Spellpower","+16 Spell Power","Enchanting 300",nil,nil,nil,"Formula #274401 / Alynsia",1220624},
        [8214]={"Enchant Bracer - Superior Deflection","Defense +9","Enchanting 300",nil,nil,nil,"Formula #249539 / Alynsia",1248665},
    },
    hands={
        [1887]={"Enchant Gloves - Agility","Agility +7","Enchanting 210",nil,nil,nil,"Trainer",13815},
        [927]={"Enchant Gloves - Strength","Strength +7","Enchanting 225",nil,nil,nil,"Trainer",13887},
        [8206]={"Enchant Gloves - Greater Agility","Agility +10","Enchanting 270",nil,nil,nil,"Formula #16219 / Legashi Rogue",20012},
        [8207]={"Enchant Gloves - Greater Strength","Strength +10","Enchanting 295",nil,nil,nil,"Formula #16244 / Spirestone Mystic",20013},
        [8213]={"Enchant Gloves - Natural Power","Nature Damage +20","Enchanting 300",nil,nil,nil,"Formula #249535 / Alynsia",1248645},
    },
    back={
        [65]={"Enchant Cloak - Minor Resistance","+2 All Resistances","Enchanting 45",nil,nil,nil,"Trainer",7454},
        [783]={"Enchant Cloak - Minor Protection","Armor +10","Enchanting 70",nil,nil,nil,"Formula #6345",7771},
        [247]={"Enchant Cloak - Minor Agility","Agility +3","Enchanting 110",nil,nil,nil,"Formula #11039 / Dalria",13419},
        [848]={"Enchant Cloak - Defense","Armor +30","Enchanting 155",nil,nil,nil,"Trainer",13635},
        [884]={"Enchant Cloak - Greater Defense","Armor +60","Enchanting 205",nil,nil,nil,"Trainer",13746},
        [903]={"Enchant Cloak - Resistance","+3 All Resistances","Enchanting 205",nil,nil,nil,"Trainer",13794},
        [1888]={"Enchant Cloak - Greater Resistance","+5 All Resistances","Enchanting 265",nil,nil,nil,"Formula #16216 / Atal'ai Witch Doctor",20014},
        [1889]={"Enchant Cloak - Superior Defense","Armor +70","Enchanting 285",nil,nil,nil,"Formula #16224 / Lorelae Wintersong",20015},
        [7667]={"Enchant Cloak - Agility","+5 Agility","Enchanting 300",nil,nil,nil,"Formula #274399 / Alynsia",1219587},
    },
    weapon={
        [250]={"Enchant Weapon - Minor Striking","Weapon Damage +1","Enchanting 90",nil,nil,nil,"Trainer",7788},
        [241]={"Enchant Weapon - Lesser Striking","Weapon Damage +2","Enchanting 140",nil,nil,nil,"Trainer",13503},
        [8216]={"Enchant Weapon - Insight","Spell proc, double Spirit for 10 sec","Enchanting 140",nil,nil,nil,"Formula #249479 / Alynsia",1248757},
        [8217]={"Enchant Weapon - Revelation","Spell proc, next direct spell crit boost","Enchanting 140",nil,nil,nil,"Formula #249481 / Alynsia",1248805},
        [943]={"Enchant Weapon - Striking","Weapon Damage +3","Enchanting 195",nil,nil,nil,"Trainer",13693},
        [803]={"Enchant Weapon - Fiery Weapon","Melee proc, +40 Fire damage","Enchanting 265",nil,nil,nil,"Formula #11207 / Pyromancer Loregrain",13898},
        [1900]={"Enchant Weapon - Crusader","Melee proc, healing and Strength","Enchanting 300",nil,nil,nil,"Formula #16252 / Scarlet Spellbinder",20034},
        [2564]={"Enchant Weapon - Agility","Agility +15","Enchanting 290",nil,nil,nil,"Formula #19445 / Meilosh",23800},
        [2568]={"Enchant Weapon - Mighty Intellect","Intellect +22","Enchanting 300",nil,nil,nil,"Formula #19449 / Lokhtos Darkbargainer",23804},
    },
    twohand={
        [723]={"Enchant 2H Weapon - Lesser Intellect","Intellect +5","Enchanting 100",nil,nil,nil,"Formula #6349 / Nata Dawnstrider",7793},
        [805]={"Enchant 2H Weapon - Minor Impact","Weapon Damage +4","Enchanting 100",nil,nil,nil,"Trainer",7745},
        [1897]={"Enchant 2H Weapon - Lesser Impact","Weapon Damage +5","Enchanting 145",nil,nil,nil,"Trainer",13529},
        [8205]={"Enchant 2H Weapon - Impact","Weapon Damage +6","Enchanting 200",nil,nil,nil,"Trainer",13695},
        [2618]={"Enchant 2H Weapon - Lesser Agility","Agility +15","Enchanting 210",nil,nil,nil,"Formula #249511 / Firemane Scout",1248510},
        [2563]={"Enchant 2H Weapon - Lesser Strength","Strength +15","Enchanting 220",nil,nil,nil,"Formula #249513 / Hatecrest Sorceress",1248511},
        [2646]={"Enchant 2H Weapon - Agility","Agility +25","Enchanting 290",nil,nil,nil,"Formula #22392 / Meilosh",27837},
        [8215]={"Enchant 2H Weapon - Strength","Strength +25","Enchanting 290",nil,nil,nil,"Formula #249523 / Spectral Tutor",1248668},
        [8211]={"Enchant 2H Weapon - Mighty Spell Power","Spell Power +55","Enchanting 300",nil,nil,nil,"Formula #249525 / Alynsia",1248607},
        [8212]={"Enchant 2H Weapon - Mighty Healing Power","Healing Spells +100, Damage Spells +34","Enchanting 300",nil,nil,nil,"Formula #249526 / Alynsia",1248636},
    },
    shield={
        [66]={"Enchant Shield - Minor Stamina","Stamina +3","Enchanting 105",nil,nil,nil,"Trainer",13378},
        [255]={"Enchant Shield - Lesser Spirit","Spirit +3","Enchanting 130",nil,nil,nil,"Trainer",13485},
        [852]={"Enchant Shield - Lesser Stamina","Stamina +5","Enchanting 155",nil,nil,nil,"Trainer",13631},
        [851]={"Enchant Shield - Spirit","Spirit +5","Enchanting 180",nil,nil,nil,"Trainer",13659},
        [929]={"Enchant Shield - Stamina","Stamina +7","Enchanting 210",nil,nil,nil,"Formula #11202 / Caretaker Alaric",13817},
        [907]={"Enchant Shield - Greater Spirit","Spirit +7","Enchanting 230",nil,nil,nil,"Trainer",13905},
        [1886]={"Enchant Shield - Greater Stamina","Stamina +9","Enchanting 265",nil,nil,nil,"Formula #16217 / Mythrin'dir",20017},
        [1890]={"Enchant Shield - Superior Spirit","Spirit +9","Enchanting 280",nil,nil,nil,"Formula #16222 / Scarlet Warder",20016},
    },
    other={
        [7661]={"Enchant Off-Hand - Wisdom","+6 Intellect and +5 Spirit","Enchanting 300",nil,nil,nil,"Formula #274393 / Alynsia",1219579},
        [2543]={"Arcanum of Rapidity","+1% haste","Dire Maul / Libram of Rapidity",18329,0,0},
        [2544]={"Arcanum of Focus","Healing and Spell Damage +8","Dire Maul / Libram of Focus",18330,0,0},
        [2545]={"Arcanum of Protection","Dodge +1%","Dire Maul / Libram of Protection",18331,0,0},
    },
    ranged={
        [30]={"Crude Scope","Scope (+1 Damage)","Engineering",4405,5,0},
        [32]={"Standard Scope","Scope (+2 Damage)","Engineering",4406,10,0},
        [33]={"Accurate Scope","Scope (+3 Damage)","Engineering",4407,20,0},
        [663]={"Deadly Scope","Scope (+5 Damage)","Engineering",10546,30,0},
        [664]={"Sniper Scope","Scope (+7 Damage)","Engineering",10548,40,0},
        [8720]={"SAF-T Ultra Precision Scope","+2% ranged crit","Engineering",279272,60,0},
    },
    shoulder={
        [2488]={"Chromatic Mantle of the Dawn","+5 All Resistances","Argent Dawn / Chromatic Mantle of the Dawn",18182,0,0},
    },
    kits={
        [2304]={"Light Armor Kit","+1 Sta / +8 armor","Leatherworking",2304,1,0,nil,nil,15},
        [2313]={"Medium Armor Kit","+2 Sta / +16 armor","Leatherworking",2313,5,0,nil,nil,8481},
        [4265]={"Heavy Armor Kit","+3 Sta / +24 armor","Leatherworking",4265,20,15,nil,nil,8484},
        [8173]={"Thick Armor Kit","+4 Sta / +32 armor","Leatherworking",8173,30,25,nil,nil,8487},
        [15564]={"Rugged Armor Kit","+5 Sta / +40 armor","Leatherworking",15564,40,35,nil,nil,8490},
        [279258]={"Wild Leather Armor Kit","+4 Defense / +10 Sta","Leatherworking",279258,60,45,nil,nil,8719},
        [252436]={"Mystic Medium Armor Kit","+2 SP / +16 armor","Leatherworking",252436,15,0,nil,nil,8482},
        [252452]={"Mystic Heavy Armor Kit","+4 SP / +24 armor","Leatherworking",252452,30,15,nil,nil,8485},
        [252462]={"Mystic Thick Armor Kit","+5 SP / +32 armor","Leatherworking",252462,40,25,nil,nil,8489},
        [252487]={"Mystic Rugged Armor Kit","+6 SP / +40 armor","Leatherworking",252487,50,35,nil,nil,8492},
        [252437]={"Forceful Medium Armor Kit","+4 AP / +16 armor","Leatherworking",252437,15,0,nil,nil,8483},
        [252453]={"Forceful Heavy Armor Kit","+6 AP / +24 armor","Leatherworking",252453,30,15,nil,nil,8486},
        [252463]={"Forceful Thick Armor Kit","+8 AP / +32 armor","Leatherworking",252463,40,25,nil,nil,8488},
        [252488]={"Forceful Rugged Armor Kit","+10 AP / +40 armor","Leatherworking",252488,50,35,nil,nil,8491},
    },
}

-- Thresholds are suggested spending tiers, separate from consumable restrictions.
local choices={
    neck={spell={30,8218},heal={30,8219},tank={30,925},agi={30,904},str={30,856}},
    chest={spell={1,24,12,246,20,843,30,857,40,913,50,1893},
        tank={1,41,15,254,25,850,35,908,50,1892},physical={1,41,20,847,35,866,50,928}},
    wrist={spell={1,246,25,905,42,1883,55,7665},heal={1,246,15,8208,32,8209,55,2566},
        tank={1,41,15,254,25,925,37,923,45,929,50,1886,58,8214},
        agi={1,247,15,8204,25,904,40,1887,55,7656},str={1,248,15,823,25,856,40,927,55,1885}},
    feet={normal={1,66,15,254,25,852,35,911,50,8737},physical={1,247,35,911,50,8737}},
    hands={agi={30,1887,50,8206},str={30,927,50,8207}},
    back={spell={1,65,30,903,50,1888},tank={1,783,15,848,30,884,50,1889},
          physical={1,247,50,7667}},
    weapon={heal={20,8216,55,2568},spell={20,8217,55,2568},agi={1,250,15,241,28,943,40,803,52,2564},
        physical={1,250,15,241,28,943,40,803,55,1900}},
    twohand={spell={10,723,55,8211},heal={10,723,55,8212},agi={1,805,15,1897,25,8205,40,2618,55,2646},
        physical={1,805,15,1897,25,8205,40,2563,55,8215}},
    shield={spell={1,255,20,851,35,907,50,1890},normal={1,66,20,852,35,929,50,1886}},
    ranged={normal={5,30,10,32,20,33,30,663,40,664,60,8720}},
}
local kitList={spell={252487,252462,252452,252436},physical={252488,252463,252453,252437},
    tank={279258,15564,8173,4265,2313,2304}}
local armor={[5]="chest",[8]="feet",[9]="wrist",[10]="hands",[2]="neck",[15]="back"}
local melee={INVTYPE_WEAPON=true,INVTYPE_WEAPONMAINHAND=true,INVTYPE_WEAPONOFFHAND=true}
-- The common read helper checks the first five results for restricted values.
local function readType(fn,id)
    if fn then
        local _,_,_,loc,_,_,sub=fn(id)
        return loc,sub
    end
end
local function metadata(v)
    local meta=ns.CatalogByID and ns.CatalogByID(v.id) or {}
    local api=C_Item or {}
    local read=ns.Gear and ns.Gear.read
    local loc,sub,level=v.invType or meta.invType,v.subClassID or meta.subClassID,v.ilvl or meta.ilvl
    if read and v.id then
        if not loc or not sub then
            local where,subclass=read(readType,api.GetItemInfoInstant or GetItemInfoInstant,v.id)
            loc,sub=where or loc,subclass or sub
        end
        local live=read(api.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo,v.link or v.id)
        if type(live)=="number" and live>0 then level=live end
    end
    return loc,sub,level
end

-- The planner may pass a virtual outfit and request lower tiers. Ordinary
-- finder calls keep the same recommendations and action behavior.
function ns.EnchantRows(c,slot,outfit,tiers)
    local rows={}
    if slot==0 then slot=nil end
    local empty="No matched enhancement. Check the slot, level, weapon type and last equipped snapshot."
    if not c then return rows,"Select a character",empty end
    local G=ns.Gear or {}
    local profile=G.upgradeProfile and G.upgradeProfile(c)
    if not profile then return rows,"Choose a specialization",empty end
    local level=tonumber(c.level) or 0
    local role=profile.role
    local spell=role=="Healer" or role=="Caster"
    local tank=role=="Tank"
    local agility=c.class=="HUNTER" or c.class=="ROGUE" or c.class=="DRUID"
    local family=spell and "spell" or "physical"
    local build=tank and "tank" or role=="Healer" and "heal" or spell and "spell" or agility and "agi" or "str"

    local function advise(worn)
        local s=worn.slot
        if not s or not worn.id or (slot and slot~=s) then return end
        local loc,sub,ilvl=metadata(worn)
        local applied=G.enchant and G.enchant(worn)
        local label=G.labels and G.labels[s] or ("Slot "..s)
        local offered={}
        local function offer(group,key,reason,alternative)
            local a=book[group] and book[group][key]
            if not a or level<(a[5] or 0) or (ilvl or 0)<(a[6] or 0) then return false end
            local eid=group=="kits" and a[9] or key
            if offered[eid] then return true end
            offered[eid]=true
            local matched=applied==eid
            local state=matched and "Applied" or applied==0 and "Empty" or applied and "Compare" or "Check link"
            local item=a[4]
            local extra=(worn.name or "Item #"..worn.id).."  •  "..(ilvl and "iLvl "..ilvl or "iLvl unknown")
            extra=extra.."\n"..a[1].."  •  "..a[2].."\n"..reason
            if item then
                extra=extra.."\n"..a[3].."  •  Item #"..item
                if a[5]>1 then extra=extra.."\nRequires player level "..a[5] end
                if a[6]>0 then extra=extra.."  •  Requires item level "..a[6] end
                if group=="kits" and not ilvl then extra=extra.."\nHigher kits omitted until item level is known." end
            else
                extra=extra.."\nAsk an enchanter with "..a[3]..".\n"..a[7].."  •  Spell #"..a[8]
            end
            if applied and applied>0 and not matched then extra=extra.."\nCurrent effect #"..applied..". Compare before replacing it." end
            extra=extra.."\nChoose one permanent effect per piece. Verify requirements in game."
            local action
            if item and not matched and not tiers and ns.Planner and ns.Planner.pin then
                action=function() ns.Planner.pin(c,{id=item,name=a[1]});return true end
                extra=extra.."\nClick to track this item."
            end
            local title=a[1]:gsub("^Enchant .- %- ","")
            rows[#rows+1]={name=label.."  •  "..title,note=a[2].."  •  "..a[3],kind=state,
                value=action and "Track" or matched and "Keep" or item and "Item" or "Service",slot=s,
                id=item,spellID=a[8],enchantID=eid,icon=item and G.icon and G.icon(item) or worn.icon,
                keywords=a[1].." "..a[3].." "..profile.name,extra=extra,action=action,
                enhancement=a[1],effect=a[2],provider=a[3],alternative=alternative,group=group}
            return true
        end
        local group=armor[s]
        if s==1 or s==7 then
            if level>=58 then offer("other",tank and 2545 or spell and 2544 or 2543,"Libram turn-in. Check prerequisites at Dire Maul.") end
        elseif s==3 then
            if level==60 then offer("shoulder",2488,"Check Argent Dawn reputation and turn-in requirements.") end
        elseif s==16 or s==17 then
            if loc=="INVTYPE_SHIELD" then group="shield"
            elseif loc=="INVTYPE_HOLDABLE" then
                if spell and level>=55 then offer("other",7661,"For a held off-hand focus.") end
            elseif loc=="INVTYPE_2HWEAPON" then group="twohand"
            elseif melee[loc] then group="weapon" end
        elseif s==18 and (loc=="INVTYPE_RANGEDRIGHT" or loc=="INVTYPE_RANGED") then
            if sub==2 or sub==3 or (sub==18 and level>=60) then group="ranged" end
        end
        local t=choices[group]
        if t then
            local list=t[build] or t[family] or t.normal
            if list then
                local key
                for i=1,#list,2 do if level>=list[i] then key=list[i+1] end end
                -- A ranged hunter or a shapeshifter gets little benefit from melee hit procs.
                if group=="weapon" and (role=="Ranged" or c.class=="DRUID") and not spell then
                    key=level>=52 and 2564 or nil
                end
                if group=="twohand" and (role=="Ranged" or c.class=="DRUID") and not spell then
                    key=level>=55 and 2646 or level>=40 and 2618 or nil
                end
                if key then offer(group,key,profile.name.." suggestion for level "..level..". Check price before upgrading.") end
                if tiers and key and not ((group=="weapon" or group=="twohand") and
                    (role=="Ranged" or c.class=="DRUID") and not spell) then
                    for i=#list-1,1,-2 do
                        if level>=list[i] then
                            offer(group,list[i+1],"Earlier tier for this build. Compare cost and benefit.",true)
                        end
                    end
                end
            end
            if group=="hands" and role=="Caster" and level>=55 and (profile.name=="Balance" or profile.name=="Elemental") then
                offer(group,8213,"Choose this for Nature spells. Other schools do not benefit.")
            end
            if group=="feet" and tank and level>=40 then offer(group,929,"Stamina instead of movement speed.") end
        end
        if s==5 or s==7 or s==8 or s==10 then
            local kitGroup=tank and "tank" or family
            if level<15 then kitGroup="tank" end
            local earlier=false
            for _,item in ipairs(kitList[kitGroup]) do
                if offer("kits",item,"Leatherworker or Auction House. This replaces the current enchant.",earlier) then
                    if not tiers then break end
                    earlier=true
                end
            end
        end
    end
    for _,worn in ipairs(outfit or c.gear or {}) do advise(worn) end
    return rows,profile.name.."  •  Level "..level.."  •  Equipped gear. Choose one per slot. Hover for requirements.",empty
end
