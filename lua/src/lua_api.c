/*
 * Lua layer: the native half of the API.
 *
 * PROJECT BABYLON calls REPENTOGON's exported C functions through the FFI.
 * Here the same role is played by one struct of function pointers handed to
 * Lua as __PORT_API (lua/scripts/10_native.lua declares the identical struct;
 * keep the two in the same order). A struct instead of exported symbols: our
 * library is loaded RTLD_LOCAL by Android, so ffi.C could not find them.
 *
 * Every function wraps one game function the port already measured and uses:
 * the address and the argument list come from the layer named next to it.
 * Plain fields (stats, position, hearts...) are not here: Lua reads them
 * directly through FFI structs with the measured offsets (20_entity.lua).
 */
#include <stdint.h>
#include <string.h>
#include <stdlib.h>
#include "lua_port.h"

void *shim_str_assign(void *self, const char *s);              /* cxxstr.c: an Apple-layout std::string */
unsigned long shim_eid_list_now(void);                         /* eid.c: the room's entity list, this frame */
int shim_eid_readable(const void *p, unsigned long n);         /* eid.c */

#define B ((unsigned long) luaport_base())

/* the globals */
#define GAME_PTR            0xac3b90        /* spawner.c */
#define MANAGER_PTR         0xac2428        /* mods.c */
#define GAME_PLAYERS        0x25c40         /* the player manager (ffminion.c) */
#define GAME_PLAYER_LIST    0x25c50         /* begin, end (ffheart.c) */
#define GAME_ROOM           0x21550         /* ffminion.c */
#define FONT_TERMINUS       0x56728         /* Manager+: the font the game itself loads (mods.c) */
#define ZERO_VECTOR         0x95e7a0        /* eid.c */
#define LIST_ARRAY          0x78            /* entity list: the array, the count (eid.c) */
#define LIST_COUNT          0x84

/* the functions */
#define FN_PLAYER_AT        0x4da574        /* (manager, index) -> player (ffminion.c) */
#define FN_SPAWN            0x88fcbc        /* (game, type, variant, pos*, vel*, spawner, subtype, seed, 0) (spawner.c) */
#define FN_RANDOM           0x7f1cc0        /* () -> a random int (spawner.c) */
#define FN_HAS_COLLECTIBLE  0x4eeb74        /* (player, id, ignore modifiers) (statsplus.c) */
#define FN_COLLECTIBLE_NUM  0x4ff70c        /* (player, id, only true) (spawner.c) */
#define FN_EVALUATE_ITEMS   0x4f0ee4        /* (player) (statsplus.c) */
#define FN_ADD_COLLECTIBLE  0x500588        /* (player, id, charge, add console, slot, vardata) (spawner.c) */
#define FN_REMOVE_COLLECTIBLE 0x5051e0      /* (player, id, ignore modifiers, slot, from the form) (spawner.c) */
#define FN_ADD_TRINKET      0x5039f8        /* (player, id, first time) (spawner.c) */
#define FN_ADD_CARD         0x515170        /* (player, id) (spawner.c) */
#define FN_TRINKET_MULT     0x506238        /* (player, id) -> int (statsplus.c) */
#define FN_ADD_MAX          0x4ee8a0        /* (player, n, ignore keeper) (spawner_stats.c) */
#define FN_ADD_RED          0x4f0338        /* (player, n, 1) */
#define FN_ADD_SOUL         0x4ef2d0        /* (player, n) */
#define FN_ADD_BLACK        0x4ef078        /* (player, n) */
#define FN_ADD_BONE         0x4ef5c4        /* (player, n) */
#define FN_ADD_COINS        0x4f0a14        /* (player, n) */
#define FN_ADD_BOMBS        0x4f0ca0        /* (player, n) */
#define FN_ADD_KEYS         0x4f0d20        /* (player, n) */
#define FN_TELEPORT         0x53b920        /* (player, pos*, 0, 0) (spawner.c) */
#define FN_ACTION_HELD      0x671c5c        /* (0, action, controller) (items.c) */
#define FN_ACTION_TRIGGERED 0x671c6c        /* (0, action, controller) (fffireball.h) */
#define FN_KCOLOR           0x8a34f4        /* (kcolor*, r, g, b, a) (mods.c) */
#define FN_DRAW_SCALED      0x8be42c        /* (font, text, kcolor*, box, centre, x, y, sx, sy) (mods.c) */
#define FN_TEXT_WIDTH       0x8bdec8        /* (font, text) -> int (mods.c) */
#define FN_FONT_INIT        0x8bdd90        /* Font::Font, in place (eid.c) */
#define FN_FONT_LOAD        0x8bd4f4        /* (font, path, NULL) (eid.c) */
#define FONT_BYTES          0x80000
#define FN_SPRITE_NEW       0x89c16c        /* Sprite::Sprite, in place (eid.c) */
#define SPRITE_BYTES        0x158
#define FN_SPRITE_LOAD      0x89fe24        /* (sprite, std::string*, load graphics) */
#define FN_SPRITE_PLAY      0x89e82c        /* (sprite, name, force) (ffminion.c) */
#define FN_SPRITE_SETFRAME  0x89eab8        /* (sprite, name, frame) */
#define FN_SPRITE_UPDATE    0x89d598        /* (sprite) (ffminion.c) */
#define FN_SPRITE_RENDER    0x89e4c0        /* (sprite, pos*, topleft*, bottomright*) (eid.c) */
#define FN_SPRITE_REPLACE   0x8a0228        /* (sprite, layer, std::string*) (marked.c) */
#define FN_SPRITE_GRAPHICS  0x8a0284        /* (sprite, 0) */
#define FN_WORLD_TO_SCREEN  0x7f1fa0        /* (vector*, round) -> vector (ffminion.c) */
#define FN_GRID_INDEX       0x5a18ac        /* (room, vector*) */
#define FN_GRID_COLLISION   0x59aca0        /* (room, index) */
#define FN_GRID_SPAWN       0x59abc4        /* (room, index, type, variant, seed, vardata) */

typedef struct { float x, y; } v2;

static unsigned long game(void) { return B ? *(const unsigned long *) (B + GAME_PTR) : 0; }

static void *api_game(void) { return (void *) game(); }
static void *api_manager(void) { return B ? (void *) *(const unsigned long *) (B + MANAGER_PTR) : NULL; }

static int api_player_count(void) {
    unsigned long g = game();
    if (!g) return 0;
    const unsigned long *list = (const unsigned long *) (g + GAME_PLAYER_LIST);
    if (!list[0] || list[1] < list[0]) return 0;
    return (int) ((list[1] - list[0]) / sizeof(unsigned long));
}

static void *api_player_at(int i) {
    unsigned long g = game();
    if (!g || i < 0 || i >= api_player_count()) return NULL;
    return (void *) ((unsigned long (*)(unsigned long, int)) (B + FN_PLAYER_AT))(g + GAME_PLAYERS, i);
}

static int api_entity_count(void) {
    unsigned long list = shim_eid_list_now();
    if (!list || !shim_eid_readable((const void *) list, LIST_COUNT + 4)) return 0;
    return *(const int *) (list + LIST_COUNT);
}

static void *api_entity_at(int i) {
    unsigned long list = shim_eid_list_now();
    if (!list || i < 0 || i >= api_entity_count()) return NULL;
    const unsigned long *arr = *(const unsigned long *const *) (list + LIST_ARRAY);
    return arr ? (void *) arr[i] : NULL;
}

static int api_readable(const void *p, unsigned long n) { return p && shim_eid_readable(p, n); }

static void *api_spawn(int type, int variant, int subtype, float x, float y, float vx, float vy, void *spawner, int seed) {
    unsigned long g = game();
    if (!g) return NULL;
    float pos[2] = { x, y }, vel[2] = { vx, vy };
    if (!seed) seed = ((int (*)(void)) (B + FN_RANDOM))();
    return (void *) ((unsigned long (*)(unsigned long, int, int, const float *, const float *, unsigned long, int, int, int))
                     (B + FN_SPAWN))(g, type, variant, pos, vel, (unsigned long) spawner, subtype, seed, 0);
}

static int api_random(void) { return ((int (*)(void)) (B + FN_RANDOM))(); }

static int api_has_collectible(void *p, int id, int ignore) { return ((int (*)(void *, int, int)) (B + FN_HAS_COLLECTIBLE))(p, id, ignore) & 1; }
static int api_collectible_num(void *p, int id, int only_true) { return ((int (*)(void *, int, int)) (B + FN_COLLECTIBLE_NUM))(p, id, only_true); }
static void api_evaluate_items(void *p) { ((void (*)(void *)) (B + FN_EVALUATE_ITEMS))(p); }
static void api_add_collectible(void *p, int id, int charge, int console, int slot, int vardata) {
    ((void (*)(void *, int, int, int, int, int)) (B + FN_ADD_COLLECTIBLE))(p, id, charge, console, slot, vardata);
}
static void api_remove_collectible(void *p, int id, int ignore, int slot, int form) {
    ((void (*)(void *, int, int, int, int)) (B + FN_REMOVE_COLLECTIBLE))(p, id, ignore, slot, form);
}
static void api_add_trinket(void *p, int id, int first) { ((void (*)(void *, int, int)) (B + FN_ADD_TRINKET))(p, id, first); }
static void api_add_card(void *p, int id) { ((void (*)(void *, int)) (B + FN_ADD_CARD))(p, id); }
static int api_trinket_mult(void *p, int id) { return ((int (*)(void *, int)) (B + FN_TRINKET_MULT))(p, id); }

static void api_add_hearts(void *p, int kind, int n) {
    switch (kind) {
    case 0: ((void (*)(void *, int, int)) (B + FN_ADD_MAX))(p, n, 0); break;
    case 1: ((void (*)(void *, int, int)) (B + FN_ADD_RED))(p, n, 1); break;
    case 2: ((void (*)(void *, int)) (B + FN_ADD_SOUL))(p, n); break;
    case 3: ((void (*)(void *, int)) (B + (n > 0 ? FN_ADD_BLACK : FN_ADD_SOUL)))(p, n); break;
    case 4: ((void (*)(void *, int)) (B + FN_ADD_BONE))(p, n); break;
    }
}
static void api_add_counter(void *p, int kind, int n) {
    static const unsigned long FN[3] = { FN_ADD_COINS, FN_ADD_BOMBS, FN_ADD_KEYS };
    if (kind >= 0 && kind < 3) ((void (*)(void *, int)) (B + FN[kind]))(p, n);
}
static void api_teleport(void *p, float x, float y) {
    float to[2] = { x, y };
    ((void (*)(void *, const float *, int, int)) (B + FN_TELEPORT))(p, to, 0, 0);
}

static int api_action(int action, int controller, int triggered) {
    return ((int (*)(unsigned long, int, int)) (B + (triggered ? FN_ACTION_TRIGGERED : FN_ACTION_HELD)))(0, action, controller) & 1;
}

static void draw(unsigned long font, const char *text, float x, float y, float sx, float sy,
                 float r, float g, float b, float a, int box, int centre) {
    unsigned char colour[32];
    memset(colour, 0, sizeof(colour));
    ((void (*)(void *, float, float, float, float)) (B + FN_KCOLOR))(colour, r, g, b, a);
    ((void (*)(unsigned long, const char *, void *, int, int, float, float, float, float)) (B + FN_DRAW_SCALED))
        (font, text, colour, box, centre, x, y, sx, sy);
}
static void api_render_text(const char *text, float x, float y, float sx, float sy, float r, float g, float b, float a) {
    unsigned long m = (unsigned long) api_manager();
    if (m && text) draw(m + FONT_TERMINUS, text, x, y, sx, sy, r, g, b, a, 0, 0);
}
static int api_text_width(const char *text) {
    unsigned long m = (unsigned long) api_manager();
    return (m && text) ? ((int (*)(unsigned long, const char *)) (B + FN_TEXT_WIDTH))(m + FONT_TERMINUS, text) : 0;
}

static void *api_font_new(void) {
    void *f = calloc(1, FONT_BYTES);
    if (f) ((void (*)(void *)) (B + FN_FONT_INIT))(f);
    return f;
}
static int api_font_load(void *f, const char *path) {
    if (!f || !path) return 0;
    ((void (*)(void *, const char *, void *)) (B + FN_FONT_LOAD))(f, path, NULL);
    /* +0x38 is allocated before the file is looked for (eid.c), so it says nothing: a missing file leaves the glyph
     * table at +0x50 (one u16 per code point, 65535 = no glyph) empty */
    const unsigned short *glyphs = (const unsigned short *) ((unsigned char *) f + 0x50);
    return glyphs['A'] != 0xffff || glyphs['a'] != 0xffff;
}
static void api_font_draw(void *f, const char *text, float x, float y, float sx, float sy,
                          float r, float g, float b, float a, int box, int centre) {
    if (f && text) draw((unsigned long) f, text, x, y, sx, sy, r, g, b, a, box, centre);
}
static int api_font_width(void *f, const char *text) {
    return (f && text) ? ((int (*)(void *, const char *)) (B + FN_TEXT_WIDTH))(f, text) : 0;
}

static void *api_sprite_new(void) {
    void *s = calloc(1, SPRITE_BYTES + 0x100);       /* eid.c builds them in 0x158 bytes; some slack */
    if (s) ((void (*)(void *)) (B + FN_SPRITE_NEW))(s);
    return s;
}
static void api_sprite_load(void *s, const char *path, int graphics) {
    long long raw[3] = { 0, 0, 0 };
    shim_str_assign(raw, path);
    ((void (*)(void *, const void *, int)) (B + FN_SPRITE_LOAD))(s, raw, graphics);
}
static void api_sprite_play(void *s, const char *name, int force) { ((void (*)(void *, const char *, int)) (B + FN_SPRITE_PLAY))(s, name, force); }
static void api_sprite_set_frame(void *s, const char *name, int frame) { ((void (*)(void *, const char *, int)) (B + FN_SPRITE_SETFRAME))(s, name, frame); }
static void api_sprite_update(void *s) { ((void (*)(void *)) (B + FN_SPRITE_UPDATE))(s); }
static void api_sprite_render(void *s, float x, float y) {
    float pos[2] = { x, y };
    ((void (*)(void *, const void *, const void *, const void *)) (B + FN_SPRITE_RENDER))
        (s, pos, (const void *) (B + ZERO_VECTOR), (const void *) (B + ZERO_VECTOR));
}
static void api_sprite_replace(void *s, int layer, const char *path) {
    long long raw[3] = { 0, 0, 0 };
    shim_str_assign(raw, path);
    ((void (*)(void *, int, const void *)) (B + FN_SPRITE_REPLACE))(s, layer, raw);
}
static void api_sprite_graphics(void *s) { ((void (*)(void *, int)) (B + FN_SPRITE_GRAPHICS))(s, 0); }

static void api_world_to_screen(float x, float y, float *out) {
    float w[2] = { x, y };
    v2 r = ((v2 (*)(const float *, int)) (B + FN_WORLD_TO_SCREEN))(w, 0);
    out[0] = r.x; out[1] = r.y;
}

static unsigned long room(void) { unsigned long g = game(); return g ? *(const unsigned long *) (g + GAME_ROOM) : 0; }
static int api_grid_index(float x, float y) {
    unsigned long r = room(); float p[2] = { x, y };
    return r ? ((int (*)(unsigned long, const float *)) (B + FN_GRID_INDEX))(r, p) : -1;
}
static int api_grid_collision(int index) {
    unsigned long r = room();
    return r ? ((int (*)(unsigned long, int)) (B + FN_GRID_COLLISION))(r, index) : 0;
}
static int api_grid_spawn(int index, int type, int variant, unsigned seed, int vardata) {
    unsigned long r = room();
    return r ? ((int (*)(unsigned long, int, int, int, unsigned, int)) (B + FN_GRID_SPAWN))(r, index, type, variant, seed, vardata) & 1 : 0;
}
static void *api_room(void) { return (void *) room(); }

static void api_set_wants(int cb, int on) { if (cb >= 0 && cb < LUACB_MAX) g_luaport_wants[cb] = (unsigned char) (on != 0); }

/*
 * The game's keyboard state, a byte per GLFW key (objc.c KB_CURRENT / KB_PREVIOUS):
 * the arrays the game's own keyboard device reads, so a key is down here exactly
 * when the game sees it down. which: 0 held now, 1 pressed this update.
 */
#define KB_CURRENT  0xac59d8
#define KB_PREVIOUS 0xac61da
#define KB_KEYS     0x401
static void *api_base(void) { return (void *) B; }
int luaport_run_continued;                         /* set by lua_hooks.c when the run was continued */
static int api_continued(void) { int c = luaport_run_continued; luaport_run_continued = 0; return c; }

static int api_key_state(int key, int which) {
    if (key < 0 || key >= KB_KEYS) return 0;
    int now = *(const unsigned char *) (B + KB_CURRENT + key) != 0;
    if (which == 0) return now;
    return now && *(const unsigned char *) (B + KB_PREVIOUS + key) == 0;
}

/* the touch pointer (uikit.c) in the overlay's window units, converted to the render area's (screen.c) */
int shim_touch_pointer(float *x, float *y) __attribute__((weak));
unsigned shim_touch_downs(void) __attribute__((weak));
float shim_screen_overlay_to_area_x(float x) __attribute__((weak));
float shim_screen_overlay_to_area_y(float y) __attribute__((weak));
/* the render units the Lua side draws in (screen.c: the canvas, 480 wide plus the widening) */
float shim_screen_width(void) __attribute__((weak));
float shim_screen_height(void) __attribute__((weak));
static void api_screen_size(float *out) {
    out[0] = shim_screen_width ? shim_screen_width() : 480.0f;
    out[1] = shim_screen_height ? shim_screen_height() : 270.0f;
}

static int api_pointer(float *out) {
    float x = 0, y = 0;
    int down = shim_touch_pointer ? shim_touch_pointer(&x, &y) : 0;
    out[0] = shim_screen_overlay_to_area_x ? shim_screen_overlay_to_area_x(x) : x;
    out[1] = shim_screen_overlay_to_area_y ? shim_screen_overlay_to_area_y(y) : y;
    out[2] = shim_touch_downs ? (float) shim_touch_downs() : 0.0f;
    return down;
}

/* keep this order identical to struct PortApi in lua/scripts/10_native.lua */
struct PortApi {
    void *(*game)(void);
    void *(*manager)(void);
    void *(*room)(void);
    int (*player_count)(void);
    void *(*player_at)(int);
    int (*entity_count)(void);
    void *(*entity_at)(int);
    int (*readable)(const void *, unsigned long);
    void *(*spawn)(int, int, int, float, float, float, float, void *, int);
    int (*random)(void);
    int (*has_collectible)(void *, int, int);
    int (*collectible_num)(void *, int, int);
    void (*evaluate_items)(void *);
    void (*add_collectible)(void *, int, int, int, int, int);
    void (*remove_collectible)(void *, int, int, int, int);
    void (*add_trinket)(void *, int, int);
    void (*add_card)(void *, int);
    int (*trinket_mult)(void *, int);
    void (*add_hearts)(void *, int, int);
    void (*add_counter)(void *, int, int);
    void (*teleport)(void *, float, float);
    int (*action)(int, int, int);
    void (*render_text)(const char *, float, float, float, float, float, float, float, float);
    int (*text_width)(const char *);
    void *(*font_new)(void);
    int (*font_load)(void *, const char *);
    void (*font_draw)(void *, const char *, float, float, float, float, float, float, float, float, int, int);
    int (*font_width)(void *, const char *);
    void *(*sprite_new)(void);
    void (*sprite_load)(void *, const char *, int);
    void (*sprite_play)(void *, const char *, int);
    void (*sprite_set_frame)(void *, const char *, int);
    void (*sprite_update)(void *);
    void (*sprite_render)(void *, float, float);
    void (*sprite_replace)(void *, int, const char *);
    void (*sprite_graphics)(void *);
    void (*world_to_screen)(float, float, float *);
    int (*grid_index)(float, float);
    int (*grid_collision)(int);
    int (*grid_spawn)(int, int, int, unsigned, int);
    void (*set_wants)(int, int);
    int (*key_state)(int, int);
    void *(*base)(void);
    int (*continued)(void);
    int (*pointer)(float *);
    void (*screen_size)(float *);
    int (*challenge_total)(void);
    void (*set_controls)(int, int);
    int (*patch_word)(unsigned long, unsigned, unsigned, unsigned);
};

/* one instruction of the image, written the way the layer's other runtime patches are (loader.c: the word must be one of the two expected) */
int shim_patch_word(unsigned long off, unsigned was_a, unsigned was_b, unsigned now);
static int api_patch_word(unsigned long off, unsigned was_a, unsigned was_b, unsigned now) { return shim_patch_word(off, was_a, was_b, now); }

static const struct PortApi API = {
    api_game, api_manager, api_room, api_player_count, api_player_at, api_entity_count, api_entity_at,
    api_readable, api_spawn, api_random, api_has_collectible, api_collectible_num, api_evaluate_items,
    api_add_collectible, api_remove_collectible, api_add_trinket, api_add_card, api_trinket_mult,
    api_add_hearts, api_add_counter, api_teleport, api_action, api_render_text, api_text_width,
    api_font_new, api_font_load, api_font_draw, api_font_width,
    api_sprite_new, api_sprite_load, api_sprite_play, api_sprite_set_frame, api_sprite_update,
    api_sprite_render, api_sprite_replace, api_sprite_graphics, api_world_to_screen,
    api_grid_index, api_grid_collision, api_grid_spawn, api_set_wants, api_key_state, api_base, api_continued, api_pointer, api_screen_size,
    luaport_challenge_total, luaport_set_controls, api_patch_word,
};

const void *luaport_api(void) { return &API; }
