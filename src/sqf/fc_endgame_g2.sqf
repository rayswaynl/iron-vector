FC_Fresh = {
 private ["_counts","_expected"];
 _counts=_this select 0; _expected=_this select 1;
 str _counts==str _expected && {str FC_VP==str [500,500]} && {str FC_RP==str FC_StartRP} &&
 {FC_GateMask==0 && FC_Built==0 && FC_EnemyKills==0 && FC_Captured==0 && FC_Earned==0 && FC_DirectKills==0 &&
 FC_Fallen==0 && FC_Trained==0 && FC_Wet==0 && FC_Selected==0 && FC_DirectId<0 && FC_Yaw==0 &&
 count (FC_Queues select 0)==0 && count (FC_Queues select 1)==0 && count FC_Changed==0 && count FC_Retiring==0}
};
FC_ResetMatch = {
 disableSerialization;
 private ["_limit","_clean","_old","_i"];
 FC_Running=false;
 if (FC_DirectId>=0) then {call FC_Exit};
 if (!isNull (findDisplay 4500)) then {closeDialog 0};
 {if (!scriptDone _x) then {terminate _x}} forEach FC_Planners;
 _old=+FC_Helpers;
 {_x call FC_Release} forEach FC_Commanders;
 call FC_ClearGates;
 for "_i" from 0 to 7 do {_i call FC_ClearSite};
 {if (!isNull _x) then {deleteVehicle _x}} forEach _old;
 _limit=diag_tickTime+4;
 waitUntil {
  {_x call FC_Release} forEach (+FC_Retiring);
  _clean=count FC_Retiring==0 && {({!isNull _x} count _old)==0} && {str (call FC_Units)==str FC_BaseCount};
  _clean || diag_tickTime>_limit
 };
 if (!_clean) exitWith {FC_Error=format ["leak %1 / %2",FC_BaseCount,call FC_Units]};
 diag_log format ["IV_FC|RESET|units=%1|groups=%2|vehicles=%3|helpers=0",count allUnits,count allGroups,count vehicles];
 uiNamespace setVariable ["FC_Tracks",[]];
 call FC_NewMatch;
 if (FC_Error!="") exitWith {};
 if (!([call FC_Units,FC_Opening] call FC_Fresh)) exitWith {FC_Error="opening mismatch"};
 FC_Clean=true;
 diag_log format ["IV_FC|REMATCH|CLEAN|units=%1|groups=%2|vp=%3|vehicles=%4|rp=%5",count allUnits,count allGroups,FC_VP,count vehicles,FC_RP];
};
FC_AARKey = {
 private ["_k"];
 _k=_this select 1;
 if (FC_Proof) exitWith {true};
 // Two machines leave together: with a second commander there is no rematch.
 if (_k==49 || {_k==19 && !isMultiplayer}) exitWith {
  FC_Restart=_k==19; FC_Continue=_k==49;
  "iv_m6_confirm" call FC_Accent; closeDialog 0; true
 };
 _k==1
};
FC_Verdict = {(FC_VP select 0)>0 && {if (FC_Campaign) then {FC_Complete} else {(FC_VP select 1)<=0}}};
// The two lines of a siege report, and the theater after this one.
FC_SiegeLines = {
 private ["_row"];
 _row=call FC_ReadSiege select (FC_MapId-1);
 [format ["Waves  %1 of %2    /    Medal  %3    /    Best  %4",FC_WaveHeld,FC_SiegeLast,FC_MedalNames select FC_SiegeMedal,FC_MedalNames select (_row select 0)],
  "Next siege    /    "+(FC_Theaters select (([3,8,1] select (FC_SiegeMaps find FC_MapId))-1))]
};
// Last line of a campaign report: where the company goes from here.
FC_NextLine = {
 if (!FC_Won) exitWith {"[R] Retry    /    "+(FC_Names select (FC_MapId-1))};
 if (FC_MapId==FC_LastChapter) exitWith {"Salt to Crown    /    Campaign Complete!"};
 format ["Next    /    Chapter 0%1    /    %2",FC_MapId+1,FC_Names select FC_MapId]
};
FC_AfterAction = {
 disableSerialization;
 private ["_d","_i","_score","_clock","_lines","_own"];
 FC_End=true; FC_Won=call FC_Verdict;
 _score=if (FC_Won) then {"VICTORY"} else {if (FC_Proof) then {"TIME"} else {"DEFEAT"}};
 call FC_SaveBook;
 if (FC_Campaign && FC_Won && FC_MapId==FC_LastChapter) then {_score="CAMPAIGN VICTORY"};
 _clock=floor _this;
 {if (count _x>0) then {(_x select 2) setCombatMode "BLUE"}} forEach FC_Slots;
 {if (alive _x) then {if (_x isKindOf "Man") then {doStop _x} else {_x setVelocity [0,0,0]}}} forEach ((FC_Forces select 0)+(FC_Forces select 1));
 0.3 fadeMusic 0.06;
 // The finale already played the long fanfare.
 if (!FC_Proof && {!FC_Won || {!FC_Campaign} || {FC_MapId!=FC_LastChapter}}) then {(if (FC_Won) then {"iv_m6_victory"} else {"iv_m6_defeat"}) call FC_Accent};
 _lines=[_score,format ["%1    /    %2:%3    /    VP   %4 - %5",FC_Title,floor (_clock/60),(_clock mod 60) call FC_TwoDigits,ceil (FC_VP select 0),ceil (FC_VP select 1)],
 format ["Enemy kills  %1    /    Losses  %2    /    [V] kills  %3",FC_EnemyKills,FC_Fallen,FC_DirectKills],
 format ["Sectors  %1    /    Structures  %2    /    RP earned  %3",FC_Captured,FC_Built,floor FC_Earned],
 FC_Top,if (FC_Campaign) then {call FC_NextLine} else {"Next theater    /    "+(FC_Theaters select (FC_MapId mod 8))}];
 if (FC_SiegeOn) then {_i=call FC_SiegeLines; _lines set [3,_i select 0]; _lines set [5,_i select 1]};
 // The last words of a siege that held are heard out before the report covers them.
 if (FC_SiegeOn && {FC_Won} && {!FC_Proof}) then {waitUntil {call FC_CommsTick; FC_CommsUntil<0 || FC_Restart || FC_Error!=""}};
 call FC_CommsHide; false call FC_HudVisible;
 if (!(createDialog "FC_AAR")) exitWith {FC_Error="report dialog"};
 _d=findDisplay 4502; _d call FC_BookPanel;
 for "_i" from 0 to 5 do {(_d displayCtrl (630+_i)) ctrlSetText (_lines select _i)};
 _own=FC_Dossier select (FC_Choices select 0);
 (_d displayCtrl 660) ctrlSetText (_own select 0); (_d displayCtrl 661) ctrlSetText (_own select 1);
 (_d displayCtrl 630) ctrlSetTextColor (if (_score=="DEFEAT") then {[1,0.36,0.16,1]} else {FC_Gold});
 if (ctrlText (_d displayCtrl 630)!=_score) exitWith {FC_Error="report title"};
 diag_log format ["IV_FC|AAR|%1|map=%2|seconds=%3|vp=%4|kills=%5|lost=%6|direct=%7|caps=%8|built=%9|rp=%10|top=%11",_score,FC_MapId,_clock,[ceil (FC_VP select 0),ceil (FC_VP select 1)],FC_EnemyKills,FC_Fallen,FC_DirectKills,FC_Captured,FC_Built,floor FC_Earned,FC_Top];
 waitUntil {
  FC_Continue || FC_Restart || {FC_Proof && diag_tickTime-FC_Record>=FC_Duration} || FC_Error!=""
 };
};
