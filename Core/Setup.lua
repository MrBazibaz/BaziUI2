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
    frame:SetSize(540, 546)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    addon.Theme:Surface(frame, "Base", 19, "BACKGROUND", 1)
    local border = CreateFrame("Frame", nil, frame)
    border:SetAllPoints()
    border:EnableMouse(false)
    border:SetFrameLevel(frame:GetFrameLevel() + 4)
    addon.Theme:Surface(border, "WindowRim", 33, "OVERLAY")
    local gold = addon.Theme.colors.headerText
    local function heading(parent, caption, font)
        local text = label(parent, caption, font or "GameFontHighlight")
        text:SetTextColor(unpack(gold))
        return text
    end
    local function centered(text, y, inset)
        text:SetPoint("TOPLEFT", frame, "TOPLEFT", inset or 24, y)
        text:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -(inset or 24), y)
        text:SetJustifyH("CENTER")
        text:SetWordWrap(true)
    end
    local function divider(y)
        local line = frame:CreateTexture(nil, "ARTWORK")
        line:SetPoint("TOPLEFT", 28, y)
        line:SetPoint("TOPRIGHT", -28, y)
        line:SetHeight(1)
        line:SetColorTexture(gold[1], gold[2], gold[3], 0.28)
    end
    local logo = frame:CreateTexture(nil, "ARTWORK")
    logo:SetTexture("Interface\\AddOns\\BaziUI\\Assets\\Icons\\BaziUI_Emblem_256.png")
    logo:SetSize(76, 76)
    logo:SetPoint("TOP", 0, -18)
    centered(heading(frame, "Welcome to Bazi UI", "GameFontHighlightLarge"), -99)
    centered(label(frame, "Designed for World of Warcraft Forever", "GameFontHighlightSmall"), -125)
    divider(-145)
    centered(label(frame, "Bazi UI comes ready to play, with all main modules enabled by default."), -157, 30)
    local function information(title, body, y)
        local h = heading(frame, title)
        h:SetPoint("TOPLEFT", 28, y)
        local text = label(frame, body, "GameFontHighlightSmall")
        text:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -5)
        text:SetPoint("RIGHT", frame, "RIGHT", -28, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(true)
    end
    information("Recommended: Spoken", "For the best experience, we recommend using Spoken alongside Bazi UI for immersive NPC dialogue.", -187)
    information("First Use Guides", "Helpful guides introduce you to features as you play. Dismiss them individually or disable them in the settings.", -239)
    divider(-292)
    centered(heading(frame, "Select your screen resolution"), -303)
    local help = label(frame, "", "GameFontHighlightSmall")
    centered(help, -507)
    help:SetText("Type /bazi at any time to customize your experience.")
    local textures = {"Setup_2560x1440.tga", "Setup_1920x1080.tga"}
    for i, preset in ipairs(presets) do
        local card = CreateFrame("Button", nil, frame)
        card:SetSize(232, 174)
        card:SetPoint("TOPLEFT", 28 + (i - 1) * 252, -325)
        local layout = card:CreateTexture(nil, "ARTWORK")
        layout:SetAllPoints()
        layout:SetTexture("Interface\\AddOns\\BaziUI\\Assets\\Setup\\" .. textures[i])
        -- The square texture contains a centered 4:3 image with vertical padding.
        layout:SetTexCoord(0, 1, 0.125, 0.875)
        local edge = CreateFrame("Frame", nil, card, "BackdropTemplate")
        edge:SetAllPoints()
        edge:EnableMouse(false)
        edge:SetBackdrop({edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1})
        edge:SetBackdropBorderColor(gold[1], gold[2], gold[3], 0.38)
        card:SetScript("OnEnter", function()
            edge:SetBackdropBorderColor(gold[1], gold[2], gold[3], 1)
            layout:SetVertexColor(1, 0.94, 1)
        end)
        card:SetScript("OnLeave", function()
            edge:SetBackdropBorderColor(gold[1], gold[2], gold[3], 0.38)
            layout:SetVertexColor(1, 1, 1)
        end)
        card:SetScript("OnClick", function()
            local ok, reason = database:FinishSetup(preset)
            if not ok then
                help:SetText(reason or "Finish setup after combat.")
            end
        end)
    end
    centered(label(frame, "Bazi UI  |  v" .. tostring(addon.version or ""), "GameFontHighlightSmall"), -526)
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
