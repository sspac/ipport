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
    MC_PRE_ROOM_ENTITY_SPAWN = 71, MC_PRE_ENTITY_DEVOLVE = 72, MC_PRE_MOD_UNLOAD = 73,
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

GridEntityType = GridEntityType or { GRID_NULL = 0, GRID_DECORATION = 1, GRID_ROCK = 2, GRID_ROCKB = 3,
    GRID_ROCKT = 4, GRID_ROCK_BOMB = 5, GRID_ROCK_ALT = 6, GRID_PIT = 7, GRID_SPIKES = 8, GRID_SPIKES_ONOFF = 9,
    GRID_SPIDERWEB = 10, GRID_LOCK = 11, GRID_TNT = 12, GRID_FIREPLACE = 13, GRID_POOP = 14, GRID_WALL = 15,
    GRID_DOOR = 16, GRID_TRAPDOOR = 17, GRID_STAIRS = 18, GRID_GRAVITY = 19, GRID_PRESSURE_PLATE = 20,
    GRID_STATUE = 21, GRID_ROCK_SS = 22, GRID_TELEPORTER = 23, GRID_PILLAR = 24, GRID_ROCK_SPIKED = 25,
    GRID_ROCK_ALT2 = 26, GRID_ROCK_GOLD = 27 }
RoomShape = RoomShape or { ROOMSHAPE_1x1 = 1, ROOMSHAPE_IH = 2, ROOMSHAPE_IV = 3, ROOMSHAPE_1x2 = 4, ROOMSHAPE_IIV = 5,
    ROOMSHAPE_2x1 = 6, ROOMSHAPE_IIH = 7, ROOMSHAPE_2x2 = 8, ROOMSHAPE_LTL = 9, ROOMSHAPE_LTR = 10, ROOMSHAPE_LBL = 11,
    ROOMSHAPE_LBR = 12, NUM_ROOMSHAPES = 13 }
RoomType = RoomType or { ROOM_NULL = 0, ROOM_DEFAULT = 1, ROOM_SHOP = 2, ROOM_ERROR = 3, ROOM_TREASURE = 4,
    ROOM_BOSS = 5, ROOM_MINIBOSS = 6, ROOM_SECRET = 7, ROOM_SUPERSECRET = 8, ROOM_ARCADE = 9, ROOM_CURSE = 10,
    ROOM_CHALLENGE = 11, ROOM_LIBRARY = 12, ROOM_SACRIFICE = 13, ROOM_DEVIL = 14, ROOM_ANGEL = 15, ROOM_DUNGEON = 16,
    ROOM_BOSSRUSH = 17, ROOM_ISAACS = 18, ROOM_BARREN = 19, ROOM_CHEST = 20, ROOM_DICE = 21, ROOM_BLACK_MARKET = 22,
    ROOM_GREED_EXIT = 23, ROOM_PLANETARIUM = 24, ROOM_TELEPORTER = 25, ROOM_TELEPORTER_EXIT = 26,
    ROOM_SECRET_EXIT = 27, ROOM_BLUE = 28, ROOM_ULTRASECRET = 29, NUM_ROOMTYPES = 30 }
GridRooms = GridRooms or { ROOM_DEVIL_IDX = -1, ROOM_ERROR_IDX = -2, ROOM_DEBUG_IDX = -3, ROOM_DUNGEON_IDX = -4,
    ROOM_BOSSRUSH_IDX = -5, ROOM_BLACK_MARKET_IDX = -6, ROOM_MEGA_SATAN_IDX = -7, ROOM_BLUE_WOOM_IDX = -8,
    ROOM_THE_VOID_IDX = -9, ROOM_SECRET_EXIT_IDX = -10, ROOM_GIDEON_DUNGEON_IDX = -11, ROOM_GENESIS_IDX = -12,
    ROOM_SECRET_SHOP_IDX = -13, ROOM_ROTGUT_DUNGEON1_IDX = -14, ROOM_ROTGUT_DUNGEON2_IDX = -15,
    ROOM_BLUE_ROOM_IDX = -16, ROOM_EXTRA_BOSS_IDX = -17, ROOM_ANGEL_SHOP_IDX = -18 }
LevelStage = LevelStage or { STAGE_NULL = 0, STAGE1_1 = 1, STAGE1_2 = 2, STAGE2_1 = 3, STAGE2_2 = 4, STAGE3_1 = 5,
    STAGE3_2 = 6, STAGE4_1 = 7, STAGE4_2 = 8, STAGE4_3 = 9, STAGE5 = 10, STAGE6 = 11, STAGE7 = 12, STAGE8 = 13,
    NUM_STAGES = 14 }
StageType = StageType or { STAGETYPE_ORIGINAL = 0, STAGETYPE_WOTL = 1, STAGETYPE_AFTERBIRTH = 2,
    STAGETYPE_GREEDMODE = 3, STAGETYPE_REPENTANCE = 4, STAGETYPE_REPENTANCE_B = 5 }
LevelCurse = LevelCurse or { CURSE_NONE = 0, CURSE_OF_DARKNESS = 1, CURSE_OF_LABYRINTH = 2, CURSE_OF_THE_LOST = 4,
    CURSE_OF_THE_UNKNOWN = 8, CURSE_OF_THE_CURSED = 16, CURSE_OF_MAZE = 32, CURSE_OF_BLIND = 64,
    CURSE_OF_GIANT = 128 }
PickupVariant = PickupVariant or { PICKUP_NULL = 0, PICKUP_HEART = 10, PICKUP_COIN = 20, PICKUP_KEY = 30,
    PICKUP_BOMB = 40, PICKUP_THROWABLEBOMB = 41, PICKUP_POOP = 42, PICKUP_CHEST = 50, PICKUP_BOMBCHEST = 51,
    PICKUP_SPIKEDCHEST = 52, PICKUP_ETERNALCHEST = 53, PICKUP_MIMICCHEST = 54, PICKUP_OLDCHEST = 55,
    PICKUP_WOODENCHEST = 56, PICKUP_MEGACHEST = 57, PICKUP_HAUNTEDCHEST = 58, PICKUP_LOCKEDCHEST = 60,
    PICKUP_GRAB_BAG = 69, PICKUP_PILL = 70, PICKUP_LIL_BATTERY = 90, PICKUP_COLLECTIBLE = 100,
    PICKUP_BROKEN_SHOVEL = 110, PICKUP_SHOPITEM = 150, PICKUP_TAROTCARD = 300, PICKUP_BIGCHEST = 340,
    PICKUP_TRINKET = 350, PICKUP_REDCHEST = 360, PICKUP_TROPHY = 370, PICKUP_BED = 380, PICKUP_MOMSCHEST = 390 }
DamageFlag = DamageFlag or {}
for i, n in ipairs({ "DAMAGE_NOKILL", "DAMAGE_FIRE", "DAMAGE_EXPLOSION", "DAMAGE_LASER", "DAMAGE_ACID",
    "DAMAGE_RED_HEARTS", "DAMAGE_COUNTDOWN", "DAMAGE_SPIKES", "DAMAGE_CLONES", "DAMAGE_POOP", "DAMAGE_DEVIL",
    "DAMAGE_ISSAC_HEART", "DAMAGE_TNT", "DAMAGE_INVINCIBLE", "DAMAGE_SPAWN_FLY", "DAMAGE_POISON_BURN",
    "DAMAGE_CURSED_DOOR", "DAMAGE_TIMER", "DAMAGE_IV_BAG", "DAMAGE_PITFALL", "DAMAGE_CHEST", "DAMAGE_FAKE",
    "DAMAGE_BOOGER", "DAMAGE_SPAWN_BLACK_HEART", "DAMAGE_CRUSH", "DAMAGE_NO_MODIFIERS", "DAMAGE_SPAWN_RED_HEART",
    "DAMAGE_SPAWN_COIN", "DAMAGE_NO_PENALTIES", "DAMAGE_SPAWN_TEMP_HEART", "DAMAGE_IGNORE_ARMOR",
    "DAMAGE_SPAWN_CARD", "DAMAGE_SPAWN_RUNE" }) do
    if DamageFlag[n] == nil then DamageFlag[n] = 2 ^ (i - 1) end
end
DamageFlag.DAMAGE_NOKILL = DamageFlag.DAMAGE_NOKILL or 1
DoorSlot = DoorSlot or { NO_DOOR_SLOT = -1, LEFT0 = 0, UP0 = 1, RIGHT0 = 2, DOWN0 = 3, LEFT1 = 4, UP1 = 5,
    RIGHT1 = 6, DOWN1 = 7, NUM_DOOR_SLOTS = 8 }
Direction = Direction or { NO_DIRECTION = -1, LEFT = 0, UP = 1, RIGHT = 2, DOWN = 3 }
PlayerType = PlayerType or { PLAYER_POSSESSOR = -1, PLAYER_ISAAC = 0, PLAYER_MAGDALENE = 1, PLAYER_CAIN = 2,
    PLAYER_JUDAS = 3, PLAYER_BLUEBABY = 4, PLAYER_EVE = 5, PLAYER_SAMSON = 6, PLAYER_AZAZEL = 7, PLAYER_LAZARUS = 8,
    PLAYER_EDEN = 9, PLAYER_THELOST = 10, PLAYER_LAZARUS2 = 11, PLAYER_BLACKJUDAS = 12, PLAYER_LILITH = 13,
    PLAYER_KEEPER = 14, PLAYER_APOLLYON = 15, PLAYER_THEFORGOTTEN = 16, PLAYER_THESOUL = 17, PLAYER_BETHANY = 18,
    PLAYER_JACOB = 19, PLAYER_ESAU = 20 }
UseFlag = UseFlag or { USE_NOCOSTUME = 1, USE_NOANIM = 2, USE_OWNED = 4, USE_ALLOWNONMAIN = 8, USE_REMOVEACTIVE = 16,
    USE_CARBATTERY = 32, USE_VOID = 64, USE_MIMIC = 128, USE_NOANNOUNCER = 256, USE_ALLOWWISPSPAWN = 512,
    USE_CUSTOMVARDATA = 1024, USE_NOHUD = 2048 }
ActiveSlot = ActiveSlot or { SLOT_PRIMARY = 0, SLOT_SECONDARY = 1, SLOT_POCKET = 2, SLOT_POCKET2 = 3 }

-- ---------- callbacks ----------

local callbacks = {}            -- [id] = { {mod=, fn=, param=}, ... }
P.callbacks = callbacks

-- callbacks the port raises from another hook: X_INIT is the first update of an entity
local INIT_OF = { [0] = 27, [6] = 7, [35] = 34, [44] = 43, [40] = 39, [58] = 57, [48] = 47, [51] = 50, [55] = 54 }
local NEEDS = {}
for host, init in pairs(INIT_OF) do NEEDS[init] = host end
-- what the port can raise at all (others are accepted and logged once: the mod still loads)
local RAISED = {}
for _, id in ipairs({ 0, 1, 2, 4, 6, 7, 8, 9, 11, 15, 18, 19, 27, 29, 31, 34, 35, 39, 40, 43, 44, 47, 48,
                      50, 51, 54, 55, 57, 58, 67, 68, 69,
                      25, 26, 28, 30, 32, 33, 36, 38, 41, 42, 45, 46, 49, 52, 53, 56, 59, 60,
                      3, 5, 10, 23, 61, 24, 20, 62, 63, 64, 65, 66, 13, 12, 16, 17, 70, 37, 72, 71 }) do RAISED[id] = true end
local function count(id) return callbacks[id] and #callbacks[id] or 0 end

-- the C hooks ask only when someone listens: an X_INIT listener needs the X_UPDATE hook
local function refresh_wants(id)
    local host = NEEDS[id] or id
    local n = count(host) + (INIT_OF[host] and count(INIT_OF[host]) or 0)
    api.set_wants(host, n > 0 and 1 or 0)
end

-- callbacks the game itself never reaches on this port, and why (logged instead of "not yet")
local NEVER = {
    [14] = "MC_LEVEL_GENERATOR is not called by the PC game either",
    [21] = "MC_GET_SHADER_PARAMS: the iOS game has no shaders.xml (no mod shaders)",
    [22] = "MC_EXECUTE_CMD: the iOS game has no debug console",
    [73] = "MC_PRE_MOD_UNLOAD: Lua mods are never unloaded or reloaded on the port",
}

function Isaac.AddCallback(mod, id, fn, param)
    if type(fn) ~= "function" then error("AddCallback: the callback is not a function", 2) end
    if type(id) ~= "number" then error("AddCallback: bad callback id " .. tostring(id), 2) end
    if not RAISED[id] and not P.missing["callback " .. id] then
        P.missing["callback " .. id] = true
        if NEVER[id] then
            P.log(string.format("callback %d never fires here (%s registered it): %s", id, mod and mod.Name or "?", NEVER[id]))
        else
            P.log(string.format("not on the Android port yet: callback %d (%s registered it; it will not fire)",
                id, mod and mod.Name or "?"))
        end
    end
    local list = callbacks[id] or {}
    callbacks[id] = list
    local pr = P.adding_priority or 0
    local at = #list + 1                         -- after every callback of the same or a lower priority (PC order)
    while at > 1 and list[at - 1].priority > pr do at = at - 1 end
    table.insert(list, at, { mod = mod, fn = fn, param = param, priority = pr })
    refresh_wants(id)
end

function Isaac.AddPriorityCallback(mod, id, priority, fn, param)
    P.adding_priority = tonumber(priority) or 0
    local ok, err = pcall(Isaac.AddCallback, mod, id, fn, param)
    P.adding_priority = nil
    if not ok then error(err, 2) end
end
CallbackPriority = CallbackPriority or { IMPORTANT = -200, EARLY = -100, DEFAULT = 0, LATE = 100 }
InputHook = InputHook or { IS_ACTION_PRESSED = 0, IS_ACTION_TRIGGERED = 1, GET_ACTION_VALUE = 2 }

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
    [0] = "Type", [69] = "Type", [27] = "Type", [11] = "Type", [29] = "Type", [67] = "Type", [68] = "Type",
    [4] = "Variant", [31] = "Variant", [9] = "Variant", [6] = "Variant", [7] = "Variant",
    [35] = "Variant", [34] = "Variant", [44] = "Variant", [43] = "Variant", [40] = "Variant", [39] = "Variant",
    [58] = "Variant", [57] = "Variant", [48] = "Variant", [47] = "Variant", [51] = "Variant", [50] = "Variant",
    [55] = "Variant", [54] = "Variant",
    [28] = "Type", [30] = "Type",                                       -- NPC render / collision
    [25] = "Variant", [26] = "Variant", [32] = "Variant", [33] = "Variant", [36] = "Variant", [38] = "Variant",
    [41] = "Variant", [42] = "Variant", [45] = "Variant", [46] = "Variant", [49] = "Variant", [52] = "Variant",
    [53] = "Variant", [56] = "Variant", [59] = "Variant", [60] = "Variant",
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

function P.EntityRender(id, ptr, x, y)
    if not callbacks[id] or #callbacks[id] == 0 then return end
    local e = P.entity(ptr)
    if e then local f = FILTER[id]; run(id, f and e[f], e, Vector(x, y)) end
end

-- nil: the game's own collision code; true: no collision; false: collide, skip the class's code
function P.Collision(id, ptr, other, low)
    if not callbacks[id] or #callbacks[id] == 0 then return nil end
    local e = P.entity(ptr)
    if not e then return nil end
    local f = FILTER[id]
    local r = run(id, f and e[f], e, P.entity(other), low)
    if r == true or r == false then return r end
    return nil
end

-- USE_ITEM / PRE_USE_ITEM (item, rng, player, flags, slot, varData), USE_CARD (card, player, flags),
-- USE_PILL (effect, player, flags); each filtered by its id. PRE_USE_ITEM: true stops the use.
-- USE_ITEM's own return (show the animation, discharge) is not applied: the game has used it already.
function P.Use(id, ptr, what, flags, slot, extra)
    if not callbacks[id] or #callbacks[id] == 0 then return nil end
    local player = P.entity(ptr)
    if not player then return nil end
    local r
    if id == 3 or id == 23 then
        local rng = RNG(); rng:SetSeed(math.max(1, api.random() % 0x7fffffff), 35)
        r = run(id, what, what, rng, player, flags, slot, extra)
    else
        r = run(id, what, what, player, flags)
    end
    if id == 23 and r == true then return true end
    -- USE_ITEM: true shows the lift animation; {Discharge = true, Remove = false, ShowAnim = false}
    -- replaces the game's discharge / remove (PC defaults). Codes: lua_port.h LUAUSE_*.
    if id == 3 then
        if r == true then return 16 + 4 end
        if type(r) == "table" then
            local c = 16 + 8
            if r.Discharge ~= false then c = c + 1 end
            if r.Remove == true then c = c + 2 end
            if r.ShowAnim == true then c = c + 4 end
            return c
        end
    end
    return nil
end

-- INPUT_ACTION (entity, hook, action), filtered by InputHook as on PC: the entity is the
-- player seated on that controller, nil for a query about any device (menus)
function P.Input(hook, action, controller)
    if count(13) == 0 then return nil end
    local ent
    if controller >= 0 and api.game() ~= nil then
        for i = 0, api.player_count() - 1 do
            local p = Isaac.GetPlayer(i)
            if p and p.ControllerIndex == controller then ent = p break end
        end
    end
    local r = run(13, hook, ent, hook, action)
    if hook == 2 then return tonumber(r) end
    if type(r) == "boolean" then return r end
    return nil
end

-- PRE_ROOM_ENTITY_SPAWN (type, variant, subtype, gridIndex, seed): {type, variant, subtype}
-- replaces the layout's entry (grid entities, type 1000 and up, too)
function P.RoomSpawn(t, v, st, grid, seed)
    if count(71) == 0 then return nil end
    local r = run(71, nil, t, v, st, grid, seed)
    if type(r) ~= "table" then return nil end
    local nt, nv, ns = tonumber(r[1]), tonumber(r[2]), tonumber(r[3])
    if not (nt and nv and ns) then return nil end
    return math.floor(nt), math.floor(nv), math.floor(ns)
end

-- POST_PICKUP_SELECTION (pickup, variant, subtype): {variant, subtype} replaces the choice
-- (no filter on PC). Raised inside Pickup::Init, before the pickup's own fields are set.
function P.PickupSelection(ptr, variant, subtype)
    if count(37) == 0 then return nil end
    local r = run(37, nil, P.entity_as(ptr, "EntityPickup"), variant, subtype)
    if type(r) ~= "table" then return nil end
    local v, s = tonumber(r[1]), tonumber(r[2])
    if not (v and s) then return nil end
    return math.floor(v), math.floor(s)
end

-- the pool callbacks; a number returned replaces the game's pick (PC order of arguments)
local function seeded(seed)
    local rng = RNG()
    rng:SetSeed(seed ~= 0 and (seed % 0x100000000) or math.max(1, api.random() % 0x7fffffff), 35)
    return rng
end
function P.Pool(id, result, a, b, c, d)
    if count(id) == 0 then return nil end
    local r
    if id == 62 then r = run(62, nil, a, b ~= 0, c % 0x100000000)                    -- poolType, decrease, seed
    elseif id == 63 then r = run(63, nil, result, a, b ~= 0, c % 0x100000000)        -- selected, poolType, decrease, seed
    elseif id == 20 then r = run(20, nil, seeded(a), result, b ~= 0, c ~= 0, d ~= 0) -- rng, card, playing, runes, onlyRunes
    elseif id == 64 then r = run(64, nil, a % 0x100000000)                           -- seed
    elseif id == 65 then r = run(65, nil, result, a)                                 -- effect, colour
    elseif id == 66 then r = run(66, nil, result, seeded(0))                         -- trinket, rng
    elseif id == 12 then r = run(12, nil, result)                                    -- curses
    elseif id == 70 then return run(70, nil, seeded(a), Vector(b, c)) == true and 1 or nil  -- rng, position
    elseif id == 16 then run(16, nil, a ~= 0) return nil                             -- isGameOver
    elseif id == 17 then run(17, nil, a ~= 0) return nil                             -- shouldSave
    end
    r = tonumber(r)
    return r and math.floor(r) or nil
end

-- PRE_ENTITY_SPAWN (no filter on PC): a table {Type, Variant, SubType[, Seed]} replaces the spawn
function P.PreSpawn(t, v, st, px, py, vx, vy, spawner, seed)
    if count(24) == 0 then return nil end
    local r = run(24, nil, t, v, st, Vector(px, py), Vector(vx, vy), spawner and P.entity(spawner) or nil, seed)
    if type(r) ~= "table" then return nil end
    local nt, nv, ns = tonumber(r[1]), tonumber(r[2]), tonumber(r[3])
    if not (nt and nv and ns) then return nil end
    return math.floor(nt), math.floor(nv), math.floor(ns), math.floor(tonumber(r[4]) or seed)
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

-- ---------- run, level and room changes: seen before each game step ----------
-- The port has no hook inside the room or level loaders yet; the state they leave
-- behind is compared before every game step instead, so these callbacks come at the
-- first update of the new room or level, before any entity of it moves. PC order:
-- POST_PLAYER_INIT, POST_NEW_LEVEL, POST_NEW_ROOM, POST_GAME_STARTED.

local GAME_STAGE, GAME_STAGE_TYPE = 0x0, 0x4
local GAME_ROOMS, DESC_BYTES, DESC_CONFIG = 0x18, 0x100, 0x10       -- spawner_teleport.c
local GAME_ROOM_COUNT, GAME_ROOM, GAME_ROOM_INDEX, GAME_DIMENSION = 0x21510, 0x21550, 0x21558, 0x21560

local function i32(p, off) return ffi.cast("int32_t *", ffi.cast("uint8_t *", p) + off)[0] end
-- a pointer field as a key number (P.addr): for comparing, never for reading through
local function ptr(p, off) return P.addr(ffi.cast("uintptr_t *", ffi.cast("uint8_t *", p) + off)[0]) end

-- a new floor regenerates its rooms: the stage, its type and the room configs it picked
local function level_key(g)
    local n, sum = i32(g, GAME_ROOM_COUNT), 0
    if n < 0 or n > 512 then n = 0 end
    for i = 0, n - 1 do sum = (sum + ptr(g, GAME_ROOMS + i * DESC_BYTES + DESC_CONFIG) % 0x100000000) % 0x100000000 end
    return string.format("%d:%d:%d:%d", i32(g, GAME_STAGE), i32(g, GAME_STAGE_TYPE), n, sum)
end

local function room_key(g)
    -- the Room is a heap object: its pointer is read as a pointer, never through a number
    local room = ffi.cast("uint8_t **", ffi.cast("uint8_t *", g) + GAME_ROOM)[0]
    local desc = room ~= nil and ptr(room, 8) or 0
    return string.format("%d:%d:%.0f", i32(g, GAME_ROOM_INDEX), i32(g, GAME_DIMENSION), desc)
end

local last_frame, last_game, last_level, last_room = -1, nil, nil, nil
local players_seen = {}
local alive = {}                -- [address] = { Index, dead, snapshot }: for KILL / REMOVE / NPC_DEATH

local function new_run()
    for k in pairs(P.entity_data) do P.entity_data[k] = nil; P.entity_data_index[k] = nil end
    for k in pairs(seen) do seen[k] = nil end
    for k in pairs(players_seen) do players_seen[k] = nil end
    for k in pairs(alive) do alive[k] = nil end
    last_level, last_room = nil, nil
end

function P.PreUpdate()
    if not P.mods_loaded or P.mods_loaded == 0 then return end   -- no mod: the game step is left alone
    local g = api.game()
    if g == nil then return end
    local frame = Game():GetFrameCount()
    local ga = P.addr(g)
    local continued = api.continued() ~= 0          -- Game::Continue ran since the last step
    local started = continued or ga ~= last_game or frame < last_frame
    if started then new_run() end
    last_game, last_frame = ga, frame
    if callbacks[9] and #callbacks[9] > 0 then
        for i = 0, api.player_count() - 1 do
            local p = P.entity(api.player_at(i))
            if p then
                local k = P.addr(p)
                if players_seen[k] ~= p.Index then players_seen[k] = p.Index; run(9, p.Variant, p) end
            end
        end
    end
    local lk = level_key(g)
    if lk ~= last_level then last_level = lk; last_room = nil; run(18, nil) end
    local rk = room_key(g)
    if rk ~= last_room then last_room = rk; run(19, nil) end
    if started then run(15, nil, continued) end
end

-- what is left of an entity once it is gone: the fields a REMOVE callback reads
local Gone = {}
local gone_mt = { __index = function(t, k)
    if Gone[k] then return Gone[k] end
    return P.missing_fn("Entity:" .. tostring(k) .. " (on an entity already removed)")
end }
function Gone.GetData(self) return self._data or {} end
function Gone.Exists() return false end
function Gone.IsDead() return true end
function Gone.GetPtrHash(self) return self._hash end
function Gone.ToNPC() return nil end
function Gone.ToPlayer() return nil end
function Gone.ToPickup() return nil end
function Gone.ToTear() return nil end
function Gone.ToEffect() return nil end
function Gone.ToFamiliar() return nil end
function Gone.ToBomb() return nil end
function Gone.ToLaser() return nil end
function Gone.ToKnife() return nil end
function Gone.ToProjectile() return nil end

local function snapshot(e, k)
    return setmetatable({ Type = e.Type, Variant = e.Variant, SubType = e.SubType, Index = e.Index,
        Position = e.Position, Velocity = e.Velocity, HitPoints = e.HitPoints, MaxHitPoints = e.MaxHitPoints,
        _hash = k, _data = P.entity_data_index[k] == e.Index and P.entity_data[k] or nil }, gone_mt)
end

local function track_entities()
    local want_kill = (callbacks[68] and #callbacks[68] > 0) or (callbacks[29] and #callbacks[29] > 0)
    local want_remove = callbacks[67] and #callbacks[67] > 0
    local now = {}
    for i = 0, api.entity_count() - 1 do
        local p = api.entity_at(i)
        if p ~= nil then
            local u = ffi.cast("uint8_t *", p)
            local k, idx = P.addr(p), ffi.cast("int32_t *", u + 0x30)[0]
            local dead = u[0x1c3] ~= 0
            local a = alive[k]
            if a == nil or a.Index ~= idx then a = { Index = idx, dead = false }; alive[k] = a end
            now[k] = true
            if (want_kill or want_remove) then
                local e = P.entity(p)
                if dead and not a.dead and want_kill and e then
                    run(68, e.Type, e)
                    if e.Type >= 10 and e.Type < 1000 then run(29, e.Type, e) end
                end
                if want_remove and e then a.snap = snapshot(e, k) end
            end
            a.dead = dead
        end
    end
    for k, a in pairs(alive) do
        if not now[k] then
            alive[k] = nil
            if a.snap then run(67, a.snap.Type, a.snap) end
            if P.entity_data_index[k] == a.Index then P.entity_data[k] = nil; P.entity_data_index[k] = nil end
        end
    end
end

function P.Update()
    if not P.mods_loaded or P.mods_loaded == 0 then return end
    if api.game() == nil then return end
    track_entities()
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
    P.mods_loaded = loaded
    P.banner = string.format("Lua: %d mod(s) loaded%s", loaded, failed > 0 and string.format(", %d failed (luamods/lua-log.txt)", failed) or "")
    P.log(P.banner)
end
