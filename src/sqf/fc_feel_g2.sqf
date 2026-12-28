// Only the gunner's muzzle and impacts can spend the last ten drops while seated.
FC_FeelReset = {
 FC_NextFeel=0; FC_FxLeft=36; FC_FxCount=0; FC_Kicks=0; FC_NextKick=0;
 FC_Thin=0; FC_Black=0; FC_Muzzles=0; FC_Spall=[0,0,0]; FC_Sabot=0;
 enableCamShake true;
};
FC_Puff = {
 private ["_p","_vel","_life","_size","_c","_end"];
 if (FC_FxLeft<=0) exitWith {false};
 if (FC_FxLeft<=10 && {FC_DirectId>=0} && {count _this<6 || {!(_this select 5)}}) exitWith {false};
 FC_FxLeft=FC_FxLeft-1; FC_FxCount=FC_FxCount+1;
 _p=_this select 0; _vel=_this select 1; _life=_this select 2; _size=_this select 3; _c=_this select 4;
 _end=+_c; _end set [3,0];
 drop [["\Ca\Data\ParticleEffects\Universal\Universal",16,12,8],"","Billboard",1,_life,_p,_vel,0,1.25,1,0.12,_size,[_c,_c,_end],[1],0,0,"","",objNull];
 true
};
FC_Muzzle = {
 private ["_v","_kind","_axis","_p","_arm","_power","_now","_direct"];
 _v=_this; _kind=_v getVariable ["fcAmmo",0]; _now=diag_tickTime; _direct=_v==FC_Seat;
 if (_direct && _now>=FC_NextKick) then {
  _power=[[1.85,0.31,18],[0.48,0.2,29],[0.86,0.25,21],[],[0.17,0.18,34]] select _kind;
  addCamShake _power; FC_Kicks=FC_Kicks+1; FC_NextKick=_now+0.095;
  _v setVariable ["fcKicked",true];
 };
 if (!_direct && FC_FxLeft<=10 || {_now<(_v getVariable ["fcFlashAt",0])}) exitWith {};
 _v setVariable ["fcFlashAt",_now+0.1];
 _axis=_v weaponDirection (_v getVariable ["fcWeapon",""]);
 _arm=if (_kind==0) then {5.8} else {3.4};
 _p=getPosATL _v;
 { _p set [_x,(_p select _x)+_arm*(_axis select _x)] } forEach [0,1,2];
 _p set [2,(_p select 2)+2.1];
 if ([_p,[0,0,0.2],0.105,[0.45,_arm*0.32],[1,0.86,0.47,1],_direct] call FC_Puff) then {
  _p set [2,0.16];
  if ([_p,[0,0,0.95],0.66,[0.8,_arm],[0.61,0.5,0.33,0.42],_direct] call FC_Puff) then {
   FC_Muzzles=FC_Muzzles+1; _v setVariable ["fcMuzzle",true];
  };
 };
};
FC_Impact = {
 private ["_v","_src","_arc","_p","_a","_b","_theta","_c","_direct"];
 _v=_this select 0; _src=_this select 1; _arc=_this select 2;
 _direct=!isNull _src && {_src==FC_Seat};
 if (_direct) then {
  _src setVariable ["fcArc",["FRONT","FLANK","REAR CRIT"] select _arc];
  FC_NextHud=0;
 };
 if (!_direct && FC_FxLeft<=12) exitWith {};
 _a=getPosATL _v; _p=_v modelToWorld [0,0,1.8];
 if (!isNull _src) then {
  _b=getPosATL _src; _theta=((_b select 0)-(_a select 0)) atan2 ((_b select 1)-(_a select 1));
  _p=[(_a select 0)+1.85*sin _theta,(_a select 1)+1.85*cos _theta,1.65];
 };
 _c=[[0.8,0.94,1,1],[1,0.4,0.055,1],[1,0.19,0.025,1]] select _arc;
 if ([_p,[0,0,1.7],[0.13,0.26,0.65] select _arc,[0.7,[1.1,1.5,3.8] select _arc],_c,_direct] call FC_Puff) then {
  FC_Spall set [_arc,(FC_Spall select _arc)+1];
  if (_direct && {_v==FC_ProofTarget}) then {
   if ((_this select 3)=="Sh_120_SABOT") then {FC_Sabot=FC_Sabot+1};
   _v setVariable ["fcDirectHits",(_v getVariable ["fcDirectHits",0])+1];
   diag_log format ["IV_FC|CONTACT|gun=%1|target=%2|arc=%3|ammo=%4",typeOf _src,typeOf _v,_arc,_this select 3];
  };
 };
 {[_p,[6*sin _x,6*cos _x,4+1.5*cos _x],0.29,[0.24,0.05],_c,_direct] call FC_Puff} forEach [20,150,290];
 if (_arc>0) then {
  [_p,[0,0,2],0.55*_arc,[0.45,2.4*_arc],[0.075,0.066,0.057,0.41*_arc],_direct] call FC_Puff;
 };
};
FC_FeelTick = {
 private ["_now","_v","_p","_hurt"];
 _now=diag_tickTime; FC_NextFeel=_now+0.45; FC_FxLeft=36;
 // At most sixteen decks, two drops per deck. No particle-source objects.
 {
  _v=_x;
  if (!isNull _v && {alive _v}) then {
   _hurt=_v getVariable ["fcTaken",0];
   if (_hurt>0.4 && {_now>=(_v getVariable ["fcHazeAt",0])}) then {
    _p=_v modelToWorld [0,-1.7,1.6];
    if (_hurt>0.7) then {
     [_p,[0.15,0,2.2],1.5,[0.7,1.5,2.1],[0.055,0.052,0.05,0.58]] call FC_Puff;
     [_p,[0.45*sin (180*_now),0,2.8],0.54,[0.4,0.08],[1,0.32,0.03,1]] call FC_Puff;
     FC_Black=FC_Black+1; _v setVariable ["fcBlack",true];
    } else {
     [_p,[0.22,0,1.1],1.2,[0.5,1.4],[0.49,0.48,0.46,0.24]] call FC_Puff;
     _v setVariable ["fcHazeAt",_now+1.2]; FC_Thin=FC_Thin+1; _v setVariable ["fcThin",true];
    };
   };
  };
 } forEach FC_HullUnits;
};
