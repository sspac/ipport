/*
 * Host test of the Lua layer (x86-64 Linux, no device, no game image).
 *
 * A fake "image" is mapped: every game function lua_api.c calls gets a small
 * x86 jump at its offset to a fake below, and the globals (Game, Manager) point
 * at fake objects laid out with the same offsets. lua_api.c and lua_port.c are
 * compiled unchanged; lua_hooks.c is not (it writes arm64 code) - the frames
 * are driven by calling the luaport_on_* entry points the hooks would call.
 *
 *   bash lua/test/run_host_test.sh
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <sys/mman.h>
#include "../src/lua_port.h"

void shim_lua_setup(const char *config_dir);
void shim_lua_render(void);

#define IMAGE_SIZE 0xc00000
static unsigned char *img;
static int fails;
#define CHECK(c, ...) do { if (!(c)) { fails++; printf("FAIL %s:%d: ", __FILE__, __LINE__); printf(__VA_ARGS__); printf("\n"); } } while (0)

/* ---------- the fake world ---------- */
static unsigned char *game, *manager, *room, *list;
static unsigned char *players[4];
static int nplayers;
static unsigned char *ents[64];
static int nents;
static int drawn;
static char last_text[256];
static int evaluated, has_calls;

static unsigned char *new_entity(int type, int variant, int sub, float x, float y) {
    unsigned char *e = calloc(1, 0x2800);
    *(int *) (e + 0x30) = nents + 1;
    *(int *) (e + 0x38) = type; *(int *) (e + 0x3c) = variant; *(int *) (e + 0x40) = sub;
    e[0x1c2] = 1;
    *(float *) (e + 0x310) = x; *(float *) (e + 0x314) = y;
    *(float *) (e + 0x354) = 10; *(float *) (e + 0x358) = 10;
    ents[nents++] = e;
    *(int *) (list + 0x84) = nents;
    return e;
}

static unsigned long f_player_at(unsigned long mgr, int i) { (void) mgr; return (unsigned long) players[i]; }
static unsigned long f_spawn(unsigned long g, int type, int variant, const float *pos, const float *vel,
                             unsigned long sp, int sub, int seed, int flag) {
    (void) g; (void) vel; (void) sp; (void) seed; (void) flag;
    return (unsigned long) new_entity(type, variant, sub, pos[0], pos[1]);
}
static int f_random(void) { return 12345; }
static int f_has(unsigned long p, int id, int ign) { (void) p; (void) ign; has_calls++; return id == 7; }
static void f_eval(unsigned long p) { (void) p; evaluated++; }
static void f_add_coins(unsigned long p, int n) { *(int *) (p + 0x16e0) += n; }
static int g_null_adds, g_null_removes, g_null_key;
static void f_add_null(unsigned long obj, int key) { (void) obj; g_null_adds++; g_null_key = key; }
static void f_remove_null(unsigned long obj, int key) { (void) obj; g_null_removes++; g_null_key = key; }
static int g_transition[4];
static void f_change_room(unsigned long g, int idx, int dir, int anim, unsigned long player, int dim) {
    (void) player; *(int *) (g + 0x2156c) += 100; g_transition[0] = idx; g_transition[1] = dir; g_transition[2] = anim; g_transition[3] = dim;
}
static void f_add_soul(unsigned long p, int n) { *(int *) (p + 0x16c4) += n; }
static void f_kcolor(float *c, float r, float g, float b, float a) { c[0] = r; c[1] = g; c[2] = b; c[3] = a; }
static void f_draw(unsigned long font, const char *t, void *c, int box, int centre, float x, float y, float sx, float sy) {
    (void) font; (void) c; (void) box; (void) centre; (void) x; (void) y; (void) sx; (void) sy;
    drawn++; snprintf(last_text, sizeof(last_text), "%s", t);
}
static int f_width(unsigned long font, const char *t) { (void) font; return (int) strlen(t) * 6; }
static int f_action(unsigned long z, int a, int c) { (void) z; (void) c; return a == 8; }
static int sfx_played = -1;
static void f_sfx(unsigned long m, int id, int delay, int loop, float vol, float pitch, float pan) {
    (void) m; (void) delay; (void) loop; (void) vol; (void) pitch; (void) pan; sfx_played = id;
}
static int f_grid_index(unsigned long r, const float *p) { (void) r; return (int) (p[0] / 40) + 15 * (int) (p[1] / 40); }

static unsigned f_curses(unsigned long g) { return *(unsigned *) (g + 0x0c); }
static char hud_text[64]; static int hud_has_desc = -1;
static void f_hud_text(unsigned long h, const char *name, const char *desc, int x3, int has) {
    (void) h; (void) desc; (void) x3; snprintf(hud_text, sizeof(hud_text), "%s", name); hud_has_desc = has;
}
static unsigned char item1[0x100];
static unsigned long f_coll_cfg(unsigned long cfg, int id) { (void) cfg; return id == 1 ? (unsigned long) item1 : 0; }
static unsigned char card5[0x78], pill3[0x58], null9[0x100];
static unsigned long f_null_cfg(unsigned long cfg, int id) { (void) cfg; return id == 9 || id == 5 ? (unsigned long) null9 : 0; }
static unsigned long f_card_cfg(unsigned long cfg, int id) { (void) cfg; return id == 5 ? (unsigned long) card5 : 0; }
static unsigned long f_pill_cfg(unsigned long cfg, int id) { (void) cfg; return id == 3 ? (unsigned long) pill3 : 0; }
static int pool_flags = -1;
/* the fortune paper: joins the list's lines with '|' (libc++ list of std::string) */
static char fortune_seen[256];
static void f_fortune(unsigned long hud, unsigned long *head) {
    (void) hud; fortune_seen[0] = 0;
    for (unsigned long *n = (unsigned long *) head[1]; n != head; n = (unsigned long *) n[1]) {
        unsigned char *str = (unsigned char *) (n + 2);
        const char *data = str[23] >= 0x80 ? *(const char **) str : (const char *) str;
        size_t len = str[23] >= 0x80 ? ((unsigned long *) str)[1] : str[23];
        if (fortune_seen[0]) strcat(fortune_seen, "|");
        strncat(fortune_seen, data, len);
    }
    if (head[2] != 2) strcat(fortune_seen, "!size");
}
/* GetRoomByIdx: grid 84 -> list 0, grid 71 -> list 1, -100 the current room, else a blank one */
static unsigned char blank_desc[0x100];
static unsigned char *f_room_by_idx(unsigned char *g, int idx, int dim) {
    (void) dim;
    if (idx == 84 || idx == -100) return g + 0x18;
    if (idx == 71) return g + 0x18 + 0x100;
    return blank_desc;
}
/* the grid: a rock (type 2, variant 0, state 1) at index 20; its vtable's Hurt / Destroy count calls */
struct vec2 { float x, y; };
static struct vec2 f_grid_pos(unsigned char *r, int idx) {
    int w = *(int *) (r + 0x14);
    struct vec2 v = { (float) (idx % w) * 40 + 40, (float) (idx / w) * 40 + 120 };
    return v;
}
static int grid_hurts, grid_destroys;
static int f_grid_hurt(void *g, int dmg) { (void) g; grid_hurts += dmg; return 1; }
static int f_grid_destroy(void *g, int immediate) { (void) g; grid_destroys += immediate ? 10 : 1; return 1; }
static void *grid_vt[8];
static unsigned char rock20[0x80], door7[0x380];
static int f_greed(void *g) { (void) g; return 1; }
static int f_room_frames(unsigned char *r) { return 120 - *(int *) (r + 0x191c); }
static int f_paused(void *g) { (void) g; return 1; }
/* a pad device: index 1, button A (4) held, Start (15) gone down this frame */
static int f_dev_pressed(void *d, int b) { (void) d; return b == 4 || b == 15; }
static int f_dev_triggered(void *d, int b) { (void) d; return b == 15; }
static void *pad_vtable[8];
static void *pad_device[2] = { pad_vtable, 0 };
static float f_action_value(void *in, int action, int controller, int *dev) { (void) in; (void) controller; (void) dev; return action == 1 ? 0.5f : action == 2 ? 1.0f : 0.0f; }
int shim_touch_pointer(float *x, float *y) { *x = 100.0f; *y = 50.0f; return 1; }
unsigned shim_touch_downs(void) { return 7; }
static void *f_device_at(void *mgr, int idx) { (void) mgr; return idx == 1 ? pad_device : 0; }
static int f_abs_stage(int *g) { int st = g[0]; return st < 5 ? 2 * st - 1 : st == 5 ? 10 : 0; }
static int f_pool_room(unsigned long pool, int type, unsigned seed) { (void) pool; (void) seed; return type == 2 ? 1 : 0; }
static int f_pool_coll(unsigned long pool, int type, unsigned seed, unsigned flags, int def) {
    (void) pool; (void) seed; (void) def; pool_flags = (int) flags; return type == 0 ? 33 : 0;
}

/* the image: movabs rax, fn; jmp rax at the offset */
static void place(unsigned long off, void *fn) {
    unsigned char *c = img + off;
    c[0] = 0x48; c[1] = 0xb8; memcpy(c + 2, &fn, 8); c[10] = 0xff; c[11] = 0xe0;
}

/* lua_content.c: the resource table and the game's loaders, recorded */
static char pack_paths[16][160]; static int npack;
void shim_pack_add(const char *path, const void *data, long length) {
    (void) data; (void) length;
    if (npack < 16) snprintf(pack_paths[npack++], sizeof(pack_paths[0]), "%s", path);
}
static char loads[16][200]; static int nloads;
static unsigned long load_mod_arg;
static void record(const char *what, unsigned long on, const char *path, unsigned long arg) {
    if (nloads < 16) snprintf(loads[nloads++], sizeof(loads[0]), "%s %lx %s %s", what, on, path, arg == 1 ? "add" : arg ? "mod" : "none");
    if (arg > 1) load_mod_arg = arg;
}
/* the game's resource open: the fake resolves nothing, so the probes report "missing" */
static void *f_res_open(void *res, const char *path) { (void) res; (void) path; return NULL; }
static void f_load_items(unsigned long on, const char *path, unsigned long arg) { record("items", on, path, arg); }
static void f_load_entities(unsigned long on, const char *path, unsigned long arg) {
    record("entities", on, path, arg);
    (*(unsigned long *) (on + 0x10))++;                   /* one more entry in the entity map */
}
static void f_load_challenges(unsigned long on, const char *path, unsigned long arg) {
    record("challenges", on, path, arg);
    unsigned long *v = (unsigned long *) (on + 0x56138);   /* the loader writes the record of its id, unchecked */
    unsigned char *rec = (unsigned char *) v[0] + 46 * 0xf0;
    memcpy(rec, "Mod Challenge", 13); rec[23] = 13;
}
static unsigned long resized_to;
static void f_vector_resize(unsigned long vec, unsigned long n) {
    unsigned long *v = (unsigned long *) vec;
    unsigned char *old = (unsigned char *) v[0], *neu = calloc(n, 0xf0);
    memcpy(neu, old, (v[1] - v[0]) < n * 0xf0 ? (v[1] - v[0]) : n * 0xf0);
    v[0] = (unsigned long) neu; v[1] = (unsigned long) neu + n * 0xf0; resized_to = n;
}
static void f_read_pools(unsigned long on, const char *path, unsigned long arg) { record("pools", on, path, arg); }

/* lua_api.c's other neighbours in the real library */
void *shim_str_assign(void *self, const char *s) { (void) s; return self; }
unsigned long shim_eid_list_now(void) { return (unsigned long) list; }
int shim_eid_readable(const void *p, unsigned long n) { (void) n; return p != NULL; }

static void frame(void) {
    luaport_on_pre_update();
    *(int *) (game + 0x1af34c) += 1;
    luaport_on_update();
    for (int i = 0; i < nplayers; i++) {
        if (luaport_wants(LUACB_POST_PEFFECT_UPDATE)) luaport_on_entity(LUACB_POST_PEFFECT_UPDATE, (unsigned long) players[i]);
        if (luaport_wants(LUACB_POST_PLAYER_UPDATE)) luaport_on_entity(LUACB_POST_PLAYER_UPDATE, (unsigned long) players[i]);
    }
    for (int i = 0; i < nents; i++) {
        int t = *(int *) (ents[i] + 0x38);
        if (t >= 10 && t < 1000) {
            if (luaport_wants(LUACB_PRE_NPC_UPDATE) && luaport_on_entity(LUACB_PRE_NPC_UPDATE, (unsigned long) ents[i])) continue;
            if (luaport_wants(LUACB_NPC_UPDATE)) luaport_on_entity(LUACB_NPC_UPDATE, (unsigned long) ents[i]);
        }
    }
    for (int i = 0; i < nents; i++) {
        int t = *(int *) (ents[i] + 0x38);
        if (t >= 10 && t < 1000 && luaport_wants(LUACB_POST_NPC_RENDER)) luaport_on_entity_render(LUACB_POST_NPC_RENDER, (unsigned long) ents[i], 0, 0);
    }
    shim_lua_render();
}

int main(int argc, char **argv) {
    const char *dir = argc > 1 ? argv[1] : ".";
    img = mmap(NULL, IMAGE_SIZE, PROT_READ | PROT_WRITE | PROT_EXEC, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    game = calloc(1, 0x260000); manager = calloc(1, 0x60000); room = calloc(1, 0x3000); list = calloc(1, 0x100);
    *(unsigned char **) (list + 0x78) = (unsigned char *) ents;
    *(unsigned char **) (img + 0xac3b90) = game;
    *(unsigned char **) (img + 0xac2428) = manager;
    {   /* the entity config: a std::map of two entries, root "Gaper" (10.0.0) with right child "Pooter" (14.0.0) */
        unsigned char *cfg = manager + 0x56150, *a = calloc(1, 0x1d8), *b = calloc(1, 0x1d8);
        unsigned char **ha = (unsigned char **) a, **hb = (unsigned char **) b;
        ha[1] = b; ha[2] = cfg + 8; hb[2] = a;
        *(int *) (a + 0x28) = 10; strcpy((char *) a + 0x38, "Gaper"); a[0x38 + 23] = 5;
        *(int *) (b + 0x28) = 14; *(int *) (b + 0x2c) = 1; strcpy((char *) b + 0x38, "Pooter"); b[0x38 + 23] = 6;
        *(unsigned char **) cfg = a; *(unsigned char **) (cfg + 8) = a; *(unsigned long *) (cfg + 0x10) = 2;
    }
    {   /* the sound table: two records, the second named "Boom" */
        unsigned char *recs = calloc(2, 0x1f0);
        strcpy((char *) recs + 0x1f0 + 0x1d8, "Boom"); recs[0x1f0 + 0x1d8 + 23] = 4;
        *(unsigned char **) (manager + 0x55ea0 + 8) = recs; *(unsigned char **) (manager + 0x55ea0 + 0x10) = recs + 2 * 0x1f0;
    }
    {   /* challenges: three records of 0xf0, inline names at +0 (libc++: length in byte 23) */
        static unsigned char chal[3 * 0xf0];
        memcpy(chal + 0xf0, "Pitch Black", 11); chal[0xf0 + 23] = 11;
        memcpy(chal + 0x1e0, "High Brow", 9); chal[0x1e0 + 23] = 9;
        *(unsigned char **) (manager + 0x56138) = chal; *(unsigned char **) (manager + 0x56138 + 8) = chal + sizeof chal;
    }
    *(float *) (manager + 0x55ec8 + 0x20) = 0.75f;   /* settings block: MapOpacity */
    *(float *) (manager + 0x55ec8 + 0x44) = 0.5f;    /* HudOffset */
    *(unsigned char **) (game + 0x21550) = room;
    *(int *) (room + 0x191c) = 20;      /* the frame the room was entered */
    *(int *) (room + 0x21e0) = 55;      /* boss id */
    *(int *) (game + 0x1cf438) = 12;    /* challenge */
    *(int *) (room + 0x14) = 15; *(int *) (room + 0x18) = 9;
    *(int *) (game + 0x0c) = 0x40;      /* curse of the blind */
    /* the floor: two rooms, the current one list index 0 at grid index 84, a 1x1 default room */
    static unsigned char cfg0[0x100], cfg1[0x100];
    *(int *) (cfg0 + 0x8) = 1; *(int *) (cfg0 + 0x5c) = 1;
    *(int *) (cfg1 + 0x8) = 4; *(int *) (cfg1 + 0x5c) = 1;
    static unsigned char spawn0[0x18], ents0[24];
    *(int *) cfg0 = 5; *(int *) (cfg0 + 4) = 1; memcpy(cfg0 + 0x18, "Start Room", 10); cfg0[0x18 + 23] = 10;
    *(unsigned long *) (cfg0 + 0x40) = 0x05;     /* LEFT0 and RIGHT0 */
    *(int *) (cfg0 + 0xc) = 7; cfg0[0x30] = 3; *(float *) (cfg0 + 0x34) = 2.5f; cfg0[0x5a] = 13; cfg0[0x5b] = 7;
    *(unsigned char **) (cfg0 + 0x50) = spawn0; *(unsigned short *) (cfg0 + 0x58) = 1;
    *(unsigned short *) spawn0 = 4; *(unsigned short *) (spawn0 + 2) = 5;
    *(unsigned char **) (spawn0 + 8) = ents0; spawn0[0x10] = 2;
    *(int *) ents0 = 10; *(unsigned short *) (ents0 + 4) = 1; *(unsigned short *) (ents0 + 6) = 2; *(float *) (ents0 + 8) = 1.5f;
    *(int *) (ents0 + 12) = 20;
    *(float *) (spawn0 + 0x14) = 2.5f; *(float *) (ents0 + 12 + 8) = 1.0f;
    *(int *) (game + 0x21510) = 2;
    unsigned char *d0 = game + 0x18, *d1 = game + 0x18 + 0x100;
    *(unsigned *) (d0 + 0x64) = 0x22; *(unsigned *) (d0 + 0x68) = 0x11; *(unsigned *) (d0 + 0x6c) = 0x33;
    *(int *) (d0 + 0) = 84; *(int *) (d0 + 4) = 84; *(unsigned char **) (d0 + 0x10) = cfg0;
    *(int *) (d1 + 0) = 71; *(int *) (d1 + 4) = 71; *(unsigned char **) (d1 + 0x10) = cfg1;
    *(int *) (d1 + 0x48) = 5; *(int *) (d1 + 0x4c) = 2;     /* DisplayFlags, VisitedCount */
    *(unsigned char **) (room + 8) = d0;
    grid_vt[5] = (void *) f_grid_hurt; grid_vt[6] = (void *) f_grid_destroy;
    *(void ***) rock20 = grid_vt; *(int *) (rock20 + 8) = 2; *(int *) (rock20 + 0x10) = 1; *(int *) (rock20 + 0x28) = 20;
    *(unsigned char **) (room + 0x30 + 20 * 8) = rock20;
    /* a door in slot 1 (up) at grid index 7, from a default room to a treasure room at grid 71 */
    *(void ***) door7 = grid_vt; *(int *) (door7 + 8) = 16; *(int *) (door7 + 0x28) = 7;
    *(int *) (door7 + 0x1a0) = 1; *(int *) (door7 + 0x1a4) = 1; *(int *) (door7 + 0x1a8) = 4;
    *(int *) (door7 + 0x1ac) = 1; *(int *) (door7 + 0x30c) = 71;
    *(unsigned char **) (room + 0x30 + 7 * 8) = door7;
    *(unsigned char **) (room + 0xe30 + 1 * 8) = door7; *(int *) (room + 0xe70 + 1 * 4) = 7;
    *(int *) (game + 0x21558) = 84;

    players[0] = new_entity(1, 0, 0, 320, 280); nplayers = 1;
    *(float *) (players[0] + 0x1844) = 3.5f;   /* Damage */
    *(int *) (players[0] + 0x16e0) = 5;        /* coins */
    {   /* a null-item map: two nodes, keys ~5 and ~9 (a libc++ tree: left, right at the node start, key +0x1c, count +0x20) */
        static unsigned char n1[0x30], n2[0x30];
        *(int *) (n1 + 0x1c) = ~5; *(int *) (n1 + 0x20) = 2; *(unsigned char **) n1 = n2;
        *(int *) (n2 + 0x1c) = ~9; *(int *) (n2 + 0x20) = 1;
        *(unsigned char **) (players[0] + 0x2748 + 0x10) = n1;
        *(unsigned char **) (players[0] + 0x2748 + 8) = n2;                                 /* begin = the leftmost node */
        *(unsigned char **) (n2 + 0x10) = n1; *(unsigned char **) (n1 + 0x10) = players[0] + 0x2748 + 0x10;   /* parents */
        static unsigned char coll_bytes[8], trinket_bytes[4];
        coll_bytes[3] = 2; trinket_bytes[1] = 1;
        *(unsigned char **) (players[0] + 0x2748 + 0x20) = coll_bytes; *(unsigned char **) (players[0] + 0x2748 + 0x28) = coll_bytes + 8;
        *(unsigned char **) (players[0] + 0x2748 + 0x38) = trinket_bytes; *(unsigned char **) (players[0] + 0x2748 + 0x40) = trinket_bytes + 4;
    }
    nents = 0; *(int *) (list + 0x84) = 0;     /* the player is not in the room list for this test */
    unsigned long *pl = (unsigned long *) (game + 0x25c50);
    pl[0] = (unsigned long) players; pl[1] = (unsigned long) (players + 1);
    new_entity(10, 0, 0, 100, 100);            /* a gaper */

    place(0x4da574, f_player_at); place(0x88fcbc, f_spawn); place(0x7f1cc0, f_random);
    place(0x4eeb74, f_has); place(0x4f0ee4, f_eval); place(0x4f0a14, f_add_coins); place(0x4ef2d0, f_add_soul); place(0x88f8cc, f_change_room); place(0x5d143c, f_add_null); place(0x5d1618, f_remove_null);
    place(0x8a34f4, f_kcolor); place(0x8be42c, f_draw); place(0x8bdec8, f_width); place(0x671c5c, f_action);
    place(0x5a18ac, f_grid_index); place(0x7f06cc, f_sfx);
    place(0x6d02c4, f_curses); place(0x73f7f4, f_coll_cfg); place(0x877ea8, f_pool_coll); place(0x877a3c, f_pool_room); place(0x6ece18, f_fortune); place(0x6d4cb8, f_room_by_idx); place(0x59d1d4, f_grid_pos); place(0x88c994, f_greed); place(0x5b3520, f_room_frames); place(0x88f6a4, f_paused); place(0x8b5d18, f_device_at); place(0x8b6728, f_action_value); pad_vtable[6] = (void *) f_dev_pressed; pad_vtable[7] = (void *) f_dev_triggered; place(0x6dd964, f_abs_stage); place(0x6ec3c4, f_hud_text);
    /* item 1: a passive, "The Sad Onion" inline (libc++ short string), quality 1, tags TEARS_UP | NO_EDEN */
    *(int *) (item1 + 0x00) = 1; *(int *) (item1 + 0x04) = 1;
    memcpy(item1 + 0x08, "The Sad Onion", 13); item1[0x08 + 23] = 13;
    *(int *) (item1 + 0xc8) = 1; *(unsigned long long *) (item1 + 0xc0) = (1ull << 32) | (1ull << 19);
    *(unsigned short *) (item1 + 0x7e) = 15;
    /* the collectibles vector: two entries */
    static unsigned long coll_vec[2];
    *(unsigned long **) (manager + 0x55f30) = coll_vec; *(unsigned long **) (manager + 0x55f38) = coll_vec + 2;
    /* card 5 "The Hermit" (hud "10_TheHermit", tarot), pill effect 3 "Bad Trip" (class 3-) */
    place(0x73f864, f_null_cfg); place(0x73f8b4, f_card_cfg); place(0x73f88c, f_pill_cfg);
    static unsigned long card_vec[6], pill_vec[4];
    *(unsigned long **) (manager + 0x55f30 + 0x48) = card_vec; *(unsigned long **) (manager + 0x55f30 + 0x50) = card_vec + 6;
    *(unsigned long **) (manager + 0x55f30 + 0x60) = pill_vec; *(unsigned long **) (manager + 0x55f30 + 0x68) = pill_vec + 4;
    *(int *) (card5 + 0) = 5; memcpy(card5 + 0x08, "The Hermit", 10); card5[0x08 + 23] = 10;
    memcpy(card5 + 0x38, "10_TheHermit", 12); card5[0x38 + 23] = 12; *(int *) (card5 + 0x58) = 0;
    *(int *) (pill3 + 0) = 3; memcpy(pill3 + 0x08, "Bad Trip", 8); pill3[0x08 + 23] = 8;
    pill3[0x4c] = 3; pill3[0x4d] = 2;
    /* seeds: start seed 12345, seed effect 10 in a one-node set */
    *(unsigned *) (game + 0x25d40 + 4) = 12345;
    static unsigned char node[0x20];
    *(int *) (node + 0x1c) = 10;
    *(unsigned char **) (game + 0x25d40 + 0x60 + 8) = node;

    img[0xac59d8 + 65] = 1;                    /* KEY_A held, not held the update before */
    luaport_set_base(img);
    luaport_hooks_ready(1);
    shim_lua_setup(dir);

    /* the load-all's end: the content/ of the Lua mods through the (fake) loaders */
    place(0x8dfb00, f_res_open); place(0x73857c, f_load_items); place(0x782360, f_load_entities);
    place(0x66f898, f_load_challenges); place(0x671e98, f_vector_resize);
    unsigned long ent_map_size = *(unsigned long *) (manager + 0x56150 + 0x10);
    luaport_content_load((unsigned long) manager);
    luaport_content_itempools(0x4242, f_read_pools);
    char expect[200];
    CHECK(resized_to == 48 && luaport_challenge_total() == 48, "challenge table: resized to %lu, total %d", resized_to, luaport_challenge_total());
    CHECK(*(unsigned long *) (manager + 0x56138 + 8) - *(unsigned long *) (manager + 0x56138) == 46 * 0xf0, "challenge table not shrunk to the game's 46");
    luaport_challenge_table(1);
    CHECK(*(unsigned long *) (manager + 0x56138 + 8) - *(unsigned long *) (manager + 0x56138) == 48 * 0xf0, "challenge table not extended");
    luaport_challenge_table(0);
    CHECK(nloads == 4, "content: %d loader calls", nloads);
    snprintf(expect, sizeof(expect), "items %lx port_luacontent/0/items.xml mod", (unsigned long) manager + 0x55f30);
    CHECK(nloads > 0 && !strcmp(loads[0], expect), "content items call: %s", loads[0]);
    snprintf(expect, sizeof(expect), "entities %lx port_luacontent/0/entities2.xml mod", (unsigned long) manager + 0x56150);
    CHECK(nloads > 2 && !strcmp(loads[2], expect), "content entities call: %s", loads[2]);
    CHECK(nloads > 3 && !strcmp(loads[3], "pools 4242 port_luacontent/0/itempools.xml add"), "content pools call: %s", loads[3]);
    CHECK(npack == 12 && !strcmp(pack_paths[0], "port_luacontent/0/items.xml") && !strcmp(pack_paths[2], "resources/data/port_luacontent/0/items.xml"),
          "content: %d table rows, first %s", npack, pack_paths[0]);
    CHECK(load_mod_arg && *(unsigned long *) (load_mod_arg + 0x108) == load_mod_arg + 0x110
          && *(unsigned long *) (load_mod_arg + 0x120) == load_mod_arg + 0x128 && *(unsigned long *) (load_mod_arg + 0x110) == 0,
          "content: the mod entry's maps are not empty std::maps");
    CHECK(nloads > 1 && !strncmp(loads[1], "challenges", 10), "content challenges call: %s", loads[1]);
    *(unsigned long *) (manager + 0x56150 + 0x10) = ent_map_size;

    { extern int luaport_run_continued; luaport_run_continued = 1; }   /* the run came from Continue */
    for (int i = 0; i < 5; i++) frame();
    luaport_on_cache((unsigned long) players[0], 1);       /* CACHE_DAMAGE */
    int col_nil = luaport_on_collision(LUACB_PRE_NPC_COLLISION, (unsigned long) ents[0], (unsigned long) players[0], 1);
    int col_true = luaport_on_collision(LUACB_PRE_PLAYER_COLLISION, (unsigned long) players[0], (unsigned long) ents[0], 0);
    int pre_use_block = luaport_on_use(LUACB_PRE_USE_ITEM, (unsigned long) players[0], 45, 4, 0, 0);
    int pre_use_free = luaport_on_use(LUACB_PRE_USE_ITEM, (unsigned long) players[0], 105, 4, 0, 0);
    int use_plain = luaport_on_use(LUACB_USE_ITEM, (unsigned long) players[0], 105, 4, 0, 0);
    int use_table = luaport_on_use(LUACB_USE_ITEM, (unsigned long) players[0], 107, 4, 0, 0);
    int use_anim = luaport_on_use(LUACB_USE_ITEM, (unsigned long) players[0], 108, 4, 0, 0);
    luaport_on_use(LUACB_USE_CARD, (unsigned long) players[0], 1, 0, -1, 0);
    luaport_on_use(LUACB_USE_PILL, (unsigned long) players[0], 2, 0, -1, 3);
    int st = 5, sv = 100, ss = 1; unsigned sseed = 7; float spos[2] = { 10, 20 }, svel[2] = { 0, 0 };
    int swapped = luaport_on_pre_spawn(&st, &sv, &ss, &sseed, spos, svel, 0);
    int st2 = 5, sv2 = 20, ss2 = 1; unsigned sseed2 = 9;
    int kept = luaport_on_pre_spawn(&st2, &sv2, &ss2, &sseed2, spos, svel, 0);
    int pool_out = 0;
    int pre_coll = luaport_on_pool(LUACB_PRE_GET_COLLECTIBLE, 0, 3, 1, 77, 0, &pool_out);
    int pre_coll_id = pool_out;
    int post_coll = luaport_on_pool(LUACB_POST_GET_COLLECTIBLE, 118, 0, 1, 77, 0, &pool_out);
    int post_coll_id = pool_out;
    int card_same = luaport_on_pool(LUACB_GET_CARD, 5, 99, 1, 1, 0, &pool_out);
    int pill = luaport_on_pool(LUACB_GET_PILL_EFFECT, 2, 4, 0, 0, 0, &pool_out);
    int pill_id = pool_out;
    int end_out = 0;
    luaport_on_pool(LUACB_POST_GAME_END, 0, 1, 0, 0, 0, &end_out);
    luaport_on_pool(LUACB_PRE_GAME_EXIT, 0, 1, 0, 0, 0, &end_out);
    int devolve_kept = luaport_on_entity(LUACB_PRE_ENTITY_DEVOLVE, (unsigned long) ents[0]);
    CHECK(devolve_kept == 1, "PRE_ENTITY_DEVOLVE should cancel");
    int rt = 10, rv = 0, rs = 0;
    int rsw = luaport_on_room_spawn(&rt, &rv, &rs, 52, 99);
    CHECK(rsw == 1 && rt == 13 && rv == 0 && rs == 0, "PRE_ROOM_ENTITY_SPAWN: %d %d.%d.%d", rsw, rt, rv, rs);
    int sel_v = 20, sel_s = 1;
    int sel = luaport_on_pickup_selection((unsigned long) players[0], &sel_v, &sel_s);
    CHECK(sel == 1 && sel_v == 10 && sel_s == 3, "POST_PICKUP_SELECTION: %d %d.%d", sel, sel_v, sel_s);
    int award_out = 0;
    int award = luaport_on_pool(LUACB_PRE_SPAWN_CLEAN_AWARD, 0, 12345, 320, 280, 0, &award_out);
    CHECK(award == 1 && award_out == 1, "PRE_SPAWN_CLEAN_AWARD: %d %d", award, award_out);
    int curse_out = 0;
    int curse = luaport_on_pool(LUACB_POST_CURSE_EVAL, 1, 0, 0, 0, 0, &curse_out);
    float in_v = -1;
    int in_free = luaport_on_input(0, 4, 0, &in_v);
    int in_block = luaport_on_input(1, 4, 0, &in_v);
    float in_block_v = in_v;
    int in_val = luaport_on_input(2, 4, 0, &in_v);
    CHECK(strcmp(hud_text, "Hola") == 0 && hud_has_desc == 1, "HUD:ShowItemText: %s %d", hud_text, hud_has_desc);
    CHECK(pool_flags == 0, "ItemPool:GetCollectible with decrease: flags %d", pool_flags);
    int keep = luaport_on_damage((unsigned long) ents[0], 2.0f, 0, (unsigned long) players[0], 0);
    frame();
    /* the gaper dies, the spawned pickup leaves the room, and the player walks into the other room and back */
    ents[0][0x1c3] = 1;
    frame();
    int spawned_type = nents >= 2 ? *(int *) (ents[1] + 0x38) : -1;
    nents = 1; *(int *) (list + 0x84) = 1;
    *(int *) (game + 0x21558) = 71; *(unsigned char **) (room + 8) = d1;
    frame();

    /* what the test mod (test/mods/a_basic) did, checked from C */
    CHECK(*(float *) (players[0] + 0x1844) > 3.5f + 1.9f, "EVALUATE_CACHE did not add damage: %f", *(float *) (players[0] + 0x1844));
    CHECK(*(int *) (players[0] + 0x16e0) == 6, "AddCoins: %d", *(int *) (players[0] + 0x16e0));
    CHECK(*(int *) (players[0] + 0x16c4) == 2, "AddSoulHearts: %d", *(int *) (players[0] + 0x16c4));
    CHECK(col_nil == -1 && col_true == 1, "PRE_*_COLLISION results: %d %d", col_nil, col_true);
    CHECK(strcmp(fortune_seen, "short line|a line longer than twenty-two bytes") == 0, "ShowFortuneText: %s", fortune_seen);
    CHECK(grid_hurts == 3 && grid_destroys == 10, "GridEntity Hurt/Destroy: %d %d", grid_hurts, grid_destroys);
    CHECK(*(int *) (rock20 + 0x10) == 4, "GridEntity.State write");
    CHECK(use_plain == -1 && use_table == (LUAUSE_SET | LUAUSE_TABLE | LUAUSE_REMOVE)
          && use_anim == (LUAUSE_SET | LUAUSE_ANIM), "USE_ITEM results: %d %d %d", use_plain, use_table, use_anim);
    CHECK(pre_use_block == 1 && pre_use_free == -1, "PRE_USE_ITEM results: %d %d", pre_use_block, pre_use_free);
    CHECK(swapped == 1 && st == 5 && sv == 350 && ss == 2 && sseed == 7, "PRE_ENTITY_SPAWN swap: %d %d.%d.%d seed %u", swapped, st, sv, ss, sseed);
    CHECK(kept == 0 && sv2 == 20 && sseed2 == 9, "PRE_ENTITY_SPAWN kept: %d %d", kept, sv2);
    CHECK(pre_coll == 1 && pre_coll_id == 245, "PRE_GET_COLLECTIBLE: %d %d", pre_coll, pre_coll_id);
    CHECK(post_coll == 1 && post_coll_id == 1, "POST_GET_COLLECTIBLE: %d %d", post_coll, post_coll_id);
    CHECK(card_same == 0, "GET_CARD with nil should keep the card");
    CHECK(pill == 1 && pill_id == 7, "GET_PILL_EFFECT: %d %d", pill, pill_id);
    CHECK(in_free == 0 && in_block == 1 && in_block_v == 0.0f && in_val == 1 && in_v == 0.5f,
          "INPUT_ACTION: %d %d %g %d %g", in_free, in_block, (double) in_block_v, in_val, (double) in_v);
    CHECK(curse == 1 && curse_out == 5, "POST_CURSE_EVAL: %d %d", curse, curse_out);
    CHECK(keep == 0, "TAKE_DMG returning false did not cancel");
    CHECK(spawned_type == 5, "Isaac.Spawn did not spawn the pickup");
    CHECK(*(float *) (ents[0] + 0x334) == 1.5f, "NPC velocity write: %f", *(float *) (ents[0] + 0x334));
    CHECK(drawn > 0, "nothing rendered");
    CHECK(sfx_played == 1, "SFXManager:Play did not reach the game: %d", sfx_played);
    CHECK(has_calls > 0, "HasCollectible never reached the game");
    printf("last text drawn: %s\n", last_text);

    char path[600];
    snprintf(path, sizeof(path), "%s/luamods/lua-log.txt", dir);
    FILE *f = fopen(path, "r");
    char log[16384] = { 0 };
    if (f) { size_t got = fread(log, 1, sizeof(log) - 1, f); log[got] = 0; fclose(f); }
    CHECK(strstr(log, "mod loaded: a_basic"), "a_basic not loaded");
    CHECK(strstr(log, "mod FAILED: b_broken"), "b_broken failure not reported");
    CHECK(!strstr(log, "c_disabled"), "c_disabled should be skipped");
    CHECK(strstr(log, "content: d_content/content/items.xml loaded") && strstr(log, "content: 1 new entity type(s)"), "content/ not logged");
    CHECK(strstr(log, "mod loaded: d_content"), "d_content not loaded");
    CHECK(strstr(log, "[installed-test] ran from mods/") && strstr(log, "mod loaded: e_installed"), "a mod on in mods/mods.txt did not run");
    CHECK(!strstr(log, "f_turned_off"), "a mod off in mods/mods.txt ran");
    CHECK(strstr(log, "[a_basic-test] OK"), "the test mod's own checks did not all pass");
    CHECK(strstr(log, "callback 21 never fires here"), "unsupported callback not logged");
    CHECK(g_null_adds == 2 && g_null_removes == 1 + 3 && g_null_key == ~5, "TemporaryEffects null add / remove / clear did not reach the game's functions");
    CHECK(g_transition[0] == 84 && g_transition[1] == -1 && g_transition[2] == 3 && g_transition[3] == -1 && *(int *) (game + 0x2156c) == 99,
          "StartRoomTransition did not reach ChangeRoom with the game's argument order");
    printf("\n----- lua-log.txt -----\n%s-----\n", log);
    printf(fails ? "HOST TEST: %d FAILED\n" : "HOST TEST: all passed\n", fails);
    return fails != 0;
}
