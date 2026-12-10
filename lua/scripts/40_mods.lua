-- ipport lua layer: callbacks, RegisterMod, the mod loader, save data and the error overlay.
--
-- Mods live in <port folder>/luamods/<mod>/main.lua (the folder of a PC mod,
-- copied as it is). A folder holding a file named disable.it is skipped, as on PC.
-- Every PC enum comes from 37_enums.lua (generated from the API docs). If luamods/enums.lua
-- exists (the PC game's resources/scripts/enums.lua) it is loaded here and replaces them.

local ffi = require("ffi")
local P = __PORT
local api = P.api

-- ---------- enums: the PC game's own file, if the player copied it ----------

local enums_path = P.dir .. "/enums.lua"
if __port_exists(enums_path) then
    local ok, err = pcall(dofile, enums_path)
    P.log(ok and "enums.lua from the PC game loaded" or ("enums.lua failed: " .. tostring(err)))
end

PlayerVariant = PlayerVariant or { PLAYER = 0, COOP_BABY = 1 }

-- ---------- callbacks ----------

-- [id] = { {Mod=, Function=, Priority=, Param=}, ... }: the PC game's own layout (its scripts/main.lua),
-- since mods read and edit these lists through Isaac.GetCallbacks. An id is a ModCallbacks number or
-- any string (a mod's custom callback, raised by Isaac.RunCallback).
local callbacks = {}
P.callbacks = callbacks

-- the PC default parameter test; a list's metatable may replace it with its own __matchParams
local function default_match(a, b) return a == nil or b == nil or a == -1 or b == -1 or a == b end
local list_mt = { __matchParams = default_match }
local function list_of(id, create)
    local list = callbacks[id]
    if not list and create then list = setmetatable({}, list_mt); callbacks[id] = list end
    return list
end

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
    if id == nil then error("AddCallback: the callback id is nil", 2) end
    if type(id) == "number" and not RAISED[id] and not P.missing["callback " .. id] then
        P.missing["callback " .. id] = true
        if NEVER[id] then
            P.log(string.format("callback %d never fires here (%s registered it): %s", id, mod and mod.Name or "?", NEVER[id]))
        else
            P.log(string.format("not on the Android port yet: callback %d (%s registered it; it will not fire)",
                id, mod and mod.Name or "?"))
        end
    end
    local list = list_of(id, true)
    local pr = P.adding_priority or 0
    local at = #list + 1                         -- after every callback of the same or a lower priority (PC order)
    while at > 1 and (tonumber(list[at - 1].Priority) or 0) > pr do at = at - 1 end
    table.insert(list, at, { Mod = mod, Function = fn, Param = param == nil and -1 or param, Priority = pr })
    if type(id) == "number" then refresh_wants(id) end
end

function Isaac.AddPriorityCallback(mod, id, priority, fn, param)
    P.adding_priority = tonumber(priority) or 0
    local ok, err = pcall(Isaac.AddCallback, mod, id, fn, param)
    P.adding_priority = nil
    if not ok then error(err, 2) end
end

function Isaac.RemoveCallback(mod, id, fn)
    local list = callbacks[id]
    if not list then return end
    for i = #list, 1, -1 do
        if list[i].Function == fn and (mod == nil or list[i].Mod == mod) then table.remove(list, i) end
    end
    if type(id) == "number" then refresh_wants(id) end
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

-- the same error from a per-frame callback would fill the log: each distinct one is written in
-- full three times, then once per 1000 repeats with its count
local seen_errors = {}
local REPEAT_FULL, REPEAT_EVERY = 3, 1000
local function report(entry, id, err)
    local name = type(entry.Mod) == "table" and entry.Mod.Name or "?"
    id = tostring(id)
    local msg = string.format("[%s] callback %s: %s", name, id, tostring(err))
    local key = string.format("[%s] %s %s", name, id, short(err))
    local n = (seen_errors[key] or 0) + 1
    seen_errors[key] = n
    if n <= REPEAT_FULL then
        P.log(msg)
        if n == REPEAT_FULL then P.log(string.format("[%s] callback %s: this error repeats; logging it once per %d from now", name, id, REPEAT_EVERY)) end
    elseif n % REPEAT_EVERY == 0 then
        P.log(string.format("[%s] callback %s: repeated %d times: %s", name, id, n, short(err)))
    end
    local e = P.errors
    e[#e + 1] = { text = string.format("[%s] %s", name, short(err)), until_frame = (P.render_frames or 0) + 600 }
    if #e > 6 then table.remove(e, 1) end
end

-- run every handler of id whose param matches; the first non-nil return ends it (vanilla behaviour)
local function run(id, match, ...)
    local list = callbacks[id]
    if not list then return nil end
    local mt = getmetatable(list)
    local matches = type(mt) == "table" and mt.__matchParams or default_match
    for i = 1, #list do
        local c = list[i]
        if c and type(c.Function) == "function" and matches(match, c.Param) then
            local ok, r = xpcall(c.Function, on_error, c.Mod, ...)
            if not ok then report(c, id, r)
            elseif r ~= nil then return r end
        end
    end
    return nil
end
P.run = run
Isaac.RunCallback = function(id, ...) return run(id, nil, ...) end
Isaac.RunCallbackWithParam = function(id, param, ...) return run(id, param, ...) end
-- the live list (mods sort it, set its metatable, add to it); an empty table when none and not asked to create
function Isaac.GetCallbacks(id, create) return list_of(id, create) or {} end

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
    for k in pairs(P.item_rngs) do P.item_rngs[k] = nil end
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
    if started then
        for c = 0, 31 do api.set_controls(c, 1) end          -- a run quit with a mod's menu open leaves no frozen player
        run(15, nil, continued)
    end
end

-- what is left of an entity once it is gone: the fields a REMOVE callback reads
local Gone = {}
local gone_mt = { __index = function(t, k)
    if Gone[k] then return Gone[k] end
    return P.missing_fn("Entity:" .. tostring(k) .. " (on an entity already removed)")
end }
P.pc_class("Entity", gone_mt)   -- PC mods read getmetatable(e).__type on it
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
    if P.before_render then P.before_render() end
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
    local pr = P.probe
    if pr and P.render_frames % 600 == 0 and (P.probe_lines or 0) < 12 then
        P.probe_lines = (P.probe_lines or 0) + 1
        P.log(string.format("draw probe, frame %d: %d sprite renders, %d on sprites that never loaded, %d font draws, %d skipped (font not loaded)",
            P.render_frames, pr.sprite, pr.dead_sprite, pr.font, pr.dead_font))
        pr.sprite, pr.dead_sprite, pr.font, pr.dead_font = 0, 0, 0, 0
        local n = 0
        for path, rec in pairs(pr.by_path) do
            if n < 12 and (path:find("minimap", 1, true) or path:find("modconfig", 1, true)) then
                n = n + 1
                P.log(string.format("  rendered %s: %d, last at %.0f,%.0f anim '%s'", path, rec.n, rec.x, rec.y, rec.anim))
            end
            rec.n = 0
        end
    end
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

-- a mod installed with the port's ADD MOD lives in <port>/mods/<id>/ with its resources (served
-- by usermods.c) and its main.lua; mods.txt there lists them, "<id> on|off", strongest first.
-- The ones turned on are run after luamods/, unless a luamods folder of the same name ran already.
local function installed_mods()
    local mods_dir = P.dir:gsub("/luamods$", "") .. "/mods"
    local list = __port_readfile(mods_dir .. "/mods.txt")
    local out = {}
    if not list then return out, mods_dir end
    for line in list:gmatch("[^\r\n]+") do
        local id, state = line:match("^%s*(.-)%s+(%a+)%s*$")
        if id and state == "on" then out[#out + 1] = id end
    end
    return out, mods_dir
end

local function run_mod(root, folder)
    roots[#roots + 1] = root
    set_path()
    current_root, current_folder = root, folder
    local chunk, err = loadfile(root .. "/main.lua")
    local ok = chunk ~= nil
    if ok then ok, err = xpcall(chunk, on_error) end
    current_root, current_folder = nil, nil
    if ok then
        P.log("mod loaded: " .. folder)
    else
        P.log("mod FAILED: " .. folder .. ": " .. tostring(err))
        P.errors[#P.errors + 1] = { text = short(err), until_frame = 900 }
    end
    return ok
end

function P.Start()
    local folders = __port_listdir(P.dir)
    table.sort(folders)
    local loaded, failed = 0, 0
    local ran = {}
    for _, folder in ipairs(folders) do
        local root = P.dir .. "/" .. folder
        if folder ~= "data" and __port_exists(root .. "/main.lua") and not __port_exists(root .. "/disable.it") then
            ran[folder:lower()] = true
            if run_mod(root, folder) then loaded = loaded + 1 else failed = failed + 1 end
        end
    end
    local ids, mods_dir = installed_mods()
    for _, id in ipairs(ids) do
        local root = mods_dir .. "/" .. id
        if not ran[id:lower()] and __port_exists(root .. "/main.lua") then
            ran[id:lower()] = true
            if run_mod(root, id) then loaded = loaded + 1 else failed = failed + 1 end
        end
    end
    P.mods_loaded = loaded
    P.banner = string.format("Lua: %d mod(s) loaded%s", loaded, failed > 0 and string.format(", %d failed (luamods/lua-log.txt)", failed) or "")
    P.log(P.banner)
end
