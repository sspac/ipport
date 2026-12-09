/*
 * Lua layer: the places where the game hands control to the Lua callbacks.
 *
 * Installed at load, before the image is closed, and AFTER every other layer
 * (Range Fix, Fiend Folio): each hook keeps whatever was there as "previous"
 * and calls it, so the layers chain instead of fighting over a slot.
 *
 *   vtable slot      the slot's current word is the previous function, ours goes in
 *                    (one wrapper for every entity class: vt_register, below)
 *   function start   if another layer already put shim_hook's stub there
 *                    (ldr x16,#8; br x16; .quad to), its target becomes the
 *                    previous one and only the target word changes; otherwise
 *                    the first four words are copied to a continuation page,
 *                    and only if none of them is PC-relative (adr/adrp, branches,
 *                    literal loads): a moved PC-relative word would compute a
 *                    wrong address, so such a start is left alone, logged.
 *
 * Every hook calls the previous function first (or around it, see each one)
 * and asks lua_port.c only when some mod registered that callback
 * (luaport_wants), so with no Lua mods the cost is one load and one branch.
 *
 * Measured places (all from the layers that already use them):
 *   0x88f880        Game::Update, one game step (the manager runs it on its even ticks:
 *                   30 updates for 60 frames, objc.c); its first words are plain.
 *                   Report builds also trace it (mark '6', loader.c), but that trace is
 *                   added after this install and finds our stub (an LDR literal) at the
 *                   start, so shim_trace_add refuses it with "a branch at the start":
 *                   only that diagnostic counter is lost; release builds have no trace.
 *   0x4f0ee4        Player::EvaluateItems (ffchars.c hooks its start with shim_hook)
 *   vtable +8*4     Update of Player 0xa8c0b8, Familiar 0xa904b0, NPC 0xa8dd60,
 *                   Pickup 0xa8e760, Projectile 0xa8dc68 (ffminion.c, rangefix.c);
 *                   every other entity class is found at run time (vt_scan)
 *   vtable +8*6     Render (this, Vector *offset), +8*23 HandleCollision (this, other, bool low)
 *                   (measured in the image: see SLOT_RENDER, SLOT_COLLISION)
 *   vtable +8*9     TakeDamage (this, float amount, u64 flags, EntityRef *, int countdown)
 *                   (ffminion.c, on the NPC vtable); EntityRef+0x28 is the source entity
 *   +0x1958         Player cache flags; EvaluateItems clears them (statsplus.c)
 *
 * The render hook is not here: trace.c's 'X' mark (the HUD pass, where
 * mods.c and eid.c draw) calls shim_lua_render().
 */
#include <stdint.h>
#include <string.h>
#include <stdio.h>
#include <sys/mman.h>
#include <android/log.h>
#include "lua_port.h"

#define LOG(...) __android_log_print(ANDROID_LOG_INFO, "isaac", __VA_ARGS__)

void shim_hook(void *at, void *to);

#define FN_GAME_UPDATE      0x88f880
#define FN_EVALUATE_ITEMS   0x4f0ee4
#define PLAYER_VTABLE       0xa8c0b8
#define FAMILIAR_VTABLE     0xa904b0
#define NPC_VTABLE          0xa8dd60
#define PICKUP_VTABLE       0xa8e760
#define PROJ_VTABLE         0xa8dc68
#define SLOT_UPDATE         4
#define SLOT_RENDER         6       /* (this, Vector *offset): calls WorldToScreen; every class overrides it */
#define SLOT_TAKE_DAMAGE    9
#define SLOT_COLLISION      23      /* the pickup's is 0x71e310 (spawner.c FN_PICKUP_COLLIDE); called at 0x832cdc */
#define PLAYER_CACHE_FLAGS  0x1958
#define REF_SOURCE          0x28

static unsigned char *g_base;

/* ---------- chaining helpers ---------- */

static int pc_relative(uint32_t w) {
    if ((w & 0x1F000000u) == 0x10000000u) return 1;          /* adr / adrp */
    if ((w & 0x7C000000u) == 0x14000000u) return 1;          /* b / bl */
    if ((w & 0xFF000010u) == 0x54000000u) return 1;          /* b.cond */
    if ((w & 0x7E000000u) == 0x34000000u) return 1;          /* cbz / cbnz */
    if ((w & 0x7E000000u) == 0x36000000u) return 1;          /* tbz / tbnz */
    if ((w & 0x3B000000u) == 0x18000000u) return 1;          /* ldr (literal), ldrsw, prfm, simd */
    return 0;
}

static void *chain_start(const char *name, unsigned long off, void *mine) {
    uint32_t *fn = (uint32_t *) (g_base + off);
    if (fn[0] == 0x58000050u && fn[1] == 0xD61F0200u) {       /* shim_hook's stub: take over its target */
        void **target = (void **) (fn + 2);
        void *was = *target;
        *target = mine;
        LOG("lua: %s chained after another layer's hook", name);
        return was;
    }
    for (int i = 0; i < 4; i++)
        if (pc_relative(fn[i])) { LOG("lua: %s word %d (%08x) is PC-relative - left alone", name, i, fn[i]); return NULL; }
    uint8_t *page = mmap(NULL, 4096, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (page == MAP_FAILED) { LOG("lua: %s no page for the continuation", name); return NULL; }
    memcpy(page, fn, 16);
    shim_hook(page + 16, fn + 4);
    if (mprotect(page, 4096, PROT_READ | PROT_EXEC) != 0) { munmap(page, 4096); LOG("lua: %s mprotect failed", name); return NULL; }
    __builtin___clear_cache((char *) page, (char *) page + 32);
    shim_hook(fn, mine);
    __builtin___clear_cache((char *) fn, (char *) fn + 16);
    LOG("lua: %s hooked at its start", name);
    return page;
}

/* ---------- the hooks ---------- */

static int g_image_closed;                         /* set at the first game step: vtable writes then open the page */
static void vt_scan(void);

typedef unsigned long (*fn8)(unsigned long, unsigned long, unsigned long, unsigned long,
                             unsigned long, unsigned long, unsigned long, unsigned long);
static fn8 o_game_update;
static unsigned long w_game_update(unsigned long a0, unsigned long a1, unsigned long a2, unsigned long a3,
                                   unsigned long a4, unsigned long a5, unsigned long a6, unsigned long a7) {
    g_image_closed = 1;                            /* the first update comes long after the image was protected */
    luaport_on_pre_update();                       /* new run / level / room, before the entities move */
    unsigned long r = o_game_update(a0, a1, a2, a3, a4, a5, a6, a7);
    vt_scan();
    luaport_on_update();
    return r;
}

static void (*o_evaluate)(unsigned long);
static void w_evaluate(unsigned long p) {
    unsigned flags = p ? *(const unsigned *) (p + PLAYER_CACHE_FLAGS) : 0;   /* read before the game clears them */
    o_evaluate(p);
    if (flags && luaport_wants(LUACB_EVALUATE_CACHE))
        for (int bit = 0; bit < 32; bit++)
            if (flags & (1u << bit)) luaport_on_cache(p, 1u << bit);
}

/*
 * Update (slot 4) and TakeDamage (slot 9) are virtuals of the Entity base class,
 * so their slot numbers are the same in every entity class's vtable: the five
 * measured vtables above prove the two slots, and any other class (tears,
 * bombs, lasers, knives, effects, the many NPC subclasses) is found at run time
 * from a live object's first word, its vtable pointer. One wrapper per slot
 * serves every class: it looks the object's vtable up to find that class's
 * previous function.
 */
#define MAX_VT          128
#define ENT_TYPE        0x38
#define LIST_ARRAY      0x78            /* entity list: the array, the count (eid.c) */
#define LIST_COUNT      0x84
unsigned long shim_eid_list_now(void);

typedef void (*fn_update)(unsigned long);
typedef int (*fn_take)(unsigned long, float, unsigned long long, void *, int);
typedef void (*fn_render)(unsigned long, const float *);
typedef int (*fn_collide)(unsigned long, unsigned long, int);
struct vt { unsigned long vt; fn_update update; fn_take take; fn_render render; fn_collide collide; };
static struct vt g_vt[MAX_VT];
static int g_nvt;
static int g_vt_full_said;

static struct vt *vt_find(unsigned long vt) {
    static struct vt *last;
    if (last && last->vt == vt) return last;
    for (int i = 0; i < g_nvt; i++) if (g_vt[i].vt == vt) return last = &g_vt[i];
    return NULL;
}

/* the PC callback an entity's Update raises after the game's update; -1 none */
static int post_update_cb(int type) {
    switch (type) {
    case 1: return LUACB_POST_PLAYER_UPDATE;      /* and POST_PEFFECT_UPDATE, below */
    case 2: return LUACB_POST_TEAR_UPDATE;
    case 3: return LUACB_FAMILIAR_UPDATE;
    case 4: return LUACB_POST_BOMB_UPDATE;
    case 5: return LUACB_POST_PICKUP_UPDATE;
    case 7: return LUACB_POST_LASER_UPDATE;
    case 8: return LUACB_POST_KNIFE_UPDATE;
    case 9: return LUACB_POST_PROJECTILE_UPDATE;
    case 1000: return LUACB_POST_EFFECT_UPDATE;
    default: return type >= 10 && type < 1000 ? LUACB_NPC_UPDATE : -1;
    }
}

static void w_update(unsigned long e) {
    struct vt *t = vt_find(*(const unsigned long *) e);
    if (!t || !t->update) return;                  /* cannot happen: only registered vtables carry this wrapper */
    int type = *(const int *) (e + ENT_TYPE);
    int npc = type >= 10 && type < 1000;
    if (npc && luaport_wants(LUACB_PRE_NPC_UPDATE) && luaport_on_entity(LUACB_PRE_NPC_UPDATE, e)) return;  /* true: the mod replaced the AI */
    t->update(e);
    if (type == 1 && luaport_wants(LUACB_POST_PEFFECT_UPDATE)) luaport_on_entity(LUACB_POST_PEFFECT_UPDATE, e);
    int cb = post_update_cb(type);
    if (cb >= 0 && luaport_wants(cb)) luaport_on_entity(cb, e);
}

static int w_take(unsigned long e, float amount, unsigned long long flags, void *ref, int countdown) {
    struct vt *t = vt_find(*(const unsigned long *) e);
    if (!t || !t->take) return 0;
    if (luaport_wants(LUACB_ENTITY_TAKE_DMG)) {
        unsigned long src = ref ? *(const unsigned long *) ((const unsigned char *) ref + REF_SOURCE) : 0;
        if (!luaport_on_damage(e, amount, flags, src, countdown)) return 0;   /* a callback returned false */
    }
    return t->take(e, amount, flags, ref, countdown);
}

/* POST_<class>_RENDER / PRE_<class>_COLLISION by entity type; -1 none (lasers and effects do not collide on PC) */
static int render_cb(int type) {
    switch (type) {
    case 1: return LUACB_POST_PLAYER_RENDER;
    case 2: return LUACB_POST_TEAR_RENDER;
    case 3: return LUACB_POST_FAMILIAR_RENDER;
    case 4: return LUACB_POST_BOMB_RENDER;
    case 5: return LUACB_POST_PICKUP_RENDER;
    case 7: return LUACB_POST_LASER_RENDER;
    case 8: return LUACB_POST_KNIFE_RENDER;
    case 9: return LUACB_POST_PROJECTILE_RENDER;
    case 1000: return LUACB_POST_EFFECT_RENDER;
    default: return type >= 10 && type < 1000 ? LUACB_POST_NPC_RENDER : -1;
    }
}
static int collision_cb(int type) {
    switch (type) {
    case 1: return LUACB_PRE_PLAYER_COLLISION;
    case 2: return LUACB_PRE_TEAR_COLLISION;
    case 3: return LUACB_PRE_FAMILIAR_COLLISION;
    case 4: return LUACB_PRE_BOMB_COLLISION;
    case 5: return LUACB_PRE_PICKUP_COLLISION;
    case 8: return LUACB_PRE_KNIFE_COLLISION;
    case 9: return LUACB_PRE_PROJECTILE_COLLISION;
    default: return type >= 10 && type < 1000 ? LUACB_PRE_NPC_COLLISION : -1;
    }
}

/* Render (slot 6): (this, const Vector *offset); the room calls it again for water reflections */
static void w_render(unsigned long e, const float *offset) {
    struct vt *t = vt_find(*(const unsigned long *) e);
    if (!t || !t->render) return;
    t->render(e, offset);
    int cb = render_cb(*(const int *) (e + ENT_TYPE));
    if (cb >= 0 && luaport_wants(cb)) luaport_on_entity_render(cb, e, offset ? offset[0] : 0, offset ? offset[1] : 0);
}

/*
 * HandleCollision (slot 23): (this, Entity *other, bool low) -> true when there is no
 * physical collision. The game asks both sides, a(b, 1) | b(a, 0) (0x832cdc), so a PRE
 * callback runs once per side as on PC: true ignores the collision, false collides
 * without the class's own code, nil leaves it to the game.
 */
static int w_collide(unsigned long e, unsigned long other, int low) {
    struct vt *t = vt_find(*(const unsigned long *) e);
    if (!t || !t->collide) return 1;
    int cb = collision_cb(*(const int *) (e + ENT_TYPE));
    if (cb >= 0 && luaport_wants(cb)) {
        int r = luaport_on_collision(cb, e, other, low & 1);
        if (r >= 0) return r;
    }
    return t->collide(e, other, low);
}

/* the protection of the page holding p, from /proc/self/maps; -1 unknown */
static int prot_of(unsigned long p) {
    FILE *f = fopen("/proc/self/maps", "r");
    if (!f) return -1;
    char line[512];
    int prot = -1;
    while (fgets(line, sizeof(line), f)) {
        unsigned long lo, hi; char perm[8];
        if (sscanf(line, "%lx-%lx %7s", &lo, &hi, perm) != 3) continue;
        if (p >= lo && p < hi) {
            prot = (perm[0] == 'r' ? PROT_READ : 0) | (perm[1] == 'w' ? PROT_WRITE : 0) | (perm[2] == 'x' ? PROT_EXEC : 0);
            break;
        }
    }
    fclose(f);
    return prot;
}

/*
 * One word of a vtable. At load the image is still writable; later (a class
 * first seen in a run) its page is opened for the write and given back the
 * protection it had - vtables are data, so no cache flush is needed.
 */
static int put_word(unsigned long *at, unsigned long v) {
    if (!g_image_closed) { *at = v; return 1; }
    unsigned long page = (unsigned long) at & ~4095UL;
    int prot = prot_of((unsigned long) at);
    if (prot < 0) return 0;
    if (prot & PROT_WRITE) { *at = v; return 1; }
    if (mprotect((void *) page, 4096, prot | PROT_WRITE) != 0) return 0;
    *at = v;
    mprotect((void *) page, 4096, prot);
    return 1;
}

static void vt_register(unsigned long vt, const char *name) {
    if (vt_find(vt)) return;
    if (g_nvt >= MAX_VT) { if (!g_vt_full_said++) LOG("lua: more than %d entity classes - the rest are not hooked", MAX_VT); return; }
    unsigned long *slots = (unsigned long *) vt;
    unsigned long up = slots[SLOT_UPDATE], tk = slots[SLOT_TAKE_DAMAGE];
    unsigned long rd = slots[SLOT_RENDER], co = slots[SLOT_COLLISION];
    if (!up || !tk || !rd || !co || up == (unsigned long) w_update || tk == (unsigned long) w_take) return;
    struct vt *t = &g_vt[g_nvt];
    t->vt = vt; t->update = (fn_update) up; t->take = (fn_take) tk;
    t->render = (fn_render) rd; t->collide = (fn_collide) co;
    g_nvt++;                                       /* registered BEFORE the slots point at the wrappers */
    int ok = put_word(&slots[SLOT_UPDATE], (unsigned long) w_update);
    ok &= put_word(&slots[SLOT_TAKE_DAMAGE], (unsigned long) w_take);
    ok &= put_word(&slots[SLOT_RENDER], (unsigned long) w_render);
    ok &= put_word(&slots[SLOT_COLLISION], (unsigned long) w_collide);
    LOG("lua: %s vtable %#lx chained (update, render, take damage, collision)%s", name,
        vt - (unsigned long) g_base, ok ? "" : " - FAILED to write");
}

/* every update: classes not seen before, from the room's live entities */
static const int ENTITY_CBS[] = {
    LUACB_NPC_UPDATE, LUACB_PRE_NPC_UPDATE, LUACB_POST_PEFFECT_UPDATE, LUACB_POST_PLAYER_UPDATE,
    LUACB_FAMILIAR_UPDATE, LUACB_POST_PICKUP_UPDATE, LUACB_POST_PROJECTILE_UPDATE, LUACB_POST_TEAR_UPDATE,
    LUACB_POST_BOMB_UPDATE, LUACB_POST_LASER_UPDATE, LUACB_POST_KNIFE_UPDATE, LUACB_POST_EFFECT_UPDATE,
    LUACB_ENTITY_TAKE_DMG,
    LUACB_POST_FAMILIAR_RENDER, LUACB_PRE_FAMILIAR_COLLISION, LUACB_POST_NPC_RENDER, LUACB_PRE_NPC_COLLISION,
    LUACB_POST_PLAYER_RENDER, LUACB_PRE_PLAYER_COLLISION, LUACB_POST_PICKUP_RENDER, LUACB_PRE_PICKUP_COLLISION,
    LUACB_POST_TEAR_RENDER, LUACB_PRE_TEAR_COLLISION, LUACB_POST_PROJECTILE_RENDER, LUACB_PRE_PROJECTILE_COLLISION,
    LUACB_POST_LASER_RENDER, LUACB_POST_KNIFE_RENDER, LUACB_PRE_KNIFE_COLLISION, LUACB_POST_EFFECT_RENDER,
    LUACB_POST_BOMB_RENDER, LUACB_PRE_BOMB_COLLISION,
};

static void vt_scan(void) {
    int wanted = 0;                                /* no mod asks for an entity callback: no vtable is touched */
    for (unsigned i = 0; i < sizeof(ENTITY_CBS) / sizeof(ENTITY_CBS[0]); i++) wanted |= luaport_wants(ENTITY_CBS[i]);
    if (!wanted) return;
    unsigned long list = shim_eid_list_now();
    if (!list) return;
    const unsigned long *arr = *(const unsigned long *const *) (list + LIST_ARRAY);
    int n = *(const int *) (list + LIST_COUNT);
    if (!arr || n <= 0 || n > 4096) return;
    unsigned long lo = (unsigned long) g_base, prev = 0;
    for (int i = 0; i < n; i++) {
        unsigned long e = arr[i];
        if (!e) continue;
        unsigned long vt = *(const unsigned long *) e;
        if (vt == prev) continue;
        prev = vt;
        if (vt - lo >= 0x1000000UL || vt_find(vt)) continue;   /* only the game's own classes */
        char name[32];
        snprintf(name, sizeof(name), "entity type %d", *(const int *) (e + ENT_TYPE));
        vt_register(vt, name);
    }
}

/* at load, before the image is closed; loader.c calls it after the Fiend Folio installs */
/*
 * Using things (measured in the image, 2026-12-03):
 *   0x580a28  Player::UseActiveItem (player, item, useFlags, slot, varData): 70 callers;
 *             the dice room / Dice Shard call it with (105 The D6, 1, -1, 0), the player's
 *             own use with flags | 4 (USE_OWNED) - PC's UseActiveItem(item, flags, slot, var)
 *   0x54338c  Player::UseCard (player, card, useFlags): picks a random one of the 97 cards in
 *             one challenge; the pocket use (0x52aa5c) records it for Echo Chamber first
 *   0x53c15c  Player::UsePill (player, effect, color, useFlags): the pocket use at 0x52ab9c
 *   0x50f0a4  Player::FireTear: spawns the tear (type 2), casts it, returns it; 22 callers.
 *             Arguments in x0..x3 and s0..s2: passed through untouched (fn_pass)
 */
#define FN_USE_ITEM    0x580a28
#define FN_USE_CARD    0x54338c
#define FN_USE_PILL    0x53c15c
#define FN_FIRE_TEAR   0x50f0a4
/*
 *   0x88fcbc  Game::Spawn (game, type, variant, pos*, vel*, spawner, subtype, seed, flag):
 *             2259 callers; the entity factory 0x88ff84 has no other caller, so every
 *             entity is made here (FF's ffheart.c hooks it too: we chain in front of it)
 */
#define FN_GAME_SPAWN  0x88fcbc
/*
 * The item pool (Game + 0x242c0), measured 2026-12-03:
 *   0x877ea8  ItemPool::GetCollectible (pool, poolType, seed, flags, defaultItem): logs
 *             "ItemPool::GetCollectible Seed is 0"; flags bit 0 keeps the item in the pool
 *             (0x878278 skips the removed-set write), bit 1 bans actives (the No! trinket,
 *             0x877f30); it calls itself for the fallback pool (0x878350)
 *   0x879148  ItemPool::GetCard (pool, seed, specialChance, runeChance, playingChance, x);
 *             the PC-shaped GetCard(seed, playing, runes, onlyRunes) 0x879af0 maps onto it:
 *             onlyRunes -> special 0 rune 1, runes -> rune 10, playing -> playing 10
 *   0x878c04  ItemPool::GetTrinket (pool, dontAdvanceRNG): the count at +0xa28, the RNG +0x8d4
 *   0x879b20  ItemPool::GetPill (pool, seed) -> colour (1..13 by RandomInt(13) + 1, 14 gold)
 *   0x879bf0  ItemPool::GetPillEffect (pool, colour, player) -> effect (eid.c)
 */
/*
 * Input (measured 2026-12-03): the input system 0xac5528 answers through
 *   0x8b64f8  IsActionPressed (input, action, controller or -1 for any, int *device_out)
 *   0x8b6600  IsActionTriggered (same arguments)
 *   0x8b6728  GetActionValue (same arguments) -> float
 * reached by the game's wrappers 0x671c5c / 0x671c6c / 0x671c7c and directly (menus): 282,
 * 385 and 34 callers. No layer hooks their starts (loader.c rewrites some call sites only).
 */
/*
 * Curses (measured 2026-12-03): the new floor's builder 0x6d7d40 (level in x19 = Game) rolls
 * them into Level+0xc from 0x6d8104 (cleared) to 0x6d82d0 (Black Candle, the seed effects,
 * the Lost), then generates the layout. Its first call after the roll that we can hook at
 * the start is 0x753a38 (Game+0x21b78) at 0x6d82f0 (returns to 0x6d82f4); its other caller
 * 0x6db6f4 is the continue path, which restores curses rather than rolling them. So
 * POST_CURSE_EVAL comes from there, after every curse is known, before the layout
 * (0x6d8c6c and on) that Curse of the Labyrinth changes.
 */
/*
 * The run's ends (measured 2026-12-03, see mods.c and spawner.c for the callers):
 *   0x88d310  Game::End (game, ending): ending 1 is the death (0x568dcc, after the
 *             game-over jingle 0x5d), 8 / 14 / ... the victories
 *   0x88d7ac  the way out of the run (game, save): returns at once while the
 *             run byte Game+0x1cf43e is 0; save is 1 from the pause menu (0x886614)
 *   0x88ba54  Continue (a run read back from the save); a new run is 0x88b144
 */
#define FN_GAME_END         0x88d310
#define ENDING_DEATH        1
#define FN_GAME_EXIT        0x88d7ac
#define GAME_IN_RUN         0x1cf43e
#define FN_GAME_CONTINUE    0x88ba54
/*
 * Room::SpawnClearAward 0x59e6fc (room), measured 2026-12-03; the room clear 0x59e470 calls
 * it (and two others). Its RNG is the descriptor's award seed, shift 35 (0x59e724..0x59e734:
 * [[room+8]+0x6c]); its position is the grid index (h/2)*w + w/2, or for the L shapes 9..12
 * (config +0x5c) the fixed indices 328, 315, 132, 119 (jump table 0x9546a8), placed at
 * x = (i % w) * 40 + 40, y = (i / w) * 40 + 120 (0x59e77c..0x59e7a0). It also starts the big
 * chest, the trophy and the Beast's ending: PRE_SPAWN_CLEAN_AWARD returning true skips it all, as on PC.
 */
/*
 * Pickup selection (measured 2026-12-03): Pickup::Init 0x716bb4 (pickup, type, variant,
 * subtype, seed; the Pickup vtable's slot 2, which Game::Spawn calls at 0x88fdb0) picks the
 * real variant / subtype with 0x715178 (seed, int *variant, int *subtype, 1, 0) at 0x716d5c,
 * before anything is loaded for them; 0x715178 has three other callers (the shop re-roll at
 * 0x716e00, 0x71676c, 0x65a82c), which raise nothing.
 */
/*
 * Game::DevolveEnemy 0x895180 (game, entity), measured 2026-12-03: the D10 (UseActiveItem's
 * case 285, jump table 0x953e24 -> 0x58b298) collects the active enemies and calls it for
 * each at 0x58b328; its other caller is 0x8568a0. PRE_ENTITY_DEVOLVE true leaves the entity.
 */
#define FN_DEVOLVE          0x895180
/*
 * Room::SpawnEntity 0x59bee4 (room, gridIndex, entry*, seed, x4, x5), measured 2026-12-03:
 * entry is the layout's { u32 type; u16 variant; u16 subtype; u32 x }, copied to the stack
 * at its start (0x59bf38..0x59bf44) and not read again; the game's own swaps (0x59af20) come
 * after. Callers: the room's first visit 0x5a4358 and 0x5afca8, 0x5c9624, 0x89569c.
 * PRE_ROOM_ENTITY_SPAWN hands the function a changed copy, the layout itself is left alone.
 */
#define FN_ROOM_SPAWN       0x59bee4
struct room_entry { unsigned type; unsigned short variant, subtype; unsigned x; };
#define FN_PICKUP_INIT      0x716bb4
#define FN_PICKUP_SELECT    0x715178
#define AT_INIT_SELECTED    0x716d60
#define FN_CLEAR_AWARD      0x59e6fc
#define ROOM_DESC           0x08
#define ROOM_GRID_W         0x14
#define ROOM_GRID_H         0x18
#define DESC_AWARD_SEED     0x6c
#define FN_AFTER_CURSES     0x753a38
#define AT_CURSES_ROLLED    0x6d82f4
#define AFTER_CURSES_ARG    0x21b78
#define LEVEL_CURSES        0x0c
#define FN_ACTION_PRESSED   0x8b64f8
#define FN_ACTION_TRIGGERED 0x8b6600
#define FN_ACTION_VALUE     0x8b6728
#define FN_GET_COLLECTIBLE 0x877ea8
#define FN_GET_CARD        0x879148
#define FN_GET_TRINKET     0x878c04
#define FN_GET_PILL        0x879b20
#define FN_GET_PILL_EFFECT 0x879bf0

typedef unsigned long (*fn_use5)(unsigned long, int, int, int, int);
typedef unsigned long (*fn_use4)(unsigned long, int, int, int);
typedef unsigned long (*fn_use3)(unsigned long, int, int);
/* every integer and float argument register, for a function whose exact list is not needed */
typedef unsigned long (*fn_pass)(unsigned long, unsigned long, unsigned long, unsigned long,
                                 unsigned long, unsigned long, unsigned long, unsigned long,
                                 double, double, double, double, double, double, double, double);
static fn_use5 o_use_item;
static fn_use3 o_use_card;
static fn_use4 o_use_pill;
static fn_pass o_fire_tear;

typedef unsigned long (*fn_spawn)(unsigned long, int, int, const float *, const float *,
                                  unsigned long, int, unsigned, int);
static fn_spawn o_spawn;

static unsigned long w_spawn(unsigned long game, int type, int variant, const float *pos, const float *vel,
                             unsigned long spawner, int subtype, unsigned seed, int flag) {
    if (luaport_wants(LUACB_PRE_ENTITY_SPAWN))
        luaport_on_pre_spawn(&type, &variant, &subtype, &seed, pos, vel, spawner);
    return o_spawn(game, type, variant, pos, vel, spawner, subtype, seed, flag);
}

extern int luaport_run_continued;                  /* lua_api.c: read once by GAME_STARTED */
static fn8 o_game_end, o_game_exit, o_game_continue;

static unsigned long w_game_end(unsigned long a0, unsigned long a1, unsigned long a2, unsigned long a3,
                                unsigned long a4, unsigned long a5, unsigned long a6, unsigned long a7) {
    unsigned long r = o_game_end(a0, a1, a2, a3, a4, a5, a6, a7);
    int out;
    if (luaport_wants(LUACB_POST_GAME_END))
        luaport_on_pool(LUACB_POST_GAME_END, 0, (int) a1 == ENDING_DEATH, 0, 0, 0, &out);
    return r;
}

static unsigned long w_game_exit(unsigned long a0, unsigned long a1, unsigned long a2, unsigned long a3,
                                 unsigned long a4, unsigned long a5, unsigned long a6, unsigned long a7) {
    int out;
    if (a0 && *(const unsigned char *) (a0 + GAME_IN_RUN) && luaport_wants(LUACB_PRE_GAME_EXIT))
        luaport_on_pool(LUACB_PRE_GAME_EXIT, 0, (a1 & 0xff) != 0, 0, 0, 0, &out);
    return o_game_exit(a0, a1, a2, a3, a4, a5, a6, a7);
}

static unsigned long w_game_continue(unsigned long a0, unsigned long a1, unsigned long a2, unsigned long a3,
                                     unsigned long a4, unsigned long a5, unsigned long a6, unsigned long a7) {
    luaport_run_continued = 1;
    return o_game_continue(a0, a1, a2, a3, a4, a5, a6, a7);
}

static fn8 o_room_spawn;

static unsigned long w_room_spawn(unsigned long a0, unsigned long a1, unsigned long a2, unsigned long a3,
                                  unsigned long a4, unsigned long a5, unsigned long a6, unsigned long a7) {
    struct room_entry copy;
    if (a2 && luaport_wants(LUACB_PRE_ROOM_ENTITY_SPAWN)) {
        memcpy(&copy, (const void *) a2, sizeof(copy));
        int t = (int) copy.type, v = copy.variant, s = copy.subtype;
        if (luaport_on_room_spawn(&t, &v, &s, (int) a1, (unsigned) a3)) {
            copy.type = (unsigned) t; copy.variant = (unsigned short) v; copy.subtype = (unsigned short) s;
            a2 = (unsigned long) &copy;
        }
    }
    return o_room_spawn(a0, a1, a2, a3, a4, a5, a6, a7);
}

static fn8 o_devolve;

static unsigned long w_devolve(unsigned long a0, unsigned long a1, unsigned long a2, unsigned long a3,
                               unsigned long a4, unsigned long a5, unsigned long a6, unsigned long a7) {
    if (a1 && luaport_wants(LUACB_PRE_ENTITY_DEVOLVE) && luaport_on_entity(LUACB_PRE_ENTITY_DEVOLVE, a1)) return 0;
    return o_devolve(a0, a1, a2, a3, a4, a5, a6, a7);
}

static fn8 o_pickup_init;
typedef int (*fn_select)(unsigned long, int *, int *, int, int);
static fn_select o_pickup_select;
static unsigned long g_init_pickup;                /* the pickup inside Pickup::Init, for its selection */

static unsigned long w_pickup_init(unsigned long a0, unsigned long a1, unsigned long a2, unsigned long a3,
                                   unsigned long a4, unsigned long a5, unsigned long a6, unsigned long a7) {
    unsigned long was = g_init_pickup;
    g_init_pickup = a0;
    unsigned long r = o_pickup_init(a0, a1, a2, a3, a4, a5, a6, a7);
    g_init_pickup = was;
    return r;
}

static int w_pickup_select(unsigned long seed, int *variant, int *subtype, int a3, int a4) {
    int r = o_pickup_select(seed, variant, subtype, a3, a4);
    if ((r & 1) && g_init_pickup
        && (unsigned long) __builtin_return_address(0) - (unsigned long) g_base == AT_INIT_SELECTED
        && luaport_wants(LUACB_POST_PICKUP_SELECTION))
        luaport_on_pickup_selection(g_init_pickup, variant, subtype);
    return r;
}

static fn8 o_clear_award;

static unsigned long w_clear_award(unsigned long a0, unsigned long a1, unsigned long a2, unsigned long a3,
                                   unsigned long a4, unsigned long a5, unsigned long a6, unsigned long a7) {
    if (a0 && luaport_wants(LUACB_PRE_SPAWN_CLEAN_AWARD)) {
        unsigned long desc = *(const unsigned long *) (a0 + ROOM_DESC);
        int w = *(const int *) (a0 + ROOM_GRID_W), h = *(const int *) (a0 + ROOM_GRID_H);
        if (desc && w > 0 && h > 0) {
            unsigned seed = *(const unsigned *) (desc + DESC_AWARD_SEED);
            unsigned long cfg = *(const unsigned long *) (desc + 0x10);
            int shape = cfg ? *(const int *) (cfg + 0x5c) : 0, i;
            switch (shape) {
            case 9:  i = 328; break;
            case 10: i = 315; break;
            case 11: i = 132; break;
            case 12: i = 119; break;
            default: i = (h / 2) * w + w / 2; break;
            }
            int out;
            if (luaport_on_pool(LUACB_PRE_SPAWN_CLEAN_AWARD, 0, (int) seed, (i % w) * 40 + 40, (i / w) * 40 + 120, 0, &out)
                && out == 1) return 0;
        }
    }
    return o_clear_award(a0, a1, a2, a3, a4, a5, a6, a7);
}

typedef unsigned long (*fn_after_curses)(unsigned long, unsigned long, unsigned long, unsigned long);
static fn_after_curses o_after_curses;

static unsigned long w_after_curses(unsigned long a0, unsigned long a1, unsigned long a2, unsigned long a3) {
    if ((unsigned long) __builtin_return_address(0) - (unsigned long) g_base == AT_CURSES_ROLLED
        && luaport_wants(LUACB_POST_CURSE_EVAL)) {
        unsigned *curses = (unsigned *) (a0 - AFTER_CURSES_ARG + LEVEL_CURSES);
        int out;
        if (luaport_on_pool(LUACB_POST_CURSE_EVAL, (int) *curses, 0, 0, 0, 0, &out)) *curses = (unsigned) out;
    }
    return o_after_curses(a0, a1, a2, a3);
}

typedef int (*fn_action)(unsigned long, int, int, int *);
typedef float (*fn_action_value)(unsigned long, int, int, int *);
static fn_action o_action_pressed, o_action_triggered;
static fn_action_value o_action_value;
static int g_in_input;                             /* a mod's own Input query inside the callback goes straight through */

static int ask_input(int hook, int action, int controller, float *v) {
    if (g_in_input || !luaport_wants(LUACB_INPUT_ACTION)) return 0;
    g_in_input = 1;
    int got = luaport_on_input(hook, action, controller, v);
    g_in_input = 0;
    return got;
}

#define PLAYER_UPDATE_FIRST 0x51e854                /* Player::Update: its only ret is 0x524454 */
#define PLAYER_UPDATE_END   0x524458
static int controls_off(unsigned long caller, int controller) {
    unsigned long at = caller - (unsigned long) g_base;
    return luaport_controls_off && controller >= 0 && controller < 32 && ((luaport_controls_off >> controller) & 1)
           && at >= PLAYER_UPDATE_FIRST && at < PLAYER_UPDATE_END;
}

static int w_action_pressed(unsigned long in, int action, int controller, int *dev) {
    float v;
    if (controls_off((unsigned long) __builtin_return_address(0), controller)) return 0;
    if (ask_input(0, action, controller, &v)) return v != 0.0f;
    return o_action_pressed(in, action, controller, dev);
}

static int w_action_triggered(unsigned long in, int action, int controller, int *dev) {
    float v;
    if (controls_off((unsigned long) __builtin_return_address(0), controller)) return 0;
    if (ask_input(1, action, controller, &v)) return v != 0.0f;
    return o_action_triggered(in, action, controller, dev);
}

static float w_action_value(unsigned long in, int action, int controller, int *dev) {
    float v;
    if (controls_off((unsigned long) __builtin_return_address(0), controller)) return 0.0f;
    if (ask_input(2, action, controller, &v)) return v;
    return o_action_value(in, action, controller, dev);
}

typedef int (*fn_get_coll)(unsigned long, int, unsigned, unsigned, int);
typedef int (*fn_get_card)(unsigned long, unsigned, int, int, int, int);
typedef int (*fn_get_trinket)(unsigned long, int);
typedef int (*fn_get_pill)(unsigned long, unsigned);
typedef int (*fn_get_pill_effect)(unsigned long, int, unsigned long);
static fn_get_coll o_get_coll;
static fn_get_card o_get_card;
static fn_get_trinket o_get_trinket;
static fn_get_pill o_get_pill;
static fn_get_pill_effect o_get_pill_effect;
static int g_coll_depth;                           /* the fallback pool's inner call raises nothing */

static int w_get_coll(unsigned long pool, int type, unsigned seed, unsigned flags, int def) {
    int out, decrease = !(flags & 1);
    if (g_coll_depth) return o_get_coll(pool, type, seed, flags, def);
    if (luaport_wants(LUACB_PRE_GET_COLLECTIBLE)
        && luaport_on_pool(LUACB_PRE_GET_COLLECTIBLE, 0, type, decrease, (int) seed, 0, &out)) return out;
    g_coll_depth++;
    int r = o_get_coll(pool, type, seed, flags, def);
    g_coll_depth--;
    if (luaport_wants(LUACB_POST_GET_COLLECTIBLE)
        && luaport_on_pool(LUACB_POST_GET_COLLECTIBLE, r, type, decrease, (int) seed, 0, &out)) return out;
    return r;
}

static int w_get_card(unsigned long pool, unsigned seed, int special, int rune, int playing, int x) {
    int r = o_get_card(pool, seed, special, rune, playing, x), out;
    if (luaport_wants(LUACB_GET_CARD)
        && luaport_on_pool(LUACB_GET_CARD, r, (int) seed, playing != 0, rune != 0, special == 0, &out)) return out;
    return r;
}

static int w_get_trinket(unsigned long pool, int keep_rng) {
    int r = o_get_trinket(pool, keep_rng), out;
    if (luaport_wants(LUACB_GET_TRINKET) && luaport_on_pool(LUACB_GET_TRINKET, r, 0, 0, 0, 0, &out)) return out;
    return r;
}

static int w_get_pill(unsigned long pool, unsigned seed) {
    int r = o_get_pill(pool, seed), out;
    if (luaport_wants(LUACB_GET_PILL_COLOR) && luaport_on_pool(LUACB_GET_PILL_COLOR, r, (int) seed, 0, 0, 0, &out)) return out;
    return r;
}

static int w_get_pill_effect(unsigned long pool, int colour, unsigned long player) {
    int r = o_get_pill_effect(pool, colour, player), out;
    if (luaport_wants(LUACB_GET_PILL_EFFECT) && luaport_on_pool(LUACB_GET_PILL_EFFECT, r, colour, 0, 0, 0, &out)) return out;
    return r;
}

/*
 * UseActiveItem's result (measured 2026-12-03, epilogue 0x590ca8): byte 0 "discharge", byte 1
 * "remove". The player's own use (0x52a3f4) then calls DischargeActiveItem 0x51c894 on bit 0 and
 * RemoveCollectible 0x5051e0 on bit 8. The lift animation is AnimateCollectible 0x539b34
 * (player, item, "UseItem", "PlayerPickupSparkle"), as the function itself calls it at 0x580bac;
 * UseFlag.USE_NOANIM (1) skips it.
 */
#define FN_ANIMATE_COLLECTIBLE 0x539b34
#define USE_DISCHARGE_BIT      0x1UL
#define USE_REMOVE_BIT         0x100UL
#define USEFLAG_NOANIM         1
#define STR_USE_ITEM_ANIM      0xa5b1b7   /* "UseItem" */
#define STR_PICKUP_SPARKLE     0xa57399   /* "PlayerPickupSparkle" */

static unsigned long w_use_item(unsigned long pl, int item, int flags, int slot, int var) {
    if (luaport_wants(LUACB_PRE_USE_ITEM) && luaport_on_use(LUACB_PRE_USE_ITEM, pl, item, flags, slot, var) == 1)
        return 0;                                  /* PRE_USE_ITEM returned true: the item is not used */
    unsigned long r = o_use_item(pl, item, flags, slot, var);
    if (luaport_wants(LUACB_USE_ITEM)) {
        int u = luaport_on_use(LUACB_USE_ITEM, pl, item, flags, slot, var);
        if (u >= LUAUSE_SET) {
            if (u & LUAUSE_TABLE)
                r = (r & ~(USE_DISCHARGE_BIT | USE_REMOVE_BIT))
                  | ((u & LUAUSE_DISCHARGE) ? USE_DISCHARGE_BIT : 0) | ((u & LUAUSE_REMOVE) ? USE_REMOVE_BIT : 0);
            if ((u & LUAUSE_ANIM) && !(flags & USEFLAG_NOANIM))
                ((void (*)(unsigned long, int, const char *, const char *)) (g_base + FN_ANIMATE_COLLECTIBLE))
                    (pl, item, (const char *) (g_base + STR_USE_ITEM_ANIM),
                     (const char *) (g_base + STR_PICKUP_SPARKLE));
        }
    }
    return r;
}

static unsigned long w_use_card(unsigned long pl, int card, int flags) {
    unsigned long r = o_use_card(pl, card, flags);
    if (luaport_wants(LUACB_USE_CARD)) luaport_on_use(LUACB_USE_CARD, pl, card, flags, -1, 0);
    return r;
}

static unsigned long w_use_pill(unsigned long pl, int effect, int color, int flags) {
    unsigned long r = o_use_pill(pl, effect, color, flags);
    if (luaport_wants(LUACB_USE_PILL)) luaport_on_use(LUACB_USE_PILL, pl, effect, flags, -1, color);
    return r;
}

static unsigned long w_fire_tear(unsigned long a0, unsigned long a1, unsigned long a2, unsigned long a3,
                                 unsigned long a4, unsigned long a5, unsigned long a6, unsigned long a7,
                                 double f0, double f1, double f2, double f3, double f4, double f5, double f6, double f7) {
    unsigned long tear = o_fire_tear(a0, a1, a2, a3, a4, a5, a6, a7, f0, f1, f2, f3, f4, f5, f6, f7);
    if (tear && luaport_wants(LUACB_POST_FIRE_TEAR) && *(const int *) (tear + ENT_TYPE) == 2)
        luaport_on_entity(LUACB_POST_FIRE_TEAR, tear);
    return tear;
}

/* the PC content/ of the Lua mods (lua_content.c): after the game's load-all, and after each run's itempools */
#define FN_LOAD_ALL 0x66eaa0
static void (*o_load_all)(unsigned long);
static void w_load_all(unsigned long manager) {
    o_load_all(manager);
    luaport_content_load(manager);
}

typedef void (*fn_pools)(unsigned long, const char *, unsigned long);
static fn_pools o_pools_read;
static void w_pools_read(unsigned long pool, const char *path, unsigned long flag) {
    o_pools_read(pool, path, flag);
    if (!(flag & 1)) luaport_content_itempools(pool, o_pools_read);
}

void shim_lua_install(unsigned char *base) {
    g_base = base;
    luaport_set_base(base);
    void *p;
    if ((p = chain_start("Game::Update", FN_GAME_UPDATE, (void *) w_game_update))) o_game_update = (fn8) p;
    if ((p = chain_start("Player::EvaluateItems", FN_EVALUATE_ITEMS, (void *) w_evaluate))) o_evaluate = (void (*)(unsigned long)) p;
    if ((p = chain_start("Game::Spawn", FN_GAME_SPAWN, (void *) w_spawn))) o_spawn = (fn_spawn) p;
    if ((p = chain_start("Room::SpawnEntity", FN_ROOM_SPAWN, (void *) w_room_spawn))) o_room_spawn = (fn8) p;
    if ((p = chain_start("Game::DevolveEnemy", FN_DEVOLVE, (void *) w_devolve))) o_devolve = (fn8) p;
    if ((p = chain_start("Pickup::Init", FN_PICKUP_INIT, (void *) w_pickup_init))) o_pickup_init = (fn8) p;
    if ((p = chain_start("the pickup selection", FN_PICKUP_SELECT, (void *) w_pickup_select))) o_pickup_select = (fn_select) p;
    if ((p = chain_start("Room::SpawnClearAward", FN_CLEAR_AWARD, (void *) w_clear_award))) o_clear_award = (fn8) p;
    if ((p = chain_start("Game::End", FN_GAME_END, (void *) w_game_end))) o_game_end = (fn8) p;
    if ((p = chain_start("Game::Exit", FN_GAME_EXIT, (void *) w_game_exit))) o_game_exit = (fn8) p;
    if ((p = chain_start("Game::Continue", FN_GAME_CONTINUE, (void *) w_game_continue))) o_game_continue = (fn8) p;
    if ((p = chain_start("the call after the curse roll", FN_AFTER_CURSES, (void *) w_after_curses))) o_after_curses = (fn_after_curses) p;
    if ((p = chain_start("Input::IsActionPressed", FN_ACTION_PRESSED, (void *) w_action_pressed))) o_action_pressed = (fn_action) p;
    if ((p = chain_start("Input::IsActionTriggered", FN_ACTION_TRIGGERED, (void *) w_action_triggered))) o_action_triggered = (fn_action) p;
    if ((p = chain_start("Input::GetActionValue", FN_ACTION_VALUE, (void *) w_action_value))) o_action_value = (fn_action_value) p;
    if ((p = chain_start("ItemPool::GetCollectible", FN_GET_COLLECTIBLE, (void *) w_get_coll))) o_get_coll = (fn_get_coll) p;
    if ((p = chain_start("ItemPool::GetCard", FN_GET_CARD, (void *) w_get_card))) o_get_card = (fn_get_card) p;
    if ((p = chain_start("ItemPool::GetTrinket", FN_GET_TRINKET, (void *) w_get_trinket))) o_get_trinket = (fn_get_trinket) p;
    if ((p = chain_start("ItemPool::GetPill", FN_GET_PILL, (void *) w_get_pill))) o_get_pill = (fn_get_pill) p;
    if ((p = chain_start("ItemPool::GetPillEffect", FN_GET_PILL_EFFECT, (void *) w_get_pill_effect))) o_get_pill_effect = (fn_get_pill_effect) p;
    if ((p = chain_start("Player::UseActiveItem", FN_USE_ITEM, (void *) w_use_item))) o_use_item = (fn_use5) p;
    if ((p = chain_start("Player::UseCard", FN_USE_CARD, (void *) w_use_card))) o_use_card = (fn_use3) p;
    if ((p = chain_start("Player::UsePill", FN_USE_PILL, (void *) w_use_pill))) o_use_pill = (fn_use4) p;
    if ((p = chain_start("Player::FireTear", FN_FIRE_TEAR, (void *) w_fire_tear))) o_fire_tear = (fn_pass) p;
    if ((p = chain_start("the load-all of the XML tables", FN_LOAD_ALL, (void *) w_load_all))) o_load_all = (void (*)(unsigned long)) p;
    if ((p = chain_start("ItemPool's itempools.xml read", luaport_content_itempools_fn(), (void *) w_pools_read))) o_pools_read = (fn_pools) p;
    vt_register((unsigned long) base + PLAYER_VTABLE, "Player");
    vt_register((unsigned long) base + FAMILIAR_VTABLE, "Familiar");
    vt_register((unsigned long) base + NPC_VTABLE, "NPC");
    vt_register((unsigned long) base + PICKUP_VTABLE, "Pickup");
    vt_register((unsigned long) base + PROJ_VTABLE, "Projectile");
    luaport_hooks_ready(o_game_update != NULL);
}
