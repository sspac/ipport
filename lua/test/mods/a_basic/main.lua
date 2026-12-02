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

local frames, peffect, npc_updates, npc_inits, started, player_inits = 0, 0, 0, 0, 0, 0

mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, function(_, continued)
    started = started + 1
    check(continued == false, "GAME_STARTED arg")
end)

mod:AddCallback(ModCallbacks.MC_POST_PLAYER_INIT, function(_, p) player_inits = player_inits + 1 end)

mod:AddCallback(ModCallbacks.MC_POST_UPDATE, function()
    frames = frames + 1
    if frames == 2 then
        local p = Isaac.GetPlayer(0)
        check(p ~= nil, "GetPlayer")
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
        SFXManager():Play(1)            -- not on the port: logged, returns nil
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

mod:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, function() end)   -- not raised yet: logged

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
        if #errors == 0 then Isaac.DebugString("[a_basic-test] OK")
        else Isaac.DebugString("[a_basic-test] FAILED: " .. table.concat(errors, "; ")) end
    end
end)
