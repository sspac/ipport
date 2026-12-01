/* ffgrid.h - FF's custom grids as REAL engine grids (replaces the NPC pseudo-grids of ffen_g8.h / g9 / g10 and the shove + memory of ffen_g15.h).
 *
 * WHAT THE MOD DOES (ffscripts: 38 x StageAPI.CustomGrid + puzzlelocks.lua): a custom grid is a grid of the engine's own BaseType (GRID_WALL, GRID_POOP, GRID_PILLAR...)
 * whose sprite is replaced (customgrids.lua:176-206 of BOIStageAPI15: sprite:Load(Anm2, true); sprite:Play(Animation)). The 183.x / 184.x entity the room file holds is only
 * the marker (SpawnerEntity). StageAPI keeps what the player did to it in its own table and, on coming back, takes the grid the game restored (GetGridEntity) and re-applies
 * the sprite; it only respawns one that is missing (customgrids.lua:176-193).
 *
 * WHAT THE ENGINE ALREADY DOES AND IS USED HERE (every address read in the disassembly of isaac.arm64, see MAPA_LUA_MOTOR.md):
 *   - Room::SpawnGridEntity 0x59abc4 (room, idx, type, variant, seed, varData): refuses a tile that already collides or whose path cost is above 900; destroys a non blocking
 *     grid that was there (vtable slot 1). Builds the object with the factory 0x6b85bc, stores its pointer at room+0x30+idx*8.
 *   - the grid's saved state is the 32 bytes grid+0x08..+0x28 (type +8, variant +0xc, state +0x10, spawn count +0x14, seed +0x18, VARDATA +0x1c, initialised +0x20).
 *     Room::Save (0x59d488..0x59e4f4) copies them for every cell that holds a grid into the room descriptor; loading a room rebuilds every saved cell with 0x59ab70
 *     (0x5a41ac..0x5a423c). So a real grid FF creates is kept and restored by the game itself: existence, type, variant, state and VarData. Nothing parallel is kept here.
 *   - collision: the grid's class at grid+0x40 (Room::GetGridCollision 0x59aca0) and the path cost table at room+0xe98 (ints, one per tile). The whole tile blocks for
 *     the player, the monsters and the projectiles; the port's own path finder (ffminion.c grid_direct) reads that same table.
 *   - the sprite lives at grid+0x48 (the base ctor 0x6b7310 builds it with Sprite::Sprite 0x89c16c there; the object is 0x1a0 bytes).
 *
 * WHAT IS KEPT HERE: the FF kind of each grid, in a side table keyed by (room descriptor *(room+8), cell) with the base type as a check (fgs_t). It cannot live in VarData: the c66
 * log showed the engine DECREMENTS the VarData of rocks / ROCKB (0x..1b00 -> 0x..1afe, the borrow changes the kind byte: totems and mushrooms turned into other grids) and ZEROES a poop's.
 * The table is wiped on a new floor. The grid itself (existence, type, state) is still saved and restored by the engine; what is lost after "continue" (app restart) is only the FF kind.
 * A lock that broke leaves a decoration whose entry says "spent" so that the marker the room file respawns does not bring it back.
 *
 * NOT TOUCHED: what the engine does by itself with the base type (hits, the four states of a poop, rubble, its loot) is not imitated. A grid's own behaviour from the Lua
 * (the callbacks POST_CUSTOM_GRID_*) runs from fg_tick(), once per tick, over the room's cells (the marker, the Lua's SpawnerEntity, is consumed by ai_fgmark()).
 */
#include <stdlib.h>

#define FG_MAXC     448
#define FG_MARK     0x46470000u
#define FG_MARKMASK 0xffff0000u
#define FG_SPENT    0xfe
#define FG_OFF_TYPE 0x08
#define FG_OFF_VAR  0x0c
#define FG_OFF_STATE 0x10
#define FG_OFF_VDATA 0x1c
#define FG_OFF_CLASS 0x40
#define FG_OFF_SPR  0x48
#define FG_OFF_SPR_FRAME 0x98          /* sprite+0x50: the main animation state's frame (float) - the entity's E_SPR_FRAME 0xa0 minus its sprite at 0x50 */
#define FG_ROOM_W   0x14
#define FG_ROOM_H   0x18
#define FG_ROOM_GRIDS 0x30
#define FG_ROOM_PATH 0xe98
#define FG_GRIDCOLL_NONE 0
#define FG_GRIDCOLL_PIT 1
#define FG_GRIDCOLL_OBJECT 2
#define FG_GRIDCOLL_SOLID 3
#define FG_GRIDCOLL_WALL 4
/* GridEntityType */
enum { GT_DECORATION = 1, GT_ROCK = 2, GT_ROCKB = 3, GT_ROCKT = 4, GT_ROCK_BOMB = 5, GT_ROCK_ALT = 6, GT_PIT = 7, GT_SPIKES = 8, GT_SPIKES_ONOFF = 9, GT_SPIDERWEB = 10,
       GT_LOCK = 11, GT_TNT = 12, GT_FIREPLACE = 13, GT_POOP = 14, GT_WALL = 15, GT_GRAVITY = 19, GT_PRESSURE_PLATE = 20, GT_ROCK_SS = 22, GT_TELEPORTER = 23,
       GT_PILLAR = 24, GT_ROCK_SPIKED = 25, GT_ROCK_ALT2 = 26, GT_ROCK_GOLD = 27 };
/* flags of a kind */
#define FGF_DRIVEN   1u     /* the port sets the sprite frame every tick (from the anm2 table), as the Lua's sprite:Update() does for walls, which the engine does not update */
#define FGF_NOSPRITE 2u     /* NoOverrideGridSprite: the engine's own sprite stays */
#define FGF_OVERRIDE 4u     /* OverrideGridSpawns: what the engine spawns at the break (pickups, spiders, farts, creep...) is removed */
#define FGF_KEEP     8u     /* the marker's NPC stays as the grid's Hitbox entity (the lever: totems.lua:503-515) */

typedef struct fg_s fg_t;
typedef struct fgs_s fgs_t;                    /* the FF kind of a cell, kept here (see below): the engine rewrites VarData of rocks and poops */
typedef struct {
    int sp_type, sp_var;                    /* the marker the room file holds: Lua SpawnerEntity */
    int base, bvar;                         /* BaseType, BaseVariant */
    const char *name, *anm2, *anim;         /* Lua name (logs), Anm2, Animation */
    unsigned flags;
    int broken;                             /* the State that means destroyed (StageAPI.DefaultBrokenGridStateByType: poop 1000, rock 2, web 1 ...), 0 = never */
    float ea, er, eg, eb; const char *gib;  /* PoopExplosionColor (alpha, offset rgb) and PoopGibSheet; ea = 0: none */
    void (*spawn)(fg_t *, int restoring);   /* POST_SPAWN_CUSTOM_GRID */
    void (*upd)(fg_t *);                    /* POST_CUSTOM_GRID_UPDATE */
    void (*destroy)(fg_t *);                /* POST_CUSTOM_GRID_DESTROY */
    const char *lua;                        /* file:line of the Lua definition (the log says it when something is wrong) */
    const char *todo;                       /* non-null: what of this grid's Lua is not ported (logged as NOT_DONE when it is bound) */
} fgk_t;

struct fg_s {
    int used, idx, kid; unsigned long grid; const fgk_t *k; fgs_t *ent;
    float pos[2];
    int type, variant, key;                 /* the marker's type / variant: the key of the anm2 table */
    int init, age, state, broken, af, alen, aloop, dframe, last_state, checked, wait, pin;
    char anim[32];
    int i[12]; float f[8]; unsigned long ref, ref2, fx;                /* fx: an effect that carries this grid's animations (the fire pot's flames) */
};

struct fgs_s { unsigned long desc; short idx; unsigned char kid, pd; int btype; };
static fgs_t g_fgs[4096]; static int g_fgs_n, g_fgs_stage = -1, g_fgs_frame;
static fgs_t *fgs_find(unsigned long desc, int idx) { for (int i = 0; i < g_fgs_n; i++) if (g_fgs[i].desc == desc && g_fgs[i].idx == idx) return &g_fgs[i]; return 0; }
static fgs_t *fgs_put(unsigned long desc, int idx, int kid, int btype) {
    fgs_t *e = fgs_find(desc, idx);
    if (!e) { if (g_fgs_n >= 4096) return 0; e = &g_fgs[g_fgs_n++]; memset(e, 0, sizeof *e); e->desc = desc; e->idx = (short) idx; }
    e->kid = (unsigned char) kid; e->btype = btype; return e;
}
static fg_t g_fg[FG_MAXC];
static int g_fg_noover;                                                                     /* StageAPI.TemporaryIgnoreSpawnOverride: the callbacks' own spawns are never removed */
static int g_fg_w, g_fg_h; static unsigned long g_fg_roomp, g_fg_rkey; static int g_fg_ticks, g_fg_rframe;   /* g_fg_rframe: Room:GetFrameCount() */
static int g_fg_pend_idx[16], g_fg_pend_left[16], g_fg_pend_try[16];     /* decorations to put where a lock was (the Lua's scheduleForUpdate x3) */
static int fg_nkinds(void);
static const fgk_t *fg_kind(int kid);
static const fgk_t *fg_kind_by_marker(int type, int var, int *kid);
static void fg_destroy_hook(fg_t *g);

/* ---------------------------------------------------------------------------------------------------------- the engine's room / grid objects */
static unsigned long fg_room(void) { return g_room ? g_room() : 0; }
static int fg_dims(unsigned long room, int *w, int *h) {
    int W = *(const int *) (room + FG_ROOM_W), H = *(const int *) (room + FG_ROOM_H);
    if (W < 3 || H < 3 || W * H > FG_MAXC) return 0;
    *w = W; *h = H; return 1;
}
static unsigned long fg_at(unsigned long room, int idx) { unsigned long p = *(const unsigned long *) (room + FG_ROOM_GRIDS + (unsigned long) idx * 8); return p > 0x100000ul ? p : 0; }
static int *fg_pathp(unsigned long room, int idx) { return (int *) (room + FG_ROOM_PATH + (unsigned long) idx * 4); }
static int fg_idx_xy(int w, int h, float x, float y) {
    int c = (int) floorf((x - 20.0f) / 40.0f), r = (int) floorf((y - 100.0f) / 40.0f);
    if (c < 0 || r < 0 || c >= w || r >= h) return -1;
    return c + r * w;
}
static void fg_xy_idx(int w, int idx, float *x, float *y) { *x = 40.0f + 40.0f * (float) (idx % w); *y = 120.0f + 40.0f * (float) (idx / w); }   /* Room::GetGridPosition 0x59d1d4 */
static int fg_gtype(unsigned long grid) { return *(const int *) (grid + FG_OFF_TYPE); }
static int fg_gstate(unsigned long grid) { return *(const int *) (grid + FG_OFF_STATE); }
static unsigned fg_vdata(unsigned long grid) { return *(const unsigned *) (grid + FG_OFF_VDATA); }
static unsigned long fg_desc_of(unsigned long room) { return *(const unsigned long *) (room + 8); }
/* the FF entry of the grid on a cell: only if it is the same base type (a rock the player destroyed and the engine replaced is not ours any more) */
static fgs_t *fg_entry(unsigned long room, int idx, unsigned long grid) { fgs_t *e = fgs_find(fg_desc_of(room), idx); return e && grid && e->btype == fg_gtype(grid) ? e : 0; }
static void *fg_spr(const fg_t *g) { return g->fx && *(const unsigned char *) (g->fx + E_EXISTS) ? (void *) (g->fx + E_SPRITE) : (void *) (g->grid + FG_OFF_SPR); }

/* the persistent byte (VarData bits 7..0) of a grid */
static int fg_pd(const fg_t *g) { return g->ent ? g->ent->pd : 0; }
static void fg_pd_set(fg_t *g, int v) { if (g->ent) g->ent->pd = (unsigned char) v; }

/* Room::RemoveGridEntity as the engine itself does it when a grid goes (0x5ab8c8..0x5ab8e8, 0x5a8f7c..0x5a8f90): the path cost to 0, the slot to null, the destructor (vtable slot 1) */
static void fg_remove_raw(unsigned long room, int idx) {
    unsigned long grid = fg_at(room, idx); if (!grid) return;
    *fg_pathp(room, idx) = 0;
    *(unsigned long *) (room + FG_ROOM_GRIDS + (unsigned long) idx * 8) = 0;
    unsigned long vt = *(const unsigned long *) grid; void (*dtor)(unsigned long) = (void (*)(unsigned long)) *(const unsigned long *) (vt + 8);
    dtor(grid);
}
static int fg_spawn_raw(unsigned long room, int idx, int type, int variant, unsigned seed, unsigned vdata) {
    if (!g_grid_spawn) return 0;
    return g_grid_spawn(room, idx, type, variant, seed, (int) vdata);
}

/* ---------------------------------------------------------------------------------------------------------- animations of a grid (the same table as the monsters') */
static void fg_play(fg_t *g, const char *name) {
    if (!strcmp(g->anim, name)) return;
    strncpy(g->anim, name, sizeof g->anim - 1); g->anim[sizeof g->anim - 1] = 0;
    g->af = 0; g->pin = 0;
    const ffa_t *a = ffa_find((unsigned) g->key, name);
    g->alen = a ? a->len : 0; g->aloop = a ? a->loop : 1;
    if (!a) FFLOG(FFC_ASSET_MISSING, FFKEY(g->type, g->variant), "grid %d.%d (%s) has no animation '%s' in the table (ffanim_table.h)", g->type, g->variant, g->k ? g->k->name : "?", name);
    if (g_play) g_play(fg_spr(g), name, 1);
}
static void fg_replay(fg_t *g, const char *name) { g->anim[0] = 0; fg_play(g, name); }
static int fg_finished(const fg_t *g, const char *name) { return !strcmp(g->anim, name) && !g->aloop && g->alen && g->af >= g->alen; }
static int fg_playing(const fg_t *g) { return g->alen && (g->aloop || g->af < g->alen); }
static int fg_event(const fg_t *g, const char *name, const char *ev) {
    const ffa_t *a = ffa_find((unsigned) g->key, name); if (!a || strcmp(g->anim, name)) return 0;
    for (int i = 0; i < a->evn; i++) if (!strcmp(ffe_tab[a->ev0 + i].name, ev) && ffe_tab[a->ev0 + i].frame == g->af) return 1;
    return 0;
}
static void fg_setframe(fg_t *g, const char *name, int frame) {
    g->af = frame; g->pin = 1; strncpy(g->anim, name, sizeof g->anim - 1); g->anim[sizeof g->anim - 1] = 0;
    const ffa_t *a = ffa_find((unsigned) g->key, name); g->alen = a ? a->len : 0; g->aloop = a ? a->loop : 1;
    if (g_setframe) g_setframe(fg_spr(g), name, frame);
}
/* drive the frame: the Lua's sprite:Update() every tick (walls and the teleporter pad do not get it from the engine) */
static void fg_drive(fg_t *g) {
    if (!g->anim[0] || !g_setframe || g->pin) return;
    g->af++;
    int f = g->af;
    if (g->alen > 0) { if (g->aloop) f %= g->alen; else if (f >= g->alen) f = g->alen - 1; }
    g_setframe(fg_spr(g), g->anim, f);
}

/* ---------------------------------------------------------------------------------------------------------- the cell <-> grid binding */
static void fg_style(fg_t *g) {
    const fgk_t *k = g->k; void *spr = fg_spr(g);
    if (!k->anm2 || (k->flags & FGF_NOSPRITE) || !g_load) return;
    g_load(spr, k->anm2);
    if (!*((const unsigned char *) spr + 0x149)) FFLOG(FFC_ASSET_MISSING, FFKEY(g->type, g->variant), "grid %d.%d (%s, %s): Sprite::Load of '%s' left the loaded flag at 0", g->type, g->variant, k->name, k->lua, k->anm2);
    if (k->anim) { g->anim[0] = 0; fg_play(g, k->anim); }
}
static void fg_cell_clear(fg_t *g) { memset(g, 0, sizeof *g); }
static void fg_bind(unsigned long room, int idx, unsigned long grid, int kid, int restoring) {
    fg_t *g = &g_fg[idx]; const fgk_t *k = fg_kind(kid); if (!k) return;
    int sub = g->wait;                                   /* a marker leaves the sub type of its spawner here before the grid exists */
    fg_cell_clear(g);
    g->used = 1; g->idx = idx; g->kid = kid; g->grid = grid; g->k = k; g->ent = fgs_find(fg_desc_of(room), idx); g->type = k->sp_type; g->variant = k->sp_var;
    g->key = (int) (((unsigned) k->sp_type << 20) | ((unsigned) k->sp_var << 4));
    fg_xy_idx(g_fg_w, idx, &g->pos[0], &g->pos[1]);
    g->state = fg_gstate(grid); g->last_state = g->state; g->i[7] = sub;
    fg_style(g);
    if (k->spawn) k->spawn(g, restoring);
    if (!g->used) return;                                 /* the spawn callback removed it (a lock that had broken) */
    if (k->todo) FFLOG(FFC_NOT_DONE, FFKEY(g->type, g->variant), "grid %d.%d (%s): %s", g->type, g->variant, k->name, k->todo);
    int cls = *(const int *) (grid + FG_OFF_CLASS), path = *fg_pathp(room, idx);
    FFLOG(restoring ? FFC_GRID_RESTORE : FFC_GRID_SAVE, FFKEY(g->type, g->variant), "%s grid %d.%d (%s) idx %d at (%.0f,%.0f) base %d/%d state %d vardata %08x: collision class %d, path cost %d (whole tile)",
          restoring ? "restored" : "created", g->type, g->variant, k->name, idx, (double) g->pos[0], (double) g->pos[1], fg_gtype(grid), *(const int *) (grid + FG_OFF_VAR), g->state, fg_vdata(grid), cls, path);
    FFLOG(FFC_GRID_COLLISION, FFKEY(g->type, g->variant), "grid %d.%d (%s) idx %d: class %d at grid+0x40, path cost %d at room+0xe98, room %dx%d tiles (the engine's own cell: it blocks the whole tile for the player, the monsters and the projectiles)",
          g->type, g->variant, k->name, idx, cls, path, g_fg_w, g_fg_h);
}

/* the marker (the Lua's SpawnerEntity) becomes the real grid. A grid with an FF mark already on the tile (the game restored it) is kept as it is: the marker is only the room file's
 * entity coming back in a room that was not cleared. The room file's own grid on the tile (a rock...) goes, as StageAPI does (roomHandler.lua:1030-1043). */
static int fg_spawn_marker(int type, int var, int sub, const float *pos) {
    unsigned long room = fg_room(); int w, h, kid = 0;
    const fgk_t *k = fg_kind_by_marker(type, var, &kid);
    if (!k) { FFLOG(FFC_UNHANDLED, FFKEY(type, var), "marker %d.%d.%d has no grid kind in ffgrid.h", type, var, sub); return 0; }
    if (!room || !fg_dims(room, &w, &h)) { FFLOG(FFC_GRID_LOST, FFKEY(type, var), "marker %d.%d (%s): no room object / dimensions", type, var, k->name); return 0; }
    g_fg_w = w; g_fg_h = h;
    int idx = fg_idx_xy(w, h, pos[0], pos[1]);
    if (idx < 0) { FFLOG(FFC_GRID_LOST, FFKEY(type, var), "marker %d.%d (%s) at (%.0f,%.0f) is outside the %dx%d tile grid", type, var, k->name, (double) pos[0], (double) pos[1], w, h); return 0; }
    unsigned long have = fg_at(room, idx); fgs_t *ex = fgs_find(fg_desc_of(room), idx);
    if (ex && (ex->kid == FG_SPENT || (have && ex->btype == fg_gtype(have)))) {
        FFLOG(FFC_GRID_RESTORE, FFKEY(type, var), "marker %d.%d (%s) idx %d: the cell already has an FF entry (kind %d, state %d): kept, the marker is dropped", type, var, k->name, idx, ex->kid, have ? fg_gstate(have) : -1);
        return 1;
    }
    if (have) {
        FFLOG(FFC_GRID_SAVE, FFKEY(type, var), "marker %d.%d (%s) idx %d: the room file's grid of type %d is replaced", type, var, k->name, idx, fg_gtype(have));
        fg_remove_raw(room, idx);
    }
    *fg_pathp(room, idx) = 0;
    unsigned seed = (unsigned) (xs(&g_seed) & 0x7fffffffu);
    if (!fg_spawn_raw(room, idx, k->base, k->bvar, seed, 0)) {
        FFLOG(FFC_GRID_LOST, FFKEY(type, var), "marker %d.%d (%s, %s) idx %d: Room::SpawnGridEntity(type %d, variant %d) refused it (the tile collides or its path cost is above 900: %d)", type, var, k->name, k->lua, idx, k->base, k->bvar, *fg_pathp(room, idx));
        return 0;
    }
    unsigned long grid = fg_at(room, idx);
    if (!grid) { FFLOG(FFC_GRID_LOST, FFKEY(type, var), "marker %d.%d (%s) idx %d: SpawnGridEntity said yes but the slot is empty", type, var, k->name, idx); return 0; }
    g_fg[idx].wait = sub; fgs_put(fg_desc_of(room), idx, kid, k->base);
    fg_bind(room, idx, grid, kid, 0);
    return 1;
}

/* a grid of a kind goes away (the Lua's customGrid:Remove() with a decoration put in its place, three tries as scheduleForUpdate(.., k) for k = 1..3) */
static void fg_become_spent(fg_t *g) {
    unsigned long room = fg_room(); int idx = g->idx; if (!room) return;
    fg_remove_raw(room, idx);
    for (int i = 0; i < 16; i++) if (g_fg_pend_left[i] <= 0) { g_fg_pend_idx[i] = idx; g_fg_pend_left[i] = 1; g_fg_pend_try[i] = 0; break; }
    fg_cell_clear(g);
}
static void fg_pending_tick(unsigned long room) {
    for (int i = 0; i < 16; i++) {
        if (g_fg_pend_left[i] <= 0) continue;
        if (--g_fg_pend_left[i] > 0) continue;
        int idx = g_fg_pend_idx[i];
        if (fg_at(room, idx) || !fg_spawn_raw(room, idx, GT_DECORATION, 0, 0, 0)) {
            if (++g_fg_pend_try[i] < 3) { g_fg_pend_left[i] = 1; continue; }
            FFLOG(FFC_GRID_LOST, FFKEY(g_fg_pend_idx[i], 0), "idx %d: the decoration that replaces a spent grid was refused three times", idx);
        } else fgs_put(fg_desc_of(room), idx, FG_SPENT, GT_DECORATION);
    }
}

/* ---------------------------------------------------------------------------------------------------------- the tick */
static void fg_state_log(fg_t *g) {
    int st = fg_gstate(g->grid);
    if (st != g->last_state) { FFLOG(FFC_STATE, FFKEY(g->type, g->variant), "grid %d.%d (%s) idx %d: engine state %d -> %d", g->type, g->variant, g->k->name, g->idx, g->last_state, st); g->last_state = st; }
    g->state = st;
}
static void fg_tick(void) {
    unsigned long room = fg_room();
    if (!room) { if (g_fg_roomp) memset(g_fg, 0, sizeof g_fg); g_fg_roomp = 0; return; }
    int w, h; if (!fg_dims(room, &w, &h)) return;
    if (room != g_fg_roomp || w != g_fg_w || h != g_fg_h) { g_fg_roomp = room; g_fg_w = w; g_fg_h = h; }
    g_fg_ticks++;
    { unsigned long gm = en_game(); int st = gm ? *(const int *) gm * 16 + *(const int *) (gm + 4) : -2, fr = g_frame_fn ? g_frame_fn() : 0; if (st != g_fgs_stage || fr < g_fgs_frame) { g_fgs_n = 0; g_fgs_stage = st; } g_fgs_frame = fr; }
    { unsigned long rk = *(const unsigned long *) (room + 8); if (rk != g_fg_rkey) { g_fg_rkey = rk; g_fg_rframe = 0; } g_fg_rframe++; }
    fg_pending_tick(room);
    for (int idx = 0; idx < w * h; idx++) {
        fg_t *g = &g_fg[idx]; unsigned long grid = fg_at(room, idx);
        if (!grid) { if (g->used) { FFLOG(FFC_STATE, FFKEY(g->type, g->variant), "grid %d.%d (%s) idx %d is gone from the room", g->type, g->variant, g->k->name, idx); fg_cell_clear(g); } continue; }
        fgs_t *en = fg_entry(room, idx, grid);
        if (!en) { if (g->used) { FFLOG(FFC_STATE, FFKEY(g->type, g->variant), "grid %d.%d idx %d is no longer an FF grid (the engine replaced it)", g->type, g->variant, idx); fg_cell_clear(g); } continue; }
        int kid = en->kid;
        if (kid == FG_SPENT) { if (g->used) fg_cell_clear(g); continue; }
        if (!g->used || g->grid != grid || g->kid != kid) { fg_bind(room, idx, grid, kid, 1); if (!g->used) continue; }
        g->ent = en;
        g->age++;
        fg_state_log(g);
        const fgk_t *k = g->k;
        if (k->broken && g->state == k->broken && !g->broken) { g->broken = 1; g->dframe = g_frame_fn ? g_frame_fn() : g_fg_ticks; g_fg_noover++; if (k->destroy) k->destroy(g); g_fg_noover--; fg_destroy_hook(g); if (!g->used) continue; }
        if (k->upd) k->upd(g);
        if (g->used && (k->flags & FGF_DRIVEN)) fg_drive(g);
        else if (g->used) g->af++;                                                           /* the engine plays it: only the counter (the Lua's IsPlaying / GetFrame) */
    }
}


#include "ffgrid_beh.h"
#include "ffgrid_table.h"
static int fg_nkinds(void) { return FG_NK; }
static const fgk_t *fg_kind(int kid) { return kid >= 1 && kid <= FG_NK ? &g_fgk[kid - 1] : 0; }
static const fgk_t *fg_kind_by_marker(int type, int var, int *kid) {
    for (int i = 0; i < FG_NK; i++) if (g_fgk[i].sp_type == type && g_fgk[i].sp_var == var) { if (kid) *kid = i + 1; return &g_fgk[i]; }
    return 0;
}
#include "ffroomgfx.h"

/* the per-tick entry (ffen_g6a.h en_burn_tick calls it under this name): the grids, what they leave on the floor, the totem launch */
static void en_g15_tick(void) { fg_tick(); fg_gridgfx_tick(); fg_fx_tick(); fgb_launch_tick(); }
