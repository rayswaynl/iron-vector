// Site = [side,tier,progress,building,crates,scaffold,flag,base ASL,seconds,flag rise].
// Scripted pool in full-building HP. Construction adds only the new fraction.
// Kinds 5 and 6 fall from the sky without a gunner. The fourth item is their row.
FC_SiteDamage = {
 private ["_obj","_src","_ammo","_kind","_row"];
 _obj=_this select 0; _src=_this select 3; _ammo=_this select 4; _kind=_ammo call FC_AmmoKind; _row=[];
 if ([_obj,_ammo] call FC_LanceContact) then {_kind=5};
 if (_kind>=5) then {_src=objNull; _row=[_obj,_ammo] call FC_BlastOn};
 [_obj,_src,_kind,_row] call FC_SiteHit;
};
// Merit for a razed structure: the share that stood, or a flat sum for a bay.
FC_Razed = {
 private ["_obj","_gain"];
 _obj=_this select 0; _gain=if (_obj getVariable ["fcBay",false]) then {FC_MeritFor select 3} else {0};
 {if (count _x>0 && {(_x select 3)==_obj} && {(_x select 1)>0}) then {_gain=ceil ((FC_MeritFor select 2)*(_x select 2))}} forEach FC_Sites;
 if (_gain>0) then {[_this select 1,_gain,"structure"] call FC_Earn};
};
FC_SiteHit = {
 private ["_obj","_src","_hp","_kind","_delta","_now","_old","_row","_by"];
 _obj=_this select 0; _src=_this select 1; _kind=_this select 2; _row=if (count _this>3) then {_this select 3} else {[]};
 if (FC_Campaign && {_obj==FC_Raider} && {FC_Stage<FC_LastPhase}) exitWith {};
 if (!FC_Running || isNull _obj || _kind==4) exitWith {};
 if (_kind<5 && {isNull _src}) exitWith {};
 if (_kind==6 && {count _row==0}) exitWith {};
 // A strike round reaches a building up to 45 m from its mark.
 if (count _row>0 && {(_row select 0 select 8)>0} && {(_row select 1)>45}) exitWith {};
 if (!isNull _src) then {_src=vehicle _src};
 if (_kind<0 && {(_src getVariable ["fcAmmo",-1])==4}) exitWith {};
 _now=diag_tickTime;
 if (_kind<5 && {(_src getVariable ["fcSide",-1])!=1-(_obj getVariable ["fcSide",-1])}) exitWith {};
 if (_now-(_obj getVariable ["fcLastHit",-1])<0.08) exitWith {};
 _obj setVariable ["fcLastHit",_now];
 _delta=if (_kind<0) then {0.005} else {[0.135,0.038,0.17,0.005,0,0.075,0.1] select _kind};
 if (count _row>0 && {(_row select 0 select 8)>0}) then {_delta=0.35*(_row select 0 select 8)};
 if (_now<(FC_Shield select (_obj getVariable ["fcSide",0]))) then {_delta=_delta*0.5};
 _old=_obj getVariable ["fcHP",0]; _hp=0 max (_old-_delta);
 _obj setVariable ["fcHP",_hp];
 _by=if (count _row>0) then {_row select 0 select 0} else {if (_kind<5) then {_src getVariable ["fcSide",-1]} else {-1}};
 if (_hp<=0 && _old>0 && {_by==1-(_obj getVariable ["fcSide",-1])}) then {[_obj,_by] call FC_Razed};
 if (_hp<=0 && {_obj getVariable ["fcCP",false]}) then {FC_VP set [_obj getVariable ["fcSide",0],0]};
};
FC_ClearSite = {
 private ["_site"];
 _site=FC_Sites select _this;
 if (count _site==0) exitWith {};
 {if (!isNull _x) then {deleteVehicle _x}} forEach ((_site select 4)+(_site select 5)+[_site select 3,_site select 6]);
 FC_Sites set [_this,[]];
};
FC_BeginSite = {
 private ["_idx","_side","_tier","_pad","_p","_z","_obj","_crates","_cost","_start","_v","_owned"];
 _side=_this select 0; _idx=_this select 1; _tier=_this select 2;
 if (FC_Campaign && _tier>0 && FC_Stage==1 && FC_MapId<=2) exitWith {false};
 if (_tier==2 && {([_side,1] call FC_Producer)<0}) exitWith {false};
 if (count (FC_Sites select _idx)>0) exitWith {false};
 if (_idx<6 && {_idx!=3*_side+_tier}) exitWith {false};
 if (_idx>=6) then {
  _owned=(FC_Sectors select (2*(_idx-6)) select 3 select 0)==_side;
  if (!_owned || _tier!=1) then {_idx=-1};
 };
 if (_idx<0) exitWith {false};
 _cost=[0,350,300] select _tier;
 if ((FC_Campaign || FC_Scripted) && FC_Stage==0) then {_cost=0};
 if ((FC_RP select _side)<_cost) exitWith {false};
 _pad=FC_Pads select _idx; _p=[_pad select 1,_pad select 2,0]; _z=getTerrainHeightASL _p;
 _obj=createVehicle [FC_Structures select _side select _tier,[_p select 0,_p select 1,-18],[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_obj];
 if (isNull _obj) exitWith {FC_Error="structure"; false};
 _obj setDir (180*_side); _obj setVectorUp [0,0,1];
 _start=if (_tier==0 || {(FC_Campaign || FC_Scripted) && FC_Stage==0}) then {1} else {0};
 _obj setPosASL [_p select 0,_p select 1,_z-18*(1-_start)];
 _obj setVariable ["fcSide",_side]; _obj setVariable ["fcRole",5]; _obj setVariable ["fcBuilding",true];
 _obj setVariable ["fcCP",_tier==0]; _obj setVariable ["fcHP",_start];
 _obj setVariable ["fcPriority",if (_tier==0) then {450} else {600}];
 _obj addEventHandler ["HandleDamage",{
  if ((_this select 1)=="" && {(_this select 2)>0} && {count _this>4}) then {_this call FC_SiteDamage};
  0
 }];
 _obj addEventHandler ["Hit",{[_this select 0,_this select 1,-1] call FC_SiteHit}];
 _obj addEventHandler ["Killed",{private ["_o"]; _o=_this select 0; _o setVariable ["fcHP",0]; if (_o getVariable ["fcCP",false]) then {FC_VP set [_o getVariable ["fcSide",0],0]}}];
 _crates=[];
 if (_tier>0 && _start==0) then {
  {
   _v=createVehicle ["Land_transport_crates_EP1",[(_p select 0)+_x,(_p select 1)-4,0],[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_v];
   _crates set [count _crates,_v];
  } forEach [-3,3];
  if (_side==0 && _tier==1) then {FC_Started=true};
  if (_side==0) then {["iv_build_start",2] call FC_Cue};
  diag_log format ["IV_FC|BUILD|pad=%1|pct=0|crates=%2",_idx,count _crates];
 };
 FC_RP set [_side,(FC_RP select _side)-_cost];
 FC_Sites set [_idx,[_side,_tier,_start,_obj,_crates,[],objNull,[_p select 0,_p select 1,_z],[1,18,15] select _tier,_start]];
 true
};
FC_BuildMilestone = {
 private ["_idx","_site","_f","_sc","_b","_z"];
 _idx=_this; _site=FC_Sites select _idx; _f=_site select 2;
 _sc=_site select 5; _b=_site select 3; _z=_site select 7 select 2;
 if (_f<1) then {
  FC_Mid=count _sc==4 && {({!isNull _x} count _sc)==4} && {abs (((getPosASL _b) select 2)-(_z-11*(1-_f)/0.6))<1};
  diag_log format ["IV_FC|BUILD|pad=%1|pct=50|scaffold=%2|verified=%3",_idx,count _sc,FC_Mid];
 } else {
  diag_log format ["IV_FC|BUILD|pad=%1|pct=100|hp=%2",_idx,_b getVariable ["fcHP",0]];
 };
};
FC_BuildTick = {
 private ["_dt","_idx","_site","_side","_tier","_old","_f","_b","_p","_x0","_y0","_z","_sc","_r","_v","_a","_h","_flag","_hp","_list"];
 _dt=_this; _idx=-1;
 {
  _idx=_idx+1; _site=_x;
  if (count _site>0) then {
   _side=_site select 0; _tier=_site select 1; _old=_site select 2; _b=_site select 3;
   _p=_site select 7; _x0=_p select 0; _y0=_p select 1; _z=_p select 2;
   if (isNull _b || {!alive _b} || {_old>0 && {(_b getVariable ["fcHP",0])<=0}}) then {
    if (_tier==0) then {FC_VP set [_side,0]};
    _idx call FC_ClearSite;
   } else {
    _f=1 min (_old+_dt*(if ((FC_Doc select _side)==4) then {1.25} else {1})/(_site select 8)); _site set [2,_f];
    if (_old<1) then {
     _b setVariable ["fcHP",(_b getVariable ["fcHP",0])+(_f-_old)];
     _sc=_site select 5; _r=if (_tier==1) then {15} else {7};
     if (_f>=0.1) then {
      if (count _sc==0) then {
       {
        _v=createVehicle ["Land_Misc_Scaffolding",[_x0,_y0,-13],[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_v];
        _v setDir _x; _sc set [count _sc,_v];
       } forEach [0,90,180,270];
      };
      _h=11.5*((1 min ((_f-0.1)/0.5))-1); _a=0;
      {
       _x setPosASL [_x0+_r*cos _a,_y0-_r*sin _a,_z+_h]; _a=_a+90;
      } forEach _sc;
     };
     if (_side==0 && _old<0.4 && _f>=0.4) then {["iv_build_weld",2] call FC_Cue};
     if (_f>=0.4) then {_b setPosASL [_x0,_y0,_z-11*(1-_f)/0.6]};
     if (_old<0.5 && _f>=0.5 && _side==0 && _tier==1) then {
      _idx call FC_BuildMilestone;
     };
     if (_f>=1) then {
      {_x setPosASL [_x0,_y0,_z-16]; deleteVehicle _x} forEach (_sc+(_site select 4));
      _site set [4,[]]; _site set [5,[]];
      if (_side==0) then {["iv_build_done",4] call FC_Cue};
      if (_side==0) then {FC_Built=FC_Built+1};
      _idx call FC_BuildMilestone;
     };
    };
    if (_f>=1 && {isNull (_site select 6)}) then {
     _flag=createVehicle [FC_Flags select (_side+1),[_x0+6,_y0+6,0],[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_flag];
     _site set [6,_flag];
    };
    if (_f>=1 && {(_site select 9)<1}) then {
     _site set [9,1 min ((_site select 9)+_dt)];
     (_site select 6) setPosASL [_x0+6,_y0+6,_z-7*(1-(_site select 9))];
    };
    if (_f>=1 && _tier==2) then {
     {
      if (_x call FC_Ready && {(_x getVariable ["fcSide",-1])==_side} && {_x distance _b<=25}) then {
       _hp=_x getVariable ["fcTaken",0];
       if (_hp>0) then {_hp=0 max (_hp-0.02*_dt); _x setVariable ["fcTaken",_hp]; _x setDamage _hp};
      };
     } forEach FC_HullUnits;
    };
    if (_f>=0.9) then {_list=FC_Forces select _side; _list set [count _list,_b]};
   };
  };
 } forEach FC_Sites;
};
