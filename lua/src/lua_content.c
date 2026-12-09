/*
 * Lua layer: a Lua mod's content/ folder, loaded the way the PC game loads it.
 *
 * On the PC, ModManager hands every enabled mod's content/<table>.xml to the same loader
 * that read the game's own table, with the mod's entry as the third argument. The loaders
 * of this image still carry that logic (measured 05.12.2026):
 *   - items.xml        0x73857c (cfg, path, mod): a new item takes the next free id (the
 *                      vector's size); its id in the file goes into the mod's remap maps,
 *                      mod+0x108 (collectibles) and mod+0x120 (trinkets); item+0xf0 = mod
 *   - costumes2.xml    0x73a790, items_metadata.xml 0x73b150, wisps.xml 0x73b628,
 *     locusts.xml      0x73c758, recipes.xml 0x73d76c: ids read through the same maps
 *   - pocketitems.xml  0x73db80: card+0x68 / pill+0x50 = mod; the card front sprite at
 *                      mod+0xc00 is used only if loaded (+0x149 of the sprite)
 *   - entities2.xml    0x782360 (entity cfg, path, mod): a key already taken moves on
 *                      (types < 10, 1000, 9001 bump the variant, the rest the type,
 *                      skipping 999 -> 1001 and 9000 -> 9002), as the PC does
 *   - players.xml      0x78555c: the mod's menu sprites (mod+0x140 .. +0x1008, stride
 *                      0x158) are skipped while not loaded
 *   - music.xml 0x75fc64, sounds.xml 0x7efedc, challenges.xml 0x66f898 take no mod: their
 *                      third argument is a flag, bit 0 = add to the table instead of
 *                      clearing it
 * The ModManager loop itself was stripped from the iOS image (the walk over mods/ with
 * "/content/", "/metadata.xml" survives only in the AB+ copy), so it is rebuilt here: after
 * the game's load-all (0x66eaa0, called once from 0x66e88c) has read every base table,
 * each Lua mod's files go through the loaders in the load-all's order, the mod by name
 * order as lua_port.c runs them. itempools.xml is read per run (0x879dec -> 0x87a4dc,
 * (pool, path, flag), bit 0 = add), so that loader is chained: after the game's own read,
 * each mod's pools are added.
 *
 * The mod's entry is the part of the PC ModEntry those loaders touch, measured over every
 * use of the pointer (the stored item / card / pill / entity fields included, up to the
 * player sprite at +0x1160 read by 0x776080): zero-filled, the two maps valid and empty,
 * every sprite "not loaded". 0x2000 bytes cover the furthest field (0x1160 + 0x158) with room.
 *
 * The files reach the loaders as the port's own do (mods.c dance): entered into the
 * resource table under "port_luacontent/<n>/<file>" in the three shapes the game asks, and
 * the loader is handed the relative path. Their resources (gfx, anm2, sfx) come from the
 * mod's resources/ folder, which usermods.c indexes for luamods/.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>
#include <android/log.h>
#include "lua_port.h"

#define LOG(...) __android_log_print(ANDROID_LOG_INFO, "isaac", __VA_ARGS__)

#define MGR_MUSIC        0x55a60
#define MGR_SOUNDS       0x55ea0
#define MGR_ITEM_CONFIG  0x55f30
#define MGR_ENTITY_CFG   0x56150
#define MOD_ENTRY_BYTES  0x2000
#define MOD_ITEM_MAP     0x108
#define MOD_TRINKET_MAP  0x120
#define CONTENT_MODS_MAX 64
#define CONTENT_FILE_MAX (16L << 20)

enum { ON_MANAGER, ON_MUSIC, ON_SOUNDS, ON_ITEMS, ON_ENTITIES };
enum { ARG_MOD, ARG_ADD };

/* the load-all's order (0x66eaa0) */
static const struct { const char *file; unsigned long fn; int on; int arg; } TABLES[] = {
    { "music.xml",          0x75fc64, ON_MUSIC,    ARG_ADD },
    { "sounds.xml",         0x7efedc, ON_SOUNDS,   ARG_ADD },
    { "items.xml",          0x73857c, ON_ITEMS,    ARG_MOD },
    { "costumes2.xml",      0x73a790, ON_ITEMS,    ARG_MOD },
    { "items_metadata.xml", 0x73b150, ON_ITEMS,    ARG_MOD },
    { "pocketitems.xml",    0x73db80, ON_ITEMS,    ARG_MOD },
    { "wisps.xml",          0x73b628, ON_ITEMS,    ARG_MOD },
    { "locusts.xml",        0x73c758, ON_ITEMS,    ARG_MOD },
    { "recipes.xml",        0x73d76c, ON_ITEMS,    ARG_MOD },
    { "challenges.xml",     0x66f898, ON_MANAGER,  ARG_ADD },
    { "entities2.xml",      0x782360, ON_ENTITIES, ARG_MOD },
    { "players.xml",        0x78555c, ON_ENTITIES, ARG_MOD },
};
#define FN_ITEMPOOLS_READ 0x87a4dc
#define ITEMPOOLS_FILE    "itempools.xml"

typedef struct {
    char folder[256];
    unsigned char *entry;          /* the ModEntry stand-in; lives for the whole run */
    unsigned has;                  /* bit i: TABLES[i] is there; bit 31: itempools.xml */
    int chal_max;                  /* challenges.xml: the highest id it writes (a record at that index must exist) */
} cmod_t;

/*
 * challenges.xml: the loader (0x66f898) writes record [id] of the vector at manager+0x56138 with no bound (0x67069c), and in
 * add mode (a mod's file, flag bit 0, 0x66f974) it neither clears nor resizes: the vector the game built holds 46 records
 * (0x66f9a0 resize(46) = id 0 plus the 45 challenges), so a record with an id of 46 or more writes past it. Measured
 * 2026-12-08. The loader also keeps the id in a stack slot only an "id" attribute writes (0x66ff54): a record without one
 * takes the previous record's, the first one the stack's. So a file is scanned first: every <challenge> must carry an id,
 * between 0 and CHAL_ID_MAX, or the file is not loaded; the vector is grown with the game's own resize (0x671e98) to hold
 * the highest id before the loader runs.
 */
#define MGR_CHALLENGES   0x56138
#define CHAL_RECORD      0xf0
#define CHAL_VANILLA     46
#define CHAL_ID_MAX      199
#define FN_VECTOR_RESIZE 0x671e98
static int g_chal_total = CHAL_VANILLA;

/* 0 when the file cannot be loaded; else 1, and *max_id is the highest id (-1: no record) */
static int scan_challenges(const char *text, long len, int *max_id) {
    *max_id = -1;
    const char *p = text, *end = text + len;
    while (p < end) {
        if (p + 4 <= end && !memcmp(p, "<!--", 4)) {
            const char *q = p + 4;
            while (q + 3 <= end && memcmp(q, "-->", 3)) q++;
            p = q + 3 <= end ? q + 3 : end;
            continue;
        }
        if (*p != '<' || p + 10 > end || memcmp(p, "<challenge", 10) ||
            !(p[10] == ' ' || p[10] == '\t' || p[10] == '\r' || p[10] == '\n' || p[10] == '/' || p[10] == '>')) { p++; continue; }
        const char *q = p + 10;
        int id = -1, have = 0;
        while (q < end && *q != '>') {
            while (q < end && (*q == ' ' || *q == '\t' || *q == '\r' || *q == '\n' || *q == '/')) q++;
            const char *name = q;
            while (q < end && *q != '=' && *q != '>' && *q != ' ' && *q != '\t' && *q != '\r' && *q != '\n') q++;
            size_t nlen = (size_t) (q - name);
            while (q < end && (*q == ' ' || *q == '\t')) q++;
            if (q < end && *q == '=') {
                q++;
                while (q < end && (*q == ' ' || *q == '\t')) q++;
                if (q < end && (*q == '"' || *q == '\'')) {
                    char quote = *q++;
                    const char *v = q;
                    while (q < end && *q != quote) q++;
                    if (nlen == 2 && name[0] == 'i' && name[1] == 'd') {
                        have = 1;
                        id = atoi(v);                     /* the loader's atoi; the last "id" wins */
                    }
                    if (q < end) q++;
                }
            } else if (nlen == 0 && q < end && *q != '>') {
                q++;                                      /* a stray character: step over it, never over the tag's end */
            }
        }
        if (!have || id < 0 || id > CHAL_ID_MAX) return 0;
        if (id > *max_id) *max_id = id;
        p = q;
    }
    return 1;
}

static unsigned long chal_vector(unsigned long manager) { return manager + MGR_CHALLENGES; }
static unsigned long chal_count(unsigned long manager) {
    const unsigned long *v = (const unsigned long *) chal_vector(manager);
    return v[0] ? (v[1] - v[0]) / CHAL_RECORD : 0;
}
static unsigned long g_manager;

/* the records the mods added are kept alive past the vector's end while the sheet of the game is on screen */
void luaport_challenge_table(int extended) {
    if (!g_manager) return;
    unsigned long *v = (unsigned long *) chal_vector(g_manager);
    if (!v[0]) return;
    v[1] = v[0] + (unsigned long) (extended ? g_chal_total : CHAL_VANILLA) * CHAL_RECORD;
}
int luaport_challenge_total(void) { return g_chal_total; }


static cmod_t g_mods[CONTENT_MODS_MAX];
static int g_nmods, g_scanned;

/* usermods.c: the folder is installed in mods/ too, and content.c merges that copy */
int shim_usermods_lua_shadowed(const char *folder) __attribute__((weak));
void shim_pack_add(const char *path, const void *data, long length);

static int name_cmp(const void *a, const void *b) { return strcmp((const char *) a, (const char *) b); }

static int is_file(const char *path) {
    struct stat st;
    return stat(path, &st) == 0 && S_ISREG(st.st_mode);
}

/* the file into the resource table under the shapes the game asks for; 0 when unreadable */
static int bring_in(const char *full, int n, const char *leaf) {
    FILE *f = fopen(full, "rb");
    if (!f) return 0;
    fseek(f, 0, SEEK_END);
    long len = ftell(f);
    fseek(f, 0, SEEK_SET);
    if (len <= 0 || len > CONTENT_FILE_MAX) { fclose(f); return 0; }
    char *data = malloc((size_t) len);                 /* the table keeps the pointer: never freed */
    if (!data || fread(data, 1, (size_t) len, f) != (size_t) len) { fclose(f); free(data); return 0; }
    fclose(f);
    char path[160];
    snprintf(path, sizeof(path), "port_luacontent/%d/%s", n, leaf);
    shim_pack_add(path, data, len);
    snprintf(path, sizeof(path), "data/port_luacontent/%d/%s", n, leaf);
    shim_pack_add(path, data, len);
    snprintf(path, sizeof(path), "resources/data/port_luacontent/%d/%s", n, leaf);
    shim_pack_add(path, data, len);
    return 1;
}

static unsigned char *new_entry(void) {
    unsigned char *m = calloc(1, MOD_ENTRY_BYTES);
    if (!m) return NULL;
    /* an empty libc++ std::map: begin node = the end node, which sits at +8 */
    *(unsigned long *) (m + MOD_ITEM_MAP) = (unsigned long) (m + MOD_ITEM_MAP + 8);
    *(unsigned long *) (m + MOD_TRINKET_MAP) = (unsigned long) (m + MOD_TRINKET_MAP + 8);
    return m;
}

/* the Lua mods with a content/ folder, as lua_port.c / usermods.c pick them */
static void scan(void) {
    if (g_scanned) return;
    g_scanned = 1;
    const char *dir = luaport_dir();
    if (!dir || !dir[0]) { LOG("lua: content/ - the port folder is not known yet, nothing loaded"); return; }
    DIR *d = opendir(dir);
    if (!d) return;
    static char names[CONTENT_MODS_MAX][256];
    int n = 0;
    struct dirent *e;
    while ((e = readdir(d)) && n < CONTENT_MODS_MAX) {
        if (e->d_name[0] == '.' || !strcmp(e->d_name, "data") || strlen(e->d_name) >= sizeof(names[0])) continue;
        snprintf(names[n++], sizeof(names[0]), "%s", e->d_name);
    }
    closedir(d);
    qsort(names, (size_t) n, sizeof(names[0]), name_cmp);
    char p[1024];
    for (int i = 0; i < n; i++) {
        snprintf(p, sizeof(p), "%.511s/%.255s/main.lua", dir, names[i]);
        if (!is_file(p)) continue;
        snprintf(p, sizeof(p), "%.511s/%.255s/disable.it", dir, names[i]);
        if (is_file(p)) continue;
        cmod_t *m = &g_mods[g_nmods];
        memset(m, 0, sizeof(*m));
        m->chal_max = -1;
        for (unsigned t = 0; t < sizeof(TABLES) / sizeof(TABLES[0]); t++) {
            snprintf(p, sizeof(p), "%.511s/%.255s/content/%s", dir, names[i], TABLES[t].file);
            if (!is_file(p)) continue;
            if (!strcmp(TABLES[t].file, "challenges.xml")) {
                FILE *f = fopen(p, "rb");
                long len = 0;
                char *text = NULL;
                if (f) {
                    fseek(f, 0, SEEK_END);
                    len = ftell(f);
                    fseek(f, 0, SEEK_SET);
                    text = len > 0 && len <= CONTENT_FILE_MAX ? malloc((size_t) len) : NULL;
                    if (text && fread(text, 1, (size_t) len, f) != (size_t) len) { free(text); text = NULL; }
                    fclose(f);
                }
                int ok = text && scan_challenges(text, len, &m->chal_max);
                free(text);
                if (!ok) {
                    char line[400];
                    snprintf(line, sizeof(line), "content: %.255s/content/challenges.xml not loaded: a <challenge> without an id, or an id outside 0..%d", names[i], CHAL_ID_MAX);
                    luaport_log(line);
                    continue;
                }
            }
            if (bring_in(p, g_nmods, TABLES[t].file)) m->has |= 1u << t;
        }
        snprintf(p, sizeof(p), "%.511s/%.255s/content/%s", dir, names[i], ITEMPOOLS_FILE);
        if (is_file(p) && bring_in(p, g_nmods, ITEMPOOLS_FILE)) m->has |= 1u << 31;
        if (!m->has) continue;
        if (shim_usermods_lua_shadowed && shim_usermods_lua_shadowed(names[i])) {
            char line[400];
            snprintf(line, sizeof(line), "content: %.255s is installed in mods/ as well - that copy's content/ is used", names[i]);
            luaport_log(line);
            continue;
        }
        if (!(m->entry = new_entry())) continue;
        snprintf(m->folder, sizeof(m->folder), "%.255s", names[i]);
        g_nmods++;
    }
}


static unsigned long entity_count(unsigned long manager) {
    return *(const unsigned long *) (manager + MGR_ENTITY_CFG + 0x10);   /* std::map size */
}

typedef void (*fn_load)(unsigned long, const char *, unsigned long);

/* the game's own resource open (0x8dfb00: the resource object at 0xac6658, a path): a stream or NULL.
   The loaders read through it, so a probe says whether a path will resolve before a loader is handed it. */
#define FN_RES_OPEN 0x8dfb00
#define RES_OBJECT  0xac6658
static int resolves(unsigned char *base, const char *path) {
    void *(*open_res)(void *, const char *) = (void *(*)(void *, const char *)) (base + FN_RES_OPEN);
    void *stream = open_res(base + RES_OBJECT, path);
    if (!stream) return 0;
    void **vt = *(void ***) stream;
    ((void (*)(void *)) vt[1])(stream);               /* the loaders release the stream the same way (vtable +8) */
    return 1;
}

/* after the game's load-all: every Lua mod's content/, table by table */
void luaport_content_load(unsigned long manager) {
    unsigned char *base = luaport_base();
    if (!base || !manager) return;
    scan();
    if (!g_nmods) return;
    unsigned long entities_before = entity_count(manager);
    char path[160], line[600];
    for (unsigned t = 0; t < sizeof(TABLES) / sizeof(TABLES[0]); t++) {
        unsigned long on = TABLES[t].on == ON_MUSIC ? manager + MGR_MUSIC
                         : TABLES[t].on == ON_SOUNDS ? manager + MGR_SOUNDS
                         : TABLES[t].on == ON_ITEMS ? manager + MGR_ITEM_CONFIG
                         : TABLES[t].on == ON_ENTITIES ? manager + MGR_ENTITY_CFG : manager;
        fn_load load = (fn_load) (base + TABLES[t].fn);
        for (int i = 0; i < g_nmods; i++) {
            if (!(g_mods[i].has & (1u << t))) continue;
            snprintf(path, sizeof(path), "port_luacontent/%d/%s", i, TABLES[t].file);
            if (!i && !strcmp(TABLES[t].file, "entities2.xml")) {
                /* measured on the device: which spellings of a path resolve (the shapes mods and the game use) */
                static const char *const SHAPES[] = { "port_luacontent/%d/%s", "data/port_luacontent/%d/%s",
                    "resources/data/port_luacontent/%d/%s", "content/%.0d%s", "resources/content/%.0d%s",
                    "data/content/%.0d%s" };
                for (unsigned k = 0; k < sizeof(SHAPES) / sizeof(SHAPES[0]); k++) {
                    char probe[200];
                    snprintf(probe, sizeof(probe), SHAPES[k], i, TABLES[t].file);
                    snprintf(line, sizeof(line), "content: probe %s -> %s", probe, resolves(base, probe) ? "opens" : "missing");
                    luaport_log(line);
                }
            }
            unsigned long before = TABLES[t].on == ON_ENTITIES ? entity_count(manager) : 0;
            if (!strcmp(TABLES[t].file, "challenges.xml") && g_mods[i].chal_max >= (int) chal_count(manager)) {
                ((void (*)(unsigned long, unsigned long)) (base + FN_VECTOR_RESIZE))(chal_vector(manager), (unsigned long) g_mods[i].chal_max + 1);
                snprintf(line, sizeof(line), "content: challenge table grown to %lu records for %.255s", chal_count(manager), g_mods[i].folder);
                luaport_log(line);
            }
            load(on, path, TABLES[t].arg == ARG_MOD ? (unsigned long) g_mods[i].entry : 1);
            if (TABLES[t].on == ON_ENTITIES) {
                snprintf(line, sizeof(line), "content: %.255s/content/%s added %lu entity entr%s", g_mods[i].folder,
                         TABLES[t].file, entity_count(manager) - before, entity_count(manager) - before == 1 ? "y" : "ies");
                luaport_log(line);
            }
            snprintf(line, sizeof(line), "content: %.255s/content/%s loaded", g_mods[i].folder, TABLES[t].file);
            luaport_log(line);
        }
    }
    g_manager = manager;
    if (chal_count(manager) > CHAL_VANILLA) {
        g_chal_total = (int) chal_count(manager);
        luaport_challenge_table(0);            /* the game's sheet counts its records (0x769e30, 0x77dcd8): it keeps the 46 */
    }
    unsigned long entities_after = entity_count(manager);
    if (entities_after != entities_before) {
        snprintf(line, sizeof(line), "content: %lu new entity type(s) / variant(s)", entities_after - entities_before);
        luaport_log(line);
    }
    LOG("lua: content/ of %d mod(s) loaded", g_nmods);
}

/* after the game's own itempools.xml (flag 0, once per run): each mod's pools are added */
void luaport_content_itempools(unsigned long pool, void (*read)(unsigned long, const char *, unsigned long)) {
    char path[160];
    for (int i = 0; i < g_nmods; i++) {
        if (!(g_mods[i].has & (1u << 31))) continue;
        snprintf(path, sizeof(path), "port_luacontent/%d/%s", i, ITEMPOOLS_FILE);
        read(pool, path, 1);
    }
}

unsigned long luaport_content_itempools_fn(void) { return FN_ITEMPOOLS_READ; }
