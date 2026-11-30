local addon = BaziUI
local P = addon.PvP or {}
addon.PvP = P

local function readable(value)
    return not (issecretvalue and issecretvalue(value))
end

local function call(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok and readable(a) and readable(b) then return a, b end
end

function P.GetContext()
    local name, kind = call(GetInstanceInfo)
    if kind ~= "pvp" and kind ~= "arena" then return nil end
    return {name = name, kind = kind, faction = call(UnitFactionGroup, "player"),
        winner = call(GetBattlefieldWinner)}
end

-- Carrier and objective providers must supply verified data for the current map.
-- Missing information remains unknown, rather than being inferred from faction.
P.providers = P.providers or {}

function P.RegisterProvider(key, provider)
    P.providers[key] = provider
end

function P.GetBattlegroundData()
    local context = P.GetContext()
    if not context then return nil end
    local provider = P.providers[context.name]
    if provider then
        local ok, data = pcall(provider, context)
        if ok and type(data) == "table" then return data end
    end
    return {context = context, carriers = {}, objectives = {}, supported = false}
end

-- Only positively identified carriers are returned. Arena tokens are candidates,
-- not proof of carrying a flag.
function P.GetFlagCarriers()
    local context = P.GetContext()
    local carriers = {}
    if not context or context.kind ~= "pvp" then return carriers end
    local classification = Enum and Enum.PvPUnitClassification
    if not classification or not UnitPvpClassification then return carriers end
    local flags = {}
    for key, faction in pairs({FlagCarrierAlliance = "Alliance", FlagCarrierHorde = "Horde", FlagCarrierNeutral = "Neutral"}) do
        if classification[key] ~= nil then flags[classification[key]] = faction end
    end
    local function inspect(unit)
        if not call(UnitExists, unit) or not call(UnitIsPlayer, unit) then return end
        local flag = flags[call(UnitPvpClassification, unit)]
        if not flag then return end
        local faction = call(UnitFactionGroup, unit)
        if faction ~= "Alliance" and faction ~= "Horde" then return end
        if carriers[faction] then return end
        carriers[faction] = {unit = unit, faction = faction, flagClassification = flag,
            name = call(UnitName, unit)}
    end
    inspect("player")
    for i = 1, 40 do inspect("raid" .. i) end
    for i = 1, 5 do inspect("arena" .. i) end
    inspect("target")
    inspect("focus")
    -- Warsong Gulch exposes opposing flag carriers through legacy arena
    -- unit tokens even when their PvP classification is unavailable.
    -- Restrict this fallback to WSG; other battlegrounds can expose
    -- different objective types through the same tokens.
    if context.name == "Warsong Gulch" then
        for i = 1, 5 do
            local unit = "arena" .. i
            -- UnitIsPlayer can be protected during combat or death.
            -- WSG arena tokens have been observed to expose flag carriers.
            local native = _G["ArenaEnemyMatchFrame"..i]
            local nativeShown = native and call(native.IsShown, native) == true
            -- Forever may withhold UnitExists while the native match frame
            -- still exposes the carrier's identity.
            if nativeShown or (call(UnitExists, unit) and call(UnitIsPlayer, unit) ~= false) then
                local faction = call(UnitFactionGroup, unit)
                if (faction == "Alliance" or faction == "Horde") and not carriers[faction] then
                    carriers[faction] = {unit = unit, faction = faction,
                        flagClassification = faction == "Alliance" and "Horde" or "Alliance",
                        name = call(UnitName, unit), source = "wsgArenaToken"}
                end
            end
        end
    end
    return carriers
end

-- Read-only diagnostic for Forever's battleground unit exposure.
SLASH_BAZIPVPDEBUG1 = "/bazipvpdebug"
SlashCmdList.BAZIPVPDEBUG = function()
    local function out(...)
        print("Bazi PvP:", ...)
    end
    local context = P.GetContext()
    out("Map", context and context.name or "outside PvP")
    out("UnitPvpClassification", type(UnitPvpClassification))
    local enum = Enum and Enum.PvPUnitClassification
    if enum then
        for key, value in pairs(enum) do out(key, value) end
    end
    local function inspect(unit)
        if not call(UnitExists, unit) then return end
        local name = call(UnitName, unit)
        local faction = call(UnitFactionGroup, unit)
        local classification = call(UnitPvpClassification, unit)
        if classification ~= nil or unit:match("^arena") then
            out(unit, name or "?", faction or "?", classification or "?")
        end
    end
    for i=1,40 do inspect("raid"..i) end
    for i=1,5 do inspect("arena"..i) end
    inspect("player")
    inspect("target")
    inspect("focus")
    -- Inspect the legacy Arena UI used by Forever battlegrounds without
    -- assuming that every arena token represents a flag carrier.
    for i=1,5 do
        local f = _G["ArenaEnemyMatchFrame"..i]
        if f and f.IsShown and f:IsShown() then
            local unit = f.unit
            if not readable(unit) or type(unit) ~= "string" then unit = call(f.GetAttribute, f, "unit") end
            if not readable(unit) or type(unit) ~= "string" then unit = "arena"..i end
            out("Native carrier frame", i, unit, call(UnitName,unit) or "?", call(UnitFactionGroup,unit) or "?")
            for _, key in ipairs({"classification","pvpClassification","unitClassification","flagCarrier","isFlagCarrier"}) do
                local value = f[key]
                if not readable(value) then out(key,"protected")
                elseif type(value)=="number" or type(value)=="string" or type(value)=="boolean" then out(key,tostring(value)) end
            end
        end
    end
    local report = {}
    local function log(label, ...)
        local values = {label}
        for i=1,select("#",...) do
            local v=select(i,...)
            values[#values+1]=not readable(v) and "<secret>" or (type(v)=="string" or type(v)=="number" or type(v)=="boolean") and tostring(v) or type(v)
        end
        report[#report+1]=table.concat(values," | ")
    end
    for i=1,5 do
        local unit="arena"..i
        local native=_G["ArenaEnemyMatchFrame"..i]
        log(unit,UnitExists(unit),UnitName(unit))
        if UnitClass then log("Class",UnitClass(unit)) end
        if native then
            log("Native",native:IsShown(),native.unit)
            if native.GetAttribute then log("Native unit",native:GetAttribute("unit")) end
        end
    end
    if GetNumBattlefieldScores and GetBattlefieldScore then
        local n=GetNumBattlefieldScores()
        if readable(n) and type(n)=="number" then
            for i=1,n do log("Score "..i,GetBattlefieldScore(i)) end
        end
    end
    if C_PvP and C_PvP.GetScoreInfo and GetNumBattlefieldScores then
        local n=GetNumBattlefieldScores()
        if readable(n) and type(n)=="number" then
            for i=1,n do
                local info=call(C_PvP.GetScoreInfo,i)
                if type(info)=="table" then log("ScoreInfo "..i,info.name,info.className,info.classToken,info.guid,info.faction) end
            end
        end
    end
    -- Report the actual secure state and the native button attributes.
    -- Do not modify either button in combat.
    log("Combat",InCombatLockdown())
    for _, faction in ipairs({"Alliance","Horde"}) do
        local visual = P.FlagCarriers and P.FlagCarriers.GetFrame(faction)
        local button = visual and visual.targetButton
        if button then
            log("Bazi target "..faction,button:IsShown(),button:IsMouseEnabled(),
                button:GetAttribute("unit"),button:GetAttribute("type1"),button:GetAttribute("state-carrier"))
            log("Driver "..faction,button.baziCarrierCondition)
            if button.baziCarrierCondition and SecureCmdOptionParse then
                local ok, state = pcall(SecureCmdOptionParse,button.baziCarrierCondition)
                if ok then log("Parsed "..faction,state) end
            end
        end
    end
    for i=1,5 do
        local native = _G["ArenaEnemyMatchFrame"..i]
        if native and native:IsShown() then
            log("Native action "..i,native:GetAttribute("unit"),native:GetAttribute("type"),native:GetAttribute("type1"))
        end
    end
    if addon.BugTab and addon.BugTab.AddDiagnostic then
        addon.BugTab.AddDiagnostic("PvP carrier class and binding diagnostic",table.concat(report,"\n"))
    end
    local carriers = P.GetFlagCarriers()
    for _, faction in ipairs({"Alliance","Horde"}) do
        local carrier = carriers[faction]
        out("Verified carrier",faction,carrier and carrier.unit or "none",carrier and carrier.name or "?")
    end
    -- Diagnostics only: these containers may also host unrelated arena or
    -- battleground objectives. Never suppress a whole container by name.
    for _, key in ipairs({"ArenaEnemyFrames","CompactArenaFrame","WorldStateAlwaysUpFrame","UIWidgetTopCenterContainerFrame","BattlegroundEnemies","ArenaEnemyFrame1","CompactArenaFrameMember1"}) do
        local f = _G[key]
        if f and f.IsShown then
            out(key, f:IsShown(), "protected", f.IsProtected and f:IsProtected() or false)
        end
    end
end

-- On-demand read-only specialization/role API probe.
SLASH_BAZIPVPROLEDEBUG1 = "/bazipvproledebug"
SlashCmdList.BAZIPVPROLEDEBUG = function()
    local lines = {}
    local function safe(v)
        return (not issecretvalue or not issecretvalue(v)) and (not canaccessvalue or canaccessvalue(v))
    end
    local function repr(v)
        if not safe(v) then return "<protected>" end
        return tostring(v)
    end
    local function read(fn,...)
        if type(fn) ~= "function" then return nil,"unavailable" end
        local ok,v=pcall(fn,...)
        if not ok then return nil,"error" end
        if not safe(v) then return nil,"protected" end
        return v,"ok"
    end
    local function log(s) lines[#lines+1]=s end
    local function score(label,info,status)
        if type(info)~="table" then log(label..": "..status.." / "..repr(info)); return end
        local fields={label}
        for _,k in ipairs({"name","faction","classToken","talentSpec","roleAssigned","healingDone"}) do
            fields[#fields+1]=k.."="..repr(info[k])
        end
        log(table.concat(fields," | "))
    end
    log("Map: "..repr(read(GetInstanceInfo)).." | combat="..repr(InCombatLockdown()))
    local api=C_PvP
    local n,status=read(GetNumBattlefieldScores)
    log("Score count: "..repr(n).." ("..status..")")
    if type(n)=="number" then
        for i=1,math.min(n,80) do
            local info,state=read(api and api.GetScoreInfo,i)
            score("Score "..i,info,state)
            if type(GetBattlefieldScore)=="function" then
                local result={pcall(GetBattlefieldScore,i)}
                if result[1] then
                    local fields={"Legacy "..i}
                    for j=2,math.min(#result,20) do fields[#fields+1]=j-1 .. "=" .. repr(result[j]) end
                    log(table.concat(fields," | "))
                end
            end
        end
    end
    local function inspect(unit)
        local exists=read(UnitExists,unit)
        if not exists then return end
        local guid,state=read(UnitGUID,unit)
        local name=read(UnitName,unit)
        local role,roleState=read(UnitGroupRolesAssigned,unit)
        local enemy=read(UnitIsEnemy,"player",unit)
        log(unit.." | name="..repr(name).." | enemy="..repr(enemy).." | role="..repr(role).." ("..roleState..") | guid="..state)
        if guid then
            local info,s=read(api and api.GetScoreInfoByPlayerGuid,guid)
            score("  GUID score",info,s)
        end
    end
    inspect("player")
    inspect("target")
    inspect("focus")
    for i=1,40 do inspect("nameplate"..i) end
    if addon.BugTab and addon.BugTab.AddDiagnostic then
        addon.BugTab.AddDiagnostic("PvP specialization and role diagnostics",table.concat(lines,"\n"))
        print("BaziUI: PvP role diagnostics saved to BugTab.")
    end
end
