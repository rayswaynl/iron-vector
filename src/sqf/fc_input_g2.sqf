// Input, orders and live match. Proof uses the same camera, hands and simulation.
disableSerialization;
FC_Keys=[]; FC_VHeld=false; FC_End=false; FC_Restart=false;
// The recorded proof owns the controls. It opens them only for its own calls.
FC_Driving=false; FC_Canvas=false;
FC_Locked = {FC_Proof && !FC_Driving};
// A cutscene owns the pointer as well, in play and in a proof.
FC_Busy = {FC_InScene || {call FC_Locked}};
FC_Friends=[0,1,2,3,4,5,6,7,16,17,18,19,20,21,22,23];
FC_Commanders=[]; for "_i" from 0 to 31 do {FC_Commanders set [_i,_i]};
FC_Axis = {
 (if ((_this select 0) in FC_Keys) then {1} else {0})-(if ((_this select 1) in FC_Keys) then {1} else {0})
};
FC_Leader = {
 private ["_id","_leader"];
 _id=_this; _leader=objNull;
 if (_id<16) exitWith {FC_HullUnits select _id};
 {if (_x call FC_Ready) exitWith {_leader=_x}} forEach (FC_FootTeams select (_id-16) select 0);
 _leader
};

FC_View = {
 private ["_dt","_f","_r","_dest","_height","_s","_c","_t"];
 _dt=_this; FC_Yaw=(FC_Yaw+75*_dt*([18,16] call FC_Axis)+360) mod 360;
 _s=sin FC_Yaw; _c=cos FC_Yaw;
 _f=([17,31] call FC_Axis)*_dt*FC_Z;
 _r=([32,30] call FC_Axis)*_dt*FC_Z;
 _dest=[(FC_Focus select 0)+_f*_s+_r*_c,(FC_Focus select 1)+_f*_c-_r*_s,0];
 _height=FC_Z; _t=1;
 if (FC_Proof && FC_Transition!="EXIT") then {
  _dest=FC_Look; _height=FC_Zoom; _t=_dt;
 };
 [_dest,_height,FC_Yaw,_t] call FC_Pan;
};
FC_Wheel = {
 if (!FC_Proof && !FC_InScene) then {FC_Z=((FC_Z-10*(_this select 1)) max 45) min 260};
 true
};
FC_OpenCommand = {
 if ((!FC_Proof || FC_Canvas) && {isNull (findDisplay 4500)}) then {
  if (!(createDialog "FC_Command")) then {FC_Error="command dialog"};
 };
};

FC_Smoke = {
 private ["_v"];
 if (FC_Selected>7) exitWith {};
 _v=FC_HullUnits select FC_Selected;
 if (_v call FC_Ready && {!(_v getVariable ["fcSmoked",false])}) then {_v call FC_DefensiveSmoke; 2 call FC_FlashKey};
};
FC_KeyDown = {
 private ["_k","_unit"];
 _k=_this select 1;
 if (call FC_Locked) exitWith {false};
 // Space or Escape leaves a cutscene. Every other key waits. The held key
 // repeats, so swallow it until it is quiet: no pause menu behind the scene.
 if (FC_InScene) exitWith {
  if (_k in [1,57]) then {FC_Skip=true; FC_SkipKey=_k; FC_SkipUntil=diag_tickTime+0.6};
  true
 };
 if (_k==FC_SkipKey && diag_tickTime<FC_SkipUntil) exitWith {FC_SkipUntil=diag_tickTime+0.4; true};
 // Tab or a Windows key: focus is leaving, and with it the key-up of what is held.
 if (_k in [15,219,220]) exitWith {FC_Keys=[]; FC_Down=[]; FC_VHeld=false; false};
 if (FC_End) exitWith {false};
 if (_k==68 && !FC_Campaign && FC_Running && !isMultiplayer) exitWith {FC_Menu=true; true};
 if (FC_Campaign && _k==38 && FC_Running) exitWith {call FC_Signal; true};
 if (!FC_Running) exitWith {false};
 if (_k==38 && FC_Twist=="Causeway") exitWith {(if (_this select 2) then {1} else {0}) call FC_Detonate; true};
 if (_k==47) exitWith {
  if (!FC_VHeld) then {FC_VHeld=true; FC_KeyTime=diag_tickTime; FC_Toggle=true};
  true
 };
 if (_k in FC_Keys) exitWith {true};
 if (FC_DirectId>=0) exitWith {
  if (_k==45) exitWith {FC_Keys set [count FC_Keys,_k]; FC_Seat call FC_DefensiveSmoke; true};
  if (_k in [28,156,46]) exitWith {
   FC_Keys set [count FC_Keys,_k];
   FC_Seat switchCamera (if (cameraView=="EXTERNAL") then {"GUNNER"} else {"EXTERNAL"}); true
  };
  if (_k in [17,31,30,32]) exitWith {FC_Keys set [count FC_Keys,_k]; true};
  false
 };
 if (_k in [21,22]) exitWith {
  FC_Keys set [count FC_Keys,_k]; [0,_k-21] call FC_Pick; true
 };
 // With Shift the same three keys aim a commander power.
 if (_k in [34,35,36] && {_this select 2}) exitWith {
  FC_Keys set [count FC_Keys,_k]; (_k-34) call FC_AimPower; true
 };
 if (_k in [34,35,36,37]) exitWith {
  private ["_kind","_wait"];
  FC_Keys set [count FC_Keys,_k]; FC_Aim=_k-34; _kind=FC_Aim;
  if (FC_Aim==3) then {_kind=3+(FC_Doc select 0)};
  _wait=ceil ((FC_Cool select 0 select FC_Aim)-diag_tickTime);
  if (_wait>0 || {FC_Aim==3 && {(_kind<3 || {([0,2] call FC_Producer)<0})}}) then {
   FC_Notice=if (_wait>0) then {format ["Ready in %1 s",_wait]} else {"Pick doctrine / build Yard"};
   FC_Aim=-1;
  } else {
   FC_Notice=format ["%1   %2 RP   /   Click target",FC_SupportNames select _kind,FC_Prices select _kind];
   if (_kind==7) then {FC_Inputs set [count FC_Inputs,[0,3,FC_Focus]]; FC_Aim=-1};
  };
  FC_NoticeEnd=diag_tickTime+2.5; true
 };
 if (_k in FC_ActionKeys) exitWith {
  FC_Keys set [count FC_Keys,_k]; FC_Inputs set [count FC_Inputs,_k]; true
 };
 // Shift+1 to 3 spends a waiting point first. Without one it picks a squad.
 if (_k in [2,3,4] && {_this select 2} && {!(_this select 3)} && {[0,_k-2] call FC_CanUnlock}) exitWith {
  FC_Keys set [count FC_Keys,_k]; [0,_k-2] call FC_Unlock; true
 };
 if (_k>=2 && _k<=9) exitWith {
  FC_Keys set [count FC_Keys,_k];
  if (_k<=6 && {_this select 3}) then {(_k-2) call FC_BindGroup} else {[_k-2,_this select 2] call FC_NumberKey};
  true
 };
 if (_k==57) exitWith {
  if (isNull (findDisplay 4500)) then {call FC_OpenCommand};
  _unit=FC_Selected call FC_Leader;
  if (_unit call FC_Ready) then {FC_Focus=getPosATL _unit}; true
 };
 if (_k==45) exitWith {call FC_Smoke; true};
 if (_k in [17,31,30,32,16,18]) exitWith {
  if (_k==30) then {FC_ADown=diag_tickTime};
  FC_Keys set [count FC_Keys,_k]; true
 };
 false
};
FC_KeyUp = {
 private ["_k"];
 _k=_this select 1;
 if (_k==47) then {FC_VHeld=false};
 if (_k==FC_SkipKey) then {FC_SkipKey=-1};
 if (FC_DirectId<0 && _k==30 && {_k in FC_Keys} && {diag_tickTime-FC_ADown<0.18}) then {
  FC_Flank=!FC_Flank; 1 call FC_FlashKey;
 };
 FC_Keys=FC_Keys-[_k]; false
};
