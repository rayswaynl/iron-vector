// Roles 0 tank, 1 cannon or scout, 2 rocket, 3 MG, 4 rifle, 5 structure.
FC_Ready = {
 if (isNull _this || {!alive _this}) exitWith {false};
 if (_this getVariable ["fcBuilding",false]) exitWith {(_this getVariable ["fcHP",0])>0};
 if (_this isKindOf "Man") exitWith {vehicle _this==_this};
 alive (gunner _this)
};

// Distance to the footprint, not to the building origin. FC_Near includes
// every box within 20 m of a cell centre, even for an actor on a cell edge.
FC_InCover = {
 private ["_p","_cell","_found","_b","_dx","_dy","_c","_s","_u","_v"];
 _p=_this; _cell=_p call FC_Cell;
 if (_cell<0) exitWith {false};
 _found=false;
 {
  if ((FC_Cover select _x)==1) then {
   _b=FC_Boxes select _x;
   _dx=(_p select 0)-(_b select 0); _dy=(_p select 1)-(_b select 1);
   _c=_b select 4; _s=_b select 5;
   _u=0 max (abs (_dx*_c-_dy*_s)-(_b select 2));
   _v=0 max (abs (_dx*_s+_dy*_c)-(_b select 3));
   if (_u*_u+_v*_v<=36) then {_found=true};
  };
  if (_found) exitWith {};
 } forEach (FC_Near select _cell);
 _found
};

// An aimed shot counts as a hit once, whatever it sends: events per body part,
// splash on a whole squad, two hulls in a row. So hits never pass shots. Friendly
// fire, a shot nobody permitted and a round without a gunner never count.
FC_Landed = {
 private ["_src","_shot"];
 _src=_this select 1;
 if (!FC_Running || {isNull _src}) exitWith {false};
 _src=vehicle _src; _shot=_src getVariable ["fcShot",0];
 if (_shot<=(_src getVariable ["fcScored",0]) || {(_src getVariable ["fcSide",-1])!=1-((_this select 0) getVariable ["fcSide",-1])}) exitWith {false};
 _src setVariable ["fcScored",_shot];
 true
};

FC_InfantryDamage = {
 private ["_u","_key","_old","_new","_ammo","_src"];
 _u=_this select 0; _new=_this select 2;
 if (isNull _u) exitWith {_new};
 _key="fcPart."+(_this select 1);
 _old=if ((_this select 1)=="") then {damage _u} else {_u getVariable [_key,0]};
 _ammo=if (count _this>4) then {_this select 4} else {""};
 if (_ammo in (FC_Ammo select 3) && {_new>_old} && {getPosATL _u call FC_InCover}) then {
  _new=_old+0.5*(_new-_old);
 };
 if ((_this select 1)=="" && {_new>_old+0.02} && {[_u,_this select 3] call FC_Landed}) then {FC_FootHits=FC_FootHits+1};
 // Any part may kill him, so every part remembers whose round it was.
 if (_ammo in FC_RoundAmmo && {_new>_old}) then {
  _src=_this select 3;
  if (isNull _src || {_src==_u}) then {[_u,[_u,_ammo] call FC_BlastOn] call FC_Struck};
 };
 _u setVariable [_key,_new];
 _new
};

FC_HitArc = {
 private ["_a","_b","_bearing","_angle"];
 _a=_this select 0; _b=_this select 1;
 _bearing=((_b select 0)-(_a select 0)) atan2 ((_b select 1)-(_a select 1));
 _angle=abs (((_bearing-(_this select 2)+540) mod 360)-180);
 if (_angle<=(FC_Angles select 0)) exitWith {0};
 if (_angle<=(FC_Angles select 1)) exitWith {1};
 2
};

FC_AmmoKind = {
 if (_this=="Sh_81_HE") exitWith {5};
 if (_this in FC_StrikeAmmo) exitWith {6};
 if (_this in (FC_Ammo select 0)) exitWith {0};
 if (_this in (FC_Ammo select 1)) exitWith {1};
 if (_this in (FC_Ammo select 2)) exitWith {2};
 if (_this in (FC_Ammo select 4)) exitWith {4};
 -1
};

// A native smoke shell is a heavy emitter. One side throws two of them in a second
// and a half at most. Further hulls get a cloud from the shared draw budget. It
// stands for the twelve seconds in which FC_LockOn counts the smoke as fresh, so
// both kinds hide a hull equally well.
FC_SmokeSpan=1.5; FC_SmokeMost=2; FC_SmokeBurst=[[],[]]; FC_Clouds=[]; FC_CloudCount=0;
FC_SmokeCloud = {
 private ["_p"];
 _p=_this;
 {[[(_p select 0)+(_x select 0),(_p select 1)+(_x select 1),0.8],[0,0,0.25],12,[2.4,6.5,8.5],[0.85,0.86,0.87,0.48]] call FC_Puff} forEach [[0,0],[4,-2],[-4,2]];
};
FC_DefensiveSmoke = {
 private ["_v","_p","_dir","_shell","_s","_now","_thrown","_native"];
 _v=_this;
 if (isNull _v || {_v getVariable ["fcSmoked",false]}) exitWith {};
 _p=getPosATL _v; _dir=getDir _v; _p=[(_p select 0)+7*sin _dir,(_p select 1)+7*cos _dir,0.6];
 _s=(_v getVariable ["fcSide",0]) max 0; _now=diag_tickTime; _thrown=[];
 {if (_now-_x<FC_SmokeSpan) then {_thrown set [count _thrown,_x]}} forEach (FC_SmokeBurst select _s);
 _native=count _thrown<FC_SmokeMost;
 if (_native) then {
  _shell=createVehicle ["SmokeShell",_p,[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_shell];
  _native=!isNull _shell; if (_native) then {_thrown set [count _thrown,_now]; [_shell,14] call FC_SmokeFor};
 };
 FC_SmokeBurst set [_s,_thrown];
 if (!_native) then {
  FC_CloudCount=FC_CloudCount+1; _p call FC_SmokeCloud;
  // The second commander draws it on his own machine.
  if (FC_Coop) then {FC_Clouds set [count FC_Clouds,_p]};
 };
 ["iv_smoke",2] call FC_Cue; _v setVariable ["fcSmoked",true]; _v setVariable ["fcSmokeAt",_now]; FC_SmokeUsed=FC_SmokeUsed+1;
 diag_log format ["IV_FC|SMOKE|veh=%1|side=%2|kind=%3|t=%4",_v getVariable ["fcName",typeOf _v],_s,if (_native) then {"shell"} else {"cloud"},_now-FC_Start];
};

// OA supplies cumulative damage by selection, source in slot 3, ammo in 4.
// Own the aggregate only. Secondary selections cannot kill a track, gun or
// engine independently of the tuned hull HP. Each real shot is charged once.
FC_ArmorDamage = {
 private ["_v","_src","_kind","_arc","_old","_delta","_new","_now","_key","_last","_shot","_sid","_hostile","_shield","_lance","_row","_mark","_hard"];
 _v=_this select 0;
 if (isNull _v || {(_this select 1)!=""}) exitWith {0};
 _old=_v getVariable ["fcTaken",0];
 if (!FC_Running || {_old>=1} || {count _this<5} || {(_this select 2)<=_old}) exitWith {_old};
 _kind=(_this select 4) call FC_AmmoKind;
 if (_kind<0) exitWith {_old};
 _shield=if (diag_tickTime<(FC_Shield select (_v getVariable ["fcSide",0]))) then {0.5} else {1};
 _lance=[_v,_this select 4] call FC_LanceContact;
 if (_lance || _kind>=5) exitWith {
  _now=diag_tickTime; _row=[_v,_this select 4] call FC_BlastOn;
  _delta=if (_lance) then {0.27} else {0.055};
  // A strike round hurts hulls inside its own reach, each of them once.
  _mark=if (count _row>0 && {(_row select 0 select 8)>0}) then {_row select 0} else {[]};
  if (count _mark>0) then {_delta=if ((_row select 1)<=(_mark select 4)) then {_mark select 8} else {0}};
  if (_kind==6 && {count _row==0}) then {_delta=0};
  if (_delta==0 || {_now-(_v getVariable ["fcMortarAt",-1])<0.1}) exitWith {_old};
  _v setVariable ["fcMortarAt",_now];
  _delta=_delta*_shield*(_v getVariable ["fcArmor",1]); _new=1 min (_old+_delta);
  [_v,objNull,1,_this select 4] call FC_Impact;
  [_v,_row] call FC_Struck;
  if (count _mark>0) then {(_mark select 9) set [count (_mark select 9),_v]; [_v,_mark,_delta,1-_new] call FC_StrikeLog};
  _v setVariable ["fcTaken",_new]; ["iv_hit_front",4] call FC_Cue; _new
 };
 if (_kind==4 && {(_v getVariable ["fcArmor",1])<3}) exitWith {["iv_ricochet",1] call FC_Cue; _old};
 _src=_this select 3;
 if (isNull _src) exitWith {_old};
 _src=vehicle _src;
 if (isNull _src || {_src==_v}) exitWith {_old};
 _sid=_src getVariable ["fcId",-1];
 _key="fcImpact."+str _sid; _now=diag_tickTime;
 _last=_v getVariable [_key,[-1,-10]]; _shot=_src getVariable ["fcShot",0];
 if ((_shot>0 && {(_last select 0)==_shot}) || {_now-(_last select 1)<0.08}) exitWith {_old};
 _v setVariable [_key,[_shot,_now]];
 _arc=[getPosATL _v,getPosATL _src,getDir _v] call FC_HitArc;
 _delta=(FC_Damage select _kind) select _arc;
 _delta=_delta*_shield*(_v getVariable ["fcArmor",1]);
 _hard=_arc==0 && {_now<(_v getVariable ["fcHard",-1])};
 if (_arc==0) then {_delta=_delta*(_v getVariable ["fcPlate",1])*(if (_hard) then {0.75} else {1})};
 if (_hard) then {FC_HardHits=FC_HardHits+1};
 if (_kind<2 && {_now<(_src getVariable ["fcOver",-1])}) then {_delta=_delta*1.25};
 [_v,_src,_arc,_this select 4] call FC_Impact;
 _new=1 min (_old+_delta); _v setVariable ["fcTaken",_new];
 _hostile=(_src getVariable ["fcSide",-1])!=(_v getVariable ["fcSide",-1]);
 if (_hostile && _sid>=0) then {
  _v setVariable ["fcLastSrc",_src]; _v setVariable ["fcStruck",[]];
  if (FC_Campaign && FC_MapId==4 && {(_src getVariable ["fcUnit",""])=="Apex Heavy"} && {(_v getVariable ["fcUnit",""])=="Siege Track"}) then {
   if (!FC_Duel) then {diag_log format ["IV_FC|DUEL|src=%1|target=%2",typeOf _src,typeOf _v]};
   FC_Duel=true;
  };
  FC_InCombat=_now+12;
  [["iv_hit_front","iv_hit_flank","iv_hit_rear"] select _arc,4] call FC_Cue;
  if (_new>=0.75 && _old<0.75 && {(_v getVariable ["fcSide",-1])==0}) then {["iv_low",4] call FC_Cue};
  if ([_v,_src] call FC_Landed) then {
   FC_Hits set [_arc,(FC_Hits select _arc)+1];
  };
 };
 if (_now>=(_v getVariable ["fcLogAt",0]) || _new>=1) then {
  _v setVariable ["fcLogAt",_now+0.2];
  diag_log format ["IV_FC|HIT|tgt=%1|src=%2|arc=%3|dmg=%4|hp=%5|hard=%6",_v getVariable ["fcName",typeOf _v],_src getVariable ["fcName",typeOf _src],["FRONT","FLANK","REAR"] select _arc,_delta,1-_new,_hard];
 };
 if (!FC_Scripted && _v!=FC_Seat && _new>0.4 && _new<1 && {(_v getVariable ["fcRole",-1])<2}) then {_v call FC_DefensiveSmoke};
 _new
};

// Every death in a battle is booked here once, with one line. KILL is a hostile
// claim: those lines are FC_Kills. LOSS is a death by own fire or by nobody known.
// The own side's KILL and LOSS lines together are FC_Fallen.
// A round from the sky has no gunner: the engine names nobody, or the victim. The
// side that called it takes the kill, unless a gun hit him last.
FC_Killed = {
 private ["_dead","_src","_claim","_hero","_i","_side"];
 _dead=_this select 0; _src=_this select 1;
 if (!FC_Running || {isNull _dead} || {_dead getVariable ["fcCounted",false]}) exitWith {};
 _dead setVariable ["fcCounted",true]; _side=_dead getVariable ["fcSide",-1];
 if (_side==0) then {FC_Fallen=FC_Fallen+1};
 if (!isNull _src) then {_src=vehicle _src; if (_src==_dead) then {_src=objNull}};
 _claim=if (isNull _src) then {_dead call FC_ClaimOf} else {""};
 if (isNull _src && _claim=="") then {_src=_dead getVariable ["fcLastSrc",objNull]};
 if (!isNull _src && {(_src getVariable ["fcSide",-1])==1-_side}) then {_claim=_src getVariable ["fcName",typeOf _src]};
 if (_claim=="") exitWith {
  diag_log format ["IV_FC|LOSS|tgt=%1|src=%2",_dead getVariable ["fcName",typeOf _dead],if (!isNull _src && {(_src getVariable ["fcSide",-1])==_side}) then {_src getVariable ["fcName",typeOf _src]} else {"unknown"}];
 };
 FC_Kills=FC_Kills+1;
 _hero=FC_DirectId>=0 && {!isNull _src} && {_src==FC_Seat};
 [_dead,_src,_hero] call FC_Credit;
 [1-(_dead getVariable ["fcSide",-1]),_dead call FC_WorthOf,"kill"] call FC_Earn;
 [if (_hero) then {"iv_v_kill"} else {"iv_kill"},5] call FC_Cue;
 if ((_dead getVariable ["fcSide",0])==1) then {
  _i=-1; {_i=_i+1; if (_dead distance _x<85) then {FC_Losses set [_i,diag_tickTime+35]}} forEach FC_Rally;
 };
 diag_log format ["IV_FC|KILL|tgt=%1|src=%2",_dead getVariable ["fcName",typeOf _dead],_claim];
};

// View tests use ASL endpoints and ignore only the two actors in the shot.
FC_ClearShot = {
 private ["_unit","_enemy","_gun","_eye","_aim"];
 _unit=_this select 0; _enemy=_this select 1; _gun=_this select 2;
 if (isNull _gun || {isNull _enemy} || {isNull _unit}) exitWith {false};
 if (_unit distance _enemy>FC_SightMax) exitWith {false};
 _eye=eyePos _gun; _aim=aimPos _enemy;
 !(terrainIntersectASL [_eye,_aim]) && {!(lineIntersects [_eye,_aim,_unit,_enemy])}
};

FC_BestTarget = {
 private ["_u","_gun","_role","_team","_limit","_best","_pick","_r","_d","_score"];
 _u=_this select 0; _gun=_this select 1; _role=_this select 2;
 if (isNull _u || {isNull _gun}) exitWith {objNull};
 _team=_u getVariable ["fcSide",-1]; _limit=FC_Range select _role;
 _pick=_u getVariable ["fcAttackGate",objNull];
 if (_role<=2 && {(_u getVariable ["fcAmmo",-1])!=4} && {!isNull _pick} && {_u distance _pick<=_limit} && {[_u,_pick,_gun] call FC_ClearShot}) exitWith {_pick};
 _best=10000; _pick=objNull;
 {
  if (!isNull _x && {alive _x}) then {
   _d=_u distance _x;
   if (_d<=_limit && {_x call FC_Ready}) then {
    _r=_x getVariable ["fcRole",4]; _score=10000;
    if (_r==5) then {
     _score=(_x getVariable ["fcPriority",600])+_d;
    } else {
     if (_role==0 && _r<2) then {_score=200*_r+_d};
     if (_role==1) then {_score=_d+([400,0,120,160,160] select _r)};
     if (_role==2 && _r<2) then {_score=_d};
     if (_role>=3 && _r>=2) then {_score=_d};
    };
    if (_team==1 && FC_Level==2 && {_x==FC_FocusFire} && _score<10000) then {_score=_score-350};
    if ((_u getVariable ["fcAmmo",-1])==4 && {_r==5 || {_r<2 && {(_x getVariable ["fcArmor",1])<3}}}) then {_score=10000};
    if (_score<_best && {[_u,_x,_gun] call FC_ClearShot}) then {_best=_score; _pick=_x};
   };
  };
 } forEach (FC_Forces select (1-_team));
 _pick
};

// The AI can already have a burst in the queue when LOS is lost. Recheck
// permission on the actual Fired event. Never create or steer a replacement.
FC_Fired = {
 private ["_u","_target","_role","_gun","_now","_ok","_burst","_round","_ammo","_window","_assigned"];
 _u=_this select 0;
 if (isNull _u) exitWith {};
 _u=vehicle _u;
 if (isNull _u) exitWith {};
 _target=_u getVariable ["fcTarget",objNull]; _role=_u getVariable ["fcRole",4];
 _gun=if (_role<2) then {gunner _u} else {_u};
 _now=diag_tickTime; _burst=_now<(_u getVariable ["fcBurst",0]);
 _ammo=_this select 4;
 _ok=FC_Running && {_u call FC_Ready} && {_target call FC_Ready} &&
     {_u distance _target<=(FC_Range select _role)} &&
     {_burst || _now>=(_u getVariable ["fcReadyAt",0])} &&
     {[_u,_target,_gun] call FC_ClearShot};
 if (_ok) then {
  _ok=if (_role<=2) then {(_ammo call FC_AmmoKind)==(_u getVariable ["fcAmmo",_role])} else {_ammo in (FC_Ammo select 3)};
 };
 if (_ok) then {
  _assigned=assignedTarget _gun;
  if (!isNull _assigned && {vehicle _assigned!=_target}) then {_ok=false};
 };
 if (!_ok) exitWith {
  FC_HeldShots=FC_HeldShots+1;
  if (count _this>6 && {typeName (_this select 6)=="OBJECT"}) then {
   _round=_this select 6;
   if (!isNull _round) then {deleteVehicle _round};
  };
 };
 FC_Shots=FC_Shots+1; _u setVariable ["fcShot",FC_Shots];
 if (_role<2) then {_u call FC_Muzzle};
 if (!_burst) then {
  _window=if (_role==3) then {0.34} else {if (_role==4) then {0.12} else {0}};
  _u setVariable ["fcBurst",_now+_window];
  private ["_delay","_mult"];
  _delay=FC_Cadence select _role; _mult=(_u getVariable ["fcReload",1])*(_u call FC_Haste);
  if (_mult<1) then {_delay=_delay*_mult; _u setWeaponReloadingTime [_gun,_this select 1,_mult]};
  if (_role==2 && {(FC_Doc select (_u getVariable ["fcSide",0]))==3} && {getPosATL _u call FC_InCover}) then {
   _delay=_delay*0.8; _u setWeaponReloadingTime [_u,_this select 1,0.8];
  };
  _u setVariable ["fcReadyAt",_now+_delay]; FC_InCombat=_now+9;
  if (_role<2) then {(group _gun) setCombatMode "BLUE"};
 };
};

FC_Hold = {
 private ["_u","_gun"];
 _u=_this select 0; _gun=_this select 1;
 if (isNull _u || {isNull _gun}) exitWith {};
 _gun doTarget objNull; _gun doWatch objNull; _gun disableAI "TARGET";
 _u setVariable ["fcTarget",objNull]; _u setVariable ["fcBurst",0];
 _u setVariable ["fcAiming",false];
};

// Called for one fire team after another. Return whether this shooter needs
// the group trigger open. A cooling tank keeps tracking its assigned target.
FC_FireControl = {
 private ["_u","_role","_gun","_target","_now","_ready","_weapon","_new","_tracking","_dir","_a","_b","_dx","_dy","_len"];
 _u=_this;
 if (isNull _u || {!(_u call FC_Ready)}) exitWith {false};
 _role=_u getVariable ["fcRole",4]; _now=diag_tickTime;
 _gun=if (_role<2) then {gunner _u} else {_u};
 _target=[_u,_gun,_role] call FC_BestTarget;
 _tracking=_u getVariable ["fcAiming",false];
 if (isNull _target) exitWith {
  if (_tracking) then {[_u,_gun] call FC_Hold};
  false
 };
 _new=!_tracking || {_target!=(_u getVariable ["fcTarget",objNull])};
 _weapon=_u getVariable ["fcWeapon",""];
 if (_new) then {
  _u setVariable ["fcTarget",_target]; _u setVariable ["fcAiming",true];
  _u setVariable ["fcSince",_now]; _u setVariable ["fcNextOrder",0]; _u setVariable ["fcBurst",0];
  _gun enableAI "TARGET";
  _gun reveal [_target,4]; _gun doWatch _target; _gun doTarget _target;
  if (_weapon!="") then {_u selectWeapon _weapon};
 };
 _ready=_now>=(_u getVariable ["fcReadyAt",0]);
 if (_ready && _now>=(_u getVariable ["fcNextOrder",0])) then {
  _u setVariable ["fcNextOrder",_now+0.45];
  if (_weapon!="") then {_u selectWeapon _weapon};
  (group _gun) setCombatMode "YELLOW";
  _gun reveal [_target,4]; _gun doTarget _target; _gun doFire _target;
  // A gunner may decline a short-range order. Only release the actual
  // selected barrel when the turret has traversed to the target bearing.
  if (_role<2 && {_now-(_u getVariable ["fcSince",_now])>1.2} && {_now>=(_u getVariable ["fcReadyAt",0])}) then {
   _dir=_u weaponDirection _weapon; _a=getPosATL _u; _b=getPosATL _target;
   _dx=(_b select 0)-(_a select 0); _dy=(_b select 1)-(_a select 1);
   _len=sqrt (_dx*_dx+_dy*_dy)*sqrt ((_dir select 0)^2+(_dir select 1)^2);
   if (_len>1 && (_dir select 0)*_dx+(_dir select 1)*_dy>0.9985*_len) then {
    if (_target getVariable ["fcBuilding",false]) then {
     _u fire _weapon;
    } else {_u fireAtTarget [_target,_weapon]};
   };
  };
 };
 _ready || _now<(_u getVariable ["fcBurst",0])
};

FC_UpdateGroup = {
 private ["_open","_group","_gun"];
 _open=false; _group=grpNull;
 {
  if (!isNull _x && {_x call FC_Ready}) then {
   _gun=if (_x isKindOf "Man") then {_x} else {gunner _x};
   _group=group _gun;
   if (_x call FC_FireControl) then {_open=true};
  };
 } forEach _this;
 if (!_open && {!isNull _group}) then {_group setCombatMode "BLUE"};
};

// A squad already on its spot has no order left to repeat.
FC_SquadHome = {
 private ["_route","_line"];
 _route=_this select 1;
 if (count _route==0 || {(_this select 2)<(count _route)-1}) exitWith {false};
 _line=_route select ((count _route)-1);
 ({alive _x && {_x distance [_line select 0,_line select 1,0]>9}} count (_this select 0))==0
};
// Engine pathfinding may take a soldier through a moat corner. Remember his last
// dry spot and put him back there, up to two metres closer to the dry line he
// left, so the same shortcut cannot hold him on the bank. True if he was wet.
FC_KeepDry = {
 private ["_u","_a","_b","_p","_safe","_dx","_dy","_f","_q","_d"];
 _u=_this select 0; _a=_this select 1; _b=_this select 2;
 if (FC_WaterMaxZ<0 || {isNull _u} || {!alive _u}) exitWith {false};
 _p=getPosATL _u;
 if (getTerrainHeightASL _p>FC_WaterMaxZ+0.3 && {_p call FC_Dry}) exitWith {_u setVariable ["fcSafe",_p]; false};
 _safe=_u getVariable ["fcSafe",[]];
 if (count _safe==0) exitWith {true};
 _dx=(_b select 0)-(_a select 0); _dy=(_b select 1)-(_a select 1);
 _f=(((_safe select 0)-(_a select 0))*_dx+((_safe select 1)-(_a select 1))*_dy)/((_dx*_dx+_dy*_dy) max 0.01);
 _f=(_f max 0) min 1;
 _dx=(_a select 0)+_f*_dx-(_safe select 0); _dy=(_a select 1)+_f*_dy-(_safe select 1);
 _d=(sqrt (_dx*_dx+_dy*_dy)) max 2;
 _q=[(_safe select 0)+2*_dx/_d,(_safe select 1)+2*_dy/_d,_safe select 2];
 if (getTerrainHeightASL _q>FC_WaterMaxZ+0.3 && {_q call FC_Dry}) then {_safe=_q};
 _u setPosATL _safe; _u setVariable ["fcSafe",_safe]; FC_FootFix=FC_FootFix+1;
 true
};
// The engine keeps a soldier out of every 16 metre square that touches water, if
// only with its edge, and a dry deck in it included: he stops dead at its edge or walks around the moat.
// Four of the ten decks of Crown Basin lie in such squares only.
FC_Refused = {
 private ["_cx","_cy","_i","_v"];
 if (count FC_RefusedMap==0) exitWith {false};
 _cx=floor ((_this select 0)/16)-12; _cy=floor ((_this select 1)/16)-19;
 if (_cx<0 || {_cy<0} || {_cx>39} || {_cy>25}) exitWith {false};
 _i=40*_cy+_cx; _v=FC_RefusedMap select _i;
 if (_v<0) then {
  _v=0; _cx=16*(_cx+12); _cy=16*(_cy+19);
  {
   if (getTerrainHeightASL [_cx+(_x select 0),_cy+(_x select 1)]<=FC_WaterMaxZ) exitWith {_v=1};
  } forEach [[0,0],[8,0],[16,0],[0,8],[8,8],[16,8],[0,16],[8,16],[16,16]];
  FC_RefusedMap set [_i,_v];
 };
 _v==1
};
// The last place on the way from here to there that the engine still walks to.
// Empty when it walks the whole way.
FC_Brink = {
 private ["_a","_b","_dx","_dy","_d","_n","_i","_f","_out"];
 _a=_this select 0; _b=_this select 1; _out=[];
 if (count FC_RefusedMap==0) exitWith {_out};
 _dx=(_b select 0)-(_a select 0); _dy=(_b select 1)-(_a select 1); _d=sqrt (_dx*_dx+_dy*_dy); _n=(ceil (_d/3)) max 1;
 for "_i" from 0 to _n do {
  _f=_i/_n;
  if (count _out==0 && {[(_a select 0)+_f*_dx,(_a select 1)+_f*_dy] call FC_Refused}) then {
   _f=((_i-1) max 0)/_n; _out=[(_a select 0)+_f*_dx,(_a select 1)+_f*_dy,0];
  };
 };
 _out
};
// From there the script walks him, a small step every frame, at the pace of a run.
FC_Lift = {
 private ["_u","_p"];
 _u=_this select 0; _p=getPosATL _u;
 _u setVariable ["fcLift",true]; _u setVariable ["fcTo",_this select 1]; _u setVariable ["fcLeg",[_this select 2,_this select 3]];
 doStop _u;
 FC_Walkers set [count FC_Walkers,[_u,_p select 0,_p select 1,diag_tickTime]];
};
FC_LiftTick = {
 private ["_keep","_now","_u","_to","_leg","_a","_b","_p","_px","_py","_dx","_dy","_d","_f","_step","_q","_row"];
 _now=diag_tickTime; _keep=[];
 {
  _row=_x; _u=_row select 0;
  if (!isNull _u && {alive _u} && {_u getVariable ["fcLift",false]}) then {
   _to=_u getVariable "fcTo"; _px=_row select 1; _py=_row select 2; _p=getPosATL _u;
   // Something else moved him: go on from where he is.
   if (abs ((_p select 0)-_px)+abs ((_p select 1)-_py)>2) then {_px=_p select 0; _py=_p select 1};
   _dx=(_to select 0)-_px; _dy=(_to select 1)-_py; _d=sqrt (_dx*_dx+_dy*_dy);
   _step=(4.4*((_now-(_row select 3)) min 0.2)) min _d;
   if (_d>0.2) then {
    _q=[_px+_step*_dx/_d,_py+_step*_dy/_d,0];
    if (!([_px+2*_dx/_d,_py+2*_dy/_d,0] call FC_Dry)) then {
     // Too close to the edge: first to the dry line of this leg.
     _leg=_u getVariable "fcLeg"; _a=_leg select 0; _b=_leg select 1;
     _dx=(_b select 0)-(_a select 0); _dy=(_b select 1)-(_a select 1);
     _f=(((_px-(_a select 0))*_dx+(_py-(_a select 1))*_dy)/((_dx*_dx+_dy*_dy) max 0.01)+2/((sqrt (_dx*_dx+_dy*_dy)) max 2)) max 0 min 1;
     _dx=(_a select 0)+_f*_dx-_px; _dy=(_a select 1)+_f*_dy-_py; _d=(sqrt (_dx*_dx+_dy*_dy)) max 0.01; _step=_step min _d;
     _q=[_px+_step*_dx/_d,_py+_step*_dy/_d,0];
    };
    _px=_q select 0; _py=_q select 1; _u setDir (_dx atan2 _dy); _u setPosATL _q;
    if (animationState _u!="amovpercmevasraswrfldf") then {_u playMoveNow "AmovPercMevaSrasWrflDf"};
   };
   _keep set [count _keep,[_u,_px,_py,_now]];
  };
 } forEach FC_Walkers;
 FC_Walkers=_keep;
};
FC_TeamTick = {
 private ["_team","_members","_route","_idx","_now","_final","_line","_i","_slot","_dest","_left","_refresh","_close","_back","_wet","_p","_reach","_brink","_ahead"];
 _team=_this select 0; _now=_this select 1;
 _members=_team select 0; _route=_team select 1; _idx=_team select 2;
 if (_idx>=count _route) exitWith {};
 // The dry line of this leg runs from the row behind, or the start, to the row ahead.
 _line=_route select _idx; _back=if (_idx>0) then {_route select (_idx-1)} else {_team select 6};
 if (_now<(_team select 3)) exitWith {{[_x,_back,_line] call FC_KeepDry} forEach _members};
 if (count _team>5 && {count (_team select 5)>0}) exitWith {
  {[_x,_back,_line] call FC_KeepDry} forEach _members;
  if (!((_team select 5) call FC_HullsPass)) then {_team set [3,_now+1.3*(_team select 5 select 2)]; _team set [5,[]]};
 };
 _final=_idx==(count _route)-1;
 _refresh=_now>=(_team select 4); _i=0; _left=0; _reach=_line select 4;
 // The engine lets a man stop some metres short of his spot. Two seconds after the
 // first man is there the row grows by two metres a second, so nobody waits forever.
 if (!_final && {(_team select 7)>0}) then {_reach=_reach max ((2*(_now-(_team select 7)-2)) min 60)};
 {
  if (!isNull _x && {alive _x}) then {
   _slot=1.8*(_i-0.5*((count _members)-1));
   _dest=[(_line select 0)+_slot*(_line select 2),(_line select 1)+_slot*(_line select 3),0];
   _wet=[_x,_back,_line] call FC_KeepDry;
   _close=_x distance _dest<=_reach;
   if (!_final && {(_team select 7)==0} && {_x distance _dest<=(_line select 4)+4}) then {_team set [7,_now max 0.01]};
   // On a straight stretch a man beyond the stone is through, however far beside it.
   if (!_close && !_wet && !_final && (_line select 4)==7) then {
    _p=getPosATL _x;
    _close=((_p select 0)-(_dest select 0))*(_line select 2)+((_p select 1)-(_dest select 1))*(_line select 3)>0;
   };
   if (_close) then {
    if (_x getVariable ["fcLift",false]) then {_x setVariable ["fcLift",false]};
    if (_final && {!(_x getVariable ["fcDugIn",false])}) then {
     doStop _x; _x setUnitPos "MIDDLE"; _x setVariable ["fcDugIn",true];
    };
   } else {
    _left=_left+1;
    _p=getPosATL _x;
    if (_x getVariable ["fcLift",false]) then {
     _x setVariable ["fcTo",_dest]; _x setVariable ["fcLeg",[_back,_line]];
     _ahead=6/((_x distance _dest) max 6);
     _ahead=[(_p select 0)+_ahead*((_dest select 0)-(_p select 0)),(_p select 1)+_ahead*((_dest select 1)-(_p select 1))];
     if (!(_p call FC_Refused) && {!(_ahead call FC_Refused)}) then {
      _brink=[_p,_dest] call FC_Brink; _x setVariable ["fcLift",false]; _x setVariable ["fcBrink",_brink];
      _x doMove (if (count _brink>0) then {_brink} else {_dest});
     };
    } else {
     if (_refresh || _wet) then {
      _brink=[_p,_dest] call FC_Brink; _x setVariable ["fcBrink",_brink]; _x setVariable ["fcDugIn",false];
      _x doMove (if (count _brink>0) then {_brink} else {_dest});
     };
     // He may stop some metres short of the brink as well.
     _brink=_x getVariable ["fcBrink",[]];
     if (count _brink>0 && {_x distance _brink<6}) then {[_x,_dest,_back,_line] call FC_Lift};
    };
   };
  };
  _i=_i+1;
 } forEach _members;
 if (_refresh) then {_team set [4,_now+4]};
 if (_left==0 && !_final) then {_team set [2,_idx+1]; _team set [4,0]; _team set [7,0]};
};

FC_SetupGroup = {
 private ["_g"];
 _g=createGroup ([west,east] select _this);
 if (isNull _g) exitWith {FC_Error="group creation"; _g};
 _g enableAttack false; _g setCombatMode "BLUE";
 _g setBehaviour "AWARE"; _g setSpeedMode "FULL";
 _g
};

FC_Register = {
 private ["_u","_gun","_side","_role","_name","_id"];
 _u=_this select 0; _gun=_this select 1; _side=_this select 2; _role=_this select 3;
 _id=FC_NextActor; FC_NextActor=_id+1;
 _name=format ["%1-%2-%3",FC_Teams select _side,typeOf _u,_id];
 _u setVariable ["fcSide",_side]; _u setVariable ["fcRole",_role];
 _u setVariable ["fcId",_id]; _u setVariable ["fcName",_name]; _u setVariable ["fcWeapon",_this select 4];
 _gun setSkill 0.78; _gun allowFleeing 0; _gun disableAI "AUTOTARGET"; _gun disableAI "FSM";
 [_u,_gun] call FC_Hold;
 if (_role<2) then {
  _u addEventHandler ["HandleDamage",{_this call FC_ArmorDamage}];
 } else {
  _u addEventHandler ["HandleDamage",{_this call FC_InfantryDamage}];
 };
 _u addEventHandler ["Fired",{_this call FC_Fired}];
 _u addEventHandler ["Killed",{_this call FC_Killed}];
};

// Sector state: owner, capturing side, uninterrupted seconds, contested.
// Occupancy bits 1 / 2 are the two armies. A contest preserves both clocks.
FC_AdvanceSector = {
 private ["_state","_mask","_dt","_owner","_by","_sec","_side"];
 _state=_this select 0; _mask=_this select 1; _dt=_this select 2;
 _owner=_state select 0; _by=_state select 1; _sec=_state select 2;
 if (_mask==3) exitWith {[_owner,_by,_sec,true]};
 if (_mask==0) exitWith {[_owner,_owner,if (_owner<0) then {0} else {11},false]};
 _side=_mask-1;
 if (_side==_owner) exitWith {[_owner,_owner,11,false]};
 if (_side!=_by) then {_sec=0} else {_sec=11 min (_sec+_dt)};
 if (_sec>=11) then {_owner=_side};
 [_owner,_side,_sec,false]
};

FC_Drain = {
 private ["_vp","_held","_dt","_rate"];
 _vp=_this select 0; _held=_this select 1; _dt=_this select 2;
 _rate=if (_held==3) then {0.9} else {if (_held==2) then {0.6} else {0}};
 0 max (_vp-_dt*_rate)
};

FC_Pole = {
 private ["_sector","_index","_flag","_old"];
 _sector=_this select 0; _index=_this select 1;
 if ((_sector select 5)==_index) exitWith {};
 _old=_sector select 4;
 if (!isNull _old) then {deleteVehicle _old};
 _flag=createVehicle [FC_Flags select _index,_sector select 2,[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_flag];
 if (isNull _flag) exitWith {FC_Error="flag creation"};
 _sector set [4,_flag]; _sector set [5,_index];
};

FC_SectorLog = {
 private ["_sector","_state","_owner"];
 _sector=_this; _state=_sector select 3;
 _owner=(["NEUTRAL"]+FC_Teams) select (1+(_state select 0));
 diag_log format ["IV_FC|SECTOR|id=%1|owner=%2|contested=%3|capSec=%4",_sector select 0,_owner,_state select 3,_state select 2];
};

FC_SetupSectors = {
 private ["_sector"];
 {
  _sector=[_x select 0,_x select 1,_x select 2,[-1,-1,0,false],objNull,-1,-1];
  FC_Sectors set [count FC_Sectors,_sector];
  [_sector,0] call FC_Pole;
 } forEach FC_Landmarks;
};

FC_SectorTick = {
 private ["_dt","_s","_center","_mask","_bit","_pos","_dx","_dy","_old","_state","_owner","_contested","_held","_log","_inside"];
 private ["_idx","_weight"]; _idx=-1; FC_Yield=[0,0]; FC_Pressure=[0,0];
 _dt=_this; _held=[0,0];
 {
  _s=_x; _center=_s select 1; _mask=0; _bit=1;
  {
   _inside=false;
   {
    if (_x call FC_Ready) then {
     _pos=getPosATL _x; _dx=(_pos select 0)-(_center select 0); _dy=(_pos select 1)-(_center select 1);
     if (_dx*_dx+_dy*_dy<=400) then {_inside=true};
    };
    if (_inside) exitWith {_mask=_mask+_bit};
   } forEach _x;
   _bit=2;
  } forEach FC_Forces;
  _old=_s select 3; _owner=_old select 0;
  // Charge the interval just elapsed to its previous owner. The instant a
  // second flag rises cannot retroactively drain the other team's points.
  _idx=_idx+1;
  if (_owner>=0) then {
   _held set [_owner,(_held select _owner)+1];
   _weight=FC_SectorRpMult select _idx;
   FC_Yield set [_owner,(FC_Yield select _owner)+_weight];
   FC_Pressure set [_owner,(FC_Pressure select _owner)+(FC_SectorVpMult select _idx)];
  };
  _state=[_old,_mask,_dt] call FC_AdvanceSector;
  _owner=_state select 0; _contested=_state select 3;
  _s set [3,_state];
  if (_contested && {!(_old select 3)}) then {["iv_m6_sector",5] call FC_Cue};
  if (_idx==1 && (_old select 1)<0 && _mask==1) then {"iv_m6_sector" call FC_Accent};
  if (_owner!=(_old select 0)) then {
   [if (_owner==0) then {"iv_cap_done"} else {"iv_lost"},3] call FC_Cue;
   [_owner,FC_MeritFor select 0,"sector"] call FC_Earn;
  };
  if (_contested) then {FC_ContestedSeen=true};
  if (_owner==0 && (_old select 0)!=0) then {FC_Captured=FC_Captured+1};
  if (_owner==1 && (_old select 0)!=1) then {FC_EnemyCaptured=FC_EnemyCaptured+1};
  [_s,if (_contested) then {0} else {_owner+1}] call FC_Pole;
  _log=_mask!=(_s select 6) || _owner!=(_old select 0) || floor ((_state select 2)/2)!=floor ((_old select 2)/2);
  if (_log) then {_s call FC_SectorLog};
  _s set [6,_mask];
 } forEach FC_Sectors;
 FC_Held=_held;
 if (FC_Campaign) exitWith {};
 if (FC_Twist=="Overlooks") exitWith {
  if (FC_Scripted) then {_dt=_dt*13};
  {FC_VP set [_x,0 max ((FC_VP select _x)-0.3*_dt*(FC_Pressure select (1-_x)))]} forEach [0,1];
 };
 FC_VP set [0,[FC_VP select 0,_held select 1,_dt] call FC_Drain];
 FC_VP set [1,[FC_VP select 1,_held select 0,_dt] call FC_Drain];
};

