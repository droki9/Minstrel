-- Minstrel: shows the music for your current zone/subzone, or any zone you
-- browse to. Samples play on the Master channel as a one-off sound, like
-- Leatrix Plus does. The only setting ever changed is the game's Music on/off
-- switch (muted while you listen; see "The game's in-game music" below).

local ADDON, ns = ...

-- The code is split over five files, loaded in this order: Core.lua (helpers,
-- lookups, playback), Player.lua (the window, its lists and random play),
-- Events.lua, Settings.lua and Commands.lua.
--
-- Values shared between files. Each file keeps its own local copy of a value
-- that more than one file uses and that changes while playing (db, frame,
-- nowPlaying ...). ns.Share registers a file's copy; every change is followed
-- by ns.Set, which updates all the copies at once. The file that declares the
-- value passes its starting value, if it has one.
do
  local shared, copies = {}, {}
  function ns.Share(name, update, start)
    if start ~= nil then shared[name] = start end
    local list = copies[name]
    if not list then list = {}; copies[name] = list end
    list[#list + 1] = update
    update(shared[name])
  end
  function ns.Set(name, value)
    shared[name] = value
    for _, update in ipairs(copies[name]) do update(value) end
  end
end

local DATA = Minstrel_Data or { zones = {}, names = {}, files = {}, versions = {}, rooms = {} }

-- Data.lua writes a place's track list once when day and night are the same
-- (most places); a missing night list means "same as day". Filled in once here
-- so the rest of the code can always read both.
do
  local function fill(e)
    if type(e) ~= "table" then return end
    if e.day and not e.night then e.night = e.day end
    if e.inside and e.inside.day and not e.inside.night then e.inside.night = e.inside.day end
  end
  for _, subs in pairs(DATA.zones) do
    for _, e in pairs(subs) do fill(e) end
  end
  for _, e in pairs(DATA.rooms or {}) do fill(e) end
end
DATA.rooms = DATA.rooms or {}
DATA.files = DATA.files or {}
DATA.versions = DATA.versions or {}
DATA.lengths = DATA.lengths or {}   -- seconds per track, for Radio mode and sample ends

local defaults = {
  shown = true,
  locked = false,
  loginHelp = true,   -- show the one-line message when a character logs in
  dev = false,        -- developer mode: extra commands and chat output for bug fixing
  musicOnByUs = false, -- Play switched Music on (it was off); switched back off when playback ends
  unmuteVolume = 0.8, -- Music volume to go back to when the speaker is clicked again
  titles = {},        -- the player's own track names (/minst rename), kept through updates
  dungeons = {},      -- zones seen to be inside an instance (Forever's newer dungeons)
  favorites = {},     -- starred tracks (file IDs, in the order they were added); account-wide
  recent = {},        -- the last songs Minstrel played (file IDs, newest first); account-wide
  dayStart = 6,       -- server hour day music starts (approximate)
  nightStart = 18,    -- server hour night music starts (approximate)
  point = { "CENTER", "UIParent", "CENTER", 0, 200 },
  minimapHide = false, -- hide the minimap button
  minimapAngle = 225,  -- where the minimap button sits on the minimap's edge (degrees)
}

local db
ns.Share("db", function(v) db = v end)
local currentFile        -- the single track playing (nil = none)
ns.Share("currentFile", function(v) currentFile = v end)
local WIDTH, HEIGHT = 300, 58  -- fixed window size (WoW UI units, not pixels)
local browseZone, browseSub     -- nil = follow the player
ns.Share("browseZone", function(v) browseZone = v end)
ns.Share("browseSub", function(v) browseSub = v end)

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------

-- One green for everything Minstrel (window label, chat, help, markers), and
-- white for body text.
local GREEN = "|cff5dbf5d"
local LABEL_GREEN = GREEN
local WHITE = "|cffffffff"

local function Print(msg)
  print(GREEN .. "Minstrel:|r " .. WHITE .. msg .. "|r")
end


local function OnOff(v) return v and "on" or "off" end

local function ShowHelp()
  local lines = {
    "Minstrel - shows the music for wherever you are, plays it, and tells the lore of the place.",
    "Play shuffles this area's music: a new song when one ends, new music when you move, until you press Stop. Next skips a song.",
    "Or open the track list and pick one track. Next then steps through the list.",
    "Songs play in place of the zone music, at your Music volume. Hover the speaker for the volume slider, click it to mute.",
    "Click the zone name to browse any zone's music. The return button brings you back to where you are.",
    "Hover a track to see its game file and file ID.",
    "Click the book to read the lore of the place you're in. It also opens by itself the first time you enter a place each session.",
    "Day and night use the server clock: day is " .. db.dayStart .. ":00 to " .. db.nightStart .. ":00. Shuffle plays day themes in the day and night themes at night.",
    "Commands:",
    "  /minst - show this help",
    "  /minst show - show or hide the window (now " .. (db.shown and "shown" or "hidden") .. ")",
    "  /minst lock - lock or unlock dragging the window (now " .. (db.locked and "locked" or "unlocked") .. ")",
    "  /minst reset - move the window back to the center of the screen",
    "  /minst minimap - show or hide the minimap button (now " .. OnOff(not db.minimapHide) .. ")",
    "  /minst day <start> <night> - set day/night hours, e.g. /minst day 6 18",
    "  /minst rename <fileID> <name> - give a track your own name (leave the name out to undo)",
    "  /minst lore - open or close the lore page (or click the book); /minst lore on/off - open it by itself in new places (now " .. OnOff(not db.loreOff) .. ")",
    "  /minst loginhelp - the two tips in chat when you log in (now " .. OnOff(db.loginHelp) .. ")",
    "  /minst dev - developer mode, for bug fixing (now " .. OnOff(db.dev) .. ")",
    "  /minst settings - open the settings window (or click the cogwheel)",
  }
  if db.dev then
    lines[#lines + 1] = "Developer commands:"
    lines[#lines + 1] = "  /minst where - full report of location, music data and track, to copy into a bug report"
    lines[#lines + 1] = "  /minst play <fileID> - play any music file by its ID"
    lines[#lines + 1] = "  /minst stop - stop whatever Minstrel is playing"
    lines[#lines + 1] = "  /minst here - stop browsing and show where you are"
    lines[#lines + 1] = "  Area changes are printed in chat while developer mode is on."
  end
  -- Green for "Minstrel", headings and the commands; white for the rest.
  for i, line in ipairs(lines) do
    local indent, command, text = line:match("^(%s*)(/minst.-) %- (.*)$")
    if i == 1 then
      line = GREEN .. "Minstrel|r" .. WHITE .. line:gsub("^Minstrel", "") .. "|r"
    elseif command then
      line = indent .. GREEN .. command .. "|r" .. WHITE .. " - " .. text .. "|r"
    elseif line:match(":$") then
      line = GREEN .. line .. "|r"
    else
      line = WHITE .. line .. "|r"
    end
    DEFAULT_CHAT_FRAME:AddMessage(line)
  end
end

-- Your own titles in Titles.lua win over the built-in ones.
local function TrackName(fileID)
  local custom = (db and db.titles and db.titles[fileID]) or (Minstrel_Titles and Minstrel_Titles[fileID])
  return custom or DATA.names[fileID] or DATA.files[fileID] or ("File " .. fileID)
end

local function IsDay()
  local h = GetGameTime()
  if db.dayStart < db.nightStart then
    return h >= db.dayStart and h < db.nightStart
  end
  return h >= db.dayStart or h < db.nightStart
end

-- Name in a simple form for matching: "The Dor'Danil Barrow-Den" -> "dordanilbarrowden".
local function Simple(name)
  return (name:lower():gsub("^the ", ""):gsub("[^%w]", ""))
end

-- The key of t whose name matches name in its simple form, or nil.
local similarCache = {}
local function Similar(t, name)
  if name == "" then return nil end
  local index = similarCache[t]
  if not index then
    index = {}
    for k in pairs(t) do
      if type(k) == "string" and k ~= "" then index[Simple(k)] = k end
    end
    similarCache[t] = index
  end
  return index[Simple(name)]
end

-- Which zones have a subzone of this name (simple form) -> list of zone names.
local subzoneIndex
local function ZonesWithSubzone(sub)
  if not subzoneIndex then
    subzoneIndex = {}
    for z, subs in pairs(DATA.zones) do
      for s in pairs(subs) do
        if type(s) == "string" and s ~= "" then
          local k = Simple(s)
          subzoneIndex[k] = subzoneIndex[k] or {}
          table.insert(subzoneIndex[k], z)
        end
      end
    end
  end
  return subzoneIndex[Simple(sub)]
end

-- The names of the map the player is on and the maps around it, nearest first
-- (cave -> zone -> continent).
local function MapNames()
  local names = {}
  if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetMapInfo) then return names end
  local id = C_Map.GetBestMapForUnit("player")
  local guard = 0
  while id and id ~= 0 and guard < 8 do
    local info = C_Map.GetMapInfo(id)
    if not info then break end
    if info.name then names[#names + 1] = info.name end
    id = info.parentMapID
    guard = guard + 1
  end
  return names
end

-- The zone in the data for where the player is, when the game reports a zone
-- name the data doesn't know (inside a cave or building it can report the
-- building's own name, e.g. "The Wailing Caverns"). Tries the subzone name
-- among all zones' subzones, then the player's map and the maps around it.
local function FindZone(sub)
  local maps = MapNames()
  local candidates = sub ~= "" and ZonesWithSubzone(sub)
  if candidates and #candidates == 1 then return candidates[1] end
  for _, name in ipairs(maps) do
    local key = Similar(DATA.zones, name)
    if key then
      if not candidates then return key end
      for _, z in ipairs(candidates) do
        if z == key then return key end
      end
    end
  end
  if candidates then return candidates[1] end
  for _, name in ipairs(maps) do
    local key = Similar(DATA.zones, name)
    if key then return key end
  end
end

-- A dungeon's whole music: its entries put together in one list, unless that
-- comes to more than DUNGEON_LIST_MAX tracks (then its parts stay separate).
-- The browse key ALL selects it. The entrance (the "" entry of a zone with a
-- "Dungeon" entry, and DATA.entrance subzones) is outside, so left out.
local ALL = "\001all"
local DUNGEON_LIST_MAX = 25
local combinedCache = {}

local function IsDungeon(zone)
  return (DATA.dungeons and DATA.dungeons[zone]) or (db and db.dungeons and db.dungeons[zone]) or false
end

local function Combined(zone)
  if not IsDungeon(zone) then return nil end
  local cached = combinedCache[zone]
  if cached ~= nil then return cached or nil end
  local zdata = DATA.zones[zone]
  if not zdata then return nil end
  local skip = {}
  if zdata.Dungeon then skip[""] = true end
  for _, sub in ipairs((DATA.entrance or {})[zone] or {}) do skip[sub] = true end
  local out = { day = {}, night = {}, intro = {} }
  local seen, unique, count = { day = {}, night = {}, intro = {} }, {}, 0
  local function add(list, key)
    for _, f in ipairs(list or {}) do
      if not seen[key][f] then seen[key][f] = true table.insert(out[key], f) end
      if not unique[f] then unique[f] = true count = count + 1 end
    end
  end
  local subs = {}
  for k in pairs(zdata) do subs[#subs + 1] = k end
  -- The main music first (the zone's own, then "Dungeon"), then the parts A-Z.
  local function rank(k) return k == "" and 0 or k == "Dungeon" and 1 or 2 end
  table.sort(subs, function(a, b)
    if rank(a) ~= rank(b) then return rank(a) < rank(b) end
    return a < b
  end)
  for _, sub in ipairs(subs) do
    local e = zdata[sub]
    if not skip[sub] and type(e) == "table" then
      add(e.day, "day") add(e.night, "night") add(e.intro, "intro")
      if e.inside then add(e.inside.day, "day") add(e.inside.night, "night") end
    end
  end
  if count == 0 or count > DUNGEON_LIST_MAX then
    combinedCache[zone] = false
    return nil
  end
  if #out.intro == 0 then out.intro = nil end
  combinedCache[zone] = out
  return out
end

-- Favorites: tracks the player starred, from any zone. Browsed like a zone
-- (browse key FAV, shown as "Favorites"); Shuffle there plays only them, at
-- any time of day, and doesn't follow area changes.
local FAV = "\001fav"
local STAR = "Interface\\AddOns\\Minstrel\\Media\\Star"

local function IsFavorite(fileID)
  for _, id in ipairs(db.favorites) do
    if id == fileID then return true end
  end
  return false
end

local function FavoritesEntry()
  local list = {}
  for _, id in ipairs(db.favorites) do
    -- A pack track (negative ID) whose pack isn't installed now: kept in the
    -- saved list, left out here until the pack is back.
    if id > 0 or DATA.files[id] then list[#list + 1] = id end
  end
  return { day = list, night = list, anyTime = true, label = "Favorites" }
end

-- Recently played: the last songs Minstrel played, newest first. Browsed like
-- Favorites (browse key RECENT); StartMusic keeps the list.
local RECENT, RECENT_MAX = "\001recent", 10
local RECENT_ICON = "Interface\\Icons\\INV_Misc_PocketWatch_01"

local function RecentEntry()
  local list = {}
  for _, id in ipairs(db.recent) do
    if id > 0 or DATA.files[id] then list[#list + 1] = id end
  end
  return { day = list, night = list, anyTime = true, label = "Recently played" }
end

-- Music packs ---------------------------------------------------------------
-- A pack is a separate addon (## RequiredDeps: Minstrel) that adds music of
-- its own: its files call Minstrel_AddPack once while loading. Each category
-- shows in the zone list under the pack's name and plays like a zone, at any
-- time of day. Pack tracks are files on disk, so each gets a negative ID made
-- from its path: the same every session (favorites and /minst rename keep
-- working) and never one of the game's file IDs, which are positive.
local PACK_KEY = "\001pack:"     -- browse key prefix: PACK_KEY .. pack .. "/" .. category
local packs = {}                 -- in load order: { name, categories = { { key, name, entry } } }
local packCategory = {}          -- browse key -> category

local function PathID(path)
  local h = 5381
  path = path:lower()
  for i = 1, #path do h = (h * 33 + path:byte(i)) % 2147483647 end
  return -(h + 1)
end

---@class MinstrelPackTrack
---@field path string    the file, e.g. "Interface\\AddOns\\MyPack\\Music\\song.ogg"
---@field title string   the name shown in Minstrel
---@field length number  seconds (WoW can't tell an addon how long a file is)

---@class MinstrelPackCategory
---@field name string                 shown in the zone list, e.g. "Night Elf"
---@field tracks MinstrelPackTrack[]

--- Adds a pack's music. Call once, while the pack loads.
---@param packName string                     heading in the zone list
---@param categories MinstrelPackCategory[]
function Minstrel_AddPack(packName, categories)
  if type(packName) ~= "string" or type(categories) ~= "table" then return end
  local pack = { name = packName, categories = {} }
  local skipped = 0
  for _, cat in ipairs(categories) do
    local ids = {}
    for _, t in ipairs(cat.tracks or {}) do
      if type(t.path) == "string" and type(t.title) == "string" and type(t.length) == "number" and t.length > 0 then
        local id = PathID(t.path)
        DATA.files[id], DATA.names[id], DATA.lengths[id] = t.path, t.title, t.length
        ids[#ids + 1] = id
      else
        skipped = skipped + 1
      end
    end
    if type(cat.name) == "string" and #ids > 0 then
      local key = PACK_KEY .. packName .. "/" .. cat.name
      local c = { key = key, name = cat.name,
        entry = { day = ids, night = ids, anyTime = true, label = cat.name } }
      pack.categories[#pack.categories + 1] = c
      packCategory[key] = c
    end
  end
  if #pack.categories > 0 then packs[#packs + 1] = pack end
  if skipped > 0 then
    Print(("%s: %d track(s) skipped (each needs a path, a title and a length)."):format(packName, skipped))
  end
end

-- Returns zoneName, subName, entry, usedSubzoneEntry, isBrowsing.
-- real = true ignores browsing and uses where the player is.
local function Lookup(real)
  local zone, sub
  local browsing = (not real) and browseZone ~= nil
  if browsing then
    zone, sub = browseZone, browseSub or ""
    if zone == FAV then return "Favorites", "", FavoritesEntry(), false, browsing end
    if zone == RECENT then return "Recently played", "", RecentEntry(), false, browsing end
    local cat = packCategory[zone]
    if cat then return cat.name, "", cat.entry, false, browsing end
  else
    zone, sub = GetZoneText() or "", GetSubZoneText() or ""
  end
  local zdata = DATA.zones[zone]
  -- The game's names don't always match the data exactly: inside a cave it can
  -- report the building's name ("The Wailing Caverns" for the area "Wailing
  -- Caverns"). If there's no exact match, compare names ignoring case, a
  -- leading "The", spaces and punctuation. (Checked: no two places in the data
  -- become the same name this way.)
  if not browsing then
    -- Event places (the Darkmoon Faire): their subzone counts as its own zone.
    local promoted = DATA.promote and sub ~= "" and Similar(DATA.promote, sub)
    if promoted and DATA.zones[promoted] then
      return promoted, "", DATA.zones[promoted][""], false, browsing
    end
    if not zdata then
      local key = Similar(DATA.zones, zone)
      if key then zone, zdata = key, DATA.zones[key] end
    end
    if not zdata then
      local key = FindZone(sub)
      if key then zone, zdata = key, DATA.zones[key] end
    end
    -- Subzones the game files under another zone: Dalaran's shops and districts
    -- are under Alterac Mountains, but Dalaran is its own zone here.
    local rd = DATA.redirect and DATA.redirect[zone]
    if rd and sub ~= "" and DATA.zones[rd.to] then
      local key = rd.subzones[sub] and sub or Similar(rd.subzones, sub)
      if key then zone, zdata, sub = rd.to, DATA.zones[rd.to], key end
    end
    if zdata and sub ~= "" and not zdata[sub] then
      sub = Similar(zdata, sub) or sub
    end
    if sub ~= "" and not (zdata and zdata[sub]) and DATA.rooms and not DATA.rooms[sub] then
      sub = Similar(DATA.rooms, sub) or sub
    end
  end
  -- A dungeon's whole music (browsed, or anywhere inside the instance: its
  -- rooms are too small to tell apart).
  if zdata and browsing and sub == ALL then
    return zone, ALL, Combined(zone) or zdata.Dungeon or zdata[""], false, browsing
  end
  if zdata and not browsing and IsInInstance() then
    if db and db.dungeons and not IsDungeon(zone) then
      db.dungeons[zone] = true            -- learnt: Forever's newer dungeons
      combinedCache[zone] = nil
    end
    local all = Combined(zone)
    if all then return zone, ALL, all, false, browsing end
    -- Too much music for one list: rooms with no entry of their own use the
    -- zone's "Dungeon" entry (old dungeons whose inside music differs from the
    -- entrance cave outside).
    if zdata.Dungeon and not (sub ~= "" and zdata[sub]) then
      return zone, sub, zdata.Dungeon, true, browsing
    end
  end
  -- Rooms of Forever's new dungeons, whose area isn't in the data: found by name.
  local rooms = DATA.rooms or {}
  local room = (sub ~= "" and rooms[sub]) or rooms[zone]
  if not zdata then
    if room then return zone, sub, room, sub ~= "" and rooms[sub] ~= nil, browsing end
    return zone, sub, nil, false, browsing
  end
  if sub ~= "" and not zdata[sub] and rooms[sub] then
    return zone, sub, rooms[sub], true, browsing
  end
  if sub ~= "" and zdata[sub] then
    local e = zdata[sub]
    -- Intro music belongs to the zone; show it in its subzones too.
    if not e.intro and zdata[""] and zdata[""].intro then
      e = { day = e.day, night = e.night, inside = e.inside, intro = zdata[""].intro, beta = e.beta }
    end
    return zone, sub, e, true, browsing
  end
  return zone, sub, zdata[""], false, browsing
end

local function SameList(a, b)
  if not a or not b or #a ~= #b then return false end
  for i = 1, #a do
    if a[i] ~= b[i] then return false end
  end
  return true
end

-- Builds the track list: headers and tracks, in order.
-- Name order with natural numbering: "Forest 2" before "Forest 10".
local function NaturalLess(a, b)
  local x, y = a:lower(), b:lower()
  local i, j = 1, 1
  while i <= #x and j <= #y do
    local nx = x:match("^%d+", i)
    local ny = y:match("^%d+", j)
    if nx and ny then
      local vx, vy = tonumber(nx), tonumber(ny)
      if vx ~= vy then return vx < vy end
      i, j = i + #nx, j + #ny
    else
      local cx, cy = x:sub(i, i), y:sub(j, j)
      if cx ~= cy then return cx < cy end
      i, j = i + 1, j + 1
    end
  end
  if #x - i ~= #y - j then return #x - i < #y - j end
  return a < b
end

-- Titles number tracks in Roman numerals ("Forest · IV"); sort by the number.
local ROMAN = { I = 1, V = 5, X = 10, L = 50 }
local function RomanKey(r, rest)
  local n, prev = 0, 0
  for i = #r, 1, -1 do
    local v = ROMAN[r:sub(i, i)]
    if v < prev then n = n - v else n = n + v; prev = v end
  end
  return " " .. n .. rest
end
local function SortKey(id)
  return (TrackName(id):gsub(" \194\183 ([IVXL]+)(%l?)%f[^%w]", RomanKey))
end

local function SortedTracks(tracks)
  local copy = {}
  for k, id in ipairs(tracks) do copy[k] = id end
  table.sort(copy, function(a, b)
    local na, nb = SortKey(a), SortKey(b)
    if na ~= nb then return NaturalLess(na, nb) end
    return a < b
  end)
  return copy
end

-- Day or night, from the file name ("mus_c_day_forest_1", "..._walk_night_2").
-- Built once. Many places list day and night files together in one set; the
-- tracks for the wrong time of day are left out of random play and the count.
local TIME_OF_DAY = {}
for id, name in pairs(DATA.files) do
  local n = "_" .. name:lower()
  if n:find("_night_", 1, true) then TIME_OF_DAY[id] = "night"
  elseif n:find("_day_", 1, true) then TIME_OF_DAY[id] = "day" end
end

local function BuildTrackItems(entry)
  local items = {}
  if not entry then return items end
  local day = IsDay()

  local function add(label, tracks, active)
    if not tracks or #tracks == 0 then return end
    -- Name order (1, 2, ... 10), except Favorites: the order they were starred.
    if not entry.anyTime then tracks = SortedTracks(tracks) end
    items[#items + 1] = { header = label .. " (" .. #tracks .. ")", active = active }
    local seen = {}
    for _, id in ipairs(tracks) do
      if TIME_OF_DAY[id] then seen[TIME_OF_DAY[id]] = true end
    end
    local mixed = seen.day and seen.night
    for _, id in ipairs(tracks) do
      items[#items + 1] = { fileID = id, section = label, active = active, anyTime = entry.anyTime,
        showTime = mixed and TIME_OF_DAY[id] ~= nil }
    end
  end

  local function addDayNight(prefix, d, n)
    if SameList(d, n) then
      add(prefix or "Tracks", d, true)
    else
      add(prefix and (prefix .. " - Day") or "Day", d, day)
      add(prefix and (prefix .. " - Night") or "Night", n, not day)
    end
  end

  if entry.inside then
    addDayNight("Outside", entry.day, entry.night)
    addDayNight("Inside", entry.inside.day, entry.inside.night)
  else
    addDayNight(entry.label, entry.day, entry.night)
  end
  add("Intro", entry.intro, false)

  -- "(now)" only means something when there's a Day and a Night list.
  local split = false
  for _, it in ipairs(items) do
    if it.header and it.header:find("Night", 1, true) then split = true break end
  end
  for _, it in ipairs(items) do
    if it.header then it.showNow = split and it.active end
  end
  return items
end

-- The tracks the game can be playing here right now: those in the current
-- time-of-day sections (not the intro), each counted once, without tracks
-- named for the other time of day (unless that would leave nothing).
local function Candidates(items)
  local list, seen = {}, {}
  local now = IsDay() and "day" or "night"
  for _, it in ipairs(items) do
    if it.fileID and it.active and not seen[it.fileID] then
      seen[it.fileID] = true
      list[#list + 1] = it
    end
  end
  local fits = {}
  for _, it in ipairs(list) do
    local tod = TIME_OF_DAY[it.fileID]
    if not tod or tod == now or it.anyTime then fits[#fits + 1] = it end
  end
  if #fits > 0 then list = fits end
  if #list == 0 then   -- only an intro here: use whatever there is
    for _, it in ipairs(items) do
      if it.fileID and not seen[it.fileID] then
        seen[it.fileID] = true
        list[#list + 1] = it
      end
    end
  end
  return list
end

-- Alphabetical, ignoring a leading "The " (The Barrens sorts under B).
local function SortName(k)
  return (k:gsub("^The ", "")):lower()
end

local function SortedKeys(t)
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b)
    local sa, sb = SortName(a), SortName(b)
    if sa ~= sb then return sa < sb end
    return a < b
  end)
  return keys
end

---------------------------------------------------------------------------
-- Playback (sample only)
---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Playback (owner-tested in Forever, Dec 2026): PlayMusic() REPLACES the zone
-- music and StopMusic() hands it back to the game. So Minstrel plays on the
-- Music channel like the game does: the volume is the game's Music volume, NPC
-- voices are left alone, and nothing has to be muted. PlayMusic is silent
-- while Music is switched off, so Play switches Music on in that case and
-- switches it back off when playback ends (db.musicOnByUs; also at logout and
-- /reload, and at the next login after a crash). PlayMusic loops a song, so
-- songs are timed with DATA.lengths.
---------------------------------------------------------------------------

local UpdateMuteButton          -- defined further down
ns.Share("UpdateMuteButton", function(v) UpdateMuteButton = v end)

local function GameMusicOn()
  return GetCVar("Sound_EnableMusic") ~= "0"
end

-- The player's Music volume. While Minstrel is fading, the game's setting is
-- part-way down, so this returns the volume the fade returns to.
local function MusicVolume()
  if db and db.fadeVolume then return db.fadeVolume end
  return tonumber(GetCVar("Sound_MusicVolume")) or 1
end

-- The same centre-screen message the game shows for its music key binding.
local function CenterMessage(text)
  if ActionStatus and ActionStatus.DisplayMessage then
    ActionStatus:DisplayMessage(text, true)
  elseif ActionStatus_DisplayMessage then
    ActionStatus_DisplayMessage(text, true)
  else
    UIErrorsFrame:AddMessage(text, 1, 0.82, 0)
  end
end

local expectMusic   -- the Music switch state Minstrel just set (to tell it from the player's own)
ns.Share("expectMusic", function(v) expectMusic = v end)

local function SetGameMusic(on, quiet)
  if GameMusicOn() == on then return end
  expectMusic = on
  ns.Set("expectMusic", expectMusic)
  SetCVar("Sound_EnableMusic", on and "1" or "0")
  if not quiet then CenterMessage(on and (MUSIC_ENABLED or "Music Enabled") or (MUSIC_DISABLED or "Music Disabled")) end
  if UpdateMuteButton then UpdateMuteButton() end
end

local nowPlaying   -- the song PlayMusic is playing (nil = the game's own music)
ns.Share("nowPlaying", function(v) nowPlaying = v end)
local nowStartedAt -- GetTime() when PlayMusic started it (for the progress bar)
ns.Share("nowStartedAt", function(v) nowStartedAt = v end)

-- Fades. WoW has no fade for PlayMusic, so Minstrel eases the game's Music
-- volume down, switches the song at the bottom, and eases it back up. The
-- player's volume is kept in db.fadeVolume meanwhile, so a /reload or crash
-- mid-fade puts it back (logout, and the next login).
local FADE_OUT, FADE_IN = 1.2, 2.0   -- seconds
-- After a switch the game itself crossfades for a few seconds: the old song keeps
-- playing, fading out, under the new one (measured from the owner's recording,
-- Dec 4: about 2.6 s). Fading back in at once brought the old song's tail back
-- up, so the volume stays down this long before the fade-in.
local FADE_HOLD = 3.0
local FADE_FLOOR = 0.01              -- bottom of a fade: inaudible, but not 0 (0 may stop the music)
local fader = CreateFrame("Frame")
local fadePhase                      -- nil, "out", "hold" or "in"
ns.Share("fadePhase", function(v) fadePhase = v end)
local fadeElapsed, fadeFrom = 0, 0
local fadePending                    -- the switch to make at the bottom (latest request wins)
local fadeSetValues = {}             -- volumes Minstrel set during this fade (to tell the player's own change apart)
local songEnded                      -- the song just played to its end: nothing to fade out
ns.Share("songEnded", function(v) songEnded = v end)
local noHold                         -- Music was off before this song: no old song to wait out

local function SetRawVolume(v)
  local text = string.format("%.3f", v)
  fadeSetValues[text] = true
  SetCVar("Sound_MusicVolume", text)
end

-- Smooth S-curve from 0 to 1.
local function Ease(p) return 0.5 - 0.5 * math.cos(math.min(1, p) * math.pi) end

-- End the fade now: make any pending switch and put the player's volume back.
local function FadeFinish()
  fader:SetScript("OnUpdate", nil)
  noHold = nil
  local pending = fadePending
  fadePhase, fadePending = nil, nil
  ns.Set("fadePhase", fadePhase)
  if pending then pending() end
  if db.fadeVolume then
    local v = db.fadeVolume
    db.fadeVolume = nil
    SetCVar("Sound_MusicVolume", v)
  end
  wipe(fadeSetValues)
end

local FADE_STEP = 1 / 30        -- volume steps per second: smooth, without a change every frame
local fadeLastStep = 0

local function FadeOnUpdate(_, elapsed)
  fadeElapsed = fadeElapsed + elapsed
  local length = (fadePhase == "out" and FADE_OUT) or (fadePhase == "hold" and FADE_HOLD) or FADE_IN
  if fadeElapsed < length and fadeElapsed - fadeLastStep < FADE_STEP then return end
  fadeLastStep = fadeElapsed
  local target = db.fadeVolume or 1
  if fadePhase == "out" then
    local p = fadeElapsed / FADE_OUT
    SetRawVolume(FADE_FLOOR + (fadeFrom - FADE_FLOOR) * (1 - Ease(p)))
    if p >= 1 then
      local pending = fadePending
      fadePending = nil
      if pending then pending() end
      -- Music switched off (playback ended where Minstrel had switched it on): no fade-in.
      if GetCVar("Sound_EnableMusic") == "0" then FadeFinish() return end
      fadePhase, fadeElapsed, fadeLastStep = noHold and "in" or "hold", 0, 0   -- let the game's own crossfade finish
      ns.Set("fadePhase", fadePhase)
      noHold = nil
    end
  elseif fadePhase == "hold" then
    if fadeElapsed >= FADE_HOLD then fadePhase, fadeElapsed, fadeLastStep = "in", 0, 0 ns.Set("fadePhase", fadePhase) end
  elseif fadePhase == "in" then
    local p = fadeElapsed / FADE_IN
    SetRawVolume(FADE_FLOOR + (target - FADE_FLOOR) * Ease(p))
    if p >= 1 then FadeFinish() end
  end
end

-- Make switch() (start or stop a song) with the music faded down, then fade back up.
local function FadeSwitch(switch)
  local current = tonumber(GetCVar("Sound_MusicVolume")) or 1
  if not fadePhase and not db.fadeVolume then
    if not songEnded and (current <= FADE_FLOOR or GetCVar("Sound_EnableMusic") == "0") then
      switch()                               -- nothing audible to fade
      return
    end
    db.fadeVolume = current
  end
  if fadePhase == "hold" then
    -- Already silent, waiting out the game's crossfade: switch now and wait again.
    fadePending = nil
    switch()
    fadeElapsed, fadeLastStep = 0, 0
    return
  end
  fadePending = switch
  if songEnded then
    -- The song ended on its own (PlayMusic would start it over): switch at once
    -- and only fade the next one in.
    songEnded = nil
    ns.Set("songEnded", songEnded)
    fadePhase, fadeElapsed = "out", FADE_OUT
    ns.Set("fadePhase", fadePhase)
    SetRawVolume(FADE_FLOOR)
  elseif fadePhase ~= "out" then
    -- Start (or turn a fade-in back) down from where the volume is now.
    fadeFrom = current
    fadeElapsed, fadeLastStep = 0, 0
    fadePhase = "out"
    ns.Set("fadePhase", fadePhase)
  end
  fader:SetScript("OnUpdate", FadeOnUpdate)
end

-- The player changed the Music volume mid-fade: finish now, at their volume.
local function FadeTakeVolume(v)
  if not fadePhase then return end
  db.fadeVolume = v
  FadeFinish()
end

-- Developer mode: one chat line whenever Minstrel starts or stops a song,
-- with the reason (set with Why() just before), to track down playback bugs.
local songReason
ns.Share("songReason", function(v) songReason = v end)
local function Why(reason) songReason = reason ns.Set("songReason", songReason) end
local function SongLog(what)
  local reason = songReason
  songReason = nil
  ns.Set("songReason", songReason)
  if not (db and db.dev) then return end
  print(GREEN .. "Minstrel|r |cffff9933[dev]|r " .. WHITE .. what .. "|r"
    .. (reason and ("  |cff999999(" .. reason .. ")|r") or ""))
end

-- Play a song in place of the zone music.
local function StartMusic(fileID)
  SongLog("Playing: " .. TrackName(fileID))
  -- Recently played: newest first, each song once, at most RECENT_MAX.
  local recent = db.recent
  for i = #recent, 1, -1 do
    if recent[i] == fileID then table.remove(recent, i) end
  end
  table.insert(recent, 1, fileID)
  for i = #recent, RECENT_MAX + 1, -1 do recent[i] = nil end
  nowPlaying, nowStartedAt = fileID, nil   -- started when PlayMusic runs, after the fade-out
  ns.Set("nowPlaying", nowPlaying) ns.Set("nowStartedAt", nowStartedAt)
  if not GameMusicOn() then
    -- Music was off, so nothing to fade from: switch it on silently, start the
    -- song and fade it in.
    db.musicOnByUs = true
    if not fadePhase then db.fadeVolume = MusicVolume() end
    SetRawVolume(FADE_FLOOR)
    SetGameMusic(true)
    songEnded = true
    ns.Set("songEnded", songEnded)
    noHold = true
  end
  FadeSwitch(function()
    PlayMusic(fileID < 0 and DATA.files[fileID] or fileID)   -- pack tracks play by path
    nowStartedAt = GetTime()
    ns.Set("nowStartedAt", nowStartedAt)
  end)
end

-- Give the music back to the game (and switch Music off again if Play switched it on).
local function EndMusic()
  local wasPlaying = nowPlaying
  if wasPlaying then SongLog("Stopped " .. TrackName(wasPlaying) .. "; the game's own music is back") else songReason = nil ns.Set("songReason", songReason) end
  nowPlaying, nowStartedAt = nil, nil
  ns.Set("nowPlaying", nowPlaying) ns.Set("nowStartedAt", nowStartedAt)
  local function switch()
    if wasPlaying or fadePhase then StopMusic() end
    if db.musicOnByUs then
      db.musicOnByUs = false
      SetGameMusic(false)
    end
  end
  if wasPlaying then
    FadeSwitch(switch)                   -- the game's music fades back in under it
  elseif fadePhase then
    fadePending = switch                 -- a song was about to start: cancel it
  else
    switch()
  end
end

local sampleTimer   -- ends a single track after its length (PlayMusic would loop it)

local function StopSample(keepMusic)
  if sampleTimer then sampleTimer:Cancel() sampleTimer = nil end
  if currentFile then
    currentFile = nil
    ns.Set("currentFile", currentFile)
    if not keepMusic then EndMusic() end
  end
end

local SampleEnded   -- defined with the UI (it refreshes the buttons)
ns.Share("SampleEnded", function(v) SampleEnded = v end)

local function PlaySample(fileID)
  StopSample(true)
  StartMusic(fileID)
  currentFile = fileID
  ns.Set("currentFile", currentFile)
  local len = DATA.lengths[fileID]
  if len then
    sampleTimer = C_Timer.NewTimer(len + 0.5, function()
      if currentFile == fileID then SampleEnded() end
    end)
  end
end

-- Handed to the files loaded after this one.
ns.ALL, ns.BuildTrackItems, ns.Candidates, ns.Combined = ALL, BuildTrackItems, Candidates, Combined
ns.DATA, ns.defaults, ns.EndMusic, ns.FadeFinish = DATA, defaults, EndMusic, FadeFinish
ns.fadeSetValues, ns.FadeTakeVolume, ns.FAV, ns.GameMusicOn = fadeSetValues, FadeTakeVolume, FAV, GameMusicOn
ns.GREEN, ns.HEIGHT, ns.IsDay, ns.IsFavorite = GREEN, HEIGHT, IsDay, IsFavorite
ns.LABEL_GREEN, ns.Lookup, ns.MusicVolume, ns.OnOff = LABEL_GREEN, Lookup, MusicVolume, OnOff
ns.packs, ns.PlaySample, ns.Print, ns.RECENT = packs, PlaySample, Print, RECENT
ns.RECENT_ICON, ns.SetGameMusic, ns.ShowHelp, ns.SortedKeys = RECENT_ICON, SetGameMusic, ShowHelp, SortedKeys
ns.SortName, ns.STAR, ns.StartMusic, ns.StopSample = SortName, STAR, StartMusic, StopSample
ns.TIME_OF_DAY, ns.TrackName, ns.WHITE, ns.Why = TIME_OF_DAY, TrackName, WHITE, Why
ns.WIDTH = WIDTH
