-- Minstrel: close the track or zone list when you click anywhere else on
-- screen, the way the game's own dropdown menus close.
--
-- Kept in its own file (owner's rule: new features stay out of Core.lua).
-- It only needs the frames Core.lua names: MinstrelList, MinstrelFrame and
-- MinstrelVolumePanel.

local watcher = CreateFrame("Frame")

local function Under(frame)
  return frame and frame:IsShown() and frame:IsMouseOver()
end

watcher:SetScript("OnEvent", function()
  local list = MinstrelList
  if not (list and list:IsShown()) then return end
  -- Clicks on the list itself, or on the player (whose buttons open and close
  -- the list themselves), are left to them.
  if Under(list) or Under(MinstrelFrame) or Under(MinstrelVolumePanel) then return end
  list:Hide()
end)

-- GLOBAL_MOUSE_DOWN fires for every mouse click, on the world or any window.
-- If this client doesn't have it, the list simply keeps closing as before
-- (Escape, or the button that opened it).
pcall(watcher.RegisterEvent, watcher, "GLOBAL_MOUSE_DOWN")
