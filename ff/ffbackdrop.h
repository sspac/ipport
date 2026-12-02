/* ffbackdrop.h - StageAPI RoomGfx renderer for Fiend Folio subthemes.
 * Uses StageAPI's registered persistent effect 1000.12538, original Wall/FloorBackdrop ANM2s,
 * sheet replacement, offsets and render flags. RoomShape is inferred from dimensions and the
 * native path table because this port has no measured Room::GetRoomShape wrapper.
 */
#define FFBD_EFFECT_VARIANT FFG_EFFECT_VARIANT
#define FFBD_MAX_EFFECTS 3
#define FFBD_FN_SET_BACKDROP 0x70dd58
#define FFBD_BACKDROP_OBJECT_OFF 0x2200
typedef struct { int n; const char *v[5]; const char *corner; } ffbd_wallset_t;
typedef struct { int id,nsets,floor_from_walls,nfloors; const ffbd_wallset_t *sets; const char *floors[4],*nfloor,*lfloor; } ffbd_theme_t;
static const ffbd_wallset_t ffbd_smoky[] = {
    {2,{"gfx/backdrop/smoky_1_1.png","gfx/backdrop/smoky_1_2.png"},"gfx/backdrop/smoky_corner1.png"},
    {2,{"gfx/backdrop/smoky_2_1.png","gfx/backdrop/smoky_2_2.png"},"gfx/backdrop/smoky_corner2.png"}
};
static const ffbd_wallset_t ffbd_pipes[] = {{2,{"gfx/backdrop/pipes_1.png","gfx/backdrop/pipes_2_gunk.png"},"gfx/backdrop/pipes_corner.png"}};
static const ffbd_wallset_t ffbd_honey[] = {{2,{"gfx/backdrop/honeyedcellar_1.png","gfx/backdrop/honeyedcellar_2_hives.png"},"gfx/backdrop/honeyedcellar_corner.png"}};
static const ffbd_wallset_t ffbd_eyeball[] = {{2,{"gfx/backdrop/eyeballutero_1.png","gfx/backdrop/eyeballutero_2.png"},0}};
static const ffbd_wallset_t ffbd_primitive[] = {{3,{"gfx/backdrop/primitive_cavern_blank.png","gfx/backdrop/primitive_cavern_fossils.png","gfx/backdrop/primitive_cavern_paintings.png"},"gfx/backdrop/primitive_cavern_corner.png"}};
static const ffbd_wallset_t ffbd_challenge[] = {{1,{"gfx/backdrop/challengedefault.png"},0}};
static const ffbd_wallset_t ffbd_trash[] = {{2,{"gfx/backdrop/trash_dank_depths_normal.png","gfx/backdrop/trash_dank_depths_alt.png"},"gfx/backdrop/trash_dank_depths_corner.png"}};
static const ffbd_wallset_t ffbd_morbus[] = {{3,{"gfx/backdrop/morbus/main_1.png","gfx/backdrop/morbus/main_2.png","gfx/backdrop/morbus/main_3.png"},"gfx/backdrop/morbus/main_corner.png"}};
static const ffbd_wallset_t ffbd_risk[] = {{3,{"gfx/backdrop/risksreward_1.png","gfx/backdrop/risksreward_2.png","gfx/backdrop/risksreward_3.png"},"gfx/backdrop/risksreward_corner.png"}};
static const ffbd_wallset_t ffbd_ash[] = {{4,{"gfx/backdrop/irradiatedashpit/noash/irradiated_ashpit_1.png","gfx/backdrop/irradiatedashpit/noash/irradiated_ashpit_2.png","gfx/backdrop/irradiatedashpit/noash/irradiated_ashpit_3.png","gfx/backdrop/irradiatedashpit/noash/irradiated_ashpit_4.png"},"gfx/backdrop/irradiatedashpit/noash/irradiated_ashpit_corner.png"}};
static const ffbd_wallset_t ffbd_sheol[] = {{2,{"gfx/backdrop/surrealsheol/surreal_sheol1.png","gfx/backdrop/surrealsheol/surreal_sheol2.png"},"gfx/backdrop/surrealsheol/surreal_sheol_corner.png"}};
static const ffbd_wallset_t ffbd_madomme[] = {{4,{"gfx/backdrop/madomme/checkers_1.png","gfx/backdrop/madomme/checkers_2.png","gfx/backdrop/madomme/checkers_3.png","gfx/backdrop/madomme/checkers_4.png"},"gfx/backdrop/madomme/corner.png"}};
static const ffbd_theme_t g_ffbd_theme_tab[] = {
    {2,2,0,0,ffbd_smoky,{0},"gfx/backdrop/smoky_nfloor.png","gfx/backdrop/smoky_lfloor.png"},
    {3,1,1,0,ffbd_pipes,{0},"gfx/backdrop/pipes_nfloor.png","gfx/backdrop/pipes_lfloor.png"},
    {4,1,1,0,ffbd_honey,{0},0,0}, {5,1,1,0,ffbd_eyeball,{0},0,0},
    {6,1,1,0,ffbd_primitive,{0},"gfx/backdrop/primitive_cavern_nroom.png","gfx/backdrop/primitive_cavern_lroom.png"},
    {7,1,1,0,ffbd_challenge,{0},0,0}, {8,1,1,0,ffbd_trash,{0},0,0},
    {10,1,1,0,ffbd_morbus,{0},"gfx/backdrop/morbus/main_nfloor.png","gfx/backdrop/morbus/main_lfloor.png"},
    {12,1,1,0,ffbd_risk,{0},0,0},
    {13,1,0,2,ffbd_ash,{"gfx/backdrop/irradiatedashpit/noash/irradiated_ashpit_1.png","gfx/backdrop/irradiatedashpit/noash/irradiated_ashpit_4.png"},"gfx/backdrop/irradiatedashpit/noash/irradiated_ashpit_nfloor.png","gfx/backdrop/irradiatedashpit/noash/irradiated_ashpit_lfloor.png"},
    {14,1,1,0,ffbd_sheol,{0},0,0},
    {15,1,0,4,ffbd_madomme,{"gfx/backdrop/madomme/checkers_1.png","gfx/backdrop/madomme/checkers_2.png","gfx/backdrop/madomme/checkers_3.png","gfx/backdrop/madomme/checkers_4.png"},"gfx/backdrop/madomme/nfloor.png","gfx/backdrop/madomme/lfloor.png"}
};
#define FFBD_NTHEME ((int)(sizeof g_ffbd_theme_tab/sizeof g_ffbd_theme_tab[0]))
static unsigned long g_ffbd_desc;
static int g_ffbd_active;
static unsigned long g_ffbd_effects[FFBD_MAX_EFFECTS];
static unsigned ffbd_hash(unsigned long x){x^=x>>16;x*=0x7feb352du;x^=x>>15;x*=0x846ca68bu;x^=x>>16;return(unsigned)x;}
static const ffbd_theme_t *ffbd_theme(int id){for(int i=0;i<FFBD_NTHEME;i++)if(g_ffbd_theme_tab[i].id==id)return&g_ffbd_theme_tab[i];return 0;}
static void ffbd_room_reset(void){g_ffbd_desc=0;g_ffbd_active=0;memset(g_ffbd_effects,0,sizeof g_ffbd_effects);}
static int ffbd_line_open(unsigned long room,int w,int h,int row) {
    int n=0,open=0;if(row){int y=h/2;for(int x=1;x<w-1;x++){n++;if(*fg_pathp(room,x+y*w)<=900)open++;}}
    else{int x=w/2;for(int y=1;y<h-1;y++){n++;if(*fg_pathp(room,x+y*w)<=900)open++;}}return n?open*100/n:0;
}
static int ffbd_open(unsigned long room,int w,int c,int r) {
    int h=*(const int *)(room+FG_ROOM_H),open=0,total=0;
    for(int dy=-1;dy<=1;dy++)for(int dx=-1;dx<=1;dx++){int x=c+dx,y=r+dy;if(x<0||y<0||x>=w||y>=h)continue;total++;if(*fg_pathp(room,x+y*w)<=900)open++;}
    return total>0&&open*2>=total;
}
/* The port exposes grid/path data but no measured Room::GetRoomShape wrapper. Narrow forms use
   the same grid dimensions as their full-size counterparts, so classify their center corridor. */
static const char *ffbd_shape(unsigned long room,int w,int h) {
    if(w==15&&h==9){int r=ffbd_line_open(room,w,h,1),c=ffbd_line_open(room,w,h,0);if(r>=70&&c<70)return"IH";if(c>=70&&r<70)return"IV";return"1x1";}
    if(w==15&&h==15){int r=ffbd_line_open(room,w,h,1),c=ffbd_line_open(room,w,h,0);if(c>=70&&r<65)return"IIV";return"1x2";}
    if(w==27&&h==9){int r=ffbd_line_open(room,w,h,1),c=ffbd_line_open(room,w,h,0);if(r>=70&&c<65)return"IIH";return"2x1";}
    if(w==27&&h==15){int tl=ffbd_open(room,w,7,4),tr=ffbd_open(room,w,20,4),bl=ffbd_open(room,w,7,11),br=ffbd_open(room,w,20,11);
        if(tl&&tr&&bl&&br)return"2x2";if(!tl&&tr&&bl&&br)return"LTL";if(tl&&!tr&&bl&&br)return"LTR";if(tl&&tr&&!bl&&br)return"LBL";if(tl&&tr&&bl&&!br)return"LBR";}
    return 0;
}
static int ffbd_wall_layers(const char*s){if(!strcmp(s,"1x1"))return 44;if(!strcmp(s,"1x2"))return 58;if(!strcmp(s,"2x1")||!strcmp(s,"2x2")||s[0]=='L')return 63;if(!strcmp(s,"IH"))return 36;if(!strcmp(s,"IV"))return 28;if(!strcmp(s,"IIV"))return 42;if(!strcmp(s,"IIH"))return 62;return 0;}
static int ffbd_extra_layers(const char*s){return!strcmp(s,"2x1")?7:!strcmp(s,"2x2")?21:s[0]=='L'?19:0;}
static int ffbd_floor_layers(const char*s){if(!strcmp(s,"1x1"))return 4;if(!strcmp(s,"1x2")||!strcmp(s,"2x1"))return 8;if(!strcmp(s,"2x2"))return 16;return 0;}
static unsigned long ffbd_spawn(int mode,const char*shape,const ffbd_theme_t*theme,const ffbd_wallset_t*set,unsigned long seed) {
    const char*anm2=mode==2?"stageapi/FloorBackdrop.anm2":"stageapi/WallBackdrop.anm2";unsigned long ent=en_spawn(1000,FFBD_EFFECT_VARIANT,0,0,0,0,0,0);
    if(!ent||!g_load||!g_sheet_batch||!g_play){FFLOG(FFC_ASSET_MISSING,FFKEY(150,1000),"RoomGfx backdrop effect or sprite wrapper unavailable (mode %d)",mode);return 0;}
    void*spr=(void*)(ent+E_SPRITE);g_load(spr,anm2);if(!*((const unsigned char*)spr+0x149)){FFLOG(FFC_ASSET_MISSING,FFKEY(150,1000),"RoomGfx Sprite::Load('%s') left loaded flag at 0",anm2);en_remove(ent);return 0;}
    static char extra_name[8];const char*anim=shape;if(mode==3){snprintf(extra_name,sizeof extra_name,"%sX",shape);anim=extra_name;}
    int layers[64],n=0,limit=mode==2?ffbd_floor_layers(shape):mode==1?ffbd_wall_layers(shape):ffbd_extra_layers(shape);const char*paths[64];
    if(mode!=2&&shape[0]=='L'&&set->corner){layers[n]=0;paths[n++]=set->corner;}
    if(mode==1||mode==3)for(int i=0;i<limit&&n<64;i++){layers[n]=i+1;paths[n++]=set->v[ffbd_hash(seed+(unsigned long)i*0x9e3779b9u)%set->n];}
    if(mode==2){const char*const*fl=theme->floors;int nf=theme->nfloors;if(!nf&&theme->floor_from_walls){fl=set->v;nf=set->n;}
        for(int i=0;i<limit&&i<16&&nf;i++){layers[n]=i;paths[n++]=fl[ffbd_hash(seed+(unsigned long)i*0x9e3779b9u)%nf];}
        if(shape[0]=='I'&&theme->nfloor){layers[n]=18;paths[n++]=theme->nfloor;layers[n]=19;paths[n++]=theme->nfloor;}
        if(shape[0]=='L'&&theme->lfloor){layers[n]=16;paths[n++]=theme->lfloor;layers[n]=17;paths[n++]=theme->lfloor;}}
    if(n)g_sheet_batch(spr,layers,paths,n);else{en_remove(ent);return 0;}g_play(spr,anim,1);
    float x=60.0f,y=140.0f;if(mode!=2){x-=80.0f;y-=80.0f;}float*off=(float*)(ent+OFF_ENT_SPRITEOFFSET);off[0]=x*26.0f/40.0f;off[1]=y*26.0f/40.0f;
    en_flag_set(ent,mode==2?EF_FLAG_RENDER_FLOOR:EF_FLAG_RENDER_WALL);return ent;
}
static int ffbd_native_backdrop(unsigned long room,int id) {
    if(!room||!g_base)return 0;typedef void(*fn_set_backdrop_type)(void*,int,int);fn_set_backdrop_type set=(fn_set_backdrop_type)(g_base+FFBD_FN_SET_BACKDROP);
    set((void*)(room+FFBD_BACKDROP_OBJECT_OFF),id,1);return 1;
}
static int ffbd_apply(int id) {
    unsigned long room=fg_room();int w,h;if(!room||!fg_dims(room,&w,&h))return 0;unsigned long desc=fg_desc_of(room);if(desc==g_ffbd_desc&&g_ffbd_active==id)return 1;
    g_ffbd_desc=desc;g_ffbd_active=id;memset(g_ffbd_effects,0,sizeof g_ffbd_effects);
    if(id==11){if(!ffbd_native_backdrop(room,41)){FFLOG(FFC_ROOM,FFKEY(150,1000),"Mausoleum B native backdrop setter is unavailable");return 0;}return 1;}
    const char*shape=ffbd_shape(room,w,h);const ffbd_theme_t*t=ffbd_theme(id);if(!shape||!t){FFLOG(FFC_ROOM,FFKEY(150,1000),"RoomGfx subtype %d keeps existing backdrop for unsupported geometry %dx%d",id,w,h);return 0;}
    unsigned long seed=desc^(unsigned long)id*0x9e3779b9u;const ffbd_wallset_t*set=&t->sets[ffbd_hash(seed)%t->nsets];int n=0;
    g_ffbd_effects[n++]=ffbd_spawn(1,shape,t,set,seed);if(ffbd_extra_layers(shape))g_ffbd_effects[n++]=ffbd_spawn(3,shape,t,set,seed^0x85ebca6bu);g_ffbd_effects[n++]=ffbd_spawn(2,shape,t,set,seed^0xc2b2ae35u);return 1;
}
