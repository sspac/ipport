/* ffen_g9.h - the puzzle keys (pickup 5.752.sub) and their ghosts (183.1901..1903).
 * The locks and chain blocks themselves are real grids now (ffgrid_beh.h: fgb_lock_*), as in the Lua (puzzlelocks.lua; GRID_WALL). A ghost aims at a lock's grid cell: its target is
 * "cell index + 1" in i[5], and when it has played UseKey it sets the cell's Unlock (g_fg[cell].i[4]) and uses up the key it came from. */
/* where the first player has been: the ghosts follow it (the Lua: familiar:FollowParent()) */
static float g9_trail[128][2]; static unsigned g9_trail_i;
static int g9_serial;

static void g9_hurt_none(en_t *s, unsigned long e, float dmg) { (void) e; (void) dmg; s->hurt_block = 1; }
/* ---- the key ghost (the familiar's UseKey / Poof animations) */
static void ai_kghost(en_t *s, unsigned long e) {
    int col = s->variant - G9_GHOST;
    float *p = fpos(e), *v = fvel(e);
    if (!s->init) {
        s->init = 1; s->state = 0; s->i[1] = ++g9_serial;
        en_flag_clear(e, EF_FLAG_APPEAR);
        en_set_gridcoll(e, GRIDCOLL_NONE); en_set_collision(e, ENTCOLL_NONE);
        en_flag_set(e, EF_FLAG_NO_PHYSICS_KNOCKBACK | EF_FLAG_NO_KNOCKBACK | EF_FLAG_NO_STATUS_EFFECTS | EF_FLAG_NO_TARGET | EF_FLAG_FRIENDLY);
        en_sprite_offset(s, e, 0, -10.0f);
        en_play(s, "Appear");
        ENLOG(341, 1, "ffenemy: not done: the key ghosts as real familiars (they follow the player's trail here; no co-op owner, no Esau/T.Lazarus form switch)");
    }
    if (en_finished(s, "Appear")) en_play(s, "Move");
    if (en_finished(s, "Poof")) { en_remove(e); return; }
    en_flip(e, v[0] <= 0.0f);
    if (en_event(s, "Poof", "UseKey")) {
        if (s->i[5] > 0 && s->i[5] <= FG_MAXC && g_fg[s->i[5] - 1].used) g_fg[s->i[5] - 1].i[4] = 1;                   /* the lock's Unlock */
        if (s->ref && alive(s->ref)) en_remove(s->ref);                                          /* the key is used up */
        s->ref = 0;
    }
    if (s->i[5] > 0 && (s->i[5] > FG_MAXC || !g_fg[s->i[5] - 1].used) && strcmp(s->anim, "Poof")) s->i[5] = 0;      /* its lock is gone */
    if (s->i[5] > 0) {
        const float *lp = g_fg[s->i[5] - 1].pos;
        v[0] = (lp[0] - p[0]) * 0.2f; v[1] = (lp[1] - p[1]) * 0.2f;
        float sz = *(const float *) (e + 0x344) + 26.0f;
        float dx = lp[0] - p[0], dy = lp[1] - p[1];
        if (dx * dx + dy * dy <= sz * sz) en_play(s, "Poof");
    } else {
        unsigned long pl = g_first_player ? g_first_player() : 0;
        if (!pl) return;
        unsigned long snap[SNAP]; unsigned n = snapshot(snap); int rank = 0;
        for (unsigned k = 0; k < n; k++) {
            unsigned long g = snap[k]; if (g == e || !alive(g) || *(const int *) (g + E_TYPE) != 183) continue;
            int gv = *(const int *) (g + E_VARIANT); if (gv < G9_GHOST || gv > G9_GHOST + 2) continue;
            en_t *gs = en_slot(g); if (gs->init && gs->i[1] < s->i[1] && !gs->i[5]) rank++;
        }
        const float *t = g9_trail[(g9_trail_i - (unsigned) (10 * (rank + 1))) & 127];
        float tx = t[0], ty = t[1]; if (g9_trail_i < 10u * (unsigned) (rank + 1)) { tx = fpos(pl)[0]; ty = fpos(pl)[1]; }
        v[0] = (tx - p[0]) * 0.2f; v[1] = (ty - p[1]) * 0.2f;
    }
    (void) col;
}

/* ---- the puzzle key pickup 5.752.sub: Appear, Idle; a player touching it takes it (Collect) and a ghost of its colour comes out of it */
static void g9_key(unsigned long e) {
    en_t *s = en_slot(e); float *p = fpos(e);
    if (!s->init) { s->init = 1; s->state = 0; en_set_collision(e, ENTCOLL_NONE); en_replay(s, "Appear"); s->age = 0; }
    s->age++; s->af++;
    if (s->aloop && s->alen > 0 && s->af >= s->alen) s->af = 0;
    if (s->state == 0) {
        if (s->age == 25) en_sound(SOUND_KEY_DROP0, 1.0f, 1.25f);
        if (en_finished(s, "Appear")) en_play(s, "Idle");
        unsigned long pl = g_first_player ? g_first_player() : 0;
        if (pl && s->age >= 25) {
            const float *pp = fpos(pl);
            if (vlen(pp[0] - p[0], pp[1] - p[1]) < *(const float *) (pl + 0x344) + 12.0f + 4.0f) {
                s->state = 1; fvel(e)[0] = fvel(e)[1] = 0; en_replay(s, "Collect");
                en_sound(SOUND_KEYPICKUP_GAUNTLET, 1.0f, 1.47f + frand() * 0.06f);
                unsigned long g = en_spawn(183, G9_GHOST + (s->sub < 3 ? s->sub : 0), pp[0], pp[1], 0, 0, 0, 0);
                if (g) { en_t *gs = en_slot(g); gs->ref = e; }
            }
        }
    } else if (s->state == 1 && s->af >= 5) { en_visible(e, 0); s->state = 2; }
}

static void en_g9_tick(void) {
    unsigned long pl = g_first_player ? g_first_player() : 0;
    if (pl) { g9_trail_i++; g9_trail[g9_trail_i & 127][0] = fpos(pl)[0]; g9_trail[g9_trail_i & 127][1] = fpos(pl)[1]; }
    unsigned long snap[SNAP]; unsigned n = snapshot(snap);
    for (unsigned k = 0; k < n; k++) {
        unsigned long e = snap[k]; if (!alive(e)) continue;
        if (*(const int *) (e + E_TYPE) == 5 && *(const int *) (e + E_VARIANT) == 752) g9_key(e);
    }
}

static const enemy_t g_tab_g9[] = {
    { 183, 1901, ai_kghost, 0, g9_hurt_none, 0, 1, 0 }, { 183, 1902, ai_kghost, 0, g9_hurt_none, 0, 1, 0 }, { 183, 1903, ai_kghost, 0, g9_hurt_none, 0, 1, 0 },
};
#define N_TAB_G9 ((int) (sizeof g_tab_g9 / sizeof g_tab_g9[0]))
