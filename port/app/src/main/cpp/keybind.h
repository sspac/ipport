/* Your own keybind: one touch button that holds a keyboard key (keybind.c). */
#ifndef KEYBIND_H
#define KEYBIND_H

#define KB_BUTTON    44.0f   /* the button's side, in the picture's units */
#define KB_CELLS_MAX 96
#define KB_CLEAR     (-1)    /* picker footer: take the key away */
#define KB_CANCEL    (-2)    /* picker footer: leave as it was */

typedef struct { int hid; const char *label; int units; } kb_key_t;
typedef struct { float x, y, w, h; int hid; char label[8]; } kb_cell_t;

const char *shim_keybind_label_of(int hid);
int shim_keybind_picker_layout(float fw, float fh, kb_cell_t *out, int max, float *title_y);
int shim_keybind_save(void);
int shim_keybind_hid(void);
int shim_keybind_place(float *x, float *y);
void shim_keybind_reset_place(void);
int shim_keybind_shown(void);
int shim_keybind_held(void);
int shim_keybind_touch(int id, int phase, float x, float y);
void shim_keybind_between_frames(void);
void shim_keybind_editor_open(void);
void shim_keybind_editor_end(int keep);
int shim_keybind_picker_open(void);
int shim_keybind_editor_touch(int id, int phase, float gx, float gy);
int shim_keybind_pressed_cell(void);

#endif
