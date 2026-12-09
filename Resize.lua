-- Minstrel: resize the windows.
--
-- Drag a corner grip to change a window's shape:
--   * the music player's grip (bottom-right) sets the width of the player, and
--     the lore page beneath it follows;
--   * the lore page's grip, while it's open full-size, sets the width too, and
--     its height (how much text shows at once).
-- Right-click a grip to go back to the default shape.
--
-- Separately, "Window size" in settings scales everything together, like the
-- game's own UI scale: the player, its lists, the volume slider and the lore
-- page, text and buttons included.
--
-- Saved per account in MinstrelDB: width, loreHeight, uiScale. Kept in its own
-- file (owner's rule: new features stay out of Core.lua); it only needs the
-- frames Core.lua and LoreUI.lua name, plus Minstrel_Lore_Relayout.

local SCALE_MIN, SCALE_MAX = 0.6, 1.8   -- "Window size" range
local WIDTH_MIN, WIDTH_MAX = 260, 700   -- player and lore page width
local HEIGHT_MIN, HEIGHT_MAX = 70, 520  -- lore page height when open
local DEFAULT_WIDTH = 300               -- the player's width before any resizing (Core.lua's WIDTH)
local GRIP = 11                         -- grip size (small, so it stays clear of the mute button)
local GRIP_ART = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber"  -- the chat window's own grip
local SCALED = { "MinstrelFrame", "MinstrelList", "MinstrelVolumePanel", "MinstrelLorePage" }

local function DB() return MinstrelDB end

local function Scale()
  return (DB() and DB().uiScale) or 1
end

-- Pin the player by its top-left corner, so growing or scaling it keeps that
-- corner where it is on screen, and save that position. `scale` is the scale
-- about to be applied (or the current one).
local function PinTopLeft(scale)
  local player = MinstrelFrame
  local left, top = player:GetLeft(), player:GetTop()
  if not (left and top) then return end
  local old = player:GetScale()
  local x, y = left * old / scale, top * old / scale
  player:ClearAllPoints()
  player:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
  if DB() then DB().point = { "TOPLEFT", "UIParent", "BOTTOMLEFT", x, y } end
end

local function Relayout()
  if Minstrel_Lore_Relayout then Minstrel_Lore_Relayout() end
  if Minstrel_Refresh then Minstrel_Refresh() end   -- re-fit the track box hint to the new width
end

local function ApplyScale(scale)
  if not MinstrelFrame then return end
  PinTopLeft(scale)
  for _, name in ipairs(SCALED) do
    local f = _G[name]
    if f then f:SetScale(scale) end
  end
end

local function ApplyWidth()
  local width = DB() and DB().width
  if MinstrelFrame and width then MinstrelFrame:SetWidth(width) end
  Relayout()
end

-- For the "Window size" slider in settings (Core.lua).
function Minstrel_Resize_Range() return SCALE_MIN, SCALE_MAX end
function Minstrel_Resize_GetScale() return Scale() end
function Minstrel_Resize_SetScale(scale)
  scale = math.max(SCALE_MIN, math.min(SCALE_MAX, scale))
  if math.abs(scale - Scale()) < 0.001 then return end
  if DB() then DB().uiScale = (math.abs(scale - 1) < 0.001) and nil or scale end
  ApplyScale(scale)
end

-- One grip in the bottom-right corner of `owner`. While it's dragged, the
-- corner follows the cursor: always the width, and the height if `setHeight`.
local function MakeGrip(owner, setHeight)
  local grip = CreateFrame("Button", nil, owner)
  grip:SetSize(GRIP, GRIP)
  grip:SetPoint("BOTTOMRIGHT", -1, 1)
  grip:SetFrameLevel(owner:GetFrameLevel() + 20)
  grip:SetNormalTexture(GRIP_ART .. "-Up")
  grip:SetPushedTexture(GRIP_ART .. "-Down")
  grip:SetHighlightTexture(GRIP_ART .. "-Highlight")
  grip:RegisterForClicks("RightButtonUp")

  local dragging
  grip:SetScript("OnMouseDown", function(_, button)
    if button ~= "LeftButton" or (DB() and DB().locked) then return end
    PinTopLeft(MinstrelFrame:GetScale())   -- grow right and down, not from the middle
    dragging = true
  end)
  grip:SetScript("OnMouseUp", function() dragging = false end)
  grip:SetScript("OnClick", function()     -- right-click: back to the default shape
    if not DB() then return end
    DB().width, DB().loreHeight = nil, nil
    if MinstrelFrame then MinstrelFrame:SetWidth(DEFAULT_WIDTH) end
    Relayout()
  end)
  grip:SetScript("OnUpdate", function()
    if not dragging or not DB() then return end
    local left, top = owner:GetLeft(), owner:GetTop()
    if not (left and top) then return end
    local s = owner:GetEffectiveScale()
    local x, y = GetCursorPosition()
    x, y = x / s, y / s
    local width = math.floor(math.max(WIDTH_MIN, math.min(WIDTH_MAX, x - left)) + 0.5)
    local changed = width ~= DB().width
    DB().width = width
    MinstrelFrame:SetWidth(width)
    if setHeight then
      local height = math.floor(math.max(HEIGHT_MIN, math.min(HEIGHT_MAX, top - y)) + 0.5)
      changed = changed or height ~= DB().loreHeight
      DB().loreHeight = height
    end
    if changed then Relayout() end
  end)
  grip:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Drag to resize")
    GameTooltip:AddLine("Right-click to reset the shape", 1, 1, 1)
    GameTooltip:AddLine("Window size in settings makes everything bigger", 0.7, 0.7, 0.7)
    GameTooltip:Show()
  end)
  grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return grip
end

-- The windows are created at different times (the lore page only when it is
-- first needed), so a small watcher sizes them and fits grips as they appear.
local watcher = CreateFrame("Frame")
local done = {}
local playerGrip, pageGrip

local function PageGripShown()
  -- Only while the lore page is open full-size; minimized, the player's grip is enough.
  if pageGrip then pageGrip:SetShown(not (DB() and DB().loreMin)) end
end

watcher:SetScript("OnUpdate", function(self)
  if not DB() then return end
  local scale = Scale()
  for _, name in ipairs(SCALED) do
    local f = _G[name]
    if f and not done[name] then
      done[name] = true
      f:SetScale(scale)
      if name == "MinstrelFrame" then ApplyWidth() end
    end
  end
  if not playerGrip and MinstrelFrame then playerGrip = MakeGrip(MinstrelFrame, false) end
  if not pageGrip and MinstrelLorePage then
    pageGrip = MakeGrip(MinstrelLorePage, true)
    MinstrelLorePage:HookScript("OnSizeChanged", PageGripShown)
    MinstrelLorePage:HookScript("OnShow", PageGripShown)
    PageGripShown()
    Relayout()
  end
  if playerGrip and pageGrip and done.MinstrelList and done.MinstrelVolumePanel then
    self:SetScript("OnUpdate", nil)   -- everything is set up
  end
end)
