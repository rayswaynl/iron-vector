// Name, RP, supply, tier, seconds, classes, role, turret weapon, armor, paint slots, ammo.
FC_Catalog=[
 [
 ["Line Squad",150,3,0,6,["US_Soldier_EP1","US_Soldier_EP1","US_Soldier_EP1","US_Soldier_AR_EP1"],4,"",1,0,3],
 ["Drum Team",130,2,1,5,["US_Soldier_MG_EP1","US_Soldier_EP1"],3,"",1,0,3],
 ["Lance Team",180,2,1,6,["US_Soldier_AT_EP1","US_Soldier_EP1"],2,"",1,0,2],
 ["Outrider",170,3,0,8,["HMMWV_M998_crows_M2_DES_EP1"],1,"M2BC",3,3,4],
 ["Spear IFV",360,5,1,12,["M2A3_EP1"],1,"M242BC",1.6,3,1],
 ["Anvil MBT",620,8,2,16,["M1A2_US_TUSK_MG_EP1"],0,"M256",1,4,0],
 ["Lance Gun",420,5,1,13,["M1128_MGS_EP1"],0,"M68",1.6,3,0],
 ["Apex Heavy",820,10,3,19,["M1A1_US_DES_EP1"],0,"M256",1,4,0]
 ],[
 ["Ridge Militia",120,3,0,6,["TK_GUE_Soldier_EP1","TK_GUE_Soldier_EP1","TK_GUE_Soldier_EP1","TK_GUE_Soldier_EP1","TK_GUE_Soldier_EP1","TK_GUE_Soldier_AR_EP1"],4,"",1,0,3],
 ["Recoil Cart",190,3,1,8,["Offroad_SPG9_TK_GUE_EP1"],1,"SPG9",3,1,2],
 ["Rocket Cell",170,2,1,6,["TK_GUE_Soldier_AT_EP1","TK_GUE_Soldier_AT_EP1","TK_GUE_Soldier_EP1"],2,"",1,0,2],
 ["Dust Gunner",130,3,0,7,["Offroad_DSHKM_TK_GUE_EP1"],1,"DShKM",3,1,4],
 ["Raider Tank",380,5,1,12,["T55_TK_GUE_EP1"],0,"D10",1.6,2,0],
 ["Scarp Tank",520,7,2,15,["T72_TK_EP1"],0,"D81",1.35,3,0],
 ["Flak Hauler",240,4,1,10,["Ural_ZU23_TK_GUE_EP1"],1,"2A14",3,2,1],
 ["Ridge Hunter",540,6,3,14,["BRDM2_ATGM_TK_EP1"],0,"AT5Launcher",2,1,2]
 ],[
 ["Bulwark Section",160,3,0,6,["RU_Soldier","RU_Soldier","RU_Soldier","RU_Soldier_AR"],4,"",1,0,3],
 ["Belt Team",140,2,1,5,["RU_Soldier_MG","RU_Soldier"],3,"",1,0,3],
 ["Breaker Team",190,2,1,6,["RU_Soldier_AT","RU_Soldier"],2,"",1,0,2],
 ["River Scout",230,3,0,8,["GAZ_Vodnik_HMG"],1,"2A42",3,3,1],
 ["Wave IFV",390,5,1,12,["BMP3"],1,"2A72",1.6,3,1],
 ["Bastion MBT",680,8,2,16,["T90"],0,"2A46M",1,3,0],
 ["Flak Track",440,5,1,13,["2S6M_Tunguska"],1,"2A38M",1.6,3,1],
 ["Siege Track",780,10,3,18,["T72_RU"],0,"D81",1,3,0]
 ]
];
// Hulls no factory trains, after the eight catalog rows. The airlift brings them.
FC_Extra=[[["Picket AA",380,5,1,12,["M6_EP1"],1,"M242BC",1.6,5,1]],[],[]];
FC_BaseTypes=[["M1130_HQ_unfolded_EP1","US_WarfareBLightFactory_EP1","US_WarfareBVehicleServicePoint_EP1"],["BRDM2_HQ_TK_GUE_unfolded_EP1","TK_GUE_WarfareBLightFactory_EP1","TK_GUE_WarfareBVehicleServicePoint_EP1"],["BMP2_HQ_TK_unfolded_EP1","TK_WarfareBLightFactory_EP1","TK_WarfareBVehicleServicePoint_EP1"]];
FC_Paints=["tex_vng_camo.paa","tex_srf_camo.paa","tex_bst_camo.paa"];
FC_Gunners=["US_Soldier_Crew_EP1","TK_GUE_Soldier_EP1","RU_Soldier_Crew"];
FC_Tags=["VNG","SRF","BST"];
FC_Choices=[0,2,1,0];
FC_ChooseSides = {
 private ["_s","_f"];
 FC_Products=[]; FC_Structures=[]; FC_Teams=[]; FC_Crew=[]; FC_Skins=[];
 for "_s" from 0 to 1 do {
  _f=FC_Choices select _s;
  FC_Products set [_s,(FC_Catalog select _f)+(FC_Extra select _f)]; FC_Structures set [_s,FC_BaseTypes select _f];
  FC_Teams set [_s,FC_Tags select _f]; FC_Crew set [_s,FC_Gunners select _f]; FC_Skins set [_s,FC_Paints select _f];
 };
 FC_Level=FC_Choices select 2; FC_Style=FC_Choices select 3;
 diag_log format ["IV_FC|SETUP|player=%1|difficulty=%2|personality=%3|enemy=%4",FC_Teams select 0,FC_Level,FC_Style,FC_Teams select 1];
};
