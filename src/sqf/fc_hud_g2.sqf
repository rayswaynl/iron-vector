FC_Blue=[0.19,0.61,1,1];
FC_Red=[1,0.28,0.24,1];
FC_Gold=[1,0.79,0.28,1];
FC_Colors=[FC_Blue,FC_Red,[0.74,0.78,0.75,1]];
// Promotion strip: rank text, three pips, merit bar, three plates with their text.
FC_PromoIds=[160,161,162,163,164,165,166,167,168,170,171,172];
FC_CommandIds=FC_CommandIds+FC_PromoIds;
// Siege artillery, ten controls for each of two corridors: the plate with the
// seconds, the sign in the centre and eight marks on the rim of the danger area.
FC_LaneIds=[460,461,462,463,464,465,466,467,468,469,470,471,472,473,474,475,476,477,478,479];
FC_CommandIds=FC_CommandIds+FC_LaneIds;
FC_LanesUp=0;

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
 if (abs ((_a select 0)-(_b select 0))<0.0005 && abs ((_a select 1)-(_b select 1))<0.0005 && abs ((_a select 2)-(_b select 2))<0.0005 && abs ((_a select 3)-(_b select 3))<0.0005) exitWith {};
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

// Cache palette indices, since OA cannot compare two color arrays with ==.
FC_HudFill = {
 private ["_id","_tone"];
 _id=_this select 1; _tone=_this select 2;
 if ((FC_HudBg select _id)==_tone) exitWith {};
 (_this select 0) ctrlSetBackgroundColor (FC_HudPalette select _tone);
 FC_HudBg set [_id,_tone];
};
FC_HudInk = {
 private ["_id","_tone"];
 _id=_this select 1; _tone=_this select 2;
 if ((FC_HudFg select _id)==_tone) exitWith {};
 (_this select 0) ctrlSetTextColor (FC_HudPalette select _tone);
 FC_HudFg set [_id,_tone];
};
FC_HudText = {
 private ["_id","_text"];
 _id=_this select 1; _text=_this select 2;
 if ((FC_HudLabels select _id)==_text) exitWith {};
 (_this select 0) ctrlSetText _text;
 FC_HudLabels set [_id,_text];
};

// North up. Use the same map inset and arena bounds as the baked texture.
FC_Blip = {
 disableSerialization;
 private ["_disp","_ctrl","_id","_p","_n","_u","_v","_w","_h","_x0","_y0"];
 _disp=uiNamespace getVariable "FC_HudDisplay";
 _id=300+(_this select 0); _ctrl=_disp displayCtrl _id;
 _p=_this select 1; _n=_this select 2;
 _u=((_p select 0)-(FC_MapBounds select 0))/((FC_MapBounds select 2)-(FC_MapBounds select 0));
 _v=((FC_MapBounds select 3)-(_p select 1))/((FC_MapBounds select 3)-(FC_MapBounds select 1));
 _w=(_n*FC_PixelX) min (FC_MapW*0.06); _h=(_n*FC_PixelY) min (FC_MapH*0.06);
 _x0=FC_MapX+FC_MapW*((_u max 0) min 1);
 _y0=FC_MapY+FC_MapH*((_v max 0) min 1);
 [_ctrl,_id,_this select 3] call FC_HudFill;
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
 uiNamespace setVariable ["FC_CommsDisplay",displayNull];
 7 cutRsc ["FC_HudLayer","PLAIN"];
 8 cutRsc ["FC_CommsLayer","PLAIN",0];
 _limit=diag_tickTime+4;
 waitUntil {(!isNull (uiNamespace getVariable "FC_HudDisplay") && !isNull (uiNamespace getVariable "FC_CommsDisplay")) || diag_tickTime>=_limit};
 if (isNull (uiNamespace getVariable "FC_CommsDisplay")) exitWith {FC_Error="radio display"};
 [1,0] call FC_CommsFade;
 _disp=uiNamespace getVariable "FC_HudDisplay";
 if (isNull _disp) exitWith {FC_Error="HUD display"};
 // 0..2 are the side colors, 3 gold, 4 white, 5..7 their dark sector plates.
 FC_HudPalette=FC_Colors+[FC_Gold,[1,1,1,1]];
 {FC_HudPalette set [count FC_HudPalette,[(_x select 0)*0.52,(_x select 1)*0.52,(_x select 2)*0.52,1]]} forEach FC_Colors;
 FC_HudBg=[]; FC_HudFg=[]; FC_HudLabels=[];
 {FC_HudBg set [_x,-1]; FC_HudFg set [_x,-1]; FC_HudLabels set [_x,""]} forEach FC_CommandIds;
 _res=getResolution;
 FC_PixelX=safeZoneW/(_res select 0); FC_PixelY=safeZoneH/(_res select 1);
 FC_Rect=[];
 {
  _ctrl=_disp displayCtrl _x;
  if (isNull _ctrl) exitWith {FC_Error="HUD pool"};
  FC_Rect set [_x,ctrlPosition _ctrl];
 } forEach [100,101,102,110,111,130,131,132,400,500,520,430,165,460,461,462];
 FC_LanesUp=0;
 if (FC_Error!="") exitWith {};
 _rect=FC_Rect select 101;
 FC_MapX=(_rect select 0)+(_rect select 2)*(FC_MapRect select 0)/256;
 FC_MapY=(_rect select 1)+(_rect select 3)*(FC_MapRect select 1)/256;
 FC_MapW=(_rect select 2)*(FC_MapRect select 2)/256;
 FC_MapH=(_rect select 3)*(FC_MapRect select 3)/256;
 FC_RingW=FC_Rect select 400 select 2; FC_RingH=FC_Rect select 400 select 3;
 FC_HpW=FC_Rect select 500 select 2; FC_HpH=FC_Rect select 500 select 3;
 FC_PipW=FC_Rect select 520 select 2; FC_PipH=FC_Rect select 520 select 3;
 FC_SecW=FC_Rect select 430 select 2; FC_SecH=FC_Rect select 430 select 3;
 // Showcase input lights the command keys without overriding battle orders.
 FC_Pressed=-1; FC_ReleaseAt=0;
 FC_FlashKey={FC_Pressed=_this; FC_ReleaseAt=diag_tickTime+0.35};
};

// The whole panel, five times a second. All of it on one frame costs that frame, so
// in a battle its four parts take four frames in a row.
FC_HudPart=0; FC_HudRows=[]; FC_HudHealth=[];
FC_HudTick = {
 FC_HudPart=0; _this call FC_HudHead;
 [0,15] call FC_HudUnits; [16,31] call FC_HudUnits; call FC_HudFoot;
};
FC_HudStep = {
 private ["_part"];
 _part=FC_HudPart; FC_HudPart=(_part+1) mod 4;
 if (_part==0) then {FC_NextHud=diag_tickTime+0.2; _this call FC_HudHead};
 if (_part==1) then {[0,15] call FC_HudUnits};
 if (_part==2) then {[16,31] call FC_HudUnits};
 if (_part==3) then {call FC_HudFoot};
};
FC_HudHead = {
 disableSerialization;
 private ["_disp","_ctrl","_color","_sector","_state","_owner","_by","_p","_secs","_vp"];
 _disp=uiNamespace getVariable "FC_HudDisplay";
 if (isNull _disp) exitWith {FC_Error="HUD unloaded"};
 _secs=floor _this;
 [_disp displayCtrl 114,114,format ["%1:%2",(floor (_secs/60)) call FC_TwoDigits,(_secs mod 60) call FC_TwoDigits]] call FC_HudText;
 for "_i" from 0 to 1 do {
  _vp=FC_VP select _i;
  [_disp displayCtrl (112+_i),112+_i,str (ceil _vp)] call FC_HudText;
  [110+_i,_vp/500] call FC_Bar;
 };
 FC_HudRows=[]; FC_HudHealth=[];
 for "_i" from 0 to 2 do {
  _sector=FC_Sectors select _i; _state=_sector select 3;
  _owner=if ((_state select 0)<0) then {2} else {_state select 0};
  _by=(_state select 1) max 0;
  _color=if (_state select 3) then {3} else {_owner};
  [_disp displayCtrl (120+_i),120+_i,5+_owner] call FC_HudFill;
  [_disp displayCtrl (140+_i),140+_i,if (_state select 3) then {3} else {4}] call FC_HudInk;
  [_disp displayCtrl (130+_i),130+_i,_by] call FC_HudFill;
  [130+_i,(_state select 2)/11] call FC_Bar;
  _p=+(_sector select 1); _p set [2,0.15];
  [32+_i,_p,7,_owner] call FC_Blip;
  _ctrl=_disp displayCtrl (430+_i);
  [_ctrl,430+_i,_color] call FC_HudInk;
  FC_HudRows set [count FC_HudRows,[_p,_ctrl,2]];
 };
};
// The units of a range of slots: health, dot on the map, ring and bar in the field.
FC_HudUnits = {
 disableSerialization;
 private ["_disp","_unit","_members","_team","_hp","_ctrl","_bar","_tex","_active","_selected","_positions","_p","_q","_dx","_dy","_shift"];
 _disp=uiNamespace getVariable "FC_HudDisplay";
 if ((_this select 0)<16) then {
  _positions=[];
  {_positions set [count _positions,if (isNull _x) then {[]} else {getPosATL _x}]} forEach FC_HullUnits;
 };
 for "_i" from (_this select 0) to (_this select 1) do {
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
  FC_HudHealth set [_i,_hp];
  _active=_hp>0;
  _selected=_i in FC_Selection || {_i==FC_Selected};
  if (!_active) then {[_disp displayCtrl (300+_i),[0,0,0,0]] call FC_Place};
  if (_active) then {
   _team=_unit getVariable ["fcSide",0];
   _p=if (_i<16) then {_positions select _i} else {getPosATL _unit};
   [_i,_p,if (_i<16) then {5} else {3},_team] call FC_Blip;
  };
  if (_i<16) then {
   _ctrl=_disp displayCtrl (400+_i); _bar=_disp displayCtrl (500+_i);
   if (!_active) then {[_ctrl,[0,0,0,0]] call FC_Place; [_bar,[0,0,0,0]] call FC_Place};
   if (_active) then {
    _tex=if (_selected) then {"tex_ring_sel.paa"} else {["tex_ring_vng.paa","tex_ring_bst.paa"] select _team};
    [_ctrl,400+_i,_tex] call FC_HudText;
    [_bar,500+_i,if (_selected) then {3} else {_team}] call FC_HudFill;
    _shift=0;
    for "_j" from (8*_team) to (8*_team+7) do {
     _q=_positions select _j;
     if (_j!=_i && {count _q>0}) then {
      _dx=(_p select 0)-(_q select 0); _dy=(_p select 1)-(_q select 1);
      if (_dx*_dx+_dy*_dy<100) then {_shift=if (_j<_i) then {0.32} else {-0.32}};
     };
     if (_shift!=0) exitWith {};
    };
    FC_HudRows set [count FC_HudRows,[_unit,_ctrl,0,_bar,_hp,_shift,_selected]];
   };
  } else {
   if (_i<24) then {
    _ctrl=_disp displayCtrl (504+_i);
    if (!_active) then {[_ctrl,[0,0,0,0]] call FC_Place};
    if (_active) then {
     [_ctrl,504+_i,if (_selected) then {3} else {0}] call FC_HudFill;
     FC_HudRows set [count FC_HudRows,[_unit,_ctrl,1]];
    };
   };
  };
 };
};
// Points, supply, the message line, the name of the selection and the powers.
FC_HudFoot = {
 disableSerialization;
 private ["_disp","_i","_j","_msg","_q","_head","_row","_title","_income","_level"];
 _disp=uiNamespace getVariable "FC_HudDisplay";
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
 if (count _row>0) then {_title=format ["%1   %2%3",FC_Products select 0 select (_row select 1) select 0,ceil (100*(FC_HudHealth select FC_Selected)),"%"]};
 if (FC_Selected<8 && {count _row>0}) then {_title=(FC_HullUnits select FC_Selected) call FC_CrewText};
 _i=count FC_Selection; _j={_x<16} count FC_Selection;
 if (_i>1) then {_title=format ["%1 selected   /   %2 armor   %3 squads",_i,_j,_i-_j]};
 (_disp displayCtrl 202) ctrlSetText _title;
 call FC_PromoStrip;
 uiNamespace setVariable ["FC_Tracks",FC_HudRows];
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
    _w=FC_RingW; _h=FC_RingH;
    if (!(_x select 6) && FC_Z>96) then {
     _r=((3.2/((_cam distance _p) max 1)) max 0.028) min 0.058;
     _w=FC_RingW min (2*_r); _h=FC_RingH min (2.12*_r);
    };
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

// Both corridors of a siege, projected from the ground. Marks and sign show only
// what is on the screen. The plate stays inside it, so a corridor beside the view
// still counts down at the edge. The first plate stands above its sign and the
// second one below, and it moves down when the two would still cover each other.
FC_LaneMarks = {
 disableSerialization;
 private ["_disp","_rows","_k","_i","_row","_pt","_u","_v","_size","_rect","_low","_high","_first"];
 _rows=call FC_LanesDue; _first=[];
 if (count _rows==0 && FC_LanesUp==0) exitWith {};
 _disp=uiNamespace getVariable "FC_HudDisplay";
 for "_k" from 0 to 1 do {
  if (_k<count _rows || _k<FC_LanesUp) then {
   for "_i" from 0 to 9 do {
    _rect=[0,0,0,0]; _pt=[];
    if (_k<count _rows) then {
     _row=_rows select _k; _size=FC_Rect select (460+(_i min 2));
     _pt=worldToScreen (if (_i<2) then {[_row select 0,_row select 1,0]} else {[_row,FC_LaneRim select (_i-2)] call FC_LanePoint});
    };
    // Behind the camera there is no place on the screen. Count down at the top.
    if (_i==0 && _k<count _rows && count _pt!=2) then {_pt=[safeZoneX+safeZoneW/2,safeZoneY]};
    if (count _pt==2) then {
     _u=_pt select 0; _v=_pt select 1; _low=safeZoneY+0.08*safeZoneH; _high=safeZoneY+0.86*safeZoneH;
     if (_i==0) then {
      _v=_v+([-1.7,1.7] select _k)*(_size select 3);
      _u=(_u max (safeZoneX+(_size select 2)/2)) min (safeZoneX+safeZoneW-(_size select 2)/2);
      _v=(_v max (_low+1.2*_k*(_size select 3))) min (_high-1.2*(1-_k)*(_size select 3));
      if (_k==0) then {_first=[_u,_v]} else {
       if (count _first==2 && {abs (_u-(_first select 0))<(_size select 2)} && {abs (_v-(_first select 1))<1.2*(_size select 3)}) then {_v=(_first select 1)+1.2*(_size select 3)};
      };
      (_disp displayCtrl (460+10*_k)) ctrlSetText (if ((_row select 3)>0) then {format ["ARTILLERY CORRIDOR  %1s",(_row select 3) call FC_Tenths]} else {"ARTILLERY CORRIDOR  FIRE"});
     };
     if (_u>=safeZoneX && _u<=safeZoneX+safeZoneW && _v>=_low && _v<=_high) then {_rect=[_u-(_size select 2)/2,_v-(_size select 3)/2,_size select 2,_size select 3]};
    };
    [_disp displayCtrl (460+10*_k+_i),_rect] call FC_Place;
   };
  };
 };
 FC_LanesUp=2 min count _rows;
 if (FC_LanesUp>0) then {FC_MarkFrames=FC_MarkFrames+1};
};
// Always one decimal, so the plate does not jump: 4 reads 4.0.
FC_Tenths = {
 private ["_n"];
 _n=ceil (10*_this);
 format ["%1.%2",floor (_n/10),_n mod 10]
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
