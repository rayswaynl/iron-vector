// The stock voice bank logs a missing file for every order a soldier gets.
enableSentences false;
disableSerialization;
// Only the siege runs on a server without a player. FC_Head marks that machine.
FC_Head=isDedicated;
if (!FC_Head) then {waitUntil {!isNull player && !isNull (findDisplay 46) && time>0}};
// Only chapters bring cutscene rows, and only the last one a finale.
FC_Film=[]; FC_Radio=[]; FC_Sparks=[]; FC_Turns=[]; FC_Finale=[];
// Load generated theater table here.
if (FC_Head && !FC_SiegeOn) exitWith {};
// Both seats of a siege stand on the map. Alone, the second one stays empty.
if (!isMultiplayer && {!isNil "cmd_two"}) then {deleteVehicle cmd_two};
// Proof kinds: 0 play, 1 the compressed siege, 2 the powers, 3 the moat, 4 chapter six,
// 5 chapter seven.
FC_Scripted=false; FC_LiveAI=!FC_Campaign;
call compile preprocessFileLineNumbers "fc_drive_g2.sqf";
call compile preprocessFileLineNumbers "fc_world_g2.sqf";
if (toLower worldName!=FC_World) exitWith {FC_Error=worldName; call FC_Abort};
diag_log format ["IV_FC|BOOT|%1|%2|%3",FC_Version,FC_World,FC_NavHash];
call FC_OpenWorld;
if (FC_Error!="") exitWith {call FC_Abort};
[FC_Focus,490,0,1] call FC_Pan;
call FC_CheckBaked;
if (FC_Error!="") exitWith {call FC_Abort};
call compile preprocessFileLineNumbers "fc_roster_g2.sqf";
call compile preprocessFileLineNumbers "fc_sfx_g2.sqf";
call compile preprocessFileLineNumbers "fc_comms_g2.sqf";
call compile preprocessFileLineNumbers "fc_callin_g2.sqf";
call compile preprocessFileLineNumbers "fc_promo_g2.sqf";
call compile preprocessFileLineNumbers "fc_combat_g2.sqf";
call compile preprocessFileLineNumbers "fc_core_g2.sqf";
call compile preprocessFileLineNumbers "fc_build_g2.sqf";
call compile preprocessFileLineNumbers "fc_econ_g2.sqf";
call compile preprocessFileLineNumbers "fc_ai_g2.sqf";
call compile preprocessFileLineNumbers "fc_hud_g2.sqf";
call compile preprocessFileLineNumbers "fc_input_g2.sqf";
call compile preprocessFileLineNumbers "fc_select_g2.sqf";
call compile preprocessFileLineNumbers "fc_orders_g2.sqf";
call compile preprocessFileLineNumbers "fc_feel_g2.sqf";
call compile preprocessFileLineNumbers "fc_direct_g2.sqf";
call compile preprocessFileLineNumbers "fc_gates_g2.sqf";
call compile preprocessFileLineNumbers "fc_setup_g2.sqf";
call compile preprocessFileLineNumbers "fc_ledger_g2.sqf";
call compile preprocessFileLineNumbers "fc_campaign_g2.sqf";
call compile preprocessFileLineNumbers "fc_cinema_g2.sqf";
call compile preprocessFileLineNumbers "fc_endgame_g2.sqf";
call compile preprocessFileLineNumbers "fc_siege_g2.sqf";
call compile preprocessFileLineNumbers "fc_mp_g2.sqf";
call compile preprocessFileLineNumbers "fc_wing_g2.sqf";
call compile preprocessFileLineNumbers "fc_proof_g2.sqf";
call compile preprocessFileLineNumbers "fc_match_g2.sqf";
private ["_kd","_ku"];
if (!FC_Head) then {player allowDamage false};
FC_Serial=0; FC_Running=false; FC_Rebuild=true; FC_Transfer=false; FC_Continue=false; FC_Clean=false;
FC_Phase=0; FC_Reconfigure=false; FC_Won=false; FC_Samples=[]; FC_FloorFPS=1000;
if (FC_Head) exitWith {call FC_HeadMain};
if (FC_Wing) exitWith {call FC_WingMain};
call FC_HudOpen;
if (FC_Error!="") exitWith {call FC_Abort};
_kd=(findDisplay 46) displayAddEventHandler ["KeyDown","_this call FC_KeyDown"];
_ku=(findDisplay 46) displayAddEventHandler ["KeyUp","_this call FC_KeyUp"];
FC_BaseCount=call FC_Units;
diag_log format ["IV_FC|BASE|units=%1|groups=%2|vehicles=%3",count allUnits,count allGroups,count vehicles];
call FC_PrepareBook;
// Stand on the first view of the battle while the engine loads its models and
// textures. Recording starts only after that.
if (FC_Proof) then {
 "record" call FC_ProofView;
 uiSleep 2;
};
FC_Record=diag_tickTime; diag_log "IV_DEMO|REC_START";
onEachFrame {
 if (FC_Proof) then {call FC_ProofSample};
 call FC_FrameLive
};
false call FC_CommandSetup;
if (FC_Deployed && !FC_Transfer && FC_Error=="") then {
 call FC_NewMatch;
 while {FC_Error=="" && !FC_Continue && !FC_Transfer} do {
  call FC_Battle;
  if ((FC_Restart || FC_Rebuild) && !FC_Transfer && FC_Error=="") then {call FC_ResetMatch};
  if (FC_Proof) exitWith {
   if (FC_Error=="") then {
    waitUntil {diag_tickTime-FC_Record>=FC_Duration};
    onEachFrame {}; call FC_Report;
   };
  };
 };
} else {FC_Continue=true};
onEachFrame {};
(findDisplay 46) displayRemoveEventHandler ["KeyDown",_kd];
(findDisplay 46) displayRemoveEventHandler ["KeyUp",_ku];
if (FC_Error!="") exitWith {call FC_Abort};
if (FC_Continue && !FC_Transfer) then {
 if (FC_Campaign && FC_Won && FC_MapId<FC_LastChapter) then {playMission ["",FC_Chapters select FC_MapId]} else {endMission "END1"};
};
