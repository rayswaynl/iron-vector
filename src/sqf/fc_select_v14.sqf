// Selection: click, drag box, same type, groups. Up to 8 hulls and 8 squads.
FC_Selection=[0]; FC_Groups=[[],[],[],[],[]]; FC_Down=[]; FC_Cursor=[0,0]; FC_Direct=false;
FC_LastPick=-1; FC_PickAt=0; FC_LastGroup=-1; FC_GroupAt=0; FC_BandOn=false;

// Which surface is under the pointer: 0 field, 1 action dock, 2 minimap.
FC_Zone = {
 private ["_u","_v"];
 _u=((_this select 0)-safeZoneX)/safeZoneW; _v=((_this select 1)-safeZoneY)/safeZoneH;
 if (_u>=0.01 && _u<=0.19 && _v>=0.788 && _v<=0.988) exitWith {2};
 if (_v>=0.888 && _v<=0.988 && _u>=0.21 && _u<0.89) exitWith {1};
 0
};
FC_Aimed = {
 private ["_p"];
 if ((_this call FC_Zone)==2) exitWith {
  [192+640*(((_this select 0)-FC_MapX)/FC_MapW),712-400*(((_this select 1)-FC_MapY)/FC_MapH),0]
 };
 _p=screenToWorld _this;
 if (count _p<2) exitWith {[]};
 [_p select 0,_p select 1,0]
};
FC_Select = {
 FC_Selection=+_this;
 if (count _this>0 && {!(FC_Selected in _this)}) then {FC_Selected=_this select 0};
 FC_NextHud=0;
};
FC_Chosen = {if (count FC_Selection>0) then {FC_Selection} else {[FC_Selected]}};
FC_MembersOf = {
 if (_this<16) then {[FC_HullUnits select _this]} else {FC_FootTeams select (_this-16) select 0}
};
FC_Under = {
 private ["_best","_pick","_id","_pt","_d"];
 _best=0.034^2; _pick=-1;
 {
  _id=_x;
  {
   if (_x call FC_Ready) then {
    _pt=worldToScreen (getPosATL _x);
    if (count _pt==2) then {
     _d=((_pt select 0)-(_this select 0))^2+((_pt select 1)-(_this select 1))^2;
     if (_d<_best) then {_best=_d; _pick=_id};
    };
   };
  } forEach (_id call FC_MembersOf);
 } forEach FC_Friends;
 _pick
};
// Everyone with a member inside the rectangle [left, top, right, bottom].
FC_Inside = {
 private ["_out","_id","_pt","_hit"];
 _out=[];
 {
  _id=_x; _hit=false;
  {
   if (_x call FC_Ready) then {
    _pt=worldToScreen (getPosATL _x);
    if (count _pt==2) then {
     if ((_pt select 0)>=(_this select 0) && {(_pt select 0)<=(_this select 2)} && {(_pt select 1)>=(_this select 1)} && {(_pt select 1)<=(_this select 3)}) then {_hit=true};
    };
   };
   if (_hit) exitWith {_out set [count _out,_id]};
  } forEach (_id call FC_MembersOf);
 } forEach FC_Friends;
 _out
};
FC_SelectKind = {
 private ["_kind","_out","_unit"];
 _unit=_this call FC_Leader;
 if (!(_unit call FC_Ready)) exitWith {};
 _kind=_unit getVariable ["fcUnit",""]; _out=[];
 {
  if (((_x call FC_Leader) getVariable ["fcUnit",""])==_kind) then {_out set [count _out,_x]};
 } forEach ([safeZoneX,safeZoneY,safeZoneX+safeZoneW,safeZoneY+safeZoneH] call FC_Inside);
 FC_Selected=_this; _out call FC_Select;
};
// A group remembers the crew group, so a replacement in the same slot is not
// recalled by accident.
FC_BindGroup = {
 private ["_rows"];
 _rows=[];
 {if ((_x call FC_Leader) call FC_Ready) then {_rows set [count _rows,[_x,FC_Slots select _x select 2]]}} forEach (call FC_Chosen);
 FC_Groups set [_this,_rows];
 FC_Notice=format ["Group %1   /   %2 units",_this+1,count _rows]; FC_NoticeEnd=diag_tickTime+1.6;
};
FC_RecallGroup = {
 private ["_out","_id","_slot","_p"];
 _out=[];
 {
  _id=_x select 0; _slot=FC_Slots select _id;
  if (count _slot>0 && {(_slot select 2)==(_x select 1)} && {(_id call FC_Leader) call FC_Ready}) then {_out set [count _out,_id]};
 } forEach (FC_Groups select _this);
 if (count _out==0) exitWith {false};
 _out call FC_Select;
 // A second tap brings the camera to the group.
 if (_this==FC_LastGroup && {diag_tickTime-FC_GroupAt<0.4}) then {_p=getPosATL (FC_Selected call FC_Leader); FC_Focus=[_p select 0,_p select 1,0]};
 FC_LastGroup=_this; FC_GroupAt=diag_tickTime;
 true
};
FC_NumberKey = {
 private ["_n"];
 _n=_this select 0;
 if (_this select 1) exitWith {[FC_Friends select (_n+8)] call FC_Select};
 if (_n<5 && {_n call FC_RecallGroup}) exitWith {};
 [FC_Friends select _n] call FC_Select;
};

// The box follows the pointer. Its final corner is the button-up position.
FC_Corners = {
 private ["_a","_b"];
 _a=_this select 0; _b=_this select 1;
 [(_a select 0) min (_b select 0),(_a select 1) min (_b select 1),(_a select 0) max (_b select 0),(_a select 1) max (_b select 1)]
};
FC_IsBox = {
 (_this select 2)-(_this select 0)>0.012*safeZoneW || {(_this select 3)-(_this select 1)>0.016*safeZoneH}
};
FC_BandDraw = {
 disableSerialization;
 private ["_d","_box","_rects","_i","_w","_h","_e","_f"];
 if (!FC_BandOn && count FC_Down==0) exitWith {};
 _d=findDisplay 4500;
 if (isNull _d) exitWith {FC_BandOn=false; FC_Down=[]};
 _rects=[[0,0,0,0],[0,0,0,0],[0,0,0,0],[0,0,0,0],[0,0,0,0]]; FC_BandOn=false;
 if (count FC_Down>0) then {
  _box=[FC_Down,FC_Cursor] call FC_Corners;
  if (_box call FC_IsBox) then {
   FC_BandOn=true; _w=(_box select 2)-(_box select 0); _h=(_box select 3)-(_box select 1); _e=2*FC_PixelX; _f=2*FC_PixelY;
   _rects=[[_box select 0,_box select 1,_w,_h],[_box select 0,_box select 1,_w,_f],[_box select 0,(_box select 3)-_f,_w,_f],[_box select 0,_box select 1,_e,_h],[(_box select 2)-_e,_box select 1,_e,_h]];
  };
 };
 for "_i" from 0 to 4 do {[_d displayCtrl (4510+_i),_rects select _i] call FC_Place};
};
// A control reports pointer positions, a display may report small steps.
// Read both. A step close to the last known point is a position.
FC_Follow = {
 if ((call FC_Busy) || count FC_Down==0) exitWith {false};
 FC_Direct=true; FC_Cursor=[_this select 1,_this select 2]; false
};
FC_Trace = {
 private ["_x0","_y0"];
 if ((call FC_Busy) || count FC_Down==0 || FC_Direct) exitWith {false};
 _x0=_this select 1; _y0=_this select 2;
 if (abs (_x0-(FC_Cursor select 0))>0.25 || {abs (_y0-(FC_Cursor select 1))>0.25}) then {
  _x0=_x0+(FC_Cursor select 0); _y0=_y0+(FC_Cursor select 1);
 };
 FC_Cursor=[(_x0 max safeZoneX) min (safeZoneX+safeZoneW),(_y0 max safeZoneY) min (safeZoneY+safeZoneH)]; false
};
FC_Press = {
 private ["_id"];
 FC_Down=+(_this select 0); FC_Cursor=+FC_Down; FC_Direct=false;
 _id=FC_Down call FC_Under;
 if (_id<0) exitWith {};
 if (_id==FC_LastPick && {diag_tickTime-FC_PickAt<0.35}) exitWith {FC_Down=[]; FC_LastPick=-1; _id call FC_SelectKind};
 FC_LastPick=_id; FC_PickAt=diag_tickTime;
 if (_this select 1) then {
  if (_id in FC_Selection && count FC_Selection>1) then {(FC_Selection-[_id]) call FC_Select} else {
   (FC_Selection-[_id]+[_id]) call FC_Select;
  };
 } else {FC_Selected=_id; [_id] call FC_Select};
};
FC_Drop = {
 private ["_box","_ids"];
 if ((call FC_Busy) || {(_this select 1)!=0} || {count FC_Down==0}) exitWith {true};
 _box=[FC_Down,[_this select 2,_this select 3]] call FC_Corners; FC_Down=[];
 if (FC_Running && FC_DirectId<0 && {_box call FC_IsBox}) then {
  _ids=_box call FC_Inside;
  if (count _ids>0) then {
   if (_this select 4) then {_ids=(FC_Selection-_ids)+_ids};
   _ids call FC_Select;
  };
 };
 call FC_BandDraw; true
};
FC_Twice = {
 private ["_id"];
 if ((call FC_Busy) || !FC_Running || FC_DirectId>=0 || FC_Aim>=0 || {(_this select 1)!=0} || {([_this select 2,_this select 3] call FC_Zone)!=0}) exitWith {true};
 _id=[_this select 2,_this select 3] call FC_Under; FC_Down=[];
 if (_id>=0) then {_id call FC_SelectKind};
 true
};
FC_Click = {
 private ["_button","_mouse","_zone","_slot","_world","_px"];
 if ((call FC_Busy) || !FC_Running || FC_DirectId>=0 || FC_ClickFrame==diag_frameNo) exitWith {true};
 FC_ClickFrame=diag_frameNo;
 _button=_this select 1; _mouse=[_this select 2,_this select 3]; _zone=_mouse call FC_Zone;
 // A click on the panel is never a target.
 if (FC_Aim>=0 && {_button!=0 || {_zone!=1}}) exitWith {
  if (_button==0) then {
   _world=_mouse call FC_Aimed;
   if (count _world>0) then {FC_Inputs set [count FC_Inputs,[0,FC_Aim,_world]]};
  };
  FC_Aim=-1; FC_NoticeEnd=0; true
 };
 if (_zone==1) exitWith {
  FC_Aim=-1; _px=(((_mouse select 0)-safeZoneX)/safeZoneW-0.21)*1024/0.68; _slot=floor ((_px-22)/98); _world=((_mouse select 1)-safeZoneY)/safeZoneH;
  if (_button==0 && _world>=0.9345 && _world<=0.975 && _slot>=0 && _slot<10) then {FC_Inputs set [count FC_Inputs,FC_ActionKeys select _slot]};
  // The promotion strip above the ten plates.
  _slot=floor ((_px-234)/256);
  if (_button==0 && _world>=0.9155 && _world<0.934 && _slot>=0 && _slot<3) then {_slot call FC_AimPower};
  true
 };
 if (_button==0) exitWith {
  if (_zone==2) then {FC_Focus=_mouse call FC_Aimed} else {[_mouse,_this select 4] call FC_Press};
  true
 };
 if (_button==1) then {
  _world=_mouse call FC_Aimed;
  if (count _world>0) then {
   [if (_this select 4) then {[0,1,2,3,4,5,6,7]} else {call FC_Chosen},_world,FC_Flank,if (_zone==2) then {_mouse} else {[]},_this select 5] call FC_Order;
   FC_Flank=false; 0 call FC_FlashKey;
  };
 };
 true
};
