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
    return carriers
end
