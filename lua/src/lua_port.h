/* Lua layer: what the hooks (lua_hooks.c), the API (lua_api.c) and the VM (lua_port.c) share. */
#ifndef LUA_PORT_H
#define LUA_PORT_H

/* The PC game's ModCallbacks numbers: PC mods register with these. */
enum {
    LUACB_NPC_UPDATE = 0,
    LUACB_POST_UPDATE = 1,
    LUACB_POST_RENDER = 2,
    LUACB_POST_PEFFECT_UPDATE = 4,
    LUACB_FAMILIAR_UPDATE = 6,
    LUACB_EVALUATE_CACHE = 8,
    LUACB_ENTITY_TAKE_DMG = 11,
    LUACB_POST_PLAYER_UPDATE = 31,
    LUACB_POST_PICKUP_UPDATE = 35,
    LUACB_POST_TEAR_UPDATE = 40,
    LUACB_POST_PROJECTILE_UPDATE = 44,
    LUACB_POST_LASER_UPDATE = 48,
    LUACB_POST_KNIFE_UPDATE = 51,
    LUACB_POST_EFFECT_UPDATE = 55,
    LUACB_POST_BOMB_UPDATE = 58,
    LUACB_USE_ITEM = 3, LUACB_USE_CARD = 5, LUACB_USE_PILL = 10, LUACB_PRE_USE_ITEM = 23, LUACB_POST_FIRE_TEAR = 61,
    LUACB_PRE_ENTITY_SPAWN = 24,
    LUACB_GET_CARD = 20, LUACB_PRE_GET_COLLECTIBLE = 62, LUACB_POST_GET_COLLECTIBLE = 63,
    LUACB_INPUT_ACTION = 13, LUACB_POST_CURSE_EVAL = 12,
    LUACB_POST_GAME_END = 16, LUACB_PRE_GAME_EXIT = 17, LUACB_PRE_SPAWN_CLEAN_AWARD = 70,
    LUACB_POST_PICKUP_SELECTION = 37, LUACB_PRE_ENTITY_DEVOLVE = 72, LUACB_PRE_ROOM_ENTITY_SPAWN = 71,
    LUACB_GET_PILL_COLOR = 64, LUACB_GET_PILL_EFFECT = 65, LUACB_GET_TRINKET = 66,
    LUACB_POST_FAMILIAR_RENDER = 25, LUACB_PRE_FAMILIAR_COLLISION = 26, LUACB_POST_NPC_RENDER = 28,
    LUACB_PRE_NPC_COLLISION = 30, LUACB_POST_PLAYER_RENDER = 32, LUACB_PRE_PLAYER_COLLISION = 33,
    LUACB_POST_PICKUP_RENDER = 36, LUACB_PRE_PICKUP_COLLISION = 38, LUACB_POST_TEAR_RENDER = 41,
    LUACB_PRE_TEAR_COLLISION = 42, LUACB_POST_PROJECTILE_RENDER = 45, LUACB_PRE_PROJECTILE_COLLISION = 46,
    LUACB_POST_LASER_RENDER = 49, LUACB_POST_KNIFE_RENDER = 52, LUACB_PRE_KNIFE_COLLISION = 53,
    LUACB_POST_EFFECT_RENDER = 56, LUACB_POST_BOMB_RENDER = 59, LUACB_PRE_BOMB_COLLISION = 60,
    LUACB_PRE_NPC_UPDATE = 69,
    LUACB_MAX = 256
};

/* lua_port.c */
extern unsigned char g_luaport_wants[LUACB_MAX];
static inline int luaport_wants(int cb) { return g_luaport_wants[cb & (LUACB_MAX - 1)]; }
void luaport_set_base(unsigned char *base);
void luaport_hooks_ready(int have_update);
void luaport_on_pre_update(void);                    /* before the game step: new run, level, room */
void luaport_on_update(void);
void luaport_on_render(void);
int  luaport_on_entity(int cb, unsigned long e);      /* the callbacks' result: 1 when one returned true */
void luaport_on_entity_render(int cb, unsigned long e, float x, float y);   /* POST_<class>_RENDER */
/* PRE_<class>_COLLISION: -1 nil (the game's own code), 0 false, 1 true */
int luaport_on_collision(int cb, unsigned long e, unsigned long other, int low);
/* USE_ITEM / PRE_USE_ITEM / USE_CARD / USE_PILL: -1 nil, 0 false, 1 true */
/* USE_ITEM's result as luaport_on_use returns it: LUAUSE_SET plus what the mod asked for */
enum { LUAUSE_DISCHARGE = 1, LUAUSE_REMOVE = 2, LUAUSE_ANIM = 4, LUAUSE_TABLE = 8, LUAUSE_SET = 16 };
int luaport_on_use(int cb, unsigned long player, int id, int flags, int slot, int extra);
/* INPUT_ACTION (hook 0 pressed, 1 triggered, 2 value): 1 and *out when a mod answered */
int luaport_on_input(int hook, int action, int controller, float *out);
/* PRE_ROOM_ENTITY_SPAWN: 1 when a mod replaced type / variant / subtype (written back) */
int luaport_on_room_spawn(int *type, int *variant, int *subtype, int grid, unsigned seed);
/* POST_PICKUP_SELECTION: 1 when a mod replaced the variant / subtype (written back) */
int luaport_on_pickup_selection(unsigned long pickup, int *variant, int *subtype);
/* the GET_* pool callbacks: 1 and *out when a mod returned a replacement id */
int luaport_on_pool(int cb, int result, int a, int b, int c, int d, int *out);
/* PRE_ENTITY_SPAWN: 1 when a mod replaced type / variant / subtype / seed (written back) */
int luaport_on_pre_spawn(int *type, int *variant, int *subtype, unsigned *seed,
                         const float *pos, const float *vel, unsigned long spawner);
void luaport_on_cache(unsigned long player, unsigned flag);
int  luaport_on_damage(unsigned long e, float amount, unsigned long long flags, unsigned long src, int countdown); /* 0: cancel */
void luaport_log(const char *line);
const char *luaport_dir(void);

/* lua_api.c: the native functions handed to the Lua side as one FFI struct */
const void *luaport_api(void);
unsigned char *luaport_base(void);
/* lua_content.c: the mods' content/ through the game's own loaders */
void luaport_content_load(unsigned long manager);
void luaport_challenge_table(int extended);   /* 1: the records the mods added count, 0: the game's 46 */
int luaport_challenge_total(void);
void luaport_content_itempools(unsigned long pool, void (*read)(unsigned long, const char *, unsigned long));
unsigned long luaport_content_itempools_fn(void);

#endif
