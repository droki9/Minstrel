-- Minstrel: the player window -- its dropdown lists, random play ("radio"),
-- the buttons and the file tooltip. Split out of Core.lua; values it shares
-- with the other files come from Core (see "Values shared between files").

local _, ns = ...
local ALL, BuildTrackItems, Candidates, Combined = ns.ALL, ns.BuildTrackItems, ns.Candidates, ns.Combined
local DATA, EndMusic, FadeTakeVolume, FAV = ns.DATA, ns.EndMusic, ns.FadeTakeVolume, ns.FAV
local GameMusicOn, GREEN, HEIGHT, IsDay = ns.GameMusicOn, ns.GREEN, ns.HEIGHT, ns.IsDay
local IsFavorite, LABEL_GREEN, Lookup, MusicVolume = ns.IsFavorite, ns.LABEL_GREEN, ns.Lookup, ns.MusicVolume
local packs, PlaySample, RECENT, RECENT_ICON = ns.packs, ns.PlaySample, ns.RECENT, ns.RECENT_ICON
local SortedKeys, SortName, STAR, StartMusic = ns.SortedKeys, ns.SortName, ns.STAR, ns.StartMusic
local StopSample, TIME_OF_DAY, TrackName, Why = ns.StopSample, ns.TIME_OF_DAY, ns.TrackName, ns.Why
local WIDTH = ns.WIDTH
local browseSub; ns.Share("browseSub", function(v) browseSub = v end)
local browseZone; ns.Share("browseZone", function(v) browseZone = v end)
local currentFile; ns.Share("currentFile", function(v) currentFile = v end)
local db; ns.Share("db", function(v) db = v end)
local fadePhase; ns.Share("fadePhase", function(v) fadePhase = v end)
local nowPlaying; ns.Share("nowPlaying", function(v) nowPlaying = v end)
local nowStartedAt; ns.Share("nowStartedAt", function(v) nowStartedAt = v end)
local SampleEnded; ns.Share("SampleEnded", function(v) SampleEnded = v end)
local songEnded; ns.Share("songEnded", function(v) songEnded = v end)
local songReason; ns.Share("songReason", function(v) songReason = v end)
local UpdateMuteButton; ns.Share("UpdateMuteButton", function(v) UpdateMuteButton = v end)

local frame, dropdown, list, playButton, nextButton, hereButton, fileTip, muteButton, volumePanel
ns.Share("frame", function(v) frame = v end)
local selectedFile, selectedSection
ns.Share("selectedFile", function(v) selectedFile = v end)

---------------------------------------------------------------------------
-- UI
---------------------------------------------------------------------------

local ITEM_H = 16
local MAX_VISIBLE = 16
local LIST_FOOTER_H = 16   -- strip under a long list for "scroll for more"
local LIST_ARROW = 16      -- size of the back-to-top arrow at the top right of a scrolled list
local LIST_ARROW_ROOM = 20 -- how far the top row's text and star move left for it
local trackItems = {}   -- tracks for the area shown
ns.Share("trackItems", function(v) trackItems = v end, trackItems)
local listItems = {}    -- what the open list is showing
local listMode          -- "tracks" or "zones"
local listOffset = 0


-- Small box the width of the window, just above it, with the game file.
local TIP_DELAY = 0.5 -- seconds of hovering before the file tooltip appears
local tipTimer

local function HideFileTip()
  if tipTimer then
    tipTimer:Cancel()
    tipTimer = nil
  end
  fileTip:Hide()
end


-- The places whose music includes a track, from the data: fileID -> { name = 1 or 2 }.
-- A zone's own music counts as the zone (1); a subzone's music as the subzone (2),
-- unless its zone already plays the track: the desert theme belongs to
-- Blackfathom Deeps, not to all of Ashenvale. Built the first time it's needed.
local playsIn
local function PlacesFor(fileID)
  if not playsIn then
    playsIn = {}
    local function scan(t, found)
      for k, v in pairs(t) do
        if type(v) == "table" then
          scan(v, found)
        elseif type(k) == "number" and type(v) == "number" then
          found[v] = true
        end
      end
    end
    for zone, subs in pairs(DATA.zones) do
      local own = {}
      if type(subs[""]) == "table" then scan(subs[""], own) end
      for id in pairs(own) do
        playsIn[id] = playsIn[id] or {}
        playsIn[id][zone] = 1
      end
      for sub, entry in pairs(subs) do
        if sub ~= "" and type(entry) == "table" then
          local found = {}
          scan(entry, found)
          local name = sub == "Dungeon" and zone or sub   -- a dungeon's inside
          for id in pairs(found) do
            if not own[id] then
              playsIn[id] = playsIn[id] or {}
              playsIn[id][name] = playsIn[id][name] or 2
            end
          end
        end
      end
    end
  end
  return playsIn[fileID]
end

local PLACES_MAX = 6   -- zones named in the tooltip before "and N more"

local function ShowFileTip(fileID)
  HideFileTip()
  if not fileID then return end
  local raw = DATA.files[fileID] or "unknown file"
  if fileID < 0 then raw = raw:match("[^\\/]+$") or raw end   -- a pack's file: just its name
  local line = "|cffaaaaaaFile:|r " .. raw .. "  |cff888888(" .. fileID .. ")|r"
  if DATA.versions[fileID] == "new" then
    line = line .. "\n" .. GREEN .. "New in Forever|r"
  end
  -- Playing now: how far in ("1:12 / 2:31").
  local len = DATA.lengths[fileID]
  if len and nowPlaying == fileID and nowStartedAt then
    local at, total = math.floor(math.min(GetTime() - nowStartedAt, len)), math.floor(len + 0.5)
    line = line .. ("\n|cffaaaaaaPlaying:|r %d:%02d / %d:%02d"):format(math.floor(at / 60), at % 60, math.floor(total / 60), total % 60)
  end
  -- Where else the game plays it: shared music ("Desert" in Blackfathom Deeps)
  -- makes sense once you see it's the desert theme from Tanaris.
  local where = PlacesFor(fileID)
  if where then
    local shown, shownSub = frame and frame.shownZone, frame and frame.shownSub
    local names = {}
    for z in pairs(where) do
      if z ~= shown and z ~= shownSub then names[#names + 1] = z end
    end
    if #names > 0 then
      -- Zones first, then the subzones that play it.
      table.sort(names, function(a, b)
        if where[a] ~= where[b] then return where[a] < where[b] end
        return SortName(a) < SortName(b)
      end)
      local more = #names - PLACES_MAX
      if more > 1 then
        for i = #names, PLACES_MAX + 1, -1 do names[i] = nil end
      end
      local text = table.concat(names, ", ")
      if more > 1 then text = text .. " and " .. more .. " more" end
      local here = (shown and where[shown]) or (shownSub and where[shownSub])
      local label = here and "Also plays in:" or "Plays in:"
      -- First and in gold: where the music comes from is the interesting part.
      line = "|cffffd100" .. label .. "|r |cffffffff" .. text .. "|r\n" .. line
    end
  end
  fileTip.text:SetText(line)
  fileTip:SetHeight(math.max(18, fileTip.text:GetStringHeight() + 8))
  -- Appear after TIP_DELAY seconds; moving away first cancels it.
  tipTimer = C_Timer.NewTimer(TIP_DELAY, function()
    tipTimer = nil
    fileTip:GetScript("OnUpdate")(fileTip)  -- place it at the cursor before it shows
    fileTip:Show()
  end)
end

local ToggleSettings            -- the settings window; defined near the end
ns.Share("ToggleSettings", function(v) ToggleSettings = v end)
local CreateMinimapButton       -- defined with the settings
ns.Share("CreateMinimapButton", function(v) CreateMinimapButton = v end)

---------------------------------------------------------------------------
-- Random play (internally "radio"). The game never tells addons which zone
-- track it is playing, so Play with "Shuffle" plays the area's music itself and
-- shows it, until Stop. When a song's length has passed, the next random song
-- starts; moving to another area (or day turning to night) switches music.
---------------------------------------------------------------------------

local shuffling = false        -- random play is on (until Stop); not saved
ns.Share("shuffling", function(v) shuffling = v end, shuffling)
local radioFile                -- the song random play is playing
ns.Share("radioFile", function(v) radioFile = v end)
local radioPickedAt            -- "zone|subzone" where a track was picked by hand from the list

-- Where Shuffle plays from: nil = where the player is (follows them around),
-- or { zone, subzone } of the place it was started from (a browsed zone, or
-- Favorites). Only Play, the Shuffle row or picking a track sets it; browsing
-- other places never changes the music.
local radioSource

local function ViewSource()
  return browseZone and { browseZone, browseSub or "" } or nil
end

local function SameSource(a, b)
  if not a or not b then return a == b end
  return a[1] == b[1] and a[2] == b[2]
end

local function SourceLookup()
  if not radioSource then return Lookup(true) end
  local bz, bs = browseZone, browseSub
  browseZone, browseSub = radioSource[1], radioSource[2]
  ns.Set("browseZone", browseZone) ns.Set("browseSub", browseSub)
  local zone, sub, entry, fromSub = Lookup()
  browseZone, browseSub = bz, bs
  ns.Set("browseZone", browseZone) ns.Set("browseSub", browseSub)
  return zone, sub, entry, fromSub
end

-- The tracks random play picks from (its source).
local function RealCandidates()
  local _, _, entry = SourceLookup()
  return Candidates(BuildTrackItems(entry))
end

local function RealKey()
  if radioSource then return radioSource[1] .. "|" .. radioSource[2] end
  return (GetZoneText() or "") .. "|" .. (GetSubZoneText() or "")
end

local RadioNext                -- defined just below
local radioTimer               -- fires when the song has played to the end
local RADIO_GAP = 0.5          -- seconds after the end before the next song, so no tail is cut

local function CancelRadioTimer()
  if radioTimer then radioTimer:Cancel() radioTimer = nil end
end

local function RadioSongEnded(fileID)
  radioTimer = nil
  if not shuffling or radioFile ~= fileID then return end
  Why("the song ended")
  songEnded = true
  ns.Set("songEnded", songEnded)
  radioPickedAt = nil      -- a hand-picked track has had its turn
  RadioNext()
  songEnded = nil
  ns.Set("songEnded", songEnded)
  Minstrel_Refresh()
end

local function RadioPlay(fileID, section)
  StopSample(true)
  CancelRadioTimer()
  radioFile = fileID
  ns.Set("radioFile", radioFile)
  selectedFile, selectedSection = fileID, section
  ns.Set("selectedFile", selectedFile)
  StartMusic(fileID)
  local len = DATA.lengths[fileID]
  if len then
    radioTimer = C_Timer.NewTimer(len + RADIO_GAP, function() RadioSongEnded(fileID) end)
  end
end

-- A random track for where the player is (not the one playing now, if there's a choice).
RadioNext = function()
  local pool = RealCandidates()
  if #pool > 1 and radioFile then
    for i = #pool, 1, -1 do
      if pool[i].fileID == radioFile then table.remove(pool, i) end
    end
  end
  if #pool == 0 then
    if not songReason then Why("no music data here") end
    -- No music data here: the game plays its own music until there's something to play.
    CancelRadioTimer()
    radioFile = nil
    ns.Set("radioFile", radioFile)
    EndMusic()
    return
  end
  local pick = pool[math.random(#pool)]
  RadioPlay(pick.fileID, pick.section)
end

-- Keep the radio fitting the place and time: switch if its track can't play here now.
local function RadioCheck()
  if not shuffling then return end
  -- A track picked by hand keeps playing until you move to another area.
  if radioFile and radioPickedAt == RealKey() then return end
  radioPickedAt = nil
  for _, it in ipairs(RealCandidates()) do
    if it.fileID == radioFile then return end
  end
  Why("the song isn't in this place's list (area or time of day changed)")
  RadioNext()
end

-- Shuffle waits until you've stayed in a new area for a moment before it
-- changes the song, so crossing a subzone border (or clipping its edge)
-- doesn't cut a song for nothing. It still only changes the song if the
-- playing one isn't among the new area's tracks.
local AREA_SETTLE = 2.5   -- seconds
local checkedKey, settleTimer
local function ScheduleRadioCheck()
  if not shuffling then checkedKey = nil return end
  local key = RealKey()
  if key == checkedKey or radioSource then
    checkedKey = key
    RadioCheck()
    return
  end
  if settleTimer then settleTimer:Cancel() end
  settleTimer = C_Timer.NewTimer(AREA_SETTLE, function()
    settleTimer = nil
    if not shuffling or RealKey() ~= key then return end
    checkedKey = key
    RadioCheck()
    Minstrel_Refresh()
  end)
end

local function RadioStart()
  if not songReason then Why("Shuffle started") end
  shuffling = true
  ns.Set("shuffling", shuffling)
  radioSource = ViewSource()        -- play from what the window is showing
  checkedKey = RealKey()
  radioFile = nil
  ns.Set("radioFile", radioFile)
  StopSample(true)
  RadioNext()
end

local function RadioStop()
  if not songReason then Why("Stop") end
  shuffling = false
  ns.Set("shuffling", shuffling)
  radioSource = nil
  CancelRadioTimer()
  radioFile = nil
  ns.Set("radioFile", radioFile)
  selectedFile, selectedSection = nil, nil
  ns.Set("selectedFile", selectedFile)
  EndMusic()
end

-- A sample is playing and Play would stop it (not switch to another pick).
local function IsPlayingSelected()
  return currentFile ~= nil and (selectedFile == nil or selectedFile == currentFile)
end

local function PlayTipText()
  if shuffling then return "Stop\nRight-click: next song" end
  if IsPlayingSelected() then return "Stop" end
  if selectedFile then return "Play" end
  return "Shuffle this area's music the way the game picks it or select your favorite tracks. Autoplays until you press stop."
end

-- Play tooltip: the action, then what happens to the in-game music.
local function ShowPlayTip(owner)
  GameTooltip:SetOwner(owner, "ANCHOR_TOP")
  GameTooltip:SetText(PlayTipText(), nil, nil, nil, nil, true)
  GameTooltip:AddLine("Plays in place of the zone music. Stop button will revert to default zone music.", 0.8, 0.8, 0.8, true)
  if not GameMusicOn() and not db.musicOnByUs then
    GameTooltip:AddLine("Your Music is off: Play switches it on while Minstrel plays.", 0.8, 0.8, 0.8, true)
  end
  GameTooltip:Show()
end

local function UpdatePlayButton()
  if not playButton then return end
  local enabled = #trackItems > 0
  playButton:SetEnabled(enabled)
  local playing = shuffling or IsPlayingSelected()
  playButton.playIcon:SetShown(not playing)
  playButton.stopIcon:SetShown(playing)
  local a = enabled and 1 or 0.35
  playButton.playIcon:SetAlpha(a)
  playButton.stopIcon:SetAlpha(a)
  if nextButton then
    nextButton:SetEnabled(enabled)
    nextButton.tri:SetAlpha(a)
    nextButton.bar:SetAlpha(a)
  end
  if GameTooltip:IsOwned(playButton) then
    ShowPlayTip(playButton)
  end
end

-- Speaker button: shows the Music volume.
UpdateMuteButton = function()
  if not muteButton then return end
  -- The player switched Music off themselves: nothing left to undo.
  if not GameMusicOn() and db.musicOnByUs then db.musicOnByUs = false end
  -- The icon shows the Music volume: two waves, one wave, or a slash at 0.
  local v = MusicVolume()
  muteButton.slash:SetShown(v <= 0)
  muteButton.wave1:SetShown(v > 0)
  muteButton.wave2:SetShown(v > 0.5)
  local a = v <= 0 and 0.55 or 1
  muteButton.body:SetAlpha(a)
  muteButton.cone:SetAlpha(a)
  if volumePanel and volumePanel:IsShown() then volumePanel.refresh() end
  if GameTooltip:IsOwned(muteButton) then muteButton:GetScript("OnEnter")(muteButton) end
  if GameTooltip:IsOwned(playButton) then ShowPlayTip(playButton) end
end
ns.Set("UpdateMuteButton", UpdateMuteButton)

local function UpdateDropdownText()
  if #trackItems == 0 then
    dropdown.text:SetText(browseZone == FAV and "|cff888888No favorites yet: click the star next to a track|r"
      or browseZone == RECENT and "|cff888888Nothing played yet: songs you play will show here|r"
      or "|cff888888No music data for this area|r")
    dropdown.arrow:SetAlpha(0.35)
    return
  end
  dropdown.arrow:SetAlpha(1)
  -- The section label only matters when there's more than one section.
  local sections = 0
  for _, it in ipairs(trackItems) do
    if it.header then sections = sections + 1 end
  end
  if shuffling and radioFile and selectedFile == radioFile then
    dropdown.text:SetText(LABEL_GREEN .. "Now playing:|r  " .. TrackName(radioFile))
  elseif currentFile and selectedFile == currentFile then
    dropdown.text:SetText(LABEL_GREEN .. "Now playing:|r  " .. TrackName(currentFile))
  elseif selectedFile and sections <= 1 then
    dropdown.text:SetText(TrackName(selectedFile))
  elseif selectedFile then
    -- Show "Section: title" (label muted) if it fits, otherwise just the title.
    local full = "|cff999999" .. (selectedSection or "") .. ":|r  " .. TrackName(selectedFile)
    dropdown.text:SetText(full)
    local w = dropdown.text:GetWidth()
    if w > 0 and dropdown.text:GetUnboundedStringWidth() > w then
      dropdown.text:SetText(TrackName(selectedFile))
    end
  else
    -- Count every track the list offers (day, night and intro), not just the
    -- ones that fit the time of day: those are what you can pick from.
    local n, seen = 0, {}
    for _, it in ipairs(trackItems) do
      if it.fileID and not seen[it.fileID] then seen[it.fileID] = true n = n + 1 end
    end
    local what = browseZone == FAV and (n == 1 and "favorite" or "favorites") or (n == 1 and "track" or "tracks")
    -- The hint never scrolls: use the longest wording that fits the box
    -- (a narrow or resized player, or a three-digit count, needs a shorter one).
    local count = n .. " " .. what
    local hints = n == 1 and { count } or { "Click play or select from " .. count, "Play or pick from " .. count, count }
    local w = dropdown.text:GetWidth()
    for k, hint in ipairs(hints) do
      dropdown.text:SetText("|cffcccccc" .. hint .. "|r")
      if not (w and w > 0) or dropdown.text:GetUnboundedStringWidth() <= w or k == #hints then break end
    end
  end
end

local function ItemText(item)
  if item.header then
    if item.showNow then return "|cffffd100" .. item.header .. "  (now)|r" end
    return (item.active and "|cffffd100" or "|cffaaaaaa") .. item.header .. "|r"
  end
  if item.fileID then
    -- What's playing is shown in the dropdown box ("Now playing:"); the list
    -- just marks the selected track with its checkmark.
    -- Titles leave out Day/Night ("Forest · I"); a section with both kinds
    -- (Favorites, a few mixed sets) adds a dim word so the two stay apart.
    if item.showTime then
      return TrackName(item.fileID) .. "  |cff777777" .. TIME_OF_DAY[item.fileID] .. "|r"
    end
    return TrackName(item.fileID)
  end
  return item.label
end

-- Leading rows marked "pinned" (Favorites, Back) stay put; the rest scrolls.
local function PinnedCount()
  local n = 0
  while listItems[n + 1] and listItems[n + 1].pinned do n = n + 1 end
  return n
end

local function RenderList()
  local total = #listItems
  local visible = math.min(total, MAX_VISIBLE)
  local pinned = PinnedCount()
  listOffset = math.max(0, math.min(listOffset, total - visible))
  -- A long list gets a footer below the rows for "scroll for more", shown
  -- while there's more below.
  local scrolls = total > visible
  list:SetHeight(visible * ITEM_H + 12 + (scrolls and LIST_FOOTER_H or 0))
  -- A faint line under the pinned rows.
  list.divider:ClearAllPoints()
  if pinned > 0 and pinned < visible then
    list.divider:SetPoint("TOPLEFT", 10, -6 - pinned * ITEM_H)
    list.divider:SetPoint("TOPRIGHT", -10, -6 - pinned * ITEM_H)
    list.divider:Show()
  else
    list.divider:Hide()
  end
  -- The back-to-top arrow sits at the right end of the top row once the top
  -- has scrolled away; that row's text and star move left to make room.
  local showTop = scrolls and listOffset > 0
  list.top:SetShown(showTop)
  for i = 1, MAX_VISIBLE do
    local b = list.buttons[i]
    local item = listItems[(i <= pinned) and i or (i + listOffset)]
    if i <= visible and item then
      b.item = item
      b.text:SetText(ItemText(item))
      -- A star on the right of every track row: grey = not a favorite, gold = favorite.
      local room = (i == 1 and showTop) and LIST_ARROW_ROOM or 0
      b.star:SetPoint("RIGHT", -4 - room, 0)
      b.text:SetPoint("RIGHT", (item.fileID and -22 or -4) - room, 0)
      if item.fileID then
        local fav = IsFavorite(item.fileID)
        b.star.fav = fav
        b.star.tex:SetDesaturated(not fav)
        b.star.tex:SetAlpha(fav and 1 or 0.45)
        b.star:Show()
      else
        b.star:Hide()
      end
      if item.header then
        b.text:SetPoint("LEFT", 6, 0)
        b:Disable()
        b.check:Hide()
      else
        b.text:SetPoint("LEFT", 24, 0)
        b:Enable()
        if item.fileID then
          b.check:SetShown(item.fileID == selectedFile and item.section == selectedSection)
        else
          b.check:SetShown(item.checked == true)
        end
      end
      -- A row with its own icon (Favorites) shows it in the checkmark column.
      if item.icon then
        b.icon:SetTexture(item.icon)
        b.icon:SetAlpha(item.checked and 1 or 0.85)
        b.icon:Show()
        b.check:Hide()
      else
        b.icon:Hide()
      end
      b:Show()
    else
      b:Hide()
    end
  end
  list.more:SetShown(scrolls and listOffset < total - visible)
end

-- Star or unstar a track. Removing the song Shuffle is playing in Favorites
-- lets it finish rather than cutting it.
local function ToggleFavorite(fileID)
  local favs = db.favorites
  for i, id in ipairs(favs) do
    if id == fileID then
      table.remove(favs, i)
      if shuffling and radioFile == fileID and radioSource and radioSource[1] == FAV then radioPickedAt = RealKey() end
      Minstrel_Refresh()
      return
    end
  end
  favs[#favs + 1] = fileID
  Minstrel_Refresh()
end

local function OpenList(newItems, mode)
  listItems, listMode = newItems, mode
  if #listItems == 0 then list:Hide() return end
  -- Wide enough for the longest line (plus room for "(now)").
  local widest = 0
  for _, it in ipairs(listItems) do
    local text = it.header and (it.header .. "  (now)")
      or (it.fileID and ItemText(it))
      or it.label
    list.measure:SetText(text)
    widest = math.max(widest, list.measure:GetUnboundedStringWidth() + (it.header and 6 or 24) + (it.fileID and 20 or 0))
  end
  -- Lined up under the player (which can be resized, see Resize.lua), and only
  -- wider when a line needs it.
  list:SetWidth(math.min(math.max(frame:GetWidth() - 16, widest + 20), UIParent:GetWidth() - 20))
  -- Open with the checked line in view.
  listOffset = 0
  local pinned = PinnedCount()
  for i, it in ipairs(listItems) do
    local checked = it.checked or (it.fileID and it.fileID == selectedFile and it.section == selectedSection)
    if checked and i > pinned then
      listOffset = math.max(0, (i - pinned) - math.floor((MAX_VISIBLE - pinned) / 2))
      break
    end
  end
  RenderList()
  list:Show()
end

-- The track list, with "Shuffle" on top.
local function TrackListItems()
  if #trackItems == 0 then return trackItems end
  local n = #Candidates(trackItems)
  -- Shuffle only plays the tracks for the time of day; say so when that is
  -- fewer than the area has ("3 daytime tracks" while the list shows 6).
  local areaTotal, seen = 0, {}
  for _, it in ipairs(trackItems) do
    if it.fileID and it.active and not seen[it.fileID] then seen[it.fileID] = true areaTotal = areaTotal + 1 end
  end
  local kind = n < areaTotal and (IsDay() and " daytime" or " night") or " area"
  local items = {
    {
      label = "|cffffd100Shuffle|r  |cff999999(" .. n .. (browseZone == FAV and (n == 1 and " favorite)" or " favorites)")
        or browseZone == RECENT and (n == 1 and " recent track)" or " recent tracks)")
        or (kind .. (n == 1 and " track)" or " tracks)"))) .. "|r",
      checked = (shuffling and SameSource(radioSource, ViewSource())) or (not shuffling and selectedFile == nil),
      onClick = function()
        Why("Shuffle row in the list")
        if shuffling and SameSource(radioSource, ViewSource()) then
          RadioNext()                       -- already shuffling this list: next song
        elseif shuffling then
          radioSource = ViewSource()        -- shuffling elsewhere: shuffle this list instead
          checkedKey = RealKey()
          radioPickedAt = nil
          RadioNext()
        elseif currentFile then
          RadioStart()                      -- listening to one track: switch to random play
        else
          selectedFile, selectedSection = nil, nil
          ns.Set("selectedFile", selectedFile)
        end
        list:Hide()
        UpdateDropdownText()
        UpdatePlayButton()
      end,
    },
  }
  for _, it in ipairs(trackItems) do items[#items + 1] = it end
  return items
end

local function ToggleTrackList()
  if list:IsShown() and listMode == "tracks" then
    list:Hide()
    return
  end
  OpenList(TrackListItems(), "tracks")
end

-- Browsing ------------------------------------------------------------------

local OpenZoneList -- defined below

-- After choosing a place: picked from the open zone list, the list stays open
-- and switches to that place's tracks (no need to open it again). Chosen with
-- the list closed (title-bar star, return button), it stays closed.
local function ShowPicked()
  local fromList = list:IsShown() and listMode == "zones"
  list:Hide()
  Minstrel_Refresh()
  if fromList and #trackItems > 0 then OpenList(TrackListItems(), "tracks") end
end

local function Browse(zone, sub)
  local realZone, realSub = GetZoneText() or "", GetSubZoneText() or ""
  if zone == realZone and (sub == "" or sub == realSub) and (sub ~= "" or realSub == "" or not (DATA.zones[zone] or {})[realSub]) then
    browseZone, browseSub = nil, nil   -- that's where you are: just follow
    ns.Set("browseZone", browseZone) ns.Set("browseSub", browseSub)
  else
    browseZone, browseSub = zone, sub
    ns.Set("browseZone", browseZone) ns.Set("browseSub", browseSub)
  end
  ShowPicked()
end

local function ReturnHere()
  browseZone, browseSub = nil, nil
  ns.Set("browseZone", browseZone) ns.Set("browseSub", browseSub)
  ShowPicked()
end

-- One zone: "Whole zone" (its main music) first, then its subzones folded
-- under one row that opens and closes. Open by default only when what's
-- showing is one of this zone's subzones, so its checkmark is visible.
local function OpenAreaList(zone, expanded)
  local zdata = DATA.zones[zone] or {}
  local shownZone, shownSub = Lookup()
  local inSub = zone == shownZone and shownSub ~= "" and zdata[shownSub] ~= nil
  if expanded == nil then expanded = inSub end
  local items = {
    { label = "|cffaaaaaa< All zones|r", onClick = function() OpenZoneList(true) end },
    { header = zone },
  }
  local subs = {}
  for _, sub in ipairs(SortedKeys(zdata)) do
    if sub ~= "" then subs[#subs + 1] = sub end
  end
  local here = zone == shownZone
  if Combined(zone) then
    -- A dungeon is one list, with no subzones (its rooms are too small to
    -- split). Only a separate entrance outside the instance gets its own row.
    items[#items + 1] = {
      label = "Whole dungeon", checked = (here and shownSub == ALL),
      onClick = function() Browse(zone, ALL) end,
    }
    if zdata[""] and zdata.Dungeon then
      items[#items + 1] = {
        label = "Entrance", checked = (here and shownSub ~= ALL),
        onClick = function() Browse(zone, "") end,
      }
    end
    OpenList(items, "zones")
    return
  elseif zdata[""] then
    items[#items + 1] = {
      label = zdata.Dungeon and "Entrance" or "Whole zone", checked = (here and not inSub),
      onClick = function() Browse(zone, "") end,
    }
  end
  if #subs > 0 then
    -- With no "Whole zone" there's nothing to fold them under: list them plainly.
    local fold = zdata[""] ~= nil or Combined(zone) ~= nil
    if fold then
      items[#items + 1] = {
        label = (expanded and "|cffffd100- " or "|cffffd100+ ") .. "Subzones|r |cff999999(" .. #subs .. ")|r",
        onClick = function() OpenAreaList(zone, not expanded) end,
      }
    end
    if expanded or not fold then
      for _, sub in ipairs(subs) do
        items[#items + 1] = {
          label = (fold and "    " or "") .. sub, checked = (zone == shownZone and sub == shownSub),
          onClick = function() Browse(zone, sub) end,
        }
      end
    end
  end
  OpenList(items, "zones")
end

OpenZoneList = function(keepOpen)
  if list:IsShown() and listMode == "zones" and not keepOpen then
    list:Hide()
    return
  end
  local shownZone = Lookup()
  local items = {}
  -- Favorites always on the top row.
  local nFav = #db.favorites
  items[#items + 1] = {
    label = "|cffffd100Favorites|r |cff999999(" .. nFav .. ")|r",
    icon = STAR,
    checked = (browseZone == FAV),
    onClick = function() Browse(FAV, "") end,
    pinned = true,
  }
  items[#items + 1] = {
    label = "|cffffd100Recently played|r |cff999999(" .. #db.recent .. ")|r",
    icon = RECENT_ICON,
    checked = (browseZone == RECENT),
    onClick = function() Browse(RECENT, "") end,
    pinned = true,
  }
  if browseZone then
    items[#items + 1] = { label = GREEN .. "Back to where I am|r", onClick = ReturnHere, pinned = true }
  end
  -- Music packs, each under its own heading, before the zones.
  for _, pack in ipairs(packs) do
    items[#items + 1] = { header = pack.name }
    for _, cat in ipairs(pack.categories) do
      items[#items + 1] = {
        label = cat.name .. " |cff999999(" .. #cat.entry.day .. ")|r",
        checked = (browseZone == cat.key),
        onClick = function() Browse(cat.key, "") end,
      }
    end
  end
  items[#items + 1] = { header = "Zones" }
  for _, zone in ipairs(SortedKeys(DATA.zones)) do
    items[#items + 1] = {
      label = zone, checked = (zone == shownZone),
      onClick = function()
        -- A dungeon with no entrance outside is one list: play it straight away.
        local zd = DATA.zones[zone]
        if Combined(zone) and not (zd and zd.Dungeon) then
          Browse(zone, ALL)
        else
          OpenAreaList(zone)
        end
      end,
    }
  end
  OpenList(items, "zones")
end

-- Refresh -----------------------------------------------------------------

function Minstrel_Refresh()
  if not frame then return end
  local zone, sub, entry, fromSub, browsing = Lookup()

  -- One name: the subzone or cave when it has music of its own, else the zone.
  local zoneColor = browsing and "|cff66ccff" or "|cffffd100"
  local zoneName = zone ~= "" and zone or "Unknown zone"
  local shown = (fromSub and sub ~= "") and sub or zoneName
  -- Places with separate dungeon music (Wailing Caverns): the cave outside the
  -- instance is labelled as the entrance.
  local zd = DATA.zones[zone]
  if zd and zd.Dungeon and entry == zd[""] then
    shown = shown .. " (Entrance)"
  end
  frame.title:SetText(zoneColor .. shown .. "|r")
  -- Hover shows the full place: "Zone - Subzone".
  local full = zoneName
  if sub ~= "" and sub ~= ALL then
    full = full .. " - " .. sub .. ((fromSub or browsing) and "" or "  |cff888888(zone music)|r")
  end
  frame.fullTitle = full
  frame.shownZone, frame.shownSub = zone, sub   -- left out of "Also plays in"
  hereButton:SetShown(browsing)

  trackItems = BuildTrackItems(entry)
  ns.Set("trackItems", trackItems)

  ScheduleRadioCheck()
  -- During random play, the selection is the song playing.
  if shuffling and radioFile then
    for _, it in ipairs(trackItems) do
      if it.fileID == radioFile then selectedFile, selectedSection = it.fileID, it.section ns.Set("selectedFile", selectedFile) break end
    end
  end
  -- Keep a selection that's still in this list. Otherwise select nothing:
  -- the box shows how many tracks could be playing, not a guess.
  local keep = false
  for _, it in ipairs(trackItems) do
    if it.fileID and it.fileID == selectedFile and it.section == selectedSection then keep = true break end
  end
  -- The track playing stays selected even where it isn't in the list, so Stop still works.
  if not keep and not ((currentFile and currentFile == selectedFile) or (shuffling and radioFile and radioFile == selectedFile)) then
    selectedFile, selectedSection = nil, nil
    ns.Set("selectedFile", selectedFile)
  end

  UpdateDropdownText()
  UpdatePlayButton()
  UpdateMuteButton()
  if list:IsShown() then
    if listMode == "tracks" then listItems = TrackListItems() end
    RenderList()
  end
end

local function SaveLayout()
  local p, _, rp, x, y = frame:GetPoint()
  db.point = { p, "UIParent", rp, x, y }
end

-- Border tint: the bronze of the game's own window frames and minimap ring
-- (measured from a screenshot at about RGB 125, 95, 58). The border image is light
-- grey and gets multiplied by this, so it's a little brighter than the target.
local BORDER_COLOR = { 0.66, 0.50, 0.31 }

local PLAYER_ALPHA = 0.75   -- default background opacity of the player window (settings slider)

local function Backdrop(f, edge, alpha)
  f:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = edge,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
  })
  f:SetBackdropColor(0, 0, 0, alpha)
  f:SetBackdropBorderColor(unpack(BORDER_COLOR))
end

local GOLD_R, GOLD_G, GOLD_B = 1, 0.82, 0

-- A small gold icon drawn from a plain colour square: "right" and "down"
-- triangles (two corners pinched together) or a "square".
local function Glyph(parent, kind)
  local t = parent:CreateTexture(nil, "OVERLAY")
  t:SetColorTexture(GOLD_R, GOLD_G, GOLD_B)
  if kind == "right" then
    t:SetSize(8, 10)
    t:SetVertexOffset(UPPER_RIGHT_VERTEX, 0, -5)
    t:SetVertexOffset(LOWER_RIGHT_VERTEX, 0, 5)
  elseif kind == "down" then
    t:SetSize(10, 6)
    t:SetVertexOffset(LOWER_LEFT_VERTEX, 5, 0)
    t:SetVertexOffset(LOWER_RIGHT_VERTEX, -5, 0)
  else
    t:SetSize(8, 8)
  end
  t:SetPoint("CENTER", kind == "right" and 1 or 0, 0)
  return t
end

-- A small square button in the same dark box style as the dropdown.
local function IconBox(parent, size)
  local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
  b:SetSize(size, size)
  b:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 10,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
  })
  b:SetBackdropColor(0.1, 0.1, 0.1, 0.9)
  b:SetBackdropBorderColor(unpack(BORDER_COLOR))
  b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  local hl = b:GetHighlightTexture()
  hl:ClearAllPoints()
  hl:SetPoint("TOPLEFT", 3, -3)
  hl:SetPoint("BOTTOMRIGHT", -3, 3)
  return b
end

-- Scrolling text, like a music player: text that fits stays still; text that
-- doesn't waits a moment, then scrolls right to left in a loop with a gap.
-- Has the FontString calls the rest of the code uses (SetText, GetText,
-- GetWidth = the visible width, GetUnboundedStringWidth = the text's width).
local MARQUEE_SPEED = 20      -- UI units per second
local MARQUEE_PAUSE = 1.5     -- seconds to wait at the start of each loop
local MARQUEE_GAP = "      "  -- space between the end of the text and its next start

local function Marquee(parent, font)
  local m = {}
  local clip = CreateFrame("Frame", nil, parent)
  clip:SetClipsChildren(true)
  local fs = clip:CreateFontString(nil, "OVERLAY", font)
  fs:SetPoint("LEFT", clip, "LEFT", 0, 0)
  fs:SetWordWrap(false)
  fs:SetJustifyH("LEFT")
  local measure = clip:CreateFontString(nil, "OVERLAY", font)
  measure:Hide()
  local text, cycle, offset, wait = "", 0, 0, 0

  local function Scroll(_, elapsed)
    if wait > 0 then
      wait = wait - elapsed
      return
    end
    offset = offset + MARQUEE_SPEED * elapsed
    if offset >= cycle then
      offset, wait = 0, MARQUEE_PAUSE
    end
    fs:SetPoint("LEFT", clip, "LEFT", -offset, 0)
  end

  local function Layout()
    measure:SetText(text)
    local w = measure:GetUnboundedStringWidth()
    local room = clip:GetWidth()
    offset, wait = 0, MARQUEE_PAUSE
    fs:SetPoint("LEFT", clip, "LEFT", 0, 0)
    if room > 0 and w > room then
      measure:SetText(text .. MARQUEE_GAP)
      cycle = measure:GetUnboundedStringWidth()
      fs:SetText(text .. MARQUEE_GAP .. text)
      clip:SetScript("OnUpdate", Scroll)
    else
      fs:SetText(text)
      clip:SetScript("OnUpdate", nil)
    end
    if m.OnLayout then m.OnLayout(w) end
  end
  clip:SetScript("OnSizeChanged", Layout)

  function m:SetText(t)
    t = t or ""
    if t == text then return end
    text = t
    Layout()
  end
  function m:GetText() return text end
  function m:GetWidth() return clip:GetWidth() end
  function m:GetUnboundedStringWidth()
    measure:SetText(text)
    return measure:GetUnboundedStringWidth()
  end
  function m:SetPoint(...) clip:SetPoint(...) end
  function m:SetHeight(h) clip:SetHeight(h) end
  return m
end

-- A sample finished by itself: show Play again and bring the in-game music back.
SampleEnded = function()
  Why("the song ended")
  songEnded = true
  ns.Set("songEnded", songEnded)
  StopSample()
  songEnded = nil
  ns.Set("songEnded", songEnded)
  UpdateDropdownText()
  UpdatePlayButton()
  if list and list:IsShown() then RenderList() end
end
ns.Set("SampleEnded", SampleEnded)

-- Next button: random play -> another random song; a chosen track -> the next
-- track in the list (wrapping round), played; nothing chosen -> start random play.
local function NextTrack()
  Why("Next")
  if shuffling then
    RadioNext()
    return
  end
  if not selectedFile then
    RadioStart()
    return
  end
  local tracks, at = {}, nil
  for _, it in ipairs(trackItems) do
    if it.fileID then
      tracks[#tracks + 1] = it
      if not at and it.fileID == selectedFile and it.section == selectedSection then at = #tracks end
    end
  end
  if #tracks == 0 then return end
  local nxt = tracks[((at or 0) % #tracks) + 1]
  selectedFile, selectedSection = nxt.fileID, nxt.section
  ns.Set("selectedFile", selectedFile)
  PlaySample(selectedFile)
end

-- The Play/Stop button (outside CreateUI for the same 60-variable limit).
local function PressPlay(self, button)
  if button == "RightButton" then
    -- Next random song (starts random play if it isn't on).
    Why("right-click on Play")
    if shuffling then RadioNext() else RadioStart() end
    Minstrel_Refresh()
    if GameTooltip:IsOwned(self) then ShowPlayTip(self) end
    return
  end
  Why(shuffling and "Stop pressed" or IsPlayingSelected() and "Stop pressed" or "Play pressed")
  if shuffling then
    RadioStop()
  elseif IsPlayingSelected() then
    StopSample()
  elseif selectedFile then
    PlaySample(selectedFile)
  else
    RadioStart()
  end
  songReason = nil
  ns.Set("songReason", songReason)
  UpdateDropdownText()
  UpdatePlayButton()
  if list:IsShown() then RenderList() end
end

-- A row of the open list was clicked. Kept outside CreateUI on purpose: WoW's
-- Lua allows a function at most 60 outside variables, and CreateUI is close.
local function PickListItem(it)
  if not it then return end
  if it.onClick then
    it.onClick()
  elseif it.fileID then
    Why("picked from the list")
    if shuffling then
      radioSource = ViewSource()         -- Shuffle continues from this list
      checkedKey = RealKey()
      RadioPlay(it.fileID, it.section)   -- random play switches to the chosen track
      radioPickedAt = RealKey()
    elseif currentFile then
      -- A single track is playing: switch straight to the chosen one.
      selectedFile, selectedSection = it.fileID, it.section
      ns.Set("selectedFile", selectedFile)
      PlaySample(it.fileID)
    else
      selectedFile, selectedSection = it.fileID, it.section   -- nothing playing: just choose it
      ns.Set("selectedFile", selectedFile)
    end
    songReason = nil
    ns.Set("songReason", songReason)
    list:Hide()
    UpdateDropdownText()
    UpdatePlayButton()
  end
end

local function CreateUI()
  frame = CreateFrame("Frame", "MinstrelFrame", UIParent, "BackdropTemplate")
  ns.Set("frame", frame)
  frame:SetSize(WIDTH, HEIGHT)
  frame:SetPoint(unpack(db.point))
  Backdrop(frame, 12, db.playerAlpha or PLAYER_ALPHA)
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self)
    if not db.locked then self:StartMoving() end
  end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    SaveLayout()
  end)

  -- Top line: a muted green "Minstrel ·" label, then the place name.
  -- The addon's icon (the lute, as in the AddOns list), then the label.
  local icon = frame:CreateTexture(nil, "ARTWORK")
  icon:SetSize(18, 18)
  icon:SetPoint("LEFT", frame, "TOPLEFT", 8, -15)
  icon:SetTexture("Interface\\AddOns\\Minstrel\\Media\\Lute")   -- already cropped to the lute
  -- No "Minstrel" label: the title bar shows just the lute and the place name (owner, Dec 4).

  -- Small close X, lined up above the speaker button (same right edge and centre).
  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  close:SetSize(20, 20)
  close:SetPoint("TOPRIGHT", -9, -5)
  close:SetScript("OnClick", function()
    db.shown = false
    frame:Hide()
  end)

  -- Small gold cogwheel left of the X: opens the settings window. Uses the
  -- game's own gear icon (first one this client has), tinted the addon's gold.
  local cog = CreateFrame("Button", nil, frame)
  cog:SetSize(14, 14)
  cog:SetPoint("RIGHT", close, "LEFT", -6, 0)
  local gear = cog:CreateTexture(nil, "ARTWORK")
  gear:SetAllPoints()
  local atlasSet = false
  if C_Texture and C_Texture.GetAtlasInfo then
    for _, atlas in ipairs({ "OptionsIcon-Brown", "GM-icon-settings", "QuestLog-icon-setting" }) do
      if C_Texture.GetAtlasInfo(atlas) then gear:SetAtlas(atlas) atlasSet = true break end
    end
  end
  if not atlasSet then gear:SetTexture("Interface\\Buttons\\UI-OptionsButton") end
  gear:SetDesaturated(true)
  gear:SetVertexColor(GOLD_R, GOLD_G, GOLD_B)
  cog:SetScript("OnClick", function() ToggleSettings() end)
  cog:SetScript("OnEnter", function(self)
    gear:SetVertexColor(1, 1, 0.6)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Settings")
    GameTooltip:Show()
  end)
  cog:SetScript("OnLeave", function()
    gear:SetVertexColor(GOLD_R, GOLD_G, GOLD_B)
    GameTooltip:Hide()
  end)

  -- Gold book left of the cogwheel: opens and closes the lore page (LoreUI.lua).
  local book = CreateFrame("Button", nil, frame)
  book:SetSize(16, 16)
  book:SetPoint("RIGHT", cog, "LEFT", -5, 0)
  local bookIcon = book:CreateTexture(nil, "ARTWORK")
  bookIcon:SetAllPoints()
  if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("Campaign-QuestLog-LoreBook") then
    bookIcon:SetAtlas("Campaign-QuestLog-LoreBook")
  else
    bookIcon:SetTexture("Interface\\QuestFrame\\UI-QuestLog-BookIcon")
  end
  bookIcon:SetDesaturated(true)
  bookIcon:SetVertexColor(GOLD_R, GOLD_G, GOLD_B)
  book:SetScript("OnClick", function() if Minstrel_Lore_Toggle then Minstrel_Lore_Toggle() end end)
  book:SetScript("OnEnter", function(self)
    bookIcon:SetVertexColor(1, 1, 0.6)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Lore Info")
    GameTooltip:Show()
  end)
  book:SetScript("OnLeave", function()
    bookIcon:SetVertexColor(GOLD_R, GOLD_G, GOLD_B)
    GameTooltip:Hide()
  end)

  -- "Back to where I am" (only while browsing).
  hereButton = CreateFrame("Button", nil, frame)
  hereButton:SetSize(16, 16)
  hereButton:SetPoint("RIGHT", book, "LEFT", -2, 0)
  hereButton:SetNormalTexture("Interface\\Buttons\\UI-RefreshButton")
  hereButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  hereButton:SetScript("OnClick", ReturnHere)
  hereButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Back to where I am")
    GameTooltip:Show()
  end)
  hereButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
  hereButton:Hide()

  -- Zone name: click to browse other zones.
  local zoneButton = CreateFrame("Button", nil, frame)
  zoneButton:SetHeight(18)
  zoneButton:SetPoint("LEFT", icon, "RIGHT", 4, 0)
  zoneButton:SetPoint("RIGHT", hereButton, "LEFT", -2, 0)
  zoneButton:SetScript("OnClick", function() OpenZoneList() end)
  zoneButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(frame.fullTitle or "")
    GameTooltip:AddLine("Click to browse music from any zone", 1, 1, 1)
    if browseZone then GameTooltip:AddLine("Browsing. The return button goes back to where you are.", 1, 1, 1, true) end
    GameTooltip:Show()
  end)
  zoneButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

  frame.title = Marquee(zoneButton, "GameFontNormal")   -- scrolls when the name is too long
  frame.title:SetPoint("LEFT", 2, 0)
  frame.title:SetPoint("RIGHT", 0, 0)
  frame.title:SetHeight(18)
  -- Only the name itself is clickable; the empty space to its right still
  -- drags the window. (A name that scrolls fills the whole width.)
  frame.title.OnLayout = function(textWidth)
    local spare = zoneButton:GetWidth() - (textWidth + 2 + 4)
    zoneButton:SetHitRectInsets(0, math.max(0, spare), 0, 0)
  end
  zoneButton:SetScript("OnSizeChanged", function()
    frame.title.OnLayout(frame.title:GetUnboundedStringWidth())
  end)

  -- Play / Stop: a small dark box like the dropdown, with a gold icon drawn on it.
  -- Next: a gold triangle with a bar, right of Play.
  nextButton = IconBox(frame, 22)
  nextButton:SetPoint("BOTTOMRIGHT", -8, 8)
  nextButton.tri = Glyph(nextButton, "right")
  nextButton.tri:SetSize(7, 10)
  nextButton.tri:ClearAllPoints()
  nextButton.tri:SetPoint("CENTER", -1, 0)
  nextButton.bar = nextButton:CreateTexture(nil, "OVERLAY")
  nextButton.bar:SetColorTexture(GOLD_R, GOLD_G, GOLD_B)
  nextButton.bar:SetSize(2, 10)
  nextButton.bar:SetPoint("LEFT", nextButton.tri, "RIGHT", 0, 0)
  nextButton:SetScript("OnClick", function()
    NextTrack()
    UpdateDropdownText()
    UpdatePlayButton()
    if list:IsShown() then RenderList() end
  end)
  nextButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    if shuffling then
      GameTooltip:SetText("Next song")
    elseif selectedFile then
      GameTooltip:SetText("Next track")
      GameTooltip:AddLine("Plays the next track in the list.", 1, 1, 1, true)
    else
      GameTooltip:SetText("Next")
      GameTooltip:AddLine("Shuffles this area's music until you press Stop.", 1, 1, 1, true)
    end
    GameTooltip:Show()
  end)
  nextButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

  playButton = IconBox(frame, 22)
  playButton:SetPoint("RIGHT", nextButton, "LEFT", -4, 0)
  playButton.playIcon = Glyph(playButton, "right")
  playButton.stopIcon = Glyph(playButton, "square")
  playButton.stopIcon:Hide()
  playButton:SetScript("OnEnter", ShowPlayTip)
  playButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
  playButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  playButton:SetScript("OnClick", PressPlay)

  -- Track dropdown with the classic gold down-arrow button.
  dropdown = CreateFrame("Button", nil, frame, "BackdropTemplate")
  dropdown:SetHeight(22)
  dropdown:SetPoint("BOTTOMLEFT", 8, 8)

  -- Speaker button, at the right end: hover for the volume slider, click to mute.
  -- Button order, left to right: track box, Play, Next, speaker.
  muteButton = IconBox(frame, 22)
  muteButton:SetPoint("BOTTOMRIGHT", -8, 8)
  nextButton:ClearAllPoints()
  nextButton:SetPoint("RIGHT", muteButton, "LEFT", -4, 0)
  playButton:ClearAllPoints()
  playButton:SetPoint("RIGHT", nextButton, "LEFT", -4, 0)
  dropdown:SetPoint("RIGHT", playButton, "LEFT", -4, 0)
  -- Drawn in gold like the other icons: a small box plus a cone (a square with
  -- its left corners pinched), two sound waves when music is on, and a red
  -- slash (a thin square pushed into a diagonal) when it's off.
  local function Gold(layer, sub)
    local t = muteButton:CreateTexture(nil, layer or "OVERLAY", nil, sub)
    t:SetColorTexture(GOLD_R, GOLD_G, GOLD_B)
    return t
  end
  local body = Gold()
  body:SetSize(3, 5)
  body:SetPoint("CENTER", -5, 0)
  local cone = Gold()
  cone:SetSize(5, 10)
  cone:SetPoint("LEFT", body, "RIGHT", 0, 0)
  cone:SetVertexOffset(UPPER_LEFT_VERTEX, 0, -3)
  cone:SetVertexOffset(LOWER_LEFT_VERTEX, 0, 3)
  local wave1 = Gold()
  wave1:SetSize(1, 4)
  wave1:SetPoint("LEFT", cone, "RIGHT", 2, 0)
  local wave2 = Gold()
  wave2:SetSize(1, 8)
  wave2:SetPoint("LEFT", wave1, "RIGHT", 2, 0)
  local slash = muteButton:CreateTexture(nil, "OVERLAY", nil, 2)
  slash:SetColorTexture(0.9, 0.2, 0.2)
  slash:SetSize(14, 14)
  slash:SetPoint("CENTER", 0, 0)
  slash:SetVertexOffset(LOWER_RIGHT_VERTEX, -11, 0)   -- bottom edge: 3 px wide, at the left
  slash:SetVertexOffset(UPPER_LEFT_VERTEX, 11, 0)     -- top edge: 3 px wide, at the right
  muteButton.body, muteButton.cone, muteButton.slash = body, cone, slash
  muteButton.wave1, muteButton.wave2 = wave1, wave2
  -- Minstrel's volume, 0 to 1 in steps of 5%. Applied at once if something plays.
  -- The game's Music volume, 0 to 1 in steps of 5% (same setting as the
  -- Music slider in the game's Sound options).
  local function SetVolume(v)
    v = math.floor(math.max(0, math.min(1, v)) * 20 + 0.5) / 20
    if math.abs(v - MusicVolume()) < 0.001 then return end
    if fadePhase then FadeTakeVolume(v) UpdateMuteButton() return end
    SetCVar("Sound_MusicVolume", v)
    UpdateMuteButton()
  end

  -- Drops down while you hover the speaker: a small percentage box with the
  -- volume slider right under it (top = loud), both centred on the speaker.
  -- No box around them. Closes a moment after the mouse leaves.
  local vp = CreateFrame("Frame", "MinstrelVolumePanel", UIParent)
  volumePanel = vp
  vp:SetSize(34, 20 + 2 + 96)
  -- Below the speaker; but the track list opens below the window too, so while
  -- it's open the slider goes above the window instead (or beside it, if the
  -- window is at the top of the screen). Returns where it went.
  local function PlaceVolumePanel()
    vp:ClearAllPoints()
    if not list:IsShown() then
      vp:SetPoint("TOP", muteButton, "BOTTOM", 0, -2)
      return "below"
    end
    local top, screen = frame:GetTop(), UIParent:GetTop()
    if top and screen and top + vp:GetHeight() + 4 <= screen then
      vp:SetPoint("BOTTOM", muteButton, "TOP", 0, (top - muteButton:GetTop()) + 4)
      return "above"
    end
    vp:SetPoint("LEFT", muteButton, "RIGHT", 10, 0)
    return "beside"
  end
  vp:SetFrameStrata("FULLSCREEN_DIALOG")
  vp:EnableMouse(true)
  vp:Hide()
  tinsert(UISpecialFrames, "MinstrelVolumePanel")   -- Escape closes it
  local pctBox = CreateFrame("Frame", nil, vp, "BackdropTemplate")
  pctBox:SetSize(34, 20)
  pctBox:SetPoint("TOP", 0, 0)
  pctBox:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 10,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
  })
  pctBox:SetBackdropColor(0.1, 0.1, 0.1, 0.95)
  pctBox:SetBackdropBorderColor(unpack(BORDER_COLOR))
  vp.pct = pctBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  vp.pct:SetPoint("CENTER", 0, 0)
  local slider = CreateFrame("Slider", nil, vp, "BackdropTemplate")
  slider:SetOrientation("VERTICAL")
  slider:SetSize(16, 96)
  slider:SetPoint("TOP", pctBox, "BOTTOM", 0, -2)
  slider:SetBackdrop({
    bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
    edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
    tile = true, tileSize = 8, edgeSize = 8,
    insets = { left = 3, right = 3, top = 6, bottom = 6 },
  })
  slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Vertical")
  slider:GetThumbTexture():SetSize(32, 32)
  slider:SetMinMaxValues(0, 1)
  slider:SetValueStep(0.05)
  slider:SetObeyStepOnDrag(true)
  slider:SetScript("OnValueChanged", function(_, value) SetVolume(1 - value) end)
  slider:EnableMouseWheel(true)
  slider:SetScript("OnMouseWheel", function(_, delta) SetVolume(MusicVolume() + delta * 0.05) end)
  vp.refresh = function()
    local v = MusicVolume()
    vp.pct:SetText(("%d%%"):format(math.floor(v * 100 + 0.5)))
    if math.abs(slider:GetValue() - (1 - v)) > 0.001 then slider:SetValue(1 - v) end
  end
  vp:SetScript("OnShow", function(self) self.away = 0 self.refresh() end)
  vp:SetScript("OnUpdate", function(self, elapsed)
    if muteButton:IsMouseOver() or self:IsMouseOver()
      or (slider.IsDraggingThumb and slider:IsDraggingThumb()) then
      self.away = 0
    else
      self.away = self.away + elapsed
      if self.away > 0.4 then self:Hide() end
    end
  end)

  -- Click: mute Minstrel (volume to 0%), or back to the volume it had.
  muteButton:SetScript("OnClick", function()
    if MusicVolume() > 0 then
      db.unmuteVolume = MusicVolume()
      SetVolume(0)
    else
      SetVolume(db.unmuteVolume > 0 and db.unmuteVolume or 0.8)
    end
  end)
  muteButton:EnableMouseWheel(true)
  muteButton:SetScript("OnMouseWheel", function(_, delta) SetVolume(MusicVolume() + delta * 0.05) end)
  muteButton:SetScript("OnEnter", function(self)
    local at = PlaceVolumePanel()
    vp:Show()
    -- The tooltip goes where the slider isn't.
    GameTooltip:SetOwner(self, at == "above" and "ANCHOR_RIGHT" or "ANCHOR_TOP")
    GameTooltip:SetText(("Music volume: %d%%"):format(math.floor(MusicVolume() * 100 + 0.5)))
    GameTooltip:AddLine(MusicVolume() > 0 and "Click to mute" or "Click to unmute", 1, 1, 1, true)
    GameTooltip:AddLine("Mouse wheel: louder or quieter", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  muteButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
  dropdown:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 10,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
  })
  dropdown:SetBackdropColor(0.1, 0.1, 0.1, 0.9)
  dropdown:SetBackdropBorderColor(unpack(BORDER_COLOR))
  dropdown:SetScript("OnClick", ToggleTrackList)
  dropdown:SetScript("OnEnter", function(self)
    if selectedFile then
      ShowFileTip(selectedFile)
    else
      -- Nothing chosen yet: say what the box is for.
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText("Tracks")
      GameTooltip:AddLine("Click to see the music for this place and pick a track.", 1, 1, 1, true)
      GameTooltip:Show()
    end
  end)
  dropdown:SetScript("OnLeave", function() HideFileTip() GameTooltip:Hide() end)

  -- Progress of the song Minstrel is playing: a thin gold line along the bottom
  -- of the track box that fills as the song goes. Shows only while Minstrel
  -- plays (the game never says where its own music is).
  local barBack = dropdown:CreateTexture(nil, "OVERLAY")
  barBack:SetColorTexture(GOLD_R, GOLD_G, GOLD_B, 0.15)
  barBack:SetPoint("BOTTOMLEFT", 4, 3)
  barBack:SetPoint("BOTTOMRIGHT", -4, 3)
  barBack:SetHeight(2)
  local barFill = dropdown:CreateTexture(nil, "OVERLAY", nil, 1)
  barFill:SetColorTexture(GOLD_R, GOLD_G, GOLD_B, 0.85)
  barFill:SetPoint("BOTTOMLEFT", barBack)
  barFill:SetHeight(2)
  local barWait = 0
  dropdown:SetScript("OnUpdate", function(_, elapsed)
    barWait = barWait - elapsed
    if barWait > 0 then return end
    barWait = 0.2
    local len = nowPlaying and DATA.lengths[nowPlaying]
    if not len then
      barBack:Hide()
      barFill:Hide()
      return
    end
    -- Empty until the old song has faded out and this one starts.
    local part = nowStartedAt and math.min((GetTime() - nowStartedAt) / len, 1) or 0
    barBack:Show()
    barFill:SetShown(part > 0)
    barFill:SetWidth(math.max(barBack:GetWidth() * part, 0.01))
  end)

  -- Gold down arrow, drawn the same way as the play icon.
  dropdown.arrow = Glyph(dropdown, "down")
  dropdown.arrow:ClearAllPoints()
  dropdown.arrow:SetPoint("RIGHT", -8, 0)

  dropdown.text = Marquee(dropdown, "GameFontHighlightSmall")   -- scrolls when the track is too long
  dropdown.text:SetPoint("LEFT", 8, 0)
  dropdown.text:SetPoint("RIGHT", dropdown.arrow, "LEFT", -6, 0)
  dropdown.text:SetHeight(16)

  -- File tip: same width as the window; it opens at the mouse cursor and
  -- follows it while you hover.
  fileTip = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  fileTip:SetFrameStrata("TOOLTIP")
  fileTip:SetWidth(WIDTH)
  fileTip:SetClampedToScreen(true)
  fileTip:SetScript("OnUpdate", function(self)
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    self:ClearAllPoints()
    self:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x / scale + 14, y / scale + 14)
  end)
  Backdrop(fileTip, 10, 0.9)
  fileTip.text = fileTip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fileTip.text:SetPoint("TOPLEFT", 8, -4)
  fileTip.text:SetPoint("RIGHT", -8, 0)
  fileTip.text:SetJustifyH("LEFT")
  fileTip.text:SetWordWrap(true)
  fileTip:Hide()

  -- The list that drops down below the window (tracks or zones).
  list = CreateFrame("Frame", "MinstrelList", UIParent, "BackdropTemplate")
  list:SetFrameStrata("FULLSCREEN_DIALOG")
  list:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 8, 0)
  Backdrop(list, 12, 0.95)
  list:EnableMouse(true)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, delta)
    listOffset = listOffset - delta * 3
    RenderList()
  end)
  list:Hide()
  tinsert(UISpecialFrames, "MinstrelList") -- Escape closes it

  list.buttons = {}
  for i = 1, MAX_VISIBLE do
    local b = CreateFrame("Button", nil, list)
    b:SetHeight(ITEM_H)
    b:SetPoint("TOPLEFT", 4, -6 - (i - 1) * ITEM_H)
    b:SetPoint("RIGHT", -4, 0)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("RIGHT", -4, 0)
    b.text:SetJustifyH("LEFT")
    b.text:SetWordWrap(false)
    b.check = b:CreateTexture(nil, "OVERLAY")
    b.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    b.check:SetSize(16, 16)
    b.check:SetPoint("LEFT", 4, 0)
    b.icon = b:CreateTexture(nil, "OVERLAY")
    b.icon:SetSize(14, 14)
    b.icon:SetPoint("LEFT", 5, 0)
    b.icon:Hide()
    b:SetScript("OnClick", function(self) PickListItem(self.item) end)
    b:SetScript("OnEnter", function(self)
      if self.item and self.item.fileID then ShowFileTip(self.item.fileID) end
    end)
    b:SetScript("OnLeave", HideFileTip)
    -- The favorite star (its own button, so clicking it doesn't pick the track).
    local star = CreateFrame("Button", nil, b)
    star:SetSize(14, 14)
    star:SetPoint("RIGHT", -4, 0)
    star.tex = star:CreateTexture(nil, "ARTWORK")
    star.tex:SetAllPoints()
    star.tex:SetTexture(STAR)
    star:SetScript("OnClick", function(self)
      local it = b.item
      if it and it.fileID then ToggleFavorite(it.fileID) end
    end)
    star:SetScript("OnEnter", function(self)
      self.tex:SetAlpha(1)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(self.fav and "Remove from Favorites" or "Add to Favorites", 1, 1, 1)
      GameTooltip:Show()
    end)
    star:SetScript("OnLeave", function(self)
      self.tex:SetAlpha(self.fav and 1 or 0.45)
      GameTooltip:Hide()
    end)
    star:Hide()
    b.star = star
    list.buttons[i] = b
  end
  list.divider = list:CreateTexture(nil, "ARTWORK")
  list.divider:SetHeight(1)
  list.divider:SetColorTexture(GOLD_R, GOLD_G, GOLD_B, 0.3)
  list.divider:Hide()
  list.measure = list:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  list.measure:Hide()
  list.more = list:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  list.more:SetText("scroll for more")
  list.more:SetPoint("BOTTOMRIGHT", -10, 6)
  -- Back to the top of a long list: at the right end of the top row, shown
  -- once the list has scrolled (see RenderList).
  local top = CreateFrame("Button", nil, list)
  top:SetSize(LIST_ARROW, LIST_ARROW)
  top:SetPoint("TOPRIGHT", -6, -6)
  top:SetFrameLevel(list:GetFrameLevel() + 5)   -- above the row buttons
  top:SetNormalTexture("Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up")
  top:SetPushedTexture("Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Down")
  top:SetHighlightTexture("Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Highlight", "ADD")
  top:SetScript("OnClick", function()
    listOffset = 0
    RenderList()
  end)
  top:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Back to the top", 1, 1, 1)
    GameTooltip:Show()
  end)
  top:SetScript("OnLeave", function() GameTooltip:Hide() end)
  top:Hide()
  list.top = top

  frame:SetScript("OnHide", function() list:Hide() HideFileTip() volumePanel:Hide() end)
  frame:SetShown(db.shown)
end

-- Handed to the files loaded after this one.
ns.Backdrop, ns.CreateUI, ns.PLAYER_ALPHA, ns.RadioStop = Backdrop, CreateUI, PLAYER_ALPHA, RadioStop
ns.ReturnHere, ns.UpdateDropdownText, ns.UpdatePlayButton = ReturnHere, UpdateDropdownText, UpdatePlayButton
