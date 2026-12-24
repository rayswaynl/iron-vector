FC_Blue=[0.19,0.61,1,1];
FC_Red=[1,0.28,0.24,1];
FC_Gold=[1,0.79,0.28,1];
FC_Colors=[FC_Blue,FC_Red,[0.74,0.78,0.75,1]];
// Promotion strip: rank text, three pips, merit bar, three plates with their text.
FC_PromoIds=[160,161,162,163,164,165,166,167,168,170,171,172];
FC_CommandIds=FC_CommandIds+FC_PromoIds;

FC_Selected=0;
FC_Rings=0;
FC_HudFrames=0;
FC_HudTicks=0;

// One geometry writer. Every control has a unique IDC and a reserved
// rectangle or maximum extent in description.ext. Retire a marker by
// collapsing it to zero area, with no control destruction or allocation.
FC_Place = {
 private ["_control","_a","_b"];
 _control=_this select 0;
 _a=ctrlPosition _control; _b=_this select 1;
 if (abs ((_a select 0)-(_b select 0))<0.00001 && abs ((_a select 1)-(_b select 1))<0.00001 && abs ((_a select 2)-(_b select 2))<0.00001 && abs ((_a select 3)-(_b select 3))<0.00001) exitWith {};
 _control ctrlSetPosition (_this select 1);
 _control ctrlCommit 0;
};

FC_TwoDigits = {
 if (_this<10) then {"0"+str _this} else {str _this}
};

FC_Bar = {
 disableSerialization;
 private ["_disp","_id","_rect","_ctrl"];
 _disp=uiNamespace getVariable "FC_HudDisplay";
 _id=_this select 0;
 _rect=+(FC_Rect select _id);
 _rect set [2,(_rect select 2)*(_this select 1)];
 if (_id>=220) then {_rect set [3,(3*FC_PixelY) min (_rect select 3)]};
 _ctrl=_disp displayCtrl _id;
 [_ctrl,_rect] call FC_Place;
};

// North up. Use the same map inset and arena bounds as the baked texture.
FC_Blip = {
 disableSerialization;
 private ["_disp","_ctrl","_p","_n","_u","_v","_w","_h","_x0","_y0"];
 _disp=uiNamespace getVariable "FC_HudDisplay";
 _ctrl=_disp displayCtrl (300+(_this select 0));
 _p=_this select 1; _n=_this select 2;
 _u=((_p select 0)-(FC_MapBounds select 0))/((FC_MapBounds select 2)-(FC_MapBounds select 0));
 _v=((FC_MapBounds select 3)-(_p select 1))/((FC_MapBounds select 3)-(FC_MapBounds select 1));
 _w=(_n*FC_PixelX) min (FC_MapW*0.06); _h=(_n*FC_PixelY) min (FC_MapH*0.06);
 _x0=FC_MapX+FC_MapW*((_u max 0) min 1);
 _y0=FC_MapY+FC_MapH*((_v max 0) min 1);
 _ctrl ctrlSetBackgroundColor (_this select 3);
 [_ctrl,[_x0-_w/2,_y0-_h/2,_w,_h]] call FC_Place;
};

// A cutscene shows the bare world: OA keeps a cutRsc layer on screen under a
// scripted camera, so fade every control. Coming back, the seat decides which
// half of the panel returns.
FC_HudVisible = {
 disableSerialization;
 private ["_disp","_ctrl"];
 if (_this) exitWith {(FC_DirectId>=0) call FC_Layer};
 _disp=uiNamespace getVariable "FC_HudDisplay";
 {_ctrl=_disp displayCtrl _x; _ctrl ctrlSetFade 1; _ctrl ctrlCommit 0} forEach (FC_CommandIds+[441]);
};

FC_HudOpen = {
 disableSerialization;
 private ["_disp","_limit","_i","_rect","_ctrl","_res"];
 cameraEffectEnableHUD true;
 uiNamespace setVariable ["FC_HudDisplay",displayNull];
 uiNamespace setVariable ["FC_Tracks",[]];
 7 cutRsc ["FC_HudLayer","PLAIN"];
 _limit=diag_tickTime+4;
 waitUntil {!isNull (uiNamespace getVariable "FC_HudDisplay") || diag_tickTime>=_limit};
 _disp=uiNamespace getVariable "FC_HudDisplay";
 if (isNull _disp) exitWith {FC_Error="HUD display"};
 _res=getResolution;
 FC_PixelX=safeZoneW/(_res select 0); FC_PixelY=safeZoneH/(_res select 1);
 FC_Rect=[];
 {
  _ctrl=_disp displayCtrl _x;
  if (isNull _ctrl) exitWith {FC_Error="HUD pool"};
  FC_Rect set [_x,ctrlPosition _ctrl];
 } forEach [100,101,102,110,111,130,131,132,400,500,520,430,165];
 if (FC_Error!="") exitWith {};
 _rect=FC_Rect select 101;
 FC_MapX=(_rect select 0)+(_rect select 2)*(FC_MapRect select 0)/256;
 FC_MapY=(_rect select 1)+(_rect select 3)*(FC_MapRect select 1)/256;
 FC_MapW=(_rect select 2)*(FC_MapRect select 2)/256;
 FC_MapH=(_rect select 3)*(FC_MapRect select 3)/256;
 FC_RingW=FC_Rect select 400 select 2; FC_RingH=FC_Rect select 400 select 3;
 FC_HpW=FC_Rect select 500 select 2; FC_HpH=(FC_Rect select 500 select 3) min (3*FC_PixelY);
 FC_PipW=(FC_Rect select 520 select 2) min (5*FC_PixelX);
 FC_PipH=(FC_Rect select 520 select 3) min (5*FC_PixelY);
 FC_SecW=FC_Rect select 430 select 2; FC_SecH=FC_Rect select 430 select 3;
 // Showcase input lights the command keys without overriding battle orders.
 FC_Pressed=-1; FC_ReleaseAt=0;
 FC_FlashKey={FC_Pressed=_this; FC_ReleaseAt=diag_tickTime+0.35};
};

FC_HudTick = {
 disableSerialization;
 private ["_disp","_i","_j","_unit","_members","_team","_hp","_health","_ctrl","_bar","_color","_tex","_tracks","_sector","_state","_owner","_by","_p","_secs","_vp","_id","_active","_selected"];
 _disp=uiNamespace getVariable "FC_HudDisplay";
 if (isNull _disp) exitWith {FC_Error="HUD unloaded"};
 _secs=floor _this;
 (_disp displayCtrl 114) ctrlSetText format ["%1:%2",(floor (_secs/60)) call FC_TwoDigits,(_secs mod 60) call FC_TwoDigits];
 for "_i" from 0 to 1 do {
  _vp=FC_VP select _i;
  (_disp displayCtrl (112+_i)) ctrlSetText str (ceil _vp);
  [110+_i,_vp/500] call FC_Bar;
 };
 _tracks=[]; _health=[];
 for "_i" from 0 to 2 do {
  _sector=FC_Sectors select _i; _state=_sector select 3;
  _owner=FC_Colors select (if ((_state select 0)<0) then {2} else {_state select 0});
  _by=FC_Colors select ((_state select 1) max 0);
  _color=if (_state select 3) then {FC_Gold} else {_owner};
  (_disp displayCtrl (120+_i)) ctrlSetBackgroundColor [(_owner select 0)*0.52,(_owner select 1)*0.52,(_owner select 2)*0.52,1];
  (_disp displayCtrl (140+_i)) ctrlSetTextColor (if (_state select 3) then {FC_Gold} else {[1,1,1,1]});
  (_disp displayCtrl (130+_i)) ctrlSetBackgroundColor _by;
  [130+_i,(_state select 2)/11] call FC_Bar;
  _p=+(_sector select 1); _p set [2,0.15];
  [32+_i,_p,7,_owner] call FC_Blip;
  _ctrl=_disp displayCtrl (430+_i);
  _ctrl ctrlSetTextColor _color;
  _tracks set [count _tracks,[_p,_ctrl,2]];
 };
 for "_i" from 0 to 31 do {
  _hp=0; _unit=objNull;
  if (_i<16) then {
   _unit=FC_HullUnits select _i;
   if (_unit call FC_Ready) then {_hp=1-(_unit getVariable ["fcTaken",0])};
  } else {
   _members=FC_FootTeams select (_i-16) select 0;
   {
    if (_x call FC_Ready) then {
     if (isNull _unit) then {_unit=_x};
     _hp=_hp+1-damage _x;
    };
   } forEach _members;
   _hp=0 max (1 min (_hp/((count _members) max 1)));
  };
  _health set [_i,_hp];
  _active=_hp>0;
  _selected=_i in FC_Selection || {_i==FC_Selected};
  if (!_active) then {[_disp displayCtrl (300+_i),[0,0,0,0]] call FC_Place};
  if (_active) then {
   _team=_unit getVariable ["fcSide",0]; _color=FC_Colors select _team;
   [_i,getPosATL _unit,if (_i<16) then {5} else {3},_color] call FC_Blip;
  };
  if (_i<16) then {
   _ctrl=_disp displayCtrl (400+_i); _bar=_disp displayCtrl (500+_i);
   if (!_active) then {[_ctrl,[0,0,0,0]] call FC_Place; [_bar,[0,0,0,0]] call FC_Place};
   if (_active) then {
    _tex=if (_selected) then {"tex_ring_sel.paa"} else {["tex_ring_vng.paa","tex_ring_bst.paa"] select _team};
    if (ctrlText _ctrl!=_tex) then {_ctrl ctrlSetText _tex};
    _bar ctrlSetBackgroundColor (if (_selected) then {FC_Gold} else {_color});
    private ["_shift"];
    _shift=0;
    for "_j" from (8*_team) to (8*_team+7) do {
     if (_j!=_i && {!isNull (FC_HullUnits select _j)} && {_unit distance (FC_HullUnits select _j)<10}) exitWith {
      _shift=if (_j<_i) then {0.32} else {-0.32};
     };
    };
    _tracks set [count _tracks,[_unit,_ctrl,0,_bar,_hp,_shift]];
   };
  } else {
   if (_i<24) then {
    _ctrl=_disp displayCtrl (504+_i);
    if (!_active) then {[_ctrl,[0,0,0,0]] call FC_Place};
    if (_active) then {
     _ctrl ctrlSetBackgroundColor (if (_selected) then {FC_Gold} else {FC_Blue});
     _tracks set [count _tracks,[_unit,_ctrl,1]];
    };
   };
  };
 };
 private ["_msg","_q","_head","_row","_side","_title","_income","_level","_step"];
 _income=str ((0 call FC_SectorIncome)+(if (([0,0] call FC_Producer)>=0) then {FC_BaseIncome} else {0}));
 if (FC_Scripted) then {(_disp displayCtrl 200) ctrlSetText FC_Title} else {
 (_disp displayCtrl 200) ctrlSetText format ["RP %1  +%2/s     SUP %3/40",floor (FC_RP select 0),_income,FC_Supply select 0];
 };
 _msg=FC_Hint;
 _row=FC_Products select 0 select 7;
 (_disp displayCtrl 279) ctrlSetText (if (([0,3] call FC_Producer)<0) then {"Yard + Doc"} else {_row select 0});
 if ((FC_Doc select 0)<0 && {([0,1] call FC_Producer)>=0}) then {
  _level=2*(FC_Choices select 0);
  _msg=format ["Doctrine   [Y] %1   [U] %2",FC_DocNames select _level,FC_DocNames select (_level+1)];
 };
 _q=FC_Queues select 0;
 if (count _q>0) then {
  _head=_q select 0; _row=FC_Products select 0 select (_head select 0);
  _msg=format ["Q%1   %2   %3%4",count _q,_row select 0,floor (100*(_head select 1)),"%"];
  if ((_head select 1)>=1) then {_msg="Queue held / exit blocked"};
  if (([0,_row select 3] call FC_Producer)<0) then {_msg="Queue held / rebuild producer"};
 } else {
  {
   if (count _x>0 && {(_x select 0)==0} && {(_x select 2)<1}) exitWith {
    _msg=format ["%1   %2%3",["CP","Forward Factory","Support Yard"] select (_x select 1),floor (100*(_x select 2)),"%"];
   };
  } forEach FC_Sites;
 };
 if (FC_Campaign && {count _q==0}) then {_msg=FC_Objective};
 if (FC_SiegeOn && {count _q==0} && {_msg==FC_Hint}) then {_msg=FC_SiegeLine};
 if (FC_Aim>=0) then {_msg="Click target   /   RMB cancel"};
 if (diag_tickTime<FC_NoticeEnd) then {_msg=FC_Notice};
 (_disp displayCtrl 201) ctrlSetText _msg;
 _title="Select a unit";
 _row=FC_Slots select FC_Selected;
 if (count _row>0) then {_title=format ["%1   %2%3",FC_Products select 0 select (_row select 1) select 0,ceil (100*(_health select FC_Selected)),"%"]};
 if (FC_Selected<8 && {count _row>0}) then {_title=(FC_HullUnits select FC_Selected) call FC_CrewText};
 _i=count FC_Selection; _j={_x<16} count FC_Selection;
 if (_i>1) then {_title=format ["%1 selected   /   %2 armor   %3 squads",_i,_j,_i-_j]};
 (_disp displayCtrl 202) ctrlSetText _title;
 call FC_PromoStrip;
 uiNamespace setVariable ["FC_Tracks",_tracks];
 FC_HudTicks=FC_HudTicks+1;
};

// Gold asks for a decision, blue is ready, grey waits.
FC_PromoStrip = {
 disableSerialization;
 private ["_disp","_rank","_xp","_from","_i","_id","_wait","_text","_ink","_plate"];
 _disp=uiNamespace getVariable "FC_HudDisplay"; _rank=FC_Rise select 0; _xp=FC_Merit select 0;
 _from=if (_rank>0) then {FC_RankAt select (_rank-1)} else {0};
 (_disp displayCtrl 160) ctrlSetText (if (_rank<3) then {format ["RANK %1   %2/%3",_rank,_xp,FC_RankAt select _rank]} else {format ["RANK 3   %1 XP",_xp]});
 [165,if (_rank<3) then {(_xp-_from)/((FC_RankAt select _rank)-_from)} else {1}] call FC_Bar;
 for "_i" from 0 to 2 do {
  (_disp displayCtrl (161+_i)) ctrlSetBackgroundColor (if (_i<_rank) then {FC_Gold} else {[0.16,0.2,0.22,1]});
  _id=[0,_i] call FC_PowerOf; _wait=ceil ((FC_PowerAt select 0 select _i)-diag_tickTime);
  _text=format ["R%1   %2",_i+1,FC_PowerNames select _id]; _ink=[0.5,0.56,0.58,1]; _plate=[0.05,0.07,0.08,0.9];
  if ((FC_Owned select 0 select _i)==1) then {
   if (_wait>0) then {_text=format ["%1   %2 s",FC_PowerNames select _id,_wait]; _ink=[0.72,0.78,0.8,1]} else {
    _text=format ["Shift+%1   %2   %3",["G","H","J"] select _i,FC_PowerNames select _id,FC_PowerCost select _id];
    if ((FC_RP select 0)>=(FC_PowerCost select _id)) then {_ink=[1,1,1,1]; _plate=[0.06,0.24,0.42,0.95]} else {_ink=[0.72,0.78,0.8,1]};
   };
   if (FC_Aim==4+_i) then {_plate=[0.5,0.38,0.08,0.95]; _ink=[1,1,1,1]};
  } else {
   if ([0,_i] call FC_CanUnlock) then {_text=format ["Shift+%1   Unlock %2",_i+1,FC_PowerNames select _id]; _ink=[0.06,0.05,0.02,1]; _plate=FC_Gold};
  };
  (_disp displayCtrl (166+_i)) ctrlSetBackgroundColor _plate;
  (_disp displayCtrl (170+_i)) ctrlSetTextColor _ink; (_disp displayCtrl (170+_i)) ctrlSetText _text;
 };
};

FC_HudFrame = {
 disableSerialization;
 private ["_cam","_ctrl","_kind","_p","_screen","_u","_v","_r","_w","_h","_hp","_bar","_rings","_inView"];
 _cam=getPosATL FC_Cam; _rings=0;
 {
  _ctrl=_x select 1; _kind=_x select 2;
  if (_kind==2) then {_p=_x select 0} else {
   _p=getPosATL (_x select 0); _p set [2,0.15];
  };
  _screen=[];
  if (_kind==2 || {(_x select 0) call FC_Ready}) then {_screen=worldToScreen _p};
  _u=safeZoneX-1; _v=safeZoneY-1; _inView=false;
  if (count _screen==2) then {
   _u=_screen select 0; _v=_screen select 1;
   _inView=_u>=safeZoneX+0.02 && _u<=safeZoneX+safeZoneW-0.02 && _v>=safeZoneY+0.06 && _v<=safeZoneY+safeZoneH-0.12;
  };
  if (!_inView) then {
   [_ctrl,[0,0,0,0]] call FC_Place;
   if (_kind==0) then {[_x select 3,[0,0,0,0]] call FC_Place};
  } else {
   if (_kind==0) then {
    _rings=_rings+1; _u=_u+(_x select 5)*FC_RingW;
    _r=((2.2/((_cam distance _p) max 1)) max 0.022) min 0.058;
    _w=FC_RingW min (2*_r); _h=FC_RingH min (2.12*_r);
    _bar=_x select 3; _hp=_x select 4;
    [_bar,[_u-FC_HpW/2,_v+_h*0.52,FC_HpW*_hp,FC_HpH]] call FC_Place;
   } else {
    if (_kind==1) then {_w=FC_PipW; _h=FC_PipH} else {_w=FC_SecW; _h=FC_SecH};
   };
   [_ctrl,[_u-_w/2,_v-_h/2,_w,_h]] call FC_Place;
  };
 } forEach (uiNamespace getVariable "FC_Tracks");
 FC_Rings=_rings;
 FC_HudFrames=FC_HudFrames+1;
};

FC_Dock = {
 disableSerialization;
 private ["_disp","_i","_row","_key","_name","_price"];
 _disp=uiNamespace getVariable "FC_HudDisplay";
 for "_i" from 0 to 1 do {(_disp displayCtrl (115+_i)) ctrlSetText (FC_Teams select _i)};
 for "_i" from 0 to 9 do {
  _key=["B","N","F1","F2","F3","F4","F5","F6","F7","F8"] select _i;
  _name="Cancel"; _price="";
  if (_i<2) then {_name=["Factory","Yard"] select _i; _price=["350","300"] select _i};
  if (_i>=2 && _i<10) then {
   _row=FC_Products select 0 select ([0,2,3,4,5,1,6,7] select (_i-2));
   _name=_row select 0; _price=str (_row select 1);
  };
  (_disp displayCtrl (230+_i)) ctrlSetText format ["[%1]  %2",_key,_price];
  (_disp displayCtrl (270+_i)) ctrlSetText _name;
 };
};
