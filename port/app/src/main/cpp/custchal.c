/*
 * THE CUSTOM CHALLENGES SCREEN, opened by a tap.
 *
 * The game already has the whole screen. The menu object keeps a second challenge screen,
 * state 15, at menu + 0x10faa0 (update 0x77dbbc, draw 0x77df1c, entered through
 * 0x769b88(menu, 15)); it lists every record of the challenges vector from index 46 up
 * ("%d.%s" at 0x77e19c), its confirm works only when the vector is longer than the game's
 * own 46 records (0x77dcdc), and its cancel goes back to state 7 (0x77de60). What the iOS
 * build lost is the door: on the PC the CHALLENGES sheet carries a note, "PRESS TAB FOR
 * CUSTOM CHALLENGES" (layers 26..28 of challengemenu.anm2), and TAB calls 0x769b88 with 15.
 * Nothing in the image calls it with 15 (every call site was scanned, 2026-12-09), and the
 * iOS build hides the three layers when the sheet is entered (0x5db14c..0x5db170).
 *
 * So the port gives the door back, and nothing more:
 *
 *   - the note is always drawn (the list is empty until a mod adds a challenge: the vector then
 *     holds more than 46 records, lua_content.c; the game's own draw and confirm cope with 46,
 *     0x77e028 and 0x77dcdc), where the game's own sheet draws its sprite: camera
 *     (menu + 0x3c) plus the sheet's place (menu + 0x103918 + 0xc), 0x5db7f4. The words say
 *     TAP; the art is the game's own lettering put together (tools/custchal_art.py);
 *   - a tap on it, while the sheet is the screen and no fade is running, calls 0x769b88(menu,
 *     15) between two frames;
 *   - the iOS screen has no touch code at all (its update asks for the actions up, down,
 *     confirm and cancel and nothing else), so its touches are answered here with the
 *     game's own variables: a tap on a row selects it (the int at +0), a second tap on the
 *     selected row asks for what the confirm key does (0x8a348c + 0x76895c, 0x77dd8c: the
 *     fade; the launch itself is the game's, at 0x77dc10), a drag moves the selection by
 *     rows, and a tap beside the sheet is the cancel.
 */
#include <math.h>
#include <pthread.h>
#include <stdio.h>
#include <string.h>
#include <android/log.h>
#include "diag.h"

#if ISAAC_DIAG
#define LOG(...) __android_log_print(ANDROID_LOG_INFO, "isaac", __VA_ARGS__)
#else
#define LOG(...) do { } while (0)
#endif

unsigned long shim_image_base(void);
int shim_report_active(void);
void report_line(const char *kind, const char *text);
void shim_asset_bring_in(void *mgr, const char *name, const char *folder, const char *leaf);
float shim_screen_width(void);
float shim_screen_height(void);
void *shim_str_assign(void *self, const char *s);
void shim_str_dtor(void *self);

#define MENU_PTR         0xac2490    /* the main menu object */
#define MANAGER_PTR      0xac2428    /* the game manager */
#define AREA             0xabec64    /* the fitted picture: width, height, x, y in pixels */
#define MENU_FADING      0x01        /* byte: a fade out is running (0x77dc08) */
#define MENU_STATE       0x38
#define MENU_CAMERA      0x3c
#define STATE_CHALLENGES 7
#define STATE_CUSTOM     15
#define CHAL_SHEET       0x103918    /* the challenge sheet, 0x768e48 */
#define CHAL_SHEET_PLACE 0xc         /* its place: the camera plus this is where the sprite is drawn (0x5db7e8) */
#define CUSTOM_SHEET     0x10faa0    /* the custom sheet, 0x768ec8 */
#define CUSTOM_PLACE     0x8         /* the same, 0x77df80 */
#define CUSTOM_COLUMN    200.0f      /* the list's own shift to the right (0x77df90) */
#define MANAGER_CHALLENGES 0x56138   /* begin, end of the challenge records, 0xf0 each */
#define CHAL_RECORD      0xf0
#define CHAL_VANILLA     46
#define ROW_FIRST        46
#define ROW_STEP         25.0f       /* 0x77e158: a row is 25 units */
#define ROW_CENTRE       9.0f        /* the cursor sits 9 below the row's own origin (0x77e21c) */
#define LIST_LEFT        110.0f      /* the list's text starts 90 left of its origin (0x77e15c); the paper is a little wider */
#define LIST_RIGHT       110.0f

#define FN_SET_STATE     0x769b88    /* (menu, state) */
#define FN_COLOUR        0x8a348c    /* (out, word) */
#define FN_FADE_OUT      0x76895c    /* (menu, colour) */
#define COLOUR_WORD      0x95d3a8
#define FN_SPRITE_NEW    0x89c16c
#define FN_SPRITE_LOAD   0x89fe24
#define FN_SPRITE_FRAME  0x89eab8
#define FN_SPRITE_RENDER 0x89e4c0
#define ZERO_VECTOR      0x95e7a0
#define SPRITE_BYTES     0x158
#define SPRITE_COLOUR    0xe8
#define SPRITE_SCALE     0xdc
#define SPRITE_LOADED    0x149
#define NOTE_ANM2        "gfx/port_custchal.anm2"
#define NOTE_ANIM        "Note"

/* the paper's opaque box in the sprite's own grid, three units wider on every side so a thumb need not be exact:
   the sheet's box (tools/custchal_art.py, x 3..142, y 2..83) moved by where the layer is put (15 - 16, 20 - 16) */
#define NOTE_X0          (-1.0f + 3.0f - 3.0f)
#define NOTE_X1          (-1.0f + 142.0f + 3.0f)
#define NOTE_Y0          (4.0f + 2.0f - 3.0f)
#define NOTE_Y1          (4.0f + 83.0f + 3.0f)

enum { ASK_NONE, ASK_OPEN, ASK_CONFIRM, ASK_BACK };

static pthread_mutex_t g_lock = PTHREAD_MUTEX_INITIALIZER;
static int g_ask;
static int g_finger = -1;
static int g_dragged;
static float g_last_y;
static float g_start_x, g_start_y;

static unsigned char g_note[SPRITE_BYTES] __attribute__((aligned(16)));
static signed char g_note_state;

static unsigned long menu_object(void) {
    unsigned long b = shim_image_base();
    return b ? *(const unsigned long *) (b + MENU_PTR) : 0;
}

/* the records past the game's own 46, as many as the mods added */
static int custom_records(void) {
    unsigned long b = shim_image_base();
    unsigned long manager = b ? *(const unsigned long *) (b + MANAGER_PTR) : 0;
    if (!manager) return 0;
    const unsigned long *v = (const unsigned long *) (manager + MANAGER_CHALLENGES);
    if (!v[0] || v[1] < v[0]) return 0;
    long n = (long) ((v[1] - v[0]) / CHAL_RECORD);
    return n > CHAL_VANILLA ? (int) (n - CHAL_VANILLA) : 0;
}

/* a touch, from screen pixels into the units the menu is drawn in */
static int to_field(float x, float y, float *gx, float *gy) {
    unsigned long b = shim_image_base();
    if (!b) return 0;
    const unsigned *area = (const unsigned *) (b + AREA);
    if (!area[0] || !area[1]) return 0;
    *gx = (x - (float) area[2]) * shim_screen_width() / (float) area[0];
    *gy = (y - (float) area[3]) * shim_screen_height() / (float) area[1];
    return 1;
}

/* camera + the sheet's place: where the game draws that sheet's sprite (the same sum, 0x8beb00) */
static void sheet_origin(unsigned long menu, unsigned long sheet, unsigned long place, float *ox, float *oy) {
    const float *camera = (const float *) (menu + MENU_CAMERA);
    const float *at = (const float *) (menu + sheet + place);
    *ox = camera[0] + at[0];
    *oy = camera[1] + at[1];
}

/* ------------------------------------------------------------- the picture */

static int note_ready(void) {
    if (g_note_state) return g_note_state > 0;
    unsigned long b = shim_image_base();
    if (!b) return 0;
    g_note_state = -1;                         /* one attempt, whatever happens */
    memset(g_note, 0, SPRITE_BYTES);
    ((void (*)(void *)) (b + FN_SPRITE_NEW))(g_note);
    long long raw[3];
    unsigned char *path = (unsigned char *) raw;
    memset(raw, 0, sizeof(raw));
    path[23] = 0;
    shim_str_assign(path, NOTE_ANM2);
    ((void (*)(void *, const void *, int)) (b + FN_SPRITE_LOAD))(g_note, path, 1);
    shim_str_dtor(path);
    if (!g_note[SPRITE_LOADED]) {
        if (shim_report_active()) report_line("custchal", NOTE_ANM2 " did NOT load");
        return 0;
    }
    g_note_state = 1;
    return 1;
}

void shim_custchal_open_assets(void *manager) {
    if (!manager) return;
    shim_asset_bring_in(manager, "port_custchal.anm2", "gfx", "port_custchal.anm2");
    shim_asset_bring_in(manager, "port_custchal.png", "gfx", "port_custchal.png");
}

/* is the note on the screen: the sheet's origin within reach of the canvas */
static int note_in_view(float ox, float oy) {
    float w = shim_screen_width(), h = shim_screen_height();
    return ox > -170.0f && ox < w && oy > -100.0f && oy < h;
}

/* the main menu's draw (trace.c, '~'), after the sheet has been drawn */
void shim_custchal_draw(void) {
    unsigned long menu = menu_object();
    unsigned long b = shim_image_base();
    if (!menu || !b || !note_ready()) return;
    float ox, oy;
    sheet_origin(menu, CHAL_SHEET, CHAL_SHEET_PLACE, &ox, &oy);
    if (!note_in_view(ox, oy)) return;

    ((void (*)(void *, const char *, int)) (b + FN_SPRITE_FRAME))(g_note, NOTE_ANIM, 0);
    float *colour = (float *) (g_note + SPRITE_COLOUR);
    colour[0] = colour[1] = colour[2] = colour[3] = 1.0f;
    float *scale = (float *) (g_note + SPRITE_SCALE);
    scale[0] = scale[1] = 1.0f;
    float pos[2] = { ox, oy };
    ((void (*)(void *, const float *, const void *, const void *)) (b + FN_SPRITE_RENDER))(
        g_note, pos, (const void *) (b + ZERO_VECTOR), (const void *) (b + ZERO_VECTOR));
}

/* ------------------------------------------------------------------- touch */

static int in_note(unsigned long menu, float gx, float gy) {
    float ox, oy;
    sheet_origin(menu, CHAL_SHEET, CHAL_SHEET_PLACE, &ox, &oy);
    return gx >= ox + NOTE_X0 && gx <= ox + NOTE_X1 && gy >= oy + NOTE_Y0 && gy <= oy + NOTE_Y1;
}

/* the row under a point of the custom list, or -1 */
static int row_at(unsigned long menu, float gx, float gy, int records) {
    float ox, oy;
    sheet_origin(menu, CUSTOM_SHEET, CUSTOM_PLACE, &ox, &oy);
    ox += CUSTOM_COLUMN;
    if (gx < ox - LIST_LEFT || gx > ox + LIST_RIGHT) return -1;
    float rel = (gy - (oy + ROW_CENTRE)) / ROW_STEP + 0.5f;
    int row = ROW_FIRST + (int) floorf(rel);
    if (rel < 0.0f || row < ROW_FIRST || row >= ROW_FIRST + records) return -1;
    return row;
}

static void select_row(unsigned long menu, int row) {
    int *sel = (int *) (menu + CUSTOM_SHEET);
    int records = custom_records();
    if (!records) return;                    /* no mod challenges: the list is empty */
    if (row < ROW_FIRST) row = ROW_FIRST;
    if (row > ROW_FIRST + records - 1) row = ROW_FIRST + records - 1;
    *sel = row;
}

/*
 * A touch, before the queue (uikit.c). On the CHALLENGES sheet only a first touch on the note is
 * ours; on the custom screen every finger is.
 */
int shim_custchal_touch(int id, int phase, float x, float y) {
    unsigned long menu = menu_object();
    if (!menu) return 0;
    int state = *(const int *) (menu + MENU_STATE);
    int mine = 0;
    pthread_mutex_lock(&g_lock);
    float gx, gy;
    int records = custom_records();
    if (state == STATE_CHALLENGES && phase == 0 && !*(const unsigned char *) (menu + MENU_FADING)
        && to_field(x, y, &gx, &gy) && in_note(menu, gx, gy)) {
        g_ask = ASK_OPEN;
        mine = 1;
    } else if (state == STATE_CUSTOM) {
        mine = 1;
        if (!to_field(x, y, &gx, &gy)) {
            /* a finger we cannot place is still not the game's */
        } else if (phase == 0 && g_finger < 0) {
            g_finger = id;
            g_dragged = 0;
            g_start_x = gx;
            g_start_y = g_last_y = gy;
        } else if (id == g_finger && phase == 1) {
            /* a drag: a row for every 25 units the finger has gone, up being further down the list */
            while (g_last_y - gy >= ROW_STEP) { select_row(menu, *(int *) (menu + CUSTOM_SHEET) + 1); g_last_y -= ROW_STEP; g_dragged = 1; }
            while (gy - g_last_y >= ROW_STEP) { select_row(menu, *(int *) (menu + CUSTOM_SHEET) - 1); g_last_y += ROW_STEP; g_dragged = 1; }
        } else if (id == g_finger && phase == 3) {
            if (!g_dragged && !*(const unsigned char *) (menu + MENU_FADING)) {
                int row = row_at(menu, gx, gy, records);
                float ox, oy;
                sheet_origin(menu, CUSTOM_SHEET, CUSTOM_PLACE, &ox, &oy);
                if (row >= 0) {
                    if (row == *(const int *) (menu + CUSTOM_SHEET)) g_ask = ASK_CONFIRM;
                    else select_row(menu, row);
                } else if (fabsf(gx - (ox + CUSTOM_COLUMN)) > 150.0f) {
                    g_ask = ASK_BACK;               /* beside the sheet: the cancel */
                }
            }
            g_finger = -1;
        } else if (id == g_finger && phase == 4) {
            g_finger = -1;
        }
    }
    pthread_mutex_unlock(&g_lock);
    return mine;
}

/* once between two frames (gl.c): the frame thread, where the game's own functions may be called */
void shim_custchal_between_frames(void) {
    pthread_mutex_lock(&g_lock);
    int ask = g_ask;
    g_ask = ASK_NONE;
    pthread_mutex_unlock(&g_lock);
    unsigned long menu = menu_object();
    unsigned long b = shim_image_base();
    if (!ask || !menu || !b) return;
    int state = *(const int *) (menu + MENU_STATE);
    if (*(const unsigned char *) (menu + MENU_FADING)) return;
    if (ask == ASK_OPEN && state == STATE_CHALLENGES) {
        ((void (*)(unsigned long, int)) (b + FN_SET_STATE))(menu, STATE_CUSTOM);
        LOG("custchal: the custom challenges screen");
    } else if (ask == ASK_BACK && state == STATE_CUSTOM) {
        ((void (*)(unsigned long, int)) (b + FN_SET_STATE))(menu, STATE_CHALLENGES);
    } else if (ask == ASK_CONFIRM && state == STATE_CUSTOM && custom_records()) {
        /* what the confirm key does (0x77dd8c): the fade out, after which the update launches the selected record */
        unsigned char colour[48] __attribute__((aligned(16))) = { 0 };
        ((void (*)(void *, unsigned)) (b + FN_COLOUR))(colour, *(const unsigned *) (b + COLOUR_WORD));
        ((void (*)(unsigned long, void *)) (b + FN_FADE_OUT))(menu, colour);
        LOG("custchal: launching challenge %d", *(const int *) (menu + CUSTOM_SHEET));
    }
}
