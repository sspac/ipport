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

-- Level:SetStage(stage, stageType): the game's own 0x6daa44 (game, stage, type); the Mom's-heart teleport (spawner_teleport.c)
-- changes the floor with it, then starts the transition itself
function Level:SetStage(stage, stage_type)
    local g = api.game()
    if g == nil then return end
    P.fn(0x6daa44, "void (*)(void *, int, int)")(g, stage, stage_type)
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

-- ---------- charges and pills: the game's own adders (spawner_stats.c, spawner.c use the same calls) ----------
local PlayerC = P.classes["EntityPlayer"]
-- AddSoulCharge 0x4f08d0 / AddBloodCharge 0x4f04c4 (player, delta); the stored counts are the ints at +0x2478 / +0x247c
function PlayerC.methods.AddSoulCharge(self, n) P.fn(0x4f08d0, "void (*)(void *, int)")(self, n) end
function PlayerC.methods.AddBloodCharge(self, n) P.fn(0x4f04c4, "void (*)(void *, int)")(self, n) end
function PlayerC.methods.SetSoulCharge(self, n) P.fn(0x4f08d0, "void (*)(void *, int)")(self, n - self._soulcharge) end
function PlayerC.methods.SetBloodCharge(self, n) P.fn(0x4f04c4, "void (*)(void *, int)")(self, n - self._bloodcharge) end
-- AddPill 0x515178 (player, colour)
function PlayerC.methods.AddPill(self, colour) P.fn(0x515178, "void (*)(void *, int)")(self, colour) end

-- ItemPool:ForceAddPillEffect(effect) -> the pill colour it was given, 0x87b440 on the pool at Game+0x242c0 (spawner.c)
local Pool = P.api_objs.ItemPool
function Pool:ForceAddPillEffect(effect)
    local g = api.game()
    if g == nil then return 0 end
    return P.fn(0x87b440, "int (*)(void *, int)")(ffi.cast("uint8_t *", g) + 0x242c0, effect)
end

-- GetMovementJoystick: 0x515294 (player) -> the movement input as two floats (sticks.c reads the same call for the walk step)
local Vec2 = "struct { float x; float y; } (*)(void *)"
function PlayerC.methods.GetMovementJoystick(self)
    local v = P.fn(0x515294, Vec2)(self)
    return Vector(v.x, v.y)
end

-- curses: the level's own mask is the int at Game+0xc (0x6d02c4 ORs it with the forced curses and masks off the removed ones)
function Level:AddCurse(curse, _show_name)
    local g = api.game()
    if g == nil then return end
    local w = ffi.cast("uint32_t *", ffi.cast("uint8_t *", g) + 0xc)
    w[0] = bit.bor(w[0], curse)
end
function Level:RemoveCurses(mask)
    local g = api.game()
    if g == nil then return end
    local w = ffi.cast("uint32_t *", ffi.cast("uint8_t *", g) + 0xc)
    w[0] = bit.band(w[0], bit.bnot(mask))
end

-- ---------- positions: the room's own free-spot search and clamp (spawner.c uses both the same way) ----------
local Vec2Out = "struct { float x; float y; } (*)(void *, const float *, float, int, int)"
-- FindFreePickupSpawnPosition(pos, initialStep, avoidActiveEntities, allowPits): 0x59de50 (room, pos, step, a, b);
-- the third argument gates the loop over the room's entities (0x59e0d4), the fourth the pit test in the grid check (0x59df24)
function Room:FindFreePickupSpawnPosition(pos, step, avoid_active, allow_pits)
    local r = api.room()
    if r == nil then return pos end
    local p = ffi.new("float[2]", pos.X, pos.Y)
    local v = P.fn(0x59de50, Vec2Out)(r, p, step or 0, avoid_active and 1 or 0, allow_pits and 1 or 0)
    return Vector(v.x, v.y)
end

-- ScreenWrapPosition(pos, margin): 0x5c6148 (room, pos, four margins) keeps a position inside the floor
function Room:ScreenWrapPosition(pos, margin)
    local r = api.room()
    if r == nil then return pos end
    margin = margin or 0
    local p = ffi.new("float[2]", pos.X, pos.Y)
    local v = P.fn(0x5c6148, "struct { float x; float y; } (*)(void *, const float *, float, float, float, float)")(r, p, margin, margin, margin, margin)
    return Vector(v.x, v.y)
end

-- Room:PlayMusic: the room's own music, 0x59a070 (room); mods.c uses it to put the room's music back after a dance
function Room:PlayMusic()
    local r = api.room()
    if r ~= nil then P.fn(0x59a070, "void (*)(void *)")(r) end
end

-- Game.ScreenShakeOffset follows the game's own shake, the Vector2 at Game+0x1af360 (hud.c adds it to the HUD the same way);
-- it is refreshed once per render, before the render callbacks
function P.before_render()
    local p = gp(0x1af360)
    if p ~= nil then
        local f = ffi.cast("float *", p)
        Game.ScreenShakeOffset = Vector(f[0], f[1])
    end
end

-- Entity_Player::SwapActiveItems 0x5390f8 (player): the two active slots trade places
function PlayerC.methods.SwapActiveItems(self) P.fn(0x5390f8, "void (*)(void *)")(self) end

-- Game::End 0x88d310 (game, ending): the run's end, as the game's own endings call it (spawner.c)
function Game:End(ending)
    local g = api.game()
    if g ~= nil then P.fn(0x88d310, "void (*)(void *, int)")(g, ending or 0) end
end
