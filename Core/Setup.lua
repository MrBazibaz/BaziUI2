local addon = BaziUI
local database = addon.Database
local presets = {"2560 x 1440", "1920 x 1080"}
local window

local function label(parent, caption, font)
    local text = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    text:SetText(caption)
    return text
end

local function build()
    local frame = CreateFrame("Frame", "BaziUIFirstSetup", UIParent)
    frame:SetSize(474, 260)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    local fill = frame:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    fill:SetColorTexture(0.085, 0.055, 0.085, 0.98)
    addon.Theme:CreateFrameBorder(frame, frame, frame)
    label(frame, "Choose your Bazi UI layout", "GameFontNormalLarge"):SetPoint("TOPLEFT", 24, -22)
    local help = label(frame, "", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", 24, -54)
    help:SetText("Choose your screen resolution to apply a ready-to-play layout.")
    for i, preset in ipairs(presets) do
        local card = addon.Theme:CreateButton(frame, preset, 201, 31)
        card:SetPoint("TOPLEFT", 24 + (i - 1) * 225, -197)
        local layout = card:CreateTexture(nil, "ARTWORK")
        layout:SetSize(188, 91)
        layout:SetPoint("BOTTOM", card, "TOP", 0, 7)
        layout:SetColorTexture(0.28, 0.16, 0.22, 1)
        card:SetHitRectInsets(0, 0, -98, 0)
        card:SetScript("OnClick", function()
            if not BaziUIDB.profiles[preset] then
                help:SetText("This layout is not available yet.")
                return
            end
            if not database:FinishSetup(preset) then
                help:SetText("Finish setup after combat.")
            end
        end)
    end
    return frame
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(self)
    if not addon.db or not database:PendingSetup() or InCombatLockdown() then return end
    self:UnregisterAllEvents()
    window = window or build()
    window:Show()
end)
