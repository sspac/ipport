/* ffgrid_beh.h - what each FF grid does (the Lua's POST_SPAWN_CUSTOM_GRID / POST_CUSTOM_GRID_UPDATE / POST_CUSTOM_GRID_DESTROY callbacks), the marker AI and the spawn filter.
 * Included at the end of ffgrid.h. The table of kinds (generated from the Lua by tools/ff_gridtab.py, each row with its Lua file:line) is ffgrid_table.h. */

#define G9_GHOST 1901
#define FGB_LOCK_N 4
static const int fgb_lock_var[FGB_LOCK_N] = { 1013, 1014, 1015, 1034 }, fgb_chain_var[FGB_LOCK_N] = { 1017, 1018, 1019, 1035 };   /* FiendFolio.KeytoChainBlock (puzzlelocks.lua:129-138) */
static int fgb_col(int var, int *chain) {
    for (int i = 0; i < FGB_LOCK_N; i++) { if (fgb_lock_var[i] == var) { *chain = 0; return i; } if (fgb_chain_var[i] == var) { *chain = 1; return i; } }
    return -1;
}
static void fg_g9_ghost_free(unsigned long ghost);

/* ---- what is left on the floor when a lock goes: the effect 1000.<variant> (FiendFolio.BlockGridToEffect, puzzlelocks.lua:129-147) playing the same animation from the same frame,
 * moved to the floor layer when it has finished (puzzlelocks.lua:140-147: FLAG_RENDER_FLOOR) */
typedef struct { unsigned long e; int key, af, alen, aloop; char anim[24]; } fgfx_t;
static fgfx_t g_fgfx[8];
static void fg_floor_fx(int var, float x, float y, const char *anim, int frame) {
    unsigned long eff = en_spawn(1000, var, x, y, 0, 0, 0, 0);
    if (!eff) { FFLOG(FFC_UNHANDLED, FFKEY(1000, var), "the lock's break effect 1000.%d could not be spawned", var); return; }
    int key = (int) (((unsigned) 183 << 20) | ((unsigned) var << 4));                 /* the effect uses the lock's own anm2: the table row of the lock */
    const ffa_t *a = ffa_find((unsigned) key, anim);
    if (g_play) g_play((void *) (eff + E_SPRITE), anim, 1);
    if (g_setframe) g_setframe((void *) (eff + E_SPRITE), anim, frame);
    for (int i = 0; i < 8; i++) if (!g_fgfx[i].e) {
        g_fgfx[i].e = eff; g_fgfx[i].key = key; g_fgfx[i].af = frame; g_fgfx[i].alen = a ? a->len : 0; g_fgfx[i].aloop = 0;
        strncpy(g_fgfx[i].anim, anim, sizeof g_fgfx[i].anim - 1); g_fgfx[i].anim[sizeof g_fgfx[i].anim - 1] = 0; break;
    }
}
static void fg_fx_tick(void) {
    for (int i = 0; i < 8; i++) {
        fgfx_t *f = &g_fgfx[i]; if (!f->e) continue;
        if (!*(const unsigned char *) (f->e + E_EXISTS)) { f->e = 0; continue; }
        f->af++;
        int fr = f->alen > 0 && f->af >= f->alen ? f->alen - 1 : f->af;
        if (g_setframe) g_setframe((void *) (f->e + E_SPRITE), f->anim, fr);
        if (f->alen > 0 && f->af >= f->alen) { en_flag_set(f->e, EF_FLAG_RENDER_FLOOR); f->e = 0; }
    }
}

/* ---- the lock and the chain block (puzzlelocks.lua; both GRID_WALL).
 * i[0] FrameCount, i[1] BreakStarted, i[2] a break is scheduled, i[3] BreakTriggered, i[4] Unlock (asked by the ghost), i[6] BreakDelay (the marker's subtype), ref = the ghost sent to it.
 * Persistent byte: bit 0 = BreakStarted, bits 7..1 = BreakDelay (<= 127). A lock that was breaking when the player left comes back as a decoration (lockSpawn, :446-455). */
static void fgb_lock_spawn(fg_t *g, int restoring) {
    int pd = fg_pd(g);
    if (pd & 1) { fg_become_spent(g); return; }
    g->i[0] = 0;
    if (restoring) g->i[6] = pd >> 1;
    else { g->i[6] = g->i[7] > 127 ? 127 : g->i[7]; if (g->i[7] > 127) FFLOG(FFC_NOT_DONE, FFKEY(g->type, g->variant), "lock %d.%d: BreakDelay %d does not fit the 7 bits of the grid's persistent byte: 127 used", g->type, g->variant, g->i[7]); fg_pd_set(g, g->i[6] << 1); }
    g->anim[0] = 0; fg_play(g, "Idle");
}
static void fgb_block_common(fg_t *g) {                                                       /* commonBlockAI (:262-336) */
    g->i[0]++;
    if (g->i[2]) {
        if (!g->i[3] && g->i[0] > g->i[1]) { g->i[3] = 1; fg_replay(g, "Breaking"); }
        if (g->i[3]) {
            if (fg_event(g, "Breaking", "SndPlay")) en_sound(SOUND_METAL_BLOCKBREAK, 0.9f, 1.25f + frand() * 0.1f);
            if (fg_event(g, "Breaking", "Unlock")) {
                en_sound(SOUND_UNLOCK00, 1.2f, 1.2f + frand() * 0.2f);
                fg_floor_fx(g->variant, g->pos[0], g->pos[1], g->anim, g->af);
                fg_become_spent(g);                                                          /* customGrid:Remove() + a decoration in its place (three tries) */
                return;
            }
        }
    }
}
static void fgb_chain_break(fg_t *lock, int col) {                                            /* the breadth first walk over the neighbours (:420-442) */
    int W = g_fg_w, n = W * g_fg_h; int qo[FG_MAXC * 4], qi[FG_MAXC * 4], qh = 0, qt = 0; unsigned char vis[FG_MAXC]; memset(vis, 0, sizeof vis);
    static const int dd[4] = { -1, 1, 0, 0 };
    for (int d = 0; d < 4; d++) { qo[qt] = 0; qi[qt] = lock->idx + (d < 2 ? dd[d] : (d == 2 ? -W : W)); qt++; }
    while (qh < qt) {
        int off = qo[qh], idx = qi[qh]; qh++;
        if (idx < 0 || idx >= n || vis[idx]) continue;
        vis[idx] = 1;
        fg_t *c = &g_fg[idx]; if (!c->used || c->type != 183 || c->variant != fgb_chain_var[col]) continue;
        int started = c->i[0] + off + c->i[6];
        if (!c->i[2] || started < c->i[1]) c->i[1] = started;
        c->i[2] = 1; fg_pd_set(c, fg_pd(c) | 1);
        int nextoff = c->i[1] - c->i[0];
        for (int d = 0; d < 4 && qt < FG_MAXC * 4; d++) { qo[qt] = nextoff; qi[qt] = idx + (d < 2 ? dd[d] : (d == 2 ? -W : W)); qt++; }
    }
}
static void fgb_lock_seek(fg_t *g, int col) {                                                 /* the lock waits for a player carrying a ghost of its colour (:350-378) */
    unsigned long pl = g_first_player ? g_first_player() : 0; if (!pl) return;
    const float *pp = fpos(pl), *pv = fvel(pl);
    float radius = *(const float *) (pl + 0x344) + 26.0f;
    if (vlen(pp[0] + pv[0] - g->pos[0], pp[1] + pv[1] - g->pos[1]) > radius) return;
    unsigned long snap[SNAP]; unsigned n = snapshot(snap);
    for (unsigned k = 0; k < n; k++) {
        unsigned long gh = snap[k]; if (!alive(gh) || *(const int *) (gh + E_TYPE) != 183 || *(const int *) (gh + E_VARIANT) != G9_GHOST + col) continue;
        en_t *gs = en_slot(gh); if (!gs->init || gs->i[5]) continue;                           /* a ghost without a target */
        gs->i[5] = g->idx + 1; g->ref = gh; return;
    }
}
static void fgb_lock_upd(fg_t *g) {
    int chain = 0, col = fgb_col(g->variant, &chain); if (col < 0) return;
    fgb_block_common(g); if (!g->used || chain) return;
    if (g->ref && !alive(g->ref) && !g->i[3]) g->ref = 0;                                    /* the friend is gone: the lock can still open (:340-343) */
    if (!g->ref) { if (col < 3) fgb_lock_seek(g, col); }
    else if (g->i[4]) {
        g->i[4] = 0; g->i[1] = g->i[0]; g->i[2] = 1; fg_pd_set(g, fg_pd(g) | 1);
        fgb_chain_break(g, col);
    }
}
static void fgb_chain_upd(fg_t *g) { fgb_block_common(g); }

/* ---- the marker: the 183.x / 184.x entity the room file holds becomes the grid and goes (StageAPI's spawner entity) */
static void ai_fgmark(en_t *s, unsigned long e) {
    const fgk_t *kk = fg_kind_by_marker(s->type, s->variant, 0);
    if (s->init) {
        if (kk && (kk->flags & FGF_KEEP)) { float *p = fpos(e), *v = fvel(e); p[0] = s->f[10]; p[1] = s->f[11]; v[0] = v[1] = 0; return; }       /* the lever's hitbox stays, pinned */
        en_remove(e); return;
    }
    s->init = 1;
    en_visible(e, 0); en_set_collision(e, ENTCOLL_NONE); en_flag_set(e, EF_FLAG_NO_TARGET | EF_FLAG_NO_STATUS_EFFECTS | EF_FLAG_NO_PHYSICS_KNOCKBACK | EF_FLAG_NO_KNOCKBACK);
    float p[2] = { fpos(e)[0], fpos(e)[1] };
    int ok = fg_spawn_marker(s->type, s->variant, s->sub, p);
    FFLOG(FFC_SPAWN, FFKEY(s->type, s->variant), "marker %d.%d.%d at (%.0f,%.0f) -> %s", s->type, s->variant, s->sub, (double) p[0], (double) p[1], ok ? "grid" : "NO grid (see GRID_LOST)");
    if (kk && (kk->flags & FGF_KEEP)) { s->f[10] = p[0]; s->f[11] = p[1]; en_set_collision(e, ENTCOLL_ALL); en_flag_set(e, EF_FLAG_RENDER_FLOOR); return; }
    en_remove(e);
}
static void fgb_hurt_none(en_t *s, unsigned long e, float dmg) { (void) e; (void) dmg; s->hurt_block = 1; }
static void fgb_lever_hit(void);
static void fgb_hurt_lever(en_t *s, unsigned long e, float dmg) { (void) e; s->hurt_block = 1; if (dmg > 0) fgb_lever_hit(); }

/* ---- OverrideGridSpawns / PoopExplosionColor / PoopGibSheet (StageAPI: altRockOverride.lua + customgrids.lua CheckPoopGib).
 * The engine spawns the loot and the gibs of a broken grid inside its own update; the grid's State is already the broken one then. A spawn at the position of a broken FF grid
 * of a kind with OverrideGridSpawns, the frame it broke or before, is removed; the poop explosion / gibs get the kind's colour / sheet. */
static fg_t *fg_broken_at(float x, float y) {
    if (!g_fg_w) return 0;
    int idx = fg_idx_xy(g_fg_w, g_fg_h, x, y); if (idx < 0) return 0;
    fg_t *g = &g_fg[idx]; if (!g->used) {
        unsigned long room = fg_room(); unsigned long grid = room ? fg_at(room, idx) : 0;
        if (!grid || !fg_marked(grid)) return 0;
        const fgk_t *k = fg_kind((int) ((fg_vdata(grid) >> 8) & 0xff)); if (!k || !k->broken || fg_gstate(grid) != k->broken) return 0;
        static fg_t tmp; memset(&tmp, 0, sizeof tmp); tmp.used = 1; tmp.k = k; tmp.idx = idx; tmp.grid = grid; tmp.dframe = -1; return &tmp;
    }
    if (!g->k->broken || fg_gstate(g->grid) != g->k->broken) return 0;
    if (g->dframe > 0 && g_frame_fn && g_frame_fn() > g->dframe) return 0;                     /* not after the frame it broke (customgrids.lua DestroyedFrame) */
    return g;
}
static void fg_destroy_hook(fg_t *g) { (void) g; }
/* the Game::Spawn wrapper (ffheart.c) calls this with what was just spawned: returns 1 if the entity was removed */
static int fg_override_kills(int type, int variant) {                                      /* altRockOverride.lua:77-84 */
    if (type == 5) return variant == 100 || variant == 300 || variant == 10 || variant == 20 || variant == 350 || variant == 70;
    if (type == 1000) return variant == 34 || variant == 15 || variant == 22 || variant == 23;
    return type == 85 || type == 9 || type == 814 || type == 810 || type == 870 || type == 27 || type == 300 || type == 853;
}
static int fg_spawn_filter(unsigned long ent, int type, int variant, const float *pos) {
    if (!ent || !g_fg_w || g_fg_noover) return 0;
    int poop_fx = type == 1000 && (variant == EV_POOP_EXPLOSION || variant == EV_POOP_PARTICLE);
    if (!poop_fx && !fg_override_kills(type, variant)) return 0;
    fg_t *g = fg_broken_at(pos[0], pos[1]); if (!g) return 0;
    const fgk_t *k = g->k;
    if (type == 1000 && variant == EV_POOP_EXPLOSION) {
        if (k->ea > 0.0f) {
            en_paint(ent, 0, 0, 0, k->ea, 0, 0, 0, 0, k->er, k->eg, k->eb);
            FFLOG(FFC_STATE, FFKEY(g->type, g->variant), "%s: poop explosion painted (alpha %.2f, offset %.2f/%.2f/%.2f)", k->name, (double) k->ea, (double) k->er, (double) k->eg, (double) k->eb);
        }
        return 0;
    }
    if (type == 1000 && variant == EV_POOP_PARTICLE) {
        if (k->gib && g_sheet) { g_sheet((void *) (ent + E_SPRITE), k->gib); FFLOG(FFC_STATE, FFKEY(g->type, g->variant), "%s: poop gib sheet '%s'", k->name, k->gib); }
        return 0;
    }
    if (k->flags & FGF_OVERRIDE) {
        if (type == 1000 && variant == 34) ffsound_stop(SOUND_FART);                         /* sfx:Stop(SOUND_FART) */
        FFLOG(FFC_STATE, FFKEY(g->type, g->variant), "%s: the engine's spawn %d.%d at (%.0f,%.0f) the frame it broke is removed (OverrideGridSpawns)", k->name, type, variant, (double) pos[0], (double) pos[1]);
        en_remove(ent); return 1;
    }
    return 0;
}

/* ======================================================================================================== totems (guwah/grids/totems.lua)
 * i[0] IsActive, i[1] QueuedActiveState (-1 none), i[3] blue, i[2]/i[4] timers. None of it is persistent: the Lua keeps it in customGrid.Data, which the mod rebuilds every time the room
 * is entered (red pillars up, blue down). The collision is the engine's: the Lua writes grid.State, grid.CollisionClass and room:SetGridPath (totems.lua:327-346) and so does this. */
#define FGB_PRESS 150
#define FGB_INTERVAL 30
static int fgb_is_totem(int v) { return v == 1039 || v == 1040 || v == 1044 || v == 1045; }
static int fgb_is_spikes(int v) { return v == 1046 || v == 1047; }
static void fgb_set_coll(fg_t *g, int cls, int path, int state) {
    unsigned long room = fg_room(); if (!room || !g->grid) return;
    *(int *) (g->grid + FG_OFF_CLASS) = cls; *(int *) (g->grid + FG_OFF_STATE) = state; *fg_pathp(room, g->idx) = path;
}
/* mod:GetAllPlayers() + Dople + Aper: what can press a totem button (totems.lua:476-481) */
static int fgb_pressed(const fg_t *g) {
    unsigned long snap[SNAP]; unsigned n = snapshot(snap);
    unsigned long pl = g_first_player ? g_first_player() : 0;
    int cell = g->idx;
    if (pl && fg_idx_xy(g_fg_w, g_fg_h, fpos(pl)[0], fpos(pl)[1]) == cell) return 1;
    for (unsigned k = 0; k < n; k++) {
        unsigned long e = snap[k]; if (!alive(e)) continue;
        int t = *(const int *) (e + E_TYPE), v = *(const int *) (e + E_VARIANT);
        if ((t == 53 || (t == 150 && v == 1220)) && fg_idx_xy(g_fg_w, g_fg_h, fpos(e)[0], fpos(e)[1]) == cell) return 1;
    }
    return 0;
}
static void fgb_switch(void) {                                                                 /* FiendFolio:SwitchTotems() (totems.lua:673-724) */
    for (int idx = 0; idx < g_fg_w * g_fg_h; idx++) {
        fg_t *s = &g_fg[idx]; if (!s->used || s->type != 183 || s->variant < 1039 || s->variant > 1049) continue;
        int v = s->variant; char nm[40];
        if (fgb_is_totem(v)) {
            int active = s->i[0]; if (s->i[1] >= 0) active = s->i[1];
            snprintf(nm, sizeof nm, "%s_%s", s->i[3] ? "OffPillar" : "OnPillar", active ? "Lower" : "Raise");
            fg_replay(s, nm); en_sound(FFSND_GolemDoorClose, 2.0f, 0.8f); s->i[1] = active ? 0 : 1;
        } else if (fgb_is_spikes(v)) {
            snprintf(nm, sizeof nm, "spikes_%s_%s", s->i[0] ? "unsummon" : "summon", s->i[3] ? "blue" : "red");
            fg_replay(s, nm); s->i[0] = !s->i[0];
        } else if (v == 1042) { fg_replay(s, s->i[0] ? "Button_SwitchedOn" : "Button_SwitchedOff"); s->i[0] = !s->i[0]; }
        else if (v == 1041) { fg_replay(s, s->i[0] ? "Lever_SwitchedOn" : "Lever_SwitchedOff"); s->i[0] = !s->i[0]; s->i[2] = 10; }
        else if (v == 1048) {
            if (s->i[2] >= 0) { s->i[2] = -1; fg_replay(s, "TimedButton_SwitchedOn"); } else { s->i[2] = FGB_PRESS; fg_replay(s, "TimedButton_SwitchedOff"); }
        } else if (v == 1049) {
            fg_replay(s, s->i[0] ? "Timer_SwitchedOff" : "Timer_SwitchedOn"); s->i[0] = !s->i[0]; s->i[2] = FGB_INTERVAL; s->i[3] = s->i[4];
        }
    }
}
/* the dummy effect (FF.DummyEffect = 1000.450.10, "dummy effect" whose sprite the mod loads: totems.lua:263-269) shows the lowered pillar on the floor layer while the grid is down */
static void fgb_dummy_make(fg_t *g) {
    unsigned long d = en_spawn(1000, 450, g->pos[0], g->pos[1], 0, 0, 0, 10);
    if (!d) { FFLOG(FFC_UNHANDLED, FFKEY(g->type, g->variant), "totem %d.%d: the dummy effect 1000.450.10 could not be spawned", g->type, g->variant); return; }
    if (g_load) g_load((void *) (d + E_SPRITE), g->k->anm2);
    en_flag_set(d, EF_FLAG_RENDER_FLOOR); g->ref2 = d;
}
static void fgb_totem_spawn(fg_t *g, int restoring) {
    (void) restoring;
    int blue = g->variant == 1040 || g->variant == 1045;
    g->i[3] = blue; g->i[1] = -1; g->i[0] = !blue;
    g->anim[0] = 0; fg_play(g, blue ? "OffPillar_Down" : "OnPillar_Up");
    fgb_dummy_make(g);
}
static void fgb_launch_start(void);
static void fgb_totem_upd(fg_t *g) {
    int blue = g->i[3]; char nm[40]; const char *pre = blue ? "OffPillar" : "OnPillar";
    int small = g->variant == 1044 || g->variant == 1045;
    snprintf(nm, sizeof nm, "%s_Raise", pre);
    if (fg_finished(g, nm)) { snprintf(nm, sizeof nm, "%s_Up", pre); fg_play(g, nm); }
    else {
        snprintf(nm, sizeof nm, "%s_Lower", pre);
        if (fg_finished(g, nm)) { snprintf(nm, sizeof nm, "%s_Down", pre); fg_play(g, nm); }
        else if (fg_event(g, nm, "Down")) { g->i[0] = 0; g->i[1] = -1; }
        else {
            snprintf(nm, sizeof nm, "%s_Raise", pre);
            if (fg_event(g, nm, "Up")) {
                g->i[0] = 1; g->i[1] = -1;
                unsigned long pl = g_first_player ? g_first_player() : 0;
                if (pl && fg_idx_xy(g_fg_w, g_fg_h, fpos(pl)[0], fpos(pl)[1]) == g->idx) { g->i[8] = 1; fgb_launch_start(); }
            }
        }
    }
    if (g->i[0]) fgb_set_coll(g, small ? FG_GRIDCOLL_SOLID : FG_GRIDCOLL_WALL, 1000, 1); else fgb_set_coll(g, FG_GRIDCOLL_NONE, 0, 0);
    if (g->ref2 && *(const unsigned char *) (g->ref2 + E_EXISTS)) {
        en_visible(g->ref2, !g->i[0]);
        if (g_setframe) g_setframe((void *) (g->ref2 + E_SPRITE), g->anim, g->alen > 0 && g->af >= g->alen ? g->alen - 1 : g->af);
    }
}
static void fgb_totem_remove(fg_t *g) { if (g->ref2 && *(const unsigned char *) (g->ref2 + E_EXISTS)) en_remove(g->ref2); g->ref2 = 0; }

/* the player standing on a rising totem is thrown up and comes down at the door (totems.lua:757-831): the offset runs to -300, then the player is put at the entrance and falls back.
 * Not measured: Player::TryThrow and ControlsEnabled, so the shooting is not blocked while it flies (the velocity is held at zero as the Lua does) */
static struct { int on, phase; float y; } g_fgl;
static float *fgb_poff(unsigned long pl) { return (float *) (pl + 0x320); }
static void fgb_launch_start(void) {
    if (g_fgl.on) return;
    g_fgl.on = 1; g_fgl.phase = 1; g_fgl.y = 0;
    en_sound(FFSND_SmashHitWeak, 1.0f, 1.0f); en_sound(FFSND_ZoomAway, 0.6f, 1.0f);
    FFLOG(FFC_NOT_DONE, 0x7001u, "totem launch: Player::TryThrow and ControlsEnabled are not measured; the player rises and falls by PositionOffset with its velocity held at 0, shooting is not blocked");
}
static void fgb_launch_tick(void) {
    if (!g_fgl.on) return;
    unsigned long pl = g_first_player ? g_first_player() : 0; if (!pl) { g_fgl.on = 0; return; }
    fvel(pl)[0] = fvel(pl)[1] = 0;
    float *po = fgb_poff(pl);
    if (g_fgl.phase == 1) {
        g_fgl.y -= 30.0f; po[1] = g_fgl.y;
        if (g_fgl.y <= -300.0f) {
            unsigned long room = fg_room(); (void) room;
            if (g_fgl.y < -300.0f) po[1] = -300.0f;
            g_fgl.phase = 2; g_fgl.y = -300.0f;
        }
    } else {
        g_fgl.y += 30.0f; po[1] = g_fgl.y;
        if (g_fgl.y >= 0.0f) { po[1] = 0; g_fgl.on = 0; en_sound(SOUND_BONE_SNAP, 1.0f, 1.0f); }
    }
}

/* ---- the totem spikes (totems.lua:384-430). TELEPORTER base; the Lua forces State 2 every tick; i[0] IsActive, i[2] Poking, i[3] blue */
static void fgb_spikes_spawn(fg_t *g, int restoring) {
    (void) restoring; int blue = g->variant == 1047; g->i[3] = blue;
    g->anim[0] = 0;
    if (blue) fg_play(g, "spikes_off_blue"); else { fg_play(g, "spikes_red"); g->i[0] = 1; g->i[2] = 1; }
}
static void fgb_spikes_upd(fg_t *g) {
    char nm[40]; int blue = g->i[3];
    *(int *) (g->grid + FG_OFF_STATE) = 2;
    snprintf(nm, sizeof nm, "spikes_summon_%s", blue ? "blue" : "red"); if (fg_event(g, nm, "Up")) g->i[2] = 1;
    snprintf(nm, sizeof nm, "spikes_unsummon_%s", blue ? "blue" : "red"); if (fg_event(g, nm, "Down")) g->i[2] = 0;
    if (g->i[2]) {
        unsigned long pl = g_first_player ? g_first_player() : 0;
        if (pl) {
            const float *q = fpos(pl);
            if (vlen(q[0] - g->pos[0], q[1] - g->pos[1]) <= *(const float *) (pl + 0x344) + 11.0f) {
                en_hit_player(2.0f);
                float dx = q[0] - g->pos[0], dy = q[1] - g->pos[1], l = vlen(dx, dy); if (l < 1.0f) { dx = 1; dy = 0; l = 1; }
                fvel(pl)[0] += dx / l * 1.5f; fvel(pl)[1] += dy / l * 1.5f;
            }
        }
    }
}

/* ---- the lever (totems.lua:492-536). The mod spawns a Hitbox entity on it that is hurt / touched; here the marker's own NPC stays as that hitbox (FGF_KEEP) and calls fgb_lever_hit.
 * The grid (TELEPORTER) has collision class PIT. i[2] ActivateCooldown, i[0] IsActive */
static void fgb_lever_spawn(fg_t *g, int restoring) { (void) restoring; g->i[2] = 0; g->anim[0] = 0; fg_play(g, "Lever_On"); *(int *) (g->grid + FG_OFF_CLASS) = FG_GRIDCOLL_PIT; }
static void fgb_lever_upd(fg_t *g) {
    *(int *) (g->grid + FG_OFF_STATE) = 2;
    if (!fg_playing(g)) g->i[2]--;                                                             /* sprite:IsFinished(): the 1-frame loop counts as finished */
}
static void fgb_lever_hit(void) {                                                              /* TryActivateLever */
    for (int idx = 0; idx < g_fg_w * g_fg_h; idx++) {
        fg_t *g = &g_fg[idx]; if (!g->used || g->variant != 1041) continue;
        if (g->i[2] <= 0) { en_sound(SOUND_METAL_DOOR_OPEN, 0.6f, 2.0f); fgb_switch(); }
        return;
    }
}
static void fgb_switch_spawn(fg_t *g, int restoring) { (void) restoring; g->anim[0] = 0; fg_play(g, "Button_On"); }
static void fgb_switch_upd(fg_t *g) {
    *(int *) (g->grid + FG_OFF_STATE) = 2;
    int on = fgb_pressed(g);
    if (g->i[2]) { if (!on) { en_sound(SOUND_BUTTON_PRESS, 1.0f, 1.0f); g->i[2] = 0; } }
    else if (on) { fgb_switch(); g->i[2] = 1; en_sound(SOUND_BUTTON_PRESS, 1.0f, 1.0f); }
    *fg_pathp(fg_room(), g->idx) = 950;
}
static void fgb_timed_spawn(fg_t *g, int restoring) { (void) restoring; g->i[2] = -1; g->anim[0] = 0; fg_play(g, "TimedButton_On"); }
static void fgb_timed_upd(fg_t *g) {
    *(int *) (g->grid + FG_OFF_STATE) = 2;
    if (g->i[2] >= 0) {
        g->i[2]--;
        if (g->i[2] <= 0) {
            fg_replay(g, "TimedButton_SwitchedOn"); en_sound(SOUND_BUTTON_PRESS, 1.0f, 1.0f);
            en_sound(SOUND_BEEP, 0.25f, 0.5f + (float) (FGB_PRESS - g->i[2]) / 300.0f);
            fgb_switch(); g->i[2] = -1;
        } else if (!fg_playing(g)) {
            int frame = g->i[2] / (FGB_PRESS / 4) + 1;
            if (g->i[3] != frame) en_sound(SOUND_BEEP, 0.25f, 0.5f + (float) (FGB_PRESS - g->i[2]) / 300.0f);
            g->i[3] = frame; fg_setframe(g, "TimedButton_TickingOn", frame);
        }
    } else if (fgb_pressed(g)) { fgb_switch(); g->i[2] = FGB_PRESS; en_sound(SOUND_BUTTON_PRESS, 1.0f, 1.0f); }
    *fg_pathp(fg_room(), g->idx) = 950;
}
static void fgb_timer_spawn(fg_t *g, int restoring) {
    (void) restoring; g->i[0] = 1; g->i[4] = g->i[7]; g->i[3] = g->i[7]; g->i[2] = 30;
    fg_setframe(g, "Timer_On", 9 - g->i[3]);
}
static void fgb_timer_upd(fg_t *g) {
    if (!(g->alen && g->af < g->alen && !strncmp(g->anim, "Timer_Switched", 14))) { char nm[24]; snprintf(nm, sizeof nm, "Timer_%s", g->i[0] ? "On" : "Off"); fg_setframe(g, nm, 9 - g->i[3]); }
    g->i[2]--;
    if (g->i[2] <= 0 && g->i[4] > 0) {
        g->i[3]--;
        if (g->i[3] <= 0) { g->i[3] = g->i[4]; fgb_switch(); en_sound(SOUND_STATIC, 0.25f, 1.0f); }
        float pitch = 0.5f + 0.5f * (1.0f - (float) (g->i[3] + 1) / (float) g->i[4]);
        en_sound(SOUND_BEEP, 0.25f, pitch);
        g->i[2] = FGB_INTERVAL;
    }
}

/* ======================================================================================================== loot / effects at the break (the Lua's POST_CUSTOM_GRID_DESTROY)
 * The engine breaks the poop / rock, plays its own explosion, gibs and rubble and spawns its own loot (which OverrideGridSpawns removes); these are the mod's own additions. */
static const enemy_t *en_find(int type, int variant);
static int pg_have(int type, int var) { return en_find(type, var) != 0; }                 /* an FF monster / pickup the port already runs */
static void pg_pickup(const float *p, int var, int sub, float vx, float vy) {                 /* vanilla pickups always; FF ones once the port has them (en_find(5, variant)) */
    int ff = (var == 20 && sub >= 213) || var >= 1000 || (var == 350 && sub >= 1000) || var == 300;
    if (ff && !pg_have(5, var)) return;
    en_spawn(5, var, p[0], p[1], vx, vy, 0, sub);
}

/* ---- loot / effects that run when the grid breaks (the Lua's POST_CUSTOM_GRID_DESTROY) */
static void fgd_beehive(fg_t *g) {                                      /* customgrids.lua: a roll of 6 */
    float pos[2] = { g->pos[0], g->pos[1] };
    int roll = rint_(0, 5);
    if (roll == 1) pg_pickup(pos, 20, 215, 0, 0);                                                /* Honey Penny */
    else if (roll == 2) en_spawn(256, 0, pos[0], pos[1], 0, 0, 0, 0);                            /* a bee */
    else if (roll == 3) en_spawn(281, 0, pos[0], pos[1], 0, 0, 0, 0);                            /* mod.cheekyspawn(.., 281, 0, 0) */
    else if (roll == 4 && frand() <= 0.4f) { if (pg_have(160, 180)) en_spawn(160, 180, pos[0], pos[1], 0, 0, 0, 0); }      /* Beeter */
    else if (roll == 5 && frand() <= 0.1f) { if (pg_have(160, 401)) en_spawn(160, 401, pos[0], pos[1], 0, 0, 0, 0); }      /* Zingling (it drops) */
    unsigned long c = en_spawn(1000, EV_CREEP_BROWN, pos[0], pos[1], 0, 0, 0, 0);               /* the honey puddle: scale 2, 8000 frames, colorize 5.5 / 3.5 / 1 */
    if (c) { en_scale(c, 2.0f, 2.0f); en_set_timeout(c, 8000); en_paint(c, 1, 1, 1, 1, 5.5f, 3.5f, 1.0f, 1.0f, 0, 0, 0); }
}
static void fgd_spidernest(fg_t *g) {                                   /* guwah/grids/spidernest.lua */
    float pos[2] = { g->pos[0], g->pos[1] };
    en_sound(SOUND_BOIL_HATCH, 0.6f, 1.5f); en_sound(SOUND_DEATH_BURST_SMALL, 0.6f, 1.0f);
    en_spawn(85, 0, pos[0], pos[1], (float) rint_(-15, 15) / 10.0f, (float) rint_(-15, 15) / 10.0f, 0, 0);          /* EntityNPC.ThrowSpider(pos, nil, pos + (-15..15)) */
    int n = rint_(4, 5 + 1);                                                                      /* the floor number is not read: stage 1 */
    for (int i = 0; i < n; i++) {
        float vx = (float) rint_(-40, 40) / 10.0f, vy = (float) rint_(-40, 40) / 10.0f;
        if (pg_have(85, 962)) en_spawn(85, 962, pos[0], pos[1], vx, vy, 0, 0); else en_spawn(85, 0, pos[0], pos[1], vx, vy, 0, 0);     /* Baby Spider */
    }
    if (frand() < 0.05f) pg_pickup(pos, 300, 0, 0, 0);                                            /* Egg Sack card (once the port has FF's cards) */
}
static void fgd_shampoo(fg_t *g) {                                      /* customgrids.lua: 4 in 10 a Drop, otherwise a roll of 200 */
    float pos[2] = { g->pos[0], g->pos[1] };
    if (rint_(0, 9) < 4 && pg_have(160, 150)) { en_spawn(160, 150, pos[0], pos[1], 0, 0, 0, 0); return; }
    int r = rint_(0, 199);
    if (r < 1) pg_pickup(pos, 350, 1000, 0, 0);                                                   /* Petrified Gel (FF trinket) */
    else if (r < 4) pg_pickup(pos, 30, 0, 0, 0);                                                  /* key */
    else if (r < 8) pg_pickup(pos, 10, rint_(0, 1) ? 8 : 3, 0, 0);                                /* half soul / soul heart */
    else if (r < 24) pg_pickup(pos, 20, 0, 0, 0);                                                 /* penny */
}
static void fgd_platinum(fg_t *g) {
    float pos[2] = { g->pos[0], g->pos[1] };
    int n = rint_(2, 3);
    for (int i = 0; i < n; i++) { float vx, vy; en_rand_vec(&vx, &vy, 3.0f); pg_pickup(pos, 20, 4, vx, vy); }          /* dimes */
    ENLOG(330, 1, "ffenemy: not done: the Platinum Penny unlock and the screen shake of the platinum poop");
}
static void fgd_petrified(fg_t *g) {                                    /* its gibs: rock particles and the crumble */
    float pos[2] = { g->pos[0], g->pos[1] };
    int n = rint_(3, 5);
    for (int i = 0; i < n; i++) { float vx, vy; en_rand_vec(&vx, &vy, 2.0f); en_spawn(1000, EV_ROCK_PARTICLE, pos[0], pos[1], vx, vy, 0, 196609); }
    en_sound(SOUND_ROCK_CRUMBLE, 1.0f, 1.0f);
}
static void fgd_cursed(fg_t *g) {                                       /* dead/grids/cursedpoop.lua */
    float pos[2] = { g->pos[0], g->pos[1] };
    float chance = frand();
    if (chance < 0.15f) {
        if (chance > 0.075f) pg_pickup(pos, 20, 213, 0, 0);                                       /* Cursed Penny */
        else { int half = frand() > 0.5f; if (half) pg_pickup(pos, 1021, 0, 0, 0); else pg_pickup(pos, 10, 6, 0, 0); }   /* half black heart (FF) / black heart */
    }
}
static void fgd_evil(fg_t *g) {                                         /* guwah/grids/evilpoop.lua */
    float pos[2] = { g->pos[0], g->pos[1] };
    float roll = frand();
    if (roll <= 0.15f) { if (roll <= 0.075f) pg_pickup(pos, 1021, 0, 0, 0); else pg_pickup(pos, 10, 6, 0, 0); }
    ENLOG(331, 1, "ffenemy: not done: the evil poop's darkness aura (it is drawn by the Lua's render callback) and its confusion when thrown");
}
static void fgd_dogdoo(fg_t *g) {
    (void) g;
    ENLOG(332, 1, "ffenemy: not done: the Dog Doo's Glowing Hour Glass rewind (taiga/grids/dogDoo.lua)");
}


/* ======================================================================================================== the fire pot (customgrids.lua:96-104, 427-468, 470-521): GRID_WALL with the blank sprite stageapi/none.anm2 and the effect 1000.1016 on it.
 * Only a player that flies is hurt (p.CanFly), within Size + 24, from room frame 30, and not with Pyromaniac or Hot Bombs. */
static int fg_any_player_item(int id) { unsigned long pl = g_first_player ? g_first_player() : 0; return pl && g_has_item && g_has_item(pl, id, 0); }
static void fgb_fire_spawn(fg_t *g, int restoring) {
    (void) restoring;
    g->fx = en_spawn(1000, 1016, g->pos[0], g->pos[1], 0, 0, 0, 0);
    if (!g->fx) { FFLOG(FFC_UNHANDLED, FFKEY(g->type, g->variant), "fire pot idx %d: the effect 1000.1016 could not be spawned", g->idx); return; }
    g->ref = g->fx; g->anim[0] = 0; fg_play(g, "Idle");
}
static void fgb_fire_upd(fg_t *g) {
    if (!g->fx || !*(const unsigned char *) (g->fx + E_EXISTS)) { g->fx = en_spawn(1000, 1016, g->pos[0], g->pos[1], 0, 0, 0, 0); g->ref = g->fx; if (!g->fx) return; g->anim[0] = 0; fg_play(g, "Idle"); }
    if (fg_finished(g, "Extinguish")) fg_replay(g, "Idle"); else if (fg_finished(g, "Ignite")) fg_replay(g, "Burning");
    unsigned long pl = g_first_player ? g_first_player() : 0;
    int near = pl && vlen(fpos(pl)[0] - g->pos[0], fpos(pl)[1] - g->pos[1]) <= 100.0f && g_fg_rframe >= 30;
    if (near) {
        float size = *(const float *) (pl + 0x344);
        if (vlen(fpos(pl)[0] - g->pos[0], fpos(pl)[1] - g->pos[1]) <= size + 24.0f && owner_flies(pl) && !fg_any_player_item(223) && !fg_any_player_item(256)) en_hit_player(1.0f);
        if (!strcmp(g->anim, "Idle")) { en_sound(FFSND_Lighter, 1.3f, 1.0f); fg_replay(g, "Ignite"); }
    } else if (!strcmp(g->anim, "Burning")) { en_sound(FFSND_WingFlap, 0.5f, 1.0f); fg_replay(g, "Extinguish"); }
}
static void fgb_fire_remove(fg_t *g) { if (g->fx && *(const unsigned char *) (g->fx + E_EXISTS)) en_remove(g->fx); g->fx = 0; }

/* ======================================================================================================== the rubber rock (dead/grids/rubberrock.lua), GRID_ROCK_ALT, intact = State 1
 * Update (:72-87): from room frame 1, the tears and bullets within 28 turn around (once each: data.Hits), and the player within 28 who touches the tile is thrown off at 15.
 * What the Lua does for a rock that is held or thrown (rubberRockHeld / rubberRockProjectile: StageAPI's grid projectile helper) is not in the port: it cannot lift a grid.
 * Not applied: the dungeon variant of the player's bounce (:37-40), the port does not tell the room type. */
static struct { unsigned long e; } g_fghit[64];
static int fgb_hit_has(unsigned long e) { for (int i = 0; i < 64; i++) if (g_fghit[i].e == e) return 1; return 0; }
static void fgb_hit_add(unsigned long e) { for (int i = 0; i < 64; i++) if (!g_fghit[i].e) { g_fghit[i].e = e; return; } }
static void fgb_hit_prune(const float *pos) {
    for (int i = 0; i < 64; i++) {
        unsigned long e = g_fghit[i].e; if (!e) continue;
        if (!*(const unsigned char *) (e + E_EXISTS) || *(const unsigned char *) (e + E_DEAD) || vlen(fpos(e)[0] - pos[0], fpos(e)[1] - pos[1]) > 30.0f) g_fghit[i].e = 0;
    }
}
static void fgb_rubber_spawn(fg_t *g, int restoring) {
    (void) restoring;
    if (g->state == 2) return;
    g->anim[0] = 0; fg_play(g, "Idle");
    unsigned long game = en_game(); int stage = game ? *(const int *) game : 0, stype = game ? *(const int *) (game + 4) : 0;
    const char *skin = 0;
    if (stage == 5 || stage == 6 || ((stage == 3 || stage == 4) && stype == 2) || (stage == 10 && stype == 0)) skin = "gfx/grid/grid_rubber_rock_chap3.png";
    else if (stage == 3 || stage == 4) skin = "gfx/grid/grid_rubber_rock_chap2.png";
    if (skin && g_sheet_l) { g_sheet_l(fg_spr(g), 0, skin); FFLOG(FFC_STATE, FFKEY(g->type, g->variant), "rubber rock idx %d: skin %s (stage %d, type %d)", g->idx, skin, stage, stype); }
    memset(g_fghit, 0, sizeof g_fghit);
}
static void fgb_rubber_upd(fg_t *g) {
    if (g->state != 1 || g_fg_rframe < 1) return;
    unsigned long snap[SNAP]; unsigned n = snapshot(snap); const float *pos = g->pos; int bouncedpl = 0;
    for (unsigned k = 0; k < n; k++) {                                                       /* bounceProjectiles: BULLET | TEAR within 28 */
        unsigned long h = snap[k]; if (!alive(h)) continue;
        int t = *(const int *) (h + E_TYPE); if (t != 2 && t != 9) continue;
        const float *hp = fpos(h); if (vlen(hp[0] - pos[0], hp[1] - pos[1]) > 28.0f || fgb_hit_has(h)) continue;
        float *hv = fvel(h);
        if (fabsf(hp[0] - pos[0]) > fabsf(hp[1] - pos[1])) hv[0] = -hv[0]; else hv[1] = -hv[1];
        en_sound(FFSND_RubberRockBounce, 0.15f + frand() * 0.2f, 1.4f + frand() * 0.3f);
        if (strcmp(g->anim, "Bounce") || !fg_playing(g)) fg_replay(g, "Idle2");
        fgb_hit_add(h);
    }
    fgb_hit_prune(pos);
    unsigned long pl = g_first_player ? g_first_player() : 0;
    if (pl && (strcmp(g->anim, "Bounce") || !fg_playing(g) || g->af > 3)) {                  /* bouncePlayers */
        const float *pp = fpos(pl); float dx = pp[0] - pos[0], dy = pp[1] - pos[1];
        float cx = fminf(fmaxf(pp[0], pos[0] - 20.0f), pos[0] + 20.0f), cy = fminf(fmaxf(pp[1], pos[1] - 20.0f), pos[1] + 20.0f);
        if (vlen(dx, dy) < 28.0f && vlen(pp[0] - cx, pp[1] - cy) < *(const float *) (pl + 0x344) + 2.0f) {
            float *vv = fvel(pl); vresize(&dx, &dy, 15.0f); vv[0] = dx; vv[1] = dy;
            en_sound(FFSND_RubberRockBounce, 0.6f + frand() * 0.1f, 0.9f + frand() * 0.2f); bouncedpl = 1;
        }
    }
    if (bouncedpl) fg_replay(g, "Bounce");
}

/* ======================================================================================================== webs (dead/grids/soottag.lua), GRID_SPIDERWEB: State 0 intact, 1 broken
 * i[0] SpawnedFire, i[1] FadeoutTimer. The soot tag lights from any fire within 50 (mod.FindClosestFire) by setting State 1 itself, spawns fire 1000.7005 (timer 100) and soot 1000.18
 * and, five ticks later, sets off the barrels around it (a TNT grid is Hurt(10): there is none in the port as a grid, the barrels are the NPCs 292.x; all but the Water TNT). */
static int fgb_fire_near(const float *p, float r) {
    unsigned long snap[SNAP]; unsigned n = snapshot(snap);
    for (unsigned k = 0; k < n; k++) {
        unsigned long v = snap[k]; if (!alive(v)) continue; int t = *(const int *) (v + E_TYPE), var = *(const int *) (v + E_VARIANT);
        if (!((t == 33) || (t == 1000 && (var == EV_HOT_BOMB_FIRE || var == 52 || var == 7005)))) continue;
        const float *vp = fpos(v); if (vlen(vp[0] - p[0], vp[1] - p[1]) < r) return 1;
    }
    return 0;
}
static void fgb_soot_spawn(fg_t *g, int restoring) {
    (void) restoring; g->anim[0] = 0; fg_play(g, "Idle");
    if (g->state == 1) { fg_replay(g, "Bombed"); g->pin = 0; g->af = 60; g->i[0] = 1; }
}
static void fgb_soot_upd(fg_t *g) {
    int spawn = 0;
    if (g->state == 0) {
        if (g_fg_rframe > 1 && fgb_fire_near(g->pos, 50.0f)) { spawn = 1; *(int *) (g->grid + FG_OFF_STATE) = 1; g->state = 1; fg_replay(g, "Bombed"); }
    } else if (g->state == 1 && !g->i[0]) { fg_replay(g, "Bombed"); spawn = 1; }
    if (spawn) {
        g_fg_noover++;
        unsigned long f = en_spawn(1000, 7005, g->pos[0], g->pos[1], 0, 0, 0, 0); if (f) en_set_timeout(f, 100);
        unsigned long c = en_spawn(1000, 18, g->pos[0], g->pos[1], 0, 0, 0, 0); if (c) en_scale(c, 0.5f, 0.5f);
        g_fg_noover--; g->i[0] = 1;
    }
    if (g->i[0]) {
        g->i[1]++;
        if (g->i[1] == 5) {
            unsigned long snap[SNAP]; unsigned n = snapshot(snap);
            for (int a = 90; a <= 360; a += 90) {
                float ox, oy; vrot(40.0f, 0, (float) a, &ox, &oy);
                for (unsigned k = 0; k < n; k++) {
                    unsigned long b = snap[k]; if (!alive(b) || *(const int *) (b + E_TYPE) != 292 || *(const int *) (b + E_VARIANT) == G7_TNT_WATER) continue;
                    const float *bp = fpos(b); if (vlen(bp[0] - (g->pos[0] + ox), bp[1] - (g->pos[1] + oy)) >= 10.0f) continue;
                    en_t *bs = en_slot(b); if (bs && bs->state == 0) g7_break(bs, b);
                }
            }
        }
    }
}
/* the linger web and the old soot tag: a player within 24 is slowed (FLAG_SLOW) with a 30 tick cooldown after leaving, flashing grey, with smoke while it moves (:100-148, 152-172).
 * i[0] cooldown (-1: nobody affected) */
static void fgb_linger_spawn(fg_t *g, int restoring) { (void) restoring; g->i[0] = -1; g->anim[0] = 0; fg_play(g, "Idle"); if (g->state == 1) fg_replay(g, "Bombed"); }
static void fgb_linger_upd(fg_t *g) {
    unsigned long pl = g_first_player ? g_first_player() : 0; if (!pl) return;
    const float *pp = fpos(pl);
    if (g->state == 0 && vlen(pp[0] - g->pos[0], pp[1] - g->pos[1]) <= 24.0f && g->i[0] < 0) { g->i[0] = 30; }
    else if (g->state == 0 && vlen(pp[0] - g->pos[0], pp[1] - g->pos[1]) <= 24.0f) g->i[0] = 30;
    if (g->i[0] >= 0) {
        int cd = g->i[0]--; en_flag_set(pl, EF_FLAG_SLOW);
        if (g->age % 4 <= 2) en_paint(pl, 1, 1, 1, 1, 0, 0, 0, 0, 0.16f, 0.16f, 0.16f);
        const float *pv = fvel(pl);
        if (vlen(pv[0], pv[1]) > 0.1f) {
            float rx = (frand() * 2.0f - 1.0f) * 6.0f, ry = (frand() * 2.0f - 1.0f) * 6.0f * 0.666f;
            unsigned long sm = en_spawn(1000, EV_DARK_BALL_SMOKE_PARTICLE, pp[0] + rx, pp[1] + ry, pv[0], pv[1], 0, 0);
            if (sm) { if (g->variant == 1332) en_paint(sm, 1, 1, 1, 0.3f, 0, 0, 0, 0, 1, 1, 1); else en_paint(sm, 0.333f, 0.333f, 0.333f, 0.666f, 0, 0, 0, 0, 0, 0, 0); en_scale(sm, 0.25f * (0.7f + frand() * 0.6f), 0.25f * (0.7f + frand() * 0.6f)); }
        }
        if (cd <= 0) { *(unsigned long long *) (pl + E_FLAGS) &= ~EF_FLAG_SLOW; g->i[0] = -1; }
    }
}
