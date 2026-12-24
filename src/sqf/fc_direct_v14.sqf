// Gate 5 owns seat transitions. Keep the same gunner, group, hull, stores and camera.
FC_DirectId=-1; FC_Seat=objNull; FC_Parked=objNull;
FC_EnterMs=-1; FC_ExitMs=-1; FC_Transition="";
FC_VShots=0; FC_OtherEvents=0; FC_Restored=false;
FC_ReturnChecked=false; FC_AfterSectors=0; FC_AfterGroups=0;
FC_ProofTarget=objNull; FC_NextTrigger=0; FC_LastSeatPos=[1000,1000,0];

FC_Layer = {
 disableSerialization;
 private ["_disp","_ctrl","_fade"];
 _disp=uiNamespace getVariable "FC_HudDisplay";
 _fade=if (_this) then {1} else {0};
 {
  _ctrl=_disp displayCtrl _x;
  _ctrl ctrlSetFade _fade; _ctrl ctrlCommit 0;
 } forEach FC_CommandIds;
 _ctrl=_disp displayCtrl 441;
 _ctrl ctrlSetFade (1-_fade); _ctrl ctrlCommit 0;
};

FC_Strip = {
 disableSerialization;
 private ["_owners","_state","_label","_w","_ammo","_ready","_info","_ctrl","_arc"];
 _owners=[];
 {
  _state=_x select 3;
  _label=if (_state select 3) then {"!"} else {["-","1","2"] select (1+(_state select 0))};
  _owners set [count _owners,_label];
 } forEach FC_Sectors;
 _w=FC_Seat getVariable ["fcWeapon",""]; _ammo=FC_Seat ammo _w;
 _ready=if (_ammo<=0) then {"EMPTY"} else {if (diag_tickTime<(FC_Seat getVariable ["fcReadyAt",0])) then {"RELOAD"} else {"READY"}};
 _arc=FC_Seat getVariable ["fcArc","--"];
 _info=format ["%1 T%2    %3  %4 %5    %6    HULL %7%8",FC_Seat getVariable ["fcUnit",""],FC_Seat getVariable ["fcTier",0],_w,_ammo,_ready,_arc,ceil (100*(1-(FC_Seat getVariable ["fcTaken",0]))),"%"];
 _ctrl=(uiNamespace getVariable "FC_HudDisplay") displayCtrl 441;
 _ctrl ctrlSetText format ["%1    VP %2-%3   A%4 B%5 C%6     [V] COMMAND  [WASD] DRIVE  [LMB] FIRE  [C] OPTIC  [X] SMOKE",_info,ceil (FC_VP select 0),ceil (FC_VP select 1),_owners select 0,_owners select 1,_owners select 2];
 if (FC_Proof && _arc=="FLANK" && {ctrlText _ctrl!=""}) then {FC_ArcShown=true};
};

// The normal controller retains all other slots in its snapshot.
FC_AutoStep=FC_Step;
FC_Step = {
 private ["_s","_dt","_hull","_p","_yaw","_speed","_desired","_axis","_turn","_rate","_next","_cell"];
 _s=_this select 0;
 if ((_s select 1)!=FC_DirectId) exitWith {_this call FC_AutoStep};
 _dt=_this select 1; _hull=_s select 0; _p=getPosATL _hull;
 FC_LastSeatPos=_p;
 _speed=_s select 5; _axis=[17,31] call FC_Axis;
 _turn=([32,30] call FC_Axis)*(68-1.6*abs _speed);
 // Steering remains in hull space, independent of the live turret traverse.
 _yaw=((_hull getVariable ["fcDir",getDir _hull])+_turn*_dt+360) mod 360;
 _desired=(_axis*14) max -8;
 _rate=if (_desired*_speed<=0) then {19} else {10};
 _speed=(_speed+_rate*_dt) min ((_speed-_rate*_dt) max _desired);
 _next=[(_p select 0)+0.28*_speed*sin _yaw,(_p select 1)+0.28*_speed*cos _yaw,0];
 _cell=_next call FC_Cell;
 if (_cell<0 || {(FC_Blocked select _cell)==49 && _cell!=(_p call FC_Cell)}) then {_speed=0};
 _hull setVariable ["fcDir",_yaw]; _s set [5,_speed];
 [_hull,_p,_speed,_yaw] call FC_ApplyMotion;
};

FC_AutoGroup=FC_UpdateGroup;
FC_UpdateGroup = {
 if ((_this select 0)!=FC_Seat) then {_this call FC_AutoGroup};
};

// Player shots have native trigger, reload and ammunition. AI permission checks
// still govern every other shooter. Count events only after actual discharge.
FC_AutoFired=FC_Fired;
FC_Fired = {
 private ["_v","_before","_weapon","_mult","_cfg","_delay"];
 _v=vehicle (_this select 0);
 if (FC_DirectId<0 || {_v!=FC_Seat}) exitWith {
  _before=FC_Shots; _this call FC_AutoFired;
  if (FC_DirectId>=0 && FC_Shots>_before) then {FC_OtherEvents=FC_OtherEvents+1};
 };
 _weapon=_v getVariable ["fcWeapon",""];

 if (gunner _v!=player || {(_this select 1)!=_weapon} || {((_this select 4) call FC_AmmoKind)!=(_v getVariable ["fcAmmo",-1])}) exitWith {};
 FC_Shots=FC_Shots+1; _v setVariable ["fcShot",FC_Shots];
 _mult=(_v getVariable ["fcReload",1])*(_v call FC_Haste);
 if ((FC_Doc select 0)==0) then {_mult=_mult*0.85};
 if (_mult<1) then {_v setWeaponReloadingTime [player,_weapon,_mult]};
 _cfg=configFile >> "CfgWeapons" >> _weapon; _delay=getNumber (_cfg >> "reloadTime");
 if (isNumber (_cfg >> (_this select 3) >> "reloadTime")) then {_delay=getNumber (_cfg >> (_this select 3) >> "reloadTime")};
 _v setVariable ["fcReadyAt",diag_tickTime+_delay*_mult];
 _v call FC_Muzzle; FC_NextHud=0;
 if (!FC_Proof || {alive FC_ProofTarget && {[_v,FC_ProofTarget] call FC_Aligned}}) then {
  FC_VShots=FC_VShots+1;
 };
 diag_log format ["IV_FC|DIRECT|FIRED|weapon=%1|ammo=%2|shotsInV=%3",_weapon,_this select 4,FC_VShots];
};

FC_Enter = {
 private ["_start","_id","_hull","_gun"];
 _start=FC_KeyTime; _id=_this;
 if (_id<0 || _id>7 || FC_DirectId>=0 || !FC_Running) exitWith {};
 _hull=FC_HullUnits select _id;
 if (!(_hull call FC_Ready) || {!isNull (driver _hull)}) exitWith {};
 _gun=gunner _hull; FC_Seat=_hull; FC_DirectId=_id; FC_Parked=_gun;
 FC_Tickets set [_id,-1];
 FC_LastSeatPos=getPosATL _hull; FC_Keys=[]; FC_Flank=false;
 FC_Restored=false; FC_EnterMs=-1; FC_ExitMs=-1;
 if (!isNull (findDisplay 4500)) then {closeDialog 0};
 (group _gun) setCombatMode "BLUE"; [_hull,_gun] call FC_Hold;
 unassignVehicle _gun; moveOut _gun; _gun disableAI "TARGET"; _gun disableAI "MOVE";
 _gun allowDamage false; _gun hideObject true; _gun setPos [45,40,0];
 player setDir (getDir _hull); player hideObject false; player setCaptive false; player moveInGunner _hull;
 if (gunner _hull!=player || {!isNull (driver _hull)}) exitWith {FC_Error="direct seating"; call FC_Exit};
 _hull selectWeapon (_hull getVariable ["fcWeapon",""]);
 FC_Cam cameraEffect ["terminate","back"];
 _hull switchCamera "GUNNER";
 true call FC_Layer; call FC_Strip;
 FC_SwitchId=_id; FC_StartSwitch=_start; FC_Transition="ENTER";
};

// Detach before returning lethal aggregate damage to OA. This also protects
// the operator from a burning wreck if a Killed event precedes the next frame.
FC_Unseat = {
 unassignVehicle player; moveOut player; player setPos [25,25,0];
 player hideObject true; player setCaptive true;
};
FC_AutoDamage=FC_ArmorDamage;
FC_ArmorDamage = {
 private ["_amount"];

 _amount=_this call FC_AutoDamage;
 if (_amount>=1 && FC_DirectId>=0 && {(_this select 0)==FC_Seat} && {vehicle player==FC_Seat}) then {
  call FC_Unseat;
 };
 _amount
};

FC_Exit = {
 private ["_start","_hull","_gun","_id","_s","_p","_goal"];
 _start=if (FC_Toggle) then {FC_KeyTime} else {diag_tickTime};
 if (FC_DirectId<0) exitWith {};
 _hull=FC_Seat; _gun=FC_Parked; _id=FC_DirectId;
 _p=if (isNull _hull) then {+FC_LastSeatPos} else {getPosATL _hull};
 call FC_Unseat; player switchCamera "INTERNAL";
 FC_Keys=[]; FC_DirectId=-1; FC_Seat=objNull;
 if (alive _hull && {alive _gun}) then {
  _gun assignAsGunner _hull; _gun moveInGunner _hull; _gun disableAI "MOVE";
  _gun hideObject false; _gun allowDamage true;
  FC_Restored=gunner _hull==_gun && {isNull (driver _hull)};
  if (!FC_Restored) then {FC_Error="gunner restore"};
  _s=FC_States select _id; _s set [5,0]; _s set [14,0];
  _s set [6,_p]; _s set [7,_start]; _s set [11,_p];
  _hull setVariable ["fcDir",getDir _hull]; _hull setVariable ["fcPitch",0];
  if (count (_s select 3)>0) then {
   _goal=(FC_Orders select _id) select (_s select 2);
   [_id,_goal,false] call FC_RequestOrder;
  };
 };
 FC_Focus=_p; FC_Focus set [2,0];
 FC_Cam cameraEffect ["INTERNAL","BACK"]; showCinemaBorder false; cameraEffectEnableHUD true;
 FC_Floor=getTerrainHeightASL FC_Focus; 0 call FC_View; false call FC_Layer; FC_NextHud=0;
 call FC_OpenCommand;
 FC_SwitchId=_id; FC_StartSwitch=_start; FC_Transition="EXIT";
};

// Measure until the view and UI can actually be observed, including a frame
// boundary. A failed view switch cannot pass on the duration of a command.
FC_ObserveSwitch = {
 disableSerialization;
 private ["_ms","_disp","_ok","_pt"];
 if (FC_Transition=="") exitWith {};
 _ms=ceil ((diag_tickTime-FC_StartSwitch)*1000);
 _disp=uiNamespace getVariable "FC_HudDisplay";
 if (isNull _disp) exitWith {FC_Error="missing display"};
 _ok=false;
 if (FC_Transition=="ENTER") then {
  _ok=gunner FC_Seat==player && {cameraView=="GUNNER"} && {isNull driver FC_Seat} && {ctrlFade (_disp displayCtrl 441)<0.01} && {ctrlFade (_disp displayCtrl 100)>0.99};
  if (_ok) then {FC_EnterMs=_ms};
 } else {
  _pt=worldToScreen FC_Focus;
  _ok=vehicle player==player && {count _pt==2} && {abs ((_pt select 0)-0.5)<0.05} && {abs ((_pt select 1)-0.5)<0.05} && {ctrlFade (_disp displayCtrl 100)<0.01} && {ctrlFade (_disp displayCtrl 441)>0.99};
  if (_ok) then {
   FC_ExitMs=_ms;
   FC_ReturnChecked=FC_Restored && {alive FC_Parked} && {gunner (FC_HullUnits select FC_SwitchId)==FC_Parked};
  };
 };
 if (_ok) then {
  diag_log format ["IV_FC|DIRECT|%1|veh=%2|ms=%3",FC_Transition,FC_SwitchId,_ms];
  FC_Transition="";
 } else {
  if (_ms>=1000) then {
   if (FC_Proof) then {FC_Error="view timeout "+FC_Transition};
   diag_log format ["IV_FC|DIRECT|TIMEOUT|mode=%1",FC_Transition]; FC_Transition="";
  };
 };
};

// Servo on the live barrel, including any turret offset left by the AI.
FC_BearingError = {
 private ["_v","_a","_b","_axis","_bearing"];
 _v=_this select 0; _a=getPosATL _v; _b=aimPos (_this select 1);
 _axis=_v weaponDirection (_v getVariable ["fcWeapon",""]);
 _bearing=((_b select 0)-(_a select 0)) atan2 ((_b select 1)-(_a select 1));
 ((_bearing-((_axis select 0) atan2 (_axis select 1))+540) mod 360)-180
};
FC_Aligned = {abs (_this call FC_BearingError)<2.5};

FC_ProofAim = {
 private ["_v","_target","_delta","_weapon","_now","_yaw","_limit","_bAxis","_wantZ","_errZ","_pitch"];
 _v=FC_Seat; _target=FC_ProofTarget; _now=diag_tickTime;
 if (FC_EnterMs<0 || {!alive _target}) exitWith {};
 _weapon=_v getVariable ["fcWeapon",""];
 _delta=[_v,_target] call FC_BearingError; _limit=90*_this;
 _yaw=((_v getVariable ["fcDir",getDir _v])+((_delta max (-_limit)) min _limit)+360) mod 360;
 _v setVariable ["fcDir",_yaw];
 _bAxis=_v weaponDirection _weapon;
 _wantZ=(((aimPos _target) select 2)-((eyePos player) select 2))/((_v distance _target) max 1);
 _errZ=_wantZ-(_bAxis select 2);
 if (FC_Attempts>0) then {
  _pitch=(((_v getVariable ["fcPitch",0])+(((_errZ*57.3) max (-90*_this)) min (90*_this))) max -26) min 26;
  _v setVariable ["fcPitch",_pitch];
 } else {
  _errZ=0;
 };
 if (abs _delta>=1 || {abs _errZ>=0.03} || _now<FC_NextTrigger || {_now<(_v getVariable ["fcReadyAt",0])}) exitWith {};
 if (!([_v,_target,player] call FC_ClearShot)) exitWith {};
 _v selectWeapon _weapon;
 player reveal [_target,4]; player doWatch _target; player doTarget _target;
 if (FC_Attempts mod 2==0) then {_v fire _weapon} else {player action ["useWeapon",_v,player,0]};
 FC_Attempts=FC_Attempts+1; FC_NextTrigger=_now+0.18;
};
