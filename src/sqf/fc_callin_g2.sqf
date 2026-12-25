FC_DocNames=["Spearpoint","Liftline","Wildcatter","Roofline","Overvolt","Long Hammer"];
FC_SupportNames=["Smoke Screen","Mortar Stonk","Reserve Squad","Close Lance","Pallet Burst","Sandline","Ambush","Hard Shell","Rolling Barrage"];
FC_Prices=[80,180,200,220,250,90,220,150,260];
FC_Delays=[45,90,120,90,120,45,120,90,120];
FC_ResetSupport = {
 FC_Lances=[[],[]]; FC_LanceHits=0; FC_LanceShots=0; FC_RollShots=0; FC_RedMarks=0;
 FC_Doc=[-1,-1]; FC_Shield=[0,0]; FC_Cool=[[0,0,0,0],[0,0,0,0]];
 FC_Active=[[],[]]; FC_Aim=-1; FC_Crates=[]; FC_Dropped=0; FC_Strikes=0;
 FC_FocusFire=objNull; FC_Losses=[0,0,0]; FC_ThinkCount=0; call FC_ResetPromo;
};
FC_Pick = {
 private ["_s","_d"];
 _s=_this select 0;
 if ((FC_Doc select _s)>=0 || {([_s,1] call FC_Producer)<0}) exitWith {false};
 _d=2*(FC_Choices select _s)+(_this select 1);
 FC_Doc set [_s,_d]; diag_log format ["IV_FC|PICK|side=%1|doc=%2",_s,_d];
 if (_s==0) then {FC_Notice=(FC_DocNames select _d)+"   /   K  "+(FC_SupportNames select (3+_d)); FC_NoticeEnd=diag_tickTime+4};
 true
};
FC_OwnedDrop = {
 private ["_s","_p","_sectorOnly","_i","_pad","_q","_spot","_near"];
 _s=_this select 0; _p=_this select 1; _sectorOnly=_this select 2; _spot=[]; _near=[];
 {
  if ((_x select 3 select 0)==_s && {_p distance (_x select 1)<=25}) exitWith {_near=_x select 1};
 } forEach FC_Sectors;
 if (!_sectorOnly && count _near==0) then {
  _i=-1;
  {
   _i=_i+1; _pad=FC_Pads select _i; _q=[_pad select 1,_pad select 2,0];
   if (count _x>0 && {(_x select 0)==_s} && {(_x select 2)>=1} && {_p distance _q<=30}) exitWith {
    {if ((_x call FC_Point) call FC_ClearExit) exitWith {_spot=_x call FC_Point}} forEach (_pad select 4);
   };
  } forEach FC_Sites;
 };
 if (count _near>0) then {
  {
   _q=[(_near select 0)+(_x select 0),(_near select 1)+(_x select 1),0] call FC_Road;
   if (count _q>0 && {_q distance _near<=20} && {_q call FC_ClearExit}) exitWith {_spot=_q};
  } forEach [[0,0],[-15,0],[15,0],[0,15],[0,-15]];
 };
 _spot
};
// Validate before charging RP. Reinforcements reserve a real slot immediately.
FC_CallIn = {
 private ["_s","_key","_p","_doc","_kind","_cost","_cd","_now","_delay","_n","_unit","_id","_crate"];
 _s=_this select 0; _key=_this select 1; _p=+(_this select 2); _doc=FC_Doc select _s;
 _now=diag_tickTime;
 if (count _p<2 || {(_p call FC_Cell)<0} || {count (FC_Active select _s)>0} || {_now<(FC_Cool select _s select _key)}) exitWith {false};
 if (FC_Campaign && _s==0 && _key==3 && {count (FC_Book select 2)==0}) exitWith {false};
 // Only the story calls enemy fire in a campaign. Its guns stand off the map, so
 // a player who has already razed the Support Yard still meets the barrage.
 if (_key==3 && {_doc<0 || {!(FC_Campaign && _s==1) && {([_s,2] call FC_Producer)<0}}}) exitWith {false};
 if (FC_Campaign && _s==0 && _key==3 && {count FC_LanceAt>0} && {_p distance FC_LanceAt<14}) then {_p=+FC_LanceAt};
 if (FC_Campaign && _s==0 && _key==1 && {count FC_PlugAt>0} && {_p distance FC_PlugAt<14}) then {_p=+FC_PlugAt};
 _p set [2,0]; _kind=if (_key==3) then {3+_doc} else {_key};
 _cost=FC_Prices select _kind; _cd=FC_Delays select _kind;
 if ((FC_RP select _s)<_cost) exitWith {false};
 if (_kind in [2,4,6]) then {_p=[_s,_p,_kind!=2] call FC_OwnedDrop};
 if (count _p==0) exitWith {false};
 _id=0;
 if (_kind in [2,6]) then {
  _unit=if (_kind==6) then {2} else {0};
  _id=if ([_s,_unit] call FC_Capacity) then {[_s,_unit,_p] call FC_Spawn} else {-1};
  if (_doc==1 && _kind==2) then {_cd=60};
 };
 if (_kind==4) then {
  _crate=createVehicle ["Land_transport_crates_EP1",_p,[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_crate];
  if (isNull _crate) then {_id=-1} else {FC_Crates set [count FC_Crates,[_crate,_s,_now+60]]};
 };
 if (_id<0) exitWith {false};
 if (_kind==7) then {FC_Shield set [_s,_now+30]; _p=FC_Sites select (3*_s) select 7; _p=+_p; _p set [2,0]};
 _delay=if (_kind in [1,3,8]) then {4} else {1.6};
 if (_kind==3) then {
  _crate=createVehicle ["SmokeShellRed",[(_p select 0)+4,_p select 1,0.2],[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_crate];
  if (!isNull _crate) then {FC_RedMarks=FC_RedMarks+1};
 };
 _n=[3,8,1,2,1,5,1,6,12] select _kind;
 if (_doc==5 && _kind==1) then {_n=12};
 FC_RP set [_s,(FC_RP select _s)-_cost];
 (FC_Cool select _s) set [_key,_now+_cd];
 FC_Active set [_s,[_kind,_p,_now+_delay,0,_n]];
 ["iv_callin_warn",5] call FC_Cue;
 if (_s==0) then {FC_Notice=FC_SupportNames select _kind; FC_NoticeEnd=_now+_delay};
 diag_log format ["IV_FC|SUPPORT|side=%1|kind=%2|pos=%3|count=%4",_s,_kind,_p,_n];
 true
};
// A vertical HE round has no gunner. Accept only real HE damage inside
// the impact window and charge each hull once per dispatched round.
FC_LanceContact = {
 private ["_v","_hit","_shot","_key","_now","_side"];
 _v=_this select 0; _hit=false; _now=diag_tickTime;
 if ((_this select 1)!="Sh_120_HE") exitWith {false};
 {
  _side=_x; _shot=FC_Lances select _side;
  if (count _shot>0 && {_now<(_shot select 1)} && {_v distance (_shot select 0)<7}) then {
   _key="fcLance"+str _side;
   if ((_v getVariable [_key,-1])!=(_shot select 2)) then {
    _v setVariable [_key,_shot select 2]; _hit=true;
    if ((_v getVariable ["fcSide",-1])!=_side) then {
     if (!FC_Scripted || {_v==FC_ProofTarget}) then {FC_LanceHits=FC_LanceHits+1};
     format ["IV_FC|LANCE_HIT|shot=%1|target=%2",_shot select 2,typeOf _v] call FC_ProofEvent;
    };
   };
  };
  if (_hit) exitWith {};
 } forEach [0,1];
 _hit
};
FC_SupportTick = {
 private ["_now","_s","_a","_p","_k","_i","_n","_r","_shell","_old","_box","_cool","_unit","_wave","_pause","_hp","_used","_until"];
 _now=diag_tickTime;
 {
  _s=_x; _a=FC_Active select _s;
  if (count _a>0 && {_now>=(_a select 2)}) then {
   _k=_a select 0; _p=+(_a select 1); _i=_a select 3; _n=_a select 4; _pause=0.16;
   if (_k in [0,5,7]) then {
    if (_k==7) then {
     _p set [0,(_p select 0)+21*cos (60*_i)];
     _p set [1,(_p select 1)+21*sin (60*_i)];
    } else {
     _p set [1,(_p select 1)+(if (_k==5) then {15} else {10})*(_i-(_n-1)/2)];
    };
    _shell=createVehicle ["SmokeShell",_p,[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_shell]; [_shell,60] call FC_SmokeFor;
    if (_i==0) then {["iv_smoke",3] call FC_Cue};
    if (_k==5) then {[_p,[0,0,0.5],9,[7,16,19],[0.8,0.58,0.3,0.6]] call FC_Puff};
   };
   if (_k in [1,3,8]) then {
    if (_k==1) then {
     _pause=0.34;
     _r=24*sqrt (_i/_n);
     if (FC_Campaign && _i<2 && {count FC_PlugAt>0}) then {_r=0};
     _p set [0,(_p select 0)+_r*cos (137.5*_i)];
     _p set [1,(_p select 1)+_r*sin (137.5*_i)];
    };
    if (_k==8) then {
     _wave=floor (_i/3);
     _p set [0,(_p select 0)+(1-2*_s)*(80*_wave/3-40)];
     _p set [1,(_p select 1)+9*((_i mod 3)-1)];
     if (_i mod 3==2) then {_pause=1.1};
    };
    _p set [2,80];
    _shell=createVehicle [if (_k==3) then {"Sh_120_HE"} else {"Sh_81_HE"},_p,[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_shell];
    if (isNull _shell) then {FC_Error="strike shell"} else {
     if (_k==3) then {
      FC_LanceShots=FC_LanceShots+1;
      if (FC_Campaign && _i==1 && {count FC_LanceAt>0} && {(_a select 1) distance FC_LanceAt<14}) then {FC_LanceOnPost=true}; _pause=1.25;
      FC_Lances set [_s,[+(_a select 1),_now+0.9,FC_LanceShots]];
     };
     _shell setVelocity [0,0,if (_k==3) then {-245} else {-95}]; FC_InCombat=_now+10;
     isNil {[_s,FC_SupportNames select _k,_p,9,if (_k==3) then {"Sh_120_HE"} else {"Sh_81_HE"},0] call FC_MarkFall};
     if (_k==8) then {FC_RollShots=FC_RollShots+1};
     if (_s==0 && _k==1) then {FC_Dropped=FC_Dropped+1};
     format ["IV_FC|ROUND|kind=%1|index=%2|x=%3|y=%4|at=%5",_k,_i,_p select 0,_p select 1,_now-FC_Start] call FC_ProofEvent;
    };
   };
   _a set [2,_now+_pause]; _a set [3,_i+1];
   if (_i+1>=_n) then {FC_Active set [_s,[]]; FC_Strikes=FC_Strikes+1};
  };
 } forEach [0,1];
 _cool=FC_Cool select 0;
 for "_i" from 0 to 3 do {
  if ((_cool select _i)>0 && {_now>=(_cool select _i)}) then {_cool set [_i,0]; ["iv_ready",2] call FC_Cue};
 };
 _old=FC_Crates; FC_Crates=[];
 {
  _box=_x select 0; _s=_x select 1; _until=_x select 2; _used=false;
  if (alive _box && _now<_until) then {
   {
    _unit=_x;
    if (_unit call FC_Ready && {(_unit getVariable ["fcSide",-1])==_s} && {_unit distance _box<=25}) then {
     _hp=0 max ((_unit getVariable ["fcTaken",0])-0.3);
     _unit setVariable ["fcTaken",_hp]; _unit setDamage _hp; _unit setVehicleAmmo 1; _used=true;
     [_unit modelToWorld [0,0,2],[0,0,1],1.2,[1,3],[0.3,0.82,1,0.45]] call FC_Puff;
    };
   } forEach FC_HullUnits;
  };
  if (_used || !alive _box || _now>=_until) then {deleteVehicle _box} else {FC_Crates set [count FC_Crates,_x]};
 } forEach _old;
};
FC_Warnings = {
 disableSerialization;
 private ["_ctrl","_a","_at","_pt","_rect"];
 {
  _ctrl=(uiNamespace getVariable "FC_HudDisplay") displayCtrl (450+_x);
  _a=FC_Active select _x; _rect=[0,0,0,0]; _at=[];
  if (count _a>0) then {_at=_a select 1};
  _a=FC_Volley select _x;
  if (count _a>0) then {_at=_a select 2};
  if (count _at>0) then {
   _pt=worldToScreen _at;
   if (count _pt==2) then {
    _ctrl ctrlSetTextColor (if (_x==0) then {FC_Gold} else {FC_Red});
    _rect=[(_pt select 0)-FC_RingW/2,(_pt select 1)-FC_RingH/2,FC_RingW,FC_RingH];
   };
  };
  [_ctrl,_rect] call FC_Place;
 } forEach [0,1];
 // Siege artillery has marks of its own. No strike, call-in or aim hides them.
 if (FC_SiegeOn) then {call FC_LaneMarks};
};
