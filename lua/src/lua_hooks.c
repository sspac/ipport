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

static unsigned long w_use_item(unsigned long pl, int item, int flags, int slot, int var) {
    if (luaport_wants(LUACB_PRE_USE_ITEM) && luaport_on_use(LUACB_PRE_USE_ITEM, pl, item, flags, slot, var) == 1)
        return 0;                                  /* PRE_USE_ITEM returned true: the item is not used */
    unsigned long r = o_use_item(pl, item, flags, slot, var);
    if (luaport_wants(LUACB_USE_ITEM)) luaport_on_use(LUACB_USE_ITEM, pl, item, flags, slot, var);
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

void shim_lua_install(unsigned char *base) {
    g_base = base;
    luaport_set_base(base);
    void *p;
    if ((p = chain_start("Game::Update", FN_GAME_UPDATE, (void *) w_game_update))) o_game_update = (fn8) p;
    if ((p = chain_start("Player::EvaluateItems", FN_EVALUATE_ITEMS, (void *) w_evaluate))) o_evaluate = (void (*)(unsigned long)) p;
    if ((p = chain_start("Player::UseActiveItem", FN_USE_ITEM, (void *) w_use_item))) o_use_item = (fn_use5) p;
    if ((p = chain_start("Player::UseCard", FN_USE_CARD, (void *) w_use_card))) o_use_card = (fn_use3) p;
    if ((p = chain_start("Player::UsePill", FN_USE_PILL, (void *) w_use_pill))) o_use_pill = (fn_use4) p;
    if ((p = chain_start("Player::FireTear", FN_FIRE_TEAR, (void *) w_fire_tear))) o_fire_tear = (fn_pass) p;
    vt_register((unsigned long) base + PLAYER_VTABLE, "Player");
    vt_register((unsigned long) base + FAMILIAR_VTABLE, "Familiar");
    vt_register((unsigned long) base + NPC_VTABLE, "NPC");
    vt_register((unsigned long) base + PICKUP_VTABLE, "Pickup");
    vt_register((unsigned long) base + PROJ_VTABLE, "Projectile");
    luaport_hooks_ready(o_game_update != NULL);
}
