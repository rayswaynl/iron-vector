FC_Error="";
FC_MinFps=1000;
// A fatal error must never leave a silent frozen view. Say what broke and
// offer a restart. The proof only logs, because nobody is at the keyboard.
FC_Abort = {
 private ["_key","_next"];
 diag_log format ["IV_FC|G2|FAIL|reason=%1",FC_Error];
 diag_log "IV_DEMO|DONE|status=FAILED";
 FC_Running=false; onEachFrame {};
 if (FC_Proof || FC_Head) exitWith {};
 if (dialog) then {closeDialog 0};
 FC_Revive=false; _next=0;
 _key=(findDisplay 46) displayAddEventHandler ["KeyDown","if ((_this select 1)==19) then {FC_Revive=true}; false"];
 while {!FC_Revive} do {
  if (diag_tickTime>=_next) then {
   _next=diag_tickTime+6;
   titleText [format ["IRON VECTOR STOPPED\n\n%1\n\n[R]  RESTART MISSION",FC_Error],"PLAIN",0.01];
  };
  uiSleep 0.05;
 };
 (findDisplay 46) displayRemoveEventHandler ["KeyDown",_key];
 titleText ["","PLAIN",0.01];
 diag_log format ["IV_FC|RESTART|map=%1",FC_MapId];
 playMission ["",if (FC_Campaign) then {FC_Chapters select (FC_MapId-1)} else {FC_Scenarios select (FC_MapId-1)}];
};
// Move every absolute deadline by the length of a gap. Nothing cools down,
// builds, burns or times out while the game stands still.
FC_ShiftClocks = {
 private ["_gap","_s","_v"];
 _gap=_this;
 FC_Start=FC_Start+_gap; FC_LastTime=FC_LastTime+_gap; FC_TickAt=FC_TickAt+_gap; FC_Beat=FC_Beat+_gap;
 {_x set [0,(_x select 0)+_gap]; _x set [1,(_x select 1)+_gap]} forEach [FC_Shield,FC_ImpactAt];
 {_s=_x; for "_i" from 0 to 3 do {if ((_s select _i)>0) then {_s set [_i,(_s select _i)+_gap]}}} forEach FC_Cool;
 {if (count _x>0) then {_x set [2,(_x select 2)+_gap]}} forEach FC_Active;
 {if (count _x>0) then {_x set [1,(_x select 1)+_gap]}} forEach FC_Lances;
 {_x set [2,(_x select 2)+_gap]} forEach FC_Crates;
 for "_i" from 0 to 2 do {FC_Losses set [_i,(FC_Losses select _i)+_gap]};
 {
  _s=_x;
  if (count _s>0) then {
   {_s set [_x,(_s select _x)+_gap]} forEach [7,9,13,17];
   // Who gives way at a causeway, and the stop that was logged, wait as well.
   {if ((_s select _x)>0) then {_s set [_x,(_s select _x)+_gap]}} forEach [14,23,24];
  };
 } forEach FC_States;
 {{
  _v=_x;
  {_v setVariable [_x,(_v getVariable [_x,0])+_gap]} forEach ["fcReadyAt","fcSince","fcNextOrder","fcBurst","fcCreep"];
 } forEach _x} forEach FC_Forces;
 FC_NoticeEnd=FC_NoticeEnd+_gap; FC_RingUntil=FC_RingUntil+_gap; FC_InCombat=FC_InCombat+_gap;
 FC_NextFeel=FC_NextFeel+_gap; FC_NextKick=FC_NextKick+_gap; FC_NextTrigger=FC_NextTrigger+_gap;
 FC_NextHud=FC_NextHud+_gap; FC_Reproject=FC_Reproject+_gap; FC_MusicAt=FC_MusicAt+_gap;
 if (FC_FadeAt>=0) then {FC_FadeAt=FC_FadeAt+_gap};
 if (FC_CommsUntil>=0) then {FC_CommsUntil=FC_CommsUntil+_gap};
 if (FC_Campaign && {FC_Charge>=0}) then {FC_Charge=FC_Charge+_gap};
 FC_TurnLate=FC_TurnLate+_gap; _gap call FC_ShiftPromo;
};
FC_StopActor = {
 _this disableAI "MOVE"; doStop _this;
 _this disableAI "FSM"; _this disableAI "TARGET"; _this disableAI "AUTOTARGET";
 _this setBehaviour "CARELESS";
};
FC_OpenWorld = {
 enableSaving [false,false]; enableRadio false; showRadio false; showHUD false;
 setDate [2012,6,15,16,50]; FC_Cloud=0; 0 setOvercast 0; 0 setFog 0; 0 setRain 0;
 setViewDistance 750; setTerrainGrid 12.5; enableEnvironment false;
 createCenter east;
 west setFriend [east,0]; east setFriend [west,0];
 if (!FC_Head) then {player hideObject true; player setCaptive true};
 FC_Focus=[(FC_Grid select 0)+FC_Cols*FC_StepM/2,(FC_Grid select 1)+FC_Rows*FC_StepM/2,0];
 FC_Floor=getTerrainHeightASL FC_Focus;
 FC_Z=490; FC_Cam=objNull;
 if (FC_Head) exitWith {};
 if (!isNil "FC_ColorFx" && {FC_ColorFx>=0}) then {ppEffectDestroy FC_ColorFx};
 FC_ColorFx=ppEffectCreate ["ColorCorrections",1500];
 if (FC_ColorFx>=0) then {
  FC_ColorFx ppEffectEnable true;
  FC_ColorFx ppEffectAdjust [0.98,1.14,-0.01,[0,0,0,0],[1,1,1,1.18],[0.299,0.587,0.114,0]];
  FC_ColorFx ppEffectCommit 0;
 };
 FC_Cam="camera" camCreate [FC_Focus select 0,FC_Focus select 1,FC_Z];
 if (isNull FC_Cam) exitWith {FC_Error="camera"};
 FC_Cam cameraEffect ["INTERNAL","BACK"]; FC_Cam camCommand "manual off";
 showCinemaBorder false; cameraEffectEnableHUD false;
};

// [focus ATL, lift, azimuth, dt]. Smooth in ASL then compensate for the
// terrain under the eye when handing coordinates back to camSetPos.
FC_Pan = {
 private ["_to","_height","_az","_dt","_x0","_y0","_t","_tilt","_range","_eye","_floor"];
 if (FC_Head) exitWith {};
 _to=_this select 0; _height=_this select 1; _az=_this select 2; _dt=_this select 3;
 _x0=FC_Grid select 0; _y0=FC_Grid select 1;
 _t=1 min (2.6*_dt);
 FC_Focus set [0,(((FC_Focus select 0)*(1-_t)+(_to select 0)*_t) max _x0) min (_x0+FC_Cols*FC_StepM)];
 FC_Focus set [1,(((FC_Focus select 1)*(1-_t)+(_to select 1)*_t) max _y0) min (_y0+FC_Rows*FC_StepM)];
 _floor=getTerrainHeightASL FC_Focus;
 FC_Floor=FC_Floor+(_floor-FC_Floor)*(1 min (1.7*_dt));
 FC_Z=FC_Z+(_height-FC_Z)*(1 min (1.45*_dt));
 _tilt=0.84-((0.001*((FC_Z-70) max 0)) min 0.22);
 _range=FC_Z*_tilt;
 _eye=[(FC_Focus select 0)-_range*sin _az,(FC_Focus select 1)-_range*cos _az,0];
 _eye set [2,FC_Z+FC_Floor-(getTerrainHeightASL _eye)];
 FC_Cam camSetPos _eye;
 FC_Cam camSetTarget [FC_Focus select 0,FC_Focus select 1,FC_Floor-_floor+1];
 FC_Cam camSetFov 0.68;
 FC_Cam camCommit 0;
};

FC_CheckBaked = {
 private ["_probe","_pos","_yaw","_matches","_seen","_p","_error","_found","_miss","_span","_first"];
 _seen=[]; _miss=0; _first=[];
 _span=0.5*FC_StepM*sqrt (FC_Cols*FC_Cols+FC_Rows*FC_Rows);
 _matches=nearestObjects [FC_Focus,[],_span+30];
 {
  _probe=_x; _pos=_probe select 1; _yaw=_probe select 2;
  _found=objNull;
  {
   _p=getPosASL _x;
   _error=abs ((((getDir _x)-_yaw+540) mod 360)-180);
   if (abs ((_p select 0)-(_pos select 0))<1.2 && abs ((_p select 1)-(_pos select 1))<1.2 && abs ((_p select 2)-(_pos select 2))<1.2 && _error<2 && !(_x in _seen)) exitWith {_found=_x};
  } forEach _matches;
  if (isNull _found) then {
   _miss=_miss+1;
   if (_miss==1) then {_first=_probe};
  } else {_seen set [count _seen,_found]};
 } forEach FC_Probes;
 FC_BakedOk=_miss==0 && count _seen==FC_ObjectCount;
 diag_log format ["IV_FC|G2|BAKED|matched=%1|expected=%2|bakedOk=%3|firstMiss=%4|near=%5",count _seen,FC_ObjectCount,FC_BakedOk,_first,count _matches];
 if (!FC_BakedOk) then {FC_Error="baked position, height or heading"};
};
