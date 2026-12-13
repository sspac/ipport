-- ipport lua layer: Game, Level, Room, Isaac, Input, Font, Sprite.

local ffi = require("ffi")
local P = __PORT
local api = P.api
local Vector_t = P.Vector_t

local GAME_FRAME = 0x1af34c         -- statsplus.c
local GAME_STAGE = 0x0              -- eid.c
local GAME_STAGE_TYPE = 0x4
local GAME_DIFFICULTY = 0x24f9d8
local ROOM_W, ROOM_H = 0x14, 0x18   -- ffminion.c / eid.c

local function i32(p, off) return ffi.cast("int32_t *", ffi.cast("uint8_t *", p) + off)[0] end
local function u32(p, off) return ffi.cast("uint32_t *", ffi.cast("uint8_t *", p) + off)[0] end

-- a singleton (Level, Room, HUD...): its methods are the object's own fields; the metatable answers the
-- rest with a logged stub and, as on PC, carries __type and lets mt.<Method> read the methods
-- P.api_objs[name]: the method table of each API object, so a later script (31_*.lua ...) can add methods to it
P.api_objs = P.api_objs or {}
local function api_object(name, methods)
    P.api_objs[name] = methods
    local mt = { __index = function(_, k) return P.missing_fn(name .. ":" .. tostring(k)) end }
    P.pc_class(name, mt, methods)
    return setmetatable(methods, mt)
end

-- ---------- Level / Room ----------

local Level = api_object("Level", {})
P.pc_class_global("Level", getmetatable(Level))
function Level:GetStage() local g = api.game(); return g ~= nil and i32(g, GAME_STAGE) or 0 end
function Level:GetStageType() local g = api.game(); return g ~= nil and i32(g, GAME_STAGE_TYPE) or 0 end
-- the game's getter 0x6d02c4 (Level = Game): it folds in the curses a seed effect forces on or off (eid.c)
function Level:GetCurses() local g = api.game(); return g ~= nil and P.fn(0x6d02c4, "unsigned (*)(void *)")(g) or 0 end

local Room = api_object("Room", {})
P.pc_class_global("Room", getmetatable(Room))
function Room:GetGridIndex(pos) return api.grid_index(pos.X, pos.Y) end
function Room:GetGridCollision(i) return api.grid_collision(i) end
function Room:GetGridCollisionAtPos(pos) return api.grid_collision(api.grid_index(pos.X, pos.Y)) end
function Room:SpawnGridEntity(i, t, v, seed, vardata) return api.grid_spawn(i, t, v or 0, seed or 0, vardata or 0) ~= 0 end
-- Room::GetFrameCount 0x5b3520: [0xac3b90]+0x1af34c minus room+0x191c (the frame the room was entered)
function Room:GetFrameCount() local r = api.room(); return r ~= nil and P.fn(0x5b3520, "int (*)(void *)")(r) or 0 end
-- the room's boss: room + 0x21e0, read by 50 places, compared with boss ids (bossbars.c ROOM_BOSS_ID)
function Room:GetBossID() local r = api.room(); return r ~= nil and i32(r, 0x21e0) or 0 end
function Room:GetGridWidth() local r = api.room(); return r ~= nil and i32(r, ROOM_W) or 0 end
function Room:GetGridHeight() local r = api.room(); return r ~= nil and i32(r, ROOM_H) or 0 end
function Room:GetGridSize() return self:GetGridWidth() * self:GetGridHeight() end
function Room:WorldToScreenPosition(pos) return Isaac.WorldToScreen(pos) end

-- ---------- Game ----------

local GameObj = api_object("Game", {})
function GameObj:GetFrameCount() local g = api.game(); return g ~= nil and i32(g, GAME_FRAME) or 0 end
function GameObj:GetLevel() return Level end
-- Game::IsPaused 0x88f6a4 (13 callers): the pause menu, a room transition, the big-book animation,
-- a cutscene; true as on PC
function GameObj:IsPaused() local g = api.game(); return g ~= nil and P.fn(0x88f6a4, "uint8_t (*)(void *)")(g) ~= 0 end
-- Game::IsGreedMode 0x88c994: Difficulty (Game + 0x24f9d8) & ~1 == 2 (greed, greedier)
function GameObj:IsGreedMode()
    local g = api.game()
    return g ~= nil and P.fn(0x88c994, "bool (*)(void *)")(g) or false
end
-- Level::GetAbsoluteStage 0x6dd964 (measured 2026-12-04): outside greed mode the stage; in greed
-- mode 0x6dd948 maps stage s < 5 to 2s - 1 and 5 to 10, as PC documents it
function Level:GetAbsoluteStage()
    local g = api.game()
    return g ~= nil and P.fn(0x6dd964, "int (*)(void *)")(g) or 0
end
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
-- the PC game sets this global in Repentance; the iOS game is Repentance (not Repentance+)
REPENTANCE = true
function Isaac.GetPlayer(i) return P.entity(api.player_at(i or 0)) end
-- the run's challenge: Game + 0x1cf438, read by 167 places in the image (0x4ecca4: `cmp w8, #0x1e`
-- after a cbz on it), the same field mods.c and eid_craft.c use
local GAME_CHALLENGE = 0x1cf438
function Isaac.GetChallenge() local g = api.game(); return g ~= nil and i32(g, GAME_CHALLENGE) or 0 end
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
-- the world -> screen map is an offset and a scale (no rotation): the inverse comes from three samples
local function screen_map()
    local o, x, y = Isaac.WorldToScreen(Vector_t(0, 0)), Isaac.WorldToScreen(Vector_t(1, 0)), Isaac.WorldToScreen(Vector_t(0, 1))
    return o, x.X - o.X, y.Y - o.Y
end
function Isaac.ScreenToWorld(pos)
    local o, sx, sy = screen_map()
    return Vector_t(sx ~= 0 and (pos.X - o.X) / sx or 0, sy ~= 0 and (pos.Y - o.Y) / sy or 0)
end
function Isaac.WorldToScreenDistance(v)
    local _, sx, sy = screen_map()
    return Vector_t(v.X * sx, v.Y * sy)
end
function Isaac.ScreenToWorldDistance(v)
    local _, sx, sy = screen_map()
    return Vector_t(sx ~= 0 and v.X / sx or 0, sy ~= 0 and v.Y / sy or 0)
end
function Isaac.GetTime() return math.floor(os.clock() * 1000) end
function Isaac.CountEnemies()
    local n = 0
    for _, e in ipairs(Isaac.GetRoomEntities()) do if e:IsEnemy() and e:IsActiveEnemy(false) then n = n + 1 end end
    return n
end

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

-- the render units mods draw in: the canvas (480 wide, wider on a wide screen), as the game's own layout asks
local screen_buf = ffi.new("float[2]")
function Isaac.GetScreenWidth() api.screen_size(screen_buf); return screen_buf[0] end
function Isaac.GetScreenHeight() api.screen_size(screen_buf); return screen_buf[1] end
function Isaac.GetPlayerTypeByName(_) return P.missing_fn("Isaac.GetPlayerTypeByName")() or -1 end
function Isaac.ExecuteCommand(_) return P.missing_fn("Isaac.ExecuteCommand")() or "" end
setmetatable(Isaac, { __index = function(_, k) return P.missing_fn("Isaac." .. tostring(k)) end })

-- ---------- Input ----------

Input = api_object("Input", {})
function Input.IsActionPressed(action, controller) return api.action(action, controller or 0, 0) ~= 0 end
function Input.IsActionTriggered(action, controller) return api.action(action, controller or 0, 1) ~= 0 end
-- Keyboard keys (Keyboard.*, GLFW codes, all >= 32) read the game's own keyboard state;
-- the controller index does not matter for them, as on PC where the keyboard is one device.
-- Pad buttons (Controller.*, 0..15) ask the game's own device: the input manager 0xac5528 finds it
-- by index (0x8b5d18, NULL when there is none) and its vtable answers IsButtonPressed (+0x30) and
-- IsButtonTriggered (+0x38), the calls the action queries 0x8b64f8/0x8b6600 make through +0x48. The
-- game's pad codes are the PC Controller values (pad.c button_code_bit: A 4, LB 8, RB 11, Back 14,
-- Start 15).
local INPUT_MANAGER = 0xac5528
local DEVICE_PRESSED, DEVICE_TRIGGERED = 0x30, 0x38
local function pad_button(button, controller, slot)
    local base = api.base()
    if base == nil then return false end
    local dev = P.fn(0x8b5d18, "void *(*)(void *, int)")(ffi.cast("uint8_t *", base) + INPUT_MANAGER, controller or 0)
    if dev == nil then return false end
    local vt = ffi.cast("void **", ffi.cast("void ***", dev)[0])
    return ffi.cast("uint8_t (*)(void *, int)", vt[slot / 8])(dev, button) ~= 0
end
local function key(button, controller, which)
    button = tonumber(button) or -1
    if button >= 32 then return api.key_state(button, which) ~= 0 end
    if button < 0 then return false end
    return pad_button(button, controller, which == 0 and DEVICE_PRESSED or DEVICE_TRIGGERED)
end
-- the PC Controller enum (scripts/enums.lua); these are the game's own pad codes
if Controller == nil then
    Controller = {
        DPAD_LEFT = 0, DPAD_RIGHT = 1, DPAD_UP = 2, DPAD_DOWN = 3,
        BUTTON_A = 4, BUTTON_B = 5, BUTTON_X = 6, BUTTON_Y = 7,
        BUMPER_LEFT = 8, TRIGGER_LEFT = 9, STICK_LEFT = 10,
        BUMPER_RIGHT = 11, TRIGGER_RIGHT = 12, STICK_RIGHT = 13,
        BUTTON_BACK = 14, BUTTON_START = 15,
    }
end
function Input.IsButtonPressed(button, controller) return key(button, controller, 0) end
function Input.IsButtonTriggered(button, controller) return key(button, controller, 1) end

-- ---------- Font ----------

local FontMethods = {}
local font_mt = { __index = function(_, k) return FontMethods[k] or P.missing_fn("Font:" .. tostring(k)) end }
P.pc_class("Font", font_mt, FontMethods)
P.api_objs.Font = FontMethods
-- The image's own font files (strings in the image). PC names them in lower case ("font/teammeatfont10.fnt") and the
-- iOS file system does not care; a mod's path is retried with the image's spelling when the first try loads nothing.
local IMAGE_FONTS = {
    "TeamMeatFontExtended16Bold", "TeamMeatFontExtended12", "TeamMeatFontExtended10", "TeamMeatFont10", "TeamMeatFont12",
    "TeamMeatFont16Bold", "TeamMeatFont20Bold", "PFTempestaSevenCondensed", "MPlus_12b", "MPlus_10r", "UpheavalExtended",
    "Upheaval", "UpheavalMini", "LuaMiniOutlined", "KR_Font14", "KR_Font12", "KR_MeatFont14", "terminus", "terminus8", "droid",
}
local image_font = {}
for _, n in ipairs(IMAGE_FONTS) do image_font[n:lower()] = n end
-- the draw probe: what the mods draw, counted and summed up in lua-log.txt every 600 frames (40_mods.lua P.Render)
local probe = { sprite = 0, dead_sprite = 0, font = 0, dead_font = 0, seen = {}, distinct = 0, by_path = {} }
P.probe = probe
function FontMethods:Load(path)
    path = tostring(path)
    self.loaded = api.font_load(self.ptr, path) ~= 0
    if not self.loaded then
        local dir, base = path:match("^(.-)([^/]*)%.fnt$")
        local canon = base and image_font[base:lower()]
        if canon and canon ~= base then
            self.loaded = api.font_load(self.ptr, dir .. canon .. ".fnt") ~= 0
        end
    end
    if not self.loaded then P.log_once("font:" .. path, "Font:Load could not load " .. path .. " (text drawn with it stays invisible)") end
    return self.loaded
end
function FontMethods:IsLoaded() return self.loaded end
function FontMethods:GetStringWidth(s) return api.font_width(self.ptr, tostring(s)) end
function FontMethods:GetStringWidthUTF8(s) return api.font_width(self.ptr, tostring(s)) end
function FontMethods:DrawString(s, x, y, kc, box, centre)
    if not self.loaded then probe.dead_font = probe.dead_font + 1 return end
    probe.font = probe.font + 1
    kc = kc or KColor.White
    api.font_draw(self.ptr, tostring(s), x, y, 1, 1, kc.Red, kc.Green, kc.Blue, kc.Alpha, box or 0, centre and 1 or 0)
end
function FontMethods:DrawStringScaled(s, x, y, sx, sy, kc, box, centre)
    if not self.loaded then probe.dead_font = probe.dead_font + 1 return end
    probe.font = probe.font + 1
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
        if k == "Color" then return P.color_from_mem(ffi.cast("float *", ffi.cast("uint8_t *", s.ptr) + SPRITE_COLOR)) end
        return SpriteMethods[k] or P.missing_fn("Sprite:" .. tostring(k))
    end,
    __newindex = function(s, k, v)
        if k == "Scale" then
            local f = ffi.cast("float *", ffi.cast("uint8_t *", s.ptr) + SPRITE_SCALE)
            f[0], f[1] = v.X, v.Y
            return
        end
        if k == "Color" then
            P.color_to_mem(ffi.cast("float *", ffi.cast("uint8_t *", s.ptr) + SPRITE_COLOR), v)
            return
        end
        rawset(s, k, v)
    end,
}
P.pc_class("Sprite", sprite_mt, SpriteMethods)
P.api_objs.Sprite = SpriteMethods
function SpriteMethods:Load(path, graphics)
    api.sprite_load(self.ptr, path, (graphics == nil or graphics) and 1 or 0)
    local ok = ffi.cast("uint8_t *", self.ptr)[SPRITE_LOADED] ~= 0
    rawset(self, "path", tostring(path))
    local key = tostring(path) .. (ok and "+" or "-")
    if not probe.seen[key] and probe.distinct < 80 then
        probe.seen[key] = true
        probe.distinct = probe.distinct + 1
        P.log((ok and "sprite loaded: " or "sprite NOT loaded: ") .. tostring(path))
    end
end
function SpriteMethods:IsLoaded() return ffi.cast("uint8_t *", self.ptr)[SPRITE_LOADED] ~= 0 end
function SpriteMethods:Play(name, force) api.sprite_play(self.ptr, name, force and 1 or 0) end
function SpriteMethods:SetFrame(name, frame)
    if frame == nil then                               -- SetFrame(frame): the current animation
        P.fn(0x89eb6c, "void (*)(void *, int)")(self.ptr, name)
        return
    end
    api.sprite_set_frame(self.ptr, name, frame)
end
-- the main animation state is Sprite + 0x30: +0x38 its AnimationData (frame count int at +0x44),
-- +0x50 the frame (float). 0x89eb6c (sprite, frame) sets it, clamped to [0, count] (0x89d318).
local SPRITE_ANIM, SPRITE_FRAME, ANIM_FRAMES = 0x38, 0x50, 0x44
function SpriteMethods:GetFrame()
    local b = ffi.cast("uint8_t *", self.ptr)
    if ffi.cast("void **", b + SPRITE_ANIM)[0] == nil then return 0 end
    return math.floor(ffi.cast("float *", b + SPRITE_FRAME)[0])
end
function SpriteMethods:SetLastFrame()
    local b = ffi.cast("uint8_t *", self.ptr)
    local anim = ffi.cast("uint8_t **", b + SPRITE_ANIM)[0]
    if anim == nil then return end
    local count = ffi.cast("int32_t *", anim + ANIM_FRAMES)[0]
    P.fn(0x89eb6c, "void (*)(void *, int)")(self.ptr, math.max(0, count - 1))
end
-- Animation state (measured 2026-12-06, 0x89d488 advance, 0x89d524 reset, 0x89e82c Play): the main state is at
-- Sprite + 0x30, the overlay's at + 0x60. In a state: +8 the AnimationData (its name is a std::string at +0, the
-- frame count int at +0x44, the loop byte at +0x48), +0x20 the frame (float), +0x24 the "playing" byte, cleared
-- when a non-looping animation runs out.
local function anim_state(self, overlay) return ffi.cast("uint8_t *", self.ptr) + (overlay and 0x60 or 0x30) end
local function anim_name(self, overlay)
    local st = anim_state(self, overlay)
    local a = ffi.cast("uint8_t **", st + 8)[0]
    return a ~= nil and P.cxx_string(a) or ""
end
local function anim_playing(self, overlay, name)
    local st = anim_state(self, overlay)
    if st[0x24] == 0 then return false end
    return name == nil or anim_name(self, overlay) == name
end
local function anim_finished(self, overlay, name)
    local st = anim_state(self, overlay)
    local a = ffi.cast("uint8_t **", st + 8)[0]
    if a == nil or (name ~= nil and anim_name(self, overlay) ~= name) then return false end
    return st[0x24] == 0
end
function SpriteMethods:GetAnimation() return anim_name(self, false) end
function SpriteMethods:GetOverlayAnimation() return anim_name(self, true) end
function SpriteMethods:IsPlaying(name) return anim_playing(self, false, name) end
function SpriteMethods:IsOverlayPlaying(name) return anim_playing(self, true, name) end
function SpriteMethods:IsFinished(name) return anim_finished(self, false, name) end
function SpriteMethods:IsOverlayFinished(name) return anim_finished(self, true, name) end
function SpriteMethods:GetOverlayFrame()
    local st = anim_state(self, true)
    if ffi.cast("void **", st + 8)[0] == nil then return 0 end
    return math.floor(ffi.cast("float *", st + 0x20)[0])
end
function SpriteMethods:Stop() anim_state(self, false)[0x24] = 0 end
function SpriteMethods:Update() api.sprite_update(self.ptr) end
function SpriteMethods:Render(pos, _tl, _br)
    if ffi.cast("uint8_t *", self.ptr)[SPRITE_LOADED] ~= 0 then probe.sprite = probe.sprite + 1 else probe.dead_sprite = probe.dead_sprite + 1 end
    local rec = probe.by_path[rawget(self, "path") or "?"]
    if not rec then rec = { n = 0 }; probe.by_path[rawget(self, "path") or "?"] = rec end
    rec.n = rec.n + 1
    rec.x, rec.y, rec.anim = pos.X, pos.Y, self:GetAnimation()
    api.sprite_render(self.ptr, pos.X, pos.Y)
end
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
-- measured 2026-12-03: the map reveal ORs 3 / 5 into +0x48 (0x6d2df4, 0x6d2e30: PC's DisplayFlags
-- box 1 / lock 2 / icon 4); Room init 0x5c953c increments +0x4c on entry (VisitedCount)
local DESC_DISPLAY, DESC_VISITED = 0x48, 0x4c
local DESC_INT = { DisplayFlags = DESC_DISPLAY, VisitedCount = DESC_VISITED }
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
    elseif k == "Shape" then return ffi.cast("int32_t *", c + CFG_SHAPE)[0]
    -- measured in the STB parser 0x751324 (entry stride 0x80)
    elseif k == "Name" then return P.cxx_string(c + 0x18)      -- the parser (0x751324) reads the name into a std::string at +0x18
    elseif k == "StageID" then return ffi.cast("int32_t *", c)[0]  -- +0: the stage index the loader (0x750cf0) was given, also the table row
    elseif k == "Mode" then return ffi.cast("int32_t *", c + 4)[0] -- +4: 1 for the greed rooms (0x750fb0 stores the loader's mode argument)
    -- Doors: u64 at +0x40, bit = DoorSlot. 0x750b04 maps a door's (x, y) to 0..7: left (-1,3) 0, up (6,-1) 1, right (13,3) 2,
    -- down (6,7) 3, then the second row of doors of the tall / wide shapes 4..7 (left (-1,10), up (19,-1), right, down (19,7/14))
    elseif k == "Doors" then return tonumber(ffi.cast("uint64_t *", c + 0x40)[0])
    elseif k == "Variant" then return ffi.cast("int32_t *", c + 0xc)[0]
    elseif k == "Difficulty" then return c[0x30]
    elseif k == "Weight" then return ffi.cast("float *", c + 0x34)[0]
    elseif k == "Width" then return c[0x5a]
    elseif k == "Height" then return c[0x5b]
    elseif k == "Spawns" then
        -- PC shape: RoomConfig_Spawns (Size, Get(i) from 0) of RoomConfig_Spawn (X, Y, EntryCount, PickEntry(r)) of
        -- RoomConfig_Entry (Type, Variant, Subtype, Weight). Measured: spawns pointer +0x50 (stride 0x18), count u16 +0x58;
        -- a spawn: x u16 +0, y u16 +2, entries pointer +8 (12 bytes each), count byte +0x10, sum of the weights float +0x14
        local n, base = ffi.cast("uint16_t *", c + 0x58)[0], ptr_at(c + 0x50)
        local spawns = { Size = n }
        local function entry(eb, j)
            local e = eb + j * 12
            return { Type = ffi.cast("int32_t *", e)[0], Variant = ffi.cast("uint16_t *", e + 4)[0],
                     Subtype = ffi.cast("uint16_t *", e + 6)[0], Weight = ffi.cast("float *", e + 8)[0] }
        end
        function spawns:Get(i)
            if i < 0 or i >= n then return nil end
            local sp = base + i * 0x18
            local count, eb = sp[0x10], ptr_at(sp + 8)
            local spawn = { X = ffi.cast("uint16_t *", sp)[0], Y = ffi.cast("uint16_t *", sp + 2)[0], EntryCount = count }
            function spawn:PickEntry(r)
                local total, acc = ffi.cast("float *", sp + 0x14)[0], 0
                local want = (r or 0) * total
                for j = 0, count - 1 do
                    local e = entry(eb, j)
                    acc = acc + e.Weight
                    if want < acc or j == count - 1 then return e end
                end
                return nil
            end
            return spawn
        end
        return setmetatable(spawns, { __len = function() return n end })
    end
    return P.missing_fn("RoomConfig." .. tostring(k))()
end }

-- Three seeds in a row at desc +0x64 / +0x68 / +0x6c, found by the code that feeds each to an RNG (0x76f8a8): +0x68 seeds
-- the room's own spawn code (0x5c94cc, Room init); +0x6c is read where the room has just been cleared (0x5b0410, behind the
-- Clear flag test: the reward) and in the room's content setup; +0x64 by the decoration / floor-layout choices (0x5a2910, 0x59c7e4).
local DESC_SEEDS = { DecorationSeed = 0x64, SpawnSeed = 0x68, AwardSeed = 0x6c }
local desc_mt = { __index = function(t, k)
    local d = rawget(t, "_p")
    if k == "GridIndex" then return ffi.cast("int32_t *", d + DESC_GRID)[0]
    elseif k == "SafeGridIndex" then return ffi.cast("int32_t *", d + DESC_SAFE)[0]
    elseif k == "ListIndex" then return rawget(t, "_list")
    elseif k == "Flags" then return ffi.cast("uint32_t *", d + DESC_FLAGS)[0]
    elseif k == "Clear" then return bit.band(ffi.cast("uint32_t *", d + DESC_FLAGS)[0], 1) ~= 0
    elseif DESC_SEEDS[k] then return ffi.cast("uint32_t *", d + DESC_SEEDS[k])[0]
    elseif DESC_INT[k] then return ffi.cast("int32_t *", d + DESC_INT[k])[0]
    elseif k == "Data" then
        local c = ptr_at(d + DESC_CONFIG)
        return c ~= nil and setmetatable({ _p = c }, cfg_mt) or nil
    end
    return P.missing_fn("RoomDescriptor." .. tostring(k))()
end, __newindex = function(t, k, v)
    local d = rawget(t, "_p")
    if k == "Flags" then ffi.cast("uint32_t *", d + DESC_FLAGS)[0] = v
    elseif DESC_INT[k] then ffi.cast("int32_t *", d + DESC_INT[k])[0] = v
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
    local list = math.floor((P.addr(d) - P.addr(base)) / DESC_BYTES)   -- tags dropped on both sides
    return setmetatable({ _p = d, _list = list }, desc_mt)
end
-- the game's own GetRoomByIdx 0x6d4cb8 (game, gridIndex, dimension = -1 current), measured
-- 2026-12-03: a grid index (as GetCurrentRoomIndex gives) goes through the grid at Game + 0x20d18,
-- 169 per dimension; -100 is the current room, -101 the previous; off-map ids (< 0) are the rooms
-- after list index 0x1fa; anything else answers a blank descriptor in the image (never nil, as on PC)
local FN_GET_ROOM_BY_IDX = 0x6d4cb8
function Level:GetRoomByIdx(idx, dim)
    local g = api.game()
    if g == nil or type(idx) ~= "number" then return nil end
    local d = P.fn(FN_GET_ROOM_BY_IDX, "void *(*)(void *, int, int)")(g, idx, dim or -1)
    if P.isnull(d) then return nil end
    d = ffi.cast("uint8_t *", d)
    local list = math.floor((P.addr(d) - P.addr(gp(GAME_ROOMS))) / DESC_BYTES)
    return setmetatable({ _p = d, _list = (list >= 0 and list < 0x1fa) and list or nil }, desc_mt)
end
-- StartRoomTransition(idx, direction, animation, player, dimension): the game's ChangeRoom 0x88f8cc(Game, idx, direction,
-- animation, player, dimension), called the way the Emperor card does (0x544a1c, which also clears Game+0x2156c, the door
-- the player left by, first).
function GameObj:StartRoomTransition(idx, direction, animation, player, dimension)
    local g = api.game()
    if g == nil then return end
    player = player or Isaac.GetPlayer(0)
    if player == nil then return end
    ffi.cast("int32_t *", gp(0x2156c))[0] = -1
    P.fn(0x88f8cc, "void (*)(void *, int, int, int, void *, int)")(g, idx, direction or -1, animation or 0,
        ffi.cast("void *", player), dimension or -1)
end
-- Level:GetRandomRoomIndex(any, seed): no image function was found, so this is PC's documented behaviour: the grid index of
-- one of the floor's rooms in the current dimension, chosen from the seed (the same seed gives the same room). With
-- IAmErrorRoom false the error room (grid index < 0) and rooms without a config are left out.
function Level:GetRandomRoomIndex(i_am_error_room, seed)
    local g = api.game()
    local n = g ~= nil and ffi.cast("int32_t *", gp(GAME_ROOM_COUNT))[0] or 0
    local dim = g ~= nil and ffi.cast("int32_t *", gp(0x21560))[0] or 0
    local pool = {}
    for i = 0, n - 1 do
        local d = ffi.cast("uint8_t *", gp(GAME_ROOMS)) + i * DESC_BYTES
        if ffi.cast("int32_t *", d + DESC_DIMENSION)[0] == dim and (i_am_error_room or ffi.cast("int32_t *", d + DESC_GRID)[0] >= 0)
           and ptr_at(d + DESC_CONFIG) ~= nil then
            pool[#pool + 1] = ffi.cast("int32_t *", d + DESC_GRID)[0]
        end
    end
    if #pool == 0 then return -1 end
    local x = bit.tobit((seed or 0) * 1103515245 + 12345)
    x = bit.bxor(x, bit.rshift(x, 15))
    return pool[(bit.band(x, 0x7fffffff) % #pool) + 1]
end
function Level:GetRooms()
    local p = gp(GAME_ROOM_COUNT)
    local n = p ~= nil and ffi.cast("int32_t *", p)[0] or 0
    local list = { Size = n }
    function list:Get(i) if i >= 0 and i < n then return descriptor(i, i) end end
    -- PC's RoomList answers # with its size; MinimapAPI loops "for i = 0, #rooms - 1" (the map stayed empty)
    return setmetatable(list, { __len = function() return n end })
end
function Level:GetRoomCount() local p = gp(GAME_ROOM_COUNT); return p ~= nil and ffi.cast("int32_t *", p)[0] or 0 end
function Level:GetCurrentRoom() return GameObj:GetRoom() end
-- StageType 4 and 5 are the Repentance alternate floors (Downpour/Dross..., Mines/Ashpit..., Mausoleum/Gehenna)
function Level:IsAltStage() return self:GetStageType() >= 4 end
function GameObj:GetNearestPlayer(pos)
    local best, bd
    for i = 0, self:GetNumPlayers() - 1 do
        local p = Isaac.GetPlayer(i)
        if p then
            local d = (p.Position - pos):LengthSquared()
            if bd == nil or d < bd then best, bd = p, d end
        end
    end
    return best
end
function GameObj:GetRandomPlayer(pos, rng)
    local n = self:GetNumPlayers()
    if n <= 0 then return nil end
    return Isaac.GetPlayer(math.random(0, n - 1))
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
-- ---------- grid entities (measured 2026-12-03) ----------
-- Room + 0x30: GridEntity *[447]. A grid entity (base ctor 0x6b7310, factory 0x6b85bc, init from a
-- descriptor 0x6b7450): +0 vtable, +8 the 0x20-byte GridEntityDesc (Type, Variant, State,
-- SpawnCount, SpawnSeed, VarData, Initialized byte, VariableSeed), +0x28 grid index, +0x30 RNG,
-- +0x40 CollisionClass (Room's GetGridCollision 0x59aca0 reads it), +0x48 the sprite.
-- vtable +0x28 Hurt(damage) (DamageGrid 0x5c67d8), +0x30 Destroy(immediate) (DestroyGrid 0x59d190).
local ROOM_GRID, GRID_SLOTS = 0x30, 0x1c0
local GE_DESC, GE_INDEX, GE_COLLISION, GE_SPRITE = 0x08, 0x28, 0x40, 0x48
local GE_DESC_FIELDS = { Type = 0x0, Variant = 0x4, State = 0x8, SpawnCount = 0xc, SpawnSeed = 0x10,
                         VarData = 0x14, VariableSeed = 0x1c }
local FN_GRID_POSITION, FN_DESTROY_GRID, FN_REMOVE_GRID, FN_DAMAGE_GRID = 0x59d1d4, 0x59d190, 0x5c9194, 0x5c67d8
local function grid_pos(r, idx)
    local v = P.fn(FN_GRID_POSITION, "struct { float x, y; } (*)(void *, int)")(r, idx)
    return Vector(v.x, v.y)
end
-- doors (GridEntity_Door, 0x380 bytes; Room::SpawnDoor 0x59d370 keeps them at Room + 0xe30, eight
-- pointers, their grid indices at Room + 0xe70). The fields, from the door setup at 0x5b089c..0x5b08b4
-- and 0x726928: +0x1a0 Slot, +0x1a4 CurrentRoomType, +0x1a8 TargetRoomType (0x726448 (door, current,
-- target)), +0x1ac Direction (slot % 4), +0x30c TargetRoomIndex (a grid index).
local ROOM_DOORS, ROOM_DOOR_INDEX, DOOR_SLOTS, GRID_DOOR = 0xe30, 0xe70, 8, 16
local DOOR_FIELDS = { Slot = 0x1a0, CurrentRoomType = 0x1a4, TargetRoomType = 0x1a8, Direction = 0x1ac,
                      TargetRoomIndex = 0x30c }
local GridMethods = {}
P.api_objs.GridEntity = GridMethods
local function gi32(g, off) return ffi.cast("int32_t *", g + off)[0] end
local grid_mt = {
    __name = "GridEntity",
    __index = function(t, k)
        local g = rawget(t, "_p")
        if GridMethods[k] then return GridMethods[k] end
        if k == "State" or k == "VarData" then return gi32(g, GE_DESC + GE_DESC_FIELDS[k]) end
        if k == "CollisionClass" then return gi32(g, GE_COLLISION) end
        if DOOR_FIELDS[k] and gi32(g, GE_DESC) == GRID_DOOR then return gi32(g, DOOR_FIELDS[k]) end
        if k == "Position" then local r = api.room(); return r ~= nil and grid_pos(r, gi32(g, GE_INDEX)) or Vector(0, 0) end
        if k == "Desc" then
            local d = {}
            for name, off in pairs(GE_DESC_FIELDS) do d[name] = gi32(g, GE_DESC + off) end
            d.Initialized = g[GE_DESC + 0x18] ~= 0
            return d
        end
        return P.missing_fn("GridEntity." .. tostring(k))
    end,
    __newindex = function(t, k, v)
        local g = rawget(t, "_p")
        if k == "State" or k == "VarData" then ffi.cast("int32_t *", g + GE_DESC + GE_DESC_FIELDS[k])[0] = v
        elseif k == "CollisionClass" then ffi.cast("int32_t *", g + GE_COLLISION)[0] = v
        else P.missing_fn("GridEntity." .. tostring(k) .. " (write)")() end
    end,
    __eq = function(a, b) return P.addr(rawget(a, "_p")) == P.addr(rawget(b, "_p")) end,
}
function GridMethods:GetType() return gi32(self._p, GE_DESC + GE_DESC_FIELDS.Type) end
function GridMethods:GetVariant() return gi32(self._p, GE_DESC + GE_DESC_FIELDS.Variant) end
function GridMethods:GetGridIndex() return gi32(self._p, GE_INDEX) end
function GridMethods:GetSaveState() return self.Desc end
function GridMethods:GetSprite() return P.sprite_at(self._p + GE_SPRITE) end
function GridMethods:Hurt(damage)
    return P.virtual(self._p, 0x28 / 8, "bool (*)(void *, int)")(self._p, damage or 1)
end
function GridMethods:Destroy(immediate)
    return P.virtual(self._p, 0x30 / 8, "bool (*)(void *, bool)")(self._p, immediate and true or false)
end
function GridMethods:IsOpen() return self:GetType() == GRID_DOOR and gi32(self._p, GE_DESC + GE_DESC_FIELDS.State) == DoorState.STATE_OPEN end
function GridMethods:ToDoor() return self:GetType() == GRID_DOOR and self or nil end
local function grid_at(idx)
    local r = api.room()
    if r == nil or type(idx) ~= "number" or idx < 0 or idx >= GRID_SLOTS then return nil end
    local g = ffi.cast("uint8_t **", ffi.cast("uint8_t *", r) + ROOM_GRID)[idx]
    return g ~= nil and setmetatable({ _p = g }, grid_mt) or nil
end
P.grid_at = grid_at
function Room:GetGridEntity(idx) return grid_at(idx) end
function Room:GetDoor(slot)
    local r = api.room()
    if r == nil or type(slot) ~= "number" or slot < 0 or slot >= DOOR_SLOTS then return nil end
    local g = ffi.cast("uint8_t **", ffi.cast("uint8_t *", r) + ROOM_DOORS)[slot]
    return g ~= nil and setmetatable({ _p = g }, grid_mt) or nil
end
function Room:GetDoorSlotPosition(slot)
    local r = api.room()
    if r == nil or type(slot) ~= "number" or slot < 0 or slot >= DOOR_SLOTS then return Vector(0, 0) end
    return grid_pos(r, ffi.cast("int32_t *", ffi.cast("uint8_t *", r) + ROOM_DOOR_INDEX)[slot])
end
function Room:GetGridEntityFromPos(pos) return grid_at(api.grid_index(pos.X, pos.Y)) end
function Room:GetGridPosition(idx)
    local r = api.room()
    return r ~= nil and grid_pos(r, idx) or Vector(0, 0)
end
function Room:DestroyGrid(idx, immediate)
    local r = api.room()
    if r == nil or idx < 0 or idx >= GRID_SLOTS then return false end
    return P.fn(FN_DESTROY_GRID, "bool (*)(void *, int, bool, bool)")(r, idx, immediate and true or false, false)
end
function Room:RemoveGridEntity(idx, path_trail, keep_decoration)
    local r = api.room()
    if r == nil or idx < 0 or idx >= GRID_SLOTS then return end
    P.fn(FN_REMOVE_GRID, "void (*)(void *, int, int, bool)")(r, idx, path_trail or 0, keep_decoration and true or false)
end
function Room:DamageGrid(idx, damage)
    local r = api.room()
    if r == nil or idx < 0 or idx >= GRID_SLOTS then return false end
    return P.fn(FN_DAMAGE_GRID, "bool (*)(void *, int, int)")(r, idx, damage or 1)
end

function Room:GetCenterPos()
    local r = api.room()
    if r == nil then return Vector(0, 0) end
    local v = P.fn(FN_ROOM_CENTRE, "struct { float x, y; } (*)(void *)")(r)
    return Vector(v.x, v.y)
end

-- ---------- room geometry and counts, derived from the measured grid (PC: top-left (60,140), bottom-right
-- (580,420) in a 1x1 room: the centres of the first and last walkable tiles) ----------
function Room:GetTopLeftPos()
    return self:GetGridPosition(self:GetGridWidth() + 1)
end
function Room:GetBottomRightPos()
    local w, h = self:GetGridWidth(), self:GetGridHeight()
    return self:GetGridPosition((h - 2) * w + (w - 2))
end
function Room:IsLShapedRoom() local sh = self:GetRoomShape(); return sh >= 9 and sh <= 12 end
function Room:IsPositionInRoom(pos, margin)
    margin = margin or 0
    local tl, br = self:GetTopLeftPos(), self:GetBottomRightPos()
    return pos.X >= tl.X - margin and pos.X <= br.X + margin and pos.Y >= tl.Y - margin and pos.Y <= br.Y + margin
end
function Room:GetClampedPosition(pos, margin)
    margin = margin or 0
    local tl, br = self:GetTopLeftPos(), self:GetBottomRightPos()
    return Vector(math.min(math.max(pos.X, tl.X - margin), br.X + margin), math.min(math.max(pos.Y, tl.Y - margin), br.Y + margin))
end
function Room:GetClampedGridIndex(idx)
    local w, h = self:GetGridWidth(), self:GetGridHeight()
    if w == 0 then return idx end
    local x = math.min(math.max(idx % w, 1), w - 2)
    local y = math.min(math.max(math.floor(idx / w), 1), h - 2)
    return y * w + x
end
-- alive enemies: the game's own "active enemy" test (vtable +0x90) over the room's entities
function Room:GetAliveEnemiesCount()
    local n = 0
    for _, e in ipairs(Isaac.GetRoomEntities()) do
        if e:IsEnemy() and e:IsActiveEnemy(false) then n = n + 1 end
    end
    return n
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
-- IsPlaying: the sound table at the manager is a vector of 0x1f0-byte entries (Stop 0x7f0c5c walks it); an entry holds its
-- voice count at +0x1c8 and its voices from +0x20, 0x40 bytes each. Stop asks 0x8ae464(voice) and stops the voice only
-- when it answers yes, so a yes is "this voice is playing".
local FN_VOICE_PLAYING = 0x8ae464
function sfx:IsPlaying(id)
    local m = mgr(MGR_SFX)
    if m == nil or type(id) ~= "number" or id < 0 then return false end
    local pp = ffi.cast("uint8_t **", m)
    local first, last = pp[0], pp[1]
    if first == nil or id >= tonumber(last - first) / 0x1f0 then return false end
    local e = first + id * 0x1f0
    if ffi.cast("int *", e + 0x1c8)[0] == 0 or e[0x1d0] == 0 then return false end
    local fn = P.fn(FN_VOICE_PLAYING, "int (*)(void *)")
    for i = 0, ffi.cast("int *", e + 0x1c8)[0] - 1 do
        if fn(e + 0x20 + i * 0x40) ~= 0 then return true end
    end
    return false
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

-- ---------- HUD (Game + 0x47fe0: Game's constructor runs HUD::Init 0x6ead20 there, 0x88ada4) ----------
-- 0x6ec3c4 (hud, const char *name, const char *desc, x3, hasDesc): every game caller passes
-- x3 = 0 and the level-name streak (0x6da9d8) hasDesc = desc not empty; x3 picks "TextIn"
-- over "Text" (0x6ec510) and is not known to be PC's "paper" style, so it stays 0.
-- 0x6ec784 (hud, player, item config item): the item pickup's own streak.
local GAME_HUD = 0x47fe0
local hud = api_object("HUD", {})
local function hud_ptr() local g = api.game(); return g ~= nil and ffi.cast("uint8_t *", g) + GAME_HUD or nil end
function hud:ShowItemText(a, b)
    local h = hud_ptr(); if h == nil then return end
    if type(a) == "string" then
        local desc = type(b) == "string" and b or ""
        P.fn(0x6ec3c4, "void (*)(void *, const char *, const char *, int, int)")(h, a, desc, 0, desc ~= "" and 1 or 0)
    elseif a ~= nil and type(b) == "table" and rawget(b, "_p") then
        P.fn(0x6ec784, "void (*)(void *, void *, void *)")(h, a, rawget(b, "_p"))
    end
end
-- 0x6ece18 (hud, const std::list<std::string> *lines): the fortune paper, as Fortune Cookie's
-- "Fortune_General" pick does (0x6f53f4); it copies the lines, the caller frees its list after.
-- libc++ list: head { prev, next, size }, node { prev, next, std::string }, circular through the head.
local function cxx_string_into(dst, s)
    local b = ffi.cast("uint8_t *", dst)
    if #s <= 22 then
        ffi.fill(b, 24); ffi.copy(b, s, #s); b[23] = #s
        return nil
    end
    local buf = ffi.new("char[?]", #s + 1); ffi.copy(buf, s, #s)
    local w = ffi.cast("uint64_t *", dst)
    w[0] = ffi.cast("uint64_t", ffi.cast("uintptr_t", buf)); w[1] = #s
    w[2] = bit.lshift(1ULL, 63) + (#s + 1)
    return buf
end
P.cxx_string_into = cxx_string_into
function hud:ShowFortuneText(...)
    local h = hud_ptr(); if h == nil then return end
    local lines = { ... }
    if #lines == 0 then return end
    local head = ffi.new("uint64_t[3]")
    local nodes = ffi.new("uint64_t[?]", 5 * #lines)
    local keep = {}
    local function addr(i) return ffi.cast("uint64_t", ffi.cast("uintptr_t", i < 0 and head or nodes + 5 * i)) end
    for i = 0, #lines - 1 do
        local n = nodes + 5 * i
        n[0] = addr(i == 0 and -1 or i - 1)
        n[1] = addr(i == #lines - 1 and -1 or i + 1)
        keep[#keep + 1] = cxx_string_into(n + 2, tostring(lines[i + 1]))
    end
    head[0], head[1], head[2] = addr(#lines - 1), addr(0), #lines
    P.fn(0x6ece18, "void (*)(void *, void *)")(h, head)
    local _ = #keep                                    -- the long lines' buffers live until here
end
-- the port has no hide-HUD control (the PC's key), so the HUD is always shown
function hud:IsVisible() return true end
function GameObj:GetHUD() return hud end

-- ---------- ItemConfig (Manager + 0x55f30, measured 2026-12-03) ----------
-- Getters (config, id) -> item: collectible 0x73f7f4 (negative ids: the glitched items),
-- trinket 0x73f83c (id & 0x7fff, the golden bit off), null item 0x73f864, card 0x73f8b4,
-- pill effect 0x73f88c; vectors of pointers at +0x00 / +0x18 / +0x30 / +0x48 / +0x60.
-- An item's fields, from the items.xml reader 0x73857c (the element sets +0x00):
local MGR_ITEM_CONFIG = 0x55f30
local IC_GET = { coll = 0x73f7f4, trinket = 0x73f83c, null = 0x73f864, card = 0x73f8b4, pill = 0x73f88c }
local IC_VEC = { coll = 0x00, trinket = 0x18, null = 0x30, card = 0x48, pill = 0x60 }
local ITEM_FIELDS = {
    Type = { "i32", 0x00 }, ID = { "i32", 0x04 }, Name = { "str", 0x08 }, Description = { "str", 0x20 },
    GfxFileName = { "str", 0x38 }, AchievementID = { "i32", 0x50 }, CacheFlags = { "i32", 0x54 },
    AddMaxHearts = { "i32", 0x58 }, AddHearts = { "i32", 0x5c }, AddSoulHearts = { "i32", 0x60 },
    AddBlackHearts = { "i32", 0x64 }, AddBombs = { "i32", 0x68 }, AddKeys = { "i32", 0x6c },
    AddCoins = { "i32", 0x70 }, MaxCharges = { "i32", 0x74 }, MaxCooldown = { "i32", 0x78 },
    DevilPrice = { "u16", 0x7c }, ShopPrice = { "u16", 0x7e }, ChargeType = { "i32", 0xb0 },
    Special = { "bool", 0xb4 }, PassiveCache = { "bool", 0xb5 }, AddCostumeOnPickup = { "bool", 0xb6 },
    Hidden = { "bool", 0xb7 }, Persistent = { "bool", 0xb8 }, ClearEffectsOnRemove = { "bool", 0xb9 },
    Tags = { "u64", 0xc0 }, Quality = { "i32", 0xc8 }, CraftingQuality = { "i32", 0xcc },
    InitCharge = { "i32", 0xd0 },
}

-- a libc++ std::string: inline when the top bit of byte 23 is clear (the reader's own test, 0x738d48)
function P.cxx_string(p)
    local b = ffi.cast("uint8_t *", p)
    if b[23] >= 0x80 then
        local data = ffi.cast("const char **", p)[0]
        local len = tonumber(ffi.cast("uint64_t *", p)[1])
        return (data ~= nil and len > 0) and ffi.string(data, len) or ""
    end
    return ffi.string(b, b[23])
end

-- ---------- the entity config (entities2.xml) by name ----------
-- The Repentance config sits at manager + 0x56150 (its loader 0x782360 is handed it, 0x66f168). Its
-- entries are a std::map (0x78a048: libc++ tree, header { begin, root, size }, node { left, right,
-- parent, colour, key +0x20, entry +0x28 }, 0x1d8 bytes) keyed type << 20 | variant << 8 | subtype
-- (0x784000). An entry starts type +0, variant +4, subtype +8, its name a std::string at +0x10
-- (0x782f68 assigns the "name" attribute there). Read in key order, so the lowest type answers for a
-- name two entries share; built once the config holds entries, rebuilt if their count changes.
local ENTITY_CONFIG = 0x56150
local by_name, by_name_count = nil, -1
local function entity_names()
    local m = api.manager()
    if m == nil then return {} end
    local cfg = ffi.cast("uint8_t *", m) + ENTITY_CONFIG
    local count = tonumber(ffi.cast("uint64_t *", cfg)[2])
    if by_name and count == by_name_count then return by_name end
    local names = {}
    local endn = cfg + 8
    local node = ffi.cast("uint8_t **", cfg)[0]
    local guard = count + 1
    while node ~= endn and node ~= nil and guard > 0 do
        guard = guard - 1
        local e = node + 0x28
        local name = P.cxx_string(e + 0x10)
        if name ~= "" and names[name] == nil then
            local ip = ffi.cast("int32_t *", e)
            names[name] = { ip[0], ip[1], ip[2] }
        end
        -- the in-order successor
        local right = ffi.cast("uint8_t **", node)[1]
        if right ~= nil then
            node = right
            while ffi.cast("uint8_t **", node)[0] ~= nil do node = ffi.cast("uint8_t **", node)[0] end
        else
            local parent = ffi.cast("uint8_t **", node)[2]
            while parent ~= nil and ffi.cast("uint8_t **", parent)[1] == node do
                node = parent
                parent = ffi.cast("uint8_t **", node)[2]
            end
            node = parent
        end
    end
    if count > 0 then by_name, by_name_count = names, count end
    return names
end
function Isaac.GetEntityTypeByName(name) local e = entity_names()[tostring(name)]; return e and e[1] or 0 end
function Isaac.GetEntityVariantByName(name) local e = entity_names()[tostring(name)]; return e and e[2] or -1 end

-- sounds.xml (loader 0x7efedc, measured 2026-12-06): the table at manager + 0x55ea0 holds a vector of
-- 0x1f0-byte records at +8 .. +0x10, indexed by the sound id; a record's name string is at +0x1d8
local SOUND_TABLE, SOUND_STRIDE, SOUND_NAME = 0x55ea0, 0x1f0, 0x1d8
local sound_ids, sound_count = nil, -1
function Isaac.GetSoundIdByName(name)
    local m = api.manager()
    if m == nil then return -1 end
    local t = ffi.cast("uint8_t *", m) + SOUND_TABLE
    local first, last = tonumber(ffi.cast("uint64_t *", t)[1]), tonumber(ffi.cast("uint64_t *", t)[2])
    if first == 0 or last < first then return -1 end
    local count = (last - first) / SOUND_STRIDE
    if sound_ids == nil or count ~= sound_count then
        sound_ids, sound_count = {}, count
        local base = ffi.cast("uint8_t *", ffi.cast("uintptr_t", first))
        for i = 0, count - 1 do
            local n = P.cxx_string(base + i * SOUND_STRIDE + SOUND_NAME)
            if n ~= "" and sound_ids[n] == nil then sound_ids[n] = i end
        end
    end
    return sound_ids[tostring(name)] or -1
end

-- music.xml (loader 0x75fc64, measured 2026-12-06): the music manager (manager + 0x55a60) keeps its records as a
-- vector at +0x3d8 .. +0x3e0, stride 0x70, indexed by the music id. The loader's "name" attribute is a string
-- assigned into the start of a zeroed record whose destructor (0x761c78) frees strings at +8, +0x20 and +0x38,
-- so the name is looked up at both +0 and +8 until a device log says which one it is.
local music_ids, music_count = nil, -1
function Isaac.GetMusicIdByName(name)
    local m = mgr(MGR_MUSIC)
    if m == nil then return -1 end
    local first, last = tonumber(ffi.cast("uint64_t *", m + 0x3d8)[0]), tonumber(ffi.cast("uint64_t *", m + 0x3d8)[1])
    if first == 0 or last < first then return -1 end
    local count = (last - first) / 0x70
    if music_ids == nil or count ~= music_count then
        music_ids, music_count = {}, count
        local base = ffi.cast("uint8_t *", ffi.cast("uintptr_t", first))
        for i = 0, count - 1 do
            for _, off in ipairs({ 0, 8 }) do
                local ok, n = pcall(P.cxx_string, base + i * 0x70 + off)
                if ok and n ~= "" and n:find("^[%w _%-%.']+$") and music_ids[n] == nil then music_ids[n] = i end
            end
        end
    end
    return music_ids[tostring(name)] or -1
end

-- challenges: the vector at manager + 0x56138 (begin, end), stride 0xf0, filled by the challenges.xml loader
-- 0x66f898 (0x2b20 / 0xf0 = 46 entries = 45 challenges + the empty entry 0). The loader assigns the "name"
-- attribute to a std::string at the start of the record and never stores the parsed "id" in it, so the
-- id is the index. A challenges.xml of a mod is not loaded by the port: an unknown name is -1.
function Isaac.GetChallengeIdByName(name)
    local m = api.manager()
    if m == nil then return -1 end
    local v = ffi.cast("uint8_t *", m) + 0x56138
    local first, last = tonumber(ffi.cast("uint64_t *", v)[0]), tonumber(ffi.cast("uint64_t *", v)[1])
    if first == 0 or last < first then return -1 end
    local base = ffi.cast("uint8_t *", ffi.cast("uintptr_t", first))
    local want = tostring(name)
    -- the game's vector ends at its own 46 records; the ones the mods added live past that end (see lua_content.c)
    local count = math.max((last - first) / 0xf0, api.challenge_total())
    for i = 1, count - 1 do
        if P.cxx_string(base + i * 0xf0) == want then return i end
    end
    return -1
end

-- curses: the vanilla ones are LevelCurse names ("Curse of Darkness" -> CURSE_OF_DARKNESS); a curses.xml of
-- a mod is not loaded by the port, so a custom curse is -1 as on PC when the name is unknown
function Isaac.GetCurseIdByName(name)
    local key = "CURSE_" .. tostring(name):gsub("^[Cc]urse of ", "OF_"):gsub("^[Cc]urse ", ""):gsub("[ %-]", "_"):upper()
    local v = LevelCurse and (LevelCurse[key] or LevelCurse[tostring(name):upper():gsub(" ", "_")])
    if v == nil then return -1 end
    local id = 0
    while v > 1 do v = math.floor(v / 2); id = id + 1 end
    return id + 1
end

local function read_field(p, f)
    local b = ffi.cast("uint8_t *", p) + f[2]
    local t = f[1]
    if t == "i32" then return ffi.cast("int32_t *", b)[0]
    elseif t == "u16" then return ffi.cast("uint16_t *", b)[0]
    elseif t == "u8" then return b[0]
    elseif t == "bool" then return b[0] ~= 0
    elseif t == "u64" then return tonumber(ffi.cast("uint64_t *", b)[0])
    else return P.cxx_string(b) end
end

local ItemConfigItem = { __name = "ItemConfigItem" }
ItemConfigItem.__index = function(self, k)
    local m = rawget(ItemConfigItem, k)
    if m then return m end
    local f = ITEM_FIELDS[k]
    if f then return read_field(rawget(self, "_p"), f) end
    if k == "Discharged" then return false end
    return P.missing_fn("ItemConfigItem." .. tostring(k))()
end
ItemConfigItem.__newindex = function(_, k) error("ItemConfigItem." .. tostring(k) .. " cannot be written on the Android port", 2) end
function ItemConfigItem.IsCollectible(self) local t = self.Type; return t == 1 or t == 3 or t == 4 end
function ItemConfigItem.IsTrinket(self) return self.Type == 2 end
function ItemConfigItem.IsNull(self) return self.Type == 0 end
-- Tags is 33 bits wide (NO_EDEN is 1 << 32): compared in two halves, bit.* is 32-bit
local function and64(a, b)
    local ah, al = math.floor(a / 0x100000000), a % 0x100000000
    local bh, bl = math.floor(b / 0x100000000), b % 0x100000000
    return (bit.band(ah, bh) % 0x100000000) * 0x100000000 + bit.band(al, bl) % 0x100000000
end
function ItemConfigItem.HasTags(self, tags) return and64(self.Tags, tags) == tags end
function ItemConfigItem.IsAvailable(self) return not self.Hidden end

-- cards and pill effects, from the pocketitems.xml reader 0x73dd40 (measured 2026-12-03): a card is
-- 0x78 bytes (new at 0x73e250), a pill effect 0x58 (0x73e340); +0 id, +4 achievement, +8 name,
-- +0x20 description; "class" "3+" is a digit and a sign byte (1 '+', 2 '-'). CardType keeps the
-- reader's order: tarot, suit, rune, special, object, tarot_reverse (0..5), as PC's CardType.
local CARD_FIELDS = {
    ID = { "i32", 0x00 }, AchievementID = { "i32", 0x04 }, Name = { "str", 0x08 }, Description = { "str", 0x20 },
    HudAnim = { "str", 0x38 }, GreedModeAllowed = { "bool", 0x50 }, PickupSubtype = { "i32", 0x54 },
    CardType = { "i32", 0x58 }, AnnouncerVoice = { "i32", 0x5c }, AnnouncerDelay = { "i32", 0x60 },
    MimicCharge = { "i32", 0x64 },
}
local PILL_FIELDS = {
    ID = { "i32", 0x00 }, AchievementID = { "i32", 0x04 }, Name = { "str", 0x08 }, Description = { "str", 0x20 },
    GreedModeAllowed = { "bool", 0x38 }, AnnouncerVoice = { "i32", 0x3c }, AnnouncerVoiceSuper = { "i32", 0x40 },
    AnnouncerDelay = { "i32", 0x44 }, MimicCharge = { "i32", 0x48 }, EffectClass = { "u8", 0x4c },
    EffectSubClass = { "u8", 0x4d },
}
local function small_config(name, fields, methods)
    local mt = { __name = name }
    mt.__index = function(self, k)
        if methods[k] then return methods[k] end
        local f = fields[k]
        if f then return read_field(rawget(self, "_p"), f) end
        return P.missing_fn(name .. "." .. tostring(k))()
    end
    mt.__newindex = function(_, k) error(name .. "." .. tostring(k) .. " cannot be written on the Android port", 2) end
    return function(p) return p and setmetatable({ _p = p }, mt) or nil end
end
local CARDTYPE_RUNE = 2
local wrap_card = small_config("ItemConfigCard", CARD_FIELDS, {
    IsCard = function(self) return self.CardType ~= CARDTYPE_RUNE end,
    IsRune = function(self) return self.CardType == CARDTYPE_RUNE end,
    IsAvailable = function() return true end,
})
local wrap_pill = small_config("ItemConfigPillEffect", PILL_FIELDS, { IsAvailable = function() return true end })

local function cfg_base() local m = api.manager(); return m ~= nil and ffi.cast("uint8_t *", m) + MGR_ITEM_CONFIG or nil end
local function cfg_get(kind, id)
    local c = cfg_base()
    if c == nil or type(id) ~= "number" then return nil end
    local p = P.fn(IC_GET[kind], "void *(*)(void *, int)")(c, id)
    if P.isnull(p) then return nil end
    return p
end

ItemConfig = ItemConfig or {}
local ItemTypeIds = { NULL = 0, PASSIVE = 1, TRINKET = 2, ACTIVE = 3, FAMILIAR = 4 }
local TAGS = { "DEAD", "SYRINGE", "MOM", "TECH", "BATTERY", "GUPPY", "FLY", "BOB", "MUSHROOM", "BABY",
    "ANGEL", "DEVIL", "POOP", "BOOK", "SPIDER", "QUEST", "MONSTER_MANUAL", "NO_GREED", "FOOD", "TEARS_UP",
    "OFFENSIVE", "NO_KEEPER", "NO_LOST_BR", "STARS", "SUMMONABLE", "NO_CANTRIP", "WISP", "UNIQUE_FAMILIAR",
    "NO_CHALLENGE", "NO_DAILY", "LAZ_SHARED", "LAZ_SHARED_GLOBAL", "NO_EDEN" }
for i, n in ipairs(TAGS) do ItemConfig["TAG_" .. n] = 2 ^ (i - 1) end
ItemConfig.CHARGE_NORMAL, ItemConfig.CHARGE_TIMED, ItemConfig.CHARGE_SPECIAL = 0, 1, 2
ItemType = ItemType or { ITEM_NULL = 0, ITEM_PASSIVE = 1, ITEM_TRINKET = 2, ITEM_ACTIVE = 3, ITEM_FAMILIAR = 4 }
local _ = ItemTypeIds

local function wrap_item(p) return p and setmetatable({ _p = p }, ItemConfigItem) or nil end
function ItemConfig:GetCollectible(id) return wrap_item(cfg_get("coll", id)) end
function ItemConfig:GetTrinket(id) return wrap_item(cfg_get("trinket", id)) end
function ItemConfig:GetNullItem(id) return wrap_item(cfg_get("null", id)) end
function ItemConfig:GetCard(id) return wrap_card(cfg_get("card", id)) end
function ItemConfig:GetPillEffect(id) return wrap_pill(cfg_get("pill", id)) end
function ItemConfig.IsValidCollectible(id) return P.fn(0x73f904, "bool (*)(int)")(id) end

-- GetCollectibles() and the rest: a list with .Size and :Get(i), as on PC
local function cfg_list(kind, wrap)
    local c = cfg_base()
    local n = 0
    if c ~= nil then
        local v = ffi.cast("uint64_t *", c + IC_VEC[kind])
        n = tonumber((v[1] - v[0]) / 8)
    end
    return setmetatable({ Size = n }, { __len = function() return n end,
        __index = { Get = function(_, i) return wrap(cfg_get(kind, i)) end } })
end
function ItemConfig:GetCollectibles() return cfg_list("coll", wrap_item) end
function ItemConfig:GetTrinkets() return cfg_list("trinket", wrap_item) end
function ItemConfig:GetNullItems() return cfg_list("null", wrap_item) end
function ItemConfig:GetCards() return cfg_list("card", wrap_card) end
function ItemConfig:GetPillEffects() return cfg_list("pill", wrap_pill) end

-- Isaac.Get*ByName: a walk over the loaded config, the way PC answers (-1 when nothing matches).
-- Cards are looked up by their hud name first (PC's parameter is cardHudName), then by name.
local function find_by(kind, wrap, name, keys)
    if type(name) ~= "string" then return -1 end
    local list = cfg_list(kind, wrap)
    for _, key in ipairs(keys) do
        for i = 0, list.Size - 1 do
            local e = list:Get(i)
            if e and e[key] == name then return e.ID end
        end
    end
    return -1
end
function Isaac.GetItemIdByName(name) return find_by("coll", wrap_item, name, { "Name" }) end
function Isaac.GetTrinketIdByName(name) return find_by("trinket", wrap_item, name, { "Name" }) end
function Isaac.GetCardIdByName(name) return find_by("card", wrap_card, name, { "HudAnim", "Name" }) end
function Isaac.GetPillEffectByName(name) return find_by("pill", wrap_pill, name, { "Name" }) end
function Isaac.GetCostumeIdByPath(_) return P.missing_fn("Isaac.GetCostumeIdByPath")() or -1 end
setmetatable(ItemConfig, { __index = function(_, k) return P.missing_fn("ItemConfig:" .. tostring(k)) end })
function Isaac.GetItemConfig() return ItemConfig end

-- ---------- ItemPool (Game + 0x242c0, lua_hooks.c has the measurements) ----------
local GAME_ITEM_POOL = 0x242c0
local POOL_PILL_IDENTIFIED = 0xa68           -- one byte per colour (eid.c)
local pool = api_object("ItemPool", {})
local function pool_ptr() local g = api.game(); return g ~= nil and ffi.cast("uint8_t *", g) + GAME_ITEM_POOL or nil end
local function rand_seed() return math.max(1, api.random() % 0x7fffffff) end

-- PC: GetCollectible(poolType, decrease = false, seed = Random(), defaultItem = 0); flags bit 0 keeps it in the pool
function pool:GetCollectible(t, decrease, seed, default)
    local p = pool_ptr(); if p == nil then return 0 end
    return P.fn(0x877ea8, "int (*)(void *, int, unsigned, unsigned, int)")(p, t or 0, seed or rand_seed(), decrease and 0 or 1, default or 0)
end
function pool:RemoveCollectible(id)
    local p = pool_ptr(); if p == nil then return false end
    return P.fn(0x877dcc, "bool (*)(void *, int, int, int)")(p, id, 0, 0)
end
function pool:GetCard(seed, playing, runes, only_runes)
    local p = pool_ptr(); if p == nil then return 0 end
    return P.fn(0x879af0, "int (*)(void *, unsigned, bool, bool, bool)")(p, seed or rand_seed(), playing and true or false,
        runes and true or false, only_runes and true or false)
end
function pool:GetTrinket(dont_advance)
    local p = pool_ptr(); if p == nil then return 0 end
    return P.fn(0x878c04, "int (*)(void *, bool)")(p, dont_advance and true or false)
end
function pool:RemoveTrinket(id)
    local p = pool_ptr(); if p == nil then return false end
    return P.fn(0x879108, "bool (*)(void *, int)")(p, id)
end
function pool:ResetTrinkets()
    local p = pool_ptr(); if p ~= nil then P.fn(0x878f00, "void (*)(void *)")(p) end
end
function pool:GetPill(seed)
    local p = pool_ptr(); if p == nil then return 0 end
    return P.fn(0x879b20, "int (*)(void *, unsigned)")(p, seed or rand_seed())
end
function pool:GetPillEffect(colour, player)
    local p = pool_ptr(); if p == nil then return -1 end
    return P.fn(0x879bf0, "int (*)(void *, int, void *)")(p, colour, player)
end
function pool:IsPillIdentified(colour)
    local p = pool_ptr(); if p == nil or colour < 0 or colour > 14 then return false end
    return p[POOL_PILL_IDENTIFIED + colour] ~= 0
end
-- 0x877a3c (pool, roomType, seed), measured 2026-12-03: the per-room table at pool + 0x920
-- (+0x998 in greed mode); the error room (3) takes a random room type. It only logs a type >= 30
-- and then reads past the table, so such a type is refused here.
local ROOM_TYPE_COUNT = 30
function pool:GetPoolForRoom(room_type, seed)
    local p = pool_ptr()
    if p == nil or type(room_type) ~= "number" or room_type < 0 or room_type >= ROOM_TYPE_COUNT then return -1 end
    return P.fn(0x877a3c, "int (*)(void *, int, unsigned)")(p, room_type, seed or rand_seed())
end
function GameObj:GetItemPool() return pool end

-- ---------- Seeds (Game + 0x25d40: start seed +0x04, stage seeds +0x18, effects a set at +0x60) ----------
local GAME_SEEDS, SEEDS_START, SEEDS_STAGE, SEEDS_EFFECTS = 0x25d40, 0x04, 0x18, 0x60
local SEED_ALPHABET = "ABCDEFGHJKLMNPQRSTWXYZ01234V6789"   -- 0xa5abf2
Seeds = Seeds or {}
local seeds = api_object("Seeds", {})
local function seeds_ptr() local g = api.game(); return g ~= nil and ffi.cast("uint8_t *", g) + GAME_SEEDS or nil end
P.seeds_ptr = seeds_ptr
function seeds:GetStartSeed() local s = seeds_ptr(); return s ~= nil and ffi.cast("uint32_t *", s + SEEDS_START)[0] or 0 end
function seeds:GetStageSeed(stage)
    local s = seeds_ptr()
    if s == nil or stage < 0 or stage > 13 then return 0 end
    return ffi.cast("uint32_t *", s + SEEDS_STAGE)[stage]
end
-- the game's seed -> "XXXX XXXX" (0x5722c4)
function Seeds.Seed2String(seed)
    local c, x = 0, seed
    if x ~= 0 then
        repeat
            local sum = (c + x) % 0x100000000
            c = bit.bor(bit.lshift(sum, 1), bit.band(bit.rshift(sum, 7), 1)) % 0x100000000
            local prev = x
            x = bit.rshift(x, 5) % 0x100000000
        until prev <= 0x1f
    end
    local y = bit.bxor(seed, 0x0fef7ffd) % 0x100000000
    local w10 = bit.bor(bit.band(c, 0xe0), bit.lshift(bit.band(y, 0xffffff), 8)) % 0x100000000
    local b = { bit.rshift(y, 27) % 32, bit.band(bit.rshift(y, 22), 31), bit.band(bit.rshift(y, 17), 31),
        bit.band(bit.rshift(y, 12), 31), bit.band(bit.rshift(y, 7), 31), bit.band(bit.rshift(y, 2), 31),
        bit.band(bit.rshift(w10, 5), 31), bit.band(c, 31) }
    local out = {}
    for i = 1, 8 do out[#out + 1] = SEED_ALPHABET:sub(b[i] + 1, b[i] + 1); if i == 4 then out[#out + 1] = " " end end
    return table.concat(out)
end
function seeds:GetStartSeedString() return Seeds.Seed2String(self:GetStartSeed()) end
-- the effects: a libc++ set<int> (root at +8, node: left +0, right +8, value +0x1c; devices.c)
function seeds:HasSeedEffect(e)
    local s = seeds_ptr(); if s == nil then return false end
    local node = ffi.cast("uint8_t **", s + SEEDS_EFFECTS)[1]
    while node ~= nil do
        local v = ffi.cast("int32_t *", node + 0x1c)[0]
        if e < v then node = ffi.cast("uint8_t **", node)[0]
        elseif v < e then node = ffi.cast("uint8_t **", node)[1]
        else return true end
    end
    return false
end
-- the effects set's size is its third word (libc++ tree: begin, end node, size)
function seeds:CountSeedEffects()
    local s = seeds_ptr()
    return s ~= nil and ffi.cast("uint64_t *", s + SEEDS_EFFECTS)[2] and tonumber(ffi.cast("uint64_t *", s + SEEDS_EFFECTS)[2]) or 0
end
function seeds:SetStartSeed(seed) local s = seeds_ptr(); if s ~= nil then ffi.cast("uint32_t *", s + SEEDS_START)[0] = seed end end
function seeds:ClearStartSeed() self:SetStartSeed(0) end
-- "XXXX XXXX" over the game's alphabet (Seed2String's 0xa5abf2) (the checksum letter is not verified)
function seeds:IsStringValidSeed(str)
    str = tostring(str):upper()
    if not str:match("^%w%w%w%w %w%w%w%w$") then return false end
    for ch in str:gmatch("%w") do if not SEED_ALPHABET:find(ch, 1, true) then return false end end
    return true
end
function seeds:IsCustomRun() return P.missing_fn("Seeds:IsCustomRun")() end
function GameObj:GetSeeds() return seeds end

-- ---------- Options ----------
-- The game's settings block, manager [0xac2428] + 0x55ec8 (hud.c reads HudOffset at +0x55f0c there): what options.ini is read into and written from. The
-- offsets are the ones its writer 0x7ebc90 uses for each key (saves.c OPT_KEYS). Fullscreen's byte
-- (+0x24) is the port's stick kind and Filter (+0x25) is held at zero by the port, so neither is the
-- PC meaning; the game has no debug console (callback 22), so DebugConsoleEnabled is false.
local SETTINGS_BLOCK = 0x55ec8
local OPTION_AT = {
    MusicVolume = { 0x18, "f" }, SFXVolume = { 0x1c, "f" }, MapOpacity = { 0x20, "f" }, Gamma = { 0x28, "f" },
    Exposure = { 0x2c, "f" }, DisplayPopups = { 0x39, "b" }, FoundHUD = { 0x3a, "b" }, CameraStyle = { 0x3c, "i" },
    HUDOffset = { 0x44, "f" }, RumbleEnabled = { 0x4a, "b" }, ChargeBars = { 0x4b, "b" },
    BulletVisibility = { 0x4c, "b" },
}
local OPTION_FIXED = { Fullscreen = true, Filter = false, DebugConsoleEnabled = false, MouseControl = false }
local function option_ptr(spec)
    local m = api.manager()
    if m == nil then return nil end
    local p = ffi.cast("uint8_t *", m) + SETTINGS_BLOCK + spec[1]
    if spec[2] == "f" then return ffi.cast("float *", p) elseif spec[2] == "i" then return ffi.cast("int32_t *", p) end
    return p
end
Options = setmetatable({}, {
    __type = "Options",
    __index = function(_, k)
        local spec = OPTION_AT[k]
        if spec then
            local p = option_ptr(spec)
            if p == nil then return nil end
            if spec[2] == "b" then return p[0] ~= 0 end
            return tonumber(p[0])
        end
        if OPTION_FIXED[k] ~= nil then return OPTION_FIXED[k] end
        P.missing_fn("Options." .. tostring(k))()
        return nil
    end,
    __newindex = function(_, k, v)
        local spec = OPTION_AT[k]
        if not spec then P.missing_fn("Options." .. tostring(k) .. " (write)")(); return end
        local p = option_ptr(spec)
        if p == nil then return end
        if spec[2] == "b" then p[0] = v and 1 or 0 else p[0] = tonumber(v) or 0 end
    end,
})

-- ---------- smaller PC API pieces ----------

-- descriptors are tables here; PC mods see userdata
P.pc_class("RoomDescriptor", desc_mt)

-- GetPtrHash: a number that identifies the native object, equal for every handle of it
function GetPtrHash(o)
    if P.raw_type(o) == "cdata" then return tonumber(ffi.cast("uintptr_t", o)) end
    if P.raw_type(o) == "table" and rawget(o, "_hash") ~= nil then return rawget(o, "_hash") end
    if P.raw_type(o) == "table" and rawget(o, "_p") ~= nil then return tonumber(ffi.cast("uintptr_t", rawget(o, "_p"))) end
    return 0
end

function Level:GetLastRoomDesc() return Level:GetRoomByIdx(Level:GetPreviousRoomIndex()) end
-- Room init 0x5c953c increments VisitedCount on entry, so the first visit reads 1
function Room:IsFirstVisit() local d = Level:GetCurrentRoomDesc(); return d ~= nil and d.VisitedCount <= 1 end
-- LevelStateFlag: a 64-bit word at Game+0x215f0 (add #0x21,lsl 12 + #0x5f0), bit index = the flag's number. Measured:
-- the game's own setters OR 0x80 (compass, 0x6dcc8c), 0x100 (map, 0x6dcaf8) and 0x200 (blue map, 0x6dcbd0) into it,
-- 0x80000 is tested-then-set once per level start (0x5b09f0), 0x10000 is the shovel quest (0x5b4a70), 0x20 damage (0x50d614).
function Level:GetStateFlag(flag)
    local p = gp(0x215f0)
    if p == nil or type(flag) ~= "number" or flag < 0 or flag > 63 then return false end
    return bit.band(ffi.cast("uint32_t *", p)[flag >= 32 and 1 or 0], bit.lshift(1, flag % 32)) ~= 0
end
-- The Ascent is STATE_BACKWARDS_PATH (48): the game's flag bytes start at Game+0x1cf400, so it is bit 0 of
-- the byte at +0x1cf406 (mods.c GAME_ASCENT, which already keys the planetarium chance off it).
function Level:IsAscent() local p = gp(0x1cf406); return p ~= nil and bit.band(p[0], 1) ~= 0 end
-- The mirror world is dimension 1 (Game + 0x21560) on the Downpour / Dross floors; the only other use of
-- dimension 1, the Mines escape, is on stage 4, so the stage tells them apart (docs: Room.IsMirrorWorld)
function Room:IsMirrorWorld()
    local p = gp(0x21560)
    return p ~= nil and ffi.cast("int32_t *", p)[0] == 1 and Level:GetStage() <= 2
end

-- Input.GetActionValue: the game's analog read, 0x8b6728 (input, action, controller, int *device) -> float;
-- the touch sticks answer it with their deflection (the same call the game's own movement makes)
function Input.GetActionValue(action, controller)
    local base = api.base()
    if base == nil then return 0 end
    return tonumber(P.fn(0x8b6728, "float (*)(void *, int, int, int *)")(ffi.cast("uint8_t *", base) + INPUT_MANAGER, action, controller or 0, nil)) or 0
end

-- The mouse is the latest finger the port's buttons did not take (uikit.c shim_touch_pointer); its
-- position is in the render area's units, which is what Isaac.WorldToScreen answers in, so the world
-- position is that map run backwards (it is a scale and an offset).
local pointer_buf = ffi.new("float[3]")
local function pointer()
    local down = api.pointer(pointer_buf) ~= 0
    return pointer_buf[0], pointer_buf[1], down
end
function Input.GetMousePosition(game_coords)
    local x, y = pointer()
    if not game_coords then return Vector(x, y) end
    local o, s = Isaac.WorldToScreen(Vector(0, 0)), Isaac.WorldToScreen(Vector(100, 100))
    local kx, ky = (s.X - o.X) / 100, (s.Y - o.Y) / 100
    if kx == 0 or ky == 0 then return Vector(0, 0) end
    return Vector((x - o.X) / kx, (y - o.Y) / ky)
end
-- mouse button 0 is the finger on the glass; the others do not exist on a touch screen
-- triggered: a finger went down since the last frame this was asked in (uikit.c counts the downs)
local seen_downs, seen_frame, frame_start_downs = 0, -1, 0
function Input.IsMouseBtnPressed(btn) local _, _, d = pointer(); return btn == 0 and d end
function Input.IsMouseBtnTriggered(btn)
    if btn ~= 0 then return false end
    pointer()
    local downs = pointer_buf[2]
    local g = api.game()
    local frame = g ~= nil and i32(g, GAME_FRAME) or 0
    if frame ~= seen_frame then frame_start_downs = seen_downs; seen_frame = frame end
    seen_downs = downs
    return downs ~= frame_start_downs
end
GameObj.ScreenShakeOffset = Vector(0, 0)
