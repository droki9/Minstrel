-- Minstrel: the /minst slash commands.
-- Split out of Core.lua.

local _, ns = ...
local DevReport, OnOff, PlaySample, Print = ns.DevReport, ns.OnOff, ns.PlaySample, ns.Print
local RadioStop, ResetPosition, ReturnHere, SetDev = ns.RadioStop, ns.ResetPosition, ns.ReturnHere, ns.SetDev
local SetHours, SetLocked, SetLoginHelp, SetMinimapShown = ns.SetHours, ns.SetLocked, ns.SetLoginHelp, ns.SetMinimapShown
local SetWindowShown, ShowHelp, StopSample, TrackName = ns.SetWindowShown, ns.ShowHelp, ns.StopSample, ns.TrackName
local UpdateDropdownText, UpdatePlayButton, Why = ns.UpdateDropdownText, ns.UpdatePlayButton, ns.Why
local db; ns.Share("db", function(v) db = v end)
local frame; ns.Share("frame", function(v) frame = v end)
local shuffling; ns.Share("shuffling", function(v) shuffling = v end)
local ToggleSettings; ns.Share("ToggleSettings", function(v) ToggleSettings = v end)

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------

SLASH_MINSTREL1 = "/minst"
SLASH_MINSTREL2 = "/minstrel"
SlashCmdList.MINSTREL = function(msg)
  local cmd, rest = (msg or ""):match("^(%S*)%s*(.-)$")
  cmd = cmd:lower()
  if cmd == "" or cmd == "help" then
    ShowHelp()
  elseif cmd == "settings" or cmd == "config" or cmd == "options" then
    ToggleSettings()
  elseif cmd == "show" or cmd == "toggle" then
    SetWindowShown(not frame:IsShown())
  elseif cmd == "dev" then
    SetDev(not db.dev)
  -- Developer commands: only while developer mode is on.
  elseif (cmd == "where" or cmd == "play" or cmd == "stop" or cmd == "here") and not db.dev then
    Print("That's a developer command. Turn on developer mode with /minst dev.")
  elseif cmd == "here" then
    ReturnHere()
  elseif cmd == "lock" then
    SetLocked(not db.locked)
  elseif cmd == "minimap" then
    SetMinimapShown(db.minimapHide)
    Print("Minimap button " .. OnOff(not db.minimapHide) .. ".")
  elseif cmd == "loginhelp" then
    SetLoginHelp(not db.loginHelp)
    Print("Login message " .. OnOff(db.loginHelp) .. ".")
  elseif cmd == "stop" then
    Why("/minst stop")
    if shuffling then RadioStop() else StopSample() end
    UpdateDropdownText()
    UpdatePlayButton()
  elseif cmd == "play" then
    local id = tonumber(rest)
    if id then PlaySample(id) UpdatePlayButton() else Print("Usage: /minst play <fileID>") end
  elseif cmd == "day" then
    local a, b = rest:match("^(%d+)%s+(%d+)$")
    a, b = tonumber(a), tonumber(b)
    if a then
      SetHours(a, b)
      if db.dayStart == a and db.nightStart == b then
        Print(("Day music %d:00 to %d:00."):format(db.dayStart, db.nightStart))
      end
    else
      Print("Usage: /minst day <startHour> <nightHour>   (now " .. db.dayStart .. " " .. db.nightStart .. ")")
    end
  elseif cmd == "where" then
    DevReport()
  elseif cmd == "rename" then
    -- /minst rename <fileID> <new name>   (no name: back to the built-in one)
    local id, name = rest:match("^(%-?%d+)%s*(.-)%s*$")   -- pack tracks have negative IDs
    id = tonumber(id)
    if not id then
      Print("Usage: /minst rename <fileID> <new name>. Hover a track to see its file ID. Leave the name out to undo.")
    elseif name == "" then
      db.titles[id] = nil
      Print(("Track %d is back to its built-in name: %s"):format(id, TrackName(id)))
    else
      db.titles[id] = name
      Print(("Track %d is now called: %s"):format(id, name))
    end
    Minstrel_Refresh()
  elseif cmd == "reset" then
    ResetPosition()
  elseif cmd == "lore" then
    if Minstrel_Lore_Command then Minstrel_Lore_Command(rest) end
  else
    Print("Unknown command. Type /minst for help.")
  end
end
