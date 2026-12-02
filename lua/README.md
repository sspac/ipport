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
| 0 / 69 | `MC_NPC_UPDATE` / `MC_PRE_NPC_UPDATE` (true skips the game's update) | NPC vtable Update |
| 1 | `MC_POST_UPDATE` | Game::Update (30 per second, as on PC) |
| 2 | `MC_POST_RENDER` | the HUD pass |
| 4 / 31 | `MC_POST_PEFFECT_UPDATE` / `MC_POST_PLAYER_UPDATE` | Player vtable Update |
| 6 / 7 | `MC_FAMILIAR_UPDATE` / `MC_FAMILIAR_INIT` | Familiar vtable Update |
| 8 | `MC_EVALUATE_CACHE` (one call per flag, after the game's own evaluation) | Player::EvaluateItems |
| 9 | `MC_POST_PLAYER_INIT` | first update of a new player |
| 11 | `MC_ENTITY_TAKE_DMG` (false cancels) | NPC vtable TakeDamage |
| 15 | `MC_POST_GAME_STARTED` (`isContinued` is always false) | new run detected at update |
| 27 | `MC_POST_NPC_INIT` | first update of a new NPC |
| 34 / 35 | `MC_POST_PICKUP_INIT` / `MC_POST_PICKUP_UPDATE` | Pickup vtable Update |
| 43 / 44 | `MC_POST_PROJECTILE_INIT` / `MC_POST_PROJECTILE_UPDATE` | Projectile vtable Update |

Filters work as on PC (entity type for NPC callbacks, variant for the others).

API: `RegisterMod`, `mod:AddCallback/RemoveCallback/SaveData/LoadData/HasData/RemoveData`,
`include`, `require`; `Vector` (all operators and methods), `Color`, `KColor`, `RNG`;
`Isaac.GetPlayer/Spawn/RenderText/RenderScaledText/GetTextWidth/DebugString/
ConsoleOutput/WorldToScreen/GetRoomEntities/FindByType/CountEntities/FindInRadius/
GetFrameCount/GetPlayerTypeByName(stub)`; `Game():GetPlayer/GetLevel/GetRoom/
GetFrameCount/Spawn/Difficulty/GetNumPlayers`; `Level:GetStage/GetStageType/GetCurses`;
`Room:GetGridIndex/GetGridCollision/GetGridCollisionAtPos/GetGridWidth/GetGridHeight/
GetGridSize/SpawnGridEntity`; `Input.IsActionPressed/IsActionTriggered`; `Font`, `Sprite`
(Load, Play, SetFrame, Update, Render, ReplaceSpritesheet, LoadGraphics, Scale);
entity fields (Position, Velocity, HitPoints, Type/Variant/SubType, flags, ...),
`GetData`, `GetPtrHash`, the `To*` casts, `TakeDamage` (NPCs); player stats (Damage,
MaxFireDelay, ShotSpeed, TearRange, MoveSpeed, Luck, CanFly, TearFlags low 64 bits),
`HasCollectible`, `GetCollectibleNum`, `AddCollectible`, `RemoveCollectible`,
`AddTrinket`, `AddCard`, `GetTrinketMultiplier`, `Add*Hearts`, `AddCoins/Bombs/Keys`,
`Get*`, `AddCacheFlags`, `EvaluateItems`, `Teleport`.

## What is missing (next steps)

- callbacks: `POST_NEW_ROOM`, `POST_NEW_LEVEL`, player `TakeDamage`, `USE_ITEM`,
  `USE_CARD`, `USE_PILL`, `PRE_*_COLLISION`, per-entity render callbacks,
  `POST_ENTITY_REMOVE/KILL`, `PRE_GAME_EXIT`, `GET_SHADER_PARAMS`;
- `Isaac.GetItemIdByName` and the other lookups by name (they need the XML tables of
  the loaded mods, which the resource installer does not expose yet);
- `ItemConfig`, `ItemPool`, `SFXManager`, `MusicManager`, `HUD`, `Seeds` are stubs;
- `Entity:Remove/Kill`, `Die`, `AddVelocity`;
- `RNG` is a correct xorshift, but not bit-identical to the PC game's;
- `isContinued` is always false; INIT callbacks fire at the entity's first update
  rather than inside its constructor;
- Lua 5.3 bit operators on cdata are untested on a device (they pass on x86-64).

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
