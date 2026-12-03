-- ipport lua layer: Game, Level, Room, Isaac, Input, Font, Sprite.

local ffi = require("ffi")
local P = __PORT
local api = P.api
local Vector_t = P.Vector_t

local GAME_FRAME = 0x1af34c         -- statsplus.c
local GAME_STAGE = 0x0              -- eid.c
local GAME_STAGE_TYPE = 0x4
local GAME_CURSES = 0x0c
local GAME_DIFFICULTY = 0x24f9d8
local ROOM_W, ROOM_H = 0x14, 0x18   -- ffminion.c / eid.c

local function i32(p, off) return ffi.cast("int32_t *", ffi.cast("uint8_t *", p) + off)[0] end
local function u32(p, off) return ffi.cast("uint32_t *", ffi.cast("uint8_t *", p) + off)[0] end

local function api_object(name, methods)
    return setmetatable(methods, { __index = function(_, k) return P.missing_fn(name .. ":" .. tostring(k)) end })
end

-- ---------- Level / Room ----------

local Level = api_object("Level", {})
function Level:GetStage() local g = api.game(); return g ~= nil and i32(g, GAME_STAGE) or 0 end
function Level:GetStageType() local g = api.game(); return g ~= nil and i32(g, GAME_STAGE_TYPE) or 0 end
function Level:GetCurses() local g = api.game(); return g ~= nil and u32(g, GAME_CURSES) or 0 end

local Room = api_object("Room", {})
function Room:GetGridIndex(pos) return api.grid_index(pos.X, pos.Y) end
function Room:GetGridCollision(i) return api.grid_collision(i) end
function Room:GetGridCollisionAtPos(pos) return api.grid_collision(api.grid_index(pos.X, pos.Y)) end
function Room:SpawnGridEntity(i, t, v, seed, vardata) return api.grid_spawn(i, t, v or 0, seed or 0, vardata or 0) ~= 0 end
function Room:GetGridWidth() local r = api.room(); return r ~= nil and i32(r, ROOM_W) or 0 end
function Room:GetGridHeight() local r = api.room(); return r ~= nil and i32(r, ROOM_H) or 0 end
function Room:GetGridSize() return self:GetGridWidth() * self:GetGridHeight() end
function Room:WorldToScreenPosition(pos) return Isaac.WorldToScreen(pos) end

-- ---------- Game ----------

local GameObj = api_object("Game", {})
function GameObj:GetFrameCount() local g = api.game(); return g ~= nil and i32(g, GAME_FRAME) or 0 end
function GameObj:GetLevel() return Level end
function GameObj:GetRoom() return Room end
function GameObj:GetNumPlayers() return api.player_count() end
function GameObj:GetPlayer(i) return Isaac.GetPlayer(i) end
function GameObj:Spawn(t, v, pos, vel, spawner, sub, seed)
    return P.entity(api.spawn(t, v, sub or 0, pos.X, pos.Y, vel and vel.X or 0, vel and vel.Y or 0, spawner, seed or 0))
end
setmetatable(GameObj, {
    __index = function(_, k)
        if k == "Difficulty" then local g = api.game(); return g ~= nil and i32(g, GAME_DIFFICULTY) or 0 end
        return P.missing_fn("Game:" .. tostring(k))
    end,
})
function Game() return GameObj end

-- ---------- Isaac ----------

Isaac = Isaac or {}
function Isaac.GetPlayer(i) return P.entity(api.player_at(i or 0)) end
function Isaac.GetFrameCount() return P.render_frames or 0 end
function Isaac.Spawn(t, v, sub, pos, vel, spawner)
    return P.entity(api.spawn(t, v, sub or 0, pos.X, pos.Y, vel and vel.X or 0, vel and vel.Y or 0, spawner, 0))
end
function Isaac.RenderText(s, x, y, r, g, b, a) api.render_text(tostring(s), x, y, 1, 1, r or 1, g or 1, b or 1, a or 1) end
function Isaac.RenderScaledText(s, x, y, sx, sy, r, g, b, a) api.render_text(tostring(s), x, y, sx or 1, sy or 1, r or 1, g or 1, b or 1, a or 1) end
function Isaac.GetTextWidth(s) return api.text_width(tostring(s)) end
function Isaac.DebugString(s) P.log("[debug] " .. tostring(s)) end
function Isaac.ConsoleOutput(s) P.log("[console] " .. tostring(s)) end
function Isaac.WorldToScreen(pos)
    local out = ffi.new("float[2]")
    api.world_to_screen(pos.X, pos.Y, out)
    return Vector_t(out[0], out[1])
end
Isaac.WorldToRenderPosition = Isaac.WorldToScreen

function Isaac.GetRoomEntities()
    local t, n = {}, api.entity_count()
    for i = 0, n - 1 do
        local e = P.entity(api.entity_at(i))
        if e then t[#t + 1] = e end
    end
    return t
end

function Isaac.FindByType(t, v, s, _cache, _ignore_friendly)
    v, s = v or -1, s or -1
    local out, n = {}, api.entity_count()
    for i = 0, n - 1 do
        local e = P.entity(api.entity_at(i))
        if e and e.Type == t and (v == -1 or e.Variant == v) and (s == -1 or e.SubType == s) and e._exists ~= 0 then
            out[#out + 1] = e
        end
    end
    return out
end

function Isaac.CountEntities(spawner, t, v, s)
    local c = 0
    for _, e in ipairs(Isaac.FindByType(t, v, s)) do
        if spawner == nil or (e.SpawnerEntity and spawner and P.addr(e.SpawnerEntity) == P.addr(spawner)) then c = c + 1 end
    end
    return c
end

function Isaac.FindInRadius(pos, radius, _partitions)
    local out, r2 = {}, radius * radius
    for _, e in ipairs(Isaac.GetRoomEntities()) do
        local p = e._pos
        local dx, dy = p.X - pos.X, p.Y - pos.Y
        if dx * dx + dy * dy <= r2 then out[#out + 1] = e end
    end
    return out
end

function Isaac.GetItemIdByName(_) return P.missing_fn("Isaac.GetItemIdByName")() or -1 end
function Isaac.GetPlayerTypeByName(_) return P.missing_fn("Isaac.GetPlayerTypeByName")() or -1 end
function Isaac.GetCardIdByName(_) return P.missing_fn("Isaac.GetCardIdByName")() or -1 end
function Isaac.GetTrinketIdByName(_) return P.missing_fn("Isaac.GetTrinketIdByName")() or -1 end
function Isaac.GetEntityTypeByName(_) return P.missing_fn("Isaac.GetEntityTypeByName")() or 0 end
function Isaac.GetEntityVariantByName(_) return P.missing_fn("Isaac.GetEntityVariantByName")() or -1 end
function Isaac.ExecuteCommand(_) return P.missing_fn("Isaac.ExecuteCommand")() or "" end
setmetatable(Isaac, { __index = function(_, k) return P.missing_fn("Isaac." .. tostring(k)) end })

-- ---------- Input ----------

Input = api_object("Input", {})
function Input.IsActionPressed(action, controller) return api.action(action, controller or 0, 0) ~= 0 end
function Input.IsActionTriggered(action, controller) return api.action(action, controller or 0, 1) ~= 0 end
-- Keyboard keys (Keyboard.*, GLFW codes, all >= 32) read the game's own keyboard state;
-- the controller index does not matter for them, as on PC where the keyboard is one device.
-- Gamepad buttons by number are not on the port yet.
local function key(button, which, name)
    if type(button) == "number" and button >= 32 then return api.key_state(button, which) ~= 0 end
    P.missing_fn(name .. " (gamepad buttons)")()
    return false
end
function Input.IsButtonPressed(button, _controller) return key(button, 0, "Input.IsButtonPressed") end
function Input.IsButtonTriggered(button, _controller) return key(button, 1, "Input.IsButtonTriggered") end

-- ---------- Font ----------

local FontMethods = {}
local font_mt = { __index = function(_, k) return FontMethods[k] or P.missing_fn("Font:" .. tostring(k)) end }
function FontMethods:Load(path) self.loaded = api.font_load(self.ptr, path) ~= 0; return self.loaded end
function FontMethods:IsLoaded() return self.loaded end
function FontMethods:GetStringWidth(s) return api.font_width(self.ptr, tostring(s)) end
function FontMethods:GetStringWidthUTF8(s) return api.font_width(self.ptr, tostring(s)) end
function FontMethods:DrawString(s, x, y, kc, box, centre)
    if not self.loaded then return end
    kc = kc or KColor.White
    api.font_draw(self.ptr, tostring(s), x, y, 1, 1, kc.Red, kc.Green, kc.Blue, kc.Alpha, box or 0, centre and 1 or 0)
end
function FontMethods:DrawStringScaled(s, x, y, sx, sy, kc, box, centre)
    if not self.loaded then return end
    kc = kc or KColor.White
    api.font_draw(self.ptr, tostring(s), x, y, sx or 1, sy or 1, kc.Red, kc.Green, kc.Blue, kc.Alpha, box or 0, centre and 1 or 0)
end
FontMethods.DrawStringUTF8 = FontMethods.DrawString
FontMethods.DrawStringScaledUTF8 = FontMethods.DrawStringScaled
function Font(path)                     -- the buffer lives as long as the VM (fonts are few)
    local f = setmetatable({ ptr = api.font_new(), loaded = false }, font_mt)
    if path then f:Load(path) end
    return f
end

-- ---------- Sprite ----------

local SPRITE_SCALE = 0xdc           -- eid.c: two floats
local SPRITE_COLOR = 0xe8
local SPRITE_LOADED = 0x149

local SpriteMethods = {}
local sprite_mt = {
    __index = function(s, k)
        if k == "Scale" then
            local f = ffi.cast("float *", ffi.cast("uint8_t *", s.ptr) + SPRITE_SCALE)
            return Vector_t(f[0], f[1])
        end
        return SpriteMethods[k] or P.missing_fn("Sprite:" .. tostring(k))
    end,
    __newindex = function(s, k, v)
        if k == "Scale" then
            local f = ffi.cast("float *", ffi.cast("uint8_t *", s.ptr) + SPRITE_SCALE)
            f[0], f[1] = v.X, v.Y
            return
        end
        if k == "Color" then return P.missing_fn("Sprite.Color (write)")() end
        rawset(s, k, v)
    end,
}
function SpriteMethods:Load(path, graphics) api.sprite_load(self.ptr, path, (graphics == nil or graphics) and 1 or 0) end
function SpriteMethods:IsLoaded() return ffi.cast("uint8_t *", self.ptr)[SPRITE_LOADED] ~= 0 end
function SpriteMethods:Play(name, force) api.sprite_play(self.ptr, name, force and 1 or 0) end
function SpriteMethods:SetFrame(name, frame)
    if frame == nil then return P.missing_fn("Sprite:SetFrame(frame)")() end
    api.sprite_set_frame(self.ptr, name, frame)
end
function SpriteMethods:Update() api.sprite_update(self.ptr) end
function SpriteMethods:Render(pos, _tl, _br) api.sprite_render(self.ptr, pos.X, pos.Y) end
function SpriteMethods:ReplaceSpritesheet(layer, path) api.sprite_replace(self.ptr, layer, path) end
function SpriteMethods:LoadGraphics() api.sprite_graphics(self.ptr) end
function Sprite()
    return setmetatable({ ptr = api.sprite_new() }, sprite_mt)
end
function P.sprite_at(ptr) return setmetatable({ ptr = ptr }, sprite_mt) end

-- ---------- the floor's rooms (offsets and calls from spawner_teleport.c, spawner.c) ----------

local GAME_ROOMS, DESC_BYTES = 0x18, 0x100
local GAME_ROOM_COUNT, GAME_START_INDEX = 0x21510, 0x21514
local GAME_ROOM_PTR, GAME_ROOM_INDEX, GAME_LAST_INDEX, GAME_DIMENSION, GAME_LEAVE_DOOR = 0x21550, 0x21558, 0x2155c, 0x21560, 0x2156c
local GAME_PLAYERS = 0x25c40
local DESC_GRID, DESC_SAFE, DESC_DIMENSION, DESC_CONFIG, DESC_DOORS, DESC_FLAGS = 0x0, 0x4, 0xc, 0x10, 0x20, 0x50
local CFG_TYPE, CFG_SUBTYPE, CFG_SHAPE = 0x8, 0x10, 0x5c
local FN_CHANGE_ROOM, FN_PLAYER_AT, FN_ROOM_CENTRE = 0x88f8cc, 0x4da574, 0x59e2ac
local ANIM_TELEPORT = 3

local function gp(off) local g = api.game(); return g ~= nil and ffi.cast("uint8_t *", g) + off or nil end
local function ptr_at(p) return ffi.cast("uint8_t **", p)[0] end

-- the descriptor of a list index; the rooms off the map (negative ids) follow the list at 0x1fa (GetRoomByIdx)
local function desc_at(idx)
    local base = gp(GAME_ROOMS)
    if base == nil then return nil end
    local list = idx >= 0 and idx or 0x1fa - idx
    return base + list * DESC_BYTES
end

local RoomConfig = {}
local cfg_mt = { __index = function(t, k)
    local c = rawget(t, "_p")
    if k == "Type" then return ffi.cast("int32_t *", c + CFG_TYPE)[0]
    elseif k == "Subtype" then return ffi.cast("int32_t *", c + CFG_SUBTYPE)[0]
    elseif k == "Shape" then return ffi.cast("int32_t *", c + CFG_SHAPE)[0] end
    return P.missing_fn("RoomConfig." .. tostring(k))()
end }

local desc_mt = { __index = function(t, k)
    local d = rawget(t, "_p")
    if k == "GridIndex" then return ffi.cast("int32_t *", d + DESC_GRID)[0]
    elseif k == "SafeGridIndex" then return ffi.cast("int32_t *", d + DESC_SAFE)[0]
    elseif k == "ListIndex" then return rawget(t, "_list")
    elseif k == "Flags" then return ffi.cast("uint32_t *", d + DESC_FLAGS)[0]
    elseif k == "Clear" then return bit.band(ffi.cast("uint32_t *", d + DESC_FLAGS)[0], 1) ~= 0
    elseif k == "Data" then
        local c = ptr_at(d + DESC_CONFIG)
        return c ~= nil and setmetatable({ _p = c }, cfg_mt) or nil
    end
    return P.missing_fn("RoomDescriptor." .. tostring(k))()
end, __newindex = function(t, k, v)
    local d = rawget(t, "_p")
    if k == "Flags" then ffi.cast("uint32_t *", d + DESC_FLAGS)[0] = v
    else P.missing_fn("RoomDescriptor." .. tostring(k) .. " (write)")() end
end }

local function descriptor(idx, list)
    local d = desc_at(idx)
    return d ~= nil and setmetatable({ _p = d, _list = list }, desc_mt) or nil
end

function Level:GetCurrentRoomIndex() local p = gp(GAME_ROOM_INDEX); return p ~= nil and ffi.cast("int32_t *", p)[0] or 0 end
function Level:GetPreviousRoomIndex() local p = gp(GAME_LAST_INDEX); return p ~= nil and ffi.cast("int32_t *", p)[0] or 0 end
function Level:GetStartingRoomIndex() local p = gp(GAME_START_INDEX); return p ~= nil and ffi.cast("int32_t *", p)[0] or 0 end
function Level:GetCurrentRoomDesc()
    local room = api.room()
    if room == nil then return nil end
    local d = ptr_at(ffi.cast("uint8_t *", room) + 8)
    if d == nil then return nil end
    local base = gp(GAME_ROOMS)
    local list = math.floor(tonumber(ffi.cast("intptr_t", d) - ffi.cast("intptr_t", base)) / DESC_BYTES)
    return setmetatable({ _p = d, _list = list }, desc_mt)
end
function Level:GetRoomByIdx(idx) return descriptor(idx, idx >= 0 and idx or nil) end
function Level:GetRooms()
    local p = gp(GAME_ROOM_COUNT)
    local n = p ~= nil and ffi.cast("int32_t *", p)[0] or 0
    local list = { Size = n }
    function list:Get(i) if i >= 0 and i < n then return descriptor(i, i) end end
    return list
end
-- the console's / the spawner's room change: the teleport animation (spawner_teleport.c change_room)
local function change_room(idx, dim)
    local g = api.game()
    if g == nil then return end
    local gb = ffi.cast("uint8_t *", g)
    local player = P.fn(FN_PLAYER_AT, "void *(*)(void *, int)")(gb + GAME_PLAYERS, 0)
    ffi.cast("int32_t *", gb + GAME_LEAVE_DOOR)[0] = -1
    if dim == nil or dim < 0 then dim = ffi.cast("int32_t *", gb + GAME_DIMENSION)[0] end
    P.fn(FN_CHANGE_ROOM, "void (*)(void *, int, int, int, void *, int)")(g, idx, -1, ANIM_TELEPORT, player, dim)
end
function Level:ChangeRoom(idx, dim) change_room(idx, dim) end
function GameObj:ChangeRoom(idx, dim) change_room(idx, dim) end

function Room:GetType()
    local d = Level:GetCurrentRoomDesc(); local c = d and d.Data
    return c and c.Type or 0
end
function Room:GetRoomShape()
    local d = Level:GetCurrentRoomDesc(); local c = d and d.Data
    return c and c.Shape or 1
end
function Room:IsClear() local d = Level:GetCurrentRoomDesc(); return d ~= nil and d.Clear end
function Room:GetCenterPos()
    local r = api.room()
    if r == nil then return Vector(0, 0) end
    local v = P.fn(FN_ROOM_CENTRE, "struct { float x, y; } (*)(void *)")(r)
    return Vector(v.x, v.y)
end

-- ---------- sound and music (audio.c, ffsound.c, mods.c) ----------

local MGR_SFX, MGR_MUSIC, MUSIC_NOW = 0x55ea0, 0x55a60, 0x3c8
local FN_SFX_PLAY, FN_SFX_STOP, FN_PLAY_MUSIC = 0x7f06cc, 0x7f0c5c, 0x7613c0

local function mgr(off) local m = api.manager(); return m ~= nil and ffi.cast("uint8_t *", m) + off or nil end

local sfx = api_object("SFXManager", {})
-- PC: Play(id, volume = 1, frameDelay = 2, loop = false, pitch = 1, pan = 0)
function sfx:Play(id, volume, delay, loop, pitch, pan)
    local m = mgr(MGR_SFX)
    if m == nil or type(id) ~= "number" then return end
    P.fn(FN_SFX_PLAY, "void (*)(void *, int, int, int, float, float, float)")(
        m, id, delay or 2, loop and 1 or 0, volume or 1, pitch or 1, pan or 0)
end
function sfx:Stop(id)
    local m = mgr(MGR_SFX)
    if m ~= nil then P.fn(FN_SFX_STOP, "void (*)(void *, int)")(m, id) end
end
function SFXManager() return sfx end

local music = api_object("MusicManager", {})
function music:Play(id, _volume)
    local m = mgr(MGR_MUSIC)
    if m ~= nil then P.fn(FN_PLAY_MUSIC, "void (*)(void *, int)")(m, id) end
end
function music:Crossfade(id, _rate) music:Play(id) end
function music:GetCurrentMusicID()
    local m = mgr(MGR_MUSIC)
    return m ~= nil and ffi.cast("int32_t *", m + MUSIC_NOW)[0] or 0
end
function MusicManager() return music end

-- ---------- the managers the port does not have yet ----------

local config, pool = P.stub_object("ItemConfig"), P.stub_object("ItemPool")
function Isaac.GetItemConfig() return config end
function GameObj:GetItemPool() return pool end
function GameObj:GetHUD() return P.stub_object("HUD") end
function GameObj:GetSeeds() return P.stub_object("Seeds") end
