/* Written by tools/ff_sounds.py - do not edit by hand. FFSND_<key> = the id to give ffsound_play; a sound with several parts (7 samples each) has FFSND_<key>_PARTS = n and the parts are consecutive ids. */
#define FF_NSOUNDS_EXTRA 106
#define FFSND_AmethystBreak 842
#define FFSND_Anvil 843
#define FFSND_BadToTheBone 844
#define FFSND_BaloonShort 845
#define FFSND_BeeBuzz 846
#define FFSND_BeeBuzzDown 847
#define FFSND_BeeBuzzPrep 848
#define FFSND_BingBingWahoo 849
#define FFSND_BuddyHolly 850
#define FFSND_BusterBurpSpawn 851
#define FFSND_BusterBurpskyCharge 852
#define FFSND_BusterBurpskyShoot 853
#define FFSND_BusterChargeEnd1 854
#define FFSND_BusterChargeEnd2 855
#define FFSND_BusterChargeLoop 856
#define FFSND_BusterChargeStart 857
#define FFSND_BusterChargeStart2 858
#define FFSND_BusterDeth 859
#define FFSND_BusterDethBeep 860
#define FFSND_BusterEatChew 861
#define FFSND_BusterEatStart 862
#define FFSND_BusterHotShriekScream 863
#define FFSND_BusterHotShriekStart 864
#define FFSND_BusterSnicker 865
#define FFSND_BusterSpitoomAttack 866
#define FFSND_BusterSpitoomCharge 867
#define FFSND_BusterVictory 868
#define FFSND_BusterWalkChewLoop 869
#define FFSND_BusterWhistle 870
#define FFSND_CameraFlash 871
#define FFSND_CardDraw 872
#define FFSND_CardFlip 873
#define FFSND_CardMove 874
#define FFSND_ChipPull 875
#define FFSND_ClapPickup 876
#define FFSND_ClothRip 877
#define FFSND_CobWeb 878
#define FFSND_CobWeb_PARTS 2
#define FFSND_CoughRasp 880
#define FFSND_CritShoot 881
#define FFSND_CursedPennyNegative 882
#define FFSND_DevilDaggerGemCollect 883
#define FFSND_DirePayout 884
#define FFSND_DripSuck 885
#define FFSND_EpicPunch 886
#define FFSND_FiendDies 887
#define FFSND_FiendHeartDrop 888
#define FFSND_FiendHeartPickup 889
#define FFSND_FiendHeartPickupRare 890
#define FFSND_FiendHurt 891
#define FFSND_FiendHurt_PARTS 2
#define FFSND_FireFizzle 893
#define FFSND_FireLight 894
#define FFSND_FireballLand 895
#define FFSND_FireballLaunch 896
#define FFSND_FlashShakeyKidRoar 897
#define FFSND_FlashZap 898
#define FFSND_Foresee 899
#define FFSND_ForeseerClap 900
#define FFSND_FrayedAlert 901
#define FFSND_FriedEnd 902
#define FFSND_FriedLoop 903
#define FFSND_FriedStart 904
#define FFSND_FrogShoot 905
#define FFSND_GodheadTearsCopy 906
#define FFSND_GoldenButtonPress 907
#define FFSND_GolemDoorClose 908
#define FFSND_GravediggerDig 909
#define FFSND_InfinityVoltPlugin 910
#define FFSND_JukeboxRoll 911
#define FFSND_JukeboxRollEnd 912
#define FFSND_LightSwitch 913
#define FFSND_Lighter 914
#define FFSND_MadnessSplash 915
#define FFSND_MeatySquish 916
#define FFSND_MinionSoundscape 917
#define FFSND_MonsterYellFlash 918
#define FFSND_MysteriousStrangerAppears 919
#define FFSND_OrangeJuiceA100Percent 920
#define FFSND_OrangeJuiceChapterStart 921
#define FFSND_Plorp 922
#define FFSND_PokerBoyLaugh 923
#define FFSND_PokerBoyYell 924
#define FFSND_RMGasp 925
#define FFSND_Ricochet 926
#define FFSND_RolyPolyRoll 927
#define FFSND_RubberRockBounce 928
#define FFSND_SadBear 929
#define FFSND_SmashHitWeak 930
#define FFSND_SniffleShootOldShort 931
#define FFSND_SplashLarge 932
#define FFSND_SplashLargePlonkless 933
#define FFSND_SplashSmall 934
#define FFSND_TapEnd 935
#define FFSND_TapHoney01 936
#define FFSND_TapHoney02 937
#define FFSND_TapLoop 938
#define FFSND_TapStart 939
#define FFSND_TapTap 940
#define FFSND_TearFireFuckYouRevv 941
#define FFSND_TimeFcukPlayerLand 942
#define FFSND_TimeFcukTalkie 943
#define FFSND_Valvo 944
#define FFSND_Waterboom 945
#define FFSND_WingFlap 946
#define FFSND_ZoomAway 947
static const struct { int id; const char *files[7]; } FF_SND_X[] = {
    { 842, { "amethyst_break.wav" } },
    { 843, { "Anvil1.wav", "Anvil2.wav" } },
    { 844, { "badtothebone.wav" } },
    { 845, { "BalloonBlowingUpShort.wav" } },
    { 846, { "beebuzz.wav" } },
    { 847, { "beebuzzDown.wav" } },
    { 848, { "beebuzzPrep.wav" } },
    { 849, { "bingbingwahoo.wav" } },
    { 850, { "trinkets/buddy_holly.wav" } },
    { 851, { "thebusterfolder/buster_burpspawn.wav" } },
    { 852, { "thebusterfolder/buster_burpskyshoot_charge.wav" } },
    { 853, { "thebusterfolder/buster_burpskyshoot_attack.wav" } },
    { 854, { "thebusterfolder/buster_charge_end1.wav" } },
    { 855, { "thebusterfolder/buster_charge_end2.wav" } },
    { 856, { "thebusterfolder/buster_charge_loop.wav" } },
    { 857, { "thebusterfolder/buster_charge_start.wav" } },
    { 858, { "thebusterfolder/buster_charge_start2.wav" } },
    { 859, { "thebusterfolder/buster_deth.wav" } },
    { 860, { "thebusterfolder/buster_deth_beep.wav" } },
    { 861, { "thebusterfolder/buster_eat_chew.wav" } },
    { 862, { "thebusterfolder/buster_eat_start.wav" } },
    { 863, { "thebusterfolder/buster_hotshriek_scream.wav" } },
    { 864, { "thebusterfolder/buster_hotshriek_start.wav" } },
    { 865, { "thebusterfolder/buster_snicker1.wav", "thebusterfolder/buster_snicker2.wav" } },
    { 866, { "thebusterfolder/buster_spitoom_attack.wav" } },
    { 867, { "thebusterfolder/buster_spitoom_charge.wav" } },
    { 868, { "thebusterfolder/buster_victory.wav" } },
    { 869, { "thebusterfolder/buster_walkchew_loop.wav" } },
    { 870, { "thebusterfolder/buster_whistle_1.wav", "thebusterfolder/buster_whistle_2.wav", "thebusterfolder/buster_whistle_3.wav" } },
    { 871, { "camera_flash.wav" } },
    { 872, { "cardDraw.wav" } },
    { 873, { "cardFlip.wav" } },
    { 874, { "cardMove.wav" } },
    { 875, { "chipPull.wav" } },
    { 876, { "clappickup.wav" } },
    { 877, { "ClothRip1.wav" } },
    { 878, { "Cobweb_break1.wav", "Cobweb_break2.wav", "Cobweb_break3.wav", "Cobweb_break4.wav", "Cobweb_break5.wav", "Cobweb_break6.wav", "Cobweb_step1.wav" } },
    { 879, { "Cobweb_step2.wav", "Cobweb_step3.wav", "Cobweb_step4.wav", "Cobweb_step5.wav", "Cobweb_step6.wav" } },
    { 880, { "CoughRasp01.wav", "CoughRasp02.wav", "CoughRasp03.wav", "CoughRasp04.wav" } },
    { 881, { "critShoot.wav" } },
    { 882, { "cursed_penny_negative.wav" } },
    { 883, { "DevilDaggerGemCollect01.wav", "DevilDaggerGemCollect02.wav", "DevilDaggerGemCollect03.wav", "DevilDaggerGemCollect04.wav" } },
    { 884, { "dire_payout.wav" } },
    { 885, { "drip_suck.wav" } },
    { 886, { "punch.wav" } },
    { 887, { "fiiiiend/fiend_death.wav" } },
    { 888, { "fiend_heart_drop.wav" } },
    { 889, { "fiend_heart_pickup.wav" } },
    { 890, { "fiend_heart_pickup2.wav" } },
    { 891, { "fiiiiend/fiend_hurt01.wav", "fiiiiend/fiend_hurt02.wav", "fiiiiend/fiend_hurt03.wav", "fiiiiend/fiend_hurt04.wav", "fiiiiend/fiend_hurt05.wav", "fiiiiend/fiend_hurt06.wav", "fiiiiend/fiend_hurt07.wav" } },
    { 892, { "fiiiiend/fiend_hurt08.wav" } },
    { 893, { "FireFizzle.wav" } },
    { 894, { "FireLight01.wav", "FireLight02.wav" } },
    { 895, { "FireballLand.wav" } },
    { 896, { "FireballLaunch.wav" } },
    { 897, { "ShakeyKidRoar0.wav", "ShakeyKidRoar1.wav", "ShakeyKidRoar2.wav" } },
    { 898, { "FlashZap01.wav", "FlashZap02.wav", "FlashZap03.wav" } },
    { 899, { "Foresee.wav" } },
    { 900, { "ForeseerClap.wav" } },
    { 901, { "AlertShort.wav" } },
    { 902, { "fire3.wav" } },
    { 903, { "fire2.wav" } },
    { 904, { "fire1.wav" } },
    { 905, { "frogshoot2.wav" } },
    { 906, { "godhead tears copy.wav" } },
    { 907, { "gold_button.wav" } },
    { 908, { "golem_trapdoor_close0.wav", "golem_trapdoor_close1.wav" } },
    { 909, { "gravedigger_dig.wav" } },
    { 910, { "InfinityVoltPlugin1.wav", "InfinityVoltPlugin2.wav", "InfinityVoltPlugin3.wav" } },
    { 911, { "jukebox_roll.wav" } },
    { 912, { "jukebox_roll_end.wav" } },
    { 913, { "switch-10.wav" } },
    { 914, { "Lighter.wav" } },
    { 915, { "MadnessSplash01.wav", "MadnessSplash02.wav", "MadnessSplash03.wav", "MadnessSplash04.wav" } },
    { 916, { "meatSquish.wav" } },
    { 917, { "minion1.wav", "minion2.wav", "minion3.wav" } },
    { 918, { "MonsterYellA0.wav" } },
    { 919, { "mysteriousstranger_appear.wav" } },
    { 920, { "orangejuice/a_100_percent.wav" } },
    { 921, { "orangejuice/chapter_start.wav" } },
    { 922, { "plorp_1.wav", "plorp_2.wav", "plorp_3.wav", "plorp_4.wav" } },
    { 923, { "lunaticModLaugh.wav" } },
    { 924, { "ROULI2.wav" } },
    { 925, { "RMGasp1.wav", "RMGasp2.wav", "RMGasp3.wav" } },
    { 926, { "Rico01.wav", "Rico02.wav", "Rico03.wav", "Rico04.wav" } },
    { 927, { "rolling.wav" } },
    { 928, { "rubberrock_01.wav", "rubberrock_02.wav", "rubberrock_03.wav" } },
    { 929, { "sadbear.wav" } },
    { 930, { "SmashHitWeak.wav" } },
    { 931, { "sniffle old short.wav" } },
    { 932, { "LargeSplash01.wav", "LargeSplash02.wav", "LargeSplash03.wav", "LargeSplash04.wav" } },
    { 933, { "LargeSplash03.wav", "LargeSplash04.wav" } },
    { 934, { "Splash01.wav", "Splash02.wav", "Splash03.wav", "Splash04.wav" } },
    { 935, { "tap_close.wav" } },
    { 936, { "MP01.wav" } },
    { 937, { "MP02.wav" } },
    { 938, { "tap_loop.wav" } },
    { 939, { "tap_open1.wav" } },
    { 940, { "tap_open2.wav" } },
    { 941, { "tear fire 4.wav", "tear fire 5.wav" } },
    { 942, { "time_fcuk_playerLand1.wav" } },
    { 943, { "time_fcuk_talkie1.wav" } },
    { 944, { "valvo2.wav" } },
    { 945, { "waterboom.wav" } },
    { 946, { "WingFlap1.wav", "WingFlap2.wav" } },
    { 947, { "zoom_away.wav" } },
    { 0, { 0 } } };
/* parts of the multi-part sounds: first id, count (ffsound_play picks one at random) */
static const struct { int first, n; } FF_SND_PARTS[] = {
    { 878, 2 },
    { 891, 2 },
    { 0, 0 } };
