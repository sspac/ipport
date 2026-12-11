-- ipport lua layer: shot entities (EntityTear, EntityProjectile, EntityBomb, EntityLaser, EntityKnife, EntityEffect).
-- The field offsets are declared (with the measurements) in 20_entity.lua; this file holds what is built on them.
-- Anything not measured in the image stays unset and is reported once as "not on the Android port yet".

local ffi = require("ffi")
local P = __PORT

local Tear = P.classes["EntityTear"]
local Bomb = P.classes["EntityBomb"]
local Laser = P.classes["EntityLaser"]
local Knife = P.classes["EntityKnife"]
local Proj = P.classes["EntityProjectile"]
local Effect = P.classes["EntityEffect"]

-- ---------- TearFlags (a BitSet128 pair on Tear, Bomb, Laser and Knife) ----------
local function parts(v)                               -- a number or a BitSet128
    if type(v) == "number" then return ffi.cast("uint64_t", v), 0ULL end
    return v.L, v.H
end

local function flag_api(cls, getname)
    cls.get[getname] = function(self) return BitSet128(self._flags_lo, self._flags_hi) end
    cls.set[getname] = function(self, v) self._flags_lo, self._flags_hi = parts(v) end
    local m = cls.methods
    function m.HasTearFlags(self, f)
        local l, h = parts(f)
        return bit.band(self._flags_lo, l) == l and bit.band(self._flags_hi, h) == h
    end
    function m.AddTearFlags(self, f)
        local l, h = parts(f)
        self._flags_lo, self._flags_hi = bit.bor(self._flags_lo, l), bit.bor(self._flags_hi, h)
    end
    function m.ClearTearFlags(self, f)
        local l, h = parts(f)
        self._flags_lo, self._flags_hi = bit.band(self._flags_lo, bit.bnot(l)), bit.band(self._flags_hi, bit.bnot(h))
    end
end
flag_api(Tear, "TearFlags")
flag_api(Bomb, "Flags")
Bomb.get.TearFlags = Bomb.get.Flags; Bomb.set.TearFlags = Bomb.set.Flags
flag_api(Laser, "TearFlags")
flag_api(Knife, "TearFlags")

-- ---------- Tear ----------
Tear.get.FallingAccel = Tear.get.FallingAcceleration; Tear.set.FallingAccel = Tear.set.FallingAcceleration
Tear.get.TearFlag = nil
function Tear.methods.SetWaitFrames(self, n) self.WaitFrames = n end
-- the scale setters of the game write Scale and BaseScale together (20_entity.lua); resetting is the reverse copy
function Tear.methods.ResetSpriteScale(self) self.Scale = self.BaseScale end

-- ---------- Bomb ----------
function Bomb.methods.SetExplosionCountdown(self, n) self._countdown = n end
function Bomb.methods.GetExplosionCountdown(self) return self._countdown end

-- ---------- Laser ----------
function Laser.methods.SetTimeout(self, n) self.Timeout = n end
-- PC's Angle is the same direction in radians? Not measured: only the degree fields exist.

-- ---------- Projectile ----------
-- ProjectileFlags is a u64 at 0x428 (ffoffsets.h); read it as one so bit 63 survives (a Lua number cannot hold it)
local function pflags(self) return ffi.cast("uint64_t *", ffi.cast("uint8_t *", self) + 0x428) end
local function as64(v) return ffi.cast("uint64_t", v) end
function Proj.methods.HasProjectileFlags(self, f) local m = as64(f); return bit.band(pflags(self)[0], m) == m end
function Proj.methods.AddProjectileFlags(self, f) local p = pflags(self); p[0] = bit.bor(p[0], as64(f)) end
function Proj.methods.ClearProjectileFlags(self, f) local p = pflags(self); p[0] = bit.band(p[0], bit.bnot(as64(f))) end
function Proj.methods.AddHeight(self, v) self.Height = self.Height + v end
function Proj.methods.AddFallingSpeed(self, v) self.FallingSpeed = self.FallingSpeed + v end
function Proj.methods.AddFallingAccel(self, v) self.FallingAccel = self.FallingAccel + v end
function Proj.methods.AddScale(self, v) self.Scale = self.Scale + v end
Proj.get.ProjectileFlags = function(self) return tonumber(pflags(self)[0]) end

-- ---------- Effect ----------
-- (State, LifeSpan and Timeout are plain fields; see EFFECT_FIELDS)
function Effect.methods.SetTimeout(self, n) self.Timeout = n end

-- Laser booleans and MaxDistance (offsets in 20_entity.lua)
Laser.get.DisableFollowParent = function(self) return self._disable_follow ~= 0 end
Laser.set.DisableFollowParent = function(self, v) self._disable_follow = v and 1 or 0 end
Laser.get.FirstUpdate = function(self) return self._first_update ~= 0 end
Laser.set.FirstUpdate = function(self, v) self._first_update = v and 1 or 0 end
Laser.get.MaxDistance = function(self) local d = self._max_distance; if d == math.huge then return 0 end return d end
Laser.set.MaxDistance = function(self, v) self._max_distance = (v == 0) and math.huge or v end
function Laser.methods.SetMaxDistance(self, d) self.MaxDistance = d end
Laser.get.RotationDegrees = nil
local function vec_setter(cls, name, off)
    cls.set[name] = function(self, v)
        local f = ffi.cast("float *", ffi.cast("uint8_t *", self) + off)
        f[0], f[1] = v.X, v.Y
    end
end
vec_setter(Laser, "ParentOffset", 0x400)
vec_setter(Tear, "ContinueVelocity", 0x42c)
