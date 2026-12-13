-- ipport lua layer: Vector, Color, KColor, RNG - the PC API's value types.

local ffi = require("ffi")
local P = __PORT
local sqrt, atan2, cos, sin, rad, deg = math.sqrt, math.atan2 or math.atan, math.cos, math.sin, math.rad, math.deg

ffi.cdef[[ struct Vector { float X, Y; }; ]]

-- ---------- the PC binding's view of classes ----------
-- On PC every API object is a userdata: type() says "userdata", getmetatable(obj) is its class's
-- metatable, whose __type is the class name, and getmetatable(<class global>).__class is that same
-- metatable (mods test types with it: MinimapAPI's InstanceOf, the save manager's __type:find("Entity")).
-- Here the objects are FFI cdata, which LuaJIT reports as "cdata" with the metatable "ffi"; these two
-- wrappers answer the PC way for the types registered below. Plain tables are untouched.
-- Some objects are Lua tables (a RoomDescriptor, Game(), the stand-in of a removed entity); their
-- class metatables are marked here and they answer "userdata" as well. The port's own code asks
-- P.raw_type when it needs to know what an object really is.
local raw_type, raw_getmetatable = type, getmetatable
local mt_of_ctype = {}                         -- [ctype id] = the class metatable
local object_mt = setmetatable({}, { __mode = "k" })
P.raw_type = raw_type
function type(o)
    local t = raw_type(o)
    if t == "cdata" then return "userdata" end
    if t == "table" then
        local m = raw_getmetatable(o)
        if m ~= nil and object_mt[m] then return "userdata" end
    end
    return t
end
function getmetatable(o)
    if raw_type(o) == "cdata" then
        local m = mt_of_ctype[tonumber(ffi.typeof(o))]
        if m then return m end
    end
    return raw_getmetatable(o)
end
-- name the class metatable mt (call before ffi.metatype: an FFI metatable is not changed afterwards),
-- let its methods be read off it as on PC, and tie the cdata types to it
function P.pc_class(name, mt, methods, ...)
    mt.__type = name
    object_mt[mt] = true
    if methods and raw_getmetatable(mt) == nil then setmetatable(mt, { __index = methods }) end
    for i = 1, select("#", ...) do mt_of_ctype[tonumber(ffi.typeof((select(i, ...))))] = mt end
end
-- the class global's side: getmetatable(Class).__class is the instances' metatable
function P.pc_class_global(gname, mt)
    local g = rawget(_G, gname)
    if g == nil then g = setmetatable({}, {}); rawset(_G, gname, g) end
    local gm = raw_getmetatable(g)
    if raw_type(gm) ~= "table" then return end
    gm.__class = mt
    gm.__type = gm.__type or mt.__type
end

local Vector_t
local VectorMethods = {}

local function isvec(v) return ffi.istype(Vector_t, v) end

local vector_mt = {
    __index = VectorMethods,
    __add = function(a, b) return Vector_t(a.X + b.X, a.Y + b.Y) end,
    __sub = function(a, b) return Vector_t(a.X - b.X, a.Y - b.Y) end,
    __mul = function(a, b)
        if type(a) == "number" then return Vector_t(b.X * a, b.Y * a) end
        if type(b) == "number" then return Vector_t(a.X * b, a.Y * b) end
        return Vector_t(a.X * b.X, a.Y * b.Y)
    end,
    __div = function(a, b)
        if type(b) == "number" then return Vector_t(a.X / b, a.Y / b) end
        return Vector_t(a.X / b.X, a.Y / b.Y)
    end,
    __unm = function(a) return Vector_t(-a.X, -a.Y) end,
    __eq = function(a, b) return isvec(a) and isvec(b) and a.X == b.X and a.Y == b.Y end,
    __tostring = function(a) return string.format("Vector(%g, %g)", a.X, a.Y) end,
    __len = function(a) return sqrt(a.X * a.X + a.Y * a.Y) end,
}
P.pc_class("Vector", vector_mt, nil, "struct Vector", "struct Vector *")
Vector_t = ffi.metatype("struct Vector", vector_mt)

function VectorMethods.Length(v) return sqrt(v.X * v.X + v.Y * v.Y) end
function VectorMethods.LengthSquared(v) return v.X * v.X + v.Y * v.Y end
function VectorMethods.Normalized(v)
    local l = sqrt(v.X * v.X + v.Y * v.Y)
    if l == 0 then return Vector_t(0, 0) end
    return Vector_t(v.X / l, v.Y / l)
end
function VectorMethods.Normalize(v)
    local l = sqrt(v.X * v.X + v.Y * v.Y)
    if l ~= 0 then v.X = v.X / l; v.Y = v.Y / l end
end
function VectorMethods.Resized(v, len) local n = v:Normalized(); return Vector_t(n.X * len, n.Y * len) end
function VectorMethods.Resize(v, len) v:Normalize(); v.X = v.X * len; v.Y = v.Y * len end
function VectorMethods.Distance(a, b) local x, y = a.X - b.X, a.Y - b.Y; return sqrt(x * x + y * y) end
function VectorMethods.DistanceSquared(a, b) local x, y = a.X - b.X, a.Y - b.Y; return x * x + y * y end
function VectorMethods.Dot(a, b) return a.X * b.X + a.Y * b.Y end
function VectorMethods.Cross(a, b) return a.X * b.Y - a.Y * b.X end
function VectorMethods.Rotated(v, degrees)
    local r = rad(degrees); local c, s = cos(r), sin(r)
    return Vector_t(v.X * c - v.Y * s, v.X * s + v.Y * c)
end
function VectorMethods.GetAngleDegrees(v) return deg(atan2(v.Y, v.X)) end
function VectorMethods.Lerp(a, b, t) return Vector_t(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t) end
function VectorMethods.Clamped(v, minx, miny, maxx, maxy)
    return Vector_t(math.min(math.max(v.X, minx), maxx), math.min(math.max(v.Y, miny), maxy))
end
function VectorMethods.Clamp(v, minx, miny, maxx, maxy)
    v.X = math.min(math.max(v.X, minx), maxx); v.Y = math.min(math.max(v.Y, miny), maxy)
end
function VectorMethods.Copy(v) return Vector_t(v.X, v.Y) end

Vector = setmetatable({
    FromAngle = function(degrees) local r = rad(degrees); return Vector_t(cos(r), sin(r)) end,
}, {
    __call = function(_, x, y) return Vector_t(x or 0, y or 0) end,
})
P.pc_class_global("Vector", vector_mt)
Vector.Zero = Vector_t(0, 0)
Vector.One = Vector_t(1, 1)
P.Vector_t = Vector_t
P.isvec = isvec

-- Color: R, G, B, A tint and RO, GO, BO offset, like the PC constructor.
local ColorMethods = {}
local color_mt = {
    __index = ColorMethods,
    __tostring = function(c) return string.format("Color(%g, %g, %g, %g, %g, %g, %g)", c.R, c.G, c.B, c.A, c.RO, c.GO, c.BO) end,
    __eq = function(a, b) return a.R == b.R and a.G == b.G and a.B == b.B and a.A == b.A and a.RO == b.RO and a.GO == b.GO and a.BO == b.BO end,
}
function ColorMethods.SetTint(c, r, g, b, a) c.R, c.G, c.B, c.A = r, g, b, a end
function ColorMethods.SetOffset(c, r, g, b) c.RO, c.GO, c.BO = r, g, b end
function ColorMethods.Reset(c) c.R, c.G, c.B, c.A, c.RO, c.GO, c.BO = 1, 1, 1, 1, 0, 0, 0; c._cz = nil end
-- colorize (red, green, blue, amount): the middle four floats of the game's Color, zero by default
function ColorMethods.SetColorize(c, r, g, b, amount) c._cz = { r or 0, g or 0, b or 0, amount or 0 } end
function ColorMethods.GetColorize(c)
    local z = c._cz or { 0, 0, 0, 0 }
    return setmetatable({ R = z[1], G = z[2], B = z[3], A = z[4], RO = 0, GO = 0, BO = 0 }, getmetatable(c))
end
-- the game's Color in memory, 0x2c bytes: tint rgba, colorize rgba, offset rgb (bossbars.c, spawner.c)
function P.color_from_mem(f)
    local c = Color(f[0], f[1], f[2], f[3], f[8], f[9], f[10])
    if f[4] ~= 0 or f[5] ~= 0 or f[6] ~= 0 or f[7] ~= 0 then c._cz = { f[4], f[5], f[6], f[7] } end
    return c
end
function P.color_to_mem(f, c)
    f[0], f[1], f[2], f[3] = c.R, c.G, c.B, c.A
    local z = c._cz or { 0, 0, 0, 0 }
    f[4], f[5], f[6], f[7] = z[1], z[2], z[3], z[4]
    f[8], f[9], f[10] = c.RO, c.GO, c.BO
end
Color = setmetatable({
    Lerp = function(a, b, t)
        local function l(x, y) return x + (y - x) * t end
        return Color(l(a.R, b.R), l(a.G, b.G), l(a.B, b.B), l(a.A, b.A), l(a.RO, b.RO), l(a.GO, b.GO), l(a.BO, b.BO))
    end,
}, {
    __call = function(_, r, g, b, a, ro, go, bo)
        return setmetatable({ R = r or 1, G = g or 1, B = b or 1, A = a or 1, RO = ro or 0, GO = go or 0, BO = bo or 0 }, color_mt)
    end,
})
P.pc_class("Color", color_mt, ColorMethods)
P.api_objs = P.api_objs or {}
P.api_objs.Color = ColorMethods
P.api_objs.Vector = VectorMethods
P.pc_class_global("Color", color_mt)
Color.Default = Color(1, 1, 1, 1, 0, 0, 0)

local kcolor_mt = { __tostring = function(c) return string.format("KColor(%g, %g, %g, %g)", c.Red, c.Green, c.Blue, c.Alpha) end }
KColor = setmetatable({}, {
    __call = function(_, r, g, b, a) return setmetatable({ Red = r or 1, Green = g or 1, Blue = b or 1, Alpha = a or 1 }, kcolor_mt) end,
})
P.pc_class("KColor", kcolor_mt)
P.pc_class_global("KColor", kcolor_mt)
KColor.White = KColor(1, 1, 1, 1)
KColor.Black = KColor(0, 0, 0, 1)
KColor.Red = KColor(1, 0, 0, 1)
KColor.Green = KColor(0, 1, 0, 1)
KColor.Blue = KColor(0, 0, 1, 1)
KColor.Yellow = KColor(1, 1, 0, 1)
KColor.Transparent = KColor(0, 0, 0, 0)

-- RNG: the game's own generator, bit for bit (measured in the image):
--   0x76f8a8 SetSeed(rng, seed, shiftIdx): seed at +0, the three shifts copied from the 81-entry table at 0x9587d4 (12 bytes each)
--   0x76f970 Next: x = seed; x ^= x >> s1; x ^= x << s2; x ^= x >> s3; seed = x   (a zero seed is logged by the game and stays zero)
--   0x76f934 RandomInt(max): Next, then seed mod max (0 when max is 0)     0x76f9cc RandomFloat: Next * 2.3283062e-10 (2^-32)
-- The native object is 16 bytes: seed, s1, s2, s3 (P.rng_native / P.rng_sync pass one to the game's own functions).
local bit = require("bit")
local band, bxor, lshift, rshift = bit.band, bit.bxor, bit.lshift, bit.rshift
local RNGMethods = {}
local rng_mt = { __index = RNGMethods }
local function u32(x) return x % 4294967296 end
local SHIFTS = {
    {1,3,10}, {1,5,16}, {1,5,19}, {1,9,29}, {1,11,6}, {1,11,16},
    {1,19,3}, {1,21,20}, {1,27,27}, {2,5,15}, {2,5,21}, {2,7,7},
    {2,7,9}, {2,7,25}, {2,9,15}, {2,15,17}, {2,15,25}, {2,21,9},
    {3,1,14}, {3,3,26}, {3,3,28}, {3,3,29}, {3,5,20}, {3,5,22},
    {3,5,25}, {3,7,29}, {3,13,7}, {3,23,25}, {3,25,24}, {3,27,11},
    {4,3,17}, {4,3,27}, {4,5,15}, {5,3,21}, {5,7,22}, {5,9,7},
    {5,9,28}, {5,9,31}, {5,13,6}, {5,15,17}, {5,17,13}, {5,21,12},
    {5,27,8}, {5,27,21}, {5,27,25}, {5,27,28}, {6,1,11}, {6,3,17},
    {6,17,9}, {6,21,7}, {6,21,13}, {7,1,9}, {7,1,18}, {7,1,25},
    {7,13,25}, {7,17,21}, {7,25,12}, {7,25,20}, {8,7,23}, {8,9,23},
    {9,5,14}, {9,5,25}, {9,11,19}, {9,21,16}, {10,9,21}, {10,9,25},
    {11,7,12}, {11,7,16}, {11,17,13}, {11,21,13}, {12,9,23}, {13,3,17},
    {13,3,27}, {13,5,19}, {13,17,15}, {14,1,15}, {14,13,15}, {15,1,29},
    {17,15,20}, {17,15,23}, {17,15,26}
}
local function step(r)
    local s = r.seed
    local sh = r.sh
    s = bxor(s, rshift(s, sh[1])); s = bxor(s, lshift(s, sh[2])); s = bxor(s, rshift(s, sh[3]))
    s = u32(s)
    r.seed = s
    return s
end
function RNGMethods.SetSeed(r, seed, shift)
    r.seed = u32(math.floor(seed or 0))
    local t = SHIFTS[(shift or 35) + 1] or SHIFTS[36]
    r.sh = { t[1], t[2], t[3] }
end
function RNGMethods.GetSeed(r) return r.seed end
function RNGMethods.Next(r) return step(r) end
function RNGMethods.RandomInt(r, a, b)
    local v = step(r)
    if b == nil then
        if not a or a <= 0 then return 0 end
        return v % a
    end
    return a + v % (b - a + 1)
end
function RNGMethods.RandomFloat(r) return step(r) * 2.3283061589829401e-10 end
function RNGMethods.PhantomInt(r, a) local s = r.seed; local v = r:RandomInt(a); r.seed = s; return v end
function RNGMethods.PhantomFloat(r) local s = r.seed; local v = r:RandomFloat(); r.seed = s; return v end
local ffi = require("ffi")
ffi.cdef("typedef struct { uint32_t seed, s1, s2, s3; } NativeRNG;")
-- a native copy of a Lua RNG for a call into the game, and the state copied back afterwards
function P.rng_native(r)
    local c = ffi.new("NativeRNG[1]")
    c[0].seed = r.seed; c[0].s1 = r.sh[1]; c[0].s2 = r.sh[2]; c[0].s3 = r.sh[3]
    return c
end
function P.rng_sync(r, c) r.seed = c[0].seed end
-- an RNG that lives in the game's memory (Entity:GetDropRNG): the same methods, reading and writing the native object
function P.rng_live(ptr)
    local c = ffi.cast("NativeRNG *", ptr)
    return setmetatable({}, {
        __index = function(_, k)
            if k == "seed" then return c[0].seed
            elseif k == "sh" then return { c[0].s1, c[0].s2, c[0].s3 } end
            return RNGMethods[k]
        end,
        __newindex = function(_, k, v)
            if k == "seed" then c[0].seed = v
            elseif k == "sh" then c[0].s1 = v[1]; c[0].s2 = v[2]; c[0].s3 = v[3] end
        end,
    })
end
RNG = setmetatable({}, {
    __call = function(_, seed, shift)
        local r = setmetatable({ seed = 1, sh = { 5, 9, 7 } }, rng_mt)
        r:SetSeed(seed or (P.api.random() % 4294967296), shift)
        return r
    end,
})
P.pc_class("RNG", rng_mt, RNGMethods)
P.api_objs.RNG = RNGMethods
P.pc_class_global("RNG", rng_mt)

-- PC's Random(): a random unsigned int from the game's own generator.
function Random() return P.api.random() % 4294967296 end

-- ---------- BitSet128 (PC: TearFlags and the player's TearFlags field) ----------
-- The REPENTOGON LuaJIT fork computes | & ~ ^ natively on any 16-byte struct of two 64-bit
-- fields named L and H (lj_cdata_bs_match, lj_meta_bitop); table metamethods for those operators
-- are only reached on x86 there, so the set is that struct. == and the l / h names come from
-- the metatype.
ffi.cdef("typedef struct { uint64_t L; uint64_t H; } BitSet128_t;")
local BitSet128_t
local bitset_mt = {
    __eq = function(a, b)
        if not (ffi.istype(BitSet128_t, a) and ffi.istype(BitSet128_t, b)) then return false end
        return a.L == b.L and a.H == b.H
    end,
    __index = function(a, k)
        if k == "l" then return a.L elseif k == "h" then return a.H end
    end,
    __tostring = function(a)
        return ("BitSet128(%s, %s)"):format((tostring(a.L):gsub("ULL", "")), (tostring(a.H):gsub("ULL", "")))
    end,
}
P.pc_class("BitSet128", bitset_mt, nil, "BitSet128_t", "BitSet128_t *")
BitSet128_t = ffi.metatype("BitSet128_t", bitset_mt)
function BitSet128(l, h) return BitSet128_t(l or 0, h or 0) end
function TEARFLAG(n)
    if n >= 64 then return BitSet128_t(0, bit.lshift(1ULL, n - 64)) end
    return BitSet128_t(bit.lshift(1ULL, n), 0)
end
