// Orders: instant answer on the click, places for every unit, shared columns.
// Searches run in the background. The frame callback alone publishes routes.
FC_RingFrame=-1; FC_RingBad=false; FC_RingAt=[]; FC_PingSerial=-1; FC_NextAck=0; FC_AckFrame=-1; FC_Glides=0;

// Snap to the closest connected cell around a wall. Never index a negative cell.
FC_Road = {
 private ["_p","_best","_pick","_i","_j","_q","_cell","_d"];
 _p=_this; _best=10000; _pick=[];
 for "_i" from -2 to 2 do {
  for "_j" from -2 to 2 do {
   _cell=[(_p select 0)+10*_i,(_p select 1)+10*_j] call FC_Cell;
   if (_cell>=0 && {(FC_Edges select _cell)>0}) then {
    _q=_cell call FC_Point;
    _d=((_p select 0)-(_q select 0))^2+((_p select 1)-(_q select 1))^2;
    if (_d<_best) then {_best=_d; _pick=_q};
   };
  };
 };
 _pick
};
// Start a search from an open cell even if the unit hangs over a blocked one.
FC_Footing = {
 private ["_p","_cell"];
 _p=_this; _cell=_p call FC_Cell;
 if (_cell<0 || {(FC_Blocked select _cell)==49} || {(FC_Edges select _cell)==0}) then {_p=_p call FC_Road};
 _p
};
FC_Firm = {
 private ["_cell"];
 _cell=_this call FC_Cell;
 _cell>=0 && {(FC_Edges select _cell)>0} && {_this call FC_Dry}
};

// Breadth first over real edges, so a place behind a wall never counts as near.
FC_Flood = {
 private ["_out","_i","_most"];
 _out=[_this select 0]; _most=_this select 1; _i=0;
 while {_i<count _out && count _out<_most} do {
  {if (!((_x select 0) in _out)) then {_out set [count _out,_x select 0]}} forEach ((_out select _i) call FC_Fan);
  _i=_i+1;
 };
 _out
};
// Where every other unit stands or is about to stand, as [column, row, hull].
FC_Reserved = {
 private ["_base","_skip","_bi","_bj","_out","_cell","_u"];
 _base=_this select 0; _skip=_this select 1; _out=[];
 _bi=_base mod FC_Cols; _bj=floor (_base/FC_Cols);
 {
  if (count (FC_Slots select _x)>0 && {!(_x in _skip)} && {!(_x in FC_Retiring)}) then {
   _cell=FC_Berths select _x;
   if (_cell<0) then {_u=_x call FC_Leader; if (!isNull _u) then {_cell=(getPosATL _u) call FC_Cell}};
   if (_cell>=0 && {abs ((_cell mod FC_Cols)-_bi)<9} && {abs (floor (_cell/FC_Cols)-_bj)<9}) then {
    _out set [count _out,[_cell mod FC_Cols,floor (_cell/FC_Cols),_x<16]];
   };
  };
 } forEach FC_Commanders;
 {_cell=(_x select 2) call FC_Cell; _out set [count _out,[_cell mod FC_Cols,floor (_cell/FC_Cols),true]]} forEach FC_Bays;
 _out
};
// Two hulls keep 14 m between centres. A squad takes any cell of its own. No hull
// parks on a causeway of one lane or in its mouth: nobody could pass it.
FC_Vacant = {
 private ["_i","_j","_hull","_ok","_need"];
 _i=(_this select 0) mod FC_Cols; _j=floor ((_this select 0)/FC_Cols); _hull=_this select 1; _ok=true;
 if (_hull && FC_Running && {(_this select 0) in FC_Narrow}) exitWith {false};
 {
  _need=if (_hull && {_x select 2}) then {2} else {1};
  if (((_x select 0)-_i)^2+((_x select 1)-_j)^2<_need) exitWith {_ok=false};
 } forEach (_this select 2);
 _ok
};
// The first choice is the very cell that was clicked.
FC_Berth = {
 private ["_id","_base","_used","_spot"];
 _id=_this select 0; _base=(_this select 1) call FC_Cell; _spot=_base;
 _used=[_base,[_id]] call FC_Reserved;
 {if ([_x,_id<16,_used] call FC_Vacant) exitWith {_spot=_x}} forEach ([_base,60] call FC_Flood);
 FC_Berths set [_id,_spot];
 _spot call FC_Point
};

// True where the dry ground is narrower than seven metres on either side of the way.
FC_Tight = {
 private ["_x0","_y0","_dx","_dy"];
 _x0=_this select 0; _y0=_this select 1; _dx=7*(_this select 2); _dy=7*(_this select 3);
 !([_x0+_dy,_y0-_dx,0] call FC_Firm) || {!([_x0-_dy,_y0+_dx,0] call FC_Firm)}
};
// The engine finds its own way between two points of a squad and likes to cut the
// corner of a moat. So a leg over narrow dry ground gets points on its middle line:
// one where it gets narrow, then one every fourteen metres. Rows: [x, y, narrow].
FC_Stones = {
 private ["_from","_to","_out","_dx","_dy","_len","_d","_last","_x0","_y0","_was","_now"];
 _from=_this select 0; _out=[]; _was=false;
 {
  _to=_x; _dx=(_to select 0)-(_from select 0); _dy=(_to select 1)-(_from select 1); _len=(sqrt (_dx*_dx+_dy*_dy)) max 0.01;
  _dx=_dx/_len; _dy=_dy/_len; _last=0; _now=false;
  if (FC_WaterMaxZ>=0) then {
   for "_d" from 6 to (_len-8) step 4 do {
    _x0=(_from select 0)+_d*_dx; _y0=(_from select 1)+_d*_dy; _now=[_x0,_y0,_dx,_dy] call FC_Tight;
    if (_now && {_d-_last>=14 || {!_was && _d-_last>=6}}) then {_out set [count _out,[_x0,_y0,true]]; _last=_d};
    _was=_now;
   };
   _now=[_to select 0,_to select 1,_dx,_dy] call FC_Tight;
  };
  _out set [count _out,[_to select 0,_to select 1,_now]]; _was=_now; _from=_to;
 } forEach (_this select 1);
 _out
};
// Infantry rows are [x, y, spread x, spread y, how close everybody has to come]. A
// squad walks in file beside the lane, then lines up abreast on its own spot. On
// narrow ground and just before it the file keeps to the middle. It closes up where
// it turns onto a causeway and strolls past the points of a straight one.
FC_Walkway = {
 private ["_from","_to","_route","_side","_rows","_i","_last","_dx","_dy","_len","_x0","_y0","_near","_ox","_oy","_ahead"];
 _from=_this select 0; _route=[_from,_this select 1] call FC_Stones; _side=_this select 2; _rows=[]; _last=(count _route)-1;
 for "_i" from 0 to _last do {
  _to=_route select _i;
  _dx=(_to select 0)-(_from select 0); _dy=(_to select 1)-(_from select 1); _len=(sqrt (_dx*_dx+_dy*_dy)) max 0.01;
  _dx=_dx/_len; _dy=_dy/_len; _x0=(_to select 0)+_side*_dy; _y0=(_to select 1)-_side*_dx;
  if (_i==_last) then {_rows set [_i,[_to select 0,_to select 1,1,0,2.1]]} else {
   _near=4; _ahead=_route select (_i+1);
   if ((_to select 2) || (_ahead select 2)) then {
    // Straight on, or a turn that needs everyone on the middle line first.
    _ox=(_ahead select 0)-(_to select 0); _oy=(_ahead select 1)-(_to select 1);
    _near=if (_dx*_ox+_dy*_oy>0.94*sqrt (_ox*_ox+_oy*_oy)) then {7} else {3};
    _x0=_to select 0; _y0=_to select 1;
   } else {
    if (_side!=0 && {!([_x0,_y0,0] call FC_Firm)}) then {_x0=_to select 0; _y0=_to select 1};
   };
   _rows set [_i,[_x0,_y0,_dx,_dy,_near]];
  };
  _from=_to;
 };
 _rows
};

// Plan outside onEachFrame. Publish in one array write as [ticket, goal,
// route, column rank, detour]. A new click, seat change or rematch voids it.
FC_PlanOrder = {
 private ["_id","_goal","_flank","_serial","_v","_from","_via","_first","_last","_sign","_route","_a","_b"];
 _id=_this select 0; _goal=_this select 1; _flank=_this select 2; _serial=_this select 3;
 _v=_id call FC_Leader;
 if (!(_v call FC_Ready)) exitWith {};
 _from=(getPosATL _v) call FC_Footing; _via=[]; _route=[];
 if (count _from==0) exitWith {FC_Berths set [_id,-1]; _serial call FC_Reject};
 if (_flank) then {
  _sign=if ((_goal select 1)>512) then {-1} else {1};
  _via=[(_goal select 0)-20,(_goal select 1)+50*_sign,0] call FC_Road;
 };
 if (count _via>0) then {
  _first=[_from,_via] call FC_FindPath; _last=[_via,_goal] call FC_FindPath;
  if (count _first>0 && count _last>0) then {
   // A detour that comes back down the same street is no flank.
   _a=if (count _first>1) then {_first select ((count _first)-2)} else {_from}; _b=_last select 0;
   if (((_via select 0)-(_a select 0))*((_b select 0)-(_via select 0))+((_via select 1)-(_a select 1))*((_b select 1)-(_via select 1))>=0) then {_route=_first+_last};
  };
 };
 if (count _route==0) then {_route=[_from,_goal] call FC_FindPath};
 if ((FC_Tickets select _id)!=_serial) exitWith {};
 if (count _route==0) exitWith {FC_Berths set [_id,-1]; _serial call FC_Reject};
 if (_id>=16) then {_route=[_from,_route,0] call FC_Walkway};
 FC_Paths set [_id,[_serial,_goal,_route,[],false,_from]];
};
FC_RequestOrder = {
 private ["_id","_goal","_spot"];
 _id=_this select 0; _goal=_this select 1;
 if (_id==FC_DirectId || {(_goal call FC_Cell)<0}) exitWith {false};
 _spot=_goal call FC_Road;
 if (count _spot==0) exitWith {false};
 FC_Wanted set [_id,[+_goal,_this select 2]];
 _spot=[_id,_spot] call FC_Berth;
 FC_Serial=FC_Serial+1; FC_Tickets set [_id,FC_Serial]; FC_Paths set [_id,[]];
 [[_id],FC_Serial,FC_PlanOrder,[_id,_spot,_this select 2,FC_Serial]] call FC_Launch;
 true
};

// Everyone in a mixed selection gets a ticket in the same frame. Hulls keep
// rolling on their old line until the shared plan is ready. The third argument, if
// there is one, is the pause between its searches.
FC_Column = {
 private ["_ids","_goal"];
 _goal=(_this select 1) call FC_Road; _ids=[];
 {if (_x!=FC_DirectId && {(_x call FC_Leader) call FC_Ready}) then {_ids set [count _ids,_x]}} forEach (_this select 0);
 if (count _goal==0 || count _ids==0) exitWith {false};
 FC_Serial=FC_Serial+1;
 {
  FC_Tickets set [_x,FC_Serial]; FC_Paths set [_x,[]]; FC_Berths set [_x,-1];
  FC_Wanted set [_x,[_goal,false,FC_Serial]];
 } forEach _ids;
 [_ids,FC_Serial,FC_PlanColumn,[_ids,_goal,FC_Serial,if (count _this>2) then {_this select 2} else {0}]] call FC_Launch;
 true
};
FC_Length = {
 private ["_sum","_from"];
 _from=_this select 0; _sum=0;
 {_sum=_sum+sqrt (((_from select 0)-(_x select 0))^2+((_from select 1)-(_x select 1))^2); _from=_x} forEach (_this select 1);
 _sum
};
// Rows are [key, ...]. Smallest key first.
FC_Sorted = {
 private ["_in","_out","_best","_pick","_i"];
 _in=+_this; _out=[];
 while {count _in>0} do {
  _best=1000000; _pick=0; _i=0;
  {if ((_x select 0)<_best) then {_best=_x select 0; _pick=_i}; _i=_i+1} forEach _in;
  _out set [count _out,_in select _pick]; _in set [_pick,-1]; _in=_in-[-1];
 };
 _out
};
// Metres from each waypoint to the approach point, negative beyond it.
FC_Milestones = {
 private ["_near","_tail","_from","_out","_i","_sum"];
 _near=_this select 0; _tail=_this select 1; _from=_this select 2; _out=[]; _sum=0;
 for "_i" from ((count _near)-1) to 0 step -1 do {
  if (_i<(count _near)-1) then {_sum=_sum+([_near select _i,[_near select (_i+1)]] call FC_Length)};
  _out set [_i,_sum];
 };
 _sum=0;
 {_sum=_sum-([_from,[_x]] call FC_Length); _from=_x; _out set [count _out,_sum]} forEach _tail;
 _out
};
// One trunk runs from the nearest unit to an approach point 34 m short of the
// goal. Anyone within 45 m joins it at its first corner, so hulls enter a
// throat in file. Rank follows real distance left. The first hull takes the
// farthest place, squads take the flanks. Squads beside the hulls let them
// through first, then follow in file, one squad after the other.
FC_PlanColumn = {
 private ["_ids","_goal","_serial","_base","_head","_best","_from","_d","_i","_trunk","_stage","_p","_q","_len","_f","_shared","_rows","_route","_cells","_used","_n","_ax","_ay","_lat","_places","_row","_id","_place","_tail","_ahead","_planned","_side","_key","_pick","_marks","_front","_foot","_hop","_x0","_gap"];
 _ids=_this select 0; _goal=_this select 1; _serial=_this select 2; _gap=_this select 3; _base=_goal call FC_Cell;
 _head=[]; _best=1000000; _rows=[];
 {
  _from=(getPosATL (_x call FC_Leader)) call FC_Footing;
  if (count _from>0) then {
   _rows set [count _rows,[0,_x,_from]];
   // Hulls lead. A squad close to the goal must not pull the column aside.
   _d=([_from call FC_Cell,_base] call FC_Reckon)+(if (_x<16) then {0} else {5000});
   _rows set [(count _rows)-1,[_d,_x,_from]];
   if (_d<_best) then {_best=_d; _head=_from};
  };
 } forEach _ids;
 if (count _head==0) exitWith {_serial call FC_Reject};
 _trunk=[_head,_goal,_gap] call FC_FindPath;
 if (count _trunk==0) exitWith {_serial call FC_Reject};
 // Walk back along the trunk from the goal to find the approach point.
 _stage=+_head; _shared=[]; _len=0; _p=_goal;
 for "_i" from ((count _trunk)-1) to 0 step -1 do {
  _q=if (_i>0) then {_trunk select (_i-1)} else {_head};
  _d=[_p,[_q]] call FC_Length;
  if (_len+_d>34) exitWith {
   _f=(34-_len)/_d;
   _stage=((([(_p select 0)+_f*((_q select 0)-(_p select 0)),(_p select 1)+_f*((_q select 1)-(_p select 1)),0]) call FC_Cell) call FC_Point);
   for "_n" from 0 to (_i-1) do {_shared set [_n,_trunk select _n]};
   _shared set [count _shared,_stage];
  };
  _len=_len+_d; _p=_q;
 };
 // A hop shorter than that needs no file. Everyone drives to a place directly.
 _hop=count _shared==0;
 // Everyone's way to the approach point, then one ranking for all.
 _planned=[];
 {
  _id=_x select 1; _from=_x select 2; _route=[];
  if (_hop) then {_planned set [count _planned,[_x select 0,_id,_from,[]]]} else {
  if (([_from call FC_Cell,_head call FC_Cell] call FC_Reckon)<=55 && {_id<16 || {(_x select 0)-5000>=_best mod 5000}}) then {
   // Join at the first corner of the trunk, so the rank below is real metres.
   _route=[_from,_shared select 0,_gap] call FC_FindPath;
   if (count _route>0) then {for "_n" from 1 to ((count _shared)-1) do {_route set [count _route,_shared select _n]}};
  } else {_route=[_from,_stage,_gap] call FC_FindPath};
  if (count _route>0 || {(_from call FC_Cell)==(_stage call FC_Cell)}) then {
   _planned set [count _planned,[[_from,_route] call FC_Length,_id,_from,_route]];
  };
  };
 } forEach _rows;
 _planned=_planned call FC_Sorted;
 if (({(FC_Tickets select _x)==_serial} count _ids)==0) exitWith {};
 _used=[_base,_ids] call FC_Reserved; _cells=[_base,90] call FC_Flood;
 _len=([_stage,[_goal]] call FC_Length) max 0.01;
 _ax=((_goal select 0)-(_stage select 0))/_len; _ay=((_goal select 1)-(_stage select 1))/_len;
 _n={(_x select 1)<16} count _planned; _places=[];
 {
  if (count _places>=_n) exitWith {};
  if ([_x,true,_used] call FC_Vacant) then {
   _used set [count _used,[_x mod FC_Cols,floor (_x/FC_Cols),true]];
   _places set [count _places,[-([_stage,[_x call FC_Point]] call FC_Length),_x]];
  };
 } forEach _cells;
 _places=_places call FC_Sorted;
 _rows=[]; _n=0; _ahead=-1; _side=1; _front=1000000; _foot=0;
 {if ((_x select 1)<16) then {_front=_front min (_x select 0)}} forEach _planned;
 {
  _id=_x select 1; _route=_x select 3; _place=-1;
  if (_id<16) then {
   if (_n<count _places) then {_place=_places select _n select 1; _n=_n+1};
  } else {
   _best=1000000; _x0=_x select 2;
   {
    if ([_x,false,_used] call FC_Vacant) then {
     _p=_x call FC_Point;
     _lat=((_p select 0)-(_goal select 0))*_ay-((_p select 1)-(_goal select 1))*_ax;
     _key=0.4*([_goal,[_p]] call FC_Length)-(25 min abs _lat)+(if (_lat*_side<0) then {6} else {0})+0.4*(90 min ([_x0,[_p]] call FC_Length));
     if (_key<_best) then {_best=_key; _place=_x};
    };
   } forEach _cells;
   if (_place>=0) then {
    _used set [count _used,[_place mod FC_Cols,floor (_place/FC_Cols),false]];
    _p=_place call FC_Point;
    _lat=((_p select 0)-(_goal select 0))*_ay-((_p select 1)-(_goal select 1))*_ax;
    _side=if (_lat<0) then {1} else {-1};
   };
  };
  if (_place>=0) then {
   _p=_place call FC_Point; _tail=[];
   if (_hop) then {_stage=_x select 2};
   if (_place!=(_stage call FC_Cell)) then {_tail=[_stage,_p,_gap] call FC_FindPath};
   if (count _tail>0 || {_place==(_stage call FC_Cell)}) then {
    if (count _route+count _tail==0) then {_tail=[_p]};
    _marks=[];
    if (_id<16) then {
     if (!_hop) then {_marks=[_serial,_ahead,[_route,_tail,_stage] call FC_Milestones]; _ahead=_id};
     _route=_route+_tail;
    } else {
     // On foot the shortest way is straight to the spot, not over the file.
     _route=[_x select 2,_p,_gap] call FC_FindPath;
     _route=[_x select 2,_route,-6.5*_side] call FC_Walkway;
     if (!_hop && {(_x select 0)>_front-30}) then {_marks=[_serial,_x select 0,_foot,diag_tickTime+22]};
     _foot=_foot+1;
    };
    _rows set [count _rows,[_id,_place,[_serial,_p,_route,_marks,false,_x select 2]]];
   };
  };
 } forEach _planned;
 if (count _rows==0) exitWith {_serial call FC_Reject};
 if (count _rows<count _ids) then {FC_Notice="No free firing position"; FC_NoticeEnd=diag_tickTime+3};
 {
  _id=_x select 0;
  if ((FC_Tickets select _id)==_serial) then {FC_Berths set [_id,_x select 1]; FC_Paths set [_id,_x select 2]};
 } forEach _rows;
};

// Player side of an order. The ring and the voice answer before any search.
FC_Order = {
 private ["_ids","_world","_flank","_live","_gate","_sent"];
 _world=_this select 1; _flank=_this select 2; _live=[]; _gate=false; _sent=false;
 {if (_x!=FC_DirectId && {count (FC_Slots select _x)>0} && {(_x call FC_Leader) call FC_Ready}) then {_live set [count _live,_x]}} forEach (_this select 0);
 if (count _live==0) exitWith {false};
 [_world,_this select 3] call FC_Ping;
 {if ([_x,_world,_this select 4] call FC_TargetGate) then {_gate=true}} forEach _live;
 if (_gate) exitWith {true};
 {{_x setVariable ["fcAttackGate",objNull]} forEach (FC_Slots select _x select 3)} forEach _live;
 _sent=if (count _live==1) then {[_live select 0,_world,_flank] call FC_RequestOrder} else {[_live,_world] call FC_Column};
 FC_PingSerial=FC_Serial;
 if (!_sent) then {FC_Serial call FC_Reject};
 _sent
};
FC_Ping = {
 private ["_now","_id"];
 _now=diag_tickTime; FC_RingGoal=_this select 0; FC_RingAt=_this select 1;
 FC_RingBad=false; FC_RingUntil=_now+1.15; FC_RingFrame=-1;
 call FC_OrderRing;
 if (_now>=FC_NextAck) then {
  FC_NextAck=_now+0.45; FC_AckFrame=diag_frameNo;
  _id=["iv_ack_vng","iv_ack_srf","iv_ack_bst"] select (FC_Choices select 0);
  playSound _id; FC_Played set [count FC_Played,_now]; FC_SfxCount=FC_SfxCount+1;
  if (!(_id in FC_History)) then {FC_History set [count FC_History,_id]};
 };
};
// Only the newest click may turn its ring red. Older answers stay silent.
FC_Reject = {
 if (_this!=FC_PingSerial) exitWith {};
 FC_RingBad=true; FC_RingUntil=diag_tickTime+1.3; FC_Rejected=FC_Rejected+1;
 ["iv_blocked",3] call FC_Cue;
 FC_Notice="No route to that point"; FC_NoticeEnd=diag_tickTime+2;
};
FC_OrderRing = {
 disableSerialization;
 private ["_ctrl","_pt","_rect"];
 _ctrl=(uiNamespace getVariable "FC_HudDisplay") displayCtrl 440;
 _rect=[0,0,0,0];
 if (diag_tickTime<FC_RingUntil) then {
  _pt=if (count FC_RingAt==2) then {FC_RingAt} else {worldToScreen FC_RingGoal};
  if (count _pt==2) then {
   _rect=[(_pt select 0)-FC_RingW/2,(_pt select 1)-FC_RingH/2,FC_RingW,FC_RingH];
   if (FC_RingFrame<0) then {FC_RingFrame=diag_frameNo};
  };
  _ctrl ctrlSetTextColor (if (FC_RingBad) then {FC_Red} else {[1,1,1,1]});
 };
 [_ctrl,_rect] call FC_Place;
};

// Swap routes between two frames without touching the throttle. A hull that is
// already lined up within 45 degrees keeps at least 70% of its way on.
FC_TakePath = {
 private ["_id","_v","_goal","_path","_now","_old","_p","_speed","_k","_s","_aim","_err","_cell"];
 _id=_this select 0; _v=_this select 1; _goal=_this select 2; _path=_this select 3; _now=_this select 5;
 _old=FC_States select _id; _p=getPosATL _v;
 _speed=if (count (_old select 3)==0) then {0} else {0 max (_old select 5)};
 // The hull rolled on while the search ran. Skip a first corner it can cut.
 _k=0; _cell=_p call FC_Cell;
 if (count _path>1 && {_cell>=0} && {[_cell,(_path select 1) call FC_Cell] call FC_Ray}) then {_k=1};
 _s=[_v,_id,_path,_speed,_p,_now] call FC_NewState;
 _s set [4,_k]; _s set [19,_this select 4];
 // The first leg runs from the middle of the cell where the search began.
 _s set [12,((_this select 6) call FC_Cell) call FC_Point];
 _s set [22,[_p,_path] call FC_Fords]; _s set [23,0]; _s set [25,[]];
 _aim=_path select _k;
 _err=((((_aim select 0)-(_p select 0)) atan2 ((_aim select 1)-(_p select 1)))-(_v getVariable ["fcDir",getDir _v])+540) mod 360-180;
 if (_speed>3 && abs _err<=45) then {_s set [17,_now+0.7]; _s set [18,0.7*_speed]; FC_Glides=FC_Glides+1};
 FC_Orders set [_id,[_goal]]; FC_States set [_id,_s];
};
FC_LogOrder = {diag_log format ["IV_FC|ORDER|LIVE|id=%1|goal=%2|nodes=%3",_this select 0,_this select 1,_this select 2]};
FC_CommitOrders = {
 private ["_id","_entry","_v","_now","_team"];
 _now=diag_tickTime;
 {
  _id=_x; _entry=FC_Paths select _id;
  if (count _entry>0) then {
   FC_Paths set [_id,[]]; _v=_id call FC_Leader;
   if ((_entry select 0)==(FC_Tickets select _id) && {_id!=FC_DirectId} && {_v call FC_Ready}) then {
    if (_id<16) then {
     [_id,_v,_entry select 1,_entry select 2,_entry select 3,_now,_entry select 5] call FC_TakePath;
    } else {
     _team=FC_FootTeams select (_id-16);
     {if (alive _x) then {_x setUnitPos "UP"; _x setVariable ["fcDugIn",false]; _x setVariable ["fcLift",false]}} forEach (_team select 0);
     FC_FootTeams set [_id-16,[_team select 0,_entry select 2,0,0,0,_entry select 3,_entry select 5,0]];
    };
    if (!(_entry select 4)) then {[_id,_entry select 1,count (_entry select 2)] call FC_LogOrder};
   };
  };
 } forEach FC_Commanders;
};
// [column, own metres to the approach point, rank on foot, deadline]. True
// while a hull of the same column still has to pass this squad.
FC_HullsPass = {
 private ["_wait","_own"];
 _wait=false; _own=(_this select 1)-14;
 if (diag_tickTime<(_this select 3)) then {
  {if (count _x>0 && {count (_x select 19)>0} && {(_x select 19 select 0)==(_this select 0)} && {(_x call FC_Left)>_own} && {(_x select 0) call FC_Ready}) exitWith {_wait=true}} forEach FC_States;
 };
 _wait
};
// Steer a hull around friendly infantry on its line and slow it when somebody
// is right in front of the tracks.
FC_CreepTick = {
 private ["_side","_men","_v","_p","_dir","_ux","_uy","_dx","_dy","_f","_now","_lat","_shy"];
 _now=diag_tickTime;
 {
  _side=_x; _men=[];
  {{if (alive _x) then {_men set [count _men,getPosATL _x]}} forEach (_x select 0)} forEach (if (_side==0) then {[0,1,2,3,4,5,6,7] call FC_TeamsOf} else {[8,9,10,11,12,13,14,15] call FC_TeamsOf});
  if (count _men>0) then {
   for "_i" from (8*_side) to (8*_side+7) do {
    _v=FC_HullUnits select _i;
    if (!isNull _v && {count (FC_States select _i)>0} && {(FC_States select _i select 5)>2}) then {
     _p=getPosATL _v; _dir=_v getVariable ["fcDir",getDir _v]; _ux=sin _dir; _uy=cos _dir; _shy=0;
     {
      _dx=(_x select 0)-(_p select 0); _dy=(_x select 1)-(_p select 1); _f=_dx*_ux+_dy*_uy;
      if (_f>-2 && {_f<24}) then {
       _lat=_dx*_uy-_dy*_ux;
       if (abs _lat<7) then {
        _shy=_shy+(if (_lat>0) then {7-_lat} else {-7-_lat})/7;
        if (_f>0 && _f<13 && abs _lat<3.4) then {_v setVariable ["fcCreep",_now+0.45]};
       };
      };
     } forEach _men;
     _v setVariable ["fcShy",(_shy max -0.8) min 0.8];
    };
   };
  };
 } forEach [0,1];
};
FC_TeamsOf = {
 private ["_out"];
 _out=[]; {_out set [count _out,FC_FootTeams select _x]} forEach _this;
 _out
};
