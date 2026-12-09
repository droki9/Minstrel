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
  },

  -- Sources: warcraft.wiki.gg/wiki/Elwynn_Forest
  ["Elwynn Forest"] = {
    { text = "Elwynn's quiet woods have known fire before. In the First War the Horde swept through these groves, overran Goldshire and besieged Stormwind until the capital lay in ruins. Its people fled north to Lordaeron, and only after the Second War did they come home to rebuild.\n\nThe peace is thinner than it looks. Kobolds infest Fargodeep and Jasperlode Mines, gnolls camp at the forest's edge, and the Defias Brotherhood lurks in the orchards and vineyards from Northshire to Stone Cairn Lake." },
    { trivia = true, text = "Stonefield Farm and Maclure Vineyards, two feuding farms a stone's throw apart, may be a nod to the real-world Hatfield and McCoy feud.\n\nElwynn Forest also had a starring role in the South Park episode \"Make Love, Not Warcraft.\"" },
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
  },

  -- Sources: warcraft.wiki.gg/wiki/Westfall, /wiki/Edwin_VanCleef
  ["Westfall"] = {
    { text = "Westfall was once the breadbasket of Stormwind, a patchwork of farms and quiet towns. When the stonemasons who rebuilt the capital were left unpaid and their guild disbanded, they fled here and, under Edwin VanCleef, became the Defias Brotherhood. With Stormwind's guard withdrawn, the land fell to them.\n\nThe Defias drove off the farmers, seized the mines, hired Riverpaw gnolls as thugs and, with goblin help, sent harvest golems into the fields. With no help coming from the capital, Gryan Stoutmantle raised the People's Militia to take Westfall back." },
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
    { trivia = true, text = "\"Tirisfal\" first appeared in the Warcraft II manual, but only as the name of the Council and its Guardians. Warcraft III: The Frozen Throne was the first to use it for a place.\n\nThe jump from Tirisfal to its neighbor, the Western Plaguelands, from about level 10 to level 50, was once one of the biggest level gaps in the game." },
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
  },

  -- Sources: warcraft.wiki.gg/wiki/Scarlet_Monastery
  ["Scarlet Monastery"] = {
    { text = "Once a cathedral of the Church of the Holy Light, sponsored by House Godwyn, the old monastery trained paladins, among them Alexandros Mograine. After the Third War, the Scarlet Crusade seized it as its stronghold against the Scourge and the Forsaken.\n\nIts garrison answers to Scarlet Commander Mograine, but the monastery's true master is High Inquisitor Whitemane, who can raise its fallen warriors to fight again." },
    { trivia = true, text = "The Scarlet Monastery first opened to testers in patch 0.6 in April 2004. In patch 1.3.0, its wings were capped at ten players." },
  },

  -- Sources: warcraft.wiki.gg/wiki/Silverpine_Forest
  ["Silverpine Forest"] = {
    { text = "Silverpine's southern villages, Pyrewood and Ambermill among them, once belonged to Gilneas, until the Greymane Wall shut them outside. In the Third War the Scourge was stopped at the Wall, but the forest paid another price: the archmage Arugal summoned worgen to fight the undead, and their curse spread through the woods.\n\nWith Dalaran rebuilding and Gilneas sealed away, no one came to Silverpine's aid. Now the Forsaken hold the Sepulcher, while worgen, Dalaran's mages at Ambermill and the undead of Fenris Isle fight over the rest." },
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
  },

  -- Sources: warcraft.wiki.gg/wiki/Deadmines, /wiki/Edwin_VanCleef
  ["The Deadmines"] = {
    { text = "These were once the greatest gold mines in human lands, abandoned in the First War. Here Sir Anduin Lothar, hunting the stolen Tome of Divinity, was captured by ogres and held for twenty months before he was rescued.\n\nLong thought haunted, the mines became the secret heart of the Defias Brotherhood. Deep below, in a hidden cove, Edwin VanCleef waits aboard his ship, with goblins in his pay, plotting his strike against the city that betrayed him." },
    { trivia = true, text = "Edwin VanCleef's name is most likely a nod to Lee Van Cleef, the Western actor famous for playing villains." },
  },
}
