-- Minstrel: the settings window and the minimap button.
-- Split out of Core.lua.

local _, ns = ...
local Backdrop, defaults, LABEL_GREEN, OnOff = ns.Backdrop, ns.defaults, ns.LABEL_GREEN, ns.OnOff
local PLAYER_ALPHA, Print, TrackName = ns.PLAYER_ALPHA, ns.Print, ns.TrackName
local CreateMinimapButton; ns.Share("CreateMinimapButton", function(v) CreateMinimapButton = v end)
local db; ns.Share("db", function(v) db = v end)
local frame; ns.Share("frame", function(v) frame = v end)
local lastKey; ns.Share("lastKey", function(v) lastKey = v end)
local nowPlaying; ns.Share("nowPlaying", function(v) nowPlaying = v end)
local ToggleSettings; ns.Share("ToggleSettings", function(v) ToggleSettings = v end)

---------------------------------------------------------------------------
-- Settings: one set of actions, used by both the settings window and the
-- /minst commands, so the two always agree.
---------------------------------------------------------------------------

local settings          -- the settings window (made the first time it opens)
local function UpdateSettings()
  if settings and settings:IsShown() then settings.refresh() end
end

local function SetWindowShown(v)
  db.shown = v
  frame:SetShown(v)
  Minstrel_Refresh()
  UpdateSettings()
end

local function SetLocked(v)
  db.locked = v
  Print(v and "Window locked." or "Window unlocked.")
  UpdateSettings()
end

local function ResetPosition()
  db.point = defaults.point
  frame:ClearAllPoints()
  frame:SetPoint(unpack(db.point))
end

local function SetHours(dayStart, nightStart)
  if dayStart > 23 or nightStart > 23 or dayStart < 0 or nightStart < 0 or dayStart == nightStart then
    Print("Hours must be 0 to 23, and different. Example: /minst day 6 18")
    return
  end
  db.dayStart, db.nightStart = dayStart, nightStart
  Minstrel_Refresh()
  UpdateSettings()
end

local function SetLoginHelp(v)
  db.loginHelp = v
  UpdateSettings()
end

local function SetDev(v)
  db.dev = v
  lastKey = nil
  ns.Set("lastKey", lastKey)
  Print("Developer mode " .. OnOff(v) .. "." .. (v and " Type /minst to see the developer commands." or ""))
  UpdateSettings()
end

-- Minimap button: the lute on the minimap's edge. Left-click shows or hides the
-- mini player, right-click opens the settings, drag it round the edge to move it.
local LUTE = "Interface\\AddOns\\Minstrel\\Media\\Lute"
local atan2 = math.atan2 or math.atan   -- WoW's Lua 5.1 has math.atan2
local minimapButton

local function PlaceMinimapButton()
  local angle = math.rad(db.minimapAngle or 225)
  local r = (Minimap:GetWidth() / 2) + 5
  minimapButton:ClearAllPoints()
  minimapButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

local function SetMinimapShown(v)
  db.minimapHide = not v
  if minimapButton then minimapButton:SetShown(v) end
  UpdateSettings()
end

CreateMinimapButton = function()
  if minimapButton or not Minimap then return end
  local b = CreateFrame("Button", "MinstrelMinimapButton", Minimap)
  minimapButton = b
  b:SetSize(31, 31)
  b:SetFrameStrata("MEDIUM")
  b:SetFrameLevel(8)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local bg = b:CreateTexture(nil, "BACKGROUND")
  bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  bg:SetSize(20, 20)
  bg:SetPoint("TOPLEFT", 7, -5)
  local icon = b:CreateTexture(nil, "ARTWORK")
  icon:SetTexture(LUTE)
  icon:SetSize(18, 18)
  icon:SetPoint("TOPLEFT", 6, -6)
  if b.CreateMaskTexture then   -- round the square icon to fit the ring
    local mask = b:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(icon)
    icon:AddMaskTexture(mask)
  end
  local border = b:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")

  b:SetScript("OnClick", function(_, button)
    if button == "RightButton" then ToggleSettings() else SetWindowShown(not db.shown) end
  end)
  b:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter()
      local scale = Minimap:GetEffectiveScale()
      local cx, cy = GetCursorPosition()
      db.minimapAngle = math.deg(atan2(cy / scale - my, cx / scale - mx))
      PlaceMinimapButton()
    end)
  end)
  b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  b:SetScript("OnEnter", function(self)
    -- Like other minimap buttons: below the button (above it in the lower half of
    -- the screen), growing away from the nearest screen edge.
    local x, y = self:GetCenter()
    local right = x and x > UIParent:GetWidth() / 2
    local top = y and y > UIParent:GetHeight() / 2
    GameTooltip:SetOwner(self, "ANCHOR_NONE")
    GameTooltip:SetPoint((top and "TOP" or "BOTTOM") .. (right and "RIGHT" or "LEFT"), self,
      (top and "BOTTOM" or "TOP") .. (right and "LEFT" or "RIGHT"))
    GameTooltip:SetText(LABEL_GREEN .. "Minstrel|r")
    if nowPlaying then GameTooltip:AddLine("Now playing: " .. TrackName(nowPlaying), 0.4, 0.8, 0.4) end
    GameTooltip:AddLine("Left-click: Show / hide player", 1, 1, 1)
    GameTooltip:AddLine("Drag: Move", 0.6, 0.6, 0.6)
    GameTooltip:AddLine("Right-click: Settings", 1, 1, 1)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)

  PlaceMinimapButton()
  b:SetShown(not db.minimapHide)
end
ns.Set("CreateMinimapButton", CreateMinimapButton)

local function CreateSettings()
  local f = CreateFrame("Frame", "MinstrelSettingsFrame", UIParent, "BackdropTemplate")
  f:SetSize(300, 330)
  f:SetPoint("CENTER")
  f:SetFrameStrata("DIALOG")
  Backdrop(f, 12, 0.92)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  tinsert(UISpecialFrames, "MinstrelSettingsFrame") -- Escape closes it

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOPLEFT", 14, -12)
  title:SetText(LABEL_GREEN .. "Minstrel|r  Settings")
  local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  close:SetSize(20, 20)
  close:SetPoint("TOPRIGHT", -6, -6)

  local refreshers = {}
  local y = -38

  local function Section(text)
    local h = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    h:SetPoint("TOPLEFT", 14, y)
    h:SetText(text)
    y = y - 18
  end

  local function Tip(owner, text)
    owner:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(text, 1, 1, 1, 1, true)
      GameTooltip:Show()
    end)
    owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end

  local function Check(label, tip, get, set)
    local cb = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    cb:SetSize(22, 22)
    cb:SetPoint("TOPLEFT", 18, y + 3)
    local t = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    t:SetText(label)
    cb:SetHitRectInsets(0, -(t:GetUnboundedStringWidth() + 4), 0, 0)  -- the label is clickable too
    cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
    Tip(cb, tip)
    refreshers[#refreshers + 1] = function() cb:SetChecked(get()) end
    y = y - 22
  end

  Section("Window")
  Check("Show the mini player", "Show or hide the small Minstrel window.\n/minst show",
    function() return db.shown end, SetWindowShown)
  Check("Show the minimap button", "The lute on the minimap: left-click shows or hides the player, right-click opens these settings.\n/minst minimap",
    function() return not db.minimapHide end, SetMinimapShown)
  Check("Lock its position", "Stop the window from being dragged.\n/minst lock",
    function() return db.locked end, SetLocked)
  local reset = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  reset:SetSize(120, 20)
  reset:SetPoint("TOPLEFT", 22, y - 2)
  reset:SetText("Reset position")
  reset:SetScript("OnClick", ResetPosition)
  Tip(reset, "Move the window back to the middle of the screen.\n/minst reset")
  y = y - 32

  -- Background opacity, 0-100%: only the dark backing, never the text or buttons.
  local function Opacity(label, tip, get, set, low, high)
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t:SetPoint("TOPLEFT", 22, y)
    local function Show(v) t:SetText(label .. ": " .. math.floor(v * 100 + 0.5) .. "%") end
    local sl = CreateFrame("Slider", nil, f, "BackdropTemplate")
    sl:SetOrientation("HORIZONTAL")
    sl:SetSize(200, 16)
    sl:SetPoint("TOPLEFT", 22, y - 14)
    sl:SetBackdrop({
      bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
      edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
      tile = true, tileSize = 8, edgeSize = 8,
      insets = { left = 6, right = 6, top = 3, bottom = 3 },
    })
    sl:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    sl:SetMinMaxValues(low or 0, high or 1)
    sl:SetValueStep(0.05)
    sl:SetObeyStepOnDrag(true)
    sl:SetScript("OnValueChanged", function(_, v)
      Show(v)
      set(v)
    end)
    Tip(sl, tip)
    refreshers[#refreshers + 1] = function()
      local v = get()
      sl:SetValue(v)
      Show(v)
    end
    y = y - 40
  end
  Opacity("Music player window opacity", "How see-through the player window's dark background is.",
    function() return db.playerAlpha or PLAYER_ALPHA end,
    function(v)
      db.playerAlpha = v
      frame:SetBackdropColor(0, 0, 0, v)
    end)
  Opacity("Lore window opacity", "How see-through the lore page's dark background is.",
    function() return Minstrel_Lore_GetAlpha and Minstrel_Lore_GetAlpha() or 0.85 end,
    function(v) if Minstrel_Lore_SetAlpha then Minstrel_Lore_SetAlpha(v) end end)
  -- Window size lives in Resize.lua; its corner grips set width and height.
  if Minstrel_Resize_GetScale then
    local low, high = Minstrel_Resize_Range()
    Opacity("Window size", "Make the player, its lists and the lore page bigger or smaller, text and buttons included. Drag a window's corner to change its width and height.",
      Minstrel_Resize_GetScale, Minstrel_Resize_SetScale, low, high)
  end

  Section("Lore")
  Check("Open lore in new places", "The lore page opens by itself under the player when you walk into a place for the first time each session. The book on the player opens it anytime.\n/minst lore - open or close the lore page\n/minst lore on/off",
    function() return not db.loreOff end, function(v) db.loreOff = not v end)
  Check("Parchment page", "Show the lore on old paper, like the quest log, instead of the dark background.",
    function() return Minstrel_Lore_GetParchment and Minstrel_Lore_GetParchment() end,
    function(v) if Minstrel_Lore_SetParchment then Minstrel_Lore_SetParchment(v) end end)
  y = y - 6

  Section("Chat")
  Check("Message in chat at login", "Two short tips in chat when you log in.\n/minst loginhelp",
    function() return db.loginHelp end, SetLoginHelp)
  -- Day/night hours (/minst day) and developer mode (/minst dev) are commands only.

  local foot = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  foot:SetPoint("BOTTOMLEFT", 14, 12)
  foot:SetPoint("BOTTOMRIGHT", -14, 12)
  foot:SetJustifyH("LEFT")
  foot:SetText("Every setting also works as a command, plus a few more. Type /minst for the list.")

  f:SetHeight(-y + 40)
  f.refresh = function() for _, r in ipairs(refreshers) do r() end end
  f:SetScript("OnShow", f.refresh)
  f:Hide()
  return f
end

ToggleSettings = function()
  settings = settings or CreateSettings()
  settings:SetShown(not settings:IsShown())
end
ns.Set("ToggleSettings", ToggleSettings)

-- Handed to the files loaded after this one.
ns.ResetPosition, ns.SetDev, ns.SetHours, ns.SetLocked = ResetPosition, SetDev, SetHours, SetLocked
ns.SetLoginHelp, ns.SetMinimapShown, ns.SetWindowShown = SetLoginHelp, SetMinimapShown, SetWindowShown
