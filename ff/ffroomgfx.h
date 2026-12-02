/* ffroomgfx.h - Fiend Folio room marker (150.1000): native GridGfx and StageAPI-style RoomGfx.
 * C72 stays separate from C68-C71. Theme selection persists by room descriptor so both grids and
 * backdrop effects can be recreated when the engine restores a room. The visual maps below follow
 * Fiend Folio main.lua and StageAPI gridgfx.lua; limitations are documented in LEEME.md.
 */
#define FFG_MAX_THEME 55
#define FFG_EFFECT_VARIANT 12538
#define FFG_GT_DOOR 16

typedef struct {
    int id, pit_extra, alt_extra, alt_count, decoration_count;
    int native_backdrop;
    const char *rocks, *crawl_tiles, *pit, *alt_pit[2], *bridge, *spikes, *door;
    const char *decoration_png, *decoration_anm2, *crawl_rocktop;
} ffg_theme_t;

static const ffg_theme_t g_ffg_theme_tab[] = {
    { .id=1, .rocks="gfx/grid/rocks_dankdepths.png", .pit="gfx/grid/grid_dankdepths_pit_large_water.png", .pit_extra=1 },
    { .id=2, .rocks="gfx/grid/smoky_rocks.png", .pit="gfx/grid/pit_smoky.png", .door="gfx/grid/smoky_door.png" },
    { .id=3, .rocks="gfx/grid/rocks_pipes.png", .pit="gfx/grid/grid_pipe_pit_filled.png", .pit_extra=1, .spikes="gfx/grid/pipes_spikes.png", .door="gfx/grid/pipes_door.png" },
    { .id=4, .rocks="gfx/grid/rocks_honeyedcellar.png", .pit="gfx/grid/pit_cellar.png" },
    { .id=5, .rocks="gfx/grid/rocks_utero.png", .pit="gfx/grid/grid_utero_pit_large.png", .pit_extra=1, .alt_pit={"gfx/grid/grid_uteroblood_pit_large.png","gfx/grid/grid_uteroacid_pit_large.png"}, .alt_extra=1, .alt_count=2 },
    { .id=6, .rocks="gfx/grid/rocks_primitive.png", .pit="gfx/grid/grid_primitive_pit.png", .alt_pit={"gfx/grid/grid_primordial_pit.png",0}, .alt_count=1 },
    { .id=7, .rocks="gfx/grid/rock_challenge_placeholderrecolor.png", .pit="gfx/grid/grid_ambush_pit.png", .spikes="gfx/grid/pipes_spikes.png" },
    { .id=8, .rocks="gfx/grid/rocks_trash.png", .pit="gfx/grid/grid_dankdepths_pit_large_water.png", .pit_extra=1 },
    { .id=9, .rocks="gfx/grid/rocks_peepee.png" },
    { .id=10, .rocks="gfx/grid/morbus/morbus_rocks.png", .pit="gfx/grid/morbus/morbus_pit.png", .door="gfx/grid/morbus/morbus_door.png", .decoration_png="gfx/grid/morbus/morbus_props.png", .decoration_anm2="gfx/grid/morbus/morbus_props.anm2", .decoration_count=40 },
    { .id=11, .rocks="gfx/grid/rocks_mausoleumb.png", .pit="gfx/grid/grid_pit_mausoleumb_large.png", .pit_extra=1, .native_backdrop=41 },
    { .id=12, .rocks="gfx/grid/rocks_psionic.png", .pit="gfx/grid/grid_sheol_pit.png", .bridge="gfx/grid/rocks_psionic.png" },
    { .id=13, .rocks="gfx/grid/rocks_ashpit_irradiated.png", .pit="gfx/grid/grid_pit_ashpit_irradiated.png" },
    { .id=14, .rocks="gfx/grid/rocks_sheol_surreal.png", .pit="gfx/grid/grid_sheol_pit.png" },
    { .id=15 }, /* Madomme has a RoomGfx backdrop but no GridGfx. */
    { .id=50, .rocks="gfx/grid/rocks_crawlspace_luscious.png", .crawl_tiles="gfx/grid/tiles_itemdungeon_luscious.png", .crawl_rocktop="gfx/grid/rocktop grids/rocktop_luscious.png" },
    { .id=51, .rocks="gfx/grid/rocks_crawlspace_ossuary.png", .crawl_tiles="gfx/grid/tiles_itemdungeon_ossuary.png", .crawl_rocktop="gfx/grid/rocktop grids/rocktop_ossuary.png" },
    { .id=52, .rocks="gfx/grid/rocks_crawlspace.png", .crawl_tiles="gfx/grid/tiles_itemdungeon_pipes.png", .crawl_rocktop="gfx/grid/rocktop grids/rocktop_default.png" },
    { .id=53, .rocks="gfx/grid/rocks_crawlspace.png", .crawl_tiles="gfx/grid/tiles_itemdungeon_creature.png", .crawl_rocktop="gfx/grid/rocktop grids/rocktop_default.png" },
    { .id=54, .rocks="gfx/grid/rocks_crawlspace_fortress.png", .crawl_tiles="gfx/grid/tiles_itemdungeon_fortress.png", .crawl_rocktop="gfx/grid/rocktop grids/rocktop_fortress.png" },
    { .id=55, .rocks="gfx/grid/rocks_crawlspace_insulation.png", .crawl_tiles="gfx/grid/tiles_itemdungeon_insulation.png", .crawl_rocktop="gfx/grid/rocktop grids/rocktop_insulation.png" },
};
#define FFG_NTHEME ((int) (sizeof g_ffg_theme_tab / sizeof g_ffg_theme_tab[0]))
#define FFG_ROOM_THEMES 256
static int g_ffg_active, g_ffg_delay, g_ffg_stage = -2147483647;
static unsigned long g_ffg_desc;
typedef struct { unsigned long desc; int id; } ffg_room_theme_t;
static ffg_room_theme_t g_ffg_room_themes[FFG_ROOM_THEMES];
static unsigned g_ffg_room_next;
typedef struct { unsigned long desc, grid, sprite, rocktop; int theme, type, variant, state, pit_done, pit_frame, rocks_done, tiles_done, misc_done; } ffg_cell_t;
static ffg_cell_t g_ffg_cells[FG_MAXC];

static int ffbd_apply(int id);
static void ffbd_room_reset(void);
static void fg_gridgfx_tick(void);
static const ffg_theme_t *ffg_theme(int id) {
    for (int i=0;i<FFG_NTHEME;i++) if (g_ffg_theme_tab[i].id==id) return &g_ffg_theme_tab[i];
    return 0;
}
static unsigned ffg_hash(unsigned long x) { x^=x>>16; x*=0x7feb352du; x^=x>>15; x*=0x846ca68bu; x^=x>>16; return (unsigned)x; }
static void ffg_cell_release(ffg_cell_t *c) { if (c->rocktop && en_remove) en_remove(c->rocktop); memset(c,0,sizeof *c); c->pit_frame=-1; }
static void ffg_cells_clear(void) { for (int i=0;i<FG_MAXC;i++) ffg_cell_release(&g_ffg_cells[i]); }
static void ffg_room_themes_clear(void) { memset(g_ffg_room_themes,0,sizeof g_ffg_room_themes); g_ffg_room_next=0; }
static void ffg_stage_sync(void) {
    unsigned long gm=en_game(); int stage=gm?*(const int *)gm*16+*(const int *)(gm+4):-2;
    if(stage!=g_ffg_stage){g_ffg_stage=stage;ffg_room_themes_clear();g_ffg_active=0;g_ffg_delay=0;g_ffg_desc=0;ffg_cells_clear();ffbd_room_reset();}
}
static void ffg_room_theme_set(unsigned long desc,int id) {
    if(!desc)return;
    for(int i=0;i<FFG_ROOM_THEMES;i++)if(g_ffg_room_themes[i].desc==desc){g_ffg_room_themes[i].id=id;return;}
    unsigned i=g_ffg_room_next++%FFG_ROOM_THEMES;g_ffg_room_themes[i].desc=desc;g_ffg_room_themes[i].id=id;
}
static int ffg_room_theme_get(unsigned long desc) {
    if(!desc)return 0;for(int i=0;i<FFG_ROOM_THEMES;i++)if(g_ffg_room_themes[i].desc==desc)return g_ffg_room_themes[i].id;return 0;
}
static void fg_gridgfx_reset(void) { g_ffg_active=0;g_ffg_delay=0;g_ffg_desc=0;ffg_cells_clear();ffbd_room_reset(); }
static void fg_gridgfx_select(int id) {
    const ffg_theme_t *t=ffg_theme(id);unsigned long room=fg_room();if(!t||!room)return;ffg_stage_sync();
    unsigned long desc=fg_desc_of(room);
    if(g_ffg_desc!=desc||g_ffg_active!=id){ffg_cells_clear();if(g_ffg_desc!=desc)ffbd_room_reset();}
    g_ffg_desc=desc;g_ffg_active=id;g_ffg_delay=0;ffg_room_theme_set(desc,id);
    FFLOG(FFC_ROOM,FFKEY(150,1000),"RoomGfx marker subtype %d saved for descriptor %lx",id,desc);
    ffbd_apply(id);fg_gridgfx_tick();
}
static int ffg_rock_type(int type) {
    return type==GT_ROCK||type==GT_ROCKB||type==GT_ROCKT||type==GT_ROCK_BOMB||type==GT_ROCK_ALT||type==GT_ROCK_SS||type==GT_PILLAR||type==GT_ROCK_SPIKED||type==GT_ROCK_ALT2||type==GT_ROCK_GOLD;
}
static int ffg_crawl_anm_rock_type(int type) {
    return type==GT_ROCK||type==GT_ROCK_ALT||type==GT_ROCK_BOMB||type==GT_ROCKT||type==GT_ROCK_SS||type==GT_ROCK_SPIKED||type==GT_ROCK_GOLD||type==GT_PILLAR||type==GT_ROCK_ALT2;
}
static int ffg_rocktop_type(int type) {
    return type==GT_ROCK||type==GT_ROCK_ALT||type==GT_ROCK_BOMB||type==GT_ROCKT||type==GT_ROCK_SS||type==GT_ROCK_SPIKED||type==GT_ROCK_GOLD||type==GT_ROCK_ALT2;
}
static int ffg_keyblock(unsigned long room,int idx,unsigned long grid) {
    fgs_t *e=fg_entry(room,idx,grid);int chain=0;if(!e)return 0;const fgk_t *k=fg_kind(e->kid);return k&&fgb_col(k->sp_var,&chain)>=0;
}
static int ffg_rubberrock(unsigned long room,int idx,unsigned long grid) {
    fgs_t *e=fg_entry(room,idx,grid);if(!e)return 0;const fgk_t *k=fg_kind(e->kid);if(!k)return 0;
    return (k->name&&strstr(k->name,"RubberRock"))||(k->lua&&(strstr(k->lua,"rubberrock")||strstr(k->lua,"RubberRock")));
}
static int ffg_custom_blocks(unsigned long room,int idx,unsigned long grid) {
    fgs_t *e=fg_entry(room,idx,grid);if(!e)return 0;const fgk_t *k=fg_kind(e->kid);return k&&!(k->flags&FGF_NOSPRITE);
}
static void ffg_sheet_multi(void *spr,const int *layers,const char *const *paths,int n) {
    if(!spr||n<=0)return;if(g_sheet_batch){g_sheet_batch(spr,layers,paths,n);return;}if(g_sheet_l)for(int i=0;i<n;i++)g_sheet_l(spr,layers[i],paths[i]);
}
static int ffg_adj_pit(unsigned long room,int idx,int w,int h,int dx,int dy) {
    int x=idx%w+dx,y=idx/w+dy;if(x<0||y<0||x>=w||y>=h)return 0;unsigned long g=fg_at(room,x+y*w);return g&&fg_gtype(g)==GT_PIT;
}
static int ffg_pit_frame(int L,int R,int U,int D,int UL,int DL,int UR,int DR,int extra) {
    int F=(L?1:0)|(U?2:0)|(R?4:0)|(D?8:0);
    if(U&&L&&!UL&&!R&&!D)F=17;if(U&&R&&!UR&&!L&&!D)F=18;if(L&&D&&!DL&&!U&&!R)F=19;if(R&&D&&!DR&&!L&&!U)F=20;
    if(L&&U&&R&&D&&!UL)F=21;if(L&&U&&R&&D&&!UR)F=22;if(U&&R&&D&&!L&&!UR)F=25;if(L&&U&&D&&!R&&!UL)F=26;
    if(extra){if(U&&L&&D&&UL&&!DL)F=35;if(U&&R&&D&&UR&&!DR)F=36;}
    if(L&&U&&R&&D&&!DL&&!DR)F=24;if(L&&U&&R&&D&&!UR&&!UL)F=23;if(L&&U&&R&&UL&&!UR&&!D)F=27;if(L&&U&&R&&UR&&!UL&&!D)F=28;if(L&&U&&R&&!D&&!UR&&!UL)F=29;
    if(L&&R&&D&&DL&&!U&&!DR)F=30;if(L&&R&&D&&DR&&!U&&!DL)F=31;if(L&&R&&D&&!U&&!DL&&!DR)F=32;
    if(extra){if(U&&R&&D&&!L&&!UR&&!DR)F=33;if(U&&L&&D&&!R&&!UL&&!DL)F=34;
        if(U&&R&&D&&L&&UL&&UR&&DL&&!DR)F=37;if(U&&R&&D&&L&&UL&&UR&&DR&&!DL)F=38;
        if(U&&R&&D&&L&&!UL&&!UR&&!DR&&!DL)F=39;if(U&&R&&D&&L&&DL&&DR&&!UL&&!UR)F=40;
        if(U&&R&&D&&L&&DL&&UR&&!UL&&!DR)F=41;if(U&&R&&D&&L&&UL&&DR&&!DL&&!UR)F=42;
        if(U&&R&&D&&L&&UL&&!DL&&!UR&&!DR)F=43;if(U&&R&&D&&L&&UR&&!UL&&!DL&&!DR)F=44;
        if(U&&R&&D&&L&&DL&&!UL&&!UR&&!DR)F=45;if(U&&R&&D&&L&&DR&&!UL&&!UR&&!DL)F=46;
        if(U&&R&&D&&L&&DL&&DR&&!UL&&!UR)F=47;if(U&&R&&D&&L&&DL&&UL&&!UR&&!DR)F=48;if(U&&R&&D&&L&&DR&&UR&&!UL&&!DL)F=49;}
    return F;
}
static int ffg_room_pit_frame(unsigned long room,int idx,int w,int h,int extra) {
    return ffg_pit_frame(ffg_adj_pit(room,idx,w,h,-1,0),ffg_adj_pit(room,idx,w,h,1,0),ffg_adj_pit(room,idx,w,h,0,-1),ffg_adj_pit(room,idx,w,h,0,1),ffg_adj_pit(room,idx,w,h,-1,-1),ffg_adj_pit(room,idx,w,h,-1,1),ffg_adj_pit(room,idx,w,h,1,-1),ffg_adj_pit(room,idx,w,h,1,1),extra);
}
static int ffg_old_frame(unsigned long spr) {
    float f=*(const float *)(spr+0x50);if(f<0.0f||f>49.0f)return 0;return (int)f;
}
static void ffg_apply_pit(unsigned long grid,unsigned long spr,ffg_cell_t *c,const ffg_theme_t *t) {
    const char *bridge=t->bridge?t->bridge:t->rocks;if(c->pit_done||(!t->pit&&!bridge)||!g_load||!g_setframe)return;int old=ffg_old_frame(spr);
    if(t->pit){g_load((void *)spr,"stageapi/pit.anm2");if(!*((const unsigned char *)spr+0x149))return;}
    int layers[2],n=0;const char *paths[2];if(t->pit){layers[n]=0;paths[n++]=t->pit;}if(bridge){layers[n]=1;paths[n++]=bridge;}ffg_sheet_multi((void *)spr,layers,paths,n);
    if(t->pit){g_setframe((void *)spr,"pit",old);c->pit_frame=old;}c->pit_done=1;(void)grid;
}
static void ffg_update_pit_frames(unsigned long room,int w,int h,const ffg_theme_t *t) {
    if(!t->pit||!t->pit_extra||!g_setframe)return;
    for(int i=0;i<w*h;i++){unsigned long grid=fg_at(room,i);if(!grid||fg_gtype(grid)!=GT_PIT)continue;ffg_cell_t *c=&g_ffg_cells[i];if(!c->pit_done)continue;
        unsigned long spr=grid+FG_OFF_SPR;int old=ffg_old_frame(spr),next=ffg_room_pit_frame(room,i,w,h,1);
        if(next!=c->pit_frame&&!((old==0&&next==16)||(old==16&&next==0))){g_setframe((void *)spr,"pit",next);c->pit_frame=next;}
    }
}
static void ffg_apply_crawl_rock(unsigned long grid,unsigned long spr,int type,int variant,int state,const ffg_theme_t *t) {
    if(!g_load||!g_setframe||!t->rocks)return;g_load((void *)spr,"gfx/grid/grid_rock_crawlspace.anm2");if(!*((const unsigned char *)spr+0x149))return;
    if(g_sheet_l)g_sheet_l((void *)spr,0,t->rocks);const char *anim="normal";int frame=variant;
    if(type==GT_ROCK_BOMB){anim="bombrock";frame=0;}else if(type==GT_ROCKT){anim="tinted";frame=0;}else if(type==GT_ROCK_SS){anim="superspecial";frame=0;}
    else if(type==GT_ROCK_ALT)anim="alt";else if(type==GT_ROCK_SPIKED)anim=state==4?"spiked_retracted":"spiked";
    else if(type==GT_ROCK_GOLD)anim="foolsgold";else if(type==GT_PILLAR)anim="pillar";else if(type==GT_ROCK_ALT2){anim="alt2";frame=0;}
    else if(variant>=1000)anim="big";
    g_setframe((void *)spr,anim,frame);(void)grid;
}
static unsigned long ffg_spawn_rocktop(int idx,int w,const ffg_theme_t *t) {
    if(!t->crawl_rocktop||!en_spawn||!g_load||!g_sheet_l||!g_play)return 0;float x,y;fg_xy_idx(w,idx,&x,&y);
    unsigned long e=en_spawn(1000,FFG_EFFECT_VARIANT,x,y-80.0f,0,0,0,0);if(!e)return 0;void *spr=(void *)(e+E_SPRITE);
    g_load(spr,"grid/rocktop grids/rocktop_crawlspace.anm2");if(!*((const unsigned char *)spr+0x149)){en_remove(e);return 0;}
    g_sheet_l(spr,0,t->crawl_rocktop);g_play(spr,"Idle",1);float *off=(float *)(e+OFF_ENT_SPRITEOFFSET);off[0]=0.0f;off[1]=26.0f;return e;
}
static void ffg_crawl_rocktop_tick(unsigned long room,int idx,int w,const ffg_theme_t *t,ffg_cell_t *c,unsigned long grid,int type) {
    int eligible=(g_ffg_active>=50&&g_ffg_active<=55&&ffg_rocktop_type(type)&&!ffg_rubberrock(room,idx,grid)&&idx>=w);
    unsigned long above=eligible?fg_at(room,idx-w):0;eligible=eligible&&above&&fg_gtype(above)==GT_GRAVITY;
    if(!eligible){if(c->rocktop&&en_remove)en_remove(c->rocktop);c->rocktop=0;return;}
    if(!c->rocktop)c->rocktop=ffg_spawn_rocktop(idx,w,t);
}
static void fg_gridgfx_tick(void) {
    unsigned long room=fg_room();int w,h;if(!room||!fg_dims(room,&w,&h)){fg_gridgfx_reset();return;}ffg_stage_sync();unsigned long desc=fg_desc_of(room);
    if(desc!=g_ffg_desc){g_ffg_desc=desc;g_ffg_active=ffg_room_theme_get(desc);g_ffg_delay=0;ffg_cells_clear();ffbd_room_reset();if(g_ffg_active){FFLOG(FFC_ROOM,FFKEY(150,1000),"RoomGfx reentry restored subtype %d for descriptor %lx",g_ffg_active,desc);ffbd_apply(g_ffg_active);}}
    if(!g_ffg_active||g_ffg_delay>0){if(g_ffg_delay>0)g_ffg_delay--;return;}const ffg_theme_t *t=ffg_theme(g_ffg_active);if(!t)return;
    for(int idx=0;idx<w*h;idx++){unsigned long grid=fg_at(room,idx);ffg_cell_t *c=&g_ffg_cells[idx];if(!grid){ffg_cell_release(c);continue;}
        int type=fg_gtype(grid),variant=*(const int *)(grid+FG_OFF_VAR),state=fg_gstate(grid);unsigned long spr=grid+FG_OFF_SPR;
        if(c->grid!=grid||c->sprite!=spr||c->theme!=g_ffg_active||c->type!=type){ffg_cell_release(c);c->grid=grid;c->sprite=spr;c->theme=g_ffg_active;c->type=type;c->pit_frame=-1;}
        if(c->variant!=variant||c->state!=state){c->variant=variant;c->state=state;c->rocks_done=0;c->tiles_done=0;c->misc_done=0;if(type!=GT_PIT){c->pit_done=0;c->pit_frame=-1;}}
        if(!*((const unsigned char *)spr+0x149))continue;
        int blocked=ffg_custom_blocks(room,idx,grid);
        if(!blocked&&!c->rocks_done&&ffg_rock_type(type)){c->rocks_done=1;
            if(t->rocks){int layers[5]={0,1,2,3,4};const char *paths[5]={t->rocks,t->rocks,t->rocks,t->rocks,t->rocks};ffg_sheet_multi((void *)spr,layers,paths,5);
                if(g_ffg_active>=50&&g_ffg_active<=55&&ffg_crawl_anm_rock_type(type)&&!ffg_rubberrock(room,idx,grid))ffg_apply_crawl_rock(grid,spr,type,variant,state,t);}}
        if(!blocked&&!c->tiles_done&&t->crawl_tiles&&(type==GT_WALL||type==GT_DECORATION||type==GT_GRAVITY)){c->tiles_done=1;if(!(type==GT_WALL&&ffg_keyblock(room,idx,grid))&&g_sheet_l)g_sheet_l((void *)spr,0,t->crawl_tiles);}
        if(!blocked&&type==GT_PIT&&!c->pit_done)ffg_apply_pit(grid,spr,c,t);
        if(!blocked&&!c->misc_done){c->misc_done=1;
            if(t->spikes&&(type==GT_SPIKES||type==GT_SPIKES_ONOFF)&&g_sheet_l)g_sheet_l((void *)spr,0,t->spikes);
            if(t->door&&type==FFG_GT_DOOR){int layers[6]={0,1,2,3,4,5};const char *paths[6]={t->door,t->door,t->door,t->door,t->door,t->door};ffg_sheet_multi((void *)spr,layers,paths,6);}
            if(t->decoration_anm2&&type==GT_DECORATION&&g_load_deferred&&g_setframe){g_load_deferred((void *)spr,t->decoration_anm2);if(*((const unsigned char *)spr+0x149)&&g_sheet_l){g_sheet_l((void *)spr,0,t->decoration_png);char anim[16];unsigned prop=(ffg_hash(desc^(unsigned long)idx*0x9e3779b9u)%t->decoration_count)+1;snprintf(anim,sizeof anim,"Prop%02u",prop);g_setframe((void *)spr,anim,0);}}
        }
        if(!blocked&&g_ffg_active>=50&&g_ffg_active<=55)ffg_crawl_rocktop_tick(room,idx,w,t,c,grid,type);
    }
    ffg_update_pit_frames(room,w,h,t);
}

/* StageAPI effect renderer for backdrops: see ffbackdrop.h. */
#include "ffbackdrop.h"

/* Entity 150.1000 is FF's room marker. The current Room descriptor scopes the subtype. */
static void ai_ffroomgfx(en_t *s,unsigned long e) {
    if(!ffg_theme(s->sub))return;if(!s->init){s->init=1;fg_gridgfx_select(s->sub);ffbd_apply(s->sub);}en_remove(e);
}
static const enemy_t g_tab_roomgfx[]={{150,1000,ai_ffroomgfx,0,0,0,0,0}};
#define N_TAB_ROOMGFX ((int)(sizeof g_tab_roomgfx/sizeof g_tab_roomgfx[0]))
