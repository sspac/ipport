/*
 * YOUR OWN KEYBIND: one touch button that holds down any key of a QWERTY keyboard.
 *
 * Why. Some Lua mods (and ported PC mods) read the keyboard - Input.IsButtonPressed(
 * Keyboard.KEY_X) - and a phone has none. The owner asked (06.12.2026) for a place in
 * the touch controls editor to pick one key and put one button for it on the screen.
 *
 * What it is made of. The game's own keyboard device reads a byte per GLFW key that
 * the port's key queue fills (objc.c: shim_key_push, HID usage codes in, the game's
 * table 0x945ad4 turns them into GLFW numbers). So the button needs no new road: a
 * finger down on it pushes the key DOWN, the finger lifted pushes it UP, and the game
 * - Lua's Input.IsButtonPressed / IsButtonTriggered included - sees a keyboard key
 * exactly as it sees a real one. That also means the game's own keyboard bindings
 * apply: a button set to W moves the player up.
 *
 * This file holds everything that is not drawing: the key table and its keyboard
 * layout, the one remembered key and place (port-keybind.ini, beside port-touch.ini),
 * the run's finger, and the editor's finger (drag the piece, tap it to pick a key).
 * touchedit.c draws it, with the editor's own rectangles and the game's own font.
 *
 * Units: every place here is in the PICTURE's units (the canvas, 480 wide and wider
 * on a wide screen) - what shim_screen_finger_units gives and the overlay draws in.
 */
#include <errno.h>
#include <math.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "keybind.h"

float shim_screen_width(void);
float shim_screen_height(void);
int shim_screen_finger_units(float x, float y, float *u, float *v);
void shim_key_push(int code, int down, int mods);
const char *shim_sticks_ini_path(void);
FILE *shim_safe_fopen(const char *path, const char *mode);
FILE *shim_safe_fopen_read(const char *path);
unsigned long shim_pocket_overlay_at(void);
int shim_sticks_in_game(void);
unsigned long shim_image_base(void);

#define OVERLAY_LIVE   0x684         /* byte: the overlay is up (marked.c) */
#define HOME_X         0.5f          /* where the button first stands: the middle ... */
#define HOME_Y         0.86f         /* ... near the bottom, between the sticks */
#define TAP_TRAVEL     8.0f          /* a finger that moved less than this tapped */

/* ------------------------------------------------------------- the keys */

/*
 * HID usage codes (the USB keyboard page), which is what shim_key_push takes. Widths
 * are in cells: 1, 2 or 6. The rows follow a QWERTY keyboard with the numbers row and
 * the function row; the two shifts and the Ctrl and Alt on the left are there too.
 */
#define K(h, l, u) { (h), (l), (u) }
static const kb_key_t ROW_F[] = {
    K(41, "Esc", 2), K(58, "F1", 1), K(59, "F2", 1), K(60, "F3", 1), K(61, "F4", 1), K(62, "F5", 1),
    K(63, "F6", 1), K(64, "F7", 1), K(65, "F8", 1), K(66, "F9", 1), K(67, "F10", 1), K(68, "F11", 1),
    K(69, "F12", 1), K(76, "Del", 1),
};
static const kb_key_t ROW_N[] = {
    K(53, "`", 1), K(30, "1", 1), K(31, "2", 1), K(32, "3", 1), K(33, "4", 1), K(34, "5", 1),
    K(35, "6", 1), K(36, "7", 1), K(37, "8", 1), K(38, "9", 1), K(39, "0", 1), K(45, "-", 1),
    K(46, "=", 1), K(42, "Bksp", 2),
};
static const kb_key_t ROW_Q[] = {
    K(43, "Tab", 2), K(20, "Q", 1), K(26, "W", 1), K(8, "E", 1), K(21, "R", 1), K(23, "T", 1),
    K(28, "Y", 1), K(24, "U", 1), K(12, "I", 1), K(18, "O", 1), K(19, "P", 1), K(47, "[", 1),
    K(48, "]", 1), K(49, "\\", 1),
};
static const kb_key_t ROW_A[] = {
    K(57, "Caps", 2), K(4, "A", 1), K(22, "S", 1), K(7, "D", 1), K(9, "F", 1), K(10, "G", 1),
    K(11, "H", 1), K(13, "J", 1), K(14, "K", 1), K(15, "L", 1), K(51, ";", 1), K(52, "'", 1),
    K(40, "Enter", 2),
};
static const kb_key_t ROW_Z[] = {
    K(225, "Shift", 2), K(29, "Z", 1), K(27, "X", 1), K(6, "C", 1), K(25, "V", 1), K(5, "B", 1),
    K(17, "N", 1), K(16, "M", 1), K(54, ",", 1), K(55, ".", 1), K(56, "/", 1), K(229, "Shift", 2),
};
static const kb_key_t ROW_S[] = {
    K(224, "Ctrl", 2), K(226, "Alt", 2), K(44, "Space", 6), K(80, "<", 1), K(82, "^", 1),
    K(81, "v", 1), K(79, ">", 1),
};
#undef K

static const struct { const kb_key_t *keys; int n; } ROWS[] = {
    { ROW_F, (int) (sizeof(ROW_F) / sizeof(ROW_F[0])) },
    { ROW_N, (int) (sizeof(ROW_N) / sizeof(ROW_N[0])) },
    { ROW_Q, (int) (sizeof(ROW_Q) / sizeof(ROW_Q[0])) },
    { ROW_A, (int) (sizeof(ROW_A) / sizeof(ROW_A[0])) },
    { ROW_Z, (int) (sizeof(ROW_Z) / sizeof(ROW_Z[0])) },
    { ROW_S, (int) (sizeof(ROW_S) / sizeof(ROW_S[0])) },
};
#define ROW_COUNT ((int) (sizeof(ROWS) / sizeof(ROWS[0])))
#define ROW_CELLS 16                     /* the widest row, in cells (the numbers row: 12 + 2 + ... fits) */

const char *shim_keybind_label_of(int hid) {
    for (int r = 0; r < ROW_COUNT; r++)
        for (int k = 0; k < ROWS[r].n; k++)
            if (ROWS[r].keys[k].hid == hid) return ROWS[r].keys[k].label;
    return NULL;
}

int shim_keybind_picker_layout(float fw, float fh, kb_cell_t *out, int max, float *title_y) {
    float cell = (fw - 16.0f) / (float) ROW_CELLS;
    if (cell > 28.0f) cell = 28.0f;
    if (!(cell > 4.0f)) return 0;
    float height = (float) (ROW_COUNT + 2) * cell;           /* the rows, a gap, the footer */
    float top = (fh - height) * 0.5f + cell * 0.5f;
    if (top < cell * 1.5f) top = cell * 1.5f;
    if (title_y) *title_y = top - cell * 1.1f;
    int n = 0;
    for (int r = 0; r < ROW_COUNT; r++) {
        float cells = 0.0f;
        for (int k = 0; k < ROWS[r].n; k++) cells += (float) ROWS[r].keys[k].units;
        float x = (fw - cells * cell) * 0.5f, y = top + (float) r * cell;
        for (int k = 0; k < ROWS[r].n; k++) {
            float w = (float) ROWS[r].keys[k].units * cell;
            if (n < max) {
                out[n].x = x + 1.0f; out[n].y = y + 1.0f; out[n].w = w - 2.0f; out[n].h = cell - 2.0f;
                out[n].hid = ROWS[r].keys[k].hid;
                snprintf(out[n].label, sizeof(out[n].label), "%s", ROWS[r].keys[k].label);
                n++;
            }
            x += w;
        }
    }
    /* the footer: CLEAR takes the button's key away, CANCEL leaves it as it was */
    float fy = top + (float) (ROW_COUNT + 1) * cell;
    static const struct { int hid; const char *label; } FOOT[2] = { { KB_CLEAR, "CLEAR" }, { KB_CANCEL, "CANCEL" } };
    for (int i = 0; i < 2; i++) {
        float w = 3.0f * cell, x = fw * 0.5f + (i == 0 ? -w - cell * 0.5f : cell * 0.5f);
        if (n < max) {
            out[n].x = x; out[n].y = fy; out[n].w = w; out[n].h = cell - 2.0f;
            out[n].hid = FOOT[i].hid;
            snprintf(out[n].label, sizeof(out[n].label), "%s", FOOT[i].label);
            n++;
        }
    }
    return n;
}

/* ------------------------------------------------------------- the state */

static pthread_mutex_t g_lock = PTHREAD_MUTEX_INITIALIZER;
static int g_hid;                        /* the key, 0 when none is chosen */
static float g_nx = -1.0f, g_ny = -1.0f; /* the place, as shares of the canvas; negative: not placed */
static int g_loaded;

static int g_was_hid;                    /* the editor's snapshot, for CANCEL */
static float g_was_nx, g_was_ny;
static int g_picker;                     /* the key picker is up */
static int g_drag = -1, g_drag_moved;    /* the finger on the piece, and whether it travelled */
static float g_drag_dx, g_drag_dy, g_drag_x0, g_drag_y0;
static int g_press = -1;                 /* the picker cell a finger went down on, -1 none */
static int g_press_id = -1;
static int g_run_id = -1;                /* the finger holding the key in a run */

static void path_of(char *out, size_t n) {
    const char *ini = shim_sticks_ini_path();
    out[0] = 0;
    if (!ini || !ini[0]) return;
    snprintf(out, n, "%s", ini);
    char *slash = strrchr(out, '/');
    if (slash) snprintf(slash + 1, n - (size_t) (slash + 1 - out), "port-keybind.ini");
    else snprintf(out, n, "port-keybind.ini");
}

static void load_locked(void) {
    if (g_loaded) return;
    char path[600];
    path_of(path, sizeof(path));
    if (!path[0]) return;                 /* the port folder is not known yet: try again later */
    g_loaded = 1;
    FILE *f = shim_safe_fopen_read(path);
    if (!f) return;
    char line[160];
    while (fgets(line, sizeof(line), f)) {
        int hid;
        float x, y;
        if (sscanf(line, "key=%d", &hid) == 1 && hid >= 0 && hid < 256) g_hid = hid;
        else if (sscanf(line, "place=%f,%f", &x, &y) == 2 && x >= 0.0f && x <= 1.0f && y >= 0.0f && y <= 1.0f) {
            g_nx = x;
            g_ny = y;
        }
    }
    fclose(f);
}

int shim_keybind_save(void) {
    char path[600];
    pthread_mutex_lock(&g_lock);
    load_locked();
    int hid = g_hid;
    float nx = g_nx, ny = g_ny;
    pthread_mutex_unlock(&g_lock);
    path_of(path, sizeof(path));
    if (!path[0]) return 0;
    FILE *f = shim_safe_fopen(path, "w");
    if (!f) return 0;
    fprintf(f, "# Your own keybind (the touch controls editor): one touch button that holds a keyboard key down.\n"
               "# key   = the key's HID usage code (4 = A ... 29 = Z, 44 = Space); 0 = no button\n"
               "# place = where the button's middle is, as shares of the screen's width and height\n"
               "key=%d\n", hid);
    if (nx >= 0.0f) fprintf(f, "place=%.4f,%.4f\n", (double) nx, (double) ny);
    fclose(f);
    return 1;
}

int shim_keybind_hid(void) {
    pthread_mutex_lock(&g_lock);
    load_locked();
    int h = g_hid;
    pthread_mutex_unlock(&g_lock);
    return h;
}

/* where the middle of the button is, in the picture's units */
int shim_keybind_place(float *x, float *y) {
    float w = shim_screen_width(), h = shim_screen_height();
    if (!(w > 0.0f) || !(h > 0.0f)) return 0;
    pthread_mutex_lock(&g_lock);
    load_locked();
    float nx = g_nx >= 0.0f ? g_nx : HOME_X, ny = g_ny >= 0.0f ? g_ny : HOME_Y;
    pthread_mutex_unlock(&g_lock);
    if (x) *x = nx * w;
    if (y) *y = ny * h;
    return 1;
}

static float clampf(float v, float lo, float hi) { return v < lo ? lo : (v > hi ? hi : v); }

/* under the lock */
static void place_set(float x, float y) {
    float w = shim_screen_width(), h = shim_screen_height();
    if (!(w > 0.0f) || !(h > 0.0f)) return;
    float half = KB_BUTTON * 0.5f;
    g_nx = clampf(x, half, w - half) / w;
    g_ny = clampf(y, half, h - half) / h;
}

/* the editor's RESET: the place goes home, the key stays */
void shim_keybind_reset_place(void) {
    pthread_mutex_lock(&g_lock);
    load_locked();
    g_nx = g_ny = -1.0f;
    pthread_mutex_unlock(&g_lock);
}

/* ------------------------------------------------------------- the run */

static void key_send(int hid, int down) {
    if (hid > 0) shim_key_push(hid, down, 0);
}

static int in_run(void) {
    unsigned long overlay = shim_pocket_overlay_at();
    return overlay && shim_sticks_in_game() && *(const unsigned char *) (overlay + OVERLAY_LIVE);
}

int shim_keybind_shown(void) {                   /* the run draws and takes the button */
    return shim_keybind_hid() > 0 && !shim_keybind_picker_open() && in_run();
}

int shim_keybind_held(void) {
    pthread_mutex_lock(&g_lock);
    int held = g_run_id >= 0;
    pthread_mutex_unlock(&g_lock);
    return held;
}

/*
 * A touch before the queue (uikit.c): a finger that lands on the button is the key's
 * for as long as it stays down, so the stick under a thumb that slides off never
 * starts moving. 1 when the finger is ours.
 */
int shim_keybind_touch(int id, int phase, float x, float y) {
    int answer = 0, send_down = 0, send_up = 0, hid = 0;
    float gx, gy, cx, cy;
    int where = phase == 0 && shim_screen_finger_units(x, y, &gx, &gy) && shim_keybind_place(&cx, &cy);
    pthread_mutex_lock(&g_lock);
    load_locked();
    hid = g_hid;
    if (phase == 0) {
        if (where && g_run_id < 0 && hid > 0 && !g_picker && in_run()
            && fabsf(gx - cx) <= KB_BUTTON * 0.5f && fabsf(gy - cy) <= KB_BUTTON * 0.5f) {
            g_run_id = id;
            send_down = 1;
            answer = 1;
        }
    } else if (id == g_run_id) {
        answer = 1;
        if (phase >= 3) {
            g_run_id = -1;
            send_up = 1;
        }
    }
    pthread_mutex_unlock(&g_lock);
    if (send_down) key_send(hid, 1);
    if (send_up) key_send(hid, 0);
    return answer;
}

/* between frames: a run that stopped (the pause menu, the title) lets the key go */
void shim_keybind_between_frames(void) {
    int hid = 0, release = 0;
    pthread_mutex_lock(&g_lock);
    if (g_run_id >= 0 && !in_run()) {
        g_run_id = -1;
        hid = g_hid;
        release = 1;
    }
    pthread_mutex_unlock(&g_lock);
    if (release) key_send(hid, 0);
}

/* ------------------------------------------------------------- the editor */

void shim_keybind_editor_open(void) {
    pthread_mutex_lock(&g_lock);
    load_locked();
    g_was_hid = g_hid;
    g_was_nx = g_nx;
    g_was_ny = g_ny;
    g_picker = 0;
    g_drag = -1;
    g_press = -1;
    pthread_mutex_unlock(&g_lock);
}

/* the editor closes: DONE keeps what was done (and writes it), CANCEL puts it back */
void shim_keybind_editor_end(int keep) {
    pthread_mutex_lock(&g_lock);
    if (!keep) {
        g_hid = g_was_hid;
        g_nx = g_was_nx;
        g_ny = g_was_ny;
    }
    g_picker = 0;
    g_drag = -1;
    g_press = -1;
    pthread_mutex_unlock(&g_lock);
    if (keep) shim_keybind_save();
}

int shim_keybind_picker_open(void) {
    pthread_mutex_lock(&g_lock);
    int open = g_picker;
    pthread_mutex_unlock(&g_lock);
    return open;
}

static int cell_at(const kb_cell_t *cells, int n, float x, float y) {
    for (int i = 0; i < n; i++)
        if (x >= cells[i].x && x <= cells[i].x + cells[i].w && y >= cells[i].y && y <= cells[i].y + cells[i].h) return i;
    return -1;
}

/*
 * A finger in the editor, in the picture's units. While the picker is up every
 * finger is its own; otherwise a finger that lands on the piece drags it, and a tap
 * (little travel) opens the picker. 1 when the finger is ours.
 */
int shim_keybind_editor_touch(int id, int phase, float gx, float gy) {
    float fw = shim_screen_width(), fh = shim_screen_height();
    float cx = 0.0f, cy = 0.0f;
    int answer = 0;
    kb_cell_t cells[KB_CELLS_MAX];
    int n = shim_keybind_picker_layout(fw, fh, cells, KB_CELLS_MAX, NULL);
    shim_keybind_place(&cx, &cy);
    pthread_mutex_lock(&g_lock);
    load_locked();
    if (g_picker) {
        answer = 1;
        if (phase == 0) {
            g_press = cell_at(cells, n, gx, gy);
            g_press_id = id;
        } else if (id == g_press_id && phase >= 3) {
            int up = phase == 3 ? cell_at(cells, n, gx, gy) : -1;
            if (up >= 0 && up == g_press) {
                if (cells[up].hid == KB_CANCEL) { }
                else if (cells[up].hid == KB_CLEAR) g_hid = 0;
                else g_hid = cells[up].hid;
                g_picker = 0;
            } else if (up < 0 && phase == 3 && g_press < 0) {
                g_picker = 0;                       /* a tap on the empty glass leaves the picker */
            }
            g_press = -1;
            g_press_id = -1;
        }
    } else if (phase == 0) {
        if (g_drag < 0 && fabsf(gx - cx) <= KB_BUTTON * 0.5f && fabsf(gy - cy) <= KB_BUTTON * 0.5f) {
            g_drag = id;
            g_drag_moved = 0;
            g_drag_dx = cx - gx;
            g_drag_dy = cy - gy;
            g_drag_x0 = gx;
            g_drag_y0 = gy;
            answer = 1;
        }
    } else if (id == g_drag) {
        answer = 1;
        if (phase == 1 || phase == 2 || phase == 3) {
            if (fabsf(gx - g_drag_x0) > TAP_TRAVEL || fabsf(gy - g_drag_y0) > TAP_TRAVEL) g_drag_moved = 1;
            if (g_drag_moved) place_set(gx + g_drag_dx, gy + g_drag_dy);
        }
        if (phase >= 3) {
            if (phase == 3 && !g_drag_moved) g_picker = 1;
            g_drag = -1;
        }
    }
    pthread_mutex_unlock(&g_lock);
    return answer;
}

/* the caption under the piece in the editor, and which cell the picker's finger is on */
int shim_keybind_pressed_cell(void) {
    pthread_mutex_lock(&g_lock);
    int c = g_press;
    pthread_mutex_unlock(&g_lock);
    return c;
}
