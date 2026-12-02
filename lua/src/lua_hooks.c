/*
 * Lua layer: the places where the game hands control to the Lua callbacks.
 *
 * Installed at load, before the image is closed, and AFTER every other layer
 * (Range Fix, Fiend Folio): each hook keeps whatever was there as "previous"
 * and calls it, so the layers chain instead of fighting over a slot.
 *
 *   vtable slot      the slot's current word is the previous function, ours goes in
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
 *                   Pickup 0xa8e760, Projectile 0xa8dc68 (ffminion.c, rangefix.c)
 *   vtable +8*9     NPC::TakeDamage (this, float amount, u64 flags, EntityRef *, int countdown)
 *                   (ffminion.c); EntityRef+0x28 is the source entity
 *   +0x1958         Player cache flags; EvaluateItems clears them (statsplus.c)
 *
 * The render hook is not here: trace.c's 'X' mark (the HUD pass, where
 * mods.c and eid.c draw) calls shim_lua_render().
 */
#include <stdint.h>
#include <string.h>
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
#define SLOT_TAKE_DAMAGE    9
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

static void *chain_slot(const char *name, unsigned long vt, int slot, void *mine) {
    unsigned long *at = (unsigned long *) (g_base + vt + 8 * slot);
    unsigned long was = *at;
    if (!was) { LOG("lua: %s slot %d is empty - not hooked", name, slot); return NULL; }
    if (was == (unsigned long) mine) return NULL;           /* installed twice: keep the first chain */
    *at = (unsigned long) mine;
    LOG("lua: %s chained (slot %d, previous %s)", name, slot,
        was - (unsigned long) g_base < 0x1000000 ? "the game's own" : "another layer's");
    return (void *) was;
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

typedef unsigned long (*fn8)(unsigned long, unsigned long, unsigned long, unsigned long,
                             unsigned long, unsigned long, unsigned long, unsigned long);
static fn8 o_game_update;
static unsigned long w_game_update(unsigned long a0, unsigned long a1, unsigned long a2, unsigned long a3,
                                   unsigned long a4, unsigned long a5, unsigned long a6, unsigned long a7) {
    unsigned long r = o_game_update(a0, a1, a2, a3, a4, a5, a6, a7);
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

static void (*o_player_update)(unsigned long);
static void w_player_update(unsigned long p) {
    o_player_update(p);
    if (luaport_wants(LUACB_POST_PEFFECT_UPDATE)) luaport_on_entity(LUACB_POST_PEFFECT_UPDATE, p);
    if (luaport_wants(LUACB_POST_PLAYER_UPDATE)) luaport_on_entity(LUACB_POST_PLAYER_UPDATE, p);
}

static void (*o_familiar_update)(unsigned long);
static void w_familiar_update(unsigned long e) {
    o_familiar_update(e);
    if (luaport_wants(LUACB_FAMILIAR_UPDATE)) luaport_on_entity(LUACB_FAMILIAR_UPDATE, e);
}

static void (*o_npc_update)(unsigned long);
static void w_npc_update(unsigned long e) {
    if (luaport_wants(LUACB_PRE_NPC_UPDATE) && luaport_on_entity(LUACB_PRE_NPC_UPDATE, e)) return;  /* true: the mod replaced the AI */
    o_npc_update(e);
    if (luaport_wants(LUACB_NPC_UPDATE)) luaport_on_entity(LUACB_NPC_UPDATE, e);
}

static void (*o_pickup_update)(unsigned long);
static void w_pickup_update(unsigned long e) {
    o_pickup_update(e);
    if (luaport_wants(LUACB_POST_PICKUP_UPDATE)) luaport_on_entity(LUACB_POST_PICKUP_UPDATE, e);
}

static void (*o_proj_update)(unsigned long);
static void w_proj_update(unsigned long e) {
    o_proj_update(e);
    if (luaport_wants(LUACB_POST_PROJECTILE_UPDATE)) luaport_on_entity(LUACB_POST_PROJECTILE_UPDATE, e);
}

typedef int (*fn_take)(unsigned long, float, unsigned long long, void *, int);
static fn_take o_npc_take;
static int w_npc_take(unsigned long e, float amount, unsigned long long flags, void *ref, int countdown) {
    if (luaport_wants(LUACB_ENTITY_TAKE_DMG)) {
        unsigned long src = ref ? *(const unsigned long *) ((const unsigned char *) ref + REF_SOURCE) : 0;
        if (!luaport_on_damage(e, amount, flags, src, countdown)) return 0;   /* a callback returned false */
    }
    return o_npc_take(e, amount, flags, ref, countdown);
}

/* at load, before the image is closed; loader.c calls it after the Fiend Folio installs */
void shim_lua_install(unsigned char *base) {
    g_base = base;
    luaport_set_base(base);
    void *p;
    if ((p = chain_start("Game::Update", FN_GAME_UPDATE, (void *) w_game_update))) o_game_update = (fn8) p;
    if ((p = chain_start("Player::EvaluateItems", FN_EVALUATE_ITEMS, (void *) w_evaluate))) o_evaluate = (void (*)(unsigned long)) p;
    if ((p = chain_slot("Player::Update", PLAYER_VTABLE, SLOT_UPDATE, (void *) w_player_update))) o_player_update = (void (*)(unsigned long)) p;
    if ((p = chain_slot("Familiar::Update", FAMILIAR_VTABLE, SLOT_UPDATE, (void *) w_familiar_update))) o_familiar_update = (void (*)(unsigned long)) p;
    if ((p = chain_slot("NPC::Update", NPC_VTABLE, SLOT_UPDATE, (void *) w_npc_update))) o_npc_update = (void (*)(unsigned long)) p;
    if ((p = chain_slot("Pickup::Update", PICKUP_VTABLE, SLOT_UPDATE, (void *) w_pickup_update))) o_pickup_update = (void (*)(unsigned long)) p;
    if ((p = chain_slot("Projectile::Update", PROJ_VTABLE, SLOT_UPDATE, (void *) w_proj_update))) o_proj_update = (void (*)(unsigned long)) p;
    if ((p = chain_slot("NPC::TakeDamage", NPC_VTABLE, SLOT_TAKE_DAMAGE, (void *) w_npc_take))) o_npc_take = (fn_take) p;
    luaport_hooks_ready(o_game_update != NULL);
}
