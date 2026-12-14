-- Original outdoor scouting circuits. Coordinates are approximate survey areas
-- on a zone map, never node spawns, exact paths or predictions of a drop.
local _,ns=...
local data={routes={},names={
 [2770]="Copper Ore",[2771]="Tin Ore",[2772]="Iron Ore",[3858]="Mithril Ore",
 [10620]="Thorium Ore",[12363]="Arcane Crystal",[7912]="Solid Stone",[12365]="Dense Stone",
 [2447]="Peacebloom",[765]="Silverleaf",[785]="Mageroyal",[2450]="Briarthorn",
 [2453]="Bruiseweed",[3355]="Wild Steelbloom",[3357]="Liferoot",[3358]="Khadgar's Whisker",
 [8831]="Purple Lotus",[4625]="Firebloom",[8838]="Sungrass",[8846]="Gromsblood",
 [13463]="Dreamfoil",[13465]="Mountain Silversage",[13466]="Plaguebloom",[13467]="Icecap",
 [13468]="Black Lotus",[2318]="Light Leather",[2319]="Medium Leather",[4234]="Heavy Leather",
 [4304]="Thick Leather",[8170]="Rugged Leather",[15417]="Devilsaur Leather",
 [6291]="Raw Brilliant Smallfish",[6289]="Raw Longjaw Mud Snapper",[6308]="Raw Bristle Whisker Catfish",
 [6522]="Deviate Fish",[6358]="Oily Blackmouth",[6359]="Firefin Snapper",[13754]="Raw Glossy Mightfish",
 [13755]="Winter Squid",[13756]="Raw Summer Bass",[13422]="Stonescale Eel",[13758]="Raw Redgill",
 [13888]="Darkclaw Lobster",[13759]="Raw Nightfin Snapper",[13760]="Raw Sunscale Salmon"
}}
ns.GatherData=data
local zones={
 [1411]="Durotar",[1413]="The Barrens",[1417]="Arathi Highlands",[1421]="Silverpine Forest",
 [1423]="Eastern Plaguelands",[1424]="Hillsbrad Foothills",[1425]="The Hinterlands",[1429]="Elwynn Forest",
 [1432]="Loch Modan",[1436]="Westfall",[1437]="Wetlands",[1444]="Feralas",[1445]="Dustwallow Marsh",
 [1446]="Tanaris",[1447]="Azshara",[1448]="Felwood",[1449]="Un'Goro Crater",[1452]="Winterspring"}
local A,H="Alliance","Horde"
local skill
local function add(key,title,rank,last,level,side,map,targets,points,loop,risk,sell)
    data.routes[#data.routes+1]={key="g_"..key,gather=true,title=title,skill=skill,rank=rank,last=last,
        lo=level,hi=60,side=side,zone=zones[map],map=map,targets=targets,points=points,
        loop=loop,risk=risk,sell=sell}
end
skill="Mining"
add("goldshire","Goldshire copper",1,64,7,A,1429,{2770},
 {{42,66,"Goldshire road"},{39,80,"Fargodeep rise"},{32,75,"West slope"},{28,65,"Forest edge"},{36,58,"Northern ridge"}},
 "Track minerals and follow the base of the rock faces. Sweep back along the road.",
 "Carry a pick. Check the mine mouth from outside and skip crowded tunnels.","Compare raw ore with bars after allowing for smelting time.")
add("razor","Razor Hill copper",1,64,7,H,1411,{2770},
 {{53,43,"Razor Hill"},{47,48,"Western ridge"},{42,41,"Red rock shelf"},{42,29,"Northern cliffs"},{51,30,"Dry hills"}},
 "Follow the ridge west, then work north along exposed stone. Return beside the road.",
 "Bring a pick and leave the canyons if groups block the return.","Check small stacks of ore for new smiths.")
add("tinwest","Westfall tin",65,124,17,A,1436,{2771,2770},
 {{51,50,"Sentinel Hill"},{40,43,"Western pasture"},{37,27,"Jangolode ridge"},{46,22,"North hills"},{56,34,"Eastern ridge"}},
 "Search the raised ground, especially exposed stone by mine approaches. Add silver at 75.",
 "Avoid patrols and skip occupied shafts.","Price tin against bronze after counting the copper input.")
add("tinbarrens","Barrens tin",65,124,19,H,1413,{2771,2770},
 {{51,31,"Crossroads edge"},{44,35,"Oasis ridge"},{39,28,"Western hills"},{41,20,"Dry Hills"},{48,22,"Road back"}},
 "Trace the hills west of the Crossroads. Check small rock faces on the way back.",
 "Watch for wandering packs and do not assume a cave exit.","Keep a separate tin stack to compare with bronze.")
add("iron","Arathi iron belt",125,174,35,nil,1417,{2772},
 {{32,28,"Northfold hills"},{44,25,"North wall"},{58,29,"East ridge"},{63,46,"Boulder slope"},{48,54,"Central ridge"},{36,45,"Road crossing"}},
 "Scout the northern rock faces and turn south. Gold veins become an option at 155.",
 "Give opposing settlements a wide berth. Go around cliffs.","Compare ore, bars and blacksmith demand.")
add("mith","Tanaris mithril rim",175,244,47,nil,1446,{3858,7912},
 {{51,28,"Gadgetzan outskirts"},{39,25,"North wall"},{31,42,"West ridge"},{31,59,"Southern ridge"},{43,65,"Dune return"},{48,43,"Central slopes"}},
 "Follow the western rock line and skirt ruins on the return. Add truesilver at 230.",
 "Avoid hive interiors and deep ravines. Return to train before 225.","Compare ore and solid stone separately.")
add("small","Crater small thorium",245,274,53,nil,1449,{10620,12365},
 {{44,10,"Northern camp"},{35,19,"Northwest rise"},{24,37,"West wall"},{27,57,"West slopes"},{40,66,"Southern rocks"},{43,38,"Inner return"}},
 "Search exposed walls for small veins and keep mining useful mithril on the return.",
 "Rich veins need 275. Look ahead for patrolling elites.","Track dense stone separately from thorium.")
add("rich","Winterspring thorium",275,299,58,nil,1452,{10620,12365,12363},
 {{61,37,"Everlook"},{55,42,"Lake ridge"},{48,42,"Western slopes"},{46,30,"Northern turn"},{57,25,"Snow ridge"},{63,31,"Return pass"}},
 "Follow the edges of the mountain shelves. Alternate small and rich veins.",
 "Avoid hostile tunnels and the elite southern approach.","Budget from ore and stone. Crystals are an irregular bonus.")
add("crater","Crater rich veins",300,300,56,nil,1449,{10620,12365,12363},
 {{44,10,"Northern camp"},{28,24,"West wall"},{22,47,"Western rim"},{38,76,"Southern shelf"},{66,77,"Southeast rocks"},{75,38,"East wall"}},
 "Work the outer cliff base in sections. Follow the northern rim back to camp. Reverse direction if contested.",
 "Watch for elite dinosaurs. Do not cross cliffs to chase a pin.","Benchmark ore plus stone first. Record rare crystals over several trips.")
add("snow","Everlook ore run",300,300,58,nil,1452,{10620,12363,12365},
 {{61,37,"Everlook"},{65,43,"Eastern ledge"},{62,53,"Southern ridge"},{55,54,"Snowfields"},{51,43,"Lake rim"},{55,35,"North road"}},
 "Check rocks around the high ground and loop back via the lake. Compare open terrain with the crater.",
 "Skip cave interiors and take the road around sharp drops.","Check thorium demand and count travel back to town.")
add("stone","Mithril and solid stone",300,300,47,nil,1446,{3858,7912},
 {{51,28,"Gadgetzan"},{39,25,"North rocks"},{32,39,"West wall"},{35,57,"South turn"},{48,47,"Broken ground"}},
 "Use a quick western lap when thorium is crowded. Leave if your stone and ore stacks barely change.",
 "Keep clear of dense camps.","Check both materials. Mid-tier demand can justify a quieter lap.")
skill="Herbalism"
add("elwynn","Elwynn flower walk",1,69,5,A,1429,{2447,765},
 {{42,65,"Goldshire"},{49,61,"Lake edge"},{55,65,"Meadow"},{50,77,"Farm border"},{40,75,"Tree line"}},
 "Track herbs. Alternate open grass for Peacebloom and tree lines for Silverleaf.",
 "Stay on the near shore if murlocs crowd the lake.","Save starter herbs for leveling alchemists.")
add("duro","Durotar brush",1,69,6,H,1411,{2447,765},
 {{52,43,"Razor Hill"},{48,49,"Shrub line"},{46,60,"Dry grass"},{53,62,"Eastern field"},{56,51,"Northbound trail"}},
 "Check the scrub and grassy pockets on both sides of the road.",
 "Give enemy watchposts room.","Compare common herbs before combining small stacks.")
add("loch","Loch foothills",70,114,15,A,1432,{785,2450},
 {{35,48,"Thelsamar"},{34,36,"North road"},{40,25,"Low hills"},{47,31,"West bank"},{42,51,"Lake trail"}},
 "Search shaded ground and the treeline. Watch the skill tooltip before moving on.",
 "Skirt hostile camps.","Separate Briarthorn for potions.")
add("pine","Silverpine herbs",70,114,16,H,1421,{785,2450},
 {{45,42,"Sepulcher road"},{50,54,"Forest path"},{47,67,"South woods"},{56,71,"Southern road"},{59,54,"Lake side"}},
 "Sweep the trees beside the southern road and return through the grass.",
 "Avoid elite patrols and village interiors.","Compare Briarthorn with Mageroyal.")
add("hills","Hillsbrad meadows",115,169,26,nil,1424,{2453,3355},
 {{47,33,"Darrow Hill"},{55,34,"Eastern foothills"},{62,44,"River approach"},{56,52,"South grass"},{44,47,"Field edge"}},
 "Check raised ground for Wild Steelbloom. Add Kingsblood at 125 and Liferoot at 150.",
 "Do not ride through opposing towns.","Separate scarce hillside herbs from common stems.")
add("arathi","Arathi fields",170,204,34,nil,1417,{3357,3358},
 {{34,31,"Western slopes"},{45,29,"North fields"},{53,37,"Rock shelf"},{56,54,"Low ground"},{44,61,"Waterline"}},
 "Follow streams and open ground. Add Goldthorn on rocky ground when eligible.",
 "Watch for patrols and retreat from elite camps.","Check Khadgar's Whisker and Liferoot individually.")
add("bloom","Desert blooms",205,229,46,nil,1446,{8831,4625},
 {{52,28,"Gadgetzan"},{46,35,"Open dunes"},{39,45,"Ruins approach"},{42,57,"Southern sand"},{53,46,"Broken Pillar"}},
 "Scout ruins for Purple Lotus and open desert for Firebloom.",
 "Stay out of crowded ruins.","Keep Lotus and Firebloom in separate lots.")
add("sun","Hinterlands sungrass",230,269,46,nil,1425,{8838,8831},
 {{30,49,"West hills"},{40,48,"Woodland"},{53,43,"Eastern fields"},{62,49,"High road"},{53,58,"Return ridge"},{38,60,"Tree line"}},
 "Cross the grassy slopes, then sweep the outer edges of ruins. Check caves only after learning the required herb skill.",
 "Avoid steep troll approaches and fortified villages.","Compare Sungrass with slower niche herbs.")
add("green","Felwood herb road",270,299,53,nil,1448,{8846,13463},
 {{51,81,"Emerald Sanctuary"},{42,84,"Southern glen"},{39,69,"West rise"},{44,56,"Forest edge"},{51,67,"Eastern slope"}},
 "Search open ground and corrupted forest fringes. Add Mountain Silversage at 280 and Plaguebloom at 285.",
 "Route around demons and watch for enemies on the road.","Price herbs individually for consumable demand.")
add("plague","Plaguelands flask herbs",300,300,58,nil,1423,{13466,13463,13465,13468},
 {{72,50,"Light's Hope"},{67,36,"North fields"},{52,32,"North ridge"},{43,51,"Central grass"},{51,67,"Southern verge"},{66,63,"Chapel road"}},
 "Sweep open fields for Dreamfoil and Plaguebloom. Scan hillside edges between fields.",
 "Avoid dense undead camps. Check road crossings before dismounting.","Compare repeatable herb volume. Treat any Black Lotus as a bonus.")
add("icecap","Icecap and silversage",300,300,58,nil,1452,{13467,13465,13468},
 {{61,37,"Everlook"},{54,38,"Lake north"},{45,42,"Western snow"},{40,35,"Forest shelf"},{50,27,"Northern fields"},{59,29,"Return ridge"}},
 "Sweep snowy ground and exposed mountain shelves. Return north of the lake.",
 "Work around cliffs and furbolg camps.","Price Icecap before traveling. Avoid projecting rare finds across a whole hour.")
add("felwood","Felwood alchemy lap",300,300,54,nil,1448,{13463,13466,8846},
 {{51,81,"Emerald Sanctuary"},{41,83,"Glen perimeter"},{38,64,"West road"},{41,48,"Central rise"},{47,35,"Northern turn"},{51,61,"East edge"}},
 "Sweep south for Gromsblood and move north for mixed herbs. Return on the opposite side of the road.",
 "Avoid tight demon camps and contested clearings.","Compare the mixed basket with a single-herb route.")
skill="Skinning"
add("boar","Elwynn hides",1,74,6,A,1429,{2318},
 {{42,66,"Goldshire"},{36,71,"South fields"},{32,64,"West woods"},{39,59,"Forest edge"}},
 "Carry a skinning knife. Start on the lowest-level beasts and work up after checking the tooltip.",
 "Loot kills fully before skinning.","Keep scraps and Light Leather separate.")
add("hide","Durotar hides",1,74,6,H,1411,{2318},
 {{52,43,"Razor Hill"},{48,54,"Brush"},{51,63,"Southern field"},{57,55,"East track"}},
 "Alternate low-level boars and scorpids where the tooltip allows skinning.",
 "Carry a knife and leave room for scraps.","Compare whole leather and scraps.")
add("beast","Loch beast trail",75,129,17,A,1432,{2318,2319},
 {{35,48,"Thelsamar"},{34,59,"South woods"},{42,66,"South bank"},{48,55,"Near shore"}},
 "Start with eligible bears and boars near the road. Increase creature level gradually.",
 "Move back toward town if corpses require more skill.","Sort both leather tiers.")
add("raptor","Barrens beast trail",75,149,19,H,1413,{2318,2319},
 {{50,45,"Southern road"},{55,48,"Open plain"},{56,53,"Raptor ground"},{50,56,"Road return"}},
 "Look for eligible plains beasts and raptors. Choose lower levels until skill catches up.",
 "Leave settlements and patrols alone.","Track leather per lap as well as wallet change.")
add("wet","Wetlands raptors",130,149,25,A,1437,{2319},
 {{33,48,"Road bend"},{36,42,"Dig site edge"},{31,37,"Northern ground"},{26,44,"Marsh path"}},
 "Check eligible raptors around the dig site perimeter. Work back toward the road.",
 "Avoid dense packs and walls.","Build a medium leather stack.")
add("yeti","Foothill hides",150,224,30,nil,1424,{2319,4234},
 {{46,34,"Hill approach"},{47,31,"Cavern approach"},{43,32,"Western trees"},{41,39,"South meadow"}},
 "Start on beasts outside the yeti cave. Try eligible yetis as skill rises and return to the meadow if crowded.",
 "Check corpse skill requirements. Avoid a deep cave sweep without an exit.","Track heavy leather volume and keep hides separate.")
add("feral","Feral Scar circuit",225,249,48,nil,1444,{4304},
 {{56,54,"Southern road"},{55,56,"Vale edge"},{53,59,"Yeti approach"},{55,65,"Hippogryphs"},{58,59,"Northbound trail"}},
 "Skin the lower-level yetis first. Try hippogryphs south of the cave when eligible.",
 "Some nearby creatures require more skill. Check the first corpse.","Compare Thick Leather with usable hides.")
add("dino","Crater ravasaur trail",250,299,54,nil,1449,{4304,8170},
 {{67,74,"Southeast entrance"},{69,63,"Raptor range"},{63,53,"River edge"},{56,63,"South trees"},{60,76,"Return trail"}},
 "Choose lower-level ravasaurs first. Move up to larger dinosaurs when the skinning tooltip allows.",
 "Watch for roaming elites and leave venomous packs space.","Count Thick and Rugged Leather separately.")
add("rugged","Everlook rugged hides",300,300,58,nil,1452,{8170,4304},
 {{61,37,"Everlook"},{64,43,"Yeti approach"},{66,44,"Cavern fringe"},{64,48,"Snowfield"},{60,44,"Return ridge"}},
 "Check eligible yetis south of Everlook. Time the outdoor sweep separately from a cave run.",
 "Skip occupied camps. Carry a skinning knife.","Track leather per hour plus the coin from looting.")
add("devil","Devilsaur patrol",300,300,60,nil,1449,{15417,8170},
 {{31,30,"Northwest scout"},{27,54,"West clearing"},{43,73,"South path"},{64,67,"Southeast clearing"},{70,38,"Eastern pass"},{51,22,"Northern return"}},
 "Scout clearings for roaming Devilsaurs. Count time spent waiting and searching in the trial.",
 "Elite targets. Bring a capable group and agree on skinning access first. Patrol locations vary.","High variance. Compare against steady Rugged Leather after several laps.")
skill="Fishing"
add("lake","Crystal Lake fishing",1,74,6,A,1429,{6291,6289},
 {{45,62,"West bank"},{49,60,"North bank"},{52,64,"East water"},{48,68,"Southern bend"}},
 "Find an open stretch of freshwater. Stay at one bank while catches are steady.",
 "Bring a pole. Use an accessible bank away from murlocs.","Check Cooking demand for raw fish.")
add("river","Southfury fishing",1,74,9,H,1411,{6291,6289},
 {{36,39,"North bank"},{36,47,"River bend"},{36,55,"South bank"},{37,49,"Return bend"}},
 "Walk to the nearest accessible river bank. Start in easy water with a lure if necessary.",
 "Avoid deep swimming and hostile camps.","Check raw fish for Cooking.")
add("lochfish","Loch shoreline",75,149,17,A,1432,{6289,6308},
 {{39,46,"West shore"},{42,36,"Northern shore"},{44,30,"North bend"},{41,43,"Road return"}},
 "Fish from accessible banks. Move only for a pool or to avoid danger.",
 "Train Journeyman and carry a lure.","Compare fish stacks with your Cooking needs.")
add("oasis","Oasis fishing",75,149,19,H,1413,{6522,6308},
 {{46,38,"Lushwater Oasis"},{46,40,"Southern shore"},{55,43,"Stagnant Oasis"},{55,41,"Northern shore"}},
 "Test two oases for Deviate Fish. Stay at the better bank instead of traveling each cast.",
 "Do not enter the dungeon. Watch for hostile wildlife.","Compare raw fish with cooked demand and recipe access.")
add("marsh","Dustwallow fishing",150,224,38,nil,1445,{6308,13758},
 {{59,36,"Marsh edge"},{56,42,"Inland channel"},{53,49,"South channel"},{58,48,"Eastern bend"}},
 "Learn Expert Fishing and apply a lure. Check fresh water before settling on a bank.",
 "At 225 check the Artisan quest with Nat Pagle. A lure does not replace training.","Keep fish by species and save useful Cooking ingredients.")
add("coast","Steamwheedle coast",225,299,46,nil,1446,{13422,6359},
 {{67,23,"Port approach"},{67,28,"Port shore"},{69,34,"South beach"},{68,39,"Shore return"}},
 "After Artisan training, cast from the coast and use a lure to reduce escapes. Stop at productive pools.",
 "Stay outside pirate camps. Check that casts land in coastal water.","Save Stonescale Eel separately from common catches.")
add("eels","Tanaris eel watch",300,300,48,nil,1446,{13422,6359,6358},
 {{66,22,"North beach"},{67,26,"Steamwheedle"},{68,32,"Coastal shelf"},{69,38,"South turn"}},
 "Inspect pools along the shore. Compare timed evening and daytime trials on the same coast.",
 "Bring lures. Avoid long swims and stop before the pirate settlement.","Watch eel prices and count catches per hour rather than pools seen.")
add("bay","Bay of Storms",300,300,56,nil,1447,{13422,13888,13755,13756},
 {{56,46,"Bay approach"},{62,49,"Western islets"},{67,52,"Bay water"},{63,56,"Southern rocks"}},
 "Use a strong lure and check the subzone before casting. Compare deep bay catches with coastal water.",
 "Avoid unsafe crossings. Effective skill and season affect catches. Verify the water before committing time.","Compare seasonal fish, lobster and eel prices separately.")
add("nightfin","Feralas inland fishing",300,300,48,nil,1444,{13759,13760,13758},
 {{55,43,"Lake approach"},{51,40,"Lake bank"},{48,39,"Western bend"},{50,45,"Southern edge"}},
 "Fish inland water near the lake. Compare Nightfin after dark with Sunscale in daylight.",
 "Choose a bank within walking distance and avoid hostile patrols.","Value each time-dependent fish separately for food demand.")
