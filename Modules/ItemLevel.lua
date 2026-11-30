-- Character equipment labels and item tooltip levels.
local addon = BaziUI
addon.ItemLevel = addon.ItemLevel or {}
local M = addon.ItemLevel
local slots = {"HeadSlot","NeckSlot","ShoulderSlot","BackSlot","ChestSlot",
    "WristSlot","HandsSlot","WaistSlot","LegsSlot","FeetSlot",
    "Finger0Slot","Finger1Slot","Trinket0Slot","Trinket1Slot",
    "MainHandSlot","SecondaryHandSlot","RangedSlot"}
local labels, averageLabel = {}, nil
local eventFrame = CreateFrame("Frame")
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
function M:ResetTooltipRow() end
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
function M:Initialize()
    eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    eventFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    pcall(eventFrame.RegisterEvent,eventFrame,"PLAYER_AVG_ITEM_LEVEL_UPDATE")
    eventFrame:SetScript("OnEvent", function() M:RefreshCharacter() end)
    if PaperDollFrame_SetLevel then
        hooksecurefunc("PaperDollFrame_SetLevel",function() M:RefreshCharacter() end)
    end
    if PaperDollFrame then
        PaperDollFrame:HookScript("OnShow",function() M:RefreshCharacter() end)
    end
end
