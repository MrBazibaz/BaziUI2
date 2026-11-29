local A, M = BaziUI, BaziUI.Movers
local pages = {
    Dashboard = "Dashboard", ["Smart Alerts"] = "Smart Alerts", Minimap = "Minimap", ["Minimap mail"] = "Minimap",
    ["World map"] = "Map", ["Quest tracker"] = "Quest", ["Quest timers"] = "Quest",
    ["Damage meter"] = "Combat", ["Damage meter 2"] = "Combat", Chat = "Chat",
    ["Friend notifications"] = "Chat", ["Whisper notification"] = "Chat",
    ["NPC dialogue"] = "Dialogue", ["Dialogue reader"] = "Dialogue",
    ["Bags / bank"] = "Inventory", ["Loot, Cleanup & Rolls"] = "Inventory",
    ["Tooltip anchor"] = "Tooltip", ["Enemy nameplate"] = "Nameplates",
    ["Friendly marker"] = "Nameplates", ["NPC nameplate text"] = "Nameplates",
    Player = "UnitFrames", Target = "UnitFrames", Focus = "UnitFrames",
    ["Pet frame"] = "UnitFrames", ["Target of target"] = "UnitFrames",
    ["Experience bar"] = "ActionBars", ["Reputation bar"] = "ActionBars",
}
local function spec(label, frame, settings, apply, fields, options)
    options = options or {}
    options.label = label
    local group = label:match("^(%S+)")
    local grouped = group == "Party" or group == "Raid" or group == "Boss"
    options.optionsPage = options.optionsPage or pages[label] or (grouped and "UnitFrames" or "HUD")
    options.frame = type(frame) == "function" and frame or function() return _G[frame] end
    options.settings, options.apply, options.fields = settings, apply, fields
    M.Register(options)
end
local function profile(key) return function() return A.db.profile[key] end end
local function visible(frame) return frame and frame:IsVisible() and frame end
local function width(minimum, maximum) return {"width", "Width", minimum, maximum} end
local function height(minimum, maximum) return {"height", "Height", minimum, maximum} end
local scale = {"scale", "Scale %", 50, 175}
local function growth(cfg) return cfg.growUp and "BOTTOM" or "TOP", "CENTER" end
M.RegisterLayout(function(enabled)
    for _, key in ipairs({"UnitFrames", "PartyFrames", "RaidFrames", "BossFrames"}) do
        local module = A[key]
        if module and module.Refresh then module:Refresh() end
    end
    for _, key in ipairs({"CastBars", "HUDAmmo", "QuestTracker", "DamageMeter", "Dialogue"}) do
        local module = A[key]
        if module and module.Refresh then module.Refresh() end
    end
    if A.Inventory.MoversLayout then A.Inventory.MoversLayout(enabled) end
    if A.ActionBars and A.ActionBars.RefreshMoverExperience then A.ActionBars:RefreshMoverExperience() end
end)

local dashboard = A.Dashboard
spec("Dashboard", dashboard.GetFrame, dashboard.Settings, dashboard.Render, {
    width(145, 550), {"maxHeight", "Maximum height", 90, 700}, scale, {"spacing", "Widget spacing", 0, 24},
    {"maxWidgets", "Widgets", 1, 15},
})

local alerts = A.SmartAlerts
if alerts then
    spec("Smart Alerts", alerts.GetFrame, alerts.Settings, alerts.Render, {
        width(170, 550), scale, {"maximum", "Visible alerts", 1, 10},
    })
end

local bars = A.ActionBars
local function applyBars() bars:Apply() end
for index, def in ipairs(bars.bars) do
    local function settings() return bars:Settings().bars[def.key] end
    local function frame()
        local root = bars:Settings()
        if root.enabled and settings().visible then
            return index <= 8 and bars.GetOwnedMoverFrame(index) or _G[def.frame] or _G[def.fallback or def.frame]
        end
    end
    local fields = {scale}
    if index <= 8 then
        fields = {scale, {"buttonSize", "Button size", 12, 100}, {"buttons", "Buttons (0 = all)", 0, 12},
            {"rows", "Rows", 0, 12}, {"columns", "Columns (0 = auto)", 0, 12}, {"spacing", "Spacing", -15, 30}}
    elseif def.prefix then
        fields = {scale, {def.key == "pet" and "petButtonSize" or "nativeButtonSize", "Button size", 0, 100},
            {"rows", "Rows", 0, 12}, {"nativeSpacing", "Spacing", 0, 30}}
    end
    spec(def.title, frame, settings, applyBars, fields, {optionsPage = "ActionBars"})
end
for _, reputation in ipairs({false, true}) do
    spec(reputation and "Reputation bar" or "Experience bar", function() return bars.GetExperienceMoverFrame(reputation) end,
        function() return bars:Settings().experience end, applyBars, {width(100, 1500), height(4, 60)},
        {y = reputation and "reputationY" or "y", scaled = true})
end

local unitFields = {{"barWidth", "Bar width", 100, 400}, {"hpHeight", "Health height", 12, 45},
    {"powerHeight", "Power height", 4, 30}, {"portraitSize", "Portrait size", 36, 90},
    {"portraitX", "Portrait X", -150, 150}, {"portraitY", "Portrait Y", -100, 100}}
local units = {{"player", "Player"}, {"target", "Target"}, {"focus", "Focus"}, {"pet", "Pet frame"}, {"targettarget", "Target of target"}}
for _, unit in ipairs(units) do
    spec(unit[2], "BaziUI_Unit_" .. unit[1], function() return A.UnitFrames.GetMoverSettings(unit[1]) end,
        function() A.UnitFrames:Refresh() end, unitFields, {scaled = true})
end
for _, group in ipairs({{"Party", "party", 4}, {"Raid", "raid", 40}, {"Boss", "boss", 5}}) do
    local name, key, count = unpack(group)
    local module = A[name .. "Frames"]
    local function settings()
        local root = A.db.profile.unitframes
        return root and root.groups and root.groups[key]
    end
    local function apply() module:Refresh() end
    local prefix = "BaziUI_" .. name .. "Exact_" .. key
    local function groupFrame()
        for i = 1, count do
            local frame = visible(_G[prefix .. i])
            if frame then return frame end
        end
    end
    local function related()
        local result = {}
        for i = 1, count do
            local frame = visible(_G[prefix .. i])
            if frame then result[#result + 1] = frame end
        end
        return result
    end
    spec(name .. " group", groupFrame, settings, apply,
        {{"spacing", "Spacing", 0, 80}, {"verticalSpacing", "Row spacing", 0, 80}, {"columns", "Columns", 1, 8},
            {"scale", "Scale %", 50, 175, 100}},
        {related = related, overlayWhenSelected = true, invertY = key == "raid", scaled = true, position = function()
            local cfg = settings() or {}
            return cfg.x or (key == "boss" and 300 or key == "raid" and 80 or 0),
                cfg.y or (key == "boss" and 180 or key == "raid" and 150 or 0)
        end})
    for index = 1, count do
        spec(name .. " " .. index, prefix .. index, function()
            local groupSettings = settings()
            return groupSettings and groupSettings.members and groupSettings.members[index]
        end, apply, unitFields, {x = "offsetX", y = "offsetY", scaled = true})
    end
end

local hud = A.HUD
for _, entry in ipairs({{"durability", "Durability", "DurabilityFrame"}, {"vehicle", "Vehicle exit", "MainMenuBarVehicleLeaveButton"},
    {"buffs", "Buffs", "BuffFrame"}, {"debuffs", "Debuffs", "DebuffFrame"}, {"ammo", "Hunter ammunition", "BaziUIAmmo"}}) do
    local key, label, frame = unpack(entry)
    local apply, fields, scaled = hud.RefreshNative, nil, true
    if key == "ammo" then
        apply, fields, scaled = A.HUDAmmo.Refresh, {width(55, 400), height(20, 150), scale, {"iconSize", "Icon size", 10, 80}}, false
    elseif key == "buffs" or key == "debuffs" then
        apply, fields = A.HUDAuras.Refresh, {{"size", "Icon size", 12, 70}, {"rows", "Rows", 1, 10}, {"columns", "Columns", 1, 20}}
    end
    spec(label, function() return _G[frame] end,
        function() return hud.Settings(key) end, apply, fields, {scaled = scaled})
end
for _, entry in ipairs({{"player", "Player cast bar"}, {"target", "Target cast bar"}, {"breath", "Breath"}, {"fatigue", "Fatigue"}}) do
    local key = entry[1]
    local function attached()
        return (key == "player" or key == "target") and hud.Settings(key).attachToUnitFrame ~= false and A.UnitFrames.GetCastBarAnchor(key)
    end
    spec(entry[2], function() return A.CastBars.GetMoverFrame(key) end, function() return hud.Settings(key) end,
        A.CastBars.Refresh, {width(80, 800), height(12, 72), {"iconSize", "Icon size", 12, 70}},
        {saved = {"x", "y", "unitX", "unitY"}, scaled = true,
            position = function()
                local cfg = hud.Settings(key)
                if attached() then return cfg.unitX, cfg.unitY end
                return cfg.x, cfg.y
            end,
            setPosition = function(x, y)
                local cfg = hud.Settings(key)
                if attached() then cfg.unitX, cfg.unitY = x, y else cfg.x, cfg.y = x, y end
                local frame = A.CastBars.GetMoverFrame(key)
                if frame then frame.positionX = nil end
                A.CastBars.Refresh()
            end})
end

spec("Quest tracker", "BaziUIQuestTracker", A.QuestTracker.Settings, A.QuestTracker.RefreshPosition,
    {width(150, 700), {"maxHeight", "Maximum height", 80, 750}}, {
        saved = {"position"}, position = A.QuestTracker.GetPosition, setPosition = A.QuestTracker.SetCoordinates,
        inactiveAnchor = function(cfg) return cfg.growUp and "BOTTOMLEFT" or "TOPLEFT", "BOTTOMLEFT" end,
    })
spec("Quest timers", "BaziUIQuestTimers", A.QuestTracker.Settings, A.QuestTracker.RefreshTimers,
    {{"timerWidth", "Width", 130, 650}}, {x = "timerX", y = "timerY"})
for index = 1, 2 do
    spec(index == 1 and "Damage meter" or "Damage meter 2", index == 1 and "BaziUIDamageMeter" or "BaziUIDamageMeter2",
        function()
            if index == 1 or A.DamageMeter.HasSecondWindow() then return A.DamageMeter.Settings(index) end
        end, A.DamageMeter.Refresh,
        {width(150, 660), {"rows", "Rows", 1, 20}, {"barHeight", "Row height", 10, 50}}, {scaled = true})
end

local function applyMinimap() A.Minimap:Apply() end
local function minimapPosition()
    local cfg, cluster = A.db.profile.minimap, _G.Minimap or _G.MinimapCluster
    if cfg.x and cfg.y then return cfg.x, cfg.y end
    local x, y
    if M.CanMeasure(cluster) then x, y = cluster:GetCenter() else cluster = nil end
    local ratio = cluster and cluster:GetEffectiveScale() / UIParent:GetEffectiveScale() or 1
    return (x or 0) * ratio - UIParent:GetWidth() / 2, (y or 0) * ratio - UIParent:GetHeight() / 2
end
spec("Minimap", function() return A.db.profile.minimap.enabled and MinimapCluster end, profile("minimap"), applyMinimap,
    {{"mapScale", "Scale %", 70, 150, 100}, {"iconScale", "Icon scale %", 100, 250, 100}}, {position = minimapPosition, setPosition = function(x, y)
        local cfg = A.db.profile.minimap
        cfg.x, cfg.y = x, y
        applyMinimap()
    end})
spec("Minimap mail", function()
    local cluster = _G.MinimapCluster
    return cluster and (cluster.IndicatorFrame and cluster.IndicatorFrame.MailFrame or _G.MiniMapMailFrame)
end, profile("minimap"), applyMinimap, nil, {x = "mailX", y = "mailY", scaled = true, position = function()
    local cfg = A.db.profile.minimap
    return cfg.mailX or 40, cfg.mailY or 8
end})

-- Keep the native instance indicator's visibility and tooltip intact.
local instancePreview, instanceQueued, instancePlacing, manualPreview
local originalPoints = setmetatable({}, {__mode = "k"})
local instanceWatched = setmetatable({}, {__mode = "k"})
local function instanceFrame()
    local cluster = _G.MinimapCluster
    return _G.QueueStatusButton or (cluster and cluster.QueueStatusButton)
end
local function instanceSettings()
    local profile = A.db.profile
    profile.instanceIndicator = profile.instanceIndicator or {}
    local cfg = profile.instanceIndicator
    if cfg.enabled == nil then cfg.enabled = cfg.x ~= nil end
    cfg.scale = cfg.scale or 100
    return cfg
end
local function instancePosition()
    local cfg = instanceSettings()
    if cfg.x ~= nil and cfg.y ~= nil then return cfg.x, cfg.y end
    local frame = instanceFrame()
    if M.CanMeasure(frame) then
        local x, y = frame:GetCenter()
        local ratio = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
        if x and y then return x*ratio-UIParent:GetWidth()/2, y*ratio-UIParent:GetHeight()/2 end
    end
    return UIParent:GetWidth()/2-180, UIParent:GetHeight()/2-90
end
local function placeInstance(frame, x, y)
    if not frame or M.IsDragging(frame) then return end
    local ratio = UIParent:GetEffectiveScale()/frame:GetEffectiveScale()
    local p, parent, side, ox, oy = frame:GetPoint(1)
    if p == "CENTER" and parent == UIParent and side == "CENTER" and ox == x*ratio and oy == y*ratio and frame:GetNumPoints() == 1 then return end
    instancePlacing = true
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", x*ratio, y*ratio)
    instancePlacing = false
end
local refreshInstance
local function queueInstance()
    if instanceQueued or instancePlacing then return end
    instanceQueued = true
    C_Timer.After(0, function() instanceQueued = false; refreshInstance() end)
end
refreshInstance = function()
    if not A.db or InCombatLockdown() then return end
    local frame, cfg = instanceFrame(), instanceSettings()
    if frame and not instanceWatched[frame] then
        instanceWatched[frame] = true
        hooksecurefunc(frame, "SetPoint", queueInstance)
        frame:HookScript("OnShow", queueInstance)
        frame:HookScript("OnHide", queueInstance)
    end
    local x,y = instancePosition()
    if frame and cfg.enabled then
        if not originalPoints[frame] then
            local points = {}
            for i=1,frame:GetNumPoints() do points[i] = {frame:GetPoint(i)} end
            originalPoints[frame] = points
            points.scale = frame:GetScale()
            points.strata = frame:GetFrameStrata()
            points.level = frame:GetFrameLevel()
        end
        frame:SetFrameStrata("FULLSCREEN")
        frame:SetFrameLevel(math.max(40, originalPoints[frame].level))
        frame:SetScale(originalPoints[frame].scale * cfg.scale / 100)
        placeInstance(frame,x,y)
    elseif frame and originalPoints[frame] then
        instancePlacing = true
        frame:ClearAllPoints()
        for _, point in ipairs(originalPoints[frame]) do frame:SetPoint(unpack(point,1,5)) end
        frame:SetScale(originalPoints[frame].scale)
        frame:SetFrameStrata(originalPoints[frame].strata)
        frame:SetFrameLevel(originalPoints[frame].level)
        originalPoints[frame] = nil
        instancePlacing = false
    end
    local show = manualPreview or (M.IsActive() and cfg.enabled and not visible(frame))
    if show and frame and not instancePreview then
        instancePreview = CreateFrame("Frame", nil, UIParent)
        instancePreview:SetSize(frame:GetSize())
        instancePreview:SetFrameStrata("FULLSCREEN")
        instancePreview:SetFrameLevel(40)
        instancePreview:EnableMouse(false)
        local art = instancePreview:CreateTexture(nil,"ARTWORK")
        art:SetAllPoints()
        local source = frame.Eye or frame.Icon or (frame.GetNormalTexture and frame:GetNormalTexture())
        if source and source.GetTexture then
            local atlas = source.GetAtlas and source:GetAtlas()
            if atlas then art:SetAtlas(atlas) else art:SetTexture(source:GetTexture()); art:SetTexCoord(source:GetTexCoord()) end
        else
            art:SetTexture("Interface\\LFGFrame\\LFG-Eye")
            art:SetTexCoord(0, 0.125, 0, 0.25)
        end
    end
    if instancePreview then
        instancePreview:SetShown(not not show)
        if show then
            instancePreview:SetScale((frame and (originalPoints[frame] and originalPoints[frame].scale or frame:GetScale()) or 1) * cfg.scale / 100)
            placeInstance(instancePreview,x,y)
        end
    end
end
A.HUD.InstanceSettings = instanceSettings
A.HUD.RefreshInstance = refreshInstance
A.HUD.InstancePosition = instancePosition
function A.HUD.PreviewInstance(show)
    if show == nil then show = not manualPreview end
    manualPreview = show
    if not show and instancePreview then instancePreview:Hide() end
    refreshInstance()
    return show
end
M.RegisterLayout(refreshInstance)
spec("Queue Status", function()
    if instanceSettings().enabled then return visible(instanceFrame()) or visible(instancePreview) end
end, instanceSettings, refreshInstance, {{"scale", "Scale %", 50, 200, 100}}, {optionsPage = "HUD", position = instancePosition})
local instanceEvents = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","ADDON_LOADED"}) do
    instanceEvents:RegisterEvent(event)
end
instanceEvents:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        if instancePreview then instancePreview:Hide() end
    else queueInstance() end
end)

local flagCarriers = A.PvP.FlagCarriers
local function refreshFlagCarriers()
    local cfg = flagCarriers.Settings()
    flagCarriers:SetMovePreview(M.IsActive() and cfg and cfg.enabled)
end
M.RegisterLayout(refreshFlagCarriers)
for _, faction in ipairs({"Alliance", "Horde"}) do
    local function settings()
        local cfg = flagCarriers.Settings()
        return cfg and cfg[faction]
    end
    spec("Flag Carrier - "..faction, function()
        local cfg = flagCarriers.Settings()
        if cfg and cfg.enabled then return visible(flagCarriers.GetFrame(faction)) end
    end, settings, function() flagCarriers:Refresh() end, nil, {optionsPage = "PvP", position = function()
        local own = settings()
        return own.x, own.y
    end, setPosition = function(x,y)
        local own = settings()
        own.x, own.y = x,y
        flagCarriers:Refresh()
    end})
end

local objectives = A.PvP.Objectives
M.RegisterLayout(function()
    local cfg = objectives.Settings()
    objectives:SetMovePreview(M.IsActive() and cfg and cfg.enabled)
end)
spec("PvP Objectives", function()
    local cfg = objectives.Settings()
    if cfg and cfg.enabled then return visible(objectives.GetFrame()) end
end, objectives.Settings, function() objectives:Refresh() end,
    {width(160,500)}, {optionsPage = "PvP", position = function()
        local cfg = objectives.Settings()
        return cfg.x, cfg.y
    end, setPosition = function(x,y)
        local cfg = objectives.Settings()
        cfg.x, cfg.y = x,y
        objectives:Refresh()
    end})

local function worldConfig() A.db.profile.worldMap = A.db.profile.worldMap or {}; return A.db.profile.worldMap end
local function worldPosition()
    local stored = worldConfig().position
    if stored then return stored[3], stored[4] end
    local world = _G.WorldMapFrame
    if not M.CanMeasure(world) then return 0, 0 end
    local _, _, _, x, y = world:GetPoint(1)
    return x or 0, y or 0
end
spec("World map", "WorldMapFrame", worldConfig, A.Map.ApplyMoverPosition, nil, {
    saved = {"position"}, scaled = true, position = worldPosition,
    inactiveAnchor = function(cfg)
        local point = cfg.position
        return point and point[1] or "CENTER", point and point[2] or "CENTER"
    end,
    canDrag = function() return WorldMapFrame and not WorldMapFrame:IsMaximized() end,
    setPosition = function(x, y)
        local cfg = worldConfig()
        local stored, world = cfg.position, _G.WorldMapFrame
        local point, relative = "CENTER", "CENTER"
        if stored then point, relative = stored[1], stored[2]
        elseif M.CanMeasure(world) and not world:IsMaximized() then point, _, relative = world:GetPoint(1) end
        cfg.position = {point or "CENTER", relative or "CENTER", x, y}
        A.Map.ApplyMoverPosition()
    end})

local chat = A.Chat
local function applyChat(cfg) chat.Resize.ApplyMoverLayout(cfg or chat.Resize.GetLayout()) end
spec("Chat", function() return DEFAULT_CHAT_FRAME end, function() return chat.Resize.GetLayout() end, applyChat,
    {width(220, 1300), height(65, 700)}, {
        x = "left", y = "top", scaled = true,
        setPosition = function(x, y)
            local cfg = chat.Resize.GetLayout()
            cfg.left, cfg.top = x, y
            chat.Resize.ApplyMoverLayout(cfg)
        end,
    })
spec("Friend notifications", function() return chat.Settings().friendToastPosition and chat.FriendToasts.GetMoverFrame() end,
    chat.Settings, chat.FriendToasts.Refresh, nil, {x = "friendToastX", y = "friendToastY", position = function()
        local cfg = chat.Settings()
        return cfg.friendToastX or -380, cfg.friendToastY or -205
    end})
spec("Whisper notification", chat.Whispers.GetMoverFrame, chat.Settings, chat.Whispers.ApplyMoverPosition, nil, {
    saved = {"whisperToastPos"}, scaled = true,
    inactiveAnchor = function() return "BOTTOMLEFT", "BOTTOMLEFT" end,
    position = function()
        local pos, toast = chat.Settings().whisperToastPos, chat.Whispers.GetMoverFrame()
        if pos then return pos.x, pos.y end
        if M.CanMeasure(toast) then return toast:GetLeft() or 0, toast:GetBottom() or 0 end
        local dock = _G.GENERAL_CHAT_DOCK
        if M.CanMeasure(dock) then return dock:GetLeft() or 0, (dock:GetTop() or 0) + 10 end
        return 0, 10
    end,
    setPosition = function(x, y)
        chat.Settings().whisperToastPos = {x = x, y = y}
        chat.Whispers.ApplyMoverPosition()
    end,
})

local dialogue = A.Dialogue
spec("NPC dialogue", function() return dialogue.GetMoverFrame(false) end, dialogue.Settings, dialogue.Refresh, {scale}, {scaled = true})
spec("Dialogue reader", function() return dialogue.GetMoverFrame(true) end, dialogue.Settings, dialogue.Refresh,
    {scale, {"readerMaxHeight", "Maximum height", 220, 600}}, {x = "readerX", y = "readerY", scaled = true,
        inactiveAnchor = function(cfg) return cfg.readerGrowUp and "BOTTOM" or "TOP", "CENTER" end})

local inventory = A.Inventory
spec("Bags / bank", "BaziUIInventory", inventory.Settings, inventory.UpdateWindows, {
    {"columns", "Bag columns", 4, 30}, {"bankColumns", "Bank columns", 4, 30}, {"guildColumns", "Guild columns", 4, 30},
    {"size", "Slot size", 18, 66},
}, {inactiveAnchor = growth})
local function applyLoot()
    inventory.ResetLootPosition()
    inventory.RefreshLoot()
    inventory.RefreshRolls()
    inventory.RefreshCleanup()
end
spec("Loot, Cleanup & Rolls", function()
    return visible(inventory.VisibleLoot()) or visible(inventory.GetRollMoverFrame()) or visible(inventory.GetCleanupMoverFrame())
end, inventory.Settings, applyLoot, {{"lootWidth", "Width", 345, 800}}, {x = "lootX", y = "lootY",
    inactiveAnchor = function() return "TOP", "CENTER" end})
spec("Tooltip anchor", function()
    return A.db.profile.tooltip.anchor ~= "mouse" and GameTooltip
end, profile("tooltip"), function() A.Tooltip:Apply() end, {{"scale", "Scale %", 50, 200, 100}},
    {scaled = true, positionOnly = true, inactiveAnchor = function() return "BOTTOMRIGHT", "BOTTOMRIGHT" end,
        position = function()
            local cfg = A.db.profile.tooltip
            return cfg.x or -30, cfg.y or 130
        end})

local function nameplates() A.Nameplates:Apply() end
spec("Enemy nameplate", A.EnemyNameplates.GetMoverFrame, profile("nameplates"), nameplates,
    {{"enemyWidth", "Width", 70, 350}, {"enemyHeight", "Height", 8, 55},
        {"enemyScale", "Scale %", 50, 175, 100}},
    {x = "enemyPlateX", y = "enemyPlateY", scaled = true, positionOnly = true})
spec("Friendly marker", function() return A.Nameplates.GetMoverFrame(false) end, profile("nameplates"), nameplates,
    nil, {x = "friendlyX", y = "friendlyY", scaled = true, positionOnly = true, position = function()
        local cfg = A.db.profile.nameplates
        return cfg and cfg.friendlyX or 0, cfg and cfg.friendlyY or 20
    end})
spec("NPC nameplate text", function() return A.Nameplates.GetMoverFrame(true) end, profile("nameplates"), nameplates,
    nil, {x = "friendlyTextX", y = "friendlyTextY", scaled = true, positionOnly = true})
