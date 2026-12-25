FC_Theaters=["Foundry Basin","Twin Wells","Manifest Quay","Wash Road","Rail Yard","Drydock Channel","Relay Mesa","Crown Basin"];
FC_SetupLabels=[["VNG   /   Vanguard","SRF   /   Salt Reef Front","BST   /   Bastion"],[],["Recruit   /   75% RP","Regular   /   100% RP","Hard   /   125% RP"],["Hammer   /   Armor","Jackal   /   Flank","Warden   /   Hold"]];
FC_SetupLabels set [1,FC_SetupLabels select 0];
// By faction: portrait, emblem, name, the way he fights.
FC_Dossier=[
["\iv_portraits\vng_cmd.paa","\iv_portraits\emblem_vng.paa","COL. VANCE","Precision Armor & Air"],
["\iv_portraits\srf_cmd.paa","\iv_portraits\emblem_srf.paa","CMDR. AL-RASHID","Mobile Ambush & Jamming"],
["\iv_portraits\bst_cmd.paa","\iv_portraits\emblem_bst.paa","GEN. KOVAL","Heavy Armor & Siege Fire"]
];
FC_Terrain=["Blast gates","Double drain at B","Breach the plugs","Cut the causeway","Breach Switchgates","Seal Lockgates","Drop the centre spans","Storm the citadel"];
// Emblems, map and portraits of the open menu. The briefing has fewer of them.
FC_DrawDossier = {
 disableSerialization;
 private ["_d","_own","_foe","_ctrl"];
 _d=_this; _own=FC_Dossier select (FC_Choices select 0); _foe=FC_Dossier select (FC_Choices select 1);
 {
  _ctrl=_d displayCtrl (_x select 0);
  if (!isNull _ctrl) then {_ctrl ctrlSetText (_x select 1)};
 } forEach [
  [650,_own select 1],[651,_foe select 1],[652,format ["\iv_portraits\map_prev_0%1.paa",FC_Theater+1]],[653,_own select 0],
  [654,format ["%1  /  %2",_own select 2,_own select 3]],[655,_foe select 0],[656,FC_Theaters select FC_Theater],[657,FC_Terrain select FC_Theater],[658,_foe select 2]
 ];
};
FC_NextChoice = {(_this+1) mod 3};
FC_Cycle = {
 disableSerialization;
 private ["_i","_d","_f","_selected","_ctrl"];
 _d=findDisplay 4501;
 _d call FC_BookPanel;
 if (FC_Campaign) exitWith {
  _d call FC_DrawDossier;
  (_d displayCtrl 621) ctrlSetText format ["Chapter 0%1   /   %2",FC_MapId,FC_Names select (FC_MapId-1)];
  (_d displayCtrl 620) ctrlSetText (if (count (FC_Book select 2)>0) then {"Tier 3   /   Close Lance + Pallet Burst"} else {"Tier 3 unlocks after Chapter 02   /   Derrick Holdout"});
  (_d displayCtrl 622) ctrlSetText (if (FC_MapId==1) then {"[ENTER] NEW CAMPAIGN"} else {if ((FC_Book select 1)==FC_MapId-1) then {"[ENTER] DEPLOY"} else {"[ENTER] RESUME"}});
 };
 if (_this>=0 && _this<4) then {FC_Choices set [_this,(FC_Choices select _this) call FC_NextChoice]};
 // A siege is always against Bastion, and only three theaters have one. A game
 // with a second commander stays where it is.
 if (FC_SiegeOn) then {FC_Choices set [1,2]};
 if (_this>=4 && {(FC_Scenarios select (_this-4))!=""} && {!isMultiplayer}) then {FC_Theater=_this-4};
 _f=2*(FC_Choices select 0);
 for "_i" from 0 to 3 do {
  (_d displayCtrl (600+_i)) ctrlSetText (FC_SetupLabels select _i select (FC_Choices select _i));
 };
 for "_i" from 0 to 7 do {
  _ctrl=_d displayCtrl (610+_i); _selected=_i==FC_Theater;
  _ctrl ctrlSetBackgroundColor (if (_selected) then {[0.3,0.2,0.06,0.95]} else {[0.075,0.115,0.145,0.92]});
  _ctrl ctrlSetTextColor (if (_selected) then {FC_Gold} else {[0.75,0.85,0.89,1]});
 };
 _d call FC_DrawDossier;
 (_d displayCtrl 620) ctrlSetText format ["[Y] %1     [U] %2",FC_DocNames select _f,FC_DocNames select (_f+1)];
 (_d displayCtrl 621) ctrlSetText (if (FC_SiegeOn) then {format ["Hold the Basin   /   %1   /   %2 waves",FC_Title,FC_SiegeLast]} else {format ["Loaded   %1     /     Next   %2",FC_Title,FC_Theaters select (FC_MapId mod 8)]});
 (_d displayCtrl 622) ctrlSetText (if (FC_Theater==FC_MapId-1) then {"[ENTER]   DEPLOY"} else {"[ENTER]   LOAD THEATER"});
};
FC_Deploy = {
 "iv_m6_confirm" call FC_Accent;
 FC_Deployed=true; closeDialog 0;
};
FC_SetupKey = {
 private ["_k"];
 _k=_this select 1;
 if (!FC_Campaign && _k in [2,3,4]) exitWith {FC_Choices set [0,_k-2]; -1 call FC_Cycle; true};
 if (_k in [28,156]) exitWith {call FC_Deploy; true};
 if (_k==68) exitWith {if (FC_Reconfigure) then {closeDialog 0}; true};
 false
};
FC_Simulate = {
 private ["_active"];
 _active=_this;
 {if (!isNull _x) then {_x enableSimulation _active}} forEach FC_Helpers;
 {if (count _x>0) then {
   {if (!isNull _x) then {_x enableSimulation _active}} forEach ((_x select 3)+[_x select 4]);
 }} forEach FC_Slots;
};
FC_CommandSetup = {
 disableSerialization;
 private ["_saved","_pPic","_ePic"];
 FC_Reconfigure=_this; FC_Deployed=false; FC_Theater=FC_MapId-1; _saved=+FC_Choices;
 if (FC_Reconfigure) then {false call FC_Simulate} else {"iv_mus_menu" call FC_ScoreMusic};
 false call FC_HudVisible;
 if (!(createDialog (if (FC_Campaign) then {"FC_Brief"} else {"FC_Setup"}))) exitWith {FC_Error="setup dialog"};
 -1 call FC_Cycle;
 _pPic=FC_Dossier select (FC_Choices select 0) select 0; _ePic=FC_Dossier select (FC_Choices select 0) select 1;
 diag_log format ["IV_FC|MENU|map=%1|portrait=%2|emblem=%3",FC_MapId,_pPic,_ePic];
 if (FC_Proof) then {
  private ["_text"];
  _text=ctrlText ((findDisplay 4501) displayCtrl 621);
  diag_log format ["IV_FC|BRIEF|%1|chapters=%2",_text,count FC_Chapters];
  if (_text=="" || count FC_Chapters!=FC_LastChapter) then {FC_Error="campaign brief"};
  uiSleep (if (FC_ProofKind>3) then {2.2} else {2.5});
  call FC_Deploy;
 };
 waitUntil {
  isNull (findDisplay 4501) || FC_Error!=""
 };
 if (FC_Reconfigure) then {true call FC_Simulate; true call FC_HudVisible};
 if (!FC_Deployed) then {FC_Choices=_saved};
 if (FC_Campaign && FC_Deployed && FC_MapId>1 && (FC_Book select 1)!=FC_MapId-1) exitWith {
  FC_Transfer=true; playMission ["",FC_Chapters select ((FC_Book select 1) mod FC_LastChapter)];
 };
 if (FC_Deployed && FC_Theater!=FC_MapId-1) then {
  FC_Transfer=true;
  playMission ["",FC_Scenarios select FC_Theater];
 };
};
