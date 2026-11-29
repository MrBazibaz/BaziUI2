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
