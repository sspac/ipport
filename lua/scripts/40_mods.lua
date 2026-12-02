-- ipport lua layer: callbacks, RegisterMod, the mod loader, save data and the error overlay.
--
-- Mods live in <port folder>/luamods/<mod>/main.lua (the folder of a PC mod,
-- copied as it is). A folder holding a file named disable.it is skipped, as on PC.
-- If luamods/enums.lua exists (copy it from the PC game: resources/scripts/enums.lua)
-- it is loaded first, so every PC enum is there; otherwise the subset below is.

local ffi = require("ffi")
local P = __PORT
local api = P.api

-- ---------- enums: the PC game's own file if the player copied it, else a subset ----------

local enums_path = P.dir .. "/enums.lua"
if __port_exists(enums_path) then
    local ok, err = pcall(dofile, enums_path)
    P.log(ok and "enums.lua from the PC game loaded" or ("enums.lua failed: " .. tostring(err)))
end

ModCallbacks = ModCallbacks or {
    MC_NPC_UPDATE = 0, MC_POST_UPDATE = 1, MC_POST_RENDER = 2, MC_USE_ITEM = 3, MC_POST_PEFFECT_UPDATE = 4,
    MC_USE_CARD = 5, MC_FAMILIAR_UPDATE = 6, MC_FAMILIAR_INIT = 7, MC_EVALUATE_CACHE = 8, MC_POST_PLAYER_INIT = 9,
    MC_USE_PILL = 10, MC_ENTITY_TAKE_DMG = 11, MC_POST_CURSE_EVAL = 12, MC_INPUT_ACTION = 13,
    MC_POST_GAME_STARTED = 15, MC_POST_GAME_END = 16, MC_PRE_GAME_EXIT = 17, MC_POST_NEW_LEVEL = 18,
    MC_POST_NEW_ROOM = 19, MC_GET_CARD = 20, MC_GET_SHADER_PARAMS = 21, MC_EXECUTE_CMD = 22, MC_PRE_USE_ITEM = 23,
    MC_PRE_ENTITY_SPAWN = 24, MC_POST_FAMILIAR_RENDER = 25, MC_PRE_FAMILIAR_COLLISION = 26, MC_POST_NPC_INIT = 27,
    MC_POST_NPC_RENDER = 28, MC_POST_NPC_DEATH = 29, MC_PRE_NPC_COLLISION = 30, MC_POST_PLAYER_UPDATE = 31,
    MC_POST_PLAYER_RENDER = 32, MC_PRE_PLAYER_COLLISION = 33, MC_POST_PICKUP_INIT = 34, MC_POST_PICKUP_UPDATE = 35,
    MC_POST_PICKUP_RENDER = 36, MC_POST_PICKUP_SELECTION = 37, MC_PRE_PICKUP_COLLISION = 38, MC_POST_TEAR_INIT = 39,
    MC_POST_TEAR_UPDATE = 40, MC_POST_TEAR_RENDER = 41, MC_PRE_TEAR_COLLISION = 42, MC_POST_PROJECTILE_INIT = 43,
    MC_POST_PROJECTILE_UPDATE = 44, MC_POST_PROJECTILE_RENDER = 45, MC_PRE_PROJECTILE_COLLISION = 46,
    MC_POST_LASER_INIT = 47, MC_POST_LASER_UPDATE = 48, MC_POST_LASER_RENDER = 49, MC_POST_KNIFE_INIT = 50,
    MC_POST_KNIFE_UPDATE = 51, MC_POST_KNIFE_RENDER = 52, MC_PRE_KNIFE_COLLISION = 53, MC_POST_EFFECT_INIT = 54,
    MC_POST_EFFECT_UPDATE = 55, MC_POST_EFFECT_RENDER = 56, MC_POST_BOMB_INIT = 57, MC_POST_BOMB_UPDATE = 58,
    MC_POST_BOMB_RENDER = 59, MC_PRE_BOMB_COLLISION = 60, MC_POST_FIRE_TEAR = 61, MC_PRE_GET_COLLECTIBLE = 62,
    MC_POST_GET_COLLECTIBLE = 63, MC_GET_PILL_COLOR = 64, MC_GET_PILL_EFFECT = 65, MC_GET_TRINKET = 66,
    MC_POST_ENTITY_REMOVE = 67, MC_POST_ENTITY_KILL = 68, MC_PRE_NPC_UPDATE = 69, MC_PRE_SPAWN_CLEAN_AWARD = 70,
    MC_PRE_ROOM_ENTITY_SPAWN = 71,
}
CacheFlag = CacheFlag or {
    CACHE_DAMAGE = 1, CACHE_FIREDELAY = 2, CACHE_SHOTSPEED = 4, CACHE_RANGE = 8, CACHE_SPEED = 16,
    CACHE_TEARFLAG = 32, CACHE_TEARCOLOR = 64, CACHE_FLYING = 128, CACHE_WEAPON = 256, CACHE_FAMILIARS = 512,
    CACHE_LUCK = 1024, CACHE_SIZE = 2048, CACHE_COLOR = 4096, CACHE_PICKUP_VISION = 8192, CACHE_ALL = 65535,
    CACHE_TWIN_SYNC = 0x80000000,
}
EntityType = EntityType or {
    ENTITY_NULL = 0, ENTITY_PLAYER = 1, ENTITY_TEAR = 2, ENTITY_FAMILIAR = 3, ENTITY_BOMB = 4, ENTITY_PICKUP = 5,
    ENTITY_SLOT = 6, ENTITY_LASER = 7, ENTITY_KNIFE = 8, ENTITY_PROJECTILE = 9, ENTITY_EFFECT = 1000, ENTITY_TEXT = 9001,
}
ButtonAction = ButtonAction or {
    ACTION_LEFT = 0, ACTION_RIGHT = 1, ACTION_UP = 2, ACTION_DOWN = 3, ACTION_SHOOTLEFT = 4, ACTION_SHOOTRIGHT = 5,
    ACTION_SHOOTUP = 6, ACTION_SHOOTDOWN = 7, ACTION_BOMB = 8, ACTION_ITEM = 9, ACTION_PILLCARD = 10, ACTION_DROP = 11,
    ACTION_PAUSE = 12, ACTION_MAP = 13, ACTION_MENUCONFIRM = 14, ACTION_MENUBACK = 15, ACTION_RESTART = 16,
    ACTION_FULLSCREEN = 17, ACTION_MUTE = 18, ACTION_JOINMULTIPLAYER = 19, ACTION_MENULEFT = 20, ACTION_MENURIGHT = 21,
    ACTION_MENUUP = 22, ACTION_MENUDOWN = 23, ACTION_MENULT = 24, ACTION_MENURT = 25, ACTION_MENUTAB = 26,
    ACTION_CONSOLE = 28,
}
EntityFlag = EntityFlag or {
    FLAG_NO_STATUS_EFFECTS = 1, FLAG_NO_INTERPOLATE = 2, FLAG_APPEAR = 4, FLAG_RENDER_FLOOR = 8, FLAG_NO_TARGET = 16,
    FLAG_FREEZE = 32, FLAG_POISON = 64, FLAG_SLOW = 128, FLAG_CHARM = 256, FLAG_CONFUSION = 512, FLAG_MIDAS_FREEZE = 1024,
    FLAG_FEAR = 2048, FLAG_BURN = 4096, FLAG_RENDER_WALL = 8192, FLAG_INTERPOLATION_UPDATE = 16384,
    FLAG_APPLY_GRAVITY = 32768, FLAG_NO_BLOOD_SPLASH = 65536, FLAG_NO_REMOVE_ON_TEX_RENDER = 131072,
    FLAG_NO_DEATH_TRIGGER = 262144, FLAG_NO_SPIKE_DAMAGE = 262144, FLAG_LASER_POP = 262144,
    FLAG_ITEM_SHOULD_DUPLICATE = 262144, FLAG_BOSSDEATH_TRIGGERED = 524288, FLAG_DONT_OVERWRITE = 1048576,
    FLAG_SPAWN_STICKY_SPIDERS = 2097152, FLAG_SPAWN_BLACK_HP = 4194304, FLAG_SHRINK = 8388608,
    FLAG_NO_FLASH_ON_DAMAGE = 16777216, FLAG_NO_KNOCKBACK = 33554432, FLAG_SLIPPERY_PHYSICS = 67108864,
    FLAG_ADD_JAR_FLY = 134217728, FLAG_FRIENDLY = 536870912, FLAG_NO_PHYSICS_KNOCKBACK = 1073741824,
    FLAG_DONT_COUNT_BOSS_HP = 2147483648, FLAG_NO_SPRITE_UPDATE = 4294967296, FLAG_CONTAGIOUS = 8589934592,
    FLAG_CHARM_OR_FRIENDLY = 17179869184, FLAG_PERSISTENT = 0x40000000000, FLAG_HELD = 0x400000000000,
    FLAG_THROWN = 0x800000000000,
}
GridCollisionClass = GridCollisionClass or { COLLISION_NONE = 0, COLLISION_PIT = 1, COLLISION_OBJECT = 2,
    COLLISION_SOLID = 3, COLLISION_WALL = 4, COLLISION_WALL_EXCEPT_PLAYER = 5 }
EntityCollisionClass = EntityCollisionClass or { ENTCOLL_NONE = 0, ENTCOLL_PLAYERONLY = 1, ENTCOLL_PLAYEROBJECTS = 2,
    ENTCOLL_ENEMIES = 3, ENTCOLL_ALL = 4 }
EntityGridCollisionClass = EntityGridCollisionClass or { GRIDCOLL_NONE = 0, GRIDCOLL_WALLS_X = 1, GRIDCOLL_WALLS_Y = 2,
    GRIDCOLL_WALLS = 3, GRIDCOLL_BULLET = 4, GRIDCOLL_GROUND = 5, GRIDCOLL_NOPITS = 6, GRIDCOLL_PITSONLY = 7 }
PlayerVariant = PlayerVariant or { PLAYER = 0, COOP_BABY = 1 }
Difficulty = Difficulty or { DIFFICULTY_NORMAL = 0, DIFFICULTY_HARD = 1, DIFFICULTY_GREED = 2, DIFFICULTY_GREEDIER = 3 }
-- GLFW key codes under the PC names (Input.IsButtonPressed)
Keyboard = Keyboard or {
    KEY_SPACE = 32, KEY_APOSTROPHE = 39, KEY_COMMA = 44, KEY_MINUS = 45, KEY_PERIOD = 46,
    KEY_SLASH = 47, KEY_0 = 48, KEY_1 = 49, KEY_2 = 50, KEY_3 = 51, KEY_4 = 52, KEY_5 = 53,
    KEY_6 = 54, KEY_7 = 55, KEY_8 = 56, KEY_9 = 57, KEY_SEMICOLON = 59, KEY_EQUAL = 61, KEY_A = 65,
    KEY_B = 66, KEY_C = 67, KEY_D = 68, KEY_E = 69, KEY_F = 70, KEY_G = 71, KEY_H = 72, KEY_I = 73,
    KEY_J = 74, KEY_K = 75, KEY_L = 76, KEY_M = 77, KEY_N = 78, KEY_O = 79, KEY_P = 80, KEY_Q = 81,
    KEY_R = 82, KEY_S = 83, KEY_T = 84, KEY_U = 85, KEY_V = 86, KEY_W = 87, KEY_X = 88, KEY_Y = 89,
    KEY_Z = 90, KEY_LEFT_BRACKET = 91, KEY_BACKSLASH = 92, KEY_RIGHT_BRACKET = 93,
    KEY_GRAVE_ACCENT = 96, KEY_WORLD_1 = 161, KEY_WORLD_2 = 162, KEY_ESCAPE = 256, KEY_ENTER = 257,
    KEY_TAB = 258, KEY_BACKSPACE = 259, KEY_INSERT = 260, KEY_DELETE = 261, KEY_RIGHT = 262,
    KEY_LEFT = 263, KEY_DOWN = 264, KEY_UP = 265, KEY_PAGE_UP = 266, KEY_PAGE_DOWN = 267,
    KEY_HOME = 268, KEY_END = 269, KEY_CAPS_LOCK = 280, KEY_SCROLL_LOCK = 281, KEY_NUM_LOCK = 282,
    KEY_PRINT_SCREEN = 283, KEY_PAUSE = 284, KEY_F1 = 290, KEY_F2 = 291, KEY_F3 = 292, KEY_F4 = 293,
    KEY_F5 = 294, KEY_F6 = 295, KEY_F7 = 296, KEY_F8 = 297, KEY_F9 = 298, KEY_F10 = 299,
    KEY_F11 = 300, KEY_F12 = 301, KEY_F13 = 302, KEY_F14 = 303, KEY_F15 = 304, KEY_F16 = 305,
    KEY_F17 = 306, KEY_F18 = 307, KEY_F19 = 308, KEY_F20 = 309, KEY_F21 = 310, KEY_F22 = 311,
    KEY_F23 = 312, KEY_F24 = 313, KEY_F25 = 314, KEY_KP_0 = 320, KEY_KP_1 = 321, KEY_KP_2 = 322,
    KEY_KP_3 = 323, KEY_KP_4 = 324, KEY_KP_5 = 325, KEY_KP_6 = 326, KEY_KP_7 = 327, KEY_KP_8 = 328,
    KEY_KP_9 = 329, KEY_KP_DECIMAL = 330, KEY_KP_DIVIDE = 331, KEY_KP_MULTIPLY = 332,
    KEY_KP_SUBTRACT = 333, KEY_KP_ADD = 334, KEY_KP_ENTER = 335, KEY_KP_EQUAL = 336,
    KEY_LEFT_SHIFT = 340, KEY_LEFT_CONTROL = 341, KEY_LEFT_ALT = 342, KEY_LEFT_SUPER = 343,
    KEY_RIGHT_SHIFT = 344, KEY_RIGHT_CONTROL = 345, KEY_RIGHT_ALT = 346, KEY_RIGHT_SUPER = 347,
    KEY_MENU = 348,
}

-- ---------- callbacks ----------

local callbacks = {}            -- [id] = { {mod=, fn=, param=}, ... }
P.callbacks = callbacks

-- callbacks the port raises from another hook: X_INIT is the first update of an entity
local INIT_OF = { [0] = 27, [6] = 7, [35] = 34, [44] = 43 }          -- NPC, familiar, pickup, projectile
local NEEDS = { [27] = 0, [7] = 6, [34] = 35, [43] = 44 }
-- what the port can raise at all (others are accepted and logged once: the mod still loads)
local RAISED = { [0] = true, [1] = true, [2] = true, [4] = true, [6] = true, [7] = true, [8] = true, [9] = true,
    [11] = true, [15] = true, [27] = true, [31] = true, [34] = true, [35] = true, [43] = true, [44] = true, [69] = true }

local function count(id) return callbacks[id] and #callbacks[id] or 0 end

-- the C hooks ask only when someone listens: an X_INIT listener needs the X_UPDATE hook
local function refresh_wants(id)
    local host = NEEDS[id] or id
    local n = count(host) + (INIT_OF[host] and count(INIT_OF[host]) or 0)
    api.set_wants(host, n > 0 and 1 or 0)
end

function Isaac.AddCallback(mod, id, fn, param)
    if type(fn) ~= "function" then error("AddCallback: the callback is not a function", 2) end
    if type(id) ~= "number" then error("AddCallback: bad callback id " .. tostring(id), 2) end
    if not RAISED[id] and not P.missing["callback " .. id] then
        P.missing["callback " .. id] = true
        P.log(string.format("not on the Android port yet: callback %d (%s registered it; it will not fire)",
            id, mod and mod.Name or "?"))
    end
    local list = callbacks[id] or {}
    callbacks[id] = list
    list[#list + 1] = { mod = mod, fn = fn, param = param }
    refresh_wants(id)
end

function Isaac.AddPriorityCallback(mod, id, _priority, fn, param) Isaac.AddCallback(mod, id, fn, param) end

function Isaac.RemoveCallback(mod, id, fn)
    local list = callbacks[id]
    if not list then return end
    for i = #list, 1, -1 do
        if list[i].fn == fn and (mod == nil or list[i].mod == mod) then table.remove(list, i) end
    end
    refresh_wants(id)
end

local function on_error(err)
    return debug.traceback(tostring(err), 2)
end

-- an error line for the screen: no folder prefix, first line only
local function short(err)
    local s = tostring(err):match("^[^\n]*")
    local d = P.dir .. "/"
    if s:sub(1, #d) == d then s = s:sub(#d + 1) end
    return s
end
P.short = short

local function report(entry, id, err)
    local name = entry.mod and entry.mod.Name or "?"
    local msg = string.format("[%s] callback %d: %s", name, id, tostring(err))
    P.log(msg)
    local e = P.errors
    e[#e + 1] = { text = string.format("[%s] %s", name, short(err)), until_frame = (P.render_frames or 0) + 600 }
    if #e > 6 then table.remove(e, 1) end
end

-- run every handler of id whose param matches; the first non-nil return ends it (vanilla behaviour)
local function run(id, match, ...)
    local list = callbacks[id]
    if not list then return nil end
    for i = 1, #list do
        local c = list[i]
        if c and (c.param == nil or c.param == -1 or match == nil or c.param == match) then
            local ok, r = xpcall(c.fn, on_error, c.mod, ...)
            if not ok then report(c, id, r)
            elseif r ~= nil then return r end
        end
    end
    return nil
end
P.run = run
Isaac.RunCallback = function(id, ...) return run(id, nil, ...) end
Isaac.RunCallbackWithParam = function(id, param, ...) return run(id, param, ...) end

-- ---------- entry points called by lua_port.c ----------

-- which value the callback's optional param filters on
local FILTER = {
    [0] = "Type", [69] = "Type", [27] = "Type", [11] = "Type",
    [4] = "Variant", [31] = "Variant", [9] = "Variant", [6] = "Variant", [7] = "Variant",
    [35] = "Variant", [34] = "Variant", [44] = "Variant", [43] = "Variant",
}

local seen = {}                 -- [init callback] = { [address] = entity Index }
P.seen = seen

local function first_update(init, e)
    local s = seen[init]
    if not s then s = {}; seen[init] = s end
    local k, idx = P.addr(e), e.Index
    if s[k] == idx then return false end
    s[k] = idx
    return true
end

function P.Entity(id, ptr)
    local e = P.entity(ptr)
    if not e then return false end
    local init = INIT_OF[id]
    if init and callbacks[init] and #callbacks[init] > 0 and first_update(init, e) then
        run(init, e[FILTER[init]], e)
    end
    if not callbacks[id] or #callbacks[id] == 0 then return false end
    local f = FILTER[id]
    local r = run(id, f and e[f], e)
    return r == true
end

function P.Cache(ptr, flag)
    local p = P.entity(ptr)
    if p then run(8, flag, p, flag) end
end

function P.Damage(ptr, amount, flags, src, countdown)
    local e = P.entity(ptr)
    if not e then return true end
    local r = run(11, e.Type, e, amount, flags, EntityRef(P.entity(src)), countdown)
    return r ~= false
end

-- run start and player init, seen from the game step (the port has no hook there yet)
local last_frame, last_game = -1, nil
local players_seen = {}

local function new_run()
    for k in pairs(P.entity_data) do P.entity_data[k] = nil end
    for k in pairs(seen) do seen[k] = nil end
    for k in pairs(players_seen) do players_seen[k] = nil end
    run(15, nil, false)         -- MC_POST_GAME_STARTED(isContinued): the port cannot tell a continue yet
end

function P.Update()
    local g = api.game()
    if g == nil then return end
    local frame = Game():GetFrameCount()
    local ga = P.addr(g)
    if ga ~= last_game or frame < last_frame then new_run() end
    last_game, last_frame = ga, frame
    if callbacks[9] and #callbacks[9] > 0 then
        for i = 0, api.player_count() - 1 do
            local p = P.entity(api.player_at(i))
            if p then
                local k = P.addr(p)
                if not players_seen[k] then players_seen[k] = true; run(9, p.Variant, p) end
            end
        end
    end
    run(1, nil)
end

local overlay_until = 0
function P.Render()
    P.render_frames = (P.render_frames or 0) + 1
    run(2, nil)
    -- the port's own lines: how many mods loaded (for a few seconds), and recent errors
    local y = 40
    if P.render_frames < overlay_until and P.banner then
        Isaac.RenderScaledText(P.banner, 60, y, 0.5, 0.5, 1, 1, 1, 0.8); y = y + 8
    end
    local e = P.errors
    for i = #e, 1, -1 do
        if e[i].until_frame < P.render_frames then table.remove(e, i) end
    end
    for i = 1, #e do
        Isaac.RenderScaledText(e[i].text, 60, y, 0.5, 0.5, 1, 0.3, 0.3, 1); y = y + 8
    end
    if P.render_frames == 1 then overlay_until = 600 end
end

-- ---------- RegisterMod, save data ----------

local ModMethods = {}
local mod_mt = { __index = ModMethods }
function ModMethods.AddCallback(mod, id, fn, param) Isaac.AddCallback(mod, id, fn, param) end
function ModMethods.AddPriorityCallback(mod, id, pr, fn, param) Isaac.AddPriorityCallback(mod, id, pr, fn, param) end
function ModMethods.RemoveCallback(mod, id, fn) Isaac.RemoveCallback(mod, id, fn) end

local function save_path(mod)
    local folder = (mod.Folder or mod.Name or "mod"):gsub("[^%w%-_%. ]", "_")
    __port_mkdir(P.dir .. "/data")
    __port_mkdir(P.dir .. "/data/" .. folder)
    return P.dir .. "/data/" .. folder .. "/save1.dat"
end
function ModMethods.SaveData(mod, s) __port_writefile(save_path(mod), tostring(s)) end
function ModMethods.LoadData(mod) return __port_readfile(save_path(mod)) or "" end
function ModMethods.HasData(mod) return __port_exists(save_path(mod)) end
function ModMethods.RemoveData(mod) __port_remove(save_path(mod)) end
Isaac.SaveModData = ModMethods.SaveData
Isaac.LoadModData = ModMethods.LoadData
Isaac.HasModData = ModMethods.HasData
Isaac.RemoveModData = ModMethods.RemoveData

P.mods = {}
local current_folder

function RegisterMod(name, api_version)
    local mod = setmetatable({ Name = name, Version = api_version, Folder = current_folder }, mod_mt)
    P.mods[#P.mods + 1] = mod
    return mod
end
Isaac.RegisterMod = function(mod, name, ver) mod.Name = name; mod.Version = ver; setmetatable(mod, mod_mt); return mod end

-- ---------- the loader ----------

local base_path = package.path
local roots = {}                -- every mod root, for require()
local current_root

-- PC Repentance: include("scripts.foo") runs <mod>/scripts/foo.lua, from the mod that is loading
function include(name)
    local rel = name:gsub("%.lua$", ""):gsub("%.", "/") .. ".lua"
    local tried = {}
    local order = { current_root }
    for i = #roots, 1, -1 do order[#order + 1] = roots[i] end
    for _, root in ipairs(order) do
        if root then
            local path = root .. "/" .. rel
            if __port_exists(path) then
                local chunk, err = loadfile(path)
                if not chunk then error(err, 2) end
                return chunk()
            end
            tried[#tried + 1] = path
        end
    end
    error("include: " .. name .. " not found (" .. table.concat(tried, ", ") .. ")", 2)
end

local function set_path()
    local parts = {}
    for i = #roots, 1, -1 do parts[#parts + 1] = roots[i] .. "/?.lua" end
    parts[#parts + 1] = base_path
    package.path = table.concat(parts, ";")
end

function P.Start()
    local folders = __port_listdir(P.dir)
    table.sort(folders)
    local loaded, failed = 0, 0
    for _, folder in ipairs(folders) do
        local root = P.dir .. "/" .. folder
        local main = root .. "/main.lua"
        if folder ~= "data" and __port_exists(main) and not __port_exists(root .. "/disable.it") then
            roots[#roots + 1] = root
            set_path()
            current_root, current_folder = root, folder
            local chunk, err = loadfile(main)
            local ok = chunk ~= nil
            if ok then ok, err = xpcall(chunk, on_error) end
            if ok then
                loaded = loaded + 1
                P.log("mod loaded: " .. folder)
            else
                failed = failed + 1
                P.log("mod FAILED: " .. folder .. ": " .. tostring(err))
                P.errors[#P.errors + 1] = { text = short(err), until_frame = 900 }
            end
            current_root, current_folder = nil, nil
        end
    end
    P.banner = string.format("Lua: %d mod(s) loaded%s", loaded, failed > 0 and string.format(", %d failed (luamods/lua-log.txt)", failed) or "")
    P.log(P.banner)
end
