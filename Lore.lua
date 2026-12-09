-- Minstrel: lore cards, shown on the lore page when you walk into a place.
--
-- Rules for every card (see WoWDev\CLAUDE.md):
--   * Our own words, never copied from a wiki, Wowhead or quest text.
--   * Every fact checked against a source (listed above each place).
--   * Classic era and earlier only: Warcraft I-III and original WoW, no
--     Burning Crusade or later lore.
--   * One or two short paragraphs; "trivia" cards are real-world or
--     development facts, shown now and then among the lore.
--
-- Keys are the names the game shows for a place (GetZoneText / GetSubZoneText),
-- or a continent name. A place can have several cards; they take turns.

Minstrel_Lore = {
  -- Sources: warcraft.wiki.gg/wiki/Eastern_Kingdoms, /wiki/Arathor
  ["Eastern Kingdoms"] = {
    { text = "When the Well of Eternity tore itself apart in the Great Sundering, these lands were cast loose from ancient Kalimdor. Three great regions remained: Lordaeron in the north, Khaz Modan in the middle, and Azeroth in the south.\n\nSome 2,800 years before the Dark Portal, Thoradin of the Arathi united the warring human tribes into the kingdom of Arathor, ruled from the fortress-city of Strom. Allied with the high elves, one hundred humans learned magic to break the Amani trolls. In time Arathor splintered into seven kingdoms: Stromgarde, Lordaeron, Gilneas, Alterac, Kul Tiras, Dalaran and Stormwind." },
    { text = "These lands have bled through three great wars. In the First War, the orcish Horde came through the Dark Portal and burned Stormwind. In the Second, the Alliance of Lordaeron rallied under Anduin Lothar and drove the orcs back. In the Third, the plague of undeath turned Lordaeron's own prince against his father and gave the north to the Scourge." },
    { trivia = true, text = "Measured in the game, the Eastern Kingdoms are about 26,312 yards from end to end, some 24 kilometers. That is roughly 0.003% of the length of Africa." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Elwynn_Forest
  ["Elwynn Forest"] = {
    { text = "Elwynn's quiet woods have known fire before. In the First War the Horde swept through these groves, overran Goldshire and besieged Stormwind until the capital lay in ruins. Its people fled north to Lordaeron, and only after the Second War did they come home to rebuild.\n\nThe peace is thinner than it looks. Kobolds infest Fargodeep and Jasperlode Mines, gnolls camp at the forest's edge, and the Defias Brotherhood lurks in the orchards and vineyards from Northshire to Stone Cairn Lake." },
    { trivia = true, text = "Stonefield Farm and Maclure Vineyards, two feuding farms a stone's throw apart, may be a nod to the real-world Hatfield and McCoy feud.\n\nElwynn Forest also had a starring role in the South Park episode \"Make Love, Not Warcraft.\"" },
    { text = "When the Horde first marched on Stormwind, Sir Anduin Lothar led the Knights of Stormwind in a charge through Elwynn that caught the orcs' rearguard by surprise and sent them fleeing. The reprieve was short: a year later Goldshire and Moonbrook fell, and the second siege left the capital in ruins.\n\nAfter the Second War, Turalyon oversaw the return of Elwynn's people. Broken orcish catapults, scattered through the woods, were all that remained of the occupation." },
    { text = "Elwynn's beasts are restless. Wolves driven out of Duskwood have crossed into the forest, and spiders twisted by the curse on Brightwood creep among its trees. Murlocs at Stone Cairn Lake have killed so many that Marshal Dughan put a bounty on them, and Stormwind's mages have sent adventurers to test the waters of Mirror Lake for magic." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Northshire_Abbey
  ["Northshire Valley"] = "Northshire Abbey",
  ["Northshire Abbey"] = {
    { text = "In the First War, Northshire's clerics stood with Stormwind's armies. When the ogre lord Turok stole the abbey's Tome of Divinity, Sir Anduin Lothar himself led the expedition into the Deadmines to recover it. Soon after, an orcish attack destroyed the abbey, and refugees carried its sacred books out of the ruins.\n\nIn the Second War, the ruins became the headquarters of Cho'gall's Twilight's Hammer clan. Once Elwynn was retaken, Archbishop Alonsus Faol rebuilt the abbey and founded the Brotherhood of Northshire, whose halls now train the Alliance's newest heroes." },
    { trivia = true, text = "The books saved from the burning abbey did not go to waste: Dalaran's mages later studied them to learn the spell of Invisibility.\n\nIn Warcraft: Orcs & Humans, tunnels under the abbey held orc and ogre prisoners, along with spiders, slimes and skeletons that left the player alone." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Goldshire, /wiki/Stormwind_City
  ["Goldshire"] = {
    { text = "Goldshire grew up in the heart of Elwynn some twelve centuries before the Dark Portal. Gnolls from Redridge raided it in the Gnoll War, when King Barathen Wrynn drove their packs back. In the First War it was one of the last two towns to fall before Stormwind itself.\n\nRebuilt after the Second War, Goldshire now gathers travelers beneath the roof of the Lion's Pride Inn, while Marshal Dughan of the Stormwind Guard keeps watch over the roads." },
    { trivia = true, text = "The name \"Goldshire\" was made up on the spot by developer Stu Rose while Blizzard was making Warcraft: Orcs & Humans.\n\nThe town later gave its name to a four-player map in Warcraft III: The Frozen Throne, with a tavern at its center." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Stormwind_City, /wiki/Arathor
  ["Stormwind City"] = {
    { text = "Stormwind was founded about 1,200 years before the Dark Portal by Faldir and the last of Thoradin's line, who sailed south from Arathor. In the First War the city survived one siege but not the second: King Llane was assassinated by the half-orc Garona, and the capital burned.\n\nThe Stonemasons' Guild raised it again in white stone, but the nobles refused to pay them, riots broke out, and Queen Tiffin was killed. Now King Varian has vanished under suspicious circumstances. His young son Anduin wears the crown, Highlord Bolvar Fordragon rules as regent, and Lady Katrana Prestor is never far from the throne." },
    { text = "Stormwind has stood against more than orcs. King Barathen Wrynn broke the gnolls in the Gnoll War, and generations later a raid led by Prince Llane sparked the Gurubashi War, when the archmage Medivh himself drove the trolls back from the city." },
    { text = "Past the Valley of Heroes, where statues honor the champions of the Second War, the city opens into its districts: the bustling Trade District at its heart, Old Town with the Command Center and SI:7, the Mage Quarter and its Wizard's Sanctum, Cathedral Square around the Cathedral of Light, and the Dwarven District, home of the Deeprun Tram. Below the canals waits the Stockade." },
    { text = "Lady Katrana Prestor is not what she seems. Behind the noblewoman's face hides the black dragon Onyxia, who has been playing nobles and stonemasons against each other all along.\n\nMeanwhile Highlord Bolvar Fordragon musters the Alliance against a greater threat, recruiting adventurers to strike back at the Scourge in Naxxramas." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Westfall, /wiki/Edwin_VanCleef
  ["Westfall"] = {
    { text = "Westfall was once the breadbasket of Stormwind, a patchwork of farms and quiet towns. When the stonemasons who rebuilt the capital were left unpaid and their guild disbanded, they fled here and, under Edwin VanCleef, became the Defias Brotherhood. With Stormwind's guard withdrawn, the land fell to them.\n\nThe Defias drove off the farmers, seized the mines, hired Riverpaw gnolls as thugs and, with goblin help, sent harvest golems into the fields. With no help coming from the capital, Gryan Stoutmantle raised the People's Militia to take Westfall back." },
    { text = "Westfall's fields have burned before. Gnolls set its farmsteads alight in the Gnoll War, Gurubashi trolls once raided and burned three of its towns, and in the First War the Horde took its villages one by one. After the Second War, the farmers came home with the Alliance to reclaim their land.\n\nEven before the Defias, Westfall was failing: crops withered, mines were abandoned and the Stormwind Guard pulled out. When the explorer Brann Bronzebeard passed through a few years ago, he found empty farms and fought Defias agents and a harvest golem at Moonbrook." },
    { trivia = true, text = "Early in development the zone was called \"Westwood,\" and most of its texture folder still carries that name.\n\nWestfall was also where the developers tested boss fights. According to level designer John Staats, they spawned bosses outside Sentinel Tower to play through them before each dungeon was finished." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Westfall, /wiki/Sentinel_Hill
  ["Sentinel Hill"] = {
    { text = "Sentinel Hill is the last stronghold of order in Westfall. Here Gryan Stoutmantle gathers the volunteers of the People's Militia, the farmers' answer to a kingdom that left them to the bandits, and sends adventurers out against the Defias." },
    { trivia = true, text = "Sentinel Hill's inn arrived late: it was added in patch 0.9, during the beta in August 2004.\n\nThe name may be a reference to Sentinel Hill in H. P. Lovecraft's story \"The Dunwich Horror.\"" },
  },

  -- Sources: warcraft.wiki.gg/wiki/Moonbrook
  ["Moonbrook"] = {
    { text = "Moonbrook was a prosperous town of farmers and miners, and the gold beneath it once filled a third of Stormwind's treasury. In the First War it was one of the last towns to fall to the Horde, struck down to cut King Llane off from his people.\n\nRebuilt after the Second War, it is now in Defias hands. The Brotherhood drove out the townsfolk, and their hideout leads down into the mines below." },
    { trivia = true, text = "Before the Defias came, Moonbrook had a mayor, a schoolhouse run by Stalvan Mistmantle, and even its own newspaper, the Moonbrook Times." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Tirisfal_Glades, /wiki/Scarlet_Monastery
  ["Tirisfal Glades"] = {
    { text = "In the tongue of the vrykul, Tirisfal means \"Tyr's Fall.\" The secret Council of Tirisfal once hunted demons in these glades, and at Brightwater Lake a Guardian of Tirisfal struck down the dreadlord Kathra'natir. About 1,200 years before the Dark Portal, nobles from Arathor founded the city-state of Lordaeron here.\n\nEarly in the Third War, Arthas's armies swept over Tirisfal, and its people rose again as the walking dead. Now the free-willed undead of Sylvanas Windrunner, the Forsaken, call it home, while the Scarlet Crusade wages war on them from the old monastery in the northeast." },
    { trivia = true, text = "\"Tirisfal\" first appeared in the Warcraft II manual, but only as the name of the Council and its Guardians. Warcraft III: The Frozen Throne was the first to use it for a place.\n\nThe jump from Tirisfal to its neighbor, the Western Plaguelands, from about level 10 to level 50, was once one of the biggest level gaps in the game.\n\nIn Warcraft III: The Frozen Throne, Sylvanas met the dreadlords Balnazzar, Varimathras and Detheroc among ruins in Tirisfal. The novel Arthas: Rise of the Lich King later moved that meeting to Silverpine Forest." },
    { text = "Under Sylvanas, Deathguards hold the Forsaken lands, and Executor Zygand sends adventurers against the Scarlet Crusade to make Tirisfal safe for the Dark Lady. Rot Hide gnolls and mindless Scourge still roam the hills, and near the Whispering Gardens, Scarlet scouts cut down young adventurers who wander too far." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Deathknell
  ["Night Web's Hollow"] = "Deathknell",
  ["Deathknell"] = {
    { text = "Deathknell is where the Forsaken take their first steps. In this guarded valley, the Mindless Ones, as the townsfolk call the Scourge, still haunt the north of the village and its old forge, and a camp of the Scarlet Crusade harries living and dead alike. Unlike most Forsaken towns, which kept their human names, Deathknell was renamed, for reasons never explained." },
    { trivia = true, text = "Four undead in a ruined camp near Deathknell, Daniel Ulfman, Samuel Fipps, Karrel Grayves and Stephen Bhartec, are a nod to Oingo Boingo's song \"Dead Man's Party.\"" },
  },

  -- Sources: warcraft.wiki.gg/wiki/Brill
  ["Brill"] = {
    { text = "Before the plague, Brill was a quiet town on the lands of the Barov family. It was among the first places struck by the Plague of Undeath: here Kel'Thuzad, still a living man, began his experiments, and a mass graveyard was dug outside town for the dead.\n\nThe Forsaken have rebuilt Brill under Magistrate Sevren. In Gallows' End Tavern they test poisons on captured Scarlet zealots, and a goblin zeppelin links the town to Grom'gol in Stranglethorn Vale." },
    { trivia = true, text = "Brill wandered before it settled down. Warcraft III put it in two different places: near Andorhal and Strahnbrad in the campaign, and east of Capital City on the manual's map. World of Warcraft finally placed it just north of the capital's ruins." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Agamand_Mills
  ["Agamand Mills"] = {
    { text = "The great windmills of northern Tirisfal belonged to the wealthy Agamand family. When the Scourge came, Gregor Agamand stayed to defend his estate, until his youngest son Devlin betrayed them and led the undead through a breach while the defenders slept. The whole family rose as mindless Scourge, and now Captain Dargol raises the Agamand ancestors from their crypt to fight the Forsaken." },
    { trivia = true, text = "The ruined mills of Tirisfal were already in Blizzard's concept art and in the ECTS 2001 trailer, years before World of Warcraft came out." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Lordaeron_(kingdom)
  ["Ruins of Lordaeron"] = {
    { text = "These broken halls were once Capital City, heart of the kingdom of Lordaeron, founded by noble families from Strom some 1,200 years before the Dark Portal. From here King Terenas Menethil II led the Alliance of Lordaeron through the Second War, and chose to hold the defeated orcs in internment camps rather than put them to death.\n\nWhen the plague came, Terenas refused to quarantine his lands without proof. His son Arthas returned from Northrend bearing the runeblade Frostmourne, slew him in his own throne room, and loosed the Scourge upon the city." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Undercity
  ["Undercity"] = {
    { text = "Beneath the ruins of Lordaeron's capital lie the old crypts, dungeons and sewers of its palace. After the city fell, Arthas left a small undead force to begin a new Undercity here, and the Forsaken finished what the Scourge had started.\n\nWhen the undead of the Plaguelands turned on one another, Sylvanas Windrunner claimed the ruined capital for her people. Now the royal crypts are the Forsaken's bastion, and the heart of their new nation." },
    { text = "Deep beneath the Royal Quarter, in the Apothecarium, the Royal Apothecary Society is at work. Sylvanas founded it to brew a new plague, one that could wipe out the Scourge, and its apothecaries now labor across Tirisfal, Silverpine and Hillsbrad." },
    { trivia = true, text = "The Undercity took months to build. Level designer John Staats recalled that Chris Metzen wanted a wrecked, broken city, while the artists and level designers wanted a livable hub, and the level designers won. Early concept maps called it \"Necropolis.\"\n\nSomething lives in the Undercity's moat, and the Forsaken feed it. The city's elevators are infamous too: their doors close quickly, and over the years they have claimed many careless adventurers." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Scarlet_Monastery
  ["Scarlet Monastery"] = {
    { text = "Once a cathedral of the Church of the Holy Light, sponsored by House Godwyn, the old monastery trained paladins, among them Alexandros Mograine. After the Third War, the Scarlet Crusade seized it as its stronghold against the Scourge and the Forsaken.\n\nIts garrison answers to Scarlet Commander Mograine, but the monastery's true master is High Inquisitor Whitemane, who can raise its fallen warriors to fight again." },
    { trivia = true, text = "The Scarlet Monastery first opened to testers in patch 0.6 in April 2004. In patch 1.3.0, its wings were capped at ten players." },
    { text = "The Scarlet Crusade rose from the ruins of the Silver Hand after Terenas and Uther fell. Its Grand Crusader, Saidan Dathrohan, is in truth the dreadlord Balnazzar, who manipulated Renault Mograine into betraying his father Alexandros at Stratholme.\n\nRenault Mograine and Sally Whitemane once led an all-out assault on the Forsaken, striking Tirisfal's settlements and even the Undercity, before the Crusaders were forced back. The Crusade now trusts no one who is not human, believing any outsider could carry the plague." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Silverpine_Forest
  ["Silverpine Forest"] = {
    { text = "Silverpine's southern villages, Pyrewood and Ambermill among them, once belonged to Gilneas, until the Greymane Wall shut them outside. In the Third War the Scourge was stopped at the Wall, but the forest paid another price: the archmage Arugal summoned worgen to fight the undead, and their curse spread through the woods.\n\nWith Dalaran rebuilding and Gilneas sealed away, no one came to Silverpine's aid. Now the Forsaken hold the Sepulcher, while worgen, Dalaran's mages at Ambermill and the undead of Fenris Isle fight over the rest." },
    { text = "Silverpine remembers an older evil. Long ago the dreadlord Kathra'natir brought a plague of locusts that ravaged the forest. The Council of Tirisfal failed to stop him, and Ethylar fell.\n\nWhen the Scourge came, Gilnean soldiers who sallied out from the Greymane Wall were defeated and raised as undead. After the war, the last Alliance resistance in the region gathered in Silverpine under Othmar Garithos." },
    { text = "The Forsaken treat Silverpine as their frontier. Deathstalkers scout its roads, apothecaries collect samples from its corrupted beasts, and adventurers are sent against Moonrage worgen, Rot Hide gnolls and the undead servants of Thule Ravenclaw on Fenris Isle.\n\nAnd in Pyrewood Village, the quiet farmers of the day become worgen when night falls." },
  },

  -- Sources: warcraft.wiki.gg/wiki/The_Sepulcher
  ["The Sepulcher"] = {
    { text = "The Sepulcher was once just a crypt and graveyard on the road through Silverpine. After the Third War, the Forsaken made it their base in the forest: one of the few safe places for the Horde here, with worgen to the south, the Scourge to the east and the Kirin Tor to the southeast." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Pyrewood_Village
  ["Pyrewood Village"] = {
    { text = "Pyrewood was a Gilnean village until the Greymane Wall left it outside, over the protests of its lord, Darius Crowley. Then Archmage Arugal cursed its people: by day they are ordinary villagers, but at nightfall they become worgen. Their town council serves Arugal, and the Forsaken want it gone." },
    { trivia = true, text = "Developer Gary Platner said in a 2018 interview that the team first wanted the whole world to grow more dangerous at night. Pyrewood, whose villagers turn into worgen around nine in the evening, server time, is the only part of that idea that made it into the game." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Shadowfang_Keep, /wiki/Shadowfang_Keep_(Classic)
  ["Shadowfang Keep"] = {
    { text = "Archmage Arugal of the Kirin Tor summoned the worgen to fight the Scourge, but they turned on the wizards and overran Baron Silverlaine's keep above Pyrewood. Arugal went mad, embraced the beasts as his \"children\" and made the keep his lair, with his pet Fenrus at his side. Silverlaine's ghost still haunts its halls, and the Forsaken want Arugal dead." },
    { trivia = true, text = "Two rare level 19 weapons from Shadowfang Keep, Shadowfang and the Assassin's Blade, were once farmed and sold to \"twink\" players, who kept low-level characters for PvP." },
    { text = "Not everyone in the keep is a beast. Deathstalker Adamant and Sorcerer Ashcrombe are held prisoner within its walls, waiting for anyone brave enough to come for them.\n\nArugal's servants on the Pyrewood council were struck down by the Forsaken. In time, Horde agents beheaded the archmage himself and buried him in an unmarked grave south of the village." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Deadmines, /wiki/Edwin_VanCleef
  ["The Deadmines"] = {
    { text = "These were once the greatest gold mines in human lands, abandoned in the First War. Here Sir Anduin Lothar, hunting the stolen Tome of Divinity, was captured by ogres and held for twenty months before he was rescued.\n\nLong thought haunted, the mines became the secret heart of the Defias Brotherhood. Deep below, in a hidden cove, Edwin VanCleef waits aboard his ship, with goblins in his pay, plotting his strike against the city that betrayed him." },
    { trivia = true, text = "Edwin VanCleef's name is most likely a nod to Lee Van Cleef, the Western actor famous for playing villains." },
    { text = "Miners of the Miners' League worked these tunnels until a Defias attack brought one down on them. Only Wilder Thistlenettle escaped; the others now walk as undead. Captain Bramblebeard's crew, who once sheltered here, were slain when the Brotherhood took the labyrinth.\n\nThose who defeat Edwin VanCleef find on his body an unsent letter to Baros Alexston, and carry his head back to Gryan Stoutmantle. Yet the Brotherhood outlives its master." },
  },
}
