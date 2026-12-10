-- Minstrel: the lore page.
-- Walk into a place that has lore (Lore.lua) and a short card opens under the
-- player and scrolls slowly through its text, like a loading-screen tip. It
-- stays until you close or minimize it. The arrows step through up to ten
-- cards: every card for the place you're in, then its zone's, then the places
-- you were before; the counter shows the card within its place. The
-- book button on the player opens and closes it. Kept in its own file, apart
-- from Core.lua, which is near Lua's limits on locals and upvalues.

local LORE = Minstrel_Lore or {}

local PAGE_H        = 150   -- default height of the open page (the width follows the player window)
local MIN_H         = 30    -- height when minimized: just the header
local PAD           = 12    -- inner margin
local HEADER_H      = 28    -- room for the one-line header: "Place · Lore" and the buttons
local BUTTON        = 20    -- size of the header buttons
local MIN_BUTTON    = 21    -- the red minimize button, the same size as the X beside it
local HISTORY_MAX   = 8     -- places remembered for the arrows
local DECK_MAX      = 10    -- cards the arrows can step through
local SCROLL_SPEED  = 8     -- auto-scroll, in UI units per second (a line is about 12)
local BODY_SPACING  = 2     -- extra space between lines of the card's text
-- The card's text grows with the page: at the default size it is the normal
-- size; drag the page bigger in either direction (Resize.lua) and it scales up
-- with the page's area, within limits.
local TEXT_BASE_WIDTH = 300 -- page width at which the text is its normal size (with PAGE_H)
local TEXT_SCALE_MIN  = 0.9 -- smallest the text gets (narrowest page)
local TEXT_SCALE_MAX  = 2.0 -- largest the text gets (widest page)
local START_DELAY   = 4     -- seconds to read the first lines before scrolling
local WHEEL_STEP    = 20    -- UI units per mouse-wheel notch
local PAGE_ALPHA    = 0.85  -- default background opacity (settings slider: MinstrelDB.loreAlpha)
local CHECK_DELAY   = 1.0   -- zone events come in bursts: look once they've settled
local LOGIN_DELAY   = 5     -- after logging in, let the screen settle first
local CONTINENT_MAP = (Enum and Enum.UIMapType and Enum.UIMapType.Continent) or 2

local GOLD = "|cffffd100"
local GREY = "|cff999999"

-- Parchment look (settings check: MinstrelDB.loreParchment). The quest log's
-- paper if this client has that art, else the plain letter paper from the mailbox.
local PARCHMENT_ATLAS = "QuestBG-Parchment"
local PARCHMENT_FILE  = "Interface\\Stationery\\StationeryTest1"
local INK       = { 0.18, 0.12, 0.06 }      -- quest text brown
local INK_TITLE = "|cff3d2408"               -- place name on parchment
local INK_SOFT  = "|cff6e5434"               -- "Lore" / "Did you know?" on parchment

local seen = {}             -- places that have opened the page by themselves this session
local history = {}          -- { place, cards, start }, the place you're in first
local view = 1              -- which card of Deck() the page shows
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

-- Which of a place's cards to show first, taking turns across days, so a
-- place opens on a card you saw least recently. Within one day (your
-- computer's calendar day) a place keeps the same first card, however often
-- you cross back and forth or log in again.
local function NextStart(place, cards)
  local db = MinstrelDB
  if not db then return 1 end
  db.loreNext = db.loreNext or {}
  db.loreDay = db.loreDay or {}       -- place -> day its first card was last picked
  db.loreStart = db.loreStart or {}   -- place -> that first card
  local today = date and date("%Y-%m-%d")
  local kept = db.loreStart[place]
  if today and db.loreDay[place] == today and kept and kept <= #cards then return kept end
  local i = db.loreNext[place] or 1
  if i > #cards then i = 1 end
  db.loreNext[place] = i % #cards + 1
  db.loreDay[place], db.loreStart[place] = today, i
  return i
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
-- keeping the card it opened on), and keep the last few.
local function Remember(place, cards)
  for i, entry in ipairs(history) do
    if entry.place == place then
      table.remove(history, i)
      table.insert(history, 1, entry)
      return entry
    end
  end
  local entry = { place = place, cards = cards, start = NextStart(place, cards) }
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

local page, scroll, body, title, counter, older, newer, minimize
local phase, phaseTime, offset, maxOffset = "done", 0, 0, 0
local textScale = 1         -- current text size, set in Render from the page width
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

-- The open page's height: dragged with its corner grip (Resize.lua), else the default.
local function PageHeight()
  return (MinstrelDB and MinstrelDB.loreHeight) or PAGE_H
end

local function Minimized()
  return MinstrelDB and MinstrelDB.loreMin
end

-- "-" shrinks the open page to its header, "+" opens it again: a yellow sign
-- on the game's standard red button (the one behind "Accept" and "Okay").
local function SetMinimizeLook()
  minimize:SetText(Minimized() and "+" or "-")
end

-- Show history entry i on the page, from the top.
-- Parchment is the default; only an unticked box (false) gives the dark look.
local function Parchment()
  return MinstrelDB and MinstrelDB.loreParchment ~= false
end

-- Every card the arrows can reach, in order: all of the current place's cards
-- (starting with the one this visit opened on), then the zone's when you're in
-- a subzone, then the places before. Each item is { entry, n }: card n of entry.
local function Deck()
  local deck = {}
  for _, entry in ipairs(history) do
    for k = 0, #entry.cards - 1 do
      if #deck >= DECK_MAX then return deck end
      deck[#deck + 1] = { entry = entry, n = (entry.start - 1 + k) % #entry.cards + 1 }
    end
  end
  return deck
end

local function Render(i)
  local deck = Deck()
  if #deck == 0 then return end
  i = math.max(1, math.min(i, #deck))
  view = i
  local entry, n = deck[i].entry, deck[i].n
  local card = entry.cards[n]
  -- Position within this place: 1 for the card the visit opened on.
  local pos = (n - entry.start) % #entry.cards + 1
  -- One small line: the place in gold, then what kind of card it is. (The
  -- player above often shows the same name, so it stays modest.)
  local main, soft = GOLD, GREY
  if Parchment() then main, soft = INK_TITLE, INK_SOFT end
  title:SetText(main .. entry.place .. "|r" .. soft .. " \194\183 " .. (card.trivia and "Did you know?" or "Lore") .. "|r")
  counter:SetText(#entry.cards > 1 and (pos .. "/" .. #entry.cards) or "")
  older:SetEnabled(i > 1)
  newer:SetEnabled(i < #deck)
  older:SetShown(#deck > 1)
  newer:SetShown(#deck > 1)

  -- Text size follows the page's size, width and height together (the square
  -- root of its area against the default); the scroll speeds up to match, so
  -- the reading pace stays the same at any size.
  local grow = math.sqrt((page:GetWidth() / TEXT_BASE_WIDTH) * (PageHeight() / PAGE_H))
  textScale = math.max(TEXT_SCALE_MIN, math.min(TEXT_SCALE_MAX, grow))
  if body.baseFont and type(body.baseSize) == "number" then
    body:SetFont(body.baseFont, math.floor(body.baseSize * textScale + 0.5), body.baseFlags)
    body:SetSpacing(BODY_SPACING * textScale)
  end
  local width = page:GetWidth() - 2 * PAD
  body:SetWidth(width)
  body:SetText(card.text)
  page.child:SetSize(width, body:GetStringHeight() + 4)
  offset = 0
  scroll:SetVerticalScroll(0)
  maxOffset = math.max(0, body:GetStringHeight() + 4 - (PageHeight() - HEADER_H - PAD + 4))
  phase, phaseTime = (maxOffset > 0) and "wait" or "done", 0
end

-- Dark backing or parchment, at the opacity from settings.
local function ApplyLook()
  local alpha = (MinstrelDB and MinstrelDB.loreAlpha) or PAGE_ALPHA
  local paper = Parchment()
  page:SetBackdropColor(0, 0, 0, paper and 0 or alpha)
  page.paper:SetShown(paper and true or false)
  page.paper:SetAlpha(alpha)
  if paper then
    body:SetTextColor(INK[1], INK[2], INK[3])
    counter:SetTextColor(INK[1], INK[2], INK[3])
  else
    body:SetTextColor(1, 1, 1)
    counter:SetTextColor(0.5, 0.5, 0.5)
  end
  -- The fonts' black drop shadow helps on the dark backing but smudges dark
  -- ink on paper (the quest log's text has none).
  local shadow = paper and 0 or 1
  for _, text in ipairs({ body, title, counter }) do
    text:SetShadowColor(0, 0, 0, shadow)
  end
  if #history > 0 then Render(view) end
end

local function ApplyMinimized()
  local min = Minimized()
  page:SetHeight(min and MIN_H or PageHeight())
  scroll:SetShown(not min)
  SetMinimizeLook()
end

-- Slow, steady scroll through a long card; it stops at the end and stays open.
local function OnUpdate(self, elapsed)
  if phase == "done" or Minimized() or self:IsMouseOver() then return end
  phaseTime = phaseTime + elapsed
  if phase == "wait" then
    if phaseTime >= START_DELAY then phase = "scroll" end
  elseif phase == "scroll" then
    offset = math.min(offset + SCROLL_SPEED * textScale * elapsed, maxOffset)
    scroll:SetVerticalScroll(offset)
    if offset >= maxOffset then phase = "done" end
  end
end

local function HeaderButton(tip, onClick, template)
  local b = CreateFrame("Button", nil, page, template)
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
  page:SetHeight(PageHeight())
  page:SetFrameStrata("MEDIUM")
  page:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
  })
  page:SetBackdropColor(0, 0, 0, (MinstrelDB and MinstrelDB.loreAlpha) or PAGE_ALPHA)
  page:SetBackdropBorderColor(0.66, 0.50, 0.31)   -- the player window's border
  page.paper = page:CreateTexture(nil, "BACKGROUND")
  page.paper:SetPoint("TOPLEFT", 3, -3)
  page.paper:SetPoint("BOTTOMRIGHT", -3, 3)
  if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(PARCHMENT_ATLAS) then
    page.paper:SetAtlas(PARCHMENT_ATLAS)
  else
    page.paper:SetTexture(PARCHMENT_FILE)
  end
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
  end, "UIPanelButtonTemplate")
  minimize:SetSize(MIN_BUTTON, MIN_BUTTON)
  minimize:SetPoint("RIGHT", close, "LEFT", -3, 0)   -- a small gap before the X
  minimize:SetNormalFontObject("GameFontNormalLarge")       -- yellow, like the X
  minimize:SetHighlightFontObject("GameFontHighlightLarge")

  newer = HeaderButton("Next", function() Render(view + 1) end)
  newer:SetPoint("RIGHT", minimize, "LEFT", -2, 0)
  newer:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
  newer:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down")
  newer:SetDisabledTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Disabled")

  counter = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  counter:SetPoint("RIGHT", newer, "LEFT", 0, 0)

  older = HeaderButton("Previous", function() Render(view - 1) end)
  older:SetPoint("RIGHT", counter, "LEFT", 0, 0)
  older:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up")
  older:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Down")
  older:SetDisabledTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Disabled")

  title = page:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  title:SetPoint("LEFT", page, "TOPLEFT", PAD, -14)   -- level with the header buttons
  title:SetPoint("RIGHT", older, "LEFT", -4, 0)
  title:SetJustifyH("LEFT")
  title:SetWordWrap(false)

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
  body.baseFont, body.baseSize, body.baseFlags = body:GetFont()   -- normal size, scaled in Render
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
  ApplyLook()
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
  -- In a subzone with its own lore, the zone's cards come right after it.
  local zonePlace, zoneCards = Resolve(zone)
  if zonePlace and zonePlace ~= place and not travelled then Remember(zonePlace, zoneCards) end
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
    local zonePlace, zoneCards = Resolve(GetZoneText and GetZoneText())
    if zonePlace and zonePlace ~= place then Remember(zonePlace, zoneCards) end
    Remember(place, cards)
  end
  if #history == 0 then
    Say("No lore for this place yet.")
    return
  end
  userClosed = nil
  Open()
end

-- After the windows are resized (Resize.lua): follow the player's new width,
-- take the new height, and lay the current card out again.
function Minstrel_Lore_Relayout()
  if not page then return end
  Place()
  ApplyMinimized()
  if page:IsShown() and #history > 0 then Render(view) end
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

-- Background opacity, for the settings slider.
function Minstrel_Lore_GetAlpha()
  return (MinstrelDB and MinstrelDB.loreAlpha) or PAGE_ALPHA
end

function Minstrel_Lore_SetAlpha(v)
  if MinstrelDB then MinstrelDB.loreAlpha = v end
  if page then ApplyLook() end
end

-- Parchment look, for the settings check.
function Minstrel_Lore_GetParchment()
  return Parchment() and true or false
end

function Minstrel_Lore_SetParchment(on)
  if MinstrelDB then MinstrelDB.loreParchment = on and true or false end
  if page then ApplyLook() end
end
