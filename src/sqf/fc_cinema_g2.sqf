// In-engine cutscenes. One reel player drives the live camera from the frame
// callback: opening (3 shots), mid-mission turn (3 legs) and campaign finale.
// The world stays real. Hulls roll on real orders, and a turn never stops the
// battle: the player only lends us the camera.
//
// Path shot   ["path",seconds,[eye,eye,eye],[aim,aim],fov,fov]   points in ASL
// Hero shot   ["hero",seconds]    low camera ahead of a rolling hull
// Orbit shot  ["orbit",seconds]   low circle round the best crew
// Radio row   [second,cue,line]   Spark row [second,what,point,point or number]
FC_InScene=false; FC_Skip=false; FC_SkipKey=-1; FC_SkipUntil=0;
FC_TurnDue=-1; FC_TurnLate=0; FC_ReelKind=""; FC_Reel=[]; FC_Hero=objNull;
FC_CineLog=[]; FC_Rolls=[];
FC_CineReset = {
 FC_TurnDue=-1; FC_CineLog=[]; FC_Skip=false; FC_Rolls=[]; FC_Hero=objNull;
};
// The tables hold heights above ground. The reel runs in heights above sea.
FC_Raise = {[_this select 0,_this select 1,(getTerrainHeightASL _this)+(_this select 2)]};
FC_Lens = {
 private ["_e","_a","_g"];
 _e=_this select 0; _a=_this select 1; _g=getTerrainHeightASL _e;
 FC_Cam camSetPos [_e select 0,_e select 1,((_e select 2)-_g) max 1.1];
 FC_Cam camSetTarget [_a select 0,_a select 1,(_a select 2)-(getTerrainHeightASL _a)];
 FC_Cam camSetFov (_this select 2);
 FC_Cam camCommit 0;
};
FC_Blend = {
 private ["_a","_b","_f"];
 _a=_this select 0; _b=_this select 1; _f=_this select 2;
 [(_a select 0)+_f*((_b select 0)-(_a select 0)),(_a select 1)+_f*((_b select 1)-(_a select 1)),(_a select 2)+_f*((_b select 2)-(_a select 2))]
};
// Quadratic curve through the three eye points of a path shot.
FC_Curve = {
 private ["_p","_f"];
 _p=_this select 0; _f=_this select 1;
 [[_p select 0,_p select 1,_f] call FC_Blend,[_p select 1,_p select 2,_f] call FC_Blend,_f] call FC_Blend
};
FC_PathShot = {
 private ["_eyes","_aims"];
 _eyes=[]; _aims=[];
 {_eyes set [count _eyes,_x call FC_Raise]} forEach (_this select 1);
 {_aims set [count _aims,_x call FC_Raise]} forEach (_this select 2);
 ["path",_this select 0,_eyes,_aims,_this select 3,_this select 4]
};
// The command view of this moment as [eye, aim]. Same numbers as FC_Pan.
FC_HomeView = {
 private ["_range","_floor"];
 _range=0.63*FC_Z; _floor=getTerrainHeightASL FC_Focus;
 [[(FC_Focus select 0)-_range*sin FC_Yaw,(FC_Focus select 1)-_range*cos FC_Yaw,FC_Z+_floor],[FC_Focus select 0,FC_Focus select 1,_floor+1]]
};
// Before recording: stand on the first frame of the opening, so the engine
// streams exactly what the film starts with.
FC_CinemaStage = {
 private ["_shot"];
 _shot=(FC_Film select 0) call FC_PathShot;
 [_shot select 2 select 0,_shot select 3 select 0,_shot select 4] call FC_Lens;
 diag_log format ["IV_FC|CAMERA|%1|eye=%2|fov=%3",_this,FC_Film select 0 select 1 select 0,_shot select 4];
};

// A walled spot is no place for a camera. Count the blocked views to the hull.
FC_Shut = {
 private ["_v","_n","_at"];
 _v=_this select 0; _n=0; _at=getPosASL _v; _at set [2,(_at select 2)+1.6];
 {if (lineIntersects [_x,_at,_v]) then {_n=_n+1}} forEach (_this select 1);
 _n
};
// [hull, metres ahead, metres aside, height] in the fixed frame of the shot.
FC_Beside = {
 private ["_p","_a","_s"];
 _p=getPosASL (_this select 0); _a=_this select 1; _s=_this select 2;
 [(_p select 0)+_a*(FC_HeroAxis select 0)+_s*(FC_HeroAxis select 1),(_p select 1)+_a*(FC_HeroAxis select 1)-_s*(FC_HeroAxis select 0),(_p select 2)+(_this select 3)]
};
FC_HeroOpen = {
 private ["_v","_dir","_left","_right"];
 FC_Hero=objNull;
 {if (isNull FC_Hero && {(FC_HullUnits select (_x select 0)) call FC_Ready}) then {FC_Hero=FC_HullUnits select (_x select 0)}} forEach FC_Rolls;
 if (isNull FC_Hero) then {
  {if (isNull FC_Hero && {(FC_HullUnits select _x) call FC_Ready}) then {FC_Hero=FC_HullUnits select _x}} forEach [0,1,2,3,4,5,6,7];
 };
 _v=FC_Hero;
 if (isNull _v) exitWith {};
 _dir=_v getVariable ["fcDir",getDir _v]; FC_HeroAxis=[sin _dir,cos _dir];
 _left=[_v,[[_v,17,-3.2,1.8] call FC_Beside,[_v,9,-6,2.5] call FC_Beside]] call FC_Shut;
 _right=[_v,[[_v,17,3.2,1.8] call FC_Beside,[_v,9,6,2.5] call FC_Beside]] call FC_Shut;
 FC_HeroSide=if (_left<_right) then {-1} else {1};
};
FC_OrbitOpen = {
 private ["_v","_best","_from","_n","_views"];
 _v=FC_Hero; FC_HeroAxis=[0,1]; FC_OrbitAt=0; _best=99;
 if (isNull _v) exitWith {};
 for "_from" from 0 to 330 step 30 do {
  _views=[];
  {_views set [count _views,[_v,14*cos (_from+_x),14*sin (_from+_x),3.6] call FC_Beside]} forEach [0,25,50,75];
  _n=[_v,_views] call FC_Shut;
  if (_n<_best) then {_best=_n; FC_OrbitAt=_from};
 };
};
FC_ShotFrame = {
 private ["_row","_kind","_f","_g","_eye","_aim","_a"];
 _row=FC_Reel select (FC_ShotId-1); _kind=_row select 0;
 _f=((FC_ReelT-FC_ShotAt)/(_row select 1)) min 1; _g=_f*_f*(3-2*_f);
 if (_kind=="path") exitWith {
  [[_row select 2,_g] call FC_Curve,[_row select 3 select 0,_row select 3 select 1,_g] call FC_Blend,(_row select 4)+_g*((_row select 5)-(_row select 4))] call FC_Lens;
 };
 if (isNull FC_Hero) exitWith {};
 if (_kind=="hero") then {
  _eye=[FC_Hero,17-8*_f,(3.2+2.8*_f)*FC_HeroSide,1.8+0.7*_f] call FC_Beside;
  _aim=[FC_Hero,1.5,0,1.5] call FC_Beside;
  call FC_Dust;
 } else {
  _a=FC_OrbitAt+75*_f;
  _eye=[FC_Hero,(15-2.5*_f)*cos _a,(15-2.5*_f)*sin _a,3.4+1.2*_f] call FC_Beside;
  _aim=[FC_Hero,0,0,1.7] call FC_Beside;
 };
 [_eye,_aim,if (_kind=="hero") then {0.62} else {0.58}] call FC_Lens;
};
// Dust behind every rolling hull, from the draw budget all effects share.
FC_Dust = {
 private ["_v"];
 if (diag_tickTime<FC_NextDust) exitWith {};
 FC_NextDust=diag_tickTime+0.09;
 {
  _v=FC_HullUnits select (_x select 0);
  if (!isNull _v && {alive _v} && {(FC_States select (_x select 0) select 5)>3}) then {
   {[_v modelToWorld [_x,-3.8,0.3],[0,0,0.6],1.5,[1,3.6],[0.63,0.54,0.4,0.32]] call FC_Puff} forEach [-1.4,1.4];
  };
 } forEach FC_Rolls;
};
FC_Roll = {
 {[_x select 0,_x select 1,false] call FC_RequestOrder} forEach FC_Rolls;
 diag_log format ["IV_FC|ROLL|hulls=%1",count FC_Rolls];
};
FC_Spark = {
 private ["_what","_p","_to","_shell","_v"];
 _what=_this select 1; _p=+(_this select 2); _to=_this select 3;
 if (_what=="roll") exitWith {call FC_Roll};
 if (_what=="cue") exitWith {playSound _to};
 if (_what=="tracer") exitWith {
  _v=[((_to select 0)-(_p select 0))/0.34,((_to select 1)-(_p select 1))/0.34,((_to select 2)-(_p select 2))/0.34];
  [_p,[0,0,0.1],0.09,[1.4,2.6],[1,0.86,0.47,1]] call FC_Puff;
  [_p,_v,0.34,[0.42,0.3],[1,0.72,0.3,1]] call FC_Puff;
 };
 if (_what=="flash") exitWith {
  [_p,[0,0,0.4],0.13,[2.4,5],[1,0.82,0.42,1]] call FC_Puff;
  [_p,[0,0,2.2],1.5,[1.4,4.6],[0.33,0.3,0.27,0.6]] call FC_Puff;
 };
 if (_what=="smoke") exitWith {[_p,[0.5,0.3,1.5],4.4,[_to,2.6*_to,4*_to],[0.52,0.49,0.45,0.46]] call FC_Puff};
 if (_what=="black") exitWith {[_p,[0.6,0.3,3.6],5.6,[_to,2.6*_to,4.2*_to],[0.07,0.064,0.058,0.86]] call FC_Puff};
 if (_what=="fire") exitWith {[_p,[0,0,3.4],0.85,[_to,2.4*_to,2.9*_to],[1,0.42,0.08,0.95]] call FC_Puff};
 // A real shell, dropped the way Close Lance drops one. Only on a dead post.
 if (_what=="blast" && {count (nearestObjects [_p,["LandVehicle","Man"],18])==0}) then {
  _p set [2,60];
  _shell=createVehicle ["Sh_120_HE",_p,[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_shell];
  if (!isNull _shell) then {_shell setVelocity [0,0,-245]};
 };
};

// [kind, reel, radio rows, spark rows]. FC_InScene goes last: from that
// moment the frame callback owns everything below.
FC_CinemaStart = {
 if (FC_InScene) exitWith {};
 if (!isNull (findDisplay 4500)) then {closeDialog 0};
 FC_ReelKind=_this select 0; FC_Reel=_this select 1; FC_ReelRadio=_this select 2; FC_ReelSparks=_this select 3;
 FC_ReelT=0; FC_ReelAt=diag_tickTime; FC_ReelLast=FC_ReelAt; FC_ShotId=0; FC_ShotAt=0; FC_ShotEnd=0;
 FC_RadioId=0; FC_SparkId=0; FC_NextDust=0; FC_HeroAxis=[0,1]; FC_HeroSide=1; FC_OrbitAt=0;
 FC_Keys=[]; FC_Down=[]; FC_VHeld=false; FC_Aim=-1; FC_Skip=false;
 // Keep HUD rendering enabled so FC_CommsLayer (layer 8) shows speaking portraits
 // over the 16:9 cutscene while FC_HudVisible false hides layer 7 completely.
 FC_Toggle=false; cameraEffectEnableHUD true; showCinemaBorder false; false call FC_HudVisible;
 diag_log format ["IV_FC|CINEMA|START|kind=%1|ch=%2",FC_ReelKind,FC_MapId];
 FC_InScene=true;
};
// [cue, line, speaker, seconds].
FC_CinemaRadio = {
 if ((_this select 0)!="") then {(_this select 0) call FC_Accent};
 [_this select 2,_this select 1,_this select 3] call FC_CommsSay;
};
// A turn of the battle is called by the crew, also a barrage that comes for them.
FC_TurnVoice = {"vng_crew"};
// [kind of scene, beat from 1, cue].
FC_SceneVoice = {
 private ["_kind"];
 _kind=_this select 0;
 if (_kind=="open") exitWith {["vng_pilot","vng_cmd"] select ((_this select 1)-1)};
 if (_kind=="finale") exitWith {["vng_cmd","vng_crew"] select ((_this select 1)-1)};
 (_this select 2) call FC_TurnVoice
};
FC_CinemaFrame = {
 private ["_now","_row","_late"];
 _now=diag_tickTime;
 // A pause or a long frame stretches the reel. It never jumps through it. In a battle
 // the match loop moves the clock of the radio, outside one it is done here.
 _late=(_now-FC_ReelLast-0.1) max 0;
 if (!FC_Running && FC_CommsUntil>=0) then {FC_CommsUntil=FC_CommsUntil+_late};
 FC_ReelT=FC_ReelT+(((_now-FC_ReelLast) max 0) min 0.1); FC_ReelLast=_now;
 if (FC_Skip) exitWith {call FC_CinemaEnd};
 if (FC_ReelT>=FC_ShotEnd) then {
  if (FC_ShotId<count FC_Reel) then {
   _row=FC_Reel select FC_ShotId; FC_ShotId=FC_ShotId+1; FC_ShotAt=FC_ShotEnd; FC_ShotEnd=FC_ShotEnd+(_row select 1);
   if ((_row select 0)=="hero") then {call FC_HeroOpen};
   if ((_row select 0)=="orbit") then {call FC_OrbitOpen};
   diag_log format ["IV_FC|CINEMA|SHOT|id=%1|kind=%2",FC_ShotId,FC_ReelKind];
  } else {FC_ShotId=99};
 };
 if (FC_ShotId==99) exitWith {FC_ShotId=count FC_Reel; call FC_CinemaEnd};
 call FC_ShotFrame;
 if (FC_RadioId<count FC_ReelRadio && {FC_ReelT>=(FC_ReelRadio select FC_RadioId select 0)}) then {
  _row=FC_ReelRadio select FC_RadioId; FC_RadioId=FC_RadioId+1;
  [_row select 1,_row select 2,[FC_ReelKind,FC_RadioId,_row select 1] call FC_SceneVoice,5.5] call FC_CinemaRadio;
  diag_log format ["IV_FC|CINEMA|RADIO|beat=%1",FC_RadioId];
 };
 while {FC_SparkId<count FC_ReelSparks && {FC_ReelT>=(FC_ReelSparks select FC_SparkId select 0)}} do {
  _row=FC_ReelSparks select FC_SparkId; FC_SparkId=FC_SparkId+1; _row call FC_Spark;
 };
 // The match loop refills the draw budget during a battle, nobody else does.
 if (!FC_Running && _now>=FC_NextFeel) then {call FC_FeelTick};
};
// The one way out: end of the reel, a skip, or the timeout below. Everything the
// scene took goes back in the same frame.
FC_CinemaEnd = {
 private ["_ms"];
 if (!FC_InScene) exitWith {};
 FC_InScene=false; _ms=round (1000*(diag_tickTime-FC_ReelAt));
 call FC_CommsHide;
 showCinemaBorder false;
 [FC_Focus,FC_Z,FC_Yaw,1] call FC_Pan;
 cameraEffectEnableHUD true; true call FC_HudVisible;
 FC_Keys=[]; FC_Down=[]; FC_VHeld=false; FC_NextHud=0; FC_Reproject=diag_tickTime;
 FC_CineLog set [count FC_CineLog,[FC_ReelKind,FC_ShotId,_ms,FC_Skip]];
 diag_log format ["IV_FC|CINEMA|DONE|kind=%1|shots=%2|ms=%3|skipped=%4",FC_ReelKind,FC_ShotId,_ms,FC_Skip];
 // A skip before the roll cue: the company still drives to its places.
 if (FC_Error=="") then {
  while {FC_SparkId<count FC_ReelSparks} do {
   if ((FC_ReelSparks select FC_SparkId select 1)=="roll") then {call FC_Roll};
   FC_SparkId=FC_SparkId+1;
  };
 };
 if (FC_Running && FC_DirectId<0) then {call FC_OpenCommand};
};
// Scheduled callers wait here. If frames ever stop, the scene still closes. One
// long gap is a pause or alt-tab and costs 1.5 seconds of the limit at most.
FC_CinemaWait = {
 private ["_left","_last","_now"];
 _left=_this; _last=diag_tickTime;
 waitUntil {
  _now=diag_tickTime; _left=_left-(((_now-_last) max 0) min 1.5); _last=_now;
  !FC_InScene || FC_Error!="" || _left<0
 };
 call FC_CinemaEnd;
};

FC_CinemaOpen = {
 FC_Focus=+FC_Staging; FC_Z=118; FC_Yaw=0; FC_LastTime=diag_tickTime; FC_NextFeel=0;
 ["open",[(FC_Film select 0) call FC_PathShot,["hero",FC_Film select 1],(FC_Film select 2) call FC_PathShot],FC_Radio,FC_Sparks] call FC_CinemaStart;
 30 call FC_CinemaWait;
};
// A story turn. The number picks a row of FC_Turns. It waits for a player in
// the gunner seat, but not for long: then only the radio speaks.
FC_CinemaBeat = {FC_TurnDue=_this; FC_TurnLate=diag_tickTime+6};
FC_TurnTick = {
 private ["_turn","_home","_eyes","_aim","_fov","_hop"];
 if (FC_TurnDue<0 || FC_InScene) exitWith {};
 _turn=FC_Turns select FC_TurnDue;
 if (FC_DirectId>=0 || FC_Transition!="") exitWith {
  if (diag_tickTime>FC_TurnLate) then {
   FC_TurnDue=-1; [_turn select 3,_turn select 4,(_turn select 3) call FC_TurnVoice,5.5] call FC_CinemaRadio;
   diag_log format ["IV_FC|CINEMA|RADIOONLY|turn=%1",_turn select 0];
  };
 };
 FC_TurnDue=-1; _home=call FC_HomeView; _fov=0.56; _eyes=[]; _aim=(_turn select 2) call FC_Raise;
 {_eyes set [count _eyes,_x call FC_Raise]} forEach (_turn select 1);
 _hop={[_this select 0,[_this select 0,_this select 1,0.5] call FC_Blend,_this select 1]};
 ["beat",[
  ["path",0.75,[_home select 0,_eyes select 0] call _hop,[_home select 1,_aim],0.82,_fov],
  ["path",2,[_eyes select 0,_eyes select 1] call _hop,[_aim,_aim],_fov,_fov-0.08],
  ["path",0.75,[_eyes select 1,_home select 0] call _hop,[_aim,_home select 1],_fov-0.08,0.82]
 ],[[0.1,_turn select 3,_turn select 4]],_turn select 5] call FC_CinemaStart;
};
FC_BestCrew = {
 private ["_best","_v","_out"];
 _best=-1; _out=objNull;
 {
  _v=FC_HullUnits select _x;
  if (_v call FC_Ready && {(_v getVariable ["fcXP",0])>_best}) then {_best=_v getVariable ["fcXP",0]; _out=_v};
 } forEach [0,1,2,3,4,5,6,7];
 _out
};
FC_CinemaFinale = {
 private ["_reel"];
 FC_Hero=call FC_BestCrew; FC_Focus=if (isNull FC_Hero) then {+(FC_Rally select 1)} else {getPosATL FC_Hero}; FC_Focus set [2,0];
 FC_Z=118; FC_NextFeel=0;
 _reel=[(FC_Finale select 0) call FC_PathShot];
 _reel set [1,if (isNull FC_Hero) then {(FC_Finale select 1) call FC_PathShot} else {["orbit",FC_Finale select 1 select 0]}];
 ["finale",_reel,FC_Finale select 2,FC_Finale select 3] call FC_CinemaStart;
 15 call FC_CinemaWait;
};
