-- Minstrel: the game events -- loading, zone changes, the Music switch.
-- Split out of Core.lua.

local ADDON, ns = ...
local ALL, Candidates, CreateUI, DATA = ns.ALL, ns.Candidates, ns.CreateUI, ns.DATA
local defaults, FadeFinish, fadeSetValues, FadeTakeVolume = ns.defaults, ns.FadeFinish, ns.fadeSetValues, ns.FadeTakeVolume
local GameMusicOn, GREEN, IsDay, Lookup = ns.GameMusicOn, ns.GREEN, ns.IsDay, ns.Lookup
local RadioStop, SetGameMusic, StopSample, TrackName = ns.RadioStop, ns.SetGameMusic, ns.StopSample, ns.TrackName
local UpdateDropdownText, UpdatePlayButton, WHITE, Why = ns.UpdateDropdownText, ns.UpdatePlayButton, ns.WHITE, ns.Why
local browseSub; ns.Share("browseSub", function(v) browseSub = v end)
local browseZone; ns.Share("browseZone", function(v) browseZone = v end)
local CreateMinimapButton; ns.Share("CreateMinimapButton", function(v) CreateMinimapButton = v end)
local currentFile; ns.Share("currentFile", function(v) currentFile = v end)
local db; ns.Share("db", function(v) db = v end)
local expectMusic; ns.Share("expectMusic", function(v) expectMusic = v end)
local fadePhase; ns.Share("fadePhase", function(v) fadePhase = v end)
local frame; ns.Share("frame", function(v) frame = v end)
local nowPlaying; ns.Share("nowPlaying", function(v) nowPlaying = v end)
local radioFile; ns.Share("radioFile", function(v) radioFile = v end)
local selectedFile; ns.Share("selectedFile", function(v) selectedFile = v end)
local shuffling; ns.Share("shuffling", function(v) shuffling = v end)
local trackItems; ns.Share("trackItems", function(v) trackItems = v end)
local UpdateMuteButton; ns.Share("UpdateMuteButton", function(v) UpdateMuteButton = v end)

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local DEV = "|cffff9933[dev]|r "

local function DevPrint(msg)
  print(GREEN .. "Minstrel|r " .. DEV .. WHITE .. msg .. "|r")
end

-- Developer mode: one chat line per area change, saying which music entry was used.
local lastKey
ns.Share("lastKey", function(v) lastKey = v end)
local function OnAreaChanged()
  Minstrel_Refresh()
  if not db.dev then return end
  local zone, sub, entry, fromSub = Lookup(true)
  local key = zone .. "|" .. sub
  if key == lastKey then return end
  lastKey = key
  ns.Set("lastKey", lastKey)
  local used = not entry and "|cffff5555no data|r" or (fromSub and "subzone entry" or "zone entry")
  local extra = (entry and entry.inside) and ", has Outside/Inside" or ""
  DevPrint(("%s > %s: %s%s"):format(zone, sub ~= "" and sub or "-", used, extra))
end

-- Everything useful for a bug report, in a few chat lines.
local function DevReport()
  local zone, sub, entry, fromSub = Lookup(true)
  local version = (C_AddOns and C_AddOns.GetAddOnMetadata(ADDON, "Version")) or "?"
  local gameVersion, build, _, interface = GetBuildInfo()
  local mapID = C_Map.GetBestMapForUnit("player")
  local h, m = GetGameTime()
  DevPrint(("Minstrel %s - game %s (%s), interface %s"):format(version, gameVersion or "?", build or "?", interface or "?"))
  DevPrint(("Zone: %q  Subzone: %q  Map ID: %s  Indoors: %s  Instance: %s"):format(zone, sub == ALL and (GetSubZoneText() or "") or sub,
    tostring(mapID), IsIndoors() and "yes" or "no", IsInInstance() and "yes" or "no"))
  DevPrint(("Music entry used: %s%s"):format(
    not entry and "none (no data for this place)" or (sub == ALL and "whole dungeon") or (fromSub and "subzone" or "zone"),
    (entry and entry.inside) and " (has Outside/Inside)" or ""))
  if entry and entry.beta then DevPrint("Unconfirmed (not shown to players): " .. entry.beta) end
  DevPrint(("Server time %02d:%02d - %s (day is %d:00 to %d:00)"):format(h, m, IsDay() and "day" or "night", db.dayStart, db.nightStart))
  if browseZone then
    DevPrint(("Window is browsing: %q / %q"):format(browseZone, browseSub or ""))
  end
  DevPrint(("Possible tracks now: %d"):format(#Candidates(trackItems)))
  DevPrint(("Shuffle: %s%s  (Music setting %s)"):format(shuffling and "on" or "off",
    radioFile and (", playing " .. (DATA.files[radioFile] or "?") .. " (" .. radioFile .. ")") or "",
    GetCVar("Sound_EnableMusic") == "0" and "off" or "on") .. (db.musicOnByUs and ", switched on by Minstrel" or ""))
  if selectedFile then
    DevPrint(("Selected: %s - %s (%d)"):format(TrackName(selectedFile), DATA.files[selectedFile] or "?", selectedFile))
  end
  if currentFile then
    DevPrint(("Playing sample: %s (%d)"):format(DATA.files[currentFile] or "?", currentFile))
  end
end

local lastMusicOn   -- the Music switch as last seen, to notice the player changing it

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(self, event, arg1, arg2)
  -- arg1 = isInitialLogin, arg2 = isReloadingUi: show on login and /reload,
  -- not on every loading screen. A second later, so it lands under the
  -- other addons' load messages, in the General chat tab (ChatFrame1).
  if event == "PLAYER_ENTERING_WORLD" and (arg1 or arg2) and db.loginHelp then
    C_Timer.After(1, function()
      local general = ChatFrame1 or DEFAULT_CHAT_FRAME
      general:AddMessage(GREEN .. "Minstrel:|r " .. WHITE .. "shows the music for where you are. Type /minst to see all settings and commands.|r")
      general:AddMessage(GREEN .. "Minstrel:|r " .. WHITE .. "click Play to shuffle this area's music and see each song's name, until you press Stop.|r")
    end)
  end
  if event == "CVAR_UPDATE" then
    -- Only the Music switch and Music volume matter; skip the rest.
    local name = arg1 and tostring(arg1):lower()
    if name and name ~= "sound_enablemusic" and name ~= "sound_musicvolume" then return end
    -- A volume change mid-fade that isn't one of the fade's own steps is the
    -- player's (Sound options): finish the fade at their volume.
    if fadePhase and name == "sound_musicvolume" then
      local v = tonumber(GetCVar("Sound_MusicVolume"))
      if v and not fadeSetValues[string.format("%.3f", v)] then
        FadeTakeVolume(v)
      else
        return                                   -- one of the fade's own steps: nothing to redraw
      end
    end
    local on = GameMusicOn()
    if on ~= lastMusicOn then
      lastMusicOn = on
      if expectMusic == on then
        expectMusic = nil                      -- Minstrel's own change
        ns.Set("expectMusic", expectMusic)
      elseif not on and (shuffling or currentFile) then
        -- The player switched Music off mid-song (key binding or Sound options):
        -- respect it and stop, instead of switching it back on for the next song.
        db.musicOnByUs = false
        Why("you switched the game's Music off")
        if shuffling then RadioStop() else StopSample() end
        UpdateDropdownText()
        UpdatePlayButton()
      end
    end
    UpdateMuteButton()
    return
  end
  if event == "PLAYER_LOGOUT" then
    -- Stop Minstrel's song so it can't outlive a /reload with nothing to stop it,
    -- and leave Music as the player had it.
    if fadePhase then FadeFinish() end   -- puts the player's volume back
    if nowPlaying then StopMusic() end
    if db.musicOnByUs then db.musicOnByUs = false SetGameMusic(false, true) end
    return
  end
  if event == "ADDON_LOADED" then
    if arg1 ~= ADDON then return end
    MinstrelDB = MinstrelDB or {}
    for k, v in pairs(defaults) do
      if MinstrelDB[k] == nil then MinstrelDB[k] = v end
    end
    db = MinstrelDB
    ns.Set("db", db)
    -- The game closed mid-fade (e.g. a crash): put the Music volume back.
    if db.fadeVolume then
      SetCVar("Sound_MusicVolume", db.fadeVolume)
      db.fadeVolume = nil
    end
    -- The game closed mid-song (e.g. a crash): put Music back as the player had it.
    if db.musicOnByUs then
      db.musicOnByUs = false
      SetGameMusic(false, true)
    end
    lastMusicOn = GameMusicOn()
    CreateUI()
    CreateMinimapButton()
    self:UnregisterEvent("ADDON_LOADED")
    self:RegisterEvent("PLAYER_ENTERING_WORLD")
    self:RegisterEvent("ZONE_CHANGED")
    self:RegisterEvent("ZONE_CHANGED_INDOORS")
    self:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    self:RegisterEvent("PLAYER_LOGOUT")   -- also fires on /reload
    self:RegisterEvent("CVAR_UPDATE")
    -- Day/night can flip without an area change. Skipped while the window is hidden
    -- and nothing is playing at random (nothing would change).
    C_Timer.NewTicker(60, function()
      if (frame and frame:IsShown()) or shuffling then Minstrel_Refresh() end
    end)
  else
    OnAreaChanged()
  end
end)

-- Handed to the files loaded after this one.
ns.DevReport = DevReport
