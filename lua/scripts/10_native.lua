-- ipport lua layer: the native API (lua_api.c) and the shared state.
-- PROJECT BABYLON reaches REPENTOGON's C exports through the FFI; here the same
-- calls go through one struct of function pointers (__PORT_API), because the
-- port's library is loaded RTLD_LOCAL and ffi.C cannot see its symbols.

local ffi = require("ffi")

ffi.cdef[[
struct PortApi {
    void *(*game)(void);
    void *(*manager)(void);
    void *(*room)(void);
    int (*player_count)(void);
    void *(*player_at)(int);
    int (*entity_count)(void);
    void *(*entity_at)(int);
    int (*readable)(const void *, unsigned long);
    void *(*spawn)(int, int, int, float, float, float, float, void *, int);
    int (*random)(void);
    int (*has_collectible)(void *, int, int);
    int (*collectible_num)(void *, int, int);
    void (*evaluate_items)(void *);
    void (*add_collectible)(void *, int, int, int, int, int);
    void (*remove_collectible)(void *, int, int, int, int);
    void (*add_trinket)(void *, int, int);
    void (*add_card)(void *, int);
    int (*trinket_mult)(void *, int);
    void (*add_hearts)(void *, int, int);
    void (*add_counter)(void *, int, int);
    void (*teleport)(void *, float, float);
    int (*action)(int, int, int);
    void (*render_text)(const char *, float, float, float, float, float, float, float, float);
    int (*text_width)(const char *);
    void *(*font_new)(void);
    int (*font_load)(void *, const char *);
    void (*font_draw)(void *, const char *, float, float, float, float, float, float, float, float, int, int);
    int (*font_width)(void *, const char *);
    void *(*sprite_new)(void);
    void (*sprite_load)(void *, const char *, int);
    void (*sprite_play)(void *, const char *, int);
    void (*sprite_set_frame)(void *, const char *, int);
    void (*sprite_update)(void *);
    void (*sprite_render)(void *, float, float);
    void (*sprite_replace)(void *, int, const char *);
    void (*sprite_graphics)(void *);
    void (*world_to_screen)(float, float, float *);
    int (*grid_index)(float, float);
    int (*grid_collision)(int);
    int (*grid_spawn)(int, int, int, unsigned, int);
    void (*set_wants)(int, int);
    int (*key_state)(int, int);
    void *(*base)(void);
    int (*continued)(void);
    int (*pointer)(float *);
    void (*screen_size)(float *);
    int (*challenge_total)(void);
    void (*set_controls)(int, int);
    int (*patch_word)(unsigned long, unsigned, unsigned, unsigned);
};
]]

__PORT = {
    api = ffi.cast("struct PortApi *", __PORT_API),
    dir = __PORT_DIR,
    errors = {},        -- the last errors, drawn on screen for a while (50_mods.lua)
    missing = {},       -- API names a mod asked for that the port does not have yet (logged once each)
}

local P = __PORT

function P.log(msg) __port_log(tostring(msg)) end
local logged_once = {}
function P.log_once(key, msg)
    if logged_once[key] then return end
    logged_once[key] = true
    P.log(msg)
end

-- A name the port does not implement yet: logged once, then it answers nil.
-- Many mods keep working when an optional call (a sound, a HUD tweak) is a no-op;
-- the log tells the modder exactly what is missing.
function P.missing_fn(name)
    return function()
        if not P.missing[name] then
            P.missing[name] = true
            P.log("not on the Android port yet: " .. name)
        end
        return nil
    end
end

-- An object whose every method is missing (SFXManager(), MusicManager()...).
function P.stub_object(name)
    return setmetatable({}, {
        __index = function(_, k) return P.missing_fn(name .. ":" .. tostring(k)) end,
        __tostring = function() return name .. " (not on the Android port yet)" end,
    })
end

-- A game function by its image offset, typed for an FFI call (only offsets the port measured).
local fn_cache = {}
function P.fn(off, ctype)
    local k = off .. ctype
    local f = fn_cache[k]
    if f == nil then
        f = ffi.cast(ctype, ffi.cast("uint8_t *", P.api.base()) + off)
        fn_cache[k] = f
    end
    return f
end

-- A virtual of an object: slot n of the vtable at its first word.
function P.virtual(obj, slot, ctype)
    local vt = ffi.cast("void ***", obj)[0]
    return ffi.cast(ctype, vt[slot])
end

-- Pointer -> plain number key (arm64 user addresses fit a double's 53 bits).
-- A pointer as a plain Lua number: for table keys, hashes and comparisons ONLY.
-- Android tags heap pointers in the top byte (0xb4...): such a value does not fit a
-- double, so the tag is dropped here (user addresses are below 2^48 and stay exact).
-- Never turn this number back into a pointer: read pointers as pointers
-- (ffi.cast("uint8_t **", p)[0]) so the tag, which the memory may require, survives.
local ADDR_MASK = 0x00ffffffffffffffULL
function P.addr(p)
    return tonumber(bit.band(ffi.cast("uint64_t", ffi.cast("uintptr_t", p)), ADDR_MASK))
end

function P.isnull(p)
    return p == nil or ffi.cast("void *", p) == nil
end
