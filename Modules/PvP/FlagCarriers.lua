local addon = BaziUI
local P = addon.PvP
local M = {}
P.FlagCarriers = M
local frames = {}
local preview = false
local movePreview = false
local lastScoreRequest = -math.huge
local function requestScores()
    if type(RequestBattlefieldScoreData) ~= "function" then return end
    local now = GetTime()
    if now - lastScoreRequest < 5 then return end
    lastScoreRequest = now
    pcall(RequestBattlefieldScoreData)
end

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

-- Bounded, change-only diagnostic history; no protected values are serialized.
local history, lastDiagnostic = {}, {}
local function diagnosticValue(v)
    if issecretvalue and issecretvalue(v) then return "<secret>" end
    if canaccessvalue and not canaccessvalue(v) then return "<inaccessible>" end
    local t = type(v)
    if t == "string" or t == "number" or t == "boolean" or t == "nil" then return tostring(v) end
    return t
end
local function recordDiagnostic(faction, key, ...)
    local parts = {}
    for i=1,select("#",...) do parts[i] = diagnosticValue(select(i,...)) end
    local signature = table.concat(parts," | ")
    local id = faction..":"..key
    if lastDiagnostic[id] == signature then return end
    lastDiagnostic[id] = signature
    history[#history+1] = string.format("%.1f %s %s | %s",GetTime(),faction,key,signature)
    if #history > 50 then table.remove(history,1) end
    if addon.BugTab and addon.BugTab.AddDiagnostic then
        addon.BugTab.AddDiagnostic("Flag Carrier automatic diagnostics",table.concat(history,"\n"))
    end
end
local function safeDiagnostic(...)
    pcall(recordDiagnostic,...)
end

-- Match Party Frames cast behavior for the dynamically resolved carrier unit.
local function updateExtras(f, unit, own, preview)
    local cast=f.partyCast
    if not cast then return end
    if own.showCastbar==false or own.showPartyCast==false then
        cast.startTime,cast.endTime=nil,nil
        cast:Hide() return
    end
    if preview then
        cast.startTime=nil
        cast.endTime=nil
        cast:SetMinMaxValues(0,1)
        cast:SetValue(.65)
        cast.label:SetText("Casting Preview")
        cast:SetStatusBarColor(.72,.43,.20)
        cast:Show()
        return
    end
    if not unit then
        cast.startTime,cast.endTime=nil,nil
        cast:Hide() return
    end
    local name,_,_,startTime,endTime,_,_,notInterruptible
    local channel=false
    if type(UnitCastingInfo)=="function" then
        name,_,_,startTime,endTime,_,_,notInterruptible=UnitCastingInfo(unit)
    end
    local function secret(value)
        return (issecretvalue and issecretvalue(value)) or (canaccessvalue and not canaccessvalue(value))
    end
    safeDiagnostic(f.carrierFaction,"Cast API",unit,name,startTime,endTime)
    if not secret(name) and not name and type(UnitChannelInfo)=="function" then
        name,_,_,startTime,endTime,_,notInterruptible=UnitChannelInfo(unit)
        channel=true
    end
    safeDiagnostic(f.carrierFaction,"Cast resolved",unit,channel,name,startTime,endTime)
    if not secret(name) and not name then
        cast.startTime,cast.endTime=nil,nil
        cast:Hide()
        return
    end
    local durationFn = channel and UnitChannelDuration or UnitCastingDuration
    local directions = Enum and Enum.StatusBarTimerDirection
    local interpolation = Enum and Enum.StatusBarInterpolation
    if durationFn and cast.SetTimerDuration and directions and interpolation then
        local ok, err = pcall(function()
            local duration = durationFn(unit)
            if not secret(duration) and not duration then return false end
            cast.startTime,cast.endTime=nil,nil
            cast:SetTimerDuration(duration,interpolation.Immediate,
                channel and directions.RemainingTime or directions.ElapsedTime)
            cast.label:SetText(name)
            cast:SetStatusBarColor(.72,.43,.20)
            cast:Show()
            return true
        end)
        safeDiagnostic(f.carrierFaction,"Native cast timer",unit,ok,err)
        if ok and err == true then return end
    end
    if secret(name) or secret(startTime) or secret(endTime) then
        cast.startTime,cast.endTime=nil,nil
        cast:Hide()
        return
    end
    if not name or type(startTime)~="number" or type(endTime)~="number" or endTime<=startTime or endTime<=GetTime()*1000 then
        cast:Hide()
        cast.startTime=nil
        cast.endTime=nil
        return
    end
    cast.startTime=startTime
    cast.endTime=endTime
    cast.channel=channel
    cast.label:SetText(name)
    -- A secret interruptibility flag cannot be used in a Lua condition.
    -- Use the normal cast color rather than risking a blocked action.
    if secret(notInterruptible) then
        cast:SetStatusBarColor(.72,.43,.20)
    else
        cast:SetStatusBarColor(notInterruptible and .5 or .72,
            notInterruptible and .5 or .43,notInterruptible and .5 or .20)
    end
    cast:SetMinMaxValues(0,1)
    local progress=(GetTime()*1000-startTime)/(endTime-startTime)
    cast:SetValue(math.max(0,math.min(1,channel and 1-progress or progress)))
    cast:Show()
end

local function create(faction)
    local party = addon.PartyFrames
    if not party or not party.CreateExternalVisual then return end
    local own = settings()[faction]
    local f = party:CreateExternalVisual("FlagCarrier"..faction, own)
    if not f then return end
    -- The faction crest uses a full icon texture, not the offset PvP indicator sheet.
    f.portrait:SetTexture("Interface\\Icons\\INV_BannerPVP_0"..(faction=="Alliance" and "2" or "1"))
    f.portrait:SetTexCoord(.08,.92,.08,.92)
    f.portrait:Show()
    f.roleArt:Hide()
    f.model:Hide()
    f.marker = f.raidIcon
    f.leader = f.leaderIcon
    f.cast = f.partyCast
    f.flag = f:CreateTexture(nil,"OVERLAY")
    f.flag:Hide()
    for _,field in ipairs({"pvpIcon","leaderIcon","raidIcon","roleIcon","classIcon","happinessIcon"}) do
        if f[field] then f[field]:Hide() end
    end
    -- WSG uses arena tokens for its two flag carriers. Secure conditional
    -- state drivers can select the friendly/hostile token during combat,
    -- without insecure changes to the button's unit attribute.
    local target = CreateFrame("Button",nil,UIParent,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
    target:RegisterForClicks("AnyUp","AnyDown")
    target:SetAttribute("type","target")
    target:SetAttribute("type1","target")
    target:SetAttribute("useparent-unit",false)
    target:HookScript("OnEnter",function(self)
        safeDiagnostic(faction,"Target hover",self:GetAttribute("unit"))
    end)
    target:HookScript("OnMouseDown",function(self, mouseButton)
        safeDiagnostic(faction,"Target mouse down",mouseButton,self:GetAttribute("unit"))
    end)
    target:SetScript("PostClick",function(self, mouseButton, down)
        safeDiagnostic(faction,"Target click",mouseButton,down,
            self:GetAttribute("unit"),self:GetAttribute("type1"),read(UnitName,"target"))
    end)
    target:SetAttribute("_onstate-carrier", [[
        if newstate and newstate ~= "none" then
            self:SetAttribute("unit", newstate)
            self:Show()
        else
            self:SetAttribute("unit", nil)
            self:Hide()
        end
    ]])
    target:Hide()
    if RegisterStateDriver and UnregisterStateDriver then f.targetButton = target end
    f.carrierFaction = faction
    frames[faction] = f
    return f
end

local function layout(f, own)
    local appearance = clone(own)
    appearance.partyCastHeight = own.castHeight or own.partyCastHeight
    appearance.partyCastX = own.castX or own.partyCastX
    appearance.partyCastY = own.castY or own.partyCastY
    addon.PartyFrames:LayoutExternalVisual(f,appearance)
    f:SetScale(1.15*(own.scale or 1))
    if not (addon.Movers and addon.Movers.IsDragging and addon.Movers.IsDragging(f)) then
        f:ClearAllPoints()
        f:SetPoint("CENTER",UIParent,"CENTER",own.x or 0,own.y or 0)
    end

end

local function syncTargetButton(f, faction, own, enabled)
    local button = f.targetButton
    if not button or InCombatLockdown() then return end
    local context = P.GetContext()
    local arranging = addon.Movers and addon.Movers.IsActive and addon.Movers.IsActive()
    local side = context and context.faction
    local driver
    if enabled and not arranging and context and context.name == "Warsong Gulch"
        and (side == "Alliance" or side == "Horde") then
        local condition = faction == side and "help" or "harm"
        local clauses = {}
        for i=1,5 do
            clauses[#clauses+1] = "[@arena"..i..","..condition.."] arena"..i
        end
        driver = table.concat(clauses,"; ").."; none"
    end
    -- Keep the resolved condition available for read-only BugTab diagnostics.
    button.baziCarrierCondition = driver
    if button.carrierDriver ~= driver then
        if button.carrierDriver then UnregisterStateDriver(button,"carrier") end
        button.carrierDriver = driver
        button:Hide()
        button:SetAttribute("unit",nil)
        if driver then RegisterStateDriver(button,"carrier",driver) end
    end
    if driver then
        button:ClearAllPoints()
        -- Use actual screen geometry, including the visual's scale and portrait.
        local scale = f:GetEffectiveScale()/UIParent:GetEffectiveScale()
        local x,y = f:GetCenter()
        if x and y then
            button:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x*scale,y*scale)
            button:SetSize(f:GetWidth()*scale,f:GetHeight()*scale)
            local left,right,top,bottom = f:GetHitRectInsets()
            button:SetHitRectInsets(left*scale,right*scale,top*scale,bottom*scale)
        end
        f:EnableMouse(false)
        -- Keep the independent secure hit surface above the visual frame.
        button:SetFrameStrata("HIGH")
        button:SetFrameLevel(f:GetFrameLevel()+50)
        button:EnableMouse(true)
    end
end

function M:Refresh()
    local cfg = settings()
    if not cfg then return end
    local showingPreview = preview or movePreview
    local carriers = cfg.enabled and not showingPreview and P.GetFlagCarriers() or {}
    if next(carriers) then requestScores() end

    for _, faction in ipairs({"Alliance","Horde"}) do
        local f = frames[faction]
        if not f and not InCombatLockdown() then f = create(faction) end
        if f then
        if not InCombatLockdown() then
            local own = cfg[faction]
            local parts = {}
            for _, key in ipairs({"x","y","barWidth","hpHeight","powerHeight","portraitSize","portraitSide","gradientDirection","castHeight","castX","castY"}) do
                parts[#parts+1] = tostring(own[key])
            end
            local function append(t)
                for _,k in ipairs((function() local keys={} for k in pairs(t) do keys[#keys+1]=k end table.sort(keys,function(a,b) return tostring(a)<tostring(b) end) return keys end)()) do
                    parts[#parts+1]=tostring(k)
                    if type(t[k])=="table" then append(t[k]) else parts[#parts+1]=tostring(t[k]) end
                end
            end
            append(own)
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
            -- Pass protected numbers straight to native widgets, as Party Frames do.
            if unit then
                f.health:SetMinMaxValues(0,UnitHealthMax(unit))
                f.health:SetValue(UnitHealth(unit))
                f.power:SetMinMaxValues(0,UnitPowerMax(unit))
                f.power:SetValue(UnitPower(unit))
            else
                f.health:SetMinMaxValues(0,100)
                f.health:SetValue(showingPreview and 80 or 0)
                f.power:SetMinMaxValues(0,100)
                f.power:SetValue(showingPreview and 65 or 0)
            end
            f.health:SetAlpha((showingPreview or unit) and 1 or .35)
            f.power:SetAlpha((showingPreview or unit) and 1 or .35)
            local class, classSource
            if unit and type(UnitClass) == "function" then
                local ok, localized, token = pcall(UnitClass,unit)
                if ok then class = token end
            end
            if issecretvalue and issecretvalue(class) then class = nil end
            if class then classSource = "UnitClass" end
            -- Forever scoreboard names use a space between character names.
            -- Match the complete readable name and faction, not a first-name guess.
            if unit and not class and GetNumBattlefieldScores then
                local full, surname = UnitName(unit)
                local function readable(v)
                    return not (issecretvalue and issecretvalue(v)) and not (canaccessvalue and not canaccessvalue(v))
                end
                if readable(full) and readable(surname) and type(full) == "string" then
                    if type(surname) == "string" and surname ~= "" then full = full.." "..surname end
                    local match, count = nil, 0
                    local n = GetNumBattlefieldScores()
                    local factionID = faction == "Alliance" and 1 or 0
                    if readable(n) and type(n) == "number" then
                        for i=1,n do
                            local name, token, side
                            if C_PvP and C_PvP.GetScoreInfo then
                                local ok, info = pcall(C_PvP.GetScoreInfo,i)
                                if ok and readable(info) and type(info) == "table" then
                                    name, token, side = info.name, info.classToken, info.faction
                                end
                            elseif GetBattlefieldScore then
                                local scoreName, killingBlows, honorableKills, deaths, honor, scoreSide, race, className, scoreToken = GetBattlefieldScore(i)
                                name, token, side = scoreName, scoreToken, scoreSide
                            end
                            if readable(name) and readable(token) and readable(side)
                                and type(name) == "string" and type(token) == "string"
                                and name == full and side == factionID then
                                count = count + 1
                                match = token
                            end
                        end
                    end
                    if count == 1 and RAID_CLASS_COLORS and RAID_CLASS_COLORS[match] then class = match; classSource = "scoreboard" end
                end
            end
            -- Preview classes are never a fallback for live players.
            if showingPreview then class = faction == "Alliance" and "PRIEST" or "ROGUE" end
            if type(class) ~= "string" then class = nil end
            local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
            if unit then
                local first, surname = UnitName(unit)
                safeDiagnostic(faction,"Identity",unit,first,surname,class,classSource or "unknown",read(GetNumBattlefieldScores))
            end
            f.name:SetTextColor(c and c.r or 1,c and c.g or 1,c and c.b or 1)
            local own = cfg[faction]
            local function formatValue(template,current,maximum)
                if not current or not maximum or maximum <= 0 then return "" end
                return (template:gsub("{percent}",tostring(math.floor(current/maximum*100+.5)).."%%"):gsub("{current}",tostring(current)):gsub("{max}",tostring(maximum)))
            end
            if unit then
                addon.UnitFrames.SetBarText(f.value,unit,own.hpText or "{current} / {max}",true)
                addon.UnitFrames.SetBarText(f.powerText,unit,own.powerText or "{current} / {max}",false)
            else
                f.value:SetText(formatValue(own.hpText or "{current} / {max}",showingPreview and 80,showingPreview and 100))
                f.powerText:SetText(formatValue(own.powerText or "{current} / {max}",showingPreview and 65,showingPreview and 100))
            end
            local cr,cg,cb = .4,.37,.29
            if c then cr,cg,cb = addon.Theme:MutedClassColor(class) end
            if unit and C_CurveUtil and C_CurveUtil.CreateColorCurve and Enum and Enum.LuaCurveType and CreateColor and UnitHealthPercent then
                local key = string.format("%.6f:%.6f:%.6f",cr,cg,cb)
                if not f.carrierHealthCurve or f.carrierHealthColorKey ~= key then
                    local curve = C_CurveUtil.CreateColorCurve()
                    curve:SetType(Enum.LuaCurveType.Linear)
                    for _,point in ipairs({
                        {0,.49,.035,.035}, {.21,unpack(addon.Theme.colors.healthCritical)},
                        {.46,.49,.215,.078}, {.72,unpack(addon.Theme.colors.healthWarning)},
                        {.94,cr,cg,cb}, {1,cr,cg,cb}
                    }) do
                        curve:AddPoint(point[1],CreateColor(point[2],point[3],point[4]))
                    end
                    f.carrierHealthCurve, f.carrierHealthColorKey = curve,key
                end
                local ok, err = pcall(function()
                    local color = UnitHealthPercent(unit,false,f.carrierHealthCurve)
                    f.health:GetStatusBarTexture():SetVertexColor(color:GetRGB())
                end)
                if unit then safeDiagnostic(faction,"HP curve",unit,class,ok,err) end
                if not ok then f.health:SetStatusBarColor(cr,cg,cb) end
            else
                f.health:SetStatusBarColor(cr,cg,cb)
            end
            local powerType = unit and read(UnitPowerType,unit)
            local pc = PowerBarColor and PowerBarColor[powerType or 0]
            f.power:SetStatusBarColor(pc and pc.r or .15,pc and pc.g or .35,pc and pc.b or .65)
            local flag = showingPreview and (faction == "Alliance" and "Horde" or "Alliance") or carrier.flagClassification
            f.flag:SetTexture(flag == "Neutral" and "Interface\\Icons\\INV_BannerPVP_03" or
                "Interface\\Icons\\INV_BannerPVP_0"..(flag == "Alliance" and "1" or "2"))
            local own = cfg[faction]
            local level = showingPreview and 60 or read(UnitLevel,unit)
            f.level:SetText(level and (level > 0 and tostring(level) or "??") or "")
            local marker = not showingPreview and unit and read(GetRaidTargetIndex,unit)
            if marker and own.showRaidMarker ~= false and SetRaidTargetIconTexture then
                SetRaidTargetIconTexture(f.marker,marker)
                f.marker:Show()
            else f.marker:Hide() end
            f.leader:SetShown(own.showLeader ~= false and (not showingPreview and unit and read(UnitIsGroupLeader,unit) == true))
            updateExtras(f,unit,own,showingPreview)
            f:Show()
        else
            if f.carrierUnit then safeDiagnostic(faction,"Identity","removed") end
            f.carrierGUID, f.carrierUnit = nil, nil
            f.cast.startTime, f.cast.endTime = nil, nil
            f.cast:Hide()
            f:Hide()
        end
        syncTargetButton(f, faction, cfg[faction], cfg.enabled and not showingPreview)
        if carrier and not showingPreview then
            local function inspectTarget()
                local button = f.targetButton
                if not button then safeDiagnostic(faction,"Target","no button"); return end
                local parsed
                if button.baziCarrierCondition and SecureCmdOptionParse then
                    parsed = SecureCmdOptionParse(button.baziCarrierCondition)
                end
                safeDiagnostic(faction,"Target",f.carrierUnit,button:IsShown(),button:IsMouseEnabled(),
                    button:GetAttribute("unit"),button:GetAttribute("state-carrier"),parsed,InCombatLockdown())
            end
            pcall(inspectTarget)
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

-- Refresh on native opponent changes and retain polling as a fallback.
local events = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED",
    "PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST","ARENA_OPPONENT_UPDATE",
    "UPDATE_BATTLEFIELD_STATUS","UPDATE_BATTLEFIELD_SCORE",
    "UNIT_SPELLCAST_START","UNIT_SPELLCAST_STOP","UNIT_SPELLCAST_DELAYED",
    "UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_STOP","UNIT_SPELLCAST_CHANNEL_UPDATE",
    "UNIT_SPELLCAST_INTERRUPTED","UNIT_SPELLCAST_FAILED"}) do
    events:RegisterEvent(event)
end
local queued
local function active()
    local cfg = settings()
    return preview or movePreview or (cfg and cfg.enabled) or
        (frames.Alliance and frames.Alliance:IsShown()) or (frames.Horde and frames.Horde:IsShown())
end
events:SetScript("OnEvent",function(_,event,unit)
    if event:match("^UNIT_SPELLCAST_") then
        local cfg = settings()
        if cfg and cfg.enabled and not preview and not movePreview then
            for faction,f in pairs(frames) do
                if f:IsShown() and f.carrierUnit == unit then
                    updateExtras(f,unit,cfg[faction],false)
                end
            end
        end
        return
    end
    if event == "PLAYER_LOGIN" then
        M:Refresh()
        C_Timer.NewTicker(.5,function() if active() then M:Refresh() end end)
    elseif active() then
        M:Refresh()
        if not queued then
            queued = true
            C_Timer.After(0,function()
                queued = nil
                if active() then M:Refresh() end
            end)
        end
    end
end)
