-- ipport lua layer: state flags and a few floor/room setters, each on a field the port already measured.

local ffi = require("ffi")
local P = __PORT
local api = P.api
local Level = P.api_objs.Level
local Room = P.api_objs.Room
local Game = P.api_objs.Game

local function gp(off) local g = api.game(); return g ~= nil and ffi.cast("uint8_t *", g) + off or nil end

-- GameStateFlag: bit n of the bytes from Game+0x1cf400 (bit 48 = The Ascent is bit 0 of +0x1cf406, mods.c GAME_ASCENT;
-- bit 4 is the one coop.c sets to skip the character choice). 64 bits, the enum ends at 53.
function Game:GetStateFlag(flag)
    local p = gp(0x1cf400)
    if p == nil or type(flag) ~= "number" or flag < 0 or flag > 63 then return false end
    return bit.band(p[math.floor(flag / 8)], bit.lshift(1, flag % 8)) ~= 0
end
function Game:SetStateFlag(flag, on)
    local p = gp(0x1cf400)
    if p == nil or type(flag) ~= "number" or flag < 0 or flag > 63 then return end
    local i, m = math.floor(flag / 8), bit.lshift(1, flag % 8)
    if on then p[i] = bit.bor(p[i], m) else p[i] = bit.band(p[i], bit.bnot(m)) end
end

-- LevelStateFlag: the 64-bit word Level:GetStateFlag already reads (Game+0x215f0)
function Level:SetStateFlag(flag, on)
    local p = gp(0x215f0)
    if p == nil or type(flag) ~= "number" or flag < 0 or flag > 63 then return end
    local w = ffi.cast("uint32_t *", p) + (flag >= 32 and 1 or 0)
    local m = bit.lshift(1, flag % 32)
    if on then w[0] = bit.bor(w[0], m) else w[0] = bit.band(w[0], bit.bnot(m)) end
end

-- Level:GetPlanetariumChance: the game's own chance, 0x6d03a4 (game) -> float (the one mods.c reads), zero on the Ascent
function Level:GetPlanetariumChance()
    local g = api.game()
    if g == nil then return 0 end
    if Level:IsAscent() then return 0 end
    return tonumber(P.fn(0x6d03a4, "float (*)(void *)")(g))
end

-- Level:SetStage(stage, stageType): the two ints the game keeps at Game+0 and +4 (eid.c); nothing is regenerated
function Level:SetStage(stage, stage_type)
    local g = api.game()
    if g == nil then return end
    ffi.cast("int32_t *", g)[0] = stage
    ffi.cast("int32_t *", g)[1] = stage_type
end

-- Room:SetClear: the descriptor's clear bit (bit 0 of its flags), which Room:IsClear reads; the doors are not touched
function Room:SetClear(clear)
    local d = Level:GetCurrentRoomDesc()
    if d == nil then return end
    local f = d.Flags
    d.Flags = clear and bit.bor(f, 1) or bit.band(f, bit.bnot(1))
end

-- ---------- room and floor queries derived from the entity list ----------
function Room:GetEntities() return P.EntityList(Isaac.GetRoomEntities()) end
function Room:IsInitialized() return Game():GetRoom() ~= nil end
local function boss_count()
    local n = 0
    for _, e in ipairs(Isaac.GetRoomEntities()) do
        local npc = e:ToNPC()
        if npc ~= nil and npc:IsBoss() and not e:IsDead() then n = n + 1 end
    end
    return n
end
function Room:GetAliveBossesCount() return boss_count() end
function Isaac.CountBosses() return boss_count() end
