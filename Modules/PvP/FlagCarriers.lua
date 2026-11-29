local addon = BaziUI
local P = addon.PvP
local M = {}
P.FlagCarriers = M
local frames = {}
local preview = false
local movePreview = false
function M.GetFrame(faction) return frames[faction] end

local function settings()
    local profile = addon.db and addon.db.profile
    if not profile then return end
    profile.pvp = profile.pvp or {}
    profile.pvp.flagCarriers = profile.pvp.flagCarriers or {enabled = false}
    local cfg = profile.pvp.flagCarriers
    for _, faction in ipairs({"Alliance", "Horde"}) do
        local defaults = {x = faction == "Alliance" and -120 or 120, y = 200,
            barWidth = 160, hpHeight = 24, powerHeight = 9, portraitSize = 48,
            portraitSide = faction == "Alliance" and "LEFT" or "RIGHT"}
        if type(cfg[faction]) ~= "table" then cfg[faction] = {} end
        for key,value in pairs(defaults) do
            if cfg[faction][key] == nil then cfg[faction][key] = value end
        end
    end
    return cfg
end
M.Settings = settings

local function clone(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for k,v in pairs(value) do copy[k] = clone(v) end
    return copy
end

function M:CopyPartyLayout(faction, index)
    local cfg = settings()
    local group = addon.db.profile.unitframes and addon.db.profile.unitframes.groups
    group = group and group.party
    if not cfg or not cfg[faction] or not group then return end
    local source = group.members and (group.members[index] or group.members["party"..index])
    if not source then return end
    local own = cfg[faction]
    local excluded = {x=true,y=true,point=true,relativePoint=true,unit=true,enabled=true,members=true,frames=true}
    local appearance = {}
    for k,v in pairs(group) do
        if not excluded[k] then appearance[k] = clone(v) end
    end
    for k,v in pairs(source) do
        if not excluded[k] then appearance[k] = clone(v) end
    end
    -- Keep an independent full appearance snapshot for the shared party renderer.
    own.partyAppearance = appearance
    for k,v in pairs(appearance) do own[k] = clone(v) end
    if appearance.width then own.barWidth = appearance.width end
    self:Refresh()
end

local function read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok and not (issecretvalue and issecretvalue(value)) then return value end
end

local function updateExtras(f, unit, own, simulated)
    local function updateRow(icons, filter, enabled, sampleCount, sampleIcon)
        local count = 0
        if enabled then
            for i=1,6 do
                local aura = not simulated and unit and read(C_UnitAuras and C_UnitAuras.GetAuraDataByIndex,unit,i,filter)
                if not simulated and not aura then break end
                local texture = simulated and i <= sampleCount and sampleIcon or (type(aura) == "table" and aura.icon)
                if not (issecretvalue and issecretvalue(texture)) and texture then
                    count = count + 1
                    local icon = icons[count]
                    if icon.lastTexture ~= texture then
                        icon.texture:SetTexture(texture)
                        icon.lastTexture = texture
                    end
                    local duration = simulated and 30 or aura and aura.duration
                    local expires = simulated and f.previewExpires or aura and aura.expirationTime
                    if not (issecretvalue and (issecretvalue(duration) or issecretvalue(expires))) and type(duration)=="number" and type(expires)=="number" and duration>0 and expires>GetTime() then
                        if icon.expires ~= expires or icon.duration ~= duration then
                            icon.cooldown:SetCooldown(expires-duration,duration)
                        end
                        icon.expires, icon.duration = expires, duration
                    else
                        icon.cooldown:Clear()
                        icon.expires, icon.duration = nil, nil
                        icon.timer:SetText("")
                    end
                    icon.showTimer = own.showAuraTimers ~= false
                    icon:Show()
                end
            end
        end
        for i=count+1,6 do icons[i]:Hide() end
    end
    if simulated then
        if not f.previewExpires or f.previewExpires<=GetTime() then f.previewExpires=GetTime()+30 end
    else f.previewExpires=nil end
    updateRow(f.buffs,"HELPFUL",own.showBuffs ~= false,2,135940)
    updateRow(f.debuffs,"HARMFUL",own.showDebuffs ~= false,3,136207)
    local name, _, _, startMS, endMS
    local channel = false
    if unit and own.showCastbar ~= false then
        local function cast(fn)
            if type(fn) ~= "function" then return end
            local ok,n,t,icon,s,e = pcall(fn,unit)
            if ok and not (issecretvalue and (issecretvalue(n) or issecretvalue(s) or issecretvalue(e))) then return n,t,icon,s,e end
        end
        name, _, _, startMS, endMS = cast(UnitCastingInfo)
        if not name then name, _, _, startMS, endMS = cast(UnitChannelInfo); channel = name ~= nil end
    end
    if simulated and own.showCastbar ~= false then name,startMS,endMS="Preview cast",0,1000 end
    if name and type(startMS)=="number" and type(endMS)=="number" and endMS>startMS then
        f.cast:SetMinMaxValues(0,endMS-startMS)
        f.cast:SetValue(simulated and 650 or math.max(0,math.min(endMS-startMS,channel and endMS-GetTime()*1000 or GetTime()*1000-startMS)))
        f.cast.channel = channel
        f.cast.startMS = not simulated and startMS or nil
        f.cast.endMS = endMS
        f.cast.label:SetText(name)
        f.cast:Show()
    else f.cast:Hide() end
end

local function create(faction)
    local f = CreateFrame("Frame", nil, UIParent)
    f:Hide()
    f:EnableMouse(false)
    local border = CreateFrame("Frame", nil, f, "BackdropTemplate")
    border:SetAllPoints()
    border:SetBackdrop({edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", edgeSize=12})
    addon.Theme:PaintWindowEdge(border)
    addon.Theme:TrackWindowBorder(border,false)
    addon.Theme:AddDropShadow("UnitFrames",f,border)
    border:SetFrameLevel(f:GetFrameLevel()+5)
    f.border = border
    for _, key in ipairs({"health","power"}) do
        local bar = CreateFrame("StatusBar", nil, f)
        bar:SetStatusBarTexture("Interface\\AddOns\\BaziUI\\Assets\\Bars\\BaziGradientRight.tga")
        local bg = bar:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(.085,.065,.045,1)
        f[key] = bar
    end
    f.name = f.health:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    f.name:SetPoint("CENTER")
    f.name:SetTextColor(1,1,1)
    f.badge = f:CreateTexture(nil,"OVERLAY")
    f.badge:SetTexture("Interface\\TargetingFrame\\UI-PVP-" .. faction)
    f.flag = f:CreateTexture(nil,"OVERLAY")
    f.flag:SetSize(20,20)
    f.flag:SetPoint("BOTTOM",f.badge,"TOP",0,-4)
    f.level = f:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    f.level:SetPoint("BOTTOM",f.badge,"BOTTOM",0,0)
    f.level:SetTextColor(1,1,1)
    f.marker = f:CreateTexture(nil,"OVERLAY")
    f.marker:SetSize(18,18)
    f.marker:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    f.marker:SetPoint("TOP",f.health,"TOP",0,12)
    f.leader = f:CreateTexture(nil,"OVERLAY")
    f.leader:SetSize(14,14)
    f.leader:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
    f.leader:SetPoint("LEFT",f.health,"LEFT",2,0)
    f.cast = CreateFrame("StatusBar",nil,f)
    f.cast:SetStatusBarTexture("Interface\\AddOns\\BaziUI\\Assets\\Bars\\BaziGradientRight.tga")
    f.cast:SetStatusBarColor(.72,.49,.18)
    local castBG = f.cast:CreateTexture(nil,"BACKGROUND")
    castBG:SetAllPoints()
    castBG:SetColorTexture(.085,.065,.045,1)
    local castBorder = CreateFrame("Frame",nil,f.cast,"BackdropTemplate")
    castBorder:SetPoint("TOPLEFT",-2,2)
    castBorder:SetPoint("BOTTOMRIGHT",2,-2)
    castBorder:SetBackdrop({edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=8})
    addon.Theme:PaintWindowEdge(castBorder)
    addon.Theme:TrackWindowBorder(castBorder,false)
    castBorder:SetFrameLevel(f.cast:GetFrameLevel()+2)
    
    f.cast.label = f.cast:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    f.cast.label:SetPoint("CENTER")
    f.cast:SetScript("OnUpdate",function(self)
        if self.startMS then
            local duration = self.endMS-self.startMS
            self:SetValue(math.max(0,math.min(duration,self.channel and self.endMS-GetTime()*1000 or GetTime()*1000-self.startMS)))
        end
    end)
    f.cast:Hide()
    f.debuffs = {}
    f.buffs = {}
    local function makeAura(i,y)
        local icon = CreateFrame("Frame",nil,f)
        icon:SetSize(18,18)
        icon:SetPoint("BOTTOMLEFT",f,"TOPLEFT",(i-1)*20,y)
        icon.texture = icon:CreateTexture(nil,"ARTWORK")
        icon.texture:SetAllPoints()
        icon.cooldown = CreateFrame("Cooldown",nil,icon,"CooldownFrameTemplate")
        icon.cooldown:SetAllPoints()
        if icon.cooldown.SetHideCountdownNumbers then icon.cooldown:SetHideCountdownNumbers(true) end
        local overlay = CreateFrame("Frame",nil,icon)
        overlay:SetAllPoints()
        overlay:SetFrameLevel(icon.cooldown:GetFrameLevel()+1)
        icon.timer = overlay:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        icon.timer:SetPoint("CENTER")
        icon:SetScript("OnUpdate",function(self,elapsed)
            self.elapsed = (self.elapsed or 0)+elapsed
            if self.elapsed < .1 then return end
            self.elapsed = 0
            local remaining = self.expires and self.expires-GetTime() or 0
            if not self.showTimer or remaining <= 0 then self.timer:SetText("")
            elseif remaining >= 60 then self.timer:SetText(math.ceil(remaining/60).."m")
            else self.timer:SetText(tostring(math.ceil(remaining))) end
        end)
        icon:SetScript("OnHide",function(self)
            self.expires,self.duration=nil,nil
            self.timer:SetText("")
        end)
        icon:Hide()
        return icon
    end
    for i=1,6 do
        f.debuffs[i] = makeAura(i,3)
        f.buffs[i] = makeAura(i,25)
    end
    -- Separate protected button: never anchor it to the live display.
    -- It is available only outside combat; the secure state driver hides
    -- it on combat entry without insecure attribute changes.
    local target = CreateFrame("Button",nil,UIParent,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
    target:RegisterForClicks("AnyUp","AnyDown")
    target:SetAttribute("type","target")
    target:SetAttribute("_onstate-combat","if newstate == 'combat' then self:Hide() end")
    target:Hide()
    if RegisterStateDriver then
        RegisterStateDriver(target,"combat","[combat] combat; peace")
        f.targetButton = target
    end
    frames[faction] = f
    return f
end

local function layout(f, own)
    local w,h,p = own.barWidth or 160, own.hpHeight or 24, own.powerHeight or 9
    local size = own.portraitSize or 48
    f:SetSize(w+8,h+p+9)
    if not (addon.Movers and addon.Movers.IsDragging and addon.Movers.IsDragging(f)) then
        f:ClearAllPoints()
        f:SetPoint("CENTER",UIParent,"CENTER",own.x or 0,own.y or 0)
    end
    f.health:ClearAllPoints()
    f.health:SetPoint("TOPLEFT",4,-4)
    f.health:SetSize(w,h)
    local gradient = "Interface\\AddOns\\BaziUI\\Assets\\Bars\\BaziGradient"..(own.gradientDirection == "LEFT" and "Left" or "Right")..".tga"
    f.health:SetStatusBarTexture(gradient)
    f.power:SetStatusBarTexture(gradient)
    f.cast:SetStatusBarTexture(gradient)
    f.power:ClearAllPoints()
    f.power:SetPoint("TOPLEFT",f.health,"BOTTOMLEFT",0,-1)
    f.power:SetSize(w,p)
    f.cast:SetSize(w,own.castHeight or 14)
    f.cast:ClearAllPoints()
    f.cast:SetPoint("TOPLEFT",f,"BOTTOMLEFT",4+(own.castX or 0),-3+(own.castY or 0))
    for _, row in ipairs({{"buffs","buff",25},{"debuffs","debuff",3}}) do
        local size = own[row[2].."Size"] or 18
        for i, icon in ipairs(f[row[1]]) do
            icon:SetSize(size,size)
            icon:ClearAllPoints()
            icon:SetPoint("BOTTOMLEFT",f,"TOPLEFT",(i-1)*(size+2)+(own[row[2].."X"] or 0),own[row[2].."Y"] or row[3])
        end
    end
    f.badge:SetSize(size,size)
    f.badge:ClearAllPoints()
    local left = own.portraitSide ~= "RIGHT"
    f.badge:SetPoint(left and "RIGHT" or "LEFT",f,left and "LEFT" or "RIGHT",left and 5 or -5,0)
end

function M:Refresh()
    local cfg = settings()
    if not cfg then return end
    local showingPreview = preview or movePreview
    local carriers = cfg.enabled and not showingPreview and P.GetFlagCarriers() or {}
    for _, faction in ipairs({"Alliance","Horde"}) do
        local f = frames[faction]
        if not f and not InCombatLockdown() then f = create(faction) end
        if f then
        if not InCombatLockdown() then
            local own = cfg[faction]
            local parts = {}
            for _, key in ipairs({"x","y","barWidth","hpHeight","powerHeight","portraitSize","portraitSide","gradientDirection","castHeight","castX","castY","buffSize","buffX","buffY","debuffSize","debuffX","debuffY"}) do
                parts[#parts+1] = tostring(own[key])
            end
            local signature = table.concat(parts,"|")
            if f.layoutSignature ~= signature then
                layout(f,own)
                if not (addon.Movers and addon.Movers.IsDragging and addon.Movers.IsDragging(f)) then
                    f.layoutSignature = signature
                end
            end
        end
        local carrier = carriers[faction]
        if showingPreview or carrier then
            local unit = not showingPreview and carrier and carrier.unit or nil
            -- Never bind a protected target action to a mutable target/focus
            -- token: its identity may change while combat locks attributes.
            f.carrierGUID = unit and read(UnitGUID,unit) or nil
            f.carrierUnit = unit
            f.name:SetText(unit and read(UnitName,unit) or (not showingPreview and carrier and carrier.name) or faction.." Carrier")
            local hpMax = unit and read(UnitHealthMax,unit)
            local hp = unit and read(UnitHealth,unit)
            local powerMax = unit and read(UnitPowerMax,unit)
            local power = unit and read(UnitPower,unit)
            f.health:SetMinMaxValues(0,hpMax or 100)
            f.health:SetValue(hp or (showingPreview and 80 or 0))
            f.power:SetMinMaxValues(0,powerMax or 100)
            f.power:SetValue(power or (showingPreview and 65 or 0))
            f.health:SetAlpha((showingPreview or (hpMax and hp)) and 1 or .35)
            f.power:SetAlpha((showingPreview or (powerMax and power)) and 1 or .35)
            local class
            if unit and type(UnitClass) == "function" then
                local ok, localized, token = pcall(UnitClass,unit)
                if ok then class = token end
            end
            if issecretvalue and issecretvalue(class) then class = nil end
            local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class or "WARRIOR"]
            f.health:SetStatusBarColor(c and c.r or .4,c and c.g or .37,c and c.b or .29)
            local powerType = unit and read(UnitPowerType,unit)
            local pc = PowerBarColor and PowerBarColor[powerType or 0]
            f.power:SetStatusBarColor(pc and pc.r or .15,pc and pc.g or .35,pc and pc.b or .65)
            local flag = showingPreview and (faction == "Alliance" and "Horde" or "Alliance") or carrier.flagClassification
            f.flag:SetTexture(flag == "Neutral" and "Interface\\Icons\\INV_BannerPVP_03" or
                "Interface\\Icons\\INV_BannerPVP_0"..(flag == "Alliance" and "1" or "2"))
            local own = cfg[faction]
            local level = showingPreview and 60 or read(UnitLevel,unit)
            f.level:SetText(level and (level > 0 and tostring(level) or "??") or "")
            local marker = showingPreview and 8 or read(GetRaidTargetIndex,unit)
            if marker and own.showRaidMarker ~= false and SetRaidTargetIconTexture then
                SetRaidTargetIconTexture(f.marker,marker)
                f.marker:Show()
            else f.marker:Hide() end
            f.leader:SetShown(own.showLeader ~= false and (showingPreview or read(UnitIsGroupLeader,unit) == true))
            updateExtras(f,unit,own,showingPreview)
            f:Show()
            if f.targetButton and not InCombatLockdown() then
                local button = f.targetButton
                local guid = unit and read(UnitGUID,unit)
                if guid and unit ~= "target" and unit ~= "focus" and not showingPreview and not movePreview and not (addon.Movers and addon.Movers.IsActive and addon.Movers.IsActive()) then
                    button:ClearAllPoints()
                    button:SetPoint("CENTER",UIParent,"CENTER",own.x or 0,own.y or 0)
                    button:SetSize(f:GetWidth(),f:GetHeight())
                    button:SetFrameStrata(f:GetFrameStrata())
                    button:SetFrameLevel(f:GetFrameLevel()+20)
                    button:SetAttribute("unit",unit)
                    button:Show()
                else
                    button:Hide()
                    button:SetAttribute("unit",nil)
                end
            end
        else
            if f.targetButton and not InCombatLockdown() then
                f.targetButton:Hide()
                f.targetButton:SetAttribute("unit",nil)
            end
            f.carrierGUID, f.carrierUnit = nil, nil
            f:Hide()
        end
        end
    end
end

function M:SetMovePreview(value)
    movePreview = value == true
    self:Refresh()
end

function M:SetPreview(value)
    preview = value == true
    self:Refresh()
end

-- Opt-in foundation: no native suppression or secure targeting until verified.
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent",function()
    M:Refresh()
    C_Timer.NewTicker(.5,function()
        local cfg = settings()
        if preview or movePreview or (cfg and cfg.enabled) or (frames.Alliance and frames.Alliance:IsShown()) or (frames.Horde and frames.Horde:IsShown()) then M:Refresh() end
    end)
end)
