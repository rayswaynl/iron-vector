// One match from an empty field to its end: the frame callback, the set-up of a new
// match and the loop of the battle. The mission runs this file, and so does the probe
// of a siege on a dedicated server.
FC_Units = { [count allUnits,count allGroups,count vehicles] };
FC_FrameLive = {
 disableSerialization;
 private ["_now","_sec","_dt"];
 if (FC_Error!="") exitWith {};
 // Opening and finale: no match, but the camera, the hulls and the smoke live.
 if (!FC_Running) exitWith {if (FC_InScene) then {call FC_CinemaFrame; call FC_CommsTick; call FC_PlanTick; call FC_CommitOrders; call FC_DriveTick}};
 _now=diag_tickTime;
 // The match loop has not run for a while: Esc, alt-tab or a long load. Stand
 // still until it has moved the clocks, so no hull reads the gap as a stall.
 if (_now-FC_Beat>1.5) exitWith {
  if (!FC_Frozen) then {
   FC_Frozen=true;
   {if (count _x>0 && {!isNull (_x select 0)}) then {(_x select 0) setVelocity [0,0,0]}} forEach FC_States;
  };
 };
 FC_Frozen=false; _sec=_now-FC_Start; _dt=((_now-FC_LastTime) max 0.001) min 0.05;
 call FC_ObserveSwitch;
 if (FC_Proof) then {[_sec,_dt] call FC_ProofFrame};
 if (FC_Toggle) then {
  if (FC_Proof) then {FC_KeyTime=_now};
  if (FC_DirectId>=0) then {call FC_Exit} else {FC_Selected call FC_Enter};
  FC_Toggle=false;
 };
 if (FC_DirectId>=0 && {!alive FC_Seat || {gunner FC_Seat!=player}}) then {call FC_Exit};
 if (count FC_Evading>0) then {call FC_EvadeTick};
 call FC_GateTick; call FC_PlanTick; call FC_CommitOrders;
 if (FC_Campaign && FC_MapId>=3) then {call FC_CheckCross};
 call FC_DriveTick; call FC_StrikeFrame;
 if (FC_SiegeOn) then {call FC_SiegeFrame};
 if (FC_Head) exitWith {};
 if (_now>=FC_NextFeel) then {call FC_FeelTick};
 call FC_CommsTick;
 // A story turn borrows the camera and hides the panel. The battle goes on.
 if (FC_InScene) exitWith {call FC_CinemaFrame};
 if (FC_DirectId<0) then {
  _dt call FC_View; call FC_BandDraw;
  // Marks and panel take turns, so no frame pays for both.
  if (diag_frameNo mod 2==0 && _now+0.001>=FC_Reproject) then {
   call FC_HudFrame; call FC_OrderRing; call FC_Warnings; FC_Reproject=_now max (FC_Reproject+1/30);
  } else {if (_now>=FC_NextHud || FC_HudPart>0) then {_sec call FC_HudStep}};
 } else {
  if (_now>=FC_NextHud) then {call FC_Strip; FC_NextHud=_now+0.08};
 };
};
FC_NewMatch = {
 private ["_id"];
 FC_InScene=false; call FC_CineReset; call FC_CommsHide;
 if (FC_Campaign) then {call FC_LoadBook};
 call FC_ChooseSides; call FC_Reset; call FC_AudioReset; call FC_ResetSupport;
 call FC_SetupSectors; uiSleep 0.05; call FC_ResetGates; uiSleep 0.05;
 // Nobody defends in a siege but the player: the enemy brings no post.
 {if (!([_x,3*_x,0] call FC_BeginSite)) then {FC_Error="command post"}; uiSleep 0.05} forEach (if (FC_SiegeOn) then {[0]} else {[0,1]});
 0 call FC_BuildTick; uiSleep 0.05;
 if (FC_Error!="") exitWith {};
 if (FC_Campaign) then {call FC_Chapter};
 if (FC_LiveAI) then {
  {
   _id=[_x,3,3*_x] call FC_Dispatch; uiSleep 0.05;
   if (_id<0) then {FC_Error="initial scout"};
   _id=[_x,0,3*_x] call FC_Dispatch; uiSleep 0.05;
   if (_id<0) then {FC_Error="initial squad"};
  } forEach (if (FC_SiegeOn) then {[0]} else {[0,1]});
 };
 if (FC_Proof) then {call FC_ProofInit};
 if (FC_Error!="") exitWith {};
 if (FC_Rebuild) then {
  FC_Opening=call FC_Units; FC_Rebuild=false;
  diag_log format ["IV_FC|OPENING|units=%1|groups=%2|vehicles=%3",count allUnits,count allGroups,count vehicles];
 };
 if (FC_Campaign) then {call FC_CinemaOpen} else {if (FC_Proof) then {"battle" call FC_ProofView} else {[FC_Focus,205,0,1] call FC_Pan}};
 if (FC_Coop) then {call FC_CoopOpen};
 if (FC_Head) exitWith {};
 call FC_Dock; false call FC_Layer; 0 call FC_HudTick; call FC_OpenCommand;
};
// The wall clock ran on without the match. Move the clocks, drop held keys and an
// open drag box, and give the pointer back to the command view.
FC_Resume = {
 _this call FC_ShiftClocks; FC_LastTime=diag_tickTime; FC_Beat=FC_LastTime; FC_Gaps=FC_Gaps+1;
 FC_Keys=[]; FC_Down=[]; FC_VHeld=false;
 // A running cutscene opens the command view itself when it ends.
 if (FC_DirectId<0 && !FC_InScene) then {call FC_OpenCommand};
 diag_log format ["IV_FC|RESUME|gap=%1|rp=%2|vp=%3",_this,FC_RP,FC_VP];
};
FC_Battle = {
 disableSerialization;
 private ["_i","_now","_elapsed","_cursor","_slot","_done","_dt","_pause","_gap"];
 FC_Start=diag_tickTime; FC_LastTime=FC_Start; FC_TickAt=FC_Start; FC_Beat=FC_Start; FC_Frozen=false; FC_Gaps=0;
 _cursor=0; FC_NextReport=30; FC_Running=true; FC_Reproject=FC_Start;
 diag_log "IV_FC|BATTLE|START";
 waitUntil {
  _now=diag_tickTime;
  if (FC_Menu) then {
   _pause=_now; FC_Running=false;
   if (FC_DirectId>=0) then {call FC_Exit};
   true call FC_CommandSetup;
   FC_Menu=false; _now=diag_tickTime; (_now-_pause) call FC_ShiftClocks;
   FC_LastTime=_now; FC_Beat=_now; FC_Running=!FC_Deployed;
   if (FC_Deployed) then {FC_Rebuild=true};
  };
  _gap=_now-FC_Beat; FC_Beat=_now;
  if (_gap>1.5) then {_gap call FC_Resume};
  _elapsed=_now-FC_Start;
  // The clocks are straight again. Only a dead frame callback is left to blame.
  if ((!FC_Head && {isNull FC_Cam}) || {_now-FC_LastTime>3}) then {FC_Error="frame timeout"};
  if (_now-FC_TickAt>=0.2) then {
   _dt=(_now-FC_TickAt) min 0.5; FC_TickAt=_now;
   call FC_Sweep; _dt call FC_Economy;
   if (FC_Campaign) then {call FC_CampaignTick};
   if (FC_LiveAI) then {
    if (!FC_SiegeOn) then {_elapsed call FC_HomeGuard; _elapsed call FC_RaidTick};
    _elapsed call FC_General;
    if (!FC_SiegeOn) then {_elapsed call FC_AI};
   };
   if (FC_SiegeOn) then {_elapsed call FC_SiegeTick};
   if (FC_Coop) then {_elapsed call FC_CoopTick};
   {if (count (_x select 1)>0) then {[_x,_elapsed] call FC_TeamTick}} forEach FC_FootTeams;
   call FC_CreepTick; call FC_SmokeTick;
   if (_elapsed>=FC_NextReport) then {FC_NextReport=_elapsed+30; call FC_PathReport};
   if (FC_Proof) then {_elapsed call FC_ProofTick};
  };
  if (count FC_Walkers>0) then {call FC_LiftTick};
  if (FC_Head) then {FC_Pending=[]} else {call FC_Mix};
  if (!FC_Scripted) then {
   for "_i" from 1 to 4 do {
    _slot=FC_Slots select _cursor;
    if (count _slot>0 && {!(_cursor in FC_Retiring)}) then {(_slot select 3) call FC_UpdateGroup};
    _cursor=(_cursor+1) mod 32;
   };
  };
  _done=(FC_VP select 0)<=0 || {if (FC_Campaign) then {FC_Complete} else {(FC_VP select 1)<=0}};
  if (FC_Proof && {diag_tickTime-FC_Record>=FC_Duration}) then {_done=true};
  _done || FC_Rebuild || FC_Error!=""
 };
 FC_Running=false; call FC_CinemaEnd;
 if (FC_DirectId>=0) then {call FC_Exit};
 if (!isNull (findDisplay 4500)) then {closeDialog 0};
 if (FC_Error!="" || FC_Rebuild) exitWith {};
 call FC_PathReport;
 if (FC_SiegeOn) then {call FC_SiegeEnd};
 if (FC_Coop) then {call FC_CoopEnd};
 if (FC_Head) exitWith {};
 _elapsed call FC_HudTick;
 if (FC_Campaign && FC_MapId==FC_LastChapter && {call FC_Verdict}) then {call FC_CinemaFinale};
 if (FC_Error!="") exitWith {};
 _elapsed call FC_AfterAction;

};
