// Dynamic positions, blocked cells and the complete edge masks come from mapNN.
// Damage handlers only queue changes. The frame callback is the sole publisher.
FC_SectorIncome = {
 private ["_per"];
 _per=if (FC_Twist=="Overlooks") then {1} else {1.5};
 _per*(FC_Yield select _this)+(if ((FC_Doc select _this)==2) then {0.5*(FC_Held select _this)} else {0})
};
FC_Dry = {
 private ["_p","_a","_b"];
 _p=_this;
 if (FC_WaterMaxZ<0) exitWith {true};
 if (getTerrainHeightASL _p<=FC_WaterMaxZ || {(_p call FC_Cell)<0}) exitWith {false};
 _a=_p select 0; _b=_p select 1;
 getTerrainHeightASL [_a+5,_b]>FC_WaterMaxZ && {getTerrainHeightASL [_a-5,_b]>FC_WaterMaxZ} &&
 {getTerrainHeightASL [_a,_b+5]>FC_WaterMaxZ} && {getTerrainHeightASL [_a,_b-5]>FC_WaterMaxZ}
};
FC_GateDamage = {
 private ["_obj","_kind","_id","_hp","_now","_by","_src","_row"];
 if (!FC_Running || {count _this<5} || {(_this select 2)<=0}) exitWith {0};
 _obj=_this select 0; _kind=(_this select 4) call FC_AmmoKind;
 if (!(_kind in [0,1,2,5,6])) exitWith {0};
 _id=_obj getVariable ["fcGate",-1]; _now=diag_tickTime;
 if (_id<0 || {_now-(FC_ImpactAt select _id)<0.08}) exitWith {0};
 FC_ImpactAt set [_id,_now];
 _hp=(FC_GateHP select _id)-([100,25,60,0,0,55,70] select _kind);
 // The hit that opens the gate pays its side. A demolition by key pays nobody.
 if (_hp<=0 && {(FC_GateHP select _id)>0}) then {
  _src=_this select 3; _by=if (isNull _src) then {-1} else {(vehicle _src) getVariable ["fcSide",-1]};
  if (_by<0) then {_row=[_obj,_this select 4] call FC_BlastOn; if (count _row>0) then {_by=_row select 0 select 0}};
  FC_GateBy set [_id,_by];
 };
 FC_GateHP set [_id,_hp]; FC_Impacts=FC_Impacts+1;
 diag_log format ["IV_FC|GATE_HIT|gate=%1|hp=%2|ammo=%3",_id,_hp,_this select 4];
 0
};
FC_TargetGate = {
 private ["_id","_p","_idx","_slot","_target"];
 // A crossing is a road first. Shoot at its charges with Ctrl + right-click.
 if (FC_Twist=="Causeway" && {!(_this select 2)}) exitWith {false};
 _id=_this select 0; _p=_this select 1; _idx=-1; _target=objNull;
 _slot=FC_Slots select _id;
 if (count _slot==0) exitWith {false};
 {
  _idx=_idx+1;
  if (!(_idx in FC_Changed) && {_p distance (_x select 0)<12}) exitWith {_target=FC_Parts select _idx select 0};
 } forEach FC_GatesDynamic;
 if (isNull _target) exitWith {false};
 {_x setVariable ["fcAttackGate",_target]} forEach (_slot select 3);
 FC_Notice=FC_GateName+" / move heavy weapons in range"; FC_NoticeEnd=diag_tickTime+3;
 true
};
FC_Detonate = {
 if (FC_Twist=="Causeway" && {_this in [0,1]}) then {FC_GateHP set [_this,0]};
};
FC_ClearGates = {
 {{if (!isNull _x) then {deleteVehicle _x}} forEach _x} forEach FC_Parts;
 {if (!isNull _x) then {deleteVehicle _x}} forEach FC_Debris;
};
FC_AttachGate = {
 if (isNil {_this getVariable "fcAttached"}) then {
  _this setVariable ["fcAttached",true];
  _this addEventHandler ["HandleDamage",{_this call FC_GateDamage}];
 };
};
FC_ResetGates = {
 private ["_i","_p","_parts","_obj","_offsets","_q","_class"];
 FC_Yield=[0,0]; FC_Pressure=[0,0]; FC_GateMask=0; FC_Changed=[]; FC_Sealed=[];
 FC_Wet=0; FC_Reissued=0; FC_Evacuated=0; FC_Impacts=0; FC_Wanted=[];
 {FC_Wanted set [_x,[]]} forEach FC_Commanders;
 FC_ImpactAt=[-1,-1]; FC_GateHP=[100,100]; FC_Debris=[]; FC_Parts=[];
 if (count FC_GatesDynamic==0) exitWith {0 call FC_UseNav};
 0 call FC_UseNav; FC_Blocked=+FC_BaseBits;
 _i=-1;
 {
  _i=_i+1; _p=_x select 0; _parts=[];
  _offsets=[if (_i==0) then {-11} else {11}]; _class="Land_transport_crates_EP1";
  if (FC_Twist!="Causeway") then {
   _offsets=[0,-6.6,6.6]; _class="Misc_Cargo1B_military";
   if (FC_MapId==1) then {_offsets=[-5.25,5.25]; _class="Land_HBarrier_large"};
   if (FC_MapId==2) then {_offsets=[0]; _class="Land_IndPipe2_big_18ladder_EP1"};
   FC_Sealed=FC_Sealed+(_x select 1);
  };
  {
   _q=[(_p select 0)+_x,_p select 1,if (FC_Twist!="Causeway") then {0} else {1.9}];
   _obj=createVehicle [_class,_q,[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_obj];
   if (isNull _obj) then {FC_Error="gate creation"};
   _obj setDir (if (FC_MapId==1) then {0} else {90}); _obj setPosATL _q; _obj setVariable ["fcGate",_i];
   _obj setVariable ["fcBuilding",true]; _obj setVariable ["fcHP",1];
   _obj call FC_AttachGate;
   _parts set [count _parts,_obj];
  } forEach _offsets;
  FC_Parts set [_i,_parts];
 } forEach FC_GatesDynamic;
 {FC_Blocked set [_x,49]} forEach FC_Sealed;
};
// Clear an occupied demolition site before solid debris enters the simulation.
// Choose an unoccupied certified landing on the actor's current bank first.
FC_ClearDeck = {
 private ["_u","_p","_sign","_q","_cells","_free"];
 _u=_this select 0; _p=_this select 1;
 if (isNull _u || {!alive _u}) exitWith {};
 if (abs (((getPosATL _u) select 0)-(_p select 0))>13 || abs (((getPosATL _u) select 1)-(_p select 1))>13) exitWith {};
 _sign=if (((getPosATL _u) select 1)>(_p select 1)) then {1} else {-1};
 _cells=(_this select 2) select (if (_sign>0) then {0} else {1});
 _free=false;
 {
  _q=_x call FC_Point;
  if (_q call FC_ClearExit) exitWith {_free=true};
 } forEach _cells;
 if (!_free) exitWith {FC_Error="no free demolition landing"};
 _u setVelocity [0,0,0]; _u setPosATL _q; _u setVariable ["fcSafe",_q];
 FC_Evacuated=FC_Evacuated+1;
};
FC_SetNavGate = {
 private ["_id","_def","_p","_bits","_close","_slot","_want","_state","_team","_u","_q","_obj"];
 _id=_this;
 if (_id in FC_Changed) exitWith {};
 _def=FC_GatesDynamic select _id; _p=_def select 0; _close=FC_Twist=="Causeway";
 FC_Changed set [count FC_Changed,_id];
 FC_GateMask=FC_GateMask+([1,2] select _id);
 [FC_GateBy select _id,FC_MeritFor select 1,"gate"] call FC_Earn;
 _bits=+FC_Blocked;
 { _bits set [_x,if (_close) then {49} else {48}] } forEach (_def select 1);
 FC_Sealed=if (_close) then {FC_Sealed+(_def select 1)} else {FC_Sealed-(_def select 1)};
 FC_GateMask call FC_UseNav; FC_Blocked=_bits;
 {deleteVehicle _x} forEach (FC_Parts select _id);
 if (_close) then {
  {[_x,_p,_def select 2] call FC_ClearDeck} forEach FC_HullUnits;
  {{[_x,_p,_def select 2] call FC_ClearDeck} forEach (_x select 0)} forEach FC_FootTeams;
  {
   _q=[(_p select 0)+_x,_p select 1,0];
   _obj=createVehicle ["Land_ConcreteBlock",_q,[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_obj];
   if (isNull _obj) then {FC_Error="rubble creation"};
   _obj setDir (2*_x); _obj setPosATL _q; FC_Debris set [count FC_Debris,_obj];
  } forEach [-4.95,4.95];
 };
 _obj=createVehicle ["SmokeShell",_p,[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_obj];
 ["iv_hit_rear",5] call FC_Cue;
 FC_Notice=if (_close) then {FC_GateName+" lost / rerouting"} else {"Breach open / shortcut available"};
 FC_NoticeEnd=diag_tickTime+4;
 private ["_columns","_keys","_idx","_group"]; _columns=[]; _keys=[];
 // Invalidate queued, smoothed and active orders including paths with no
 // waypoint inside the throat. Ticket checks discard late scheduler results.
 {
  _slot=_x; _want=FC_Wanted select _slot; _u=_slot call FC_Leader;
  FC_Tickets set [_slot,-1]; FC_Paths set [_slot,[]]; FC_Berths set [_slot,-1];
  if (_slot!=FC_DirectId && {_u call FC_Ready} && {count _want>0} && {_slot<16 || {!((FC_FootTeams select (_slot-16)) call FC_SquadHome)}}) then {
   if (_slot<16) then {
    _state=FC_States select _slot; _state set [3,[]]; _state set [5,0]; _state set [19,[]];
    FC_Orders set [_slot,[]]; _u setVelocity [0,0,0];
   } else {
    _team=FC_FootTeams select (_slot-16); _team set [1,[]];
    {doStop _x} forEach (_team select 0);
   };
   if (count _want>2) then {
    _idx=_keys find (_want select 2);
    if (_idx<0) then {
     _idx=count _keys; _keys set [_idx,_want select 2]; _columns set [_idx,[[],_want select 0]];
    };
    _group=_columns select _idx select 0; _group set [count _group,_slot];
   } else {[_slot,_want select 0,_want select 1] call FC_RequestOrder};
   FC_Reissued=FC_Reissued+1;
  };
 } forEach FC_Commanders;
 {_x call FC_Column} forEach _columns;
 diag_log format ["IV_FC|NAV|mask=%1|sealed=%2|reissued=%3|evacuated=%4",FC_GateMask,FC_Sealed,FC_Reissued,FC_Evacuated];
};
FC_GateTick = {
 private ["_i"];
 _i=-1;
 {_i=_i+1; if ((FC_GateHP select _i)<=0 && {!(_i in FC_Changed)}) then {_i call FC_SetNavGate}} forEach FC_GatesDynamic;
};

