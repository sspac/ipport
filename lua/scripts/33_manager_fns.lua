-- ipport lua layer: SFXManager / Seeds methods that call the game's own functions (addresses from the PC<->iOS map,
-- tools/pcmap; `this` checked in the code: the SFX functions read the sound vector at this+0 / +8, Seeds:ForgetStageSeed
-- indexes this + 0x18 + stage * 4).

local ffi = require("ffi")
local P = __PORT
local api = P.api

local MGR_SFX = 0x55ea0
local function sfx_mgr() local m = api.manager(); return m ~= nil and ffi.cast("uint8_t *", m) + MGR_SFX or nil end

local sfx = P.api_objs.SFXManager
local seeds = P.api_objs.Seeds

function sfx:AdjustVolume(id, vol)
    local m = sfx_mgr()
    if m ~= nil and type(id) == "number" then P.fn(0x7f0998, "void (*)(void *, int, float)")(m, id, vol or 1) end
end
function sfx:Preload(id)
    local m = sfx_mgr()
    if m ~= nil and type(id) == "number" then P.fn(0x7efd0c, "void (*)(void *, int)")(m, id) end
end
function sfx:StopLoopingSounds()
    local m = sfx_mgr()
    if m ~= nil then P.fn(0x7f0d34, "void (*)(void *)")(m) end
end
function sfx:GetAmbientSoundVolume(id)
    local m = sfx_mgr()
    if m == nil or type(id) ~= "number" then return 0 end
    return P.fn(0x7f1098, "float (*)(void *, int)")(m, id)
end
function sfx:SetAmbientSound(id, vol, pitch)
    local m = sfx_mgr()
    if m ~= nil and type(id) == "number" then P.fn(0x7f0fd8, "void (*)(void *, int, float, float)")(m, id, vol or 1, pitch or 1) end
end

local function seeds_ptr() return P.seeds_ptr() end
function seeds:ForgetStageSeed(stage)
    local s = seeds_ptr()
    if s ~= nil and type(stage) == "number" and stage >= 0 and stage <= 13 then
        P.fn(0x5724a4, "void (*)(void *, int)")(s, stage)
    end
end
function seeds:CountUnlockedSeedEffects() return P.fn(0x5704a4, "int (*)(void)")() end

-- HUD:SetVisible / IsVisible. The only caller of HUD::Render (0x6ed3b0, 8.8 KB of hearts/items/charges drawing) is
-- Game::Render (0x88e54c) at 0x88ea90, `bl 0x6ed3b0` with x0 = Game + 0x47fe0 (the HUD object). Hiding replaces that
-- one call with a nop and showing writes it back, the same single-word toggle the twin-trinket and touch-button patches
-- use (loader.c patch_word refuses unless the word is one of the two expected). HUD::Update is untouched, so item
-- text, charge states and animations keep running while hidden, as on the PC.
local HUD_RENDER_CALL = 0x88ea90
local HUD_RENDER_BL = 0x94000000 + bit.band(bit.rshift(0x6ed3b0 - 0x88ea90, 2), 0x3ffffff)
local HUD_NOP = 0xd503201f
local hud_visible = true
local hud = P.api_objs.HUD
function hud:SetVisible(visible)
    local want = visible and true or false
    if want == hud_visible then return end
    local w = want and HUD_RENDER_BL or HUD_NOP
    if api.patch_word(HUD_RENDER_CALL, HUD_RENDER_BL, HUD_NOP, w) ~= 0 then hud_visible = want
    else P.log("HUD:SetVisible: the call at 0x88ea90 is not what was expected, nothing changed") end
end
function hud:IsVisible() return hud_visible end

-- MusicManager. The manager at manager + 0x55a60 holds two tracks of 0x1e0 bytes (the current one is the index at +0, the
-- layer bitmask a qword at track + 0x1c8; measured in 0x76175c EnableLayer, 0x7616cc, 0x761718):
--   0x7613dc Music::Play(this, id, s0 volume)   (0x7613c0 is the port's wrapper that loads the option volume into s0)
--   0x7616cc (this, id, s0 target volume, s1 rate): Play at volume 0, then track + 0x1d4 = 0, +0x1d8 = target, +0x1dc = rate
--   0x761718 (this, s0 rate): track + 0x1d8 = 0 (target), +0x1dc = rate, this + 0x3cc = 0   -> Fadeout
local MGR_MUSIC = 0x55a60
local TRACK_SIZE = 0x1e0
local music = P.api_objs.MusicManager
local function music_mgr() local m = api.manager(); return m ~= nil and ffi.cast("uint8_t *", m) + MGR_MUSIC or nil end
local function track(m) return m + tonumber(ffi.cast("int32_t *", m)[0]) * TRACK_SIZE end

local play_plain = music.Play
function music:Play(id, volume)
    local m = music_mgr()
    if m == nil or type(id) ~= "number" then return end
    if type(volume) == "number" then P.fn(0x7613dc, "void (*)(void *, int, float)")(m, id, volume)
    else play_plain(self, id) end
end
function music:Fadein(id, volume, rate)
    local m = music_mgr()
    if m ~= nil and type(id) == "number" then P.fn(0x7616cc, "void (*)(void *, int, float, float)")(m, id, volume or 1, rate or 0.08) end
end
function music:Fadeout(rate)
    local m = music_mgr()
    if m ~= nil then P.fn(0x761718, "void (*)(void *, float)")(m, rate or 0.08) end
end
function music:EnableLayer(layer)
    local m = music_mgr()
    if m ~= nil then P.fn(0x76175c, "void (*)(void *, int, int)")(m, layer or 0, 0) end
end
function music:DisableLayer(layer)
    local m = music_mgr(); if m == nil then return end
    local mask = ffi.cast("uint64_t *", track(m) + 0x1c8)
    mask[0] = bit.band(mask[0], bit.bnot(bit.lshift(1ULL, layer or 0)))
end
function music:IsLayerEnabled(layer)
    local m = music_mgr(); if m == nil then return false end
    return bit.band(ffi.cast("uint64_t *", track(m) + 0x1c8)[0], bit.lshift(1ULL, layer or 0)) ~= 0ULL
end

-- GridEntityDoor methods, on the door object itself (`this` = the door: 0x726268 and 0x7262ac read the state at +0x10 and
-- the door flags at +0x318, 0x723490 reads the direction at +0x1ac; addresses from the PC<->iOS map, tools/pcmap).
--   0x726268 Bar (this)                    0x7262ac Open (this)                 0x723328 Close (this, w1 force)
--   0x7257d0 CanBlowOpen (this) -> bool     0x723490 SpawnDust (this)
--   0x72515c TryBlowOpen (this, w1 fromExplosion, x2 source Entity or null: the code tests cbz x2 and reads its Type/Variant)
--   0x7259d4 TryUnlock (this, x1 player, w2 force)       0x726448 SetRoomTypes (this, w1 current, w2 target)
local GRID = P.api_objs.GridEntity
local function door_of(self)
    local g = rawget(self, "_p")
    if g == nil or ffi.cast("int32_t *", g + 0x08)[0] ~= 16 then return nil end
    return g
end
local function door_fn(name, addr, ctype, conv)
    GRID[name] = function(self, ...)
        local d = door_of(self); if d == nil then return nil end
        local f = P.fn(addr, ctype)
        return conv(f, d, ...)
    end
end
local function ptr(e) return e ~= nil and ffi.cast("void *", e) or nil end
door_fn("Bar", 0x726268, "void (*)(void *)", function(f, d) f(d) end)
door_fn("Open", 0x7262ac, "void (*)(void *)", function(f, d) f(d) end)
door_fn("Close", 0x723328, "void (*)(void *, int)", function(f, d, force) f(d, force and 1 or 0) end)
door_fn("CanBlowOpen", 0x7257d0, "int (*)(void *)", function(f, d) return f(d) ~= 0 end)
door_fn("SpawnDust", 0x723490, "void (*)(void *)", function(f, d) f(d) end)
door_fn("TryBlowOpen", 0x72515c, "void (*)(void *, int, void *)", function(f, d, from_explosion, source)
    f(d, from_explosion and 1 or 0, ptr(source))     -- the return register is not measured: the result is not reported
end)
door_fn("TryUnlock", 0x7259d4, "void (*)(void *, void *, int)", function(f, d, player, force)
    if player == nil then return end
    f(d, ptr(player), force and 1 or 0)
end)
door_fn("SetRoomTypes", 0x726448, "void (*)(void *, int, int)", function(f, d, cur, target) f(d, cur or 0, target or 0) end)

-- Game run counters. The PC<->iOS map has one anchor in this block: Challenge PC +0x1c319c = iOS +0x1cf438 (delta 0xc29c,
-- also the game's own 24 accesses at 0x1cf438). The PC fields around it (0x1c3174..0x1c31b8) form one contiguous
-- sub-block, so they keep that delta. Reads/writes of 0x1cf41c/0x1cf420 are seen in the image (int loads and stores);
-- the rest of the block follows the same delta.
do
    local game = P.api_objs.Game
    local D = 0xc29c
    local function gp(off) local g = api.game(); return g ~= nil and ffi.cast("int32_t *", ffi.cast("uint8_t *", g) + off) or nil end
    local function counter(get, add, clear, pc_off)
        local off = pc_off + D
        if get then game[get] = function(self) local p = gp(off); return p ~= nil and p[0] or 0 end end
        if add then game[add] = function(self, n) local p = gp(off); if p ~= nil then p[0] = p[0] + (n or 1) end end end
        if clear then game[clear] = function(self) local p = gp(off); if p ~= nil then p[0] = 0 end end end
    end
    counter("GetStagesWithoutDamage", "AddStageWithoutDamage", "ClearStagesWithoutDamage", 0x1c3184)
    counter("GetStagesWithoutHeartsPicked", "AddStageWithoutHeartsPicked", "ClearStagesWithoutHeartsPicked", 0x1c3180)
    counter("GetTreasureRoomVisitCount", "AddTreasureRoomsVisited", nil, 0x1c3178)
    counter("GetDevilRoomDeals", "AddDevilRoomDeal", nil, 0x1c3188)
    counter("GetDonationModGreed", nil, "ClearDonationModGreed", 0x1c318c)
    counter("GetDonationModAngel", nil, "ClearDonationModAngel", 0x1c3190)
    counter("GetLastDevilRoomStage", nil, nil, 0x1c3174)
    function game:SetLastDevilRoomStage(v) local p = gp(0x1c3174 + D); if p ~= nil then p[0] = v end end
    function game:DonateGreed(n) local p = gp(0x1c318c + D); if p ~= nil then p[0] = p[0] + (n or 1) end end
    function game:DonateAngel(n) local p = gp(0x1c3190 + D); if p ~= nil then p[0] = p[0] + (n or 1) end end
end

-- Game + 0x1af35c / 0x1af36c / 0x1af370: PC +0x1a30ec / +0x1a30fc / +0x1a3100 at the frame counter's delta (0xc270); the image
-- reads them as int, float (ldr s) and int, matching ScreenShakeCountdown, DarknessModifier, TargetDarkness.
do
    local game = P.api_objs.Game
    local function at(off, ct) local g = api.game(); return g ~= nil and ffi.cast(ct, ffi.cast("uint8_t *", g) + off) or nil end
    function game:GetScreenShakeCountdown() local p = at(0x1af35c, "int32_t *"); return p ~= nil and p[0] or 0 end
    function game:GetDarknessModifier() local p = at(0x1af36c, "float *"); return p ~= nil and p[0] or 0 end
    function game:GetTargetDarkness() local p = at(0x1af370, "int32_t *"); return p ~= nil and p[0] or 0 end
end

-- Entity:GetDropRNG: the RNG object at entity + 0x3d8 (PC +0x334 -> iOS +0x3d8, exact in the PC<->iOS map; the image seeds an
-- RNG there from seven constructors). It is the live object, so a mod's SetSeed/Next change the game's own drop sequence.
do
    local Entity = P.classes.Entity
    if Entity ~= nil then
        Entity.methods.GetDropRNG = function(self) return P.rng_live(ffi.cast("uint8_t *", self) + 0x3d8) end
    end
end
