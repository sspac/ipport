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
