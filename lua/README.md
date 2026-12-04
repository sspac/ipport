# The Lua layer: PC Lua mods on the Android port

The iOS image has no Lua and no mod API. This layer adds both from the outside:

- **the VM**: TeamREPENTOGON's LuaJIT fork (the one PROJECT BABYLON runs on, Lua 5.3
  operators `//`, `|`, `&`, `~`, `<<`, `>>`, fork FFI syntax), built for arm64-v8a and
  linked statically into `libisaacport.so`;
- **the callbacks**: hooks on the game's own functions (`src/lua_hooks.c`) that call
  into Lua with the PC callback ids and arguments;
- **the API**: the PC surface (`Isaac`, `Game()`, `EntityPlayer`, `Vector`, `RegisterMod`
  ...) written in Lua over FFI (`scripts/`), calling the game functions the port has
  already measured through a table of native functions (`src/lua_api.c`).

It is applied on top of the source like the Yama and Fiend Folio layers, after them:

```bash
bash yama/apply_yama.sh <variant>
bash ff/apply_ff.sh
bash lua/apply_lua.sh [ndk-dir]     # default: $ANDROID_NDK_HOME, then $ANDROID_HOME/ndk/27.0.12077973
```

The GitHub workflow runs it as the step "Apply the Lua layer". The runner needs `git`,
`gcc` (DynASM's buildvm runs on the host) and `python3`; the first run clones the fork
at a pinned commit and builds `port/app/src/main/cpp/luajit/` (about a minute).

## Files

| file | what it is |
|---|---|
| `build_luajit.sh` | clones TeamREPENTOGON/LuaJIT at the pinned commit, patches, builds `libluajit.a` with the NDK |
| `tools/luajit_portable.py` | the fork targets Windows x86 only; five patches make it build for arm64 (SEH guards, `<math.h>`, x86-only side-trace helpers, two arm64 immediates: the hotcount add and `PENALTY_SLOTS` 64 off x86, as upstream) |
| `src/lua_port.c` | the VM (started on the frame thread at the first update), mod folder, log, calls into Lua (always `pcall`ed with a traceback) |
| `src/lua_hooks.c` | where the game hands over (see the offsets at its top) |
| `src/lua_api.c` | `struct PortApi`: the native half of the API |
| `src/lua_port.h` | callback ids, `luaport_wants()` |
| `scripts/10_native.lua` | the FFI declaration of `PortApi`, `__PORT` helpers |
| `scripts/15_math.lua` | `Vector`, `Color`, `KColor`, `RNG` |
| `scripts/20_entity.lua` | `Entity`, `EntityPlayer`, `EntityNPC`, `EntityPickup`, `EntityFamiliar`, `EntityProjectile`, `EntityEffect`, `EntityRef` (field offsets of the iOS image) |
| `scripts/30_game.lua` | `Game()`, `Level`, `Room`, `Isaac.*`, `Input`, `Font`, `Sprite`, stub managers |
| `scripts/40_mods.lua` | enums, `RegisterMod`, `AddCallback`, dispatch, mod loading, save data, the on-screen banner |
| `tools/embed.py` | packs `scripts/` into `lua_embedded.h` |
| `test/` | host test (x86-64, no device, no image) |

## For players

Mods go in the port folder, next to `mods/`:

```
Android/media/com.tboi.rebirth/luamods/
    lua-log.txt            written every launch: loaded mods, errors, missing API
    enums.lua              optional: copy resources/scripts/enums.lua from the PC game
    data/<mod>/save1.dat   SaveData / LoadData
    <mod folder>/main.lua  one folder per mod, as on PC
    <mod folder>/disable.it   skips the mod
```

A mod's graphics, sounds and `content/` XML still go through the port's existing
resource installer (`mods/`). The scripts go in `luamods/`.

On screen, the HUD shows "Lua: N mod(s) loaded" for a few seconds and the last errors.
Every API function or callback a mod uses that the port does not have yet is logged
once as `not on the Android port yet: <name>` and returns `nil`; the mod keeps running.

## What works

Every PC (vanilla, non-REPENTOGON) callback id 0..73 is raised except four the game
itself never reaches here (see the end of the table). Callbacks raised (PC ids):

| id | callback | from |
|---|---|---|
| 0 / 69 / 27 | `MC_NPC_UPDATE` / `MC_PRE_NPC_UPDATE` (true skips the game's update) / `MC_POST_NPC_INIT` | Update slot of every NPC class |
| 1 | `MC_POST_UPDATE` | Game::Update (30 per second, as on PC) |
| 2 | `MC_POST_RENDER` | the HUD pass |
| 4 / 31 / 9 | `MC_POST_PEFFECT_UPDATE` / `MC_POST_PLAYER_UPDATE` / `MC_POST_PLAYER_INIT` | Player Update slot |
| 6 / 7 | familiar update / init | Familiar Update slot |
| 35 / 34, 44 / 43 | pickup, projectile update / init | their Update slots |
| 40 / 39, 58 / 57, 48 / 47, 51 / 50, 55 / 54 | tear, bomb, laser, knife, effect update / init | their Update slots, found at run time |
| 8 | `MC_EVALUATE_CACHE` (one call per flag, after the game's own evaluation) | Player::EvaluateItems |
| 11 | `MC_ENTITY_TAKE_DMG` (false cancels), every entity class, players too | TakeDamage slot |
| 18 / 19 | `MC_POST_NEW_LEVEL` / `MC_POST_NEW_ROOM` | before the first game step of the new floor / room |
| 15 | `MC_POST_GAME_STARTED` (`isContinued` true after Continue) | new run, after NEW_LEVEL and NEW_ROOM as on PC; Game::Continue 0x88ba54 |
| 68 / 29 | `MC_POST_ENTITY_KILL` / `MC_POST_NPC_DEATH` | the entity's dead flag, seen after the game step |
| 67 | `MC_POST_ENTITY_REMOVE` (a snapshot: Type, Variant, SubType, Position, GetData...) | the entity left the room's list |
| 25 26 28 30 32 33 36 38 41 42 45 46 49 52 53 56 59 60 | `POST_<class>_RENDER` / `PRE_<class>_COLLISION` (true: no collision, false: collide but skip the class's code) | Render slot 6 / HandleCollision slot 23 |
| 23 / 3 | `MC_PRE_USE_ITEM` (true: not used) / `MC_USE_ITEM` | Player::UseActiveItem 0x580a28 |
| 5 / 10 | `MC_USE_CARD` / `MC_USE_PILL` | Player::UseCard 0x54338c / UsePill 0x53c15c |
| 61 | `MC_POST_FIRE_TEAR` | Player::FireTear 0x50f0a4 |
| 24 | `MC_PRE_ENTITY_SPAWN` ({Type, Variant, SubType[, Seed]} replaces) | Game::Spawn 0x88fcbc, every entity |
| 71 | `MC_PRE_ROOM_ENTITY_SPAWN` ({Type, Variant, SubType} replaces, grid entities too) | Room::SpawnEntity 0x59bee4 |
| 62 / 63 | `MC_PRE_GET_COLLECTIBLE` / `MC_POST_GET_COLLECTIBLE` | ItemPool::GetCollectible 0x877ea8 |
| 20 / 66 | `MC_GET_CARD` / `MC_GET_TRINKET` | ItemPool::GetCard 0x879148 / GetTrinket 0x878c04 |
| 64 / 65 | `MC_GET_PILL_COLOR` / `MC_GET_PILL_EFFECT` | ItemPool::GetPill 0x879b20 / GetPillEffect 0x879bf0 |
| 37 | `MC_POST_PICKUP_SELECTION` ({Variant, SubType} replaces) | the selection 0x715178 inside Pickup::Init 0x716bb4 |
| 13 | `MC_INPUT_ACTION` (entity = the player on that controller) | the input system 0x8b64f8 / 0x8b6600 / 0x8b6728 |
| 12 | `MC_POST_CURSE_EVAL` | after the curse roll of the floor builder 0x6d7d40, before the layout |
| 16 / 17 | `MC_POST_GAME_END` / `MC_PRE_GAME_EXIT` | Game::End 0x88d310 / the way out of the run 0x88d7ac |
| 70 | `MC_PRE_SPAWN_CLEAN_AWARD` (true skips the award) | Room::SpawnClearAward 0x59e6fc |
| 72 | `MC_PRE_ENTITY_DEVOLVE` (true keeps the entity) | Game::DevolveEnemy 0x895180 (the D10) |
| 14 21 22 73 | never: `LEVEL_GENERATOR` (not called on PC either), `GET_SHADER_PARAMS` (no shaders.xml in the iOS game), `EXECUTE_CMD` (no debug console), `PRE_MOD_UNLOAD` (mods are never unloaded) | logged with the reason |

Update and TakeDamage are Entity virtuals (vtable slots 4 and 9): one wrapper serves
every class. The five classes the port measured are hooked at load; any other class
(tears, bombs, lasers, effects, each NPC subclass) the first time one of its objects
is seen in a room (`lua: entity type N vtable ... chained` in logcat).

Filters work as on PC (entity type for NPC callbacks, variant for the others).

API: `RegisterMod`, `mod:AddCallback/AddPriorityCallback/RemoveCallback/SaveData/LoadData/
HasData/RemoveData`, `include`, `require`; `Vector`, `Color`, `KColor`, `RNG`;
`Isaac.GetPlayer/Spawn/RenderText/RenderScaledText/GetTextWidth/DebugString/
ConsoleOutput/WorldToScreen/GetRoomEntities/FindByType/CountEntities/FindInRadius/
GetFrameCount`; `Game():GetPlayer/GetLevel/GetRoom/GetFrameCount/Spawn/Difficulty/
GetNumPlayers/ChangeRoom`; `Level:GetStage/GetStageType/GetCurses/GetCurrentRoomIndex/
GetPreviousRoomIndex/GetStartingRoomIndex/GetCurrentRoomDesc/GetRoomByIdx (a grid index, the
game's own 0x6d4cb8)/GetRooms/ChangeRoom`; `RoomDescriptor.GridIndex/SafeGridIndex/ListIndex/
Flags/Clear/Data/DisplayFlags/VisitedCount` (`RoomConfig.Type/Subtype/Shape`);
`Room:GetType/GetRoomShape/IsClear/GetCenterPos/GetGridIndex/GetGridCollision/
GetGridCollisionAtPos/GetGridWidth/GetGridHeight/GetGridSize/SpawnGridEntity/GetGridEntity/
GetGridEntityFromPos/GetGridPosition/DestroyGrid/RemoveGridEntity/DamageGrid/GetDoor/
GetDoorSlotPosition`; `GridEntity:GetType/GetVariant/GetGridIndex/GetSaveState/GetSprite/
Hurt/Destroy/ToDoor`, `.State/VarData/CollisionClass/Position/Desc`, doors' `.Slot/
Direction/CurrentRoomType/TargetRoomType/TargetRoomIndex`; `Isaac.GetItemConfig()`
(`GetCollectible/GetTrinket/GetCard/GetPillEffect/GetNullItem/IsValidCollectible` and the
lists; item, card and pill fields, `HasTags`), `Isaac.GetItemIdByName/GetTrinketIdByName/
GetCardIdByName/GetPillEffectByName`; `Game():GetItemPool()` (`GetCollectible/
RemoveCollectible/GetCard/GetTrinket/RemoveTrinket/ResetTrinkets/GetPill/GetPillEffect/
GetPoolForRoom` …); `Game():GetSeeds()` and `Seeds.Seed2String`; `Game():GetHUD()`
(`ShowItemText/ShowFortuneText`); `Entity:Kill`; `Input.IsActionPressed/IsActionTriggered/IsButtonPressed/
IsButtonTriggered` (keyboard); `SFXManager():Play/Stop`; `MusicManager():Play/
Crossfade/GetCurrentMusicID`; `Font`, `Sprite`; entity fields, `GetData`, `GetPtrHash`,
`Remove`, `IsActiveEnemy` (the game's own test), the `To*` casts, `TakeDamage`; player
stats and the item, heart and pickup functions. `MC_USE_ITEM` may return `true` (show
the lift animation) or `{Discharge, Remove, ShowAnim}` as on PC.

Enums when `enums.lua` is absent: ModCallbacks, CacheFlag, EntityType, ButtonAction,
EntityFlag, collision classes, Keyboard, RoomShape, RoomType, GridRooms, LevelStage,
StageType, LevelCurse, PickupVariant, DamageFlag, DoorSlot, Direction, PlayerType,
UseFlag, ActiveSlot, CallbackPriority, InputHook, GridEntityType. `json` (`require("json")`). `CollectibleType`, `TrinketType`, `Card`,
`PillEffect`, `SoundEffect` and `Music` need the PC `enums.lua`.

## What is missing (next steps)

These need offsets measured in the game image (`work/isaac.arm64`):

- `HUD:SetVisible/IsVisible` (the HUD's draw path and its visibility byte are not found yet);
- `Entity:Die`; GridEntity subclasses other than doors (`ToRock`, `ToPoop` … and their
  fields), door methods (`Open`, `Close`, `IsOpen` …), `GridEntity:GetRNG`;
- INIT callbacks fire at the entity's first update, NEW_ROOM / NEW_LEVEL
  at the first game step of the room (one step after PC), KILL when the dead flag is
  first seen after a step;
- `RNG` is not bit-identical to the PC game's.

## Adding an API function

1. Find and measure the function in the iOS image (`tools/dis.py`, `tools/xref.py`;
   most PC names map one to one, offsets do not).
2. Add a field at the **end** of `struct PortApi` in `src/lua_api.c` and fill it in
   `luaport_api()`.
3. Add the same field at the same place in the `cdef` of `scripts/10_native.lua`.
   The two lists must stay in the same order.
4. Expose it in the PC shape in `20_entity.lua` / `30_game.lua`.
5. Add a check to `test/mods/a_basic/main.lua` and a fake to `test/host_test.c`.

Adding a callback: a hook in `lua_hooks.c` (vtable slot via `vt_register`, function start
via `chain_start`, which refuses PC-relative first words; when only one call site of a
shared function matters, compare `__builtin_return_address(0)` with that site), an id in
`lua_port.h`, and the id in `RAISED` (plus `FILTER` when it has one) in `40_mods.lua`.

## Notes for the port's maintainers

- `shim_lua_install` runs last among the layers, while the image is still writable;
  its hooks chain after FF's (a slot or a `shim_hook` stub already there is followed,
  not replaced).
- Vtables of classes first seen at run time are written with their page opened and
  closed again (`put_word`, protection read from `/proc/self/maps`).
- Lua can call measured game functions directly: `P.fn(offset, "C type")` and
  `P.virtual(obj, slot, "C type")` (FFI); no C change is needed for those.
- In report builds the '6' trace of `0x88f880` is refused ("a branch at the start")
  because our stub is already there; only that diagnostic counter is lost.
- With no Lua mods registered for a callback, each hook costs one load and one branch.
- The log is written in release builds too: it is what a player can send.

## Host test

```bash
bash lua/test/run_host_test.sh
```

Builds the fork for the host, compiles `lua_port.c` and `lua_api.c` unchanged against a
fake image, loads `test/mods/` (one working mod with ~40 checks, one with a syntax
error, one disabled) and drives eight frames. Expected last line: `HOST TEST: all passed`.
