-- ipport lua layer: the rest of EntityNPC and EntityPickup that could be measured.
-- Every game function or field below was read out of the iOS image; the comment says where.

local ffi = require("ffi")
local P = __PORT
local api = P.api

local NPC = P.classes["EntityNPC"]
local Pickup = P.classes["EntityPickup"]
local function u8(self, off) return ffi.cast("uint8_t *", self)[off] end
local function i32(self, off) return ffi.cast("int *", ffi.cast("uint8_t *", self) + off)[0] end

-- champion: byte +0xd0f is set by MakeChampion (0x6825bc) and by Morph (0x689070); the colour index is the int at +0xd10;
-- a boss colour variant is the int at +0xd24, -1 for the plain boss (bossbars.c NPC_CHAMPION / NPC_BOSS_COLOUR)
function NPC.methods.IsChampion(self) return u8(self, 0xd0f) ~= 0 end
function NPC.methods.GetChampionColorIdx(self) if u8(self, 0xd0f) == 0 then return -1 end return i32(self, 0xd10) end
function NPC.methods.GetBossColorIdx(self) return i32(self, 0xd24) end

-- MakeChampion(npc, seed, colour, again): colour < 0 rolls one from the seed; the game does nothing to an NPC that already is a
-- champion unless `again` (spawner.c, 0x6825dc). PC's Init flag is that last argument.
function NPC.methods.MakeChampion(self, seed, idx, init)
    P.fn(0x6825bc, "void (*)(void *, int, int, int)")(self, seed, idx == nil and -1 or idx, init and 1 or 0)
end

-- Morph(npc, type, variant, subtype, champion colour or -1) 0x689070: stores the new type, reloads the config and re-inits;
-- returns early (0) when the entity already is that type/variant/subtype with that champion colour
function NPC.methods.Morph(self, t, v, s, champion)
    return P.fn(0x689070, "int (*)(void *, int, int, int, int)")(self, t, v, s, champion == nil and -1 or champion) ~= 0
end

function NPC.methods.PlaySound(_self, id, volume, delay, loop, pitch)
    return SFXManager():Play(id, volume or 1, delay or 0, loop or false, pitch or 1)
end

-- the Cpp list the queries return: Size, Get(index from 0), #list
local EntityList = {}
EntityList.__index = function(self, k)
    if k == "Size" then return #rawget(self, "_t") end
    if k == "Get" then return function(l, i) return rawget(l, "_t")[i + 1] end end
    return nil
end
EntityList.__len = function(self) return #rawget(self, "_t") end
EntityList.__newindex = function(_, k) error("EntityList." .. tostring(k) .. " is read only", 2) end
P.EntityList = function(t) return setmetatable({ _t = t }, EntityList) end

local function npcs(pred)
    local out = {}
    for _, e in ipairs(Isaac.GetRoomEntities()) do
        if e._exists ~= 0 and e.Type >= 10 and e.Type < 1000 and pred(e) then out[#out + 1] = e:ToNPC() end
    end
    return P.EntityList(out)
end
function NPC.methods.QueryNPCsType(_self, t, v)
    v = v or -1
    return npcs(function(e) return e.Type == t and (v == -1 or e.Variant == v) end)
end
function NPC.methods.QueryNPCsSpawnerType(_self, spawner, t, only_enemies)
    return npcs(function(e)
        return e.SpawnerType == spawner and (t == nil or t == 0 or e.Type == t) and (not only_enemies or e:IsEnemy())
    end)
end
function NPC.methods.GetAliveEnemyCount(_self)
    local n = 0
    for _, e in ipairs(Isaac.GetRoomEntities()) do
        if e:IsEnemy() and e:IsActiveEnemy(false) then n = n + 1 end
    end
    return n
end

-- coin pickups (variant 20): penny 1, nickel 5, dime 10, double penny 2, lucky penny 1, sticky nickel 5, golden penny 1
local COIN_VALUE = { [1] = 1, [2] = 5, [3] = 10, [4] = 2, [5] = 1, [6] = 5, [7] = 1 }
function Pickup.methods.GetCoinValue(self)
    if self.Variant ~= 20 then return 0 end
    return COIN_VALUE[self.SubType] or 0
end

-- the player's side of the same block
local Player = P.classes["EntityPlayer"]
-- 0x508b9c: 2 with Mom's Purse (0x8b) or Belt of Trinkets (0x1ca), else 1 (twintrinkets.c)
function Player.methods.GetMaxTrinkets(self) return P.fn(0x508b9c, "int (*)(void *)")(self) end
function Player.methods.AreControlsEnabled(self) return self.ControlsEnabled end

-- costumes: AddCostume 0x4ff060 (player, config item, 0) and RemoveCostume 0x4ff5c4 (player, config item), as the port's own
-- dancers use them (mods.c); the third argument is 0 for a normal costume (taken as PC's itemStateOnly = false)
local function item_ptr(item) return rawget(item, "_p") end
function Player.methods.AddCostume(self, item, state_only)
    if item == nil then return end
    P.fn(0x4ff060, "void (*)(void *, void *, int)")(self, item_ptr(item), state_only and 1 or 0)
end
function Player.methods.RemoveCostume(self, item)
    if item == nil then return end
    P.fn(0x4ff5c4, "void (*)(void *, void *)")(self, item_ptr(item))
end
function Player.methods.AddNullCostume(self, id)
    local item = Isaac.GetItemConfig():GetNullItem(id)
    if item then Player.methods.AddCostume(self, item, false) end
end

-- ---------- derived from fields already measured (20_entity.lua) ----------
local Entity = P.classes["Entity"]
-- the visible byte of the entity, 0x1c1 (the draw of the entity updates gates on it)
function Entity.methods.IsVisible(self) return u8(self, 0x1c1) ~= 0 end
-- "true every X frames": the frame counter modulo X equals the offset (docs: Entity:IsFrame)
function Entity.methods.IsFrame(self, frame, offset)
    if frame == nil or frame <= 0 then return false end
    return self.FrameCount % frame == (offset or 0)
end

