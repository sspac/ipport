-- Host test mod: exercises the API the way a PC mod does.
local mod = RegisterMod("a_basic-test", 1)
local helper = include("scripts.helper")
local errors = {}
local function check(c, what) if not c then errors[#errors + 1] = what end end

check(helper.answer == 42, "include()")
check(require("scripts.helper").answer == 42, "require() through the mod path")

-- value types
local v = Vector(3, 4)
check(v:Length() == 5, "Vector:Length")
check((v + Vector(1, 1)).X == 4, "Vector +")
check((v * 2).Y == 8 and (2 * v).Y == 8, "Vector *")
check(tostring(Vector(1, 2)) == "Vector(1, 2)", "Vector tostring")
check(Vector(1, 0):Rotated(90):Distance(Vector(0, 1)) < 1e-5, "Vector:Rotated")
local rng = RNG(); rng:SetSeed(55, 35)
local r1 = rng:RandomInt(10); check(r1 >= 0 and r1 < 10, "RNG:RandomInt")
check(Color(1, 0, 0, 1).G == 0, "Color")
check(7 // 2 == 3 and (6 | 1) == 7, "Lua 5.3 operators (the fork)")
local json = require("json")
local jt = json.decode(json.encode({ a = { 1, 2, 3 }, b = "x\n\"y", c = true, d = 1.5 }))
check(jt.a[3] == 3 and jt.b == "x\n\"y" and jt.c == true and jt.d == 1.5, "json round trip")
check(json.decode('{"k":[],"u":"\\u00e9"}').u == "\195\169", "json decode")
check(GridEntityType.GRID_ROCK == 2, "GridEntityType")
-- Android heap pointers carry a tag in the top byte: keys drop it and stay exact
local ffi = require("ffi")
check(__PORT.addr(ffi.cast("void *", 0xb400007aea62ec48ULL)) == 0x7aea62ec48, "tagged pointer key")

local frames, peffect, npc_updates, npc_inits, started, player_inits = 0, 0, 0, 0, 0, 0

mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, function(_, continued)
    started = started + 1
    check(continued == true, "GAME_STARTED isContinued")
end)

mod:AddCallback(ModCallbacks.MC_POST_PLAYER_INIT, function(_, p) player_inits = player_inits + 1 end)

mod:AddCallback(ModCallbacks.MC_POST_UPDATE, function()
    frames = frames + 1
    if frames == 2 then
        local p = Isaac.GetPlayer(0)
        check(p ~= nil, "GetPlayer")
        -- the PC binding's class view (MinimapAPI InstanceOf, save manager __type)
        local function instance_of(o, class) local mc = getmetatable(class); return mc ~= nil and mc.__class == getmetatable(o) end
        check(type(Vector(1, 2)) == "userdata" and type(p) == "userdata", "type() of API objects")
        check(instance_of(Vector(1, 2), Vector) and not instance_of(p, Vector), "InstanceOf Vector")
        check(getmetatable(p).__type == "EntityPlayer" and getmetatable(p).__type:find("Entity") ~= nil, "__type of a player")
        check(instance_of(p, EntityPlayer) and type(getmetatable(EntityPlayer).__class.AddCoins) == "function", "EntityPlayer class")
        check(getmetatable(Vector(0, 0)).__type == "Vector" and getmetatable(RNG()).__type == "RNG", "__type of values")
        check(getmetatable(Game():GetLevel()).__type == "Level" and getmetatable(Level).__class == getmetatable(Game():GetLevel()), "Level class")
        check(type(getmetatable(Level).__class.GetStage) == "function", "Level methods off the class")
        check(getmetatable({}) == nil and type({}) == "table", "plain tables untouched")
        check(REPENTANCE == true, "REPENTANCE")
        check(Isaac.GetEntityTypeByName("Pooter") == 14 and Isaac.GetEntityVariantByName("Pooter") == 1
            and Isaac.GetEntityTypeByName("Gaper") == 10 and Isaac.GetEntityTypeByName("Nobody") == 0
            and Isaac.GetEntityVariantByName("Nobody") == -1, "entity names")
        check(Input.IsButtonPressed(Controller.BUTTON_A, 1) and not Input.IsButtonPressed(Controller.BUTTON_B, 1)
            and Input.IsButtonTriggered(Controller.BUTTON_START, 1) and not Input.IsButtonTriggered(Controller.BUTTON_A, 1)
            and not Input.IsButtonPressed(Controller.BUTTON_A, 2), "pad buttons")
        local spr = Sprite()
        local col = Color(0.5, 1, 1, 0.75, 0.25, 0, 0); col:SetColorize(1, 0, 0, 0.5)
        spr.Color = col
        local back = spr.Color
        check(back.R == 0.5 and back.A == 0.75 and back.RO == 0.25 and back:GetColorize().A == 0.5 and back == col, "Sprite.Color")
        check(Game():IsPaused() == true and Game():GetRoom():GetFrameCount() == 120 - 20, "IsPaused, Room:GetFrameCount")
        check(Game():GetRoom():GetBossID() == 55 and Isaac.GetChallenge() == 12, "Room:GetBossID, GetChallenge")
        check(math.abs(Options.MapOpacity - 0.75) < 1e-6 and math.abs(Options.HUDOffset - 0.5) < 1e-6, "Options read")
        Options.MapOpacity = 0.5
        check(math.abs(Options.MapOpacity - 0.5) < 1e-6 and Options.DebugConsoleEnabled == false, "Options write")
        -- custom callbacks with a string id, GetCallbacks and __matchParams (PC scripts/main.lua)
        local got = {}
        mod:AddCallback("A_BASIC_CUSTOM", function(_, x) got[#got + 1] = "a" .. x end)
        mod:AddPriorityCallback("A_BASIC_CUSTOM", -1, function(_, x) got[#got + 1] = "b" .. x end, 7)
        Isaac.RunCallback("A_BASIC_CUSTOM", 1)
        Isaac.RunCallbackWithParam("A_BASIC_CUSTOM", 8, 2)
        check(table.concat(got, ",") == "b1,a1,a2", "string callback ids " .. table.concat(got, ","))
        local cbs = Isaac.GetCallbacks("A_BASIC_CUSTOM")
        check(#cbs == 2 and cbs[1].Priority == -1 and cbs[1].Param == 7 and cbs[2].Param == -1 and cbs[2].Mod == mod
            and type(cbs[2].Function) == "function", "GetCallbacks entries")
        check(next(Isaac.GetCallbacks("A_BASIC_NONE")) == nil, "GetCallbacks of nothing")
        setmetatable(Isaac.GetCallbacks("A_BASIC_M", true), { __matchParams = function(a, b) return a == nil or b == nil or a[1] == b[1] end })
        local mhits = 0
        mod:AddCallback("A_BASIC_M", function() mhits = mhits + 1 end, { 3 })
        Isaac.RunCallbackWithParam("A_BASIC_M", { 3 }); Isaac.RunCallbackWithParam("A_BASIC_M", { 4 })
        check(mhits == 1, "__matchParams")
        table.sort(Isaac.GetCallbacks(ModCallbacks.MC_POST_UPDATE), function(a, b) return a.Priority < b.Priority end)
        check(p:GetPlayerType() == 0, "GetPlayerType")
        check(p:HasCollectible(7) and not p:HasCollectible(8), "HasCollectible")
        check(p:GetNumCoins() == 5, "GetNumCoins")
        p:AddCoins(1)
        p:AddSoulHearts(2)
        check(math.abs(p.Damage - 3.5) < 1e-6, "Damage read")
        check(p.Position.X == 320, "Position")
        local pos = p.Position; pos.X = 0
        check(p.Position.X == 320, "Position is a copy")
        check(Game():GetFrameCount() == 2, "GetFrameCount " .. Game():GetFrameCount())
        check(Game():GetLevel():GetCurses() == 64, "GetCurses")
        check(type(Game():GetLevel():GetStateFlag(LevelStateFlag.STATE_MAP_EFFECT)) == "boolean", "GetStateFlag")
        check(Game():GetRoom():GetGridWidth() == 15, "GetGridWidth")
        check(Game():GetRoom():GetGridIndex(Vector(80, 40)) == 17, "GetGridIndex")
        check(Input.IsActionPressed(ButtonAction.ACTION_BOMB, 0), "IsActionPressed")
        check(Input.IsButtonPressed(Keyboard.KEY_A, 0) and Input.IsButtonTriggered(Keyboard.KEY_A, 0)
              and not Input.IsButtonPressed(Keyboard.KEY_B, 0), "IsButtonPressed / Keyboard")
        local e = Isaac.Spawn(EntityType.ENTITY_PICKUP, 20, 1, Vector(200, 200), Vector(0, 0), p)
        check(e and e.Type == 5 and e:ToPickup() ~= nil and e:ToNPC() == nil, "Isaac.Spawn + casts")
        check(#Isaac.FindByType(10) == 1, "FindByType")
        check(#Isaac.GetRoomEntities() >= 2, "GetRoomEntities")
        local d = p:GetData(); d.mark = "x"
        check(Isaac.GetPlayer(0):GetData().mark == "x", "GetData persists")
        check(p:GetPtrHash() == Isaac.GetPlayer(0):GetPtrHash(), "GetPtrHash")
        check(p.ControlsEnabled == true, "ControlsEnabled starts on")
        p.ControlsEnabled = false
        check(p.ControlsEnabled == false, "ControlsEnabled off")
        p.ControlsEnabled = true
        check(p.ControlsEnabled == true, "ControlsEnabled back on")
        SFXManager():Play(1)
        Game():GetHUD():SetVisible(false)   -- not on the port: logged, returns nil
        mod:SaveData("hello")
        check(mod:HasData() and mod:LoadData() == "hello", "SaveData / LoadData")
    end
end)

mod:AddCallback(ModCallbacks.MC_POST_PEFFECT_UPDATE, function(_, p) peffect = peffect + 1 end)

mod:AddCallback(ModCallbacks.MC_POST_NPC_INIT, function(_, npc) npc_inits = npc_inits + 1 end, 10)

mod:AddCallback(ModCallbacks.MC_NPC_UPDATE, function(_, npc)
    npc_updates = npc_updates + 1
    npc.Velocity = Vector(1.5, 0)
    check(npc.State == (npc_updates == 1 and 0 or 3), "NPC.State")
    npc.State = 3
end, 10)

mod:AddCallback(ModCallbacks.MC_NPC_UPDATE, function() error("must not run: filtered to type 11") end, 11)

mod:AddCallback(ModCallbacks.MC_EVALUATE_CACHE, function(_, p, flag)
    if flag == CacheFlag.CACHE_DAMAGE then p.Damage = p.Damage + 2 end
end)

mod:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG, function(_, e, amount, flags, src, cd)
    check(src.Entity and src.Entity.Type == 1, "TAKE_DMG source")
    check(amount == 2, "TAKE_DMG amount")
    return false
end)

mod:AddCallback(ModCallbacks.MC_GET_SHADER_PARAMS, function() end)   -- never raised: logged with the reason

local new_rooms, new_levels, order, kills, deaths, removed = 0, 0, {}, 0, 0, 0
mod:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, function()
    new_rooms = new_rooms + 1; order[#order + 1] = "room"
    if new_rooms > 1 then return end
    check(Game():GetLevel():GetCurrentRoomIndex() == 84, "GetCurrentRoomIndex")
    local d = Game():GetLevel():GetCurrentRoomDesc()
    check(d and d.GridIndex == 84 and d.SafeGridIndex == 84 and d.Data.Type == RoomType.ROOM_DEFAULT
          and d.Data.Shape == RoomShape.ROOMSHAPE_1x1, "GetCurrentRoomDesc")
    check(Game():GetLevel():GetRooms().Size == 2, "GetRooms")
    check(#Game():GetLevel():GetRooms() == 2, "GetRooms length operator")
    check(Isaac.GetChallengeIdByName("High Brow") == 2 and Isaac.GetChallengeIdByName("Nope") == -1, "GetChallengeIdByName")
    check(Isaac.GetChallengeIdByName("Mod Challenge") == 46, "GetChallengeIdByName for a mod challenge")
    local rc = Game():GetLevel():GetRooms():Get(0).Data
    check(rc.Variant == 7 and rc.Difficulty == 3 and rc.Weight == 2.5 and rc.Width == 13 and rc.Height == 7, "RoomConfig scalar fields")
    check(rc.Name == "Start Room" and rc.StageID == 5 and rc.Mode == 1 and rc.Doors == 5, "RoomConfig Name/StageID/Mode/Doors")
    Game():StartRoomTransition(84, -1, 3)
    local d0 = Game():GetLevel():GetRooms():Get(0)
    check(d0.SpawnSeed == 0x11 and d0.DecorationSeed == 0x22 and d0.AwardSeed == 0x33, "RoomDescriptor seeds")
    local ri = Game():GetLevel():GetRandomRoomIndex(false, 7)
    check(ri == Game():GetLevel():GetRandomRoomIndex(false, 7) and type(ri) == "number" and ri >= 0, "GetRandomRoomIndex is deterministic")
    local sp = rc.Spawns:Get(0)
    check(rc.Spawns.Size == 1 and #rc.Spawns == 1 and sp.X == 4 and sp.Y == 5 and sp.EntryCount == 2 and rc.Spawns:Get(1) == nil, "RoomConfig.Spawns")
    local e1, e2 = sp:PickEntry(0), sp:PickEntry(0.99)
    check(e1.Type == 10 and e1.Variant == 1 and e1.Subtype == 2 and e1.Weight == 1.5 and e2.Type == 20, "RoomConfig entries")
    check(CollectibleType.COLLECTIBLE_SAD_ONION == 1 and Challenge.CHALLENGE_NULL == 0
          and UseFlag.USE_NOANIM == 1 and EntityFlag.FLAG_FRIENDLY == 1 << 29 and Card.CARD_HERMIT == 10, "enums")
    local tf = TearFlags.TEAR_SPECTRAL | TearFlags.TEAR_HOMING
    check(tf & TearFlags.TEAR_HOMING == TearFlags.TEAR_HOMING and tf & TearFlags.TEAR_PIERCING == TearFlags.TEAR_NORMAL
          and (TEARFLAG(70) | tf) & TEARFLAG(70) == TEARFLAG(70), "BitSet128")
    do
        local pl = Isaac.GetPlayer(0)
    assert(type(SFXManager().IsPlaying) == "function" and Isaac.GetPlayer(0):GetOtherTwin() == nil, "SFX IsPlaying, GetOtherTwin")
        pl.TearFlags = pl.TearFlags | TearFlags.TEAR_HOMING | TEARFLAG(70)
        check(pl.TearFlags & TearFlags.TEAR_HOMING == TearFlags.TEAR_HOMING and pl.TearFlags & TEARFLAG(70) == TEARFLAG(70), "player TearFlags")
        pl.TearFlags = TearFlags.TEAR_NORMAL
    end
    check(Game():IsGreedMode() == true and Game():GetLevel():GetAbsoluteStage() == 2 * Game():GetLevel():GetStage() - 1
          and Isaac.GetChallenge() == 12, "greed / absolute stage / challenge")
    local room = Game():GetRoom()
    local rock = room:GetGridEntity(20)
    check(rock and rock:GetType() == GridEntityType.GRID_ROCK and rock:GetGridIndex() == 20 and rock.State == 1
          and rock.Desc.Type == 2 and room:GetGridEntity(21) == nil and room:GetGridEntity(999) == nil, "GetGridEntity")
    local gp = room:GetGridPosition(20)
    check(rock.Position.X == gp.X and gp.X == 40 + 5 * 40 and gp.Y == 120 + 1 * 40, "grid position")
    rock:Hurt(3); rock:Destroy(true); rock.State = 4
    local door = room:GetDoor(DoorSlot.UP0)
    check(door and door.Slot == 1 and door.TargetRoomIndex == 71 and door.TargetRoomType == RoomType.ROOM_TREASURE
          and door.CurrentRoomType == RoomType.ROOM_DEFAULT and door.Direction == Direction.UP
          and room:GetDoor(0) == nil and rock:ToDoor() == nil and room:GetGridEntity(7):ToDoor() == door
          and room:GetDoorSlotPosition(1).X == 40 + 7 * 40, "GetDoor")
    local lv = Game():GetLevel()
    local r71 = lv:GetRoomByIdx(71)
    check(r71 and r71.ListIndex == 1 and r71.GridIndex == 71 and r71.DisplayFlags == 5 and r71.VisitedCount == 2
          and lv:GetRoomByIdx(lv:GetCurrentRoomIndex()).ListIndex == 0 and lv:GetRoomByIdx(-100).GridIndex == 84
          and lv:GetRoomByIdx(5).ListIndex == nil, "GetRoomByIdx by grid index")
    r71.DisplayFlags = 1
    check(lv:GetRoomByIdx(71).DisplayFlags == 1, "DisplayFlags write")
end)
mod:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL, function() new_levels = new_levels + 1; order[#order + 1] = "level" end)
mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, function() order[#order + 1] = "started" end)
mod:AddCallback(ModCallbacks.MC_POST_ENTITY_KILL, function(_, e) kills = kills + 1 end, 10)
mod:AddCallback(ModCallbacks.MC_POST_NPC_DEATH, function(_, e) deaths = deaths + 1 end)
mod:AddCallback(ModCallbacks.MC_POST_ENTITY_REMOVE, function(_, e)
    removed = removed + 1
    check(e.Type == 5 and e.Variant == 20 and not e:Exists(), "REMOVE snapshot")
end)
local npc_renders, collided = 0, 0
mod:AddCallback(ModCallbacks.MC_POST_NPC_RENDER, function(_, npc, offset)
    npc_renders = npc_renders + 1
    check(offset and offset.X == 0, "NPC_RENDER offset")
end, 10)
mod:AddCallback(ModCallbacks.MC_PRE_NPC_COLLISION, function(_, npc, other, low) collided = collided + 1 end)
mod:AddCallback(ModCallbacks.MC_PRE_PLAYER_COLLISION, function(_, p, other, low)
    check(other and other.Type == 10 and low == false, "PLAYER_COLLISION args")
    return true
end)
local used = {}
mod:AddCallback(ModCallbacks.MC_PRE_USE_ITEM, function(_, item, rng, p, flags, slot, var)
    check(rng and rng:RandomInt(10) >= 0 and p.Type == 1, "PRE_USE_ITEM args")
    return true
end, 45)
mod:AddCallback(ModCallbacks.MC_USE_ITEM, function(_, item, rng, p, flags, slot) used[#used + 1] = "item" .. item end, 105)
mod:AddCallback(ModCallbacks.MC_USE_ITEM, function() error("filtered: not item 105") end, 106)
mod:AddCallback(ModCallbacks.MC_USE_ITEM, function() return {Discharge = false, Remove = true} end, 107)
mod:AddCallback(ModCallbacks.MC_USE_ITEM, function() return true end, 108)
mod:AddCallback(ModCallbacks.MC_USE_CARD, function(_, card, p, flags) used[#used + 1] = "card" .. card end)
mod:AddCallback(ModCallbacks.MC_USE_PILL, function(_, effect, p, flags) used[#used + 1] = "pill" .. effect end, 2)
mod:AddCallback(ModCallbacks.MC_PRE_ENTITY_SPAWN, function(_, t, v, st, pos, vel, spawner, seed)
    check(pos.X == 10 and pos.Y == 20 and spawner == nil, "PRE_ENTITY_SPAWN args")
    if t == 5 and v == 100 then return { 5, 350, 2 } end
end)
mod:AddCallback(ModCallbacks.MC_PRE_GET_COLLECTIBLE, function(_, pool, decrease, seed)
    check(decrease == true and seed == 77, "PRE_GET_COLLECTIBLE args")
    if pool == 3 then return 245 end
end)
mod:AddCallback(ModCallbacks.MC_POST_GET_COLLECTIBLE, function(_, sel, pool, decrease, seed)
    if sel == 118 then return 1 end
end)
mod:AddCallback(ModCallbacks.MC_GET_CARD, function(_, rng, card, playing, runes, only)
    check(rng:RandomInt(5) >= 0 and card == 5 and playing and runes and not only, "GET_CARD args")
end)
mod:AddCallback(ModCallbacks.MC_GET_PILL_EFFECT, function(_, effect, colour)
    if effect == 2 and colour == 4 then return 7 end
end)
mod:AddCallback(ModCallbacks.MC_INPUT_ACTION, function(_, ent, hook, action)
    check(ent and ent.Type == 1 and action == 4, "INPUT_ACTION args")
    return false
end, InputHook.IS_ACTION_TRIGGERED)
mod:AddCallback(ModCallbacks.MC_INPUT_ACTION, function(_, ent, hook, action) return 0.5 end, InputHook.GET_ACTION_VALUE)
mod:AddCallback(ModCallbacks.MC_POST_CURSE_EVAL, function(_, curses) return curses | LevelCurse.CURSE_OF_THE_LOST end)
local ends = {}
mod:AddCallback(ModCallbacks.MC_POST_GAME_END, function(_, over) ends[#ends + 1] = "end" .. tostring(over) end)
mod:AddCallback(ModCallbacks.MC_PRE_GAME_EXIT, function(_, save) ends[#ends + 1] = "exit" .. tostring(save) end)
mod:AddCallback(ModCallbacks.MC_PRE_SPAWN_CLEAN_AWARD, function(_, rng, pos)
    check(rng:GetSeed() == 12345 and pos.X == 320 and pos.Y == 280, "PRE_SPAWN_CLEAN_AWARD args")
    return true
end)
mod:AddCallback(ModCallbacks.MC_POST_PICKUP_SELECTION, function(_, pickup, v, st)
    check(pickup ~= nil and v == 20, "POST_PICKUP_SELECTION args")
    if v == 20 then return { 10, 3 } end
end)
mod:AddCallback(ModCallbacks.MC_PRE_ENTITY_DEVOLVE, function(_, e) return e ~= nil end)
mod:AddCallback(ModCallbacks.MC_PRE_ROOM_ENTITY_SPAWN, function(_, t, v, st, grid, seed)
    check(grid == 52 and seed == 99, "PRE_ROOM_ENTITY_SPAWN args")
    if t == 10 then return { 13, 0, 0 } end
end)
do
    local item = Isaac.GetItemConfig():GetCollectible(1)
    check(item and item.Name == "The Sad Onion" and item.Quality == 1 and item.ShopPrice == 15, "ItemConfig item")
    check(item:IsCollectible() and item:HasTags(ItemConfig.TAG_TEARS_UP) and item:HasTags(ItemConfig.TAG_NO_EDEN)
        and not item:HasTags(ItemConfig.TAG_QUEST), "ItemConfigItem tags")
    check(Isaac.GetItemIdByName("The Sad Onion") == 1 and Isaac.GetItemIdByName("nope") == -1, "GetItemIdByName")
    local card = Isaac.GetItemConfig():GetCard(5)
    check(card and card.Name == "The Hermit" and card:IsCard() and not card:IsRune()
        and Isaac.GetCardIdByName("10_TheHermit") == 5 and Isaac.GetCardIdByName("The Hermit") == 5, "card config")
    local pill = Isaac.GetItemConfig():GetPillEffect(3)
    check(pill and pill.EffectClass == 3 and pill.EffectSubClass == 2 and Isaac.GetPillEffectByName("Bad Trip") == 3, "pill config")
    check(Isaac.GetItemConfig():GetCollectible(2) == nil and Isaac.GetItemConfig():GetCollectibles().Size == 2, "ItemConfig list")
    check(Game():GetItemPool():GetCollectible(0, true, 5) == 33, "ItemPool:GetCollectible")
    Game():GetHUD():ShowFortuneText("short line", "a line longer than twenty-two bytes")
    check(Game():GetItemPool():GetPoolForRoom(2, 1) == 1 and Game():GetItemPool():GetPoolForRoom(40, 1) == -1, "GetPoolForRoom")
    local sd = Game():GetSeeds()
    -- expected strings from the game's own 0x5722c4 run in an emulator
    check(sd:GetStartSeed() == 12345 and sd:GetStartSeedString() == "B91Y 9THH", "Seeds start " .. sd:GetStartSeedString())
    check(Seeds.Seed2String(1) == "B911 99AC" and Seeds.Seed2String(3141592653) == "0W13 XND3"
        and Seeds.Seed2String(4294967295) == "8AJJ AAYH" and Seeds.Seed2String(2882400018) == "YSTK BVV9", "Seed2String")
    Game():GetHUD():ShowItemText("Hola", "desde Lua")
    check(sd:HasSeedEffect(10) and not sd:HasSeedEffect(3), "HasSeedEffect")
end
local prio = {}
mod:AddPriorityCallback(ModCallbacks.MC_POST_UPDATE, CallbackPriority.LATE, function() prio[#prio + 1] = "late" end)
mod:AddPriorityCallback(ModCallbacks.MC_POST_UPDATE, CallbackPriority.EARLY, function() prio[#prio + 1] = "early" end)

local rendered = 0
mod:AddCallback(ModCallbacks.MC_POST_RENDER, function()
    rendered = rendered + 1
    Isaac.RenderText("hello from lua", 50, 50, 1, 1, 1, 1)
    if rendered == 8 then
        check(frames == 8, "POST_UPDATE count " .. frames)
        check(peffect == 8, "PEFFECT count " .. peffect)
        check(npc_updates == 8, "NPC_UPDATE count " .. npc_updates)
        check(npc_inits == 1, "NPC_INIT once " .. npc_inits)
        check(started == 1, "GAME_STARTED once " .. started)
        check(player_inits == 1, "PLAYER_INIT once " .. player_inits)
        check(new_levels == 1 and new_rooms == 2, "NEW_LEVEL / NEW_ROOM counts " .. new_levels .. " " .. new_rooms)
        check(table.concat(order, ",", 1, 3) == "level,room,started", "PC order " .. table.concat(order, ","))
        check(kills == 1 and deaths == 1, "KILL / NPC_DEATH " .. kills .. " " .. deaths)
        check(removed == 1, "REMOVE " .. removed)
        check(table.concat(ends, ",") == "endtrue,exittrue", "GAME_END / GAME_EXIT " .. table.concat(ends, ","))
        check(table.concat(used, ",") == "item105,card1,pill2", "USE_* " .. table.concat(used, ","))
        check(npc_renders >= 7 and collided == 1, "NPC_RENDER / NPC_COLLISION " .. npc_renders .. " " .. collided)
        if os.getenv("DUMP_API") then local ok, e = pcall(dofile, "/tmp/dump.lua"); pcall(dofile, "/tmp/dump2.lua"); if not ok then Isaac.DebugString("dump failed " .. tostring(e)) end end
        check(prio[1] == "early" and prio[2] == "late", "priority order")
        -- the game's own RNG, bit for bit (hand-computed from 0x76f970 for seed 1, shift index 35)
        local rr = RNG(); rr:SetSeed(1, 35)
        check(rr:Next() == 517 and rr:Next() == 270405 and rr:Next() == 135692889, "RNG sequence differs from the game's")
        if #errors == 0 then Isaac.DebugString("[a_basic-test] OK")
        else Isaac.DebugString("[a_basic-test] FAILED: " .. table.concat(errors, "; ")) end
    end
end)

-- smaller PC API pieces
assert(type(GetPtrHash) == "function" and GetPtrHash(Isaac.GetPlayer(0)) == GetPtrHash(Isaac.GetPlayer(0)) and GetPtrHash(Isaac.GetPlayer(0)) ~= 0, "GetPtrHash")
assert(Isaac.GetSoundIdByName("Boom") == 1 and Isaac.GetSoundIdByName("Nope") == -1, "GetSoundIdByName")
assert(Game().ScreenShakeOffset.X == 0, "ScreenShakeOffset")
assert(Input.GetMousePosition().X == 100 and Input.GetMousePosition().Y == 50, "GetMousePosition")
assert(Input.IsMouseBtnPressed(0) and not Input.IsMouseBtnPressed(1), "mouse button")
local mv = Isaac.GetPlayer(0):GetMovementInput()
assert(mv.X == 0.5 and mv.Y == -1, "GetMovementInput " .. tostring(mv))
assert(type(Game():GetLevel():IsAscent()) == "boolean" and type(Game():GetRoom():IsMirrorWorld()) == "boolean", "ascent / mirror")

-- ascent byte and mirror dimension
assert(Game():GetLevel():IsAscent() == false and Game():GetRoom():IsMirrorWorld() == false, "ascent / mirror off")

-- status-effect adders exist on every entity (the game's own functions run on the device)
do
    local e = Isaac.GetPlayer(0)
    for _, n in ipairs({ "AddItemWisp", "GetLastParent", "HasCommonParentWithEntity", "AddVelocity", "HasFullHealth", "AddHealth", "Die", "GetColor", "SetSpriteFrame", "UseActiveItem", "UseCard", "UsePill", "FullCharge", "GetActiveCharge", "GetBatteryCharge", "SetActiveCharge", "DischargeActiveItem", "AddBlueFlies", "AddBlueSpider", "AddEternalHearts", "AddBrokenHearts", "GetEternalHearts", "GetBrokenHearts", "AddFreeze", "AddPoison", "AddSlowing", "AddCharmed", "AddConfusion", "AddFear", "AddBurn" }) do
        assert(type(e[n]) == "function", "missing Entity:" .. n)
    end
end

-- derived room geometry exists and is self-consistent
do
    local room = Game():GetRoom()
    for _, n in ipairs({ "GetTopLeftPos", "GetBottomRightPos", "IsLShapedRoom", "IsPositionInRoom", "GetClampedPosition", "GetClampedGridIndex", "GetAliveEnemiesCount" }) do
        assert(type(room[n]) == "function", "missing Room:" .. n)
    end
end

-- ids by name: an unknown name is -1; a vanilla curse name maps to the PC id (bit index + 1)
assert(Isaac.GetMusicIdByName("No Such Track") == -1, "GetMusicIdByName unknown")
assert(Isaac.GetCurseIdByName("No Such Curse") == -1, "GetCurseIdByName unknown")
assert(Isaac.GetCurseIdByName("Curse of the Unknown") == 4, "GetCurseIdByName vanilla")

-- sprite state readers exist
do
    local sp = Sprite()
    for _, n in ipairs({ "GetAnimation", "GetOverlayAnimation", "IsPlaying", "IsOverlayPlaying", "IsFinished", "IsOverlayFinished", "GetOverlayFrame", "Stop" }) do
        assert(type(sp[n]) == "function", "missing Sprite:" .. n)
    end
end

-- derived Level / Game / Isaac helpers
do
    local lvl = Game():GetLevel()
    for _, n in ipairs({ "GetRoomCount", "GetCurrentRoom", "IsAltStage" }) do assert(type(lvl[n]) == "function", "missing Level:" .. n) end
    assert(Game():GetNearestPlayer(Vector(0, 0)) ~= nil, "GetNearestPlayer")
    for _, n in ipairs({ "ScreenToWorld", "WorldToScreenDistance", "ScreenToWorldDistance", "GetTime", "CountEnemies" }) do assert(type(Isaac[n]) == "function", "missing Isaac." .. n) end
end

-- Seeds helpers
do
    local sd = Game():GetSeeds()
    assert(sd:IsStringValidSeed("ABCD EFGH") == true and sd:IsStringValidSeed("ABCD EFGI") == false and sd:IsStringValidSeed("ABC") == false, "IsStringValidSeed")
    assert(type(sd:CountSeedEffects()) == "number", "CountSeedEffects")
end

-- what MinimapAPI needs to draw: HUD visible, a screen size, an effects object that answers
do
    assert(Game():GetHUD():IsVisible() == true, "HUD:IsVisible")
    assert(type(Isaac.GetScreenWidth()) == "number" and Isaac.GetScreenWidth() > 0, "Isaac.GetScreenWidth")
    assert(type(Isaac.GetScreenHeight()) == "number" and Isaac.GetScreenHeight() > 0, "Isaac.GetScreenHeight")
    local fx = Isaac.GetPlayer(0):GetEffects()
    local pl = Isaac.GetPlayer(0)
    assert(type(pl.AddMinisaac) == "function" and type(pl.GetRottenHearts) == "function" and type(pl.GetGoldenHearts) == "function", "heart/minisaac fns")
    local r1 = pl:GetCollectibleRNG(1); assert(r1 == pl:GetCollectibleRNG(1) and r1 ~= pl:GetCollectibleRNG(2) and r1:RandomInt(10) < 10, "GetCollectibleRNG")
    fx:AddNullEffect(5, false, 2); fx:RemoveNullEffect(5)
    local fl = fx:GetEffectsList()
    assert(fl.Size == 2 and fl:Get(0).Count == 1 and fl:Get(1).Count == 2 and fx:GetNullEffect(9).Count == 1 and fx:GetNullEffect(4) == nil, "null effects list")
    fx:ClearEffects()
    assert(fx:HasTrinketEffect(1) and fx:GetTrinketEffectNum(1) == 1 and not fx:HasTrinketEffect(2) and fx:GetCollectibleEffectNum(3) == 2 and not fx:HasCollectibleEffect(1) and fx:GetCollectibleEffectNum(99) == 0, "collectible and trinket effects")
    assert(fx:HasNullEffect(5) and fx:GetNullEffectNum(5) == 2 and fx:HasNullEffect(9) and not fx:HasNullEffect(4), "null effects")
end
