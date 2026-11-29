local addon = BaziUI
local P = addon.PvP
local M = {}
P.Objectives = M
local frame
local preview = false
local movePreview = false
local previewIndex = 1
local scenarios = {
    {name="Warsong Gulch", rows={{"Alliance flag","Carried"},{"Horde flag","Carried"},{"Flag captures",1},{"Flag returns",2}}},
    {name="Arathi Basin", rows={{"Alliance resources",780},{"Horde resources",640},{"Bases assaulted",2},{"Bases defended",1}}},
    {name="Eye of the Storm", rows={{"Alliance resources",820},{"Horde resources",710},{"Flag captures",1},{"Controlled towers",2}}},
}
function M:GetPreviewScenario() return scenarios[previewIndex].name end
function M:NextPreviewScenario()
    previewIndex = previewIndex % #scenarios + 1
    self:Refresh()
    return self:GetPreviewScenario()
end
local function read(fn,...)
    if type(fn) ~= "function" then return end
    local ok,v = pcall(fn,...)
    if ok and not (issecretvalue and issecretvalue(v)) then return v end
end
function M.Settings()
    local profile = addon.db and addon.db.profile
    if not profile then return end
    profile.pvp = profile.pvp or {}
    if type(profile.pvp.objectives) ~= "table" then profile.pvp.objectives = {} end
    local cfg = profile.pvp.objectives
    for key, value in pairs({enabled=false,x=0,y=300,width=250}) do
        if cfg[key] == nil then cfg[key] = value end
    end
    return cfg
end
function M.GetFrame() return frame end
local function create()
    frame = CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
    frame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12})
    frame:SetBackdropColor(.045,.035,.055,.92)
    addon.Theme:PaintWindowEdge(frame)
    addon.Theme:TrackWindowBorder(frame,false)
    addon.Theme:AddDropShadow("UnitFrames",frame,frame)
    frame:EnableMouse(false)
    frame.title = frame:CreateFontString(nil,"OVERLAY","GameFontNormal")
    frame.title:SetPoint("TOP",0,-9)
    frame.rows = {}
    frame:Hide()
end
function M:Refresh()
    local cfg = self.Settings()
    if not cfg then
        if frame then frame:Hide() end
        return
    end
    if not frame then create() end
    local showingPreview = preview or movePreview
    local context = not showingPreview and P.GetContext()
    if not showingPreview and (not cfg.enabled or not context or context.kind ~= "pvp") then frame:Hide(); return end
    local rows = {}
    local function row(label,value)
        if issecretvalue and (issecretvalue(label) or issecretvalue(value)) then return end
        if type(label) == "string" and (type(value) == "string" or type(value) == "number") then
            rows[#rows+1] = {label,tostring(value)}
        end
    end
    if showingPreview then
        for _, entry in ipairs(scenarios[previewIndex].rows) do row(entry[1],entry[2]) end
    else
        local data = P.GetBattlegroundData()
        local objectives = data and data.objectives
        if type(objectives) == "table" then
            for _, entry in ipairs(objectives) do
                if type(entry) == "table" then row(entry.label,entry.value) end
            end
        end
        local carriers = P.GetFlagCarriers()
        for _, faction in ipairs({"Alliance","Horde"}) do
            local carrier = carriers[faction]
            if carrier then row(carrier.flagClassification.." flag",carrier.name or "Carried") end
        end
        local guid = read(UnitGUID,"player")
        local score = guid and read(C_PvP and C_PvP.GetScoreInfoByPlayerGuid,guid)
        if type(score) == "table" and type(score.stats) == "table" then
            for _, stat in ipairs(score.stats or {}) do
                local label,value = stat.name,stat.pvpStatValue
                if not (issecretvalue and (issecretvalue(label) or issecretvalue(value))) and type(label)=="string" and type(value)=="number" then row(label,value) end
            end
        end
    end
    if #rows == 0 then frame:Hide(); return end
    frame.title:SetText(showingPreview and scenarios[previewIndex].name or context.name)
    if not InCombatLockdown() then
        frame:SetWidth(cfg.width)
        if not (addon.Movers and addon.Movers.IsDragging and addon.Movers.IsDragging(frame)) then
            frame:ClearAllPoints()
            frame:SetPoint("CENTER",UIParent,"CENTER",cfg.x,cfg.y)
        end
    end
    for i,entry in ipairs(rows) do
        local line = frame.rows[i]
        if not line then
            line = frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
            line:SetPoint("TOPLEFT",12,-30-(i-1)*18)
            line:SetPoint("RIGHT",-12,0)
            line:SetJustifyH("LEFT")
            frame.rows[i] = line
        end
        line:SetText(entry[1]..": "..entry[2])
        line:Show()
    end
    for i=#rows+1,#frame.rows do frame.rows[i]:Hide() end
    frame:SetHeight(40+#rows*18)
    frame:Show()
end
function M:SetPreview(value)
    preview = value == true
    self:Refresh()
end
function M:SetMovePreview(value)
    movePreview = value == true
    self:Refresh()
end
local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent",function()
    C_Timer.NewTicker(1,function()
        local cfg=M.Settings()
        if preview or movePreview or (cfg and cfg.enabled) or (frame and frame:IsShown()) then M:Refresh() end
    end)
end)
