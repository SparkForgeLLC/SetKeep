local events = CreateFrame("Frame")
local markers, watched = {}, {}
local merchant = false
local repairing = false
local function repairMode()
    return merchant and InRepairMode and InRepairMode() and true or false
end
local pending = false
local generation = 0
local count, setCount = 0, 0
local slots, bankSlots, bagsVisible = 0, 0, false
local targeting, bankOpen = false, false
local options, category, settingsPage
local minimapButton, minimapCheck
local unavailable = {}
local function reportMissing(name)
    if unavailable[name] then return end
    unavailable[name] = true
    print("|cffffaa44SetKeep unavailable:|r " .. name)
end

local function preferences()
    SetKeepLocks = SetKeepLocks or {}
    SetKeepOptions = SetKeepOptions or {}
    options = SetKeepOptions
    if options.size == nil then options.size = 80 end
    options.corner = options.corner or "TOPLEFT"
    if options.spells == nil then options.spells = true end
    if options.deletion == nil then options.deletion = true end
    if options.bank == nil then options.bank = true end
    if options.minimap == nil then options.minimap = true end
end

local function qualityGuard(quality)
    return (quality == 3 and options.rare) or (quality == 4 and options.epic) or false
end

local function targetingNow()
    if not options.spells then return false end
    if SpellIsTargeting then return not not SpellIsTargeting() end
    if C_Spell and C_Spell.IsSpellTargeting then return not not C_Spell.IsSpellTargeting() end
    reportMissing("Targeting cursor detection")
    return false
end

-- Protect every copy, even if only one enchant or random suffix was saved.
local function readSets()
    local index = {}
    setCount = 0
    if not (C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs and
        C_EquipmentSet.GetEquipmentSetInfo and C_EquipmentSet.GetItemIDs) then
        reportMissing("Equipment Manager sets")
        return index
    end
    local ids = C_EquipmentSet.GetEquipmentSetIDs() or {}
    setCount = #ids
    for _, id in ipairs(ids) do
        local name = C_EquipmentSet.GetEquipmentSetInfo(id) or ("Set " .. id)
        local seen = {}
        for _, item in pairs(C_EquipmentSet.GetItemIDs(id) or {}) do
            local key = tonumber(item) or (type(item) == "string" and tonumber(item:match("item:(%d+)")))
            if key and key > 1 and not seen[key] then
                seen[key] = true
                index[key] = index[key] and (index[key] .. ", " .. name) or name
            end
        end
    end
    return index
end

local refresh
local sale, unlocked
local saleDuration = 6
local popup = "SETKEEP_CONFIRM_SALE"
local protection = "SetKeep  •  Vendor click guard"
local integrations = {}
local external = {}
local visibleSlots = {}
local function liveSlot(button, source)
    if not button:IsVisible() or (button.IsCached and button:IsCached()) then return end
    local bag, displayed
    if source == "Bagnon" then
        if not button.IsCached or not button.GetBag then return end
        bag = tonumber(button:GetBag())
        displayed = button.info and button.info.itemID
        if not displayed then return end
    else
        if type(button.GetBagID) ~= "function" then return end
        bag = button:GetBagID()
        displayed = button.GetItemID and button:GetItemID() or button.itemID
    end
    local slot = tonumber(button:GetID())
    if type(bag) ~= "number" or bag < 0 or bag > (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4)
        or type(slot) ~= "number" or slot < 1 then return end
    local id = C_Container.GetContainerItemID(bag, slot)
    if not id or (displayed and displayed ~= id) then return end
    return bag, slot
end

local function current(marker)
    if marker and marker.source then
        local bag, slot = liveSlot(marker.button, marker.source)
        if bag ~= marker.bag or slot ~= marker.slot then return false end
    end
    return marker and marker:IsShown() and
        C_Container.GetContainerItemID(marker.bag, marker.slot) == marker.itemID
end

local function notice(message)
    UIErrorsFrame:AddMessage(message, 1, .75, .25)
end

local function itemName(marker)
    local link = C_Container.GetContainerItemLink(marker.bag, marker.slot)
    return link and link:match("%[(.-)%]") or ("Item " .. marker.itemID)
end

local function addKeepLine(tooltip)
    for i = 1, tooltip:NumLines() do
        local left = _G["GameTooltipTextLeft" .. i]
        if left and left:GetText() == protection then return end
    end
    tooltip:AddLine(protection, .35, 1, .87)
    tooltip:Show()
end

local function isGuarded(marker)
    return not repairing and current(marker) and marker.protected and marker ~= unlocked
end

local function onBagHover(button)
    if isGuarded(markers[button]) and GameTooltip:IsOwned(button) then
        addKeepLine(GameTooltip)
    end
end

hooksecurefunc(GameTooltip, "SetBagItem", function(tooltip, bag, slot)
    local owner = tooltip:GetOwner()
    local marker = markers[owner]
    if isGuarded(marker) and marker.bag == bag and marker.slot == slot then
        addKeepLine(tooltip)
    end
end)

local function showDetails(frame)
    if not current(frame) then
        refresh()
        return
    end
    GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
    GameTooltip:SetBagItem(frame.bag, frame.slot)
    if isGuarded(frame) then addKeepLine(GameTooltip) end
end

local function startCountdown(marker)
    local bar = marker.countdown
    if not bar then
        bar = CreateFrame("StatusBar", nil, marker)
        bar:EnableMouse(false)
        bar:SetPoint("BOTTOMLEFT", marker.strip, "TOPLEFT")
        bar:SetPoint("BOTTOMRIGHT", marker.strip, "TOPRIGHT")
        bar:SetHeight(3)
        bar:SetMinMaxValues(0, saleDuration)
        bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        bar:SetStatusBarColor(1, .85, .32)
        local track = bar:CreateTexture(nil, "BACKGROUND")
        track:SetAllPoints(bar)
        track:SetColorTexture(.12, .06, .01, 1)
        bar:SetScript("OnUpdate", function(self)
            self:SetValue(math.max(0, self.deadline - GetTime()))
        end)
        marker.countdown = bar
    end
    bar.deadline = GetTime() + saleDuration
    bar:SetValue(saleDuration)
    bar:Show()
end

local function cancelSale()
    if sale then
        if unlocked and unlocked.countdown then unlocked.countdown:Hide() end
        sale, unlocked = nil, nil
        StaticPopup_Hide(popup)
    end
end

local function sameItem(request)
    if request.marker.source and not current(request.marker) then return false end
    if not merchant or repairMode() or not MerchantFrame:IsShown() or InCombatLockdown() then return false end
    local info = C_Container.GetContainerItemInfo(request.bag, request.slot)
    if not info or info.isLocked or info.itemID ~= request.id or info.stackCount ~= request.quantity then
        return false
    end
    return C_Item.GetItemGUID(request.location) == request.guid
end

StaticPopupDialogs[popup] = {
    text = "Allow the sale of %s?\n\nRight-click the amber SELL slot within 6 seconds to sell it.",
    button1 = "Allow sale",
    button2 = CANCEL,
    timeout = 15,
    hideOnEscape = true,
    preferredIndex = 3,
    OnCancel = function() sale = nil end,
    OnAccept = function(_, request)
        if not request or sale ~= request or not sameItem(request) then
            sale = nil
            notice("Sale canceled. Check the item and vendor.")
            return
        end
        unlocked = request.marker
        refresh()
        C_Timer.After(saleDuration, function()
            if sale == request then
                cancelSale()
                refresh()
            end
        end)
        if sale == request then startCountdown(unlocked) end
    end,
}

local function confirmSale(marker)
    if sale then return end
    local bag, slot = marker.bag, marker.slot
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if not info or info.isLocked or info.hasNoValue or InCombatLockdown() then
        notice("This item cannot be unlocked for sale right now.")
        return
    end
    if not (ItemLocation and ItemLocation.CreateFromBagAndSlot and C_Item and C_Item.GetItemGUID) then
        reportMissing("Item verification for sale override")
        return
    end
    local location = ItemLocation:CreateFromBagAndSlot(bag, slot)
    local guid = C_Item.GetItemGUID(location)
    if not guid then
        notice("Unable to verify this item. It stays protected.")
        return
    end
    sale = { marker = marker, bag = bag, slot = slot, id = marker.itemID,
        quantity = info.stackCount, location = location, guid = guid }
    local description = itemName(marker)
    if info.stackCount > 1 then description = description .. " x " .. info.stackCount end
    if not StaticPopup_Show(popup, description, nil, sale) then sale = nil end
end

local function altMode()
    return IsAltKeyDown() and not IsControlKeyDown() and not IsShiftKeyDown()
end

local function handleClick(marker, key)
    if repairMode() or not current(marker) then refresh() return end
    local id = C_Container.GetContainerItemID(marker.bag, marker.slot)
    if not id or id ~= marker.itemID then refresh() return end
    local name = itemName(marker)
    if targeting and marker.protected then
        notice("Targeting blocked for " .. name .. ". Press Escape to cancel the spell.")
    elseif key == "LeftButton" and altMode() then
        cancelSale()
        if SetKeepLocks[id] then
            SetKeepLocks[id] = nil
            notice(name .. ((marker.names or marker.qualityGuard) and " remains protected." or " is unlocked."))
        else
            SetKeepLocks[id] = true
            notice("Manually protected all copies of " .. name .. ".")
        end
        refresh()
        if marker:IsShown() then showDetails(marker) end
    elseif merchant and marker.protected then
        if key == "RightButton" and IsControlKeyDown() and not IsAltKeyDown() and not IsShiftKeyDown() then
            confirmSale(marker)
        elseif marker.names then
            notice(name .. " is protected by your " .. marker.names .. " set.")
        elseif SetKeepLocks[id] then
            notice(name .. " is manually protected.")
        else
            notice(name .. " is protected by your item quality settings.")
        end
    end
end

-- Draw a small outlined padlock without relying on a client-specific atlas.
local function makeLock(parent)
    local lock = CreateFrame("Frame", nil, parent)

    lock:SetSize(14, 15)
    lock:EnableMouse(false)
    local layer = 0
    local function rect(x, y, width, height, r, g, b)
        local part = lock:CreateTexture(nil, "OVERLAY", nil, layer)
        layer = layer + 1
        part:SetPoint("TOPLEFT", x, -y)
        part:SetSize(width, height)
        part:SetColorTexture(r, g, b, 1)
    end
    rect(2, 0, 10, 9, .17, .10, .04)
    rect(3, 1, 8, 6, 1, .89, .49)
    rect(5, 3, 4, 4, .1, .07, .03)
    rect(0, 6, 14, 9, .17, .10, .04)
    rect(1, 7, 12, 7, 1, .72, .12)
    rect(1, 7, 12, 1, 1, .95, .66)
    rect(6, 9, 2, 4, .18, .09, .01)
    return lock
end

local function makeMarker(button)
    local frame = CreateFrame("Frame", nil, button)
    frame:SetAllPoints(button)
    frame:SetFrameLevel(button:GetFrameLevel() + 8)
    frame:SetScript("OnEnter", showDetails)
    frame:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    frame:SetScript("OnMouseDown", handleClick)
    frame.lock = makeLock(frame)
    local strip = frame:CreateTexture(nil, "OVERLAY")
    strip:SetPoint("BOTTOMLEFT", 1, 1)
    strip:SetPoint("BOTTOMRIGHT", -1, 1)
    strip:SetHeight(13)
    frame.strip = strip
    local label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("CENTER", strip)
    frame.label = label
    label:SetTextColor(1, 1, 1)
    frame.edges = {}
    for _, side in ipairs({"TOP", "LEFT", "RIGHT"}) do
        local edge = frame:CreateTexture(nil, "OVERLAY")
        edge:SetColorTexture(1, .32, .12, 1)
        if side == "TOP" then
            edge:SetPoint("TOPLEFT")
            edge:SetPoint("TOPRIGHT")
            edge:SetHeight(2)
        else
            edge:SetPoint("TOP" .. side)
            edge:SetPoint("BOTTOM" .. side)
            edge:SetWidth(2)
        end
        table.insert(frame.edges, edge)
    end
    frame.button = button
    frame.source = external[button]
    markers[button] = frame
    button:HookScript("OnEnter", onBagHover)
    button:HookScript("OnMouseUp", function()
        if unlocked == frame then
            local request = sale
            C_Timer.After(0, function()
                if sale == request then
                    cancelSale()
                    refresh()
                end
            end)
        end
    end)
    return frame
end

local function schedule()
    if pending then return end
    pending = true
    C_Timer.After(0, function()
        pending = false
        refresh()
    end)
end

local function positionLock(lock)
    lock:ClearAllPoints()
    lock:SetScale(options.size / 100)
    local x = options.corner:find("LEFT") and 1 or -1
    local y = options.corner:find("TOP") and -1 or 1
    lock:SetPoint(options.corner, x, y)
end

local function coordinates(button, bank)
    if bank then
        local tab = button.GetBankTabID and button:GetBankTabID() or button.bankTabID
        local slot = button.GetContainerSlotID and button:GetContainerSlotID() or button.containerSlotID
        if tab and slot then return tab, slot end
    end
    local bag = button.GetBagID and button:GetBagID() or button.bagID
    local slot = button.GetSlotID and button:GetSlotID() or button.slotID or button:GetID()
    return bag, slot
end

local function paintSlot(frame, index, bag, slot, bank)
    local bankItem = bank or bag < 0 or bag > (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4)
    if bankItem and not (bankOpen and options.bank) then return end
    if bankItem then bankSlots = bankSlots + 1 else slots = slots + 1 end
    local id = C_Container.GetContainerItemID(bag, slot)
    local byQuality = false
    if id and (options.rare or options.epic) then
        local info = C_Container.GetContainerItemInfo(bag, slot)
        byQuality = info and qualityGuard(info.quality)
    end
    local names = index[id]
    local protected = names ~= nil or SetKeepLocks[id] == true or byQuality
    if id and (protected or (altMode() and not bankItem)) then
        local marker = markers[frame] or makeMarker(frame)
        marker.generation = generation
        marker.names, marker.bag, marker.slot = names, bag, slot
        marker.itemID, marker.protected = id, protected
        marker.qualityGuard = byQuality
        positionLock(marker.lock)
        local allow = marker == unlocked and sale.bag == bag and sale.slot == slot and sale.id == id
        local banner = merchant and not repairing and protected and not bankItem
        local capture = (altMode() and not bankItem) or (banner and not allow) or (targeting and protected)
        marker:EnableMouse(not repairing and capture)
        marker.lock:SetShown(protected and not banner)
        marker.strip:SetShown(banner)
        marker.label:SetShown(banner)
        marker.label:SetText(allow and "SELL" or "KEEP")
        if allow then
            marker.strip:SetColorTexture(.72, .39, .02, 1)
        else
            marker.strip:SetColorTexture(.65, .07, .03, 1)
        end
        for _, edge in ipairs(marker.edges) do edge:SetShown(banner and not allow) end
        marker:Show()
        if protected then count = count + 1 end
    end
end

local function scan(frame, index, visited, depth, bank)
    if not frame or visited[frame] or external[frame] then return end
    visited[frame] = true
    if depth == 0 and not watched[frame] then
        watched[frame] = true
        frame:HookScript("OnShow", schedule)
    end
    if not frame:IsShown() or (depth == 0 and frame.IsVisible and not frame:IsVisible()) then return end
    if depth == 0 and not bank then bagsVisible = true end
    if frame:IsObjectType("Button") then
        local bag, slot = coordinates(frame, bank)
        if type(bag) == "number" and type(slot) == "number" and slot > 0 then
            paintSlot(frame, index, bag, slot, bank)
            return
        end
    end
    if depth < (bank and 12 or 6) then
        for _, child in ipairs({frame:GetChildren()}) do
            scan(child, index, visited, depth + 1, bank)
        end
    end
end

local function rememberButton(button, source)
    if not button or external[button] or not button.HookScript or not button.GetID then return end
    external[button] = source
    button:HookScript("OnShow", schedule)
    button:HookScript("OnHide", function()
        local marker = markers[button]
        if marker then marker:Hide() end
        if sale and sale.marker == marker then cancelSale() end
    end)
end

local function baganatorRegion(details)
    if details.regionType ~= "ItemButton" then return end
    local button = details.region
    if not button or not button.GetBagID or not button.GetID or external[button] then return end
    rememberButton(button, "Baganator")
    if type(button.SetItemDetails) == "function" then
        hooksecurefunc(button, "SetItemDetails", schedule)
    end
    schedule()
end

local function bagnonUpdated(button)
    rememberButton(button, "Bagnon")
    schedule()
end

local function connectBags()
    local class = Bagnon and Bagnon.ContainerItem
    if not integrations.Bagnon and class and type(class.Update) == "function" then
        hooksecurefunc(class, "Update", bagnonUpdated)
        integrations.Bagnon = true
    end
    local skins = Baganator and Baganator.API and Baganator.API.Skins
    if not integrations.Baganator and skins and skins.RegisterListener and skins.GetAllFrames then
        skins.RegisterListener(baganatorRegion)
        integrations.Baganator = true
        for _, details in ipairs(skins.GetAllFrames()) do baganatorRegion(details) end
        local registry = Baganator.CallbackRegistry
        if registry and registry.RegisterCallback then
            registry:RegisterCallback("ViewComplete", schedule, events)
        end
    end

end

local function scanExternal(index)
    visibleSlots.Baganator, visibleSlots.Bagnon = 0, 0
    for button, source in pairs(external) do
        local ok, bag, slot = pcall(liveSlot, button, source)
        if not ok then
            reportMissing(source .. " slot reader")
        elseif bag then
            bagsVisible = true
            visibleSlots[source] = visibleSlots[source] + 1
            paintSlot(button, index, bag, slot, false)
        end
    end
end

refresh = function()
    if not options then preferences() end
    count, slots, bankSlots, bagsVisible = 0, 0, 0, false
    if not (C_Container and C_Container.GetContainerItemID and C_Container.GetContainerItemInfo) then
        reportMissing("Bag item reader")
        return
    end
    repairing = repairMode()
    targeting = targetingNow()
    if (repairing or targeting) and sale then cancelSale() end
    if unlocked and not sameItem(sale) then cancelSale() end
    local index, visited = readSets(), {}
    generation = generation + 1
    scan(ContainerFrameCombinedBags, index, visited, 0)
    for i = 1, (NUM_CONTAINER_FRAMES or 13) do
        scan(_G["ContainerFrame" .. i], index, visited, 0)
    end
    if bankOpen and options.bank then
        scan(BankFrame, index, visited, 0, true)
        scan(BankPanel, index, visited, 0, true)
    end
    scanExternal(index)
    for _, marker in pairs(markers) do
        if marker.generation ~= generation then marker:Hide() end
    end
end

local deleteDialogs = {
    DELETE_ITEM = true, DELETE_GOOD_ITEM = true,
    DELETE_QUEST_ITEM = true, DELETE_GOOD_QUEST_ITEM = true,
}

local function stopDeletion(which)
    if not options or not options.deletion then return end
    local kind, id, link = GetCursorInfo()
    if kind ~= "item" or not id then return end
    local guarded = SetKeepLocks[id] or readSets()[id]
    if not guarded and (options.rare or options.epic) and C_Item and C_Item.GetItemInfo then
        local _, _, quality = C_Item.GetItemInfo(link or id)
        guarded = qualityGuard(quality)
    end
    if not guarded then return end
    ClearCursor()
    if which then
        StaticPopup_Hide(which)
    else
        -- The client can dispatch DELETE_ITEM_CONFIRM before it builds the dialog.
        C_Timer.After(0, function()
            if GetCursorInfo() == nil then
                for dialog in pairs(deleteDialogs) do StaticPopup_Hide(dialog) end
            end
        end)
    end
    notice("SetKeep blocked a delete request for " .. (link or ("item " .. id)) .. ".")
end

if GetCursorInfo and ClearCursor then
    hooksecurefunc("StaticPopup_Show", function(which)
        if deleteDialogs[which] then stopDeletion(which) end
    end)
else
    reportMissing("Delete confirmation guard")
end

local function openSettings()
    if category and Settings.OpenToCategory then
        Settings.OpenToCategory(category:GetID())
    else
        print("SetKeep settings unavailable. Type /setkeep for diagnostics.")
    end
end

local function placeButton()
    local x = options.mapX or -.8
    local y = options.mapY or .6
    minimapButton:ClearAllPoints()
    minimapButton:SetPoint("CENTER", Minimap, "CENTER",
        x * (Minimap:GetWidth() / 2 + 4), y * (Minimap:GetHeight() / 2 + 4))
end

local function dragButton()
    local cx, cy = Minimap:GetCenter()
    if not cx then return end
    local x, y = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    x, y = x / scale - cx, y / scale - cy
    local distance = math.sqrt(x * x + y * y)
    if distance < 1 then return end
    options.mapX, options.mapY = x / distance, y / distance
    placeButton()
end

local function stopDrag(button)
    button:SetScript("OnUpdate", nil)
    if GameTooltip:IsOwned(button) then GameTooltip:Hide() end
end

local function createMinimapButton()
    if minimapButton then return end
    if not Minimap then
        reportMissing("Minimap")
        return
    end
    local button = CreateFrame("Button", "SetKeepMinimapButton", Minimap)
    minimapButton = button
    button:SetSize(31, 31)
    button:SetFrameLevel(Minimap:GetFrameLevel() + 10)
    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("LeftButton")
    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetSize(25, 25)
    background:SetPoint("CENTER")
    local rim = button:CreateTexture(nil, "OVERLAY")
    rim:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    rim:SetSize(53, 53)
    rim:SetPoint("TOPLEFT", 0, 0)
    local lock = makeLock(button)
    lock:SetPoint("CENTER")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("SetKeep", 1, .82, .25)
        GameTooltip:AddLine("Click to toggle settings. Drag to move.", 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    button:SetScript("OnMouseDown", function(self) self.dragged = false end)
    button:SetScript("OnDragStart", function(self)
        self.dragged = true
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        self:SetScript("OnUpdate", dragButton)
    end)
    button:SetScript("OnDragStop", stopDrag)
    button:SetScript("OnHide", stopDrag)
    button:SetScript("OnClick", function(self)
        if self.dragged then return end
        if SettingsPanel and SettingsPanel:IsShown() and settingsPage and settingsPage:IsVisible() then
            local menuWasOpen = GameMenuFrame and GameMenuFrame:IsShown()
            HideUIPanel(SettingsPanel)
            -- Closing Blizzard settings can reopen its parent menu.
            if not menuWasOpen and GameMenuFrame and GameMenuFrame:IsShown() then
                HideUIPanel(GameMenuFrame)
            end
        else
            openSettings()
        end
    end)
    Minimap:HookScript("OnSizeChanged", placeButton)
    placeButton()
    button:SetShown(options.minimap)
end

local hookedClose
local function hookSettingsClose()
    if not SettingsPanel then return end
    local close = SettingsPanel.ClosePanelButton or SettingsPanel.CloseButton or SettingsPanelClosePanelButton
    if not close or close == hookedClose then return end
    hookedClose = close
    local fromSetKeep
    close:HookScript("PreClick", function()
        fromSetKeep = settingsPage:IsVisible() and not (GameMenuFrame and GameMenuFrame:IsShown())
    end)
    close:HookScript("PostClick", function()
        if not fromSetKeep then return end
        fromSetKeep = false
        local function dismissParent()
            if not SettingsPanel:IsShown() and GameMenuFrame and GameMenuFrame:IsShown() then
                HideUIPanel(GameMenuFrame)
            end
        end
        if GameMenuFrame and GameMenuFrame:IsShown() then
            dismissParent()
        else
            C_Timer.After(0, dismissParent)
        end
    end)
end

local function registerSettings()
    if category then return end
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then
        reportMissing("Blizzard settings panel")
        return
    end
    local panel = CreateFrame("Frame")
    settingsPage = panel
    local function label(text, y, font)
        local line = panel:CreateFontString(nil, "ARTWORK", font or "GameFontNormal")
        line:SetPoint("TOPLEFT", 18, y)
        line:SetText(text)
    end
    label("SetKeep", -16, "GameFontNormalLarge")
    label("Protection for this character", -52)
    local checks = {}
    local function toggle(key, text, y)
        local box = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        box:SetPoint("TOPLEFT", 14, y)
        local title = box:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        title:SetPoint("LEFT", box, "RIGHT", 3, 0)
        title:SetText(text)
        box:SetScript("OnClick", function(self)
            options[key] = not not self:GetChecked()
            if key == "minimap" then
                if minimapButton then minimapButton:SetShown(options.minimap) end
                return
            end
            cancelSale()
            refresh()
        end)
        checks[key] = box
    end
    toggle("spells", "Block spell targeting on locked items, including enchants", -72)
    toggle("deletion", "Cancel standard delete prompts for locked items", -105)
    toggle("bank", "Show locks in the personal bank", -138)
    toggle("rare", "Automatically protect rare items (blue)", -171)
    toggle("epic", "Automatically protect epic items (purple)", -204)
    toggle("minimap", "Show the SetKeep minimap button", -237)
    minimapCheck = checks.minimap
    label("Lock appearance", -272)
    local preview = CreateFrame("Frame", nil, panel)
    preview:SetPoint("TOPLEFT", 20, -290)
    preview:SetSize(40, 40)
    local background = preview:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints(preview)
    background:SetColorTexture(.12, .17, .2, 1)
    local lock = makeLock(preview)
    local function choice(key, title, values, names, x)
        local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        button:SetPoint("TOPLEFT", x, -294)
        button:SetSize(148, 28)
        local function update()
            button:SetText(title .. (names and names[options[key]] or options[key] .. "%"))
        end
        button:SetScript("OnClick", function()
            for i, value in ipairs(values) do
                if value == options[key] then
                    options[key] = values[i % #values + 1]
                    break
                end
            end
            update()
            positionLock(lock)
            refresh()
        end)
        return update
    end
    local size = choice("size", "Size  ", {65, 80, 100, 120, 140}, nil, 78)
    local corner = choice("corner", "Corner  ", {"TOPLEFT","TOPRIGHT","BOTTOMRIGHT","BOTTOMLEFT"},
        {TOPLEFT="Top left", TOPRIGHT="Top right", BOTTOMRIGHT="Bottom right", BOTTOMLEFT="Bottom left"}, 234)
    label("Click either button to cycle through the choices.", -346, "GameFontHighlightSmall")
    label("Bag controls", -388)
    label("Alt + left-click toggles a manual lock on every copy.", -414, "GameFontHighlight")
    label("Ctrl + right-click at a vendor requests a six-second sale window.", -438, "GameFontHighlight")
    label("Macros and automatic selling can bypass bag click guards.", -473, "GameFontHighlightSmall")
    panel:SetScript("OnShow", function()
        hookSettingsClose()
        for key, box in pairs(checks) do box:SetChecked(options[key] == true) end
        size()
        corner()
        positionLock(lock)
    end)
    category = Settings.RegisterCanvasLayoutCategory(panel, "SetKeep")
    Settings.RegisterAddOnCategory(category)
end

local function diagnostics()
    refresh()
    if not bagsVisible then
        print("SetKeep: Open your live bags to check bag coverage.")
    elseif slots == 0 then
        print("SetKeep: No readable bag slots. Click protection is unavailable.")
    end
    if bankOpen and options.bank and bankSlots == 0 then
        print("SetKeep: No readable bank slots. Bank markers are unavailable.")
    end
    print(("SetKeep: %d sets, %d bag slots, %d bank slots, %d visible matches."):format(
        setCount, slots, bankSlots, count))
    for _, name in ipairs({"Baganator", "Bagnon"}) do
        if _G[name] then
            if integrations[name] then
                print(("SetKeep %s: %d visible occupied backpack slots."):format(name, visibleSlots[name] or 0))
            else
                print("SetKeep: " .. name .. " detected but not connected.")
            end
        end
    end
    for name in pairs(unavailable) do print("SetKeep unavailable: " .. name) end
end

SLASH_SETKEEP1 = "/setkeep"
SlashCmdList.SETKEEP = function(message)
    if message == "settings" then
        openSettings()
        return
    end
    if message == "minimap" then
        options.mapX, options.mapY, options.minimap = nil, nil, true
        if minimapCheck then minimapCheck:SetChecked(true) end
        if minimapButton then
            placeButton()
            minimapButton:Show()
        else
            createMinimapButton()
        end
        return
    end
    diagnostics()
    print("/setkeep settings • /setkeep minimap to restore the icon • Alt-left-click to lock • Ctrl-right-click to request a sale")
end

local function handleEvent(_, event, addon)
    if event == "ADDON_LOADED" then
        if addon == "SetKeep" or addon == "Baganator" or addon == "Bagnon" or addon == "BagBrother" then
            if not pcall(connectBags) then reportMissing("Bag addon connection") end
        end
        return
    end
    if event == "PLAYER_LOGIN" then
        preferences()
        registerSettings()
        createMinimapButton()
        if not pcall(connectBags) then reportMissing("Bag addon connection") end
        return
    end
    if not options then preferences() end
    if event == "DELETE_ITEM_CONFIRM" then
        if GetCursorInfo and ClearCursor then stopDeletion() end
        return
    end
    if event == "CURSOR_CHANGED" then
        if repairMode() ~= repairing or targetingNow() ~= targeting then refresh() end
        return
    end
    if event == "MODIFIER_STATE_CHANGED" then
        if IsAltKeyDown() and sale then cancelSale() end
        refresh()
        return
    end
    local immediate = sale ~= nil
    if sale then cancelSale() end
    if event == "MERCHANT_SHOW" or event == "MERCHANT_CLOSED" then
        merchant = event == "MERCHANT_SHOW"
        immediate = true
    elseif event == "BANKFRAME_OPENED" or event == "BANKFRAME_CLOSED" then
        bankOpen = event == "BANKFRAME_OPENED"
    elseif event == "PLAYER_ENTERING_WORLD" then
        merchant = MerchantFrame and MerchantFrame:IsShown() or false
        bankOpen = BankFrame and BankFrame:IsShown() or false
    end
    if immediate then refresh() else schedule() end
end

events:SetScript("OnEvent", handleEvent)
for _, event in ipairs({"ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "MODIFIER_STATE_CHANGED",
    "BAG_UPDATE", "PLAYER_REGEN_DISABLED", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED",
    "EQUIPMENT_SETS_CHANGED", "MERCHANT_SHOW", "MERCHANT_CLOSED", "BANKFRAME_OPENED",
    "BANKFRAME_CLOSED", "DELETE_ITEM_CONFIRM", "CURSOR_CHANGED"}) do
    if not pcall(events.RegisterEvent, events, event) then reportMissing(event) end
end

-- Recheck when a targeting cursor changes without an event or a bank tab reuses its buttons.
local elapsedBank = 0
events:SetScript("OnUpdate", function(_, elapsed)
    if not options then return end
    if repairMode() ~= repairing or (options.spells and targetingNow() ~= targeting) then refresh() end
    if bankOpen and options.bank then
        elapsedBank = elapsedBank + elapsed
        if elapsedBank >= .35 then
            elapsedBank = 0
            schedule()
        end
    end
end)
