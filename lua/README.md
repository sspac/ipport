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

Callbacks raised (PC ids):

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
| 15 | `MC_POST_GAME_STARTED` (`isContinued` is always false) | new run, after NEW_LEVEL and NEW_ROOM as on PC |
| 68 / 29 | `MC_POST_ENTITY_KILL` / `MC_POST_NPC_DEATH` | the entity's dead flag, seen after the game step |
| 67 | `MC_POST_ENTITY_REMOVE` (a snapshot: Type, Variant, SubType, Position, GetData...) | the entity left the room's list |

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
GetPreviousRoomIndex/GetStartingRoomIndex/GetCurrentRoomDesc/GetRoomByIdx/GetRooms/
ChangeRoom`; `RoomDescriptor.GridIndex/SafeGridIndex/ListIndex/Flags/Clear/Data`
(`RoomConfig.Type/Subtype/Shape`); `Room:GetType/GetRoomShape/IsClear/GetCenterPos/
GetGridIndex/GetGridCollision/GetGridCollisionAtPos/GetGridWidth/GetGridHeight/
GetGridSize/SpawnGridEntity`; `Input.IsActionPressed/IsActionTriggered/IsButtonPressed/
IsButtonTriggered` (keyboard); `SFXManager():Play/Stop`; `MusicManager():Play/
Crossfade/GetCurrentMusicID`; `Font`, `Sprite`; entity fields, `GetData`, `GetPtrHash`,
`Remove`, `IsActiveEnemy` (the game's own test), the `To*` casts, `TakeDamage`; player
stats and the item, heart and pickup functions.

Enums when `enums.lua` is absent: ModCallbacks, CacheFlag, EntityType, ButtonAction,
EntityFlag, collision classes, Keyboard, RoomShape, RoomType, GridRooms, LevelStage,
StageType, LevelCurse, PickupVariant, DamageFlag, DoorSlot, Direction, PlayerType,
UseFlag, ActiveSlot, CallbackPriority. `CollectibleType`, `TrinketType`, `Card`,
`PillEffect`, `SoundEffect` and `Music` need the PC `enums.lua`.

## What is missing (next steps)

These need offsets measured in the game image (`work/isaac.arm64`):

- callbacks: `USE_ITEM`, `PRE_USE_ITEM`, `USE_CARD`, `USE_PILL`, `PRE_*_COLLISION`,
  per-entity render callbacks, `POST_FIRE_TEAR`, `PRE_GAME_EXIT`, `POST_CURSE_EVAL`,
  `INPUT_ACTION`, `PRE_ENTITY_SPAWN`, `GET_SHADER_PARAMS`, the pool/pickup selection ones;
- `RoomDescriptor.VisitedCount`, `DisplayFlags` and the rest; `Room:GetDoor`, `GetGridEntity`;
- `Entity:Kill/Die`, `ItemConfig`, `ItemPool`, `HUD`, `Seeds`, `Isaac.GetItemIdByName`;
- `isContinued`; INIT callbacks fire at the entity's first update, NEW_ROOM / NEW_LEVEL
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

Adding a callback: a hook in `lua_hooks.c` (vtable slot via `chain_slot`, function start
via `chain_start`, which refuses PC-relative first words), an id in `lua_port.h`, and
the id in `RAISED` (plus `FILTER` when it has one) in `40_mods.lua`.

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
