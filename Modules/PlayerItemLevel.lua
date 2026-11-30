-- Player tooltip item level: native game API only.
local addon = BaziUI
local event = CreateFrame("Frame")
local results = {}
local outstanding
local nextInspect = 0

local function readable(value)
    return not (issecretvalue and issecretvalue(value))
        and (not canaccessvalue or canaccessvalue(value))
end

local function call(api, ...)
    if not api then return end
    local ok, value = pcall(api, ...)
    if ok and readable(value) then return value end
end

local function enabled()
    local p = addon.db and addon.db.profile
    return p and p.tooltip and p.tooltip.enabled ~= false and p.tooltip.itemLevel ~= false
end

local function subject(tip)
    if not tip or not tip.GetUnit or (tip.IsForbidden and tip:IsForbidden()) then return end
    local _, unit = tip:GetUnit()
    if not readable(unit) or type(unit) ~= "string" then return end
    if call(UnitIsPlayer, unit) ~= true then return end
    local guid = call(UnitGUID, unit)
    if type(guid) == "string" then return unit, guid end
end

local function valid(level)
    return readable(level) and type(level) == "number" and level > 0
end

local function draw(tip, level)
    if not enabled() or not valid(level) then return end
    if addon.TooltipUsesCompactUnitView and addon.TooltipUsesCompactUnitView(tip) then return end
    local name = tip:GetName()
    if not name then return end
    for i = 1, tip:NumLines() do
        local row = _G[name .. "TextLeft" .. i]
        local text = row and row:GetText()
        if readable(text) and type(text) == "string" and text:find("Item Level:", 1, true) then return end
    end
    tip:AddLine(("Item Level: |cffffffff%.1f|r"):format(level), 1, 0.82, 0.49)
    if addon.TooltipFonts then addon.TooltipFonts.Apply() end
end

local function inspectVisible(tip)
    if not enabled() or tip ~= GameTooltip then return end
    local unit, guid = subject(tip)
    if not guid then return end
    if call(UnitIsUnit, unit, "player") == true then
        if GetAverageItemLevel then
            local ok, total, equipped = pcall(GetAverageItemLevel)
            if ok then draw(tip, valid(equipped) and equipped or total) end
        end
        return
    end
    local now = GetTime()
    local record = results[guid]
    if record and now - record.at < 60 then draw(tip, record.level); return end
    if not (C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel and NotifyInspect) then return end
    if InCombatLockdown() or (InspectFrame and InspectFrame:IsShown()) then return end
    if now < nextInspect or (outstanding and now - outstanding.at < 5) then return end
    if call(CanInspect, unit) ~= true then return end
    nextInspect = now + 3
    outstanding = {guid = guid, at = now}
    if not pcall(NotifyInspect, unit) then outstanding = nil end
end

event:RegisterEvent("PLAYER_LOGIN")
event:SetScript("OnEvent", function(self, kind, guid)
    if kind == "PLAYER_LOGIN" then
        self:UnregisterEvent(kind)
        if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
            TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, inspectVisible)
            self:RegisterEvent("INSPECT_READY")
        end
        return
    end
    if not outstanding or not readable(guid) or guid ~= outstanding.guid then return end
    outstanding = nil
    if not enabled() or InCombatLockdown() or (InspectFrame and InspectFrame:IsShown()) then return end
    local unit, current = subject(GameTooltip)
    if current ~= guid or not GameTooltip:IsShown() then return end
    local level = call(C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel, unit)
    if valid(level) then
        results[guid] = {level = level, at = GetTime()}
        draw(GameTooltip, level)
        GameTooltip:Show()
    end
end)
