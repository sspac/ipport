/* ffroomgfx.h - Fiend Folio room marker (150.1000): native grid sheets and partial RoomGfx.
 *
 * The grid path changes ChangeRock layers 0..4 and crawlspace wall/decoration/loaded-gravity
 * sheets. ffbackdrop.h separately ports StageAPI wall/floor sprites for selected subthemes and
 * common room geometries. Pits (including animation/frame preservation), bridges, doors and
 * narrow-room backdrop shapes are NOT implemented; see C70 LEEME for the exact boundaries.
 *
 * Source: ff-test/main.lua:1406-1690, 2351-2432; replacements.lua:1656-1661;
 * StageAPI grid/gridgfx.lua:119-135, 156-199, 655-679; puzzlelocks.lua:97-127.
 */
#define FFG_MAX_THEME 55
typedef struct { int id; const char *rocks; const char *crawl_tiles; } ffg_theme_t;
static const ffg_theme_t g_ffg_theme_tab[] = {
    { 1,  "gfx/grid/rocks_dankdepths.png", 0 },
    { 2,  "gfx/grid/smoky_rocks.png", 0 },
    { 3,  "gfx/grid/rocks_pipes.png", 0 },
    { 4,  "gfx/grid/rocks_honeyedcellar.png", 0 },
    { 5,  "gfx/grid/rocks_utero.png", 0 },
    { 6,  "gfx/grid/rocks_primitive.png", 0 },
    { 7,  "gfx/grid/rock_challenge_placeholderrecolor.png", 0 },
    { 8,  "gfx/grid/rocks_trash.png", 0 },
    { 9,  "gfx/grid/rocks_peepee.png", 0 },
    { 10, "gfx/grid/morbus/morbus_rocks.png", 0 },
    { 11, "gfx/grid/rocks_mausoleumb.png", 0 },
    { 12, "gfx/grid/rocks_psionic.png", 0 },
    { 13, "gfx/grid/rocks_ashpit_irradiated.png", 0 },
    { 14, "gfx/grid/rocks_sheol_surreal.png", 0 },
    { 15, 0, 0 }, /* MadommeBackdrop has no GridGfx in main.lua:1770. */
    { 50, "gfx/grid/rocks_crawlspace_luscious.png", "gfx/grid/tiles_itemdungeon_luscious.png" },
    { 51, "gfx/grid/rocks_crawlspace_ossuary.png", "gfx/grid/tiles_itemdungeon_ossuary.png" },
    { 52, "gfx/grid/rocks_crawlspace.png", "gfx/grid/tiles_itemdungeon_pipes.png" },
    { 53, "gfx/grid/rocks_crawlspace.png", "gfx/grid/tiles_itemdungeon_creature.png" },
    { 54, "gfx/grid/rocks_crawlspace_fortress.png", "gfx/grid/tiles_itemdungeon_fortress.png" },
    { 55, "gfx/grid/rocks_crawlspace_insulation.png", "gfx/grid/tiles_itemdungeon_insulation.png" },
};
#define FFG_NTHEME ((int) (sizeof g_ffg_theme_tab / sizeof g_ffg_theme_tab[0]))
static int g_ffg_active, g_ffg_delay;
static unsigned long g_ffg_desc;
typedef struct { unsigned long grid, sprite; int theme, type, rocks_done, tiles_done; } ffg_cell_t;
static ffg_cell_t g_ffg_cells[FG_MAXC];

static const ffg_theme_t *ffg_theme(int id) {
    for (int i = 0; i < FFG_NTHEME; i++) if (g_ffg_theme_tab[i].id == id) return &g_ffg_theme_tab[i];
    return 0;
}
static void fg_gridgfx_reset(void) {
    g_ffg_active = 0; g_ffg_delay = 0; g_ffg_desc = 0; memset(g_ffg_cells, 0, sizeof g_ffg_cells);
}
static void fg_gridgfx_select(int id) {
    const ffg_theme_t *t = ffg_theme(id); unsigned long room = fg_room();
    if (!t || !room) return;
    unsigned long desc = fg_desc_of(room);
    if (g_ffg_desc != desc || g_ffg_active != id) memset(g_ffg_cells, 0, sizeof g_ffg_cells);
    g_ffg_desc = desc; g_ffg_active = id;
    /* Fiend Folio schedules crawlspace tile replacement one update later (main.lua:2393-2430). */
    g_ffg_delay = id >= 50 ? 1 : 0;
}
static int ffg_rock_type(int type) {
    return type == GT_ROCK || type == GT_ROCKB || type == GT_ROCKT || type == GT_ROCK_BOMB ||
           type == GT_ROCK_ALT || type == GT_ROCK_SS || type == GT_PILLAR || type == GT_ROCK_SPIKED ||
           type == GT_ROCK_ALT2 || type == GT_ROCK_GOLD;
}
static int ffg_keyblock(unsigned long room, int idx, unsigned long grid) {
    fgs_t *e = fg_entry(room, idx, grid); int chain = 0;
    if (!e) return 0;
    const fgk_t *k = fg_kind(e->kid);
    return k && fgb_col(k->sp_var, &chain) >= 0; /* the four key + four chain variants (:97-127). */
}
static void fg_gridgfx_tick(void) {
    unsigned long room = fg_room(); int w, h;
    if (!room || !fg_dims(room, &w, &h)) { fg_gridgfx_reset(); return; }
    unsigned long desc = fg_desc_of(room);
    if (desc != g_ffg_desc) { g_ffg_desc = desc; g_ffg_active = 0; g_ffg_delay = 0; memset(g_ffg_cells, 0, sizeof g_ffg_cells); }
    if (!g_ffg_active || g_ffg_delay > 0) { if (g_ffg_delay > 0) g_ffg_delay--; return; }
    const ffg_theme_t *t = ffg_theme(g_ffg_active); if (!t || !g_sheet_l) return;
    for (int idx = 0; idx < w * h; idx++) {
        unsigned long grid = fg_at(room, idx); if (!grid) { memset(&g_ffg_cells[idx], 0, sizeof g_ffg_cells[idx]); continue; }
        int type = fg_gtype(grid); unsigned long spr = grid + FG_OFF_SPR; ffg_cell_t *c = &g_ffg_cells[idx];
        if (c->grid != grid || c->sprite != spr || c->theme != g_ffg_active || c->type != type) {
            memset(c, 0, sizeof *c); c->grid = grid; c->sprite = spr; c->theme = g_ffg_active; c->type = type;
        }
        if (!*((const unsigned char *) spr + 0x149)) continue; /* Lua checks gravity sprites are loaded. */
        if (!c->rocks_done && ffg_rock_type(type)) {
            c->rocks_done = 1;
            if (t->rocks) for (int layer = 0; layer < 5; layer++) g_sheet_l((void *) spr, layer, t->rocks);
        }
        if (!c->tiles_done && t->crawl_tiles && (type == GT_WALL || type == GT_DECORATION || type == GT_GRAVITY)) {
            c->tiles_done = 1;
            if (!(type == GT_WALL && ffg_keyblock(room, idx, grid))) g_sheet_l((void *) spr, 0, t->crawl_tiles);
        }
    }
}

/* StageAPI effect renderer for backdrops: see ffbackdrop.h. */
#include "ffbackdrop.h"

/* Entity 150.1000 is FF's room marker. The current Room descriptor, not a global last-room
 * value, scopes the subtype so skins cannot leak into the next room. */
static void ai_ffroomgfx(en_t *s, unsigned long e) {
    if (!ffg_theme(s->sub)) return; /* leave unknown subtypes alone rather than consume them. */
    if (!s->init) { s->init = 1; fg_gridgfx_select(s->sub); ffbd_apply(s->sub); }
    en_remove(e);
}
static const enemy_t g_tab_roomgfx[] = {
    { 150, 1000, ai_ffroomgfx, 0, 0, 0, 0, 0 },
};
#define N_TAB_ROOMGFX ((int) (sizeof g_tab_roomgfx / sizeof g_tab_roomgfx[0]))
