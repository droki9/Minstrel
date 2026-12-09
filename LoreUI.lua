-- Minstrel: the lore page.
-- Walk into a place that has lore (Lore.lua) and a short card opens under the
-- player and scrolls slowly through its text, like a loading-screen tip. It
-- stays until you close or minimize it. The arrows step back through the last
-- few places you've been; the place you're in is always the first one. The
-- book button on the player opens and closes it. Kept in its own file, apart
-- from Core.lua, which is near Lua's limits on locals and upvalues.

local LORE = Minstrel_Lore or {}

local PAGE_H        = 150   -- height of the open page (the width follows the player window)
local MIN_H         = 30    -- height when minimized: just the header
local PAD           = 12    -- inner margin
local HEADER_H      = 40    -- room for the place name and the "Lore" / "Did you know?" label
local BUTTON        = 20    -- size of the header buttons
local HISTORY_MAX   = 5     -- places you can step back through
local SCROLL_SPEED  = 8     -- auto-scroll's overall pace, in UI units per second
local GLIDE_TIME    = 0.5   -- seconds each line takes to glide up (it rests in between)
local BODY_SPACING  = 2     -- extra space between lines of the card's text
local START_DELAY   = 4     -- seconds to read the first lines before scrolling
local WHEEL_STEP    = 20    -- UI units per mouse-wheel notch
local CHECK_DELAY   = 1.0   -- zone events come in bursts: look once they've settled
local LOGIN_DELAY   = 5     -- after logging in, let the screen settle first
local CONTINENT_MAP = (Enum and Enum.UIMapType and Enum.UIMapType.Continent) or 2

local GOLD = "|cffffd100"
local GREY = "|cff999999"

local seen = {}             -- places that have opened the page by themselves this session
local history = {}          -- { place, card }, the place you're in first
local view = 1              -- which history entry the page shows
local userClosed            -- closed with the X or the book: don't pop up again this session
local lastContinent, lastPlace

---------------------------------------------------------------------------
-- Choosing a card
---------------------------------------------------------------------------

-- Lore for a place name: name to show, cards. A string entry points at
-- another place ("Northshire Valley" -> "Northshire Abbey").
local function Resolve(name)
  local cards = name and LORE[name]
  if type(cards) == "string" then
    name, cards = cards, LORE[cards]
  end
  if type(cards) == "table" and #cards > 0 then return name, cards end
end

-- The next card for a place, taking turns across sessions.
local function NextCard(place, cards)
  local db = MinstrelDB
  if not db then return cards[1] end
  db.loreNext = db.loreNext or {}
  local i = db.loreNext[place] or 1
  if i > #cards then i = 1 end
  db.loreNext[place] = i % #cards + 1
  return cards[i]
end

local function Continent()
  if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetMapInfo) then return end
  local id = C_Map.GetBestMapForUnit("player")
  for _ = 1, 10 do   -- walk up the map chain: subzone map, zone, continent
    local info = id and C_Map.GetMapInfo(id)
    if not info then return end
    if info.mapType == CONTINENT_MAP then return info.name end
    id = info.parentMapID
  end
end

-- Put a place at the front of the history (moving it if it's already there,
-- with the card it had), and keep the last few.
local function Remember(place, cards)
  for i, entry in ipairs(history) do
    if entry.place == place then
      table.remove(history, i)
      table.insert(history, 1, entry)
      return entry
    end
  end
  local entry = { place = place, card = NextCard(place, cards) }
  table.insert(history, 1, entry)
  while #history > HISTORY_MAX do table.remove(history) end
  return entry
end

-- The most specific place with lore where you are now.
local function CurrentPlace()
  for _, name in ipairs({ GetSubZoneText and GetSubZoneText(), GetZoneText and GetZoneText(), Continent() }) do
    local place, cards = Resolve(name)
    if place then return place, cards end
  end
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------

local page, scroll, body, title, label, counter, older, newer, minimize
local phase, phaseTime, offset, maxOffset = "done", 0, 0, 0
local reopenAfterList

local function Place()
  page:ClearAllPoints()
  local player = MinstrelFrame
  if player and player:IsShown() then
    page:SetWidth(player:GetWidth())
    page:SetPoint("TOP", player, "BOTTOM", 0, -2)
  else
    page:SetWidth(300)
    page:SetPoint("TOP", UIParent, "TOP", 0, -140)
  end
end

local function Minimized()
  return MinstrelDB and MinstrelDB.loreMin
end

local function SetMinimizeLook()
  local small = not Minimized()
  local name = small and "UI-Panel-BiggerButton" or "UI-Panel-SmallerButton"
  minimize:SetNormalTexture("Interface\\Buttons\\" .. name .. "-Up")
  minimize:SetPushedTexture("Interface\\Buttons\\" .. name .. "-Down")
end

-- Show history entry i on the page, from the top.
local function Render(i)
  view = i
  local entry = history[i]
  if not entry then return end
  title:SetText(entry.place)
  label:SetText(entry.card.trivia and (GOLD .. "Did you know?|r") or (GREY .. "Lore|r"))
  counter:SetText(#history > 1 and (i .. "/" .. #history) or "")
  older:SetEnabled(i < #history)
  newer:SetEnabled(i > 1)
  older:SetShown(#history > 1)
  newer:SetShown(#history > 1)

  local width = page:GetWidth() - 2 * PAD
  body:SetWidth(width)
  body:SetText(entry.card.text)
  page.child:SetSize(width, body:GetStringHeight() + 4)
  offset = 0
  scroll:SetVerticalScroll(0)
  maxOffset = math.max(0, body:GetStringHeight() + 4 - (PAGE_H - HEADER_H - PAD + 4))
  phase, phaseTime = (maxOffset > 0) and "wait" or "done", 0
end

local function ApplyMinimized()
  local min = Minimized()
  page:SetHeight(min and MIN_H or PAGE_H)
  scroll:SetShown(not min)
  label:SetShown(not min)
  SetMinimizeLook()
end

-- One line of body text, in UI units.
local function LineHeight()
  local _, size = body:GetFont()
  return (size or 10) + BODY_SPACING
end

-- Scroll positions on whole screen pixels: text drawn between pixels shimmers.
local function Snap(y)
  local px = 1
  if GetPhysicalScreenSize then
    local _, h = GetPhysicalScreenSize()
    local scale = page:GetEffectiveScale()
    if h and h > 0 and scale and scale > 0 then px = 768 / h / scale end
  end
  return math.floor(y / px + 0.5) * px
end

-- Slow scroll through a long card, a line at a time: each line glides up
-- with a soft start and stop, then rests, so the overall pace is
-- SCROLL_SPEED. It stops at the end and stays open.
local glideFrom, glideTo
local function OnUpdate(self, elapsed)
  if phase == "done" or Minimized() or self:IsMouseOver() then return end
  phaseTime = phaseTime + elapsed
  local line = LineHeight()
  if phase == "wait" or phase == "rest" then
    local pause = (phase == "wait") and START_DELAY or math.max(0, line / SCROLL_SPEED - GLIDE_TIME)
    if phaseTime >= pause then
      glideFrom, glideTo = offset, math.min(offset + line, maxOffset)
      phase, phaseTime = "glide", 0
    end
  elseif phase == "glide" then
    local t = math.min(phaseTime / GLIDE_TIME, 1)
    t = t * t * (3 - 2 * t)   -- ease in and out
    offset = glideFrom + (glideTo - glideFrom) * t
    scroll:SetVerticalScroll(Snap(offset))
    if phaseTime >= GLIDE_TIME then
      offset = glideTo
      phase, phaseTime = (offset >= maxOffset) and "done" or "rest", 0
    end
  end
end

local function HeaderButton(tip, onClick)
  local b = CreateFrame("Button", nil, page)
  b:SetSize(BUTTON, BUTTON)
  b:SetScript("OnClick", onClick)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(tip)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

local function Create()
  page = CreateFrame("Frame", "MinstrelLorePage", UIParent, "BackdropTemplate")
  page:SetHeight(PAGE_H)
  page:SetFrameStrata("MEDIUM")
  page:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
  })
  page:SetBackdropColor(0, 0, 0, 0.85)
  page:SetBackdropBorderColor(0.66, 0.50, 0.31)   -- the player window's border
  page:EnableMouse(true)

  -- Header, right to left: close, minimize, newer, "2/5", older.
  local close = CreateFrame("Button", nil, page, "UIPanelCloseButton")
  close:SetSize(BUTTON, BUTTON)
  close:SetPoint("TOPRIGHT", -3, -4)
  close:SetScript("OnClick", function()
    userClosed = true
    page:Hide()
  end)

  minimize = HeaderButton("Minimize / expand", function()
    MinstrelDB.loreMin = not MinstrelDB.loreMin
    ApplyMinimized()
  end)
  minimize:SetPoint("RIGHT", close, "LEFT", 2, 0)
  minimize:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")

  newer = HeaderButton("Next", function() Render(view - 1) end)
  newer:SetPoint("RIGHT", minimize, "LEFT", -2, 0)
  newer:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
  newer:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down")
  newer:SetDisabledTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Disabled")

  counter = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  counter:SetPoint("RIGHT", newer, "LEFT", 0, 0)

  older = HeaderButton("Previous", function() Render(view + 1) end)
  older:SetPoint("RIGHT", counter, "LEFT", 0, 0)
  older:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up")
  older:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Down")
  older:SetDisabledTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Disabled")

  title = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOPLEFT", PAD, -PAD + 2)
  title:SetPoint("RIGHT", older, "LEFT", -4, 0)
  title:SetJustifyH("LEFT")
  title:SetWordWrap(false)
  label = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  label:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)

  scroll = CreateFrame("ScrollFrame", nil, page)
  scroll:SetPoint("TOPLEFT", PAD, -HEADER_H)
  scroll:SetPoint("BOTTOMRIGHT", -PAD, PAD - 4)
  local child = CreateFrame("Frame", nil, scroll)
  child:SetSize(1, 1)
  scroll:SetScrollChild(child)
  body = child:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  body:SetPoint("TOPLEFT")
  body:SetJustifyH("LEFT")
  body:SetJustifyV("TOP")
  body:SetSpacing(BODY_SPACING)
  page.child = child

  -- The wheel scrolls by hand (and stops the auto-scroll where it is).
  page:EnableMouseWheel(true)
  page:SetScript("OnMouseWheel", function(_, delta)
    if Minimized() then return end
    offset = math.max(0, math.min(offset - delta * WHEEL_STEP, maxOffset))
    scroll:SetVerticalScroll(offset)
    phase = "done"
  end)
  page:SetScript("OnUpdate", OnUpdate)

  -- The track list opens in the same spot: step aside, and come back after.
  if MinstrelList then
    MinstrelList:HookScript("OnShow", function()
      reopenAfterList = page:IsShown()
      page:Hide()
    end)
    MinstrelList:HookScript("OnHide", function()
      if reopenAfterList and MinstrelFrame and MinstrelFrame:IsShown() then
        Place()
        page:Show()
      end
      reopenAfterList = nil
    end)
  end
  -- It belongs to the player window: closing the window closes it too.
  if MinstrelFrame then MinstrelFrame:HookScript("OnHide", function() page:Hide() end) end
  page:Hide()
end

local function Open()
  if not page then Create() end
  Place()
  ApplyMinimized()
  Render(1)
  page:Show()
end

---------------------------------------------------------------------------
-- Walking into places
---------------------------------------------------------------------------

-- On each real move: the most specific place with lore goes to the front of
-- the history. A place new this session opens the page by itself (unless you
-- closed it or turned that off); an open page follows you. Arriving on
-- another continent (by ship, say) puts the continent first.
local function Check()
  local sub, zone = GetSubZoneText and GetSubZoneText() or "", GetZoneText and GetZoneText() or ""
  local here = zone .. "|" .. sub
  if here == lastPlace then return end   -- the game fires zone events without a real move
  lastPlace = here
  local continent = Continent()
  local travelled = continent and lastContinent and continent ~= lastContinent
  lastContinent = continent or lastContinent

  local candidates = {}
  if travelled then candidates[#candidates + 1] = continent end
  candidates[#candidates + 1] = sub
  candidates[#candidates + 1] = zone
  if not travelled then candidates[#candidates + 1] = continent end
  local place, cards
  for _, name in ipairs(candidates) do
    place, cards = Resolve(name)
    if place then break end
  end
  if not place then return end

  local isNew = not seen[place]
  seen[place] = true
  Remember(place, cards)
  if page and page:IsShown() then
    Render(1)
    return
  end
  local db = MinstrelDB
  if not isNew or userClosed or not db or db.loreOff then return end
  if not (MinstrelFrame and MinstrelFrame:IsShown()) then return end   -- player hidden: stay quiet
  if MinstrelList and MinstrelList:IsShown() then return end
  Open()
end

local pending
local function Soon(delay)
  if pending then return end
  pending = true
  C_Timer.After(delay, function()
    pending = nil
    Check()
  end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("ZONE_CHANGED")
events:RegisterEvent("ZONE_CHANGED_INDOORS")
events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
events:SetScript("OnEvent", function(_, event)
  Soon(event == "PLAYER_ENTERING_WORLD" and LOGIN_DELAY or CHECK_DELAY)
end)

---------------------------------------------------------------------------
-- The book button and /minst lore (called from Core)
---------------------------------------------------------------------------

local function Say(msg)
  print("|cff5dbf5dMinstrel:|r |cffffffff" .. msg .. "|r")
end

-- Open on the place you're in, or close.
function Minstrel_Lore_Toggle()
  if page and page:IsShown() then
    userClosed = true
    page:Hide()
    return
  end
  local place, cards = CurrentPlace()
  if place then
    seen[place] = true
    Remember(place, cards)
  end
  if #history == 0 then
    Say("No lore for this place yet.")
    return
  end
  userClosed = nil
  Open()
end

function Minstrel_Lore_IsShown()
  return page ~= nil and page:IsShown()
end

function Minstrel_Lore_Command(arg)
  arg = (arg or ""):lower()
  if arg == "on" or arg == "off" then
    if MinstrelDB then MinstrelDB.loreOff = (arg == "off") end
    Say("Lore opening by itself in new places: " .. arg .. ".")
    return
  end
  Minstrel_Lore_Toggle()
end
