-- ipport lua layer: the entity classes over the iOS image's own objects.
--
-- Like PROJECT BABYLON, an entity is an FFI pointer to a struct whose fields
-- carry their byte offsets (the fork's "type name : offset" syntax). The
-- offsets are the iOS 1.4 image's, NOT the PC exe's: every one below was
-- measured by a layer of the port (named next to it). A PC field missing here
-- was simply not measured yet; asking for it logs "not on the Android port yet"
-- once and answers nil (10_native.lua).
--
-- Fields that are Vectors are read as copies (entity.Position.X = 5 does not
-- move anything, exactly like on PC); write the whole value to move it.

local ffi = require("ffi")
local P = __PORT
local api = P.api
local Vector_t = P.Vector_t
local band, bor, bnot = bit.band, bit.bor, bit.bnot

-- [ctype, field, offset, source]
local ENTITY_FIELDS = {
    { "int", "Index", 0x30 },                       -- bossbars.c E_INDEX
    { "int", "Type", 0x38 },                        -- ffminion.c E_TYPE
    { "int", "Variant", 0x3c },
    { "int", "SubType", 0x40 },
    { "uint8_t", "_sprite", 0x50 },                 -- the embedded Sprite (ffminion.c E_SPRITE)
    { "uint64_t", "_flags", 0x1b8 },                -- EntityFlags (ffminion.c E_FLAGS)
    { "uint8_t", "_exists", 0x1c2 },                -- ffminion.c E_EXISTS
    { "uint8_t", "_dead", 0x1c3 },                  -- ffminion.c E_DEAD
    { "int", "GridCollisionClass", 0x1e0 },         -- ffoffsets.h
    { "int", "EntityCollisionClass", 0x1e4 },       -- ffoffsets.h
    { "struct Vector", "_pos", 0x310 },             -- Position (ffminion.c E_POS)
    { "struct Vector", "_spriteoffset", 0x320 },    -- SpriteOffset (ffoffsets.h)
    { "struct Vector", "_vel", 0x334 },             -- Velocity (ffminion.c E_VEL_DEFAULT)
    { "float", "Friction", 0x340 },                 -- the ctor 0x82bd2c copies the config's +0x33c here; ffminion.c: pickups scale it
    { "uint8_t", "_visible", 0x1c1 },               -- 1 from the ctor 0x82bd5c; gates the sprite draw of the entity updates (0x5b4b6c, 0x5b5cac, ..) and flickers (0x6453c0 xor 1)
    { "int", "_spawnframe", 0x2f4 },                -- the ctor 0x82bd00-0x82bd0c stores the game's frame counter (Game+0x1af34c) here
    { "float", "Size", 0x344 },                     -- ffminion.c E_SIZE
    { "float", "Mass", 0x350 },                     -- ffoffsets.h
    { "float", "HitPoints", 0x354 },                -- bossbars.c E_HP
    { "float", "MaxHitPoints", 0x358 },             -- ffminion.c (NPC::TakeDamage clamp)
    { "void *", "_parent", 0x390 },                 -- bossbars.c E_PARENT
    { "void *", "_spawner", 0x3a8 },                -- bossbars.c E_SPAWNER; Familiar.Player too (ffminion.c)
}

local PLAYER_FIELDS = {                             -- ffheart.c, ffchars.c, eid.c, statsplus.c
    { "int", "_maxhearts", 0x16b8 },
    { "int", "_redhearts", 0x16bc },
    { "int", "_soulhearts", 0x16c4 },
    { "int", "_blackmask", 0x16c8 },
    { "int", "_keys", 0x16d4 },
    { "int", "_bombs", 0x16dc },
    { "int", "_coins", 0x16e0 },
    { "int", "_playertype", 0x1738 },
    { "float", "MaxFireDelay", 0x1834 },
    { "float", "ShotSpeed", 0x1838 },
    { "float", "Damage", 0x1844 },
    { "float", "TearRange", 0x1854 },
    { "uint64_t", "_tearflags_lo", 0x1858 },
    { "uint64_t", "_tearflags_hi", 0x1860 },
    { "float", "MoveSpeed", 0x194c },
    { "float", "Luck", 0x1950 },
    { "uint8_t", "_canfly", 0x1954 },
    { "int", "_cacheflags", 0x1958 },
    { "int", "_active0", 0x1964 },                  -- active slot 0 item id (eid.c PLAYER_ACTIVES, stride 0x1c)
    { "int", "ControllerIndex", 0x19ec },
    { "int", "_trinket0", 0x1ab0 },                 -- eid.c PLAYER_TRINKETS
    { "int", "_trinket1", 0x1ab4 },
    { "int", "_pocket0", 0x1c10 },                  -- eid.c PLAYER_POCKET (slot 0)
    { "int", "_soulcharge", 0x2478 },
    { "int", "_bloodcharge", 0x247c },
}

local NPC_FIELDS = {                                -- ffoffsets.h
    { "uint8_t", "_nodoors", 0x384 },
    { "int", "State", 0xb70 },
    { "int", "StateFrame", 0xb7c },
    { "int", "ProjectileCooldown", 0xba0 },
    { "int", "I1", 0xbd0 },
    { "int", "I2", 0xbd4 },
    { "struct Vector", "_v1", 0xbe0 },
    { "struct Vector", "_v2", 0xbe8 },
}

local PICKUP_FIELDS = {                             -- eid.c
    { "int", "OptionsPickupIndex", 0x55c },
    { "uint8_t", "_touched", 0x560 },
    { "int", "Price", 0x564 },
}

local PROJ_FIELDS = {                               -- ffoffsets.h
    { "float", "Height", 0x400 },
    { "float", "FallingSpeed", 0x404 },
    { "float", "FallingAccel", 0x408 },
    { "float", "Scale", 0x410 },
    { "uint64_t", "ProjectileFlags", 0x428 },
}

local EFFECT_FIELDS = {
    { "int", "Timeout", 0x454 },                    -- ffoffsets.h
    -- Update 0x63c1fc: 0x448 is 0 until the first update (0x63c5f4..0x63c600 set it to 1) and then counts up
    -- (0x63c6b0..0x63c6b8 +1), the effect's State; 0x454 (Timeout) is compared against 0x458 minus 15 at
    -- 0x63c6bc..0x63c6c4 for the fade, so 0x458 is the LifeSpan.
    { "int", "State", 0x448 },
    { "int", "LifeSpan", 0x458 },
}

-- Shot entities. Tear (ctor 0x848740, Update 0x8494b8): Height stored by the ctor helper 0x848cc8 (str s0,[+0x400],
-- -23.0 at 0x8489c0), FallingSpeed 0x404 (random start 0x8489b8), FallingAccel 0x408 (0 at 0x8489bc), 0x410/0x414
-- are written together by the scale setters (0x84b0d4/0x84b0d8, 0x850178/0x85017c ...): 0x414 = BaseScale (1.0 at
-- 0x8489e0), 0x410 = Scale. The ctor zeroes the 16 bytes at 0x418 (0x848a08) and Update moves them as two
-- x registers (0x849e7c..0x849e98, child tears get them masked): TearFlags lo/hi. Bit 17 (TEAR_WAIT) is tested at
-- 0x8497b8 together with the int at 0x428, which counts down per frame (0x8497fc..0x849800): WaitFrames.
-- 0x42c is a Vector the update fills from the velocity (0x84981c..0x849828).
local TEAR_FIELDS = {
    { "float", "Height", 0x400 },
    { "float", "FallingSpeed", 0x404 },
    { "float", "FallingAcceleration", 0x408 },
    { "float", "Scale", 0x410 },
    { "float", "BaseScale", 0x414 },
    { "uint64_t", "_flags_lo", 0x418 },
    { "uint64_t", "_flags_hi", 0x420 },
    { "int", "WaitFrames", 0x428 },
    { "struct Vector", "ContinueVelocity", 0x42c },
}
-- Bomb ctor 0x623e00: 0x400 = 45 (0x2d) frames of fuse, 0x408 = 100.0 (the explosion damage), 0x424 = 1.0
-- (0x623ec0: x at 0x420 = 0x3f80000000040004), 0x428 is a zeroed 16-byte BitSet128 (0x623edc) that Update loads as
-- two x registers (0x624140): the flags.
local BOMB_FIELDS = {
    { "int", "_countdown", 0x400 },
    { "float", "ExplosionDamage", 0x408 },
    { "float", "RadiusMultiplier", 0x424 },
    { "uint64_t", "_flags_lo", 0x428 },
    { "uint64_t", "_flags_hi", 0x430 },
}
-- Laser: 0x7dad38 stores the angle in degrees to 0x408 and 0x40c (the sprite rotation, angle - 90, to 0x134) after
-- shifting the previous 0x40c into 0x410: 0x408 = StartAngleDegrees, 0x40c = AngleDegrees, 0x410 = LastAngleDegrees
-- (PC<->iOS map: AngleDegrees exact on 0x40c). Timeout is the int at 0x448 (the init stores its argument there,
-- 0x7dbe14, Update compares it at 0x7e3e5c; PC<->iOS map: exact); the counter at 0x5b0 that Update decrements is something else.
-- 0x418/0x420 are loaded as x pairs by Update (0x7e3e00) and cleared with bic (0x7e3e74): TearFlags.
-- Init 0x7dbf84: the Vector at 0x400 starts zero, Update 0x7dd8f4..0x7dd91c adds it to the parent's position
-- (+0x310) unless the byte at 0x50c is set: ParentOffset / DisableFollowParent. The byte at 0x44c starts 1
-- (0x7dc010) and Update clears it at 0x7e4378 after its first pass: FirstUpdate. MaxDistance is the float at 0x4f8
-- (zeroed by the init at 0x7dc034 together with HomingType at 0x4fc; PC<->iOS map: exact). The +inf at 0x5b4 is not it.
local LASER_FIELDS = {
    { "struct Vector", "ParentOffset", 0x400 },
    { "uint8_t", "_disable_follow", 0x50c },
    { "uint8_t", "_first_update", 0x44c },
    { "float", "MaxDistance", 0x4f8 },
    { "float", "StartAngleDegrees", 0x408 },
    { "float", "AngleDegrees", 0x40c },
    { "float", "LastAngleDegrees", 0x410 },
    { "uint64_t", "_flags_lo", 0x418 },
    { "uint64_t", "_flags_hi", 0x420 },
    { "int", "Timeout", 0x448 },
}
-- Knife ctor 0x726be8 zeroes 16 bytes at 0x400 (0x726d0c) which Update loads as x pairs: the flags; 0x420 = 1.0 is
-- the scale, 0x428 the rotation (rangefix.c).
local KNIFE_FIELDS = {
    { "uint64_t", "_flags_lo", 0x400 },
    { "uint64_t", "_flags_hi", 0x408 },
    { "float", "Scale", 0x420 },
    { "float", "Rotation", 0x428 },
}

local function cdef_struct(name, ...)
    local all, seen = {}, {}
    for _, list in ipairs({ ... }) do
        for _, f in ipairs(list) do all[#all + 1] = f end
    end
    table.sort(all, function(a, b) return a[3] < b[3] end)
    local out = { "struct " .. name .. " {" }
    for _, f in ipairs(all) do
        assert(not seen[f[2]], name .. ": field twice: " .. f[2]); seen[f[2]] = true
        out[#out + 1] = string.format("  %s %s : 0x%x;", f[1], f[2], f[3])
    end
    out[#out + 1] = "};"
    ffi.cdef(table.concat(out, "\n"))
end

cdef_struct("Entity", ENTITY_FIELDS)
cdef_struct("EntityPlayer", ENTITY_FIELDS, PLAYER_FIELDS)
cdef_struct("EntityNPC", ENTITY_FIELDS, NPC_FIELDS)
cdef_struct("EntityPickup", ENTITY_FIELDS, PICKUP_FIELDS)
cdef_struct("EntityProjectile", ENTITY_FIELDS, PROJ_FIELDS)
cdef_struct("EntityEffect", ENTITY_FIELDS, EFFECT_FIELDS)
cdef_struct("EntityFamiliar", ENTITY_FIELDS)
cdef_struct("EntityTear", ENTITY_FIELDS, TEAR_FIELDS)
cdef_struct("EntityBomb", ENTITY_FIELDS, BOMB_FIELDS)
cdef_struct("EntityLaser", ENTITY_FIELDS, LASER_FIELDS)
cdef_struct("EntityKnife", ENTITY_FIELDS, KNIFE_FIELDS)

-- ---------- class machinery: getters, setters, methods, inheritance ----------

local classes = {}
P.classes = classes

local function class(name, parent)
    local c = { name = name, get = {}, set = {}, methods = {}, parent = parent }
    if parent then
        setmetatable(c.get, { __index = parent.get })
        setmetatable(c.set, { __index = parent.set })
        setmetatable(c.methods, { __index = parent.methods })
    end
    local get, set, methods = c.get, c.set, c.methods
    c.mt = {
        __index = function(self, k)
            local g = get[k]
            if g then return g(self) end
            local m = methods[k]
            if m then return m end
            if type(k) == "string" and k:sub(1, 1) ~= "_" then
                return P.missing_fn(name .. "." .. k)
            end
            return nil
        end,
        __newindex = function(self, k, v)
            local s = set[k]
            if s then return s(self, v) end
            error(name .. "." .. tostring(k) .. " cannot be written on the Android port", 2)
        end,
        __eq = function(a, b) return P.addr(a) == P.addr(b) end,
        __tostring = function(self) return string.format("%s(%d.%d.%d)", name, self.Type, self.Variant, self.SubType) end,
    }
    c.ptr = ffi.typeof("struct " .. name .. " *")
    P.pc_class(name, c.mt, methods, "struct " .. name, "struct " .. name .. " *")
    ffi.metatype("struct " .. name, c.mt)
    P.pc_class_global(name, c.mt)
    classes[name] = c
    return c
end

-- the plain fields: a real struct field resolves before __index, so these getters only
-- matter for names the struct does not carry; kept for the Vector copies below
local function plain(c, fields)
    for _, f in ipairs(fields) do
        local k = f[2]
        if k:sub(1, 1) ~= "_" then
            if f[1] == "struct Vector" then
                c.get[k] = function(self) local v = self[k]; return Vector_t(v.X, v.Y) end
            elseif f[1] == "uint64_t" then
                c.get[k] = function(self) return tonumber(self[k]) end
                c.set[k] = function(self, v) self[k] = v end
            else
                c.get[k] = function(self) return self[k] end
                c.set[k] = function(self, v) self[k] = v end
            end
        end
    end
end

local function bool_field(c, name, raw)             -- a byte flag as a real boolean (0 is true in Lua)
    c.get[name] = function(self) return self[raw] ~= 0 end
    c.set[name] = function(self, v) self[raw] = v and 1 or 0 end
end

local function vec_field(c, name, raw)
    c.get[name] = function(self) local v = self[raw]; return Vector_t(v.X, v.Y) end
    c.set[name] = function(self, v) self[raw].X = v.X; self[raw].Y = v.Y end
end

-- ---------- Entity ----------

local Entity = class("Entity")
plain(Entity, ENTITY_FIELDS)
vec_field(Entity, "Position", "_pos")
vec_field(Entity, "Velocity", "_vel")
vec_field(Entity, "SpriteOffset", "_spriteoffset")
bool_field(Entity, "Visible", "_visible")
-- FrameCount: frames since the entity was made, the game's counter minus the one its ctor stored (0x82bd00)
Entity.get.FrameCount = function(self)
    local g = api.game()
    if g == nil then return 0 end
    return ffi.cast("int *", ffi.cast("uint8_t *", g) + 0x1af34c)[0] - self._spawnframe
end

local function cast(cname, e) return ffi.cast(classes[cname].ptr, e) end
P.cast = cast

-- an entity pointer from the game: the right class for its type
local TYPE_CLASS = { [1] = "EntityPlayer", [2] = "EntityTear", [3] = "EntityFamiliar", [4] = "EntityBomb",
    [5] = "EntityPickup", [7] = "EntityLaser", [8] = "EntityKnife", [9] = "EntityProjectile", [1000] = "EntityEffect" }
function P.entity(p)
    if P.isnull(p) then return nil end
    local e = ffi.cast(Entity.ptr, p)
    local t = e.Type
    local cname = TYPE_CLASS[t] or ((t >= 10 and t < 1000) and "EntityNPC") or "Entity"
    return ffi.cast(classes[cname].ptr, p)
end

-- an entity whose class is known before its Type is written (inside its own Init)
function P.entity_as(p, cname)
    if P.isnull(p) then return nil end
    return ffi.cast(classes[cname].ptr, p)
end

local function base(self) return ffi.cast(Entity.ptr, self) end

function Entity.methods.Exists(self) return self._exists ~= 0 end
function Entity.methods.IsDead(self) return self._dead ~= 0 end
function Entity.methods.GetPtrHash(self) return P.addr(self) end
function Entity.methods.HasEntityFlags(self, f) return band(self._flags, f) ~= 0 end
function Entity.methods.AddEntityFlags(self, f) self._flags = bor(self._flags, f) end
function Entity.methods.ClearEntityFlags(self, f) self._flags = band(self._flags, bnot(ffi.cast("uint64_t", f))) end
function Entity.methods.GetEntityFlags(self) return self._flags end
function Entity.methods.IsEnemy(self) return self.Type >= 10 and self.Type < 1000 end
function Entity.methods.IsVulnerableEnemy(self) return self:IsEnemy() and self.MaxHitPoints > 0 end
-- the game's own test, the one a room counts for its clear (vtable +0x90, spawner.c VT_ACTIVE_ENEMY)
function Entity.methods.IsActiveEnemy(self, include_dead)
    return self:IsEnemy() and P.virtual(self, 0x90 / 8, "bool (*)(void *, bool)")(self, include_dead and true or false)
end
-- an NPC (type 10..999) is a boss when its byte +0xcc9 is set (bossbars.c NPC_BOSS)
function Entity.methods.IsBoss(self)
    local t = self.Type
    return t >= 10 and t < 1000 and ffi.cast("uint8_t *", self)[0xcc9] ~= 0
end
function Entity.get.Parent(self) return P.entity(self._parent) end
function Entity.set.Parent(self, v) self._parent = v end
function Entity.get.SpawnerEntity(self) return P.entity(self._spawner) end
function Entity.get.SpawnerType(self) local s = self._spawner; return P.isnull(s) and 0 or ffi.cast(Entity.ptr, s).Type end

-- PC: GetData() is a per-entity Lua table; kept here by address and dropped with the entity
-- (40_mods.lua forgets the tables of entities that left the room)
local data, data_index = {}, {}
P.entity_data, P.entity_data_index = data, data_index
function Entity.methods.GetData(self)
    local k, idx = P.addr(self), self.Index
    local d = data[k]
    if d == nil or data_index[k] ~= idx then
        d = {}
        data[k], data_index[k] = d, idx
    end
    return d
end

function Entity.methods.GetSprite(self) return P.sprite_at(ffi.cast("uint8_t *", self) + 0x50) end
-- Remove, not kill: no death, no drops (vtable +0x58, spawner.c VT_REMOVE)
function Entity.methods.Remove(self) P.virtual(self, 0x58 / 8, "void (*)(void *)")(self) end
-- Kill: vtable slot 10 (+0x50). The base one 0x82df3c sets the dead byte +0x1c3 once and runs
-- the death (0x82df94) unless slot 19 says no; NPCs override it (0x684790), as on PC.
function Entity.methods.Kill(self) P.virtual(self, 0x50 / 8, "void (*)(void *)")(self) end

-- Status effects: the game's own adders (module 0x82f000..0x830800). Each takes (entity, EntityRef *source,
-- duration) plus a float / colour where the PC one has it; the flag word at +0x1b8 and the timers are theirs.
local STATUS_FN = {
    Freeze   = { 0x82f14c, "void (*)(void *, struct PortEntityRef *, int)" },
    Poison   = { 0x82f294, "void (*)(void *, struct PortEntityRef *, int, float)" },
    Slowing  = { 0x82f4a0, "void (*)(void *, struct PortEntityRef *, int, float *, float)" },
    Charmed  = { 0x82f5c4, "void (*)(void *, struct PortEntityRef *, int)" },
    Confusion = { 0x82f914, "void (*)(void *, struct PortEntityRef *, int, int)" },
    Fear     = { 0x82fc08, "void (*)(void *, struct PortEntityRef *, int)" },
    Burn     = { 0x82fde8, "void (*)(void *, struct PortEntityRef *, int, float)" },
}
local function source_ref(src)
    local ref = ffi.new("struct PortEntityRef")
    if src and src.Entity then ref.entity = src.Entity end
    return ref
end
function Entity.methods.AddFreeze(self, src, dur) P.fn(STATUS_FN.Freeze[1], STATUS_FN.Freeze[2])(self, source_ref(src), dur or 0) end
function Entity.methods.AddPoison(self, src, dur, dmg) P.fn(STATUS_FN.Poison[1], STATUS_FN.Poison[2])(self, source_ref(src), dur or 0, dmg or 0) end
function Entity.methods.AddSlowing(self, src, dur, slow, color)
    local mem = ffi.new("float[11]")
    P.color_to_mem(mem, color or Color(1, 1, 1, 1, 0, 0, 0))
    P.fn(STATUS_FN.Slowing[1], STATUS_FN.Slowing[2])(self, source_ref(src), dur or 0, mem, slow or 0.5)
end
function Entity.methods.AddCharmed(self, src, dur) P.fn(STATUS_FN.Charmed[1], STATUS_FN.Charmed[2])(self, source_ref(src), dur or 0) end
function Entity.methods.AddConfusion(self, src, dur, ignore_bosses)
    P.fn(STATUS_FN.Confusion[1], STATUS_FN.Confusion[2])(self, source_ref(src), dur or 0, ignore_bosses and 1 or 0)
end
function Entity.methods.AddFear(self, src, dur) P.fn(STATUS_FN.Fear[1], STATUS_FN.Fear[2])(self, source_ref(src), dur or 0) end
function Entity.methods.AddBurn(self, src, dur, dmg) P.fn(STATUS_FN.Burn[1], STATUS_FN.Burn[2])(self, source_ref(src), dur or 0, dmg or 0) end

-- derived from the measured fields
function Entity.methods.AddVelocity(self, v) self.Velocity = self.Velocity + v end
function Entity.methods.HasFullHealth(self) return self.HitPoints >= self.MaxHitPoints end
function Entity.methods.AddHealth(self, amount) self.HitPoints = math.min(self.MaxHitPoints, self.HitPoints + amount) end
function Entity.methods.Die(self) self:Kill() end
function Entity.methods.GetColor(self) return self:GetSprite().Color end
function Entity.methods.SetSpriteFrame(self, anim, frame) self:GetSprite():SetFrame(anim, frame) end

-- the parent chain (+0x390, the same walk the status adders at 0x82f0fc make)
function Entity.methods.GetLastParent(self)
    local e, n = self, 0
    while e._parent ~= nil and n < 64 do e = P.entity(e._parent); n = n + 1 end
    return e
end
function Entity.methods.HasCommonParentWithEntity(self, other)
    return other ~= nil and P.addr(ffi.cast("void *", self:GetLastParent())) == P.addr(ffi.cast("void *", other:GetLastParent()))
end

-- the casts
function Entity.methods.ToPlayer(self) return self.Type == 1 and cast("EntityPlayer", self) or nil end
function Entity.methods.ToTear(self) return self.Type == 2 and cast("EntityTear", self) or nil end
function Entity.methods.ToFamiliar(self) return self.Type == 3 and cast("EntityFamiliar", self) or nil end
function Entity.methods.ToBomb(self) return self.Type == 4 and cast("EntityBomb", self) or nil end
function Entity.methods.ToPickup(self) return self.Type == 5 and cast("EntityPickup", self) or nil end
function Entity.methods.ToLaser(self) return self.Type == 7 and cast("EntityLaser", self) or nil end
function Entity.methods.ToKnife(self) return self.Type == 8 and cast("EntityKnife", self) or nil end
function Entity.methods.ToProjectile(self) return self.Type == 9 and cast("EntityProjectile", self) or nil end
function Entity.methods.ToEffect(self) return self.Type == 1000 and cast("EntityEffect", self) or nil end
function Entity.methods.ToNPC(self) return (self.Type >= 10 and self.Type < 1000) and cast("EntityNPC", self) or nil end

-- the game's own damage: the entity's vtable slot 9 (measured for NPCs and pickups, ffminion.c)
ffi.cdef[[
struct PortEntityRef { uint8_t pad[0x28]; void *entity; uint8_t rest[0x20]; };
typedef int (*port_take_damage_fn)(void *, float, uint64_t, struct PortEntityRef *, int);
]]
function Entity.methods.TakeDamage(self, amount, flags, source, countdown)
    if not (self.Type >= 10 and self.Type < 1000) then return P.missing_fn("Entity:TakeDamage (non-NPC)")() end
    local vt = ffi.cast("void ***", self)[0]
    local fn = ffi.cast("port_take_damage_fn", vt[9])
    local ref = ffi.new("struct PortEntityRef")
    if source and source.Entity then ref.entity = source.Entity end
    return fn(self, amount or 0, flags or 0, ref, countdown or 0) ~= 0
end

-- EntityRef: PC's wrapper with .Entity, .Type, .Variant...
local ref_mt = { __index = function(r, k)
    local e = rawget(r, "Entity")
    if e and (k == "Type" or k == "Variant" or k == "SpawnerType" or k == "Position" or k == "Velocity") then return e[k] end
    return nil
end }
ref_mt.__type = "EntityRef"
function EntityRef(e) return setmetatable({ Entity = e }, ref_mt) end
P.ref = EntityRef

-- ---------- EntityPlayer ----------

local Player = class("EntityPlayer", Entity)
plain(Player, PLAYER_FIELDS)
bool_field(Player, "CanFly", "_canfly")
-- ControlsEnabled: where the iOS Player keeps it was not found, so it is the port's own switch: false makes the game's
-- own shoot reads of that controller (Player::Update, lua_hooks.c) answer "not pressed". A mod's own Input queries, and
-- the player's movement, are not touched (the movement is read through the pad layer, not through those actions); Mod
-- Config Menu freezes the position itself.
local controls_off = {}
function Player.get.ControlsEnabled(self) return not controls_off[self.ControllerIndex] end
function Player.set.ControlsEnabled(self, v)
    local c = self.ControllerIndex
    controls_off[c] = (not v) or nil
    api.set_controls(c, v and 1 or 0)
end
-- the 128-bit set (low half +0x1858, high half +0x1860), as PC's BitSet128
function Player.get.TearFlags(self) return BitSet128(self._tearflags_lo, self._tearflags_hi) end
function Player.set.TearFlags(self, v)
    if type(v) == "number" then self._tearflags_lo, self._tearflags_hi = v, 0
    else self._tearflags_lo, self._tearflags_hi = v.L, v.H end
end
function Player.get.FireDelay(self) return P.missing_fn("EntityPlayer.FireDelay")() end
function Player.methods.GetPlayerType(self) return self._playertype end
function Player.methods.GetName(self) return P.missing_fn("EntityPlayer:GetName")() end
function Player.methods.HasCollectible(self, id, ignore) return api.has_collectible(self, id, ignore and 1 or 0) ~= 0 end
function Player.methods.GetCollectibleNum(self, id, onlytrue) return api.collectible_num(self, id, onlytrue and 1 or 0) end
function Player.methods.AddCollectible(self, id, charge, firsttime, slot, vardata)
    api.add_collectible(self, id, charge or 0, (firsttime == nil or firsttime) and 1 or 0, slot or 0, vardata or 0)
end
function Player.methods.RemoveCollectible(self, id, ignore, slot, form)
    api.remove_collectible(self, id, ignore and 1 or 0, slot or 0, (form == nil or form) and 1 or 0)
end
function Player.methods.AddTrinket(self, id, firsttime) api.add_trinket(self, id, (firsttime == nil or firsttime) and 1 or 0) end
function Player.methods.GetTrinket(self, slot) if (slot or 0) == 0 then return self._trinket0 end; return self._trinket1 end
function Player.methods.HasTrinket(self, id) return self._trinket0 % 0x8000 == id or self._trinket1 % 0x8000 == id end
function Player.methods.GetTrinketMultiplier(self, id) return api.trinket_mult(self, id) end
function Player.methods.AddCard(self, id) api.add_card(self, id) end
function Player.methods.GetCard(self, slot) if (slot or 0) == 0 then return self._pocket0 end; return P.missing_fn("EntityPlayer:GetCard(slot>0)")() end
-- active slots (eid.c / spawner_stats.c): 4 records of 0x1c bytes from +0x1964: +0 item id, +4 charge, +8 battery charge
local function active_slot(self, slot)
    slot = slot or 0
    if slot < 0 or slot > 3 then return nil end
    return ffi.cast("int *", ffi.cast("uint8_t *", self) + 0x1964 + slot * 0x1c)
end
function Player.methods.GetActiveItem(self, slot) local a = active_slot(self, slot); return a and a[0] or 0 end
function Player.methods.GetActiveCharge(self, slot) local a = active_slot(self, slot); return a and a[1] or 0 end
function Player.methods.GetBatteryCharge(self, slot) local a = active_slot(self, slot); return a and a[2] or 0 end
function Player.methods.SetActiveCharge(self, charge, slot) local a = active_slot(self, slot); if a and a[0] > 0 then a[1] = charge end end
function Player.methods.DischargeActiveItem(self, slot) local a = active_slot(self, slot); if a then a[1] = 0; a[2] = 0 end end
-- the game's own full recharge (0x504f64: player, slot, force)
function Player.methods.FullCharge(self, slot, force)
    local a = active_slot(self, slot)
    if a == nil or a[0] <= 0 then return false end
    P.fn(0x504f64, "void (*)(void *, int, int)")(self, slot or 0, force and 1 or 0)
    return true
end
-- TemporaryEffects (EntityPlayer:GetEffects). Measured: the null items of a player are a std::map<int, int> (key,
-- count) at Player+0x2748, root at +0x10 of it, node key at +0x1c and count at +0x20 (HasCollectible 0x4eeb74 sends
-- every negative id to the lookup 0x5d169c; RemoveCollectible 0x5051e0 sends them to 0x5d1618). The key of null item
-- N is ~N: the erase walk 0x5d1740 reads the item config of index "mvn key" (config index = id, 0x9ec20 stores it).
local effects_mt = { __index = {} }
local fx = effects_mt.__index
local function null_count(player, id)
    local obj = ffi.cast("uint8_t *", player) + 0x2748
    local key = bit.bnot(id)
    local node = ffi.cast("uint8_t **", obj + 0x10)[0]
    local found = nil
    while node ~= nil do                                   -- lower bound, as 0x5d169c walks it
        if ffi.cast("int *", node + 0x1c)[0] < key then node = ffi.cast("uint8_t **", node + 8)[0]
        else found = node; node = ffi.cast("uint8_t **", node)[0] end
    end
    if found == nil or ffi.cast("int *", found + 0x1c)[0] ~= key then return 0 end
    local n = ffi.cast("int *", found + 0x20)[0]
    return n > 0 and n or 0
end
function fx.GetNullEffectNum(self, id) return null_count(self._player, id) end
function fx.HasNullEffect(self, id) return null_count(self._player, id) > 0 end
-- Collectible and trinket effects (measured 2026-12-08): the object at Player+0x2748 holds two byte vectors, begin / end at
-- +0x20 / +0x28 (one byte per collectible, sized from the collectible config vector at manager+0x55f30 by 0x5d1324) and at
-- +0x38 / +0x40 (one per trinket, 0x55f48). The recount 0x5d14d4 clears both, then walks the null-effect map: each null
-- item config (manager+0x2a58c8, entry +0x18 -> { kind, id }) of kind 2 adds the node's count to the trinket byte of its id,
-- any other kind to the collectible byte. So a byte is how many active null effects grant that item.
local function granted(player, off, id)
    local obj = ffi.cast("uint8_t *", player) + 0x2748
    local first = ffi.cast("uint8_t **", obj + off)[0]
    local last = ffi.cast("uint8_t **", obj + off + 8)[0]
    if first == nil or id < 0 or id >= last - first then return 0 end
    return first[id]
end
function fx.GetCollectibleEffectNum(self, id) return granted(self._player, 0x20, id) end
function fx.GetTrinketEffectNum(self, id) return granted(self._player, 0x38, id) end
function fx.HasCollectibleEffect(self, id) return granted(self._player, 0x20, id) > 0 end
function fx.HasTrinketEffect(self, id) return granted(self._player, 0x38, id) > 0 end
-- Null effects, written the way the game does: 0x5d143c(effects, key) inserts the node or adds 1 to its count, 0x5d1618(effects,
-- key) takes 1 off and erases the node at 0, and both end in the recount 0x5d14d4 (byte vectors and the six stat sums at
-- +0x50). The key is ~id. The costume the game adds next to it (0x5d1118) is not made, so addCostume is not honoured.
-- Collectible and trinket effects are only ever derived from null items by that recount (a null item config names the item
-- it grants), so there is nothing to add or remove for them on their own: they stay "not on the port".
local FN_ADD_NULL, FN_REMOVE_NULL = 0x5d143c, 0x5d1618
local function null_nodes(player)
    local out = {}
    local obj = ffi.cast("uint8_t *", player) + 0x2748
    local node = ffi.cast("uint8_t **", obj + 8)[0]
    local sentinel = obj + 0x10
    while node ~= nil and node ~= sentinel do
        out[#out + 1] = { id = bit.bnot(ffi.cast("int *", node + 0x1c)[0]), count = ffi.cast("int *", node + 0x20)[0] }
        local nxt = ffi.cast("uint8_t **", node + 8)[0]
        if nxt ~= nil then
            while ffi.cast("uint8_t **", nxt)[0] ~= nil do nxt = ffi.cast("uint8_t **", nxt)[0] end
        else
            local up = ffi.cast("uint8_t **", node + 0x10)[0]
            while up ~= nil and ffi.cast("uint8_t **", up + 8)[0] == node do node = up; up = ffi.cast("uint8_t **", node + 0x10)[0] end
            nxt = up
        end
        node = nxt
    end
    return out
end
local function refresh(player)
    player:AddCacheFlags(0xffffffff)
    player:EvaluateItems()
end
function fx.AddNullEffect(self, id, add_costume, count)
    local obj = ffi.cast("uint8_t *", self._player) + 0x2748
    for _ = 1, count or 1 do P.fn(FN_ADD_NULL, "void (*)(void *, int)")(obj, bit.bnot(id)) end
    refresh(self._player)
end
function fx.RemoveNullEffect(self, id, count)
    local obj = ffi.cast("uint8_t *", self._player) + 0x2748
    for _ = 1, math.min(count or 1, null_count(self._player, id)) do P.fn(FN_REMOVE_NULL, "void (*)(void *, int)")(obj, bit.bnot(id)) end
    refresh(self._player)
end
function fx.ClearEffects(self)
    local obj = ffi.cast("uint8_t *", self._player) + 0x2748
    for _, n in ipairs(null_nodes(self._player)) do
        for _ = 1, n.count do P.fn(FN_REMOVE_NULL, "void (*)(void *, int)")(obj, bit.bnot(n.id)) end
    end
    refresh(self._player)
end
-- TemporaryEffect (Item, Count) for the null effects; Cooldown is not kept by the game's null map
local function effect_of(id, count) return { Item = ItemConfig:GetNullItem(id), Count = count, Cooldown = 0 } end
function fx.GetNullEffect(self, id)
    local n = null_count(self._player, id)
    return n > 0 and effect_of(id, n) or nil
end
function fx.GetEffectsList(self)
    local list = { Size = 0 }
    for _, n in ipairs(null_nodes(self._player)) do
        if n.count > 0 then list.Size = list.Size + 1; list[list.Size] = effect_of(n.id, n.count) end
    end
    function list:Get(i) return self[i + 1] end
    return setmetatable(list, { __len = function() return list.Size end })
end
for _, n in ipairs({ "AddCollectibleEffect", "AddTrinketEffect", "RemoveCollectibleEffect", "RemoveTrinketEffect",
                     "GetCollectibleEffect", "GetTrinketEffect" }) do
    fx[n] = P.missing_fn("TemporaryEffects:" .. n)
end
P.pc_class("TemporaryEffects", effects_mt)
function Player.methods.GetEffects(self) return setmetatable({ _player = self }, effects_mt) end

-- using things: the game's own functions (measured, lua_hooks.c), so MC_PRE_USE / MC_USE callbacks run as on PC
function Player.methods.UseActiveItem(self, id, flags, slot, var)
    if type(flags) == "boolean" then flags = flags and 0 or 1 end   -- the old (item, showAnim, ...) form: USE_NOANIM = 1
    P.fn(0x580a28, "void (*)(void *, int, int, int, int)")(self, id, flags or 0, slot or -1, var or 0)
end
function Player.methods.UseCard(self, id, flags) P.fn(0x54338c, "void (*)(void *, int, int)")(self, id, flags or 0) end
function Player.methods.UsePill(self, effect, color, flags) P.fn(0x53c15c, "void (*)(void *, int, int, int)")(self, effect, color or 0, flags or 0) end
function Player.methods.AddCacheFlags(self, f) self._cacheflags = bor(self._cacheflags, f) end
function Player.methods.EvaluateItems(self) api.evaluate_items(self) end
function Player.methods.GetMaxHearts(self) return self._maxhearts end
function Player.methods.GetHearts(self) return self._redhearts end
function Player.methods.GetSoulHearts(self) return self._soulhearts end
function Player.methods.GetBlackHearts(self) return self._blackmask end
function Player.methods.AddMaxHearts(self, n) api.add_hearts(self, 0, n) end
function Player.methods.AddHearts(self, n) api.add_hearts(self, 1, n) end
function Player.methods.AddSoulHearts(self, n) api.add_hearts(self, 2, n) end
function Player.methods.AddBlackHearts(self, n) api.add_hearts(self, 3, n) end
function Player.methods.AddBoneHearts(self, n) api.add_hearts(self, 4, n) end
-- eternal (+0x16c0, two make a max heart: 0x4f0590) and broken hearts (+0x16cc, capped at 8: 0x4f09c8), measured
function Player.methods.AddEternalHearts(self, n) P.fn(0x4f0590, "void (*)(void *, int)")(self, n) end
function Player.methods.AddBrokenHearts(self, n) P.fn(0x4f09c8, "void (*)(void *, int)")(self, n) end
-- a Minisaac (0x5111ac: player, position*, with-effects; spawns 3.228 for the player and returns it; the second
-- flag picks a random launch direction, the "Appear" animation and the poof; read in the image)
function Player.methods.AddMinisaac(self, pos, play_sound)
    local r = P.fn(0x5111ac, "void *(*)(void *, float *, int)")(self, (function(v) local f = ffi.new("float[2]"); f[0], f[1] = v.X, v.Y; return f end)(pos or self.Position), (play_sound == nil or play_sound) and 1 or 0)
    return P.entity(r)
end
-- The per-item RNG of a player (GetCollectibleRNG / GetTrinketRNG / GetCardRNG): the image keeps no RNG object a mod can
-- hold, so each (player, kind, id) gets one RNG object of this layer, seeded from the run's start seed and kept for the
-- run (cleared with the run's state, 40_mods.lua new_run), as PC keeps one per item.
P.item_rngs = {}
local function item_rng(self, kind, id)
    local key = P.addr(self) .. ":" .. kind .. ":" .. tostring(id)
    local r = P.item_rngs[key]
    if r == nil then
        r = RNG()
        local seed = Game():GetSeeds():GetStartSeed() + (id or 0) * 0x9E3779B1 + self.Index * 0x85EBCA6B + #kind
        r:SetSeed(seed % 0xffffffff + 1, 35)
        P.item_rngs[key] = r
    end
    return r
end
function Player.methods.GetCollectibleRNG(self, id) return item_rng(self, "c", id) end
function Player.methods.GetTrinketRNG(self, id) return item_rng(self, "t", id) end
function Player.methods.GetCardRNG(self, id) return item_rng(self, "k", id) end
-- The other twin of the Forgotten/Soul pair: the game's heart adders hand the Soul's hearts to the pointer at +0x2460
-- (0x4ef0c4, 0x4f03a0 when the player type is 17) and the Tainted Soul's to +0x2580 (0x4ee8c8, 0x4ef0a0 for type 40), and
-- the destructor 0x4eaeac frees +0x2460. The Jacob/Esau link is not located: those return nothing and are logged.
local TWIN_PTR = { [16] = 0x2460, [17] = 0x2460, [35] = 0x2580, [40] = 0x2580 }
local twin_missing = P.missing_fn("EntityPlayer:GetOtherTwin for Jacob/Esau (returns nil)")
function Player.methods.GetOtherTwin(self)
    local t = self:GetPlayerType()
    local off = TWIN_PTR[t]
    if off == nil then
        if t == 19 or t == 20 or t == 37 or t == 39 then twin_missing() end
        return nil
    end
    local p = ffi.cast("void **", ffi.cast("uint8_t *", self) + off)[0]
    if p == nil then return nil end
    return P.entity(p)
end
-- golden (+0x1dc4, 0x552ab8(p, n)) and rotten hearts (+0x2474 in wholes, 0x554794(p, halves, flag)): spawner_stats.c; the
-- pickups call the rotten adder with 2 for a heart and 1 for a half (0x584860, 0x81c96c) and flag 0
function Player.methods.AddGoldenHearts(self, n) P.fn(0x552ab8, "void (*)(void *, int)")(self, n) end
function Player.methods.AddRottenHearts(self, n) P.fn(0x554794, "void (*)(void *, int, int)")(self, n, 0) end
function Player.methods.GetGoldenHearts(self) return ffi.cast("int *", ffi.cast("uint8_t *", self) + 0x1dc4)[0] end
function Player.methods.GetRottenHearts(self) return ffi.cast("int *", ffi.cast("uint8_t *", self) + 0x2474)[0] end
function Player.methods.GetEternalHearts(self) return ffi.cast("int *", ffi.cast("uint8_t *", self) + 0x16c0)[0] end
-- blue flies (0x4f07bc: player, count, pos*, target; spawns 3.43, counter +0x16e4, doubled by item 0x5e) and
-- the blue spider (0x551880: player, pos*; spawns 3.73, counter +0x16e8); both return the new familiar
local function vec2(v) local f = ffi.new("float[2]"); f[0], f[1] = v.X, v.Y; return f end
function Player.methods.AddBlueFlies(self, count, pos, target)
    local r = P.fn(0x4f07bc, "void *(*)(void *, int, float *, void *)")(self, count or 1, vec2(pos or self.Position), target)
    return r ~= nil and cast("EntityFamiliar", r) or nil
end
function Player.methods.AddBlueSpider(self, pos)
    local r = P.fn(0x551880, "void *(*)(void *, float *)")(self, vec2(pos or self.Position))
    return r ~= nil and cast("EntityFamiliar", r) or nil
end
-- item wisp (0x5943cc: player, item id, pos*, add to orbit); the game's callers pass the player's own position
function Player.methods.AddItemWisp(self, id, pos, orbit)
    local r = P.fn(0x5943cc, "void *(*)(void *, int, float *, int)")(self, id, vec2(pos or self.Position), (orbit == nil or orbit) and 1 or 0)
    return r ~= nil and cast("EntityFamiliar", r) or nil
end
function Player.methods.GetBrokenHearts(self) return ffi.cast("int *", ffi.cast("uint8_t *", self) + 0x16cc)[0] end
function Player.methods.GetNumCoins(self) return self._coins end
function Player.methods.GetNumBombs(self) return self._bombs end
function Player.methods.GetNumKeys(self) return self._keys end
function Player.methods.AddCoins(self, n) api.add_counter(self, 0, n) end
function Player.methods.AddBombs(self, n) api.add_counter(self, 1, n) end
function Player.methods.AddKeys(self, n) api.add_counter(self, 2, n) end
-- the movement actions (left 0, right 1, up 2, down 3) read analog (the touch stick's deflection)
function Player.methods.GetMovementInput(self)
    local c = self.ControllerIndex
    local function v(a) return Input.GetActionValue(a, c) end
    return Vector(v(1) - v(0), v(3) - v(2))
end
function Player.methods.GetSoulCharge(self) return self._soulcharge end
function Player.methods.GetBloodCharge(self) return self._bloodcharge end
function Player.methods.Teleport(self, pos) api.teleport(self, pos.X, pos.Y) end

-- ---------- the other classes ----------

local NPC = class("EntityNPC", Entity)
plain(NPC, NPC_FIELDS)
vec_field(NPC, "V1", "_v1")
vec_field(NPC, "V2", "_v2")
function NPC.get.CanShutDoors(self) return self._nodoors == 0 end
function NPC.set.CanShutDoors(self, v) self._nodoors = v and 0 or 1 end

local Pickup = class("EntityPickup", Entity)
plain(Pickup, PICKUP_FIELDS)
bool_field(Pickup, "Touched", "_touched")
-- IsShopItem: the field PC calls ShopItemId was not located in the pickup (0x55c..0x5e0 is what the pickup save copies).
-- The test used is the one EID's price tag already relies on (eid.c): a pickup with a price is on sale.
function Pickup.methods.IsShopItem(self) return self.Price ~= 0 end

local Projectile = class("EntityProjectile", Entity)
plain(Projectile, PROJ_FIELDS)

local Effect = class("EntityEffect", Entity)
plain(Effect, EFFECT_FIELDS)

local Familiar = class("EntityFamiliar", Entity)
function Familiar.get.Player(self) return P.entity(self._spawner) end

plain(class("EntityTear", Entity), TEAR_FIELDS)
plain(class("EntityBomb", Entity), BOMB_FIELDS)
plain(class("EntityLaser", Entity), LASER_FIELDS)
plain(class("EntityKnife", Entity), KNIFE_FIELDS)
