// Hull IDs 0..15 and team IDs 16..31. Each bank splits west/east at eight.
// A slot owns [side, roster index, group, shooters, original gunner].
FC_Reset = {
 private ["_i"];
 call FC_ResetLedger; FC_Helpers=[]; FC_Planners=[]; FC_Menu=false; FC_Complete=false; FC_Stage=0;
 FC_Slots=[]; FC_HullUnits=[]; FC_FootTeams=[]; FC_Forces=[[],[]];
 FC_States=[]; FC_Orders=[]; FC_Tickets=[]; FC_Paths=[]; FC_Berths=[]; FC_Retiring=[];
 for "_i" from 0 to 31 do {
  FC_Slots set [_i,[]]; FC_Tickets set [_i,-1]; FC_Paths set [_i,[]]; FC_Berths set [_i,-1];
  if (_i<16) then {
   FC_States set [_i,[]]; FC_Orders set [_i,[]]; FC_HullUnits set [_i,objNull];
   FC_FootTeams set [_i,[[],[],0,0,0]];
  };
 };
 FC_AINeedsSupport=false; call FC_FeelReset;
 FC_Graduate=-1; FC_NextActor=0; FC_Done=0; FC_Worst=0; FC_Replans=0; FC_Frame=-1; FC_Glides=0; FC_Rejected=0;
 FC_PathMs=[]; FC_PathCount=0; FC_MaxPathMs=0; FC_Popped=0; call FC_BrainReset; call FC_PlansReset;
 FC_Backouts=0; FC_Hits=[0,0,0]; FC_FootHits=0; FC_Kills=0; FC_SmokeUsed=0; FC_Shots=0; FC_HeldShots=0;
 FC_Captured=0; FC_EnemyCaptured=0; FC_ContestedSeen=false; FC_Sectors=[]; FC_Held=[0,0];
 FC_VP=[500,500]; FC_RP=+FC_StartRP; call FC_SiegeReset; FC_Queues=[[],[]]; FC_Inputs=[]; FC_Sites=[];
 {FC_Sites set [count FC_Sites,[]]} forEach FC_Pads;
 FC_Built=0; FC_Trained=0; FC_Mid=false; FC_Started=false; FC_Notice=""; FC_NoticeEnd=0;
 FC_Keys=[]; FC_End=false; FC_Restart=false; FC_Toggle=false; FC_VHeld=false; FC_Flank=false;
 FC_Selected=0; FC_Selection=[0]; FC_Groups=[[],[],[],[],[]]; FC_Down=[]; FC_LastPick=-1; FC_LastGroup=-1;
 FC_RingAt=[]; FC_RingBad=false; FC_PingSerial=-1; FC_NextAck=0; FC_ClickFrame=-1; FC_Yaw=0; FC_RingUntil=0; FC_NextHud=0;
 FC_Focus=[327,512,0]; FC_Z=205; FC_Floor=getTerrainHeightASL FC_Focus;
 FC_Transition=""; FC_DirectId=-1; FC_Seat=objNull; FC_Parked=objNull;
 FC_VShots=0; FC_OtherEvents=0; FC_ReturnChecked=false; FC_EnterMs=-1; FC_ExitMs=-1;
 FC_NextTrigger=0; FC_ProofTarget=objNull; FC_MinFps=1000; FC_NextAI=0; FC_Strategy=0;
 FC_Running=false; FC_AIPlan=0; FC_Supply=[0,0];
};

FC_Free = {
 private ["_base","_i","_slot"];
 _base=8*(_this select 0)+(if ((FC_Products select (_this select 0) select (_this select 1) select 6)>=2) then {16} else {0});
 _slot=-1;
 for "_i" from _base to (_base+7) do {
  if (count (FC_Slots select _i)==0 && !(_i in FC_Retiring)) exitWith {_slot=_i};
 };
 _slot
};

FC_Release = {
 private ["_id","_slot","_g","_gun"];
 _id=_this; _slot=FC_Slots select _id;
 if (count _slot==0 || _id==FC_DirectId) exitWith {};
 _g=_slot select 2;
 if (!(_id in FC_Retiring)) then {
  FC_Retiring set [count FC_Retiring,_id];
  FC_Wanted set [_id,[]]; FC_Tickets set [_id,-1]; FC_Paths set [_id,[]]; FC_Berths set [_id,-1];
  FC_Selection=FC_Selection-[_id]; _id call FC_Unassign;
  if (_id==FC_Selected && count FC_Selection>0) then {FC_Selected=FC_Selection select 0};
  _gun=_slot select 4;
  if (!isNull _gun) then {deleteVehicle _gun};
  {if (!isNull _x) then {deleteVehicle _x}} forEach (_slot select 3);
  if (_id<16) then {
   FC_HullUnits set [_id,objNull]; FC_States set [_id,[]]; FC_Orders set [_id,[]];
  } else {FC_FootTeams set [_id-16,[[],[],0,0,0]]};
 };
 if (!isNull _g && {count units _g==0}) then {deleteGroup _g};
 if (isNull _g) then {FC_Slots set [_id,[]]; FC_Retiring=FC_Retiring-[_id]};
};

// A round can kill the gunner and leave the hull standing. OA then never fires
// Killed on the hull, so the last hostile shooter gets his kill here. isNil runs
// it in one go: a real Killed event cannot slip in between and count twice.
FC_Sweep = {
 private ["_id","_s","_side","_list","_v"];
 FC_Forces=[[],[]];
 {
  _id=_x; _s=FC_Slots select _id;
  if (count _s>0) then {
   if (_id in FC_Retiring || {!((_id call FC_Leader) call FC_Ready)}) then {
    if (_id<16 && {!(_id in FC_Retiring)}) then {
     _v=_id call FC_Leader;
     if (!isNull _v && {!(_v getVariable ["fcCounted",false])}) then {isNil {[_v,_v getVariable ["fcLastSrc",objNull]] call FC_Killed}};
    };
    _id call FC_Release;
   } else {
    _side=_s select 0; _list=FC_Forces select _side;
    {if (_x call FC_Ready) then {_list set [count _list,_x]}} forEach (_s select 3);
   };
  };
 } forEach FC_Commanders;
};

// Product rows: name, cost, supply, tier, seconds, class list, role,
// main weapon, armor multiplier, texture slots, ammo family.
FC_Spawn = {
 private ["_side","_kind","_pos","_id","_row","_g","_members","_gun","_dir","_classes","_weapon","_role","_v","_i","_p","_u","_n","_slots","_list"];
 _side=_this select 0; _kind=_this select 1; _pos=_this select 2;
 _id=[_side,_kind] call FC_Free;
 if (_id<0 || {!(_pos call FC_ClearExit)}) exitWith {-1};
 _row=FC_Products select _side select _kind; _classes=_row select 5;
 _g=_side call FC_SetupGroup;
 if (isNull _g) exitWith {-1};
 _dir=[90,270] select _side; _members=[]; _gun=objNull;
 if ((_row select 6)<2) then {
  if (!(_pos call FC_Dry)) exitWith {FC_Error="unsafe spawn"};
  _v=createVehicle [_classes select 0,_pos,[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_v];
  if (isNull _v) exitWith {FC_Error="hull spawn"};
  _v setDir _dir; _v setPosATL _pos; _v setVariable ["fcDir",_dir];
  _members=[_v];
  _slots=count (getArray (configFile >> "CfgVehicles" >> typeOf _v >> "hiddenSelections"));
  if (_slots!=(_row select 9)) exitWith {FC_Error="paint slots "+typeOf _v};
  // The last two slots of a five-slot hull are its missile boxes. Leave those.
  for "_i" from 0 to ((if (_slots>4) then {_slots-2} else {_slots})-1) do {_v setObjectTexture [_i,FC_Skins select _side]};
  _v setVariable ["fcPaint",FC_Skins select _side];
  _v setVariable ["fcUnit",_row select 0]; _v setVariable ["fcTier",_row select 3]; _v setVariable ["fcWorth",9*(_row select 2)];
  _v setVariable ["fcReload",if ((_row select 0)=="Apex Heavy") then {0.82} else {1}];
  _v setVariable ["fcPlate",if ((_row select 0)=="Siege Track") then {0.8} else {1}];
  _gun=_g createUnit [FC_Crew select _side,[45,40,0],[],0,"NONE"];
  if (isNull _gun) exitWith {FC_Error="crew"};
  _gun assignAsGunner _v;
  _gun moveInGunner _v;
  _gun disableAI "MOVE";
  if (gunner _v!=_gun || {!isNull driver _v}) exitWith {FC_Error="seating"};
  _v allowCrewInImmobile true; _v engineOn true; _v setVelocity [0,0,0];
  _weapon=_row select 7; _list=_v weaponsTurret [0];
  {if ((toLower _x)==(toLower _weapon)) exitWith {_weapon=_x}} forEach _list;
  if (!(_weapon in _list)) exitWith {FC_Error="turret "+_weapon};
  {if (_x!=_weapon) then {_v removeWeaponTurret [_x,[0]]}} forEach _list;
  _v selectWeapon _weapon; _v setVariable ["fcAmmo",_row select 10]; _v setVariable ["fcArmor",_row select 8];
  [_v,_gun,_side,_row select 6,_weapon] call FC_Register;
  if (_side==0) then {[_v,_id] call FC_Enroll};
  FC_HullUnits set [_id,_v]; FC_Orders set [_id,[]];
  _v setVariable ["fcWheel",_v isKindOf "Car"];
  FC_States set [_id,[_v,_id,[],0,_pos,diag_tickTime] call FC_NewState];
 } else {
  _i=0; _n=count _classes;
  {
   _p=[_pos select 0,(_pos select 1)+1.55*(_i-0.5*(_n-1)),0];
   _u=_g createUnit [_x,_p,[],0,"CAN_COLLIDE"];
   if (isNull _u) exitWith {FC_Error="foot spawn"};
   _u setDir _dir; _u setUnitPos "UP"; doStop _u;
   _role=if (_i==0 || {_x=="TK_GUE_Soldier_AT_EP1"}) then {_row select 6} else {4};
   _weapon=if (_role==2) then {secondaryWeapon _u} else {primaryWeapon _u};
   [_u,_u,_side,_role,_weapon] call FC_Register;
   _u setVariable ["fcUnit",_row select 0]; _members set [_i,_u]; _i=_i+1;
  } forEach _classes;
  FC_FootTeams set [_id-16,[_members,[],0,0,0]];
 };
 FC_Slots set [_id,[_side,_kind,_g,_members,_gun]];
 if (FC_Error!="") exitWith {_id call FC_Release; -1};
 _list=FC_Forces select _side;
 {_list set [count _list,_x]} forEach _members;
 _id
};
