-- Bazi UI equipment display and asynchronous player inspection.
local addon = BaziUI
addon.ItemLevel = addon.ItemLevel or {}
local M = addon.ItemLevel
local slots = {"HeadSlot","NeckSlot","ShoulderSlot","BackSlot","ChestSlot",
    "WristSlot","HandsSlot","WaistSlot","LegsSlot","FeetSlot",
    "Finger0Slot","Finger1Slot","Trinket0Slot","Trinket1Slot",
    "MainHandSlot","SecondaryHandSlot","RangedSlot"}
local labels, averageLabel = {}, nil
local function usable(v)
    return v ~= nil and (not issecretvalue or not issecretvalue(v))
        and (not canaccessvalue or canaccessvalue(v))
end
local function number(v)
    return usable(v) and type(v) == "number"
end
local function stringValue(v)
    return usable(v) and type(v) == "string" and v ~= ""
end
local function settings()
    return addon.db and addon.db.profile
end
local function characterEnabled()
    local p = settings()
    return p and p.qol and p.qol.characterItemLevel
end
local function getLevel(link)
    if not stringValue(link) and not number(link) then return end
    local getter = (C_Item and C_Item.GetDetailedItemLevelInfo) or GetDetailedItemLevelInfo
    if not getter then return end
    local ok, level = pcall(getter, link)
    if ok and number(level) and level > 0 then return level end
end
M.GetItemLevel = getLevel

function M.AddItemTooltipLine(tooltip, item)
    local level = getLevel(item)
    if not level or level <= 1 then return end
    local name = tooltip:GetName()
    if not name then return end
    for i = 2, tooltip:NumLines() do
        local line = _G[name .. "TextLeft" .. i]
        local text = line and line:GetText()
        if stringValue(text) and (text:find("Item Level", 1, true) or text:find("iLvl", 1, true)) then return end
    end
    tooltip:AddLine(("Item Level %d"):format(level), 1, 0.82, 0.42)
end
local function ownAverage()
    if not GetAverageItemLevel then return end
    local ok, overall, equipped = pcall(GetAverageItemLevel)
    if ok then
        if number(equipped) and equipped > 0 then return equipped end
        if number(overall) and overall > 0 then return overall end
    end
end
local function createCharacterLabels()
    if not PaperDollFrame then return end
    for _, name in ipairs(slots) do
        if not labels[name] then
            local button = _G["Character"..name]
            if button then
                local holder = CreateFrame("Frame", nil, button)
                holder:SetAllPoints(button)
                holder:SetFrameLevel(button:GetFrameLevel()+2)
                local label = holder:CreateFontString(nil,"OVERLAY","NumberFontNormal")
                label:SetPoint("TOPRIGHT", -2, -2)
                label:Hide()
                labels[name] = label
            end
        end
    end
    if not averageLabel and CharacterLevelText then
        local parent = CharacterLevelText:GetParent() or PaperDollFrame
        local holder = CreateFrame("Frame",nil,parent)
        holder:SetAllPoints(parent)
        holder:SetFrameLevel(parent:GetFrameLevel()+10)
        averageLabel = holder:CreateFontString(nil,"OVERLAY","GameFontNormal")
        averageLabel:SetPoint("LEFT",CharacterLevelText,"RIGHT",8,0)
        averageLabel:Hide()
    end
end
function M:RefreshCharacter()
    createCharacterLabels()
    local enabled = characterEnabled()
    for name,label in pairs(labels) do
        local level
        if enabled then
            local id = GetInventorySlotInfo(name)
            if number(id) then
                local ok,link = pcall(GetInventoryItemLink,"player",id)
                if ok then level=getLevel(link) end
            end
        end
        if level then
            label:SetText(math.floor(level+0.5))
            label:SetTextColor(1,0.82,0.48)
            label:Show()
        else
            label:Hide()
        end
    end
    if averageLabel then
        local value = enabled and ownAverage()
        if value then
            averageLabel:SetText(string.format("ilvl %.1f",value))
            averageLabel:SetTextColor(1,0.79,0.43)
            averageLabel:Show()
        else
            averageLabel:Hide()
        end
    end
end

-- A single request driver owns inspection; the tooltip is only a consumer.
local driver = CreateFrame("Frame")
local memo = {}
local active, nextRequest, wanted = nil, 0, nil
local inventorySlots = {1,2,3,15,5,9,10,6,7,8,11,12,13,14,16,17,18}
local function readGUID(unit)
    if not unit then return end
    local ok, value = pcall(UnitGUID, unit)
    if ok and stringValue(value) then return value end
end
local function currentPlayer(frame)
    if not frame or (frame.IsForbidden and frame:IsForbidden()) then return end
    local _, token = frame:GetUnit()
    if not stringValue(token) then return end
    local ok, result = pcall(UnitIsPlayer, token)
    if ok and usable(result) and result then return token, readGUID(token) end
end
local function enabled(frame)
    local p = settings()
    return p and p.tooltip and p.tooltip.enabled ~= false and p.tooltip.itemLevel ~= false
        and not (addon.TooltipUsesCompactUnitView and addon.TooltipUsesCompactUnitView(frame))
end
local function showLevel(frame, value)
    if not enabled(frame) or not number(value) or value <= 0 then return end
    local name = frame:GetName()
    if name then
        for i = 1, frame:NumLines() do
            local line = _G[name .. "TextLeft" .. i]
            local content = line and line:GetText()
            if stringValue(content) and content:find("Item Level:", 1, true) then return end
        end
    end
    frame:AddLine(("Item Level: |cffffffff%.1f|r"):format(value), 1, 0.82, 0)
end
local function manualInspect()
    return InspectFrame and InspectFrame:IsShown()
end
local function publish(key, value)
    if not number(value) or value <= 0 then return end
    memo[key] = {level = value, expires = GetTime() + 300}
    local _, visible = currentPlayer(GameTooltip)
    if GameTooltip:IsShown() and visible == key then
        showLevel(GameTooltip, value)
        GameTooltip:Show()
    end
end
local function snapshot(unit)
    local links = {}
    for _, slot in ipairs(inventorySlots) do
        local ok, link = pcall(GetInventoryItemLink, unit, slot)
        if ok and stringValue(link) then links[slot] = link end
    end
    return links
end
local waiting = {}
local function evaluate(key, record)
    local total, filled = 0, 0
    for slot, link in pairs(record.links) do
        local level = getLevel(link)
        if not level then return end
        total = total + level
        filled = filled + 1
        if slot == 16 and not record.links[17] then
            local getter = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
            if getter then
                local ok, _, _, _, equip = pcall(getter, link)
                if ok and stringValue(equip) and equip == "INVTYPE_2HWEAPON" then total = total + level end
            end
        end
    end
    waiting[key] = nil
    if filled > 0 then publish(key, total / #inventorySlots) end
end
local function receive(key)
    if not active or not stringValue(key) or active.guid ~= key then return end
    local request = active
    active = nil
    if manualInspect() or InCombatLockdown() then return end
    local unit = request.token
    if readGUID(unit) ~= key then
        unit = currentPlayer(GameTooltip)
        if readGUID(unit) ~= key then return end
    end
    local getter = C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel
    local ok, value
    if getter then ok, value = pcall(getter, unit) end
    if ok and number(value) and value > 0 then
        publish(key, value)
    else
        local record = {links = snapshot(unit), expires = GetTime() + 10}
        waiting[key] = record
        evaluate(key, record)
        if waiting[key] and C_Item and C_Item.RequestLoadItemDataByID then
            for _, link in pairs(record.links) do
                local id = tonumber(link:match("item:(%d+)"))
                if id then pcall(C_Item.RequestLoadItemDataByID, id) end
            end
        end
    end
    if ClearInspectPlayer and not manualInspect() then pcall(ClearInspectPlayer) end
end
function M:ResetTooltipRow()
    wanted = nil
end
function M:OnUnit(frame)
    frame = frame or GameTooltip
    if not enabled(frame) then return end
    local unit, key = currentPlayer(frame)
    if not key then return end
    if key == readGUID("player") then
        showLevel(frame, ownAverage())
    else
        local entry = memo[key]
        if entry and entry.expires > GetTime() then
            showLevel(frame, entry.level)
        elseif frame == GameTooltip then
            wanted = key
        end
    end
end
local tick = 0
driver:SetScript("OnUpdate", function(_, elapsed)
    tick = tick + elapsed
    if tick < 0.2 then return end
    tick = 0
    local now = GetTime()
    if active and active.deadline <= now then active = nil end
    for key, record in pairs(waiting) do
        if record.expires <= now then waiting[key] = nil end
    end
    if not wanted or active or now < nextRequest or InCombatLockdown() or manualInspect()
        or not GameTooltip:IsShown() or not enabled(GameTooltip) then return end
    local unit, key = currentPlayer(GameTooltip)
    if key ~= wanted then wanted = nil; return end
    if waiting[key] then return end
    local entry = memo[key]
    if entry and entry.expires > now then wanted = nil; return end
    if not NotifyInspect or not CanInspect then return end
    local ok, allowed = pcall(CanInspect, unit)
    nextRequest = now + 1.5
    if not ok or not usable(allowed) or not allowed then return end
    active = {guid = key, token = unit, deadline = now + 4}
    if not pcall(NotifyInspect, unit) then active = nil end
end)
function M:Initialize()
    if self.initialized then return end
    self.initialized = true
    driver:RegisterEvent("INSPECT_READY")
    driver:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    driver:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    pcall(driver.RegisterEvent, driver, "PLAYER_AVG_ITEM_LEVEL_UPDATE")
    driver:SetScript("OnEvent", function(_, event, argument)
        if event == "INSPECT_READY" then
            receive(argument)
        elseif event == "GET_ITEM_INFO_RECEIVED" then
            for key, record in pairs(waiting) do evaluate(key, record) end
            if PaperDollFrame and PaperDollFrame:IsShown() then M:RefreshCharacter() end
        else
            M:RefreshCharacter()
        end
    end)
    if TooltipDataProcessor and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(frame)
            M:OnUnit(frame)
        end)
    end
    if PaperDollFrame_SetLevel then
        hooksecurefunc("PaperDollFrame_SetLevel", function() M:RefreshCharacter() end)
    end
    if PaperDollFrame then
        PaperDollFrame:HookScript("OnShow", function() M:RefreshCharacter() end)
    end
end
