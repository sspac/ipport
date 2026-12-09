/*
 * Lua layer: the VM and the mods.
 *
 * One LuaJIT state (TeamREPENTOGON's fork, the one PROJECT BABYLON is built
 * on: Lua 5.3 syntax, FFI structs with explicit field offsets). It is created
 * lazily on the frame thread, at the first game step after the port folder is
 * known, so it never runs during the image load. Every call into Lua is a
 * lua_pcall with a traceback handler: a broken mod writes its error to
 * <port folder>/luamods/lua-log.txt (always, in the release build too - it is
 * what a modder needs) and the game carries on.
 *
 * The Lua side (lua/scripts, embedded at build time as lua_embedded.h) defines
 * the API and the global __PORT table with the entry points called here:
 *   __PORT.Start()                       load the mods in luamods/
 *   __PORT.Update()                      MC_POST_UPDATE (and the run-start / init detection)
 *   __PORT.Render()                      MC_POST_RENDER
 *   __PORT.Entity(cb, entity) -> bool    the per-entity callbacks
 *   __PORT.Cache(player, flag)           MC_EVALUATE_CACHE
 *   __PORT.Damage(e, amount, flags, source, countdown) -> bool   false cancels the hit
 * Which callbacks have handlers is mirrored in g_luaport_wants (the Lua side
 * sets it through the API struct), so a hook with nobody listening costs
 * nothing.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>
#include <android/log.h>
#include "lua.h"
#include "lauxlib.h"
#include "lualib.h"
#include "luajit.h"
#include "lua_port.h"
#include "lua_embedded.h"

#define LOG(...) __android_log_print(ANDROID_LOG_INFO, "isaac", __VA_ARGS__)

unsigned char g_luaport_wants[LUACB_MAX];

/*
 * EntityPlayer.ControlsEnabled = false: a bit per controller index. The game's own reads of that player's shoot
 * actions (inside Player::Update, 0x51e854..0x524458: the held reads 0x5214a4.. and the triggered 0x521d44..) answer
 * "not pressed" while the bit is set (lua_hooks.c). A mod's own Input queries are not those reads and are not touched,
 * as on the PC, where the menus of mods keep reading the keys of a player whose controls are off.
 */
unsigned luaport_controls_off;
void luaport_set_controls(int controller, int enabled) {
    if (controller < 0 || controller > 31) return;
    if (enabled) luaport_controls_off &= ~(1u << controller);
    else luaport_controls_off |= 1u << controller;
}

static unsigned char *g_base;
static char g_dir[512];            /* <port folder>/luamods */
static FILE *g_logf;
static lua_State *L;
static int g_state;                /* 0 not tried, 1 running, -1 off */
static int g_have_update;
static int g_depth;                /* nested calls (a callback that hurts an entity runs TakeDamage again) */
static int r_render_entity = LUA_NOREF, r_collision = LUA_NOREF, r_use = LUA_NOREF, r_pre_spawn = LUA_NOREF, r_pool = LUA_NOREF, r_input = LUA_NOREF, r_selection = LUA_NOREF, r_room_spawn = LUA_NOREF;
static int r_pre_update = LUA_NOREF, r_update = LUA_NOREF, r_render = LUA_NOREF, r_entity = LUA_NOREF, r_cache = LUA_NOREF, r_damage = LUA_NOREF;

void luaport_set_base(unsigned char *base) { g_base = base; }
unsigned char *luaport_base(void) { return g_base; }
const char *luaport_dir(void) { return g_dir; }
void luaport_hooks_ready(int have_update) { g_have_update = have_update; }

void luaport_log(const char *line) {
    LOG("lua: %s", line);
    if (!g_logf && g_dir[0]) {
        char path[600];
        snprintf(path, sizeof(path), "%s/lua-log.txt", g_dir);
        g_logf = fopen(path, "w");                 /* one log per launch */
    }
    if (g_logf) { fputs(line, g_logf); fputc('\n', g_logf); fflush(g_logf); }
}

/* called by loader.c's setConfigDir, next to shim_usermods_setup */
void shim_lua_setup(const char *config_dir) {
    if (!config_dir || !config_dir[0] || g_dir[0]) return;
    snprintf(g_dir, sizeof(g_dir), "%s/luamods", config_dir);
    mkdir(g_dir, 0700);
}

/* ---------- small C functions for the Lua side (not hot: plain Lua C API) ---------- */

static int l_log(lua_State *s) {
    luaport_log(luaL_checkstring(s, 1));
    return 0;
}

static int l_listdir(lua_State *s) {               /* sub-folders of a path, sorted by the caller */
    const char *path = luaL_checkstring(s, 1);
    lua_newtable(s);
    DIR *d = opendir(path);
    if (!d) return 1;
    int n = 0;
    struct dirent *e;
    char full[1024];
    while ((e = readdir(d))) {
        if (e->d_name[0] == '.') continue;
        snprintf(full, sizeof(full), "%s/%s", path, e->d_name);
        struct stat st;
        if (stat(full, &st) != 0 || !S_ISDIR(st.st_mode)) continue;
        lua_pushstring(s, e->d_name);
        lua_rawseti(s, -2, ++n);
    }
    closedir(d);
    return 1;
}

static int l_readfile(lua_State *s) {
    const char *path = luaL_checkstring(s, 1);
    FILE *f = fopen(path, "rb");
    if (!f) { lua_pushnil(s); return 1; }
    luaL_Buffer b;
    luaL_buffinit(s, &b);
    char chunk[4096];
    size_t n;
    while ((n = fread(chunk, 1, sizeof(chunk), f)) > 0) luaL_addlstring(&b, chunk, n);
    fclose(f);
    luaL_pushresult(&b);
    return 1;
}

static int l_writefile(lua_State *s) {             /* .tmp then rename: a crash never leaves half a save */
    size_t len;
    const char *path = luaL_checkstring(s, 1);
    const char *data = luaL_checklstring(s, 2, &len);
    char tmp[1100];
    snprintf(tmp, sizeof(tmp), "%s.tmp", path);
    FILE *f = fopen(tmp, "wb");
    int ok = f && fwrite(data, 1, len, f) == len;
    if (f) ok = (fclose(f) == 0) && ok;
    ok = ok && rename(tmp, path) == 0;
    if (!ok) remove(tmp);
    lua_pushboolean(s, ok);
    return 1;
}

static int l_exists(lua_State *s) {
    struct stat st;
    lua_pushboolean(s, stat(luaL_checkstring(s, 1), &st) == 0);
    return 1;
}

static int l_mkdir(lua_State *s) {
    const char *path = luaL_checkstring(s, 1);
    struct stat st;
    lua_pushboolean(s, mkdir(path, 0700) == 0 || (stat(path, &st) == 0 && S_ISDIR(st.st_mode)));
    return 1;
}

static int l_remove(lua_State *s) {
    lua_pushboolean(s, remove(luaL_checkstring(s, 1)) == 0);
    return 1;
}

/* ---------- calling into Lua ---------- */

static int traceback(lua_State *s) {
    const char *msg = lua_tostring(s, 1);
    if (!msg) msg = "(error object is not a string)";
    luaL_traceback(s, s, msg, 1);
    return 1;
}

/* the function at ref, nargs already pushed above it; returns 1 and leaves nres results, or 0 */
static int call_ref(int ref, int nargs, int nres) {
    int top = lua_gettop(L) - nargs;
    lua_pushcfunction(L, traceback);
    lua_rawgeti(L, LUA_REGISTRYINDEX, ref);
    lua_insert(L, top + 1);                        /* fn under the args */
    lua_insert(L, top + 1);                        /* handler under fn */
    g_depth++;
    int rc = lua_pcall(L, nargs, nres, top + 1);
    g_depth--;
    if (rc != 0) {
        luaport_log(lua_tostring(L, -1) ? lua_tostring(L, -1) : "(error)");
        lua_settop(L, top);
        return 0;
    }
    lua_remove(L, top + 1);                        /* the handler */
    return 1;
}

static int get_entry(const char *name) {
    lua_getglobal(L, "__PORT");
    if (!lua_istable(L, -1)) { lua_pop(L, 1); return LUA_NOREF; }
    lua_getfield(L, -1, name);
    lua_remove(L, -2);
    if (!lua_isfunction(L, -1)) { lua_pop(L, 1); return LUA_NOREF; }
    return luaL_ref(L, LUA_REGISTRYINDEX);
}

static void vm_start(void) {
    g_state = -1;
    if (!g_dir[0]) { g_state = 0; return; }        /* the folder is not known yet: try again next frame */
    L = luaL_newstate();
    if (!L) { luaport_log("lua: no memory for the VM"); return; }
    luaL_openlibs(L);
    luaJIT_setmode(L, 0, LUAJIT_MODE_ENGINE | LUAJIT_MODE_ON);

    lua_pushlightuserdata(L, (void *) luaport_api());  lua_setglobal(L, "__PORT_API");
    lua_pushstring(L, g_dir);                          lua_setglobal(L, "__PORT_DIR");
    lua_register(L, "__port_log", l_log);
    lua_register(L, "__port_listdir", l_listdir);
    lua_register(L, "__port_readfile", l_readfile);
    lua_register(L, "__port_writefile", l_writefile);
    lua_register(L, "__port_exists", l_exists);
    lua_register(L, "__port_remove", l_remove);
    lua_register(L, "__port_mkdir", l_mkdir);

    char head[160];
    snprintf(head, sizeof(head), "ipport lua layer: %s, %s", LUAJIT_VERSION,
             g_have_update ? "game step hooked" : "NO game step hook (MC_POST_UPDATE is off)");
    luaport_log(head);

    for (int i = 0; i < LUA_EMBEDDED_N; i++) {
        lua_pushcfunction(L, traceback);
        if (luaL_loadbuffer(L, LUA_EMBEDDED[i].src, LUA_EMBEDDED[i].len, LUA_EMBEDDED[i].name) != 0
            || lua_pcall(L, 0, 0, -2) != 0) {
            luaport_log(lua_tostring(L, -1) ? lua_tostring(L, -1) : "(error)");
            luaport_log("lua: the port's own API failed to load - Lua mods are off");
            lua_close(L); L = NULL;
            return;
        }
        lua_pop(L, 1);
    }
    r_pre_update = get_entry("PreUpdate");
    r_render_entity = get_entry("EntityRender");
    r_collision = get_entry("Collision");
    r_use = get_entry("Use");
    r_pre_spawn = get_entry("PreSpawn");
    r_pool = get_entry("Pool");
    r_input = get_entry("Input");
    r_selection = get_entry("PickupSelection");
    r_room_spawn = get_entry("RoomSpawn");
    r_update = get_entry("Update");
    r_render = get_entry("Render");
    r_entity = get_entry("Entity");
    r_cache = get_entry("Cache");
    r_damage = get_entry("Damage");
    int r_start = get_entry("Start");
    g_state = 1;
    if (r_start != LUA_NOREF) call_ref(r_start, 0, 0);
}

static int ready(void) {
    if (g_state == 0) vm_start();
    return g_state == 1;
}

void luaport_on_pre_update(void) {
    if (!ready() || r_pre_update == LUA_NOREF) return;
    call_ref(r_pre_update, 0, 0);
}

void luaport_on_update(void) {
    if (!ready() || r_update == LUA_NOREF) return;
    call_ref(r_update, 0, 0);
}

/* trace.c, mark 'X': the HUD pass */
void shim_lua_render(void) {
    if (g_state != 1 || r_render == LUA_NOREF) return;   /* rendering never starts the VM: the update does */
    call_ref(r_render, 0, 0);
}
void luaport_on_render(void) { shim_lua_render(); }

int luaport_on_entity(int cb, unsigned long e) {
    if (g_state != 1 || r_entity == LUA_NOREF || !e) return 0;
    lua_pushinteger(L, cb);
    lua_pushlightuserdata(L, (void *) e);
    if (!call_ref(r_entity, 2, 1)) return 0;
    int r = lua_toboolean(L, -1);
    lua_pop(L, 1);
    return r;
}

void luaport_on_entity_render(int cb, unsigned long e, float x, float y) {
    if (g_state != 1 || r_render_entity == LUA_NOREF || !e || g_depth > 8) return;
    lua_pushinteger(L, cb);
    lua_pushlightuserdata(L, (void *) e);
    lua_pushnumber(L, x);
    lua_pushnumber(L, y);
    call_ref(r_render_entity, 4, 0);
}

int luaport_on_collision(int cb, unsigned long e, unsigned long other, int low) {
    if (g_state != 1 || r_collision == LUA_NOREF || !e || g_depth > 8) return -1;
    lua_pushinteger(L, cb);
    lua_pushlightuserdata(L, (void *) e);
    if (other) lua_pushlightuserdata(L, (void *) other); else lua_pushnil(L);
    lua_pushboolean(L, low);
    if (!call_ref(r_collision, 4, 1)) return -1;
    int r = lua_isboolean(L, -1) ? lua_toboolean(L, -1) : -1;
    lua_pop(L, 1);
    return r;
}

int luaport_on_use(int cb, unsigned long player, int id, int flags, int slot, int extra) {
    if (g_state != 1 || r_use == LUA_NOREF || !player || g_depth > 8) return -1;
    lua_pushinteger(L, cb);
    lua_pushlightuserdata(L, (void *) player);
    lua_pushinteger(L, id);
    lua_pushinteger(L, flags);
    lua_pushinteger(L, slot);
    lua_pushinteger(L, extra);
    if (!call_ref(r_use, 6, 1)) return -1;
    int r = lua_isboolean(L, -1) ? lua_toboolean(L, -1)
          : lua_isnumber(L, -1) ? (int) lua_tointeger(L, -1) : -1;   /* USE_ITEM: a LUAUSE_* code */
    lua_pop(L, 1);
    return r;
}

int luaport_on_room_spawn(int *type, int *variant, int *subtype, int grid, unsigned seed) {
    if (g_state != 1 || r_room_spawn == LUA_NOREF || g_depth > 8) return 0;
    lua_pushinteger(L, *type);
    lua_pushinteger(L, *variant);
    lua_pushinteger(L, *subtype);
    lua_pushinteger(L, grid);
    lua_pushinteger(L, (lua_Integer) seed);
    if (!call_ref(r_room_spawn, 5, 3)) return 0;
    int changed = 0;
    if (lua_isnumber(L, -3) && lua_isnumber(L, -2) && lua_isnumber(L, -1)) {
        *type = (int) lua_tointeger(L, -3);
        *variant = (int) lua_tointeger(L, -2);
        *subtype = (int) lua_tointeger(L, -1);
        changed = 1;
    }
    lua_pop(L, 3);
    return changed;
}

int luaport_on_pickup_selection(unsigned long pickup, int *variant, int *subtype) {
    if (g_state != 1 || r_selection == LUA_NOREF || !pickup || g_depth > 8) return 0;
    lua_pushlightuserdata(L, (void *) pickup);
    lua_pushinteger(L, *variant);
    lua_pushinteger(L, *subtype);
    if (!call_ref(r_selection, 3, 2)) return 0;
    int changed = 0;
    if (lua_isnumber(L, -2) && lua_isnumber(L, -1)) {
        *variant = (int) lua_tointeger(L, -2);
        *subtype = (int) lua_tointeger(L, -1);
        changed = 1;
    }
    lua_pop(L, 2);
    return changed;
}

int luaport_on_input(int hook, int action, int controller, float *out) {
    if (g_state != 1 || r_input == LUA_NOREF || g_depth > 8) return 0;
    lua_pushinteger(L, hook);
    lua_pushinteger(L, action);
    lua_pushinteger(L, controller);
    if (!call_ref(r_input, 3, 1)) return 0;
    int got = 1;
    if (lua_isboolean(L, -1)) *out = lua_toboolean(L, -1) ? 1.0f : 0.0f;
    else if (lua_isnumber(L, -1)) *out = (float) lua_tonumber(L, -1);
    else got = 0;
    lua_pop(L, 1);
    return got;
}

int luaport_on_pool(int cb, int result, int a, int b, int c, int d, int *out) {
    if (g_state != 1 || r_pool == LUA_NOREF || g_depth > 8) return 0;
    lua_pushinteger(L, cb);
    lua_pushinteger(L, result);
    lua_pushinteger(L, a);
    lua_pushinteger(L, b);
    lua_pushinteger(L, c);
    lua_pushinteger(L, d);
    if (!call_ref(r_pool, 6, 1)) return 0;
    int got = lua_isnumber(L, -1);
    if (got) *out = (int) lua_tointeger(L, -1);
    lua_pop(L, 1);
    return got;
}

int luaport_on_pre_spawn(int *type, int *variant, int *subtype, unsigned *seed,
                         const float *pos, const float *vel, unsigned long spawner) {
    if (g_state != 1 || r_pre_spawn == LUA_NOREF || g_depth > 8) return 0;
    lua_pushinteger(L, *type);
    lua_pushinteger(L, *variant);
    lua_pushinteger(L, *subtype);
    lua_pushnumber(L, pos ? pos[0] : 0); lua_pushnumber(L, pos ? pos[1] : 0);
    lua_pushnumber(L, vel ? vel[0] : 0); lua_pushnumber(L, vel ? vel[1] : 0);
    if (spawner) lua_pushlightuserdata(L, (void *) spawner); else lua_pushnil(L);
    lua_pushinteger(L, (lua_Integer) *seed);
    if (!call_ref(r_pre_spawn, 9, 4)) return 0;
    int changed = 0;
    if (lua_isnumber(L, -4)) {                     /* nil: keep the spawn as it is */
        *type = (int) lua_tointeger(L, -4);
        *variant = (int) lua_tointeger(L, -3);
        *subtype = (int) lua_tointeger(L, -2);
        *seed = (unsigned) lua_tointeger(L, -1);
        changed = 1;
    }
    lua_pop(L, 4);
    return changed;
}

void luaport_on_cache(unsigned long player, unsigned flag) {
    if (g_state != 1 || r_cache == LUA_NOREF || !player) return;
    lua_pushlightuserdata(L, (void *) player);
    lua_pushinteger(L, (lua_Integer) flag);
    call_ref(r_cache, 2, 0);
}

int luaport_on_damage(unsigned long e, float amount, unsigned long long flags, unsigned long src, int countdown) {
    if (g_state != 1 || r_damage == LUA_NOREF || !e || g_depth > 8) return 1;
    lua_pushlightuserdata(L, (void *) e);
    lua_pushnumber(L, amount);
    lua_pushnumber(L, (lua_Number) flags);         /* every DamageFlag fits a double's 53 bits */
    if (src) lua_pushlightuserdata(L, (void *) src); else lua_pushnil(L);
    lua_pushinteger(L, countdown);
    if (!call_ref(r_damage, 5, 1)) return 1;
    int keep = !(lua_isboolean(L, -1) && !lua_toboolean(L, -1));
    lua_pop(L, 1);
    return keep;
}
