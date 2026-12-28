// Grid and edge order shared with map_gates.py. Run after map data.
FC_Cols=FC_Grid select 2;
FC_Rows=FC_Grid select 3;
FC_Count=FC_Cols*FC_Rows;
FC_StepM=FC_Grid select 4;
FC_X0=FC_Grid select 0;
FC_Y0=FC_Grid select 1;
FC_Cell = {
 private ["_i","_j"];
 _i=floor (((_this select 0)-FC_X0)/FC_StepM);
 _j=floor (((_this select 1)-FC_Y0)/FC_StepM);
 if (_i<0 || _j<0 || _i>=FC_Cols || _j>=FC_Rows) exitWith {-1};
 _j*FC_Cols+_i
};
FC_Point = {
 [FC_X0+FC_StepM*(0.5+(_this mod FC_Cols)),FC_Y0+FC_StepM*(0.5+floor (_this/FC_Cols)),0]
};
FC_Offsets=[1,FC_Cols,-1,-FC_Cols,FC_Cols+1,FC_Cols-1,-FC_Cols-1,1-FC_Cols];
FC_Bits=[1,2,4,8,16,32,64,128]; FC_Toll=[10,10,10,10,14,14,14,14];

// Supercover visibility for an uncached goal. Require 13 m free at each sample
// on a shortcut: even the far corner of its 10 m cell retains the 5.8 m margin.
FC_Ray = {
 private ["_a","_b","_dx","_dy","_h","_v","_diag","_nx","_ny","_k","_clear"];
 _a=_this select 0; _b=_this select 1;
 if ((FC_Cost select _a)>0 || (FC_Cost select _b)>0) exitWith {false};
 _dx=(FC_Xs select _b)-(FC_Xs select _a); _dy=(FC_Ys select _b)-(FC_Ys select _a);
 _h=if (_dx>0) then {0} else {2}; _v=if (_dy>0) then {1} else {3};
 _diag=if (_dy>0) then {if (_dx>0) then {4} else {5}} else {if (_dx>0) then {7} else {6}};
 _dx=abs _dx; _dy=abs _dy; _nx=_dy; _ny=_dx; _clear=true;
 while {_a!=_b && _clear} do {
  _k=if (_nx==_ny) then {_diag} else {if (_nx<_ny) then {_h} else {_v}};
  if (((floor ((FC_Edges select _a)/(FC_Bits select _k))) mod 2)==0) exitWith {_clear=false};
  if (_k!=_v) then {_nx=_nx+2*_dy};
  if (_k!=_h) then {_ny=_ny+2*_dx};
  _a=_a+(FC_Offsets select _k);
  if ((FC_Cost select _a)>0) then {_clear=false};
 };
 _clear
};

// Outgoing edges of one cell as [cell, cost] rows, built once per gate state.
FC_Fan = {
 private ["_a","_mask","_k","_b","_own","_rows"];
 _a=_this; _mask=FC_Edges select _a; _own=FC_Cost select _a; _rows=[];
 for "_k" from 0 to 7 do {
  if (_mask mod 2==1) then {
   _b=_a+(FC_Offsets select _k);
   _rows set [count _rows,[_b,(if (_k<4) then {10} else {14})+_own+(FC_Cost select _b)]];
  };
  _mask=floor (_mask/2);
 };
 _rows
};
// Swap every table that belongs to a gate state together. A search that is
// already running keeps its own references and its ticket is void.
FC_UseNav = {
 FC_Edges=FC_Graphs select _this; FC_Jumps=FC_Trees select _this; FC_Marks=FC_Fields select _this;
 FC_HubOf=FC_Hubs select _this select 0; FC_HubTrees=FC_Hubs select _this select 1; FC_Links=+FC_NoCell;
};
FC_Far=[]; FC_NoCell=[]; FC_Xs=[]; FC_Ys=[];
for "_i" from 0 to (FC_Count-1) do {
 FC_Far set [_i,1000000]; FC_NoCell set [_i,-1]; FC_Xs set [_i,_i mod FC_Cols]; FC_Ys set [_i,floor (_i/FC_Cols)];
};
FC_NoBucket=FC_NoCell+FC_NoCell+FC_NoCell; FC_Searched=0;

// Lower bound on route cost: octile distance or the triangle inequality over
// the baked landmark fields, whichever is larger. Never overestimates.
FC_Reckon = {
 private ["_a","_b","_dx","_dy","_h"];
 _a=_this select 0; _b=_this select 1;
 _dx=abs ((FC_Xs select _a)-(FC_Xs select _b)); _dy=abs ((FC_Ys select _a)-(FC_Ys select _b));
 _h=10*(_dx max _dy)+4*(_dx min _dy);
 {_h=_h max abs ((_x select _a)-(_x select _b))} forEach FC_Marks;
 _h
};

// A* for goals outside the baked trees. Costs are whole numbers, so the open
// set is one linked stack per f value and taking the next cell never scans.
// The bound counts 5/4: on random pairs that halves the searched area for
// routes about 2% dearer before the string pull. Each cell opens once.
FC_AStar = {
 private ["_s","_t","_links","_g","_prev","_hint","_head","_next","_item","_n","_f","_e","_a","_d","_fan","_b","_k","_tx","_ty","_l0","_l1","_l2","_l3","_m0","_m1","_m2","_m3","_h","_dx","_dy","_open","_found"];
 _s=_this select 0; _t=_this select 1; _links=FC_Links;
 if (_s==_t) exitWith {[]};
 _l0=FC_Marks select 0; _l1=FC_Marks select 1; _l2=FC_Marks select 2; _l3=FC_Marks select 3;
 _m0=_l0 select _t; _m1=_l1 select _t; _m2=_l2 select _t; _m3=_l3 select _t;
 if (_m0<0 || (_l0 select _s)<0) exitWith {[]};
 _tx=FC_Xs select _t; _ty=FC_Ys select _t;
 _g=+FC_Far; _prev=+FC_NoCell; _hint=+FC_NoCell; _head=+FC_NoBucket;
 _g set [_s,0]; _next=[-1]; _item=[_s]; _n=1; _open=1; _found=false;
 _f=floor (1.25*([_s,_t] call FC_Reckon)); _head set [_f,0];
 while {_open>0 && !_found} do {
  _e=_head select _f;
  if (_e<0) then {_f=_f+1} else {
   _head set [_f,_next select _e]; _a=_item select _e; _open=_open-1;
   if (_a==_t) then {_found=true} else {
    _d=_g select _a;
    if (_d>=0) then {
     // A finished cell keeps a negative cost, so no edge can improve it.
     _g set [_a,-1]; _fan=_links select _a;
     if (typeName _fan=="SCALAR") then {_fan=_a call FC_Fan; _links set [_a,_fan]};
     {
      _b=_x select 0; _k=_d+(_x select 1);
      if (_k<(_g select _b)) then {
       _g set [_b,_k]; _prev set [_b,_a]; _h=_hint select _b;
       if (_h<0) then {
        _dx=abs ((FC_Xs select _b)-_tx); _dy=abs ((FC_Ys select _b)-_ty);
        _h=floor (1.25*((10*(_dx max _dy)+4*(_dx min _dy)) max abs ((_l0 select _b)-_m0) max abs ((_l1 select _b)-_m1) max abs ((_l2 select _b)-_m2) max abs ((_l3 select _b)-_m3)));
        _hint set [_b,_h];
       };
       _k=_k+_h; _next set [_n,_head select _k]; _item set [_n,_b]; _head set [_k,_n];
       if (_k<_f) then {_f=_k};
       _n=_n+1; _open=_open+1;
      };
     } forEach _fan;
    };
   };
  };
 };
 FC_Popped=_n-_open;
 if (!_found) exitWith {[]};
 _item=[_t]; _a=_t;
 while {_a!=_s} do {_a=_prev select _a; _item set [count _item,_a]};
 _item call FC_Pull
};
// One baked tree joins any two cells: both walk toward its hub until they meet.
// [cell beside the hub, other cell, hub] -> [cost, cells from other to first].
FC_Thread = {
 private ["_a","_b","_tree","_mark","_side","_sum","_out","_d","_k","_j"];
 _a=_this select 0; _tree=toArray (FC_HubTrees select (_this select 2)); _mark=+FC_NoCell;
 _side=[_a]; _sum=[0]; _d=0; _mark set [_a,0];
 while {(_tree select _a)>46} do {
  _k=(_tree select _a)-65; _b=_a+(FC_Offsets select _k); _d=_d+(FC_Toll select _k)+(FC_Cost select _a)+(FC_Cost select _b); _a=_b;
  _mark set [_a,count _side]; _side set [count _side,_a]; _sum set [count _sum,_d];
 };
 _a=_this select 1; _out=[_a]; _d=0;
 while {(_mark select _a)<0} do {
  _k=(_tree select _a)-65; _b=_a+(FC_Offsets select _k); _d=_d+(FC_Toll select _k)+(FC_Cost select _a)+(FC_Cost select _b); _a=_b;
  _out set [count _out,_a];
 };
 _j=_mark select _a; _d=_d+(_sum select _j);
 while {_j>0} do {_j=_j-1; _out set [count _out,_side select _j]};
 [_d,_out]
};
// Long routes: try the hub beside the goal and the hub beside the start, keep
// the cheaper one. Median length equals the full search, 95% within 8%.
FC_HubRoute = {
 private ["_s","_t","_one","_two","_rev","_list","_i"];
 _s=_this select 0; _t=_this select 1;
 _one=[_t,_s,FC_HubOf select _t] call FC_Thread; _two=[_s,_t,FC_HubOf select _s] call FC_Thread;
 if ((_two select 0)<(_one select 0)) exitWith {(_two select 1) call FC_Pull};
 _list=_one select 1; _rev=[];
 for "_i" from (count _list)-1 to 0 step -1 do {_rev set [count _rev,_list select _i]};
 _rev call FC_Pull
};
// Pull the string tight over a list of cells from goal to start. Double the
// reach while the line stays clear and halve it when it breaks. Leave out
// points on a straight run: every waypoint makes a hull brake.
FC_Pull = {
 private ["_rev","_out","_i","_best","_step","_try","_cells","_from","_to","_last"];
 _rev=_this; _cells=[]; _i=(count _rev)-1; _from=_rev select _i;
 while {_i>0} do {
  _best=1; _step=2;
  while {_step>=1} do {
   _try=_i min (_best+_step);
   if (_try>_best && {[_rev select _i,_rev select (_i-_try)] call FC_Ray}) then {_best=_try; _step=_step*2} else {
    _step=floor (_step/2);
   };
  };
  _i=_i-_best; _cells set [count _cells,_rev select _i];
 };
 _out=[]; _last=(count _cells)-1;
 for "_i" from 0 to _last do {
  _to=_cells select _i;
  if (_i==_last || {[_from,_to,_cells select (_i+1)] call FC_Bends}) then {_out set [count _out,_to call FC_Point]};
  _from=_to;
 };
 _out
};
FC_Bends = {
 private ["_a","_b","_c","_dx","_dy","_ex","_ey"];
 _a=_this select 0; _b=_this select 1; _c=_this select 2;
 _dx=(FC_Xs select _b)-(FC_Xs select _a); _dy=(FC_Ys select _b)-(FC_Ys select _a);
 _ex=(FC_Xs select _c)-(FC_Xs select _b); _ey=(FC_Ys select _c)-(FC_Ys select _b);
 _dx*_ey!=_dy*_ex || {_dx*_ex+_dy*_ey<0}
};

// Every route request ends up here, so the log covers all of them.
FC_NotePath = {
 FC_PathMs set [FC_PathCount mod 256,_this]; FC_PathCount=FC_PathCount+1;
 FC_MaxPathMs=FC_MaxPathMs max _this;
};
FC_PathReport = {
 diag_log format ["IV_FC|PATH|count=%1|p95Ms=%2|maxMs=%3",FC_PathCount,[FC_PathMs,0.95] call FC_Quantile,FC_MaxPathMs];
 diag_log format ["IV_FC|PERF|maxPath=%1|reissues=%2|smokes=%3|burst=%4|waiting=%5|dropped=%6|yields=%7|stalls=%8",FC_MaxPathMs,FC_Reissued,FC_SmokeUsed,FC_PlanBurst,FC_PlanMost,FC_PlanDropped,FC_Yields,FC_Stalls];
};
FC_Quantile = {
 private ["_a","_rank","_lo","_hi","_pivot","_equal","_done"];
 _a=_this select 0;
 if (count _a==0) exitWith {0};
 _rank=ceil ((_this select 1)*count _a); _done=false; _pivot=0;
 while {!_done} do {
  _pivot=_a select (floor ((count _a)/2)); _lo=[]; _hi=[]; _equal=0;
  {
   if (_x<_pivot) then {_lo set [count _lo,_x]} else {
    if (_x>_pivot) then {_hi set [count _hi,_x]} else {_equal=_equal+1};
   };
  } forEach _a;
  if (_rank<=count _lo) then {_a=_lo} else {
   _rank=_rank-count _lo-_equal;
   if (_rank<=0) then {_done=true} else {_a=_hi};
  };
 };
 _pivot
};

// [actual ATL position, requested ATL position, pause] -> waypoints excluding origin.
// Common destinations have complete reverse search trees, with LOS string pulls
// already certified for every reachable starting cell. Unknown goals use A*.
// A frame takes one search, in one piece: isNil keeps the scheduler from cutting it
// into slices of three milliseconds that wait for the next frame. The pause is the
// least number of seconds since the search before, whoever asked for that one.
FC_FindPath = {
 private ["_ask","_route","_clock","_gap","_found"];
 _ask=_this; _route=[]; _found=false; _gap=if (count _ask>2) then {_ask select 2} else {0};
 waitUntil {
  isNil {
   if (FC_PathFrame!=diag_frameNo && {diag_tickTime>=FC_PathAt+_gap}) then {
    _clock=diag_tickTime; FC_PathFrame=diag_frameNo; FC_PathAt=_clock;
    // Answered before it starts: a search that breaks off is not tried on every frame.
    _found=true; _route=_ask call FC_Lookup;
    (1000*(diag_tickTime-_clock)) call FC_NotePath;
   };
  };
  _found
 };
 _route
};
FC_Lookup = {
 private ["_a","_b","_goal","_key","_tree","_path"];
 _goal=_this select 1; _a=(_this select 0) call FC_Cell; _b=_goal call FC_Cell;
 if (_a<0 || _b<0) exitWith {[]};
 if ((FC_Blocked select _a)==49 || (FC_Blocked select _b)==49) exitWith {[]};
 if (_a==_b) exitWith {[_goal]};
 _key=FC_GoalIds find _b; _path=[];
 if (_key>=0) then {
  _tree=FC_Jumps select _key;
  while {_a!=_b && _a>=0 && count _path<FC_Count} do {
   _a=_tree select _a;
   if (_a>=0) then {_path set [count _path,_a call FC_Point]};
  };
  if (_a!=_b) then {_path=[]};
 } else {
  // An open pair far apart takes the baked hubs. The rest is searched.
  if (((abs ((FC_Xs select _a)-(FC_Xs select _b))) max (abs ((FC_Ys select _a)-(FC_Ys select _b))))>=8 && {(FC_HubOf select _a)>=0} && {(FC_HubOf select _b)>=0}) then {
   _path=[_a,_b] call FC_HubRoute;
  } else {FC_Searched=FC_Searched+1; _path=[_a,_b] call FC_AStar};
 };
 if (count _path>0) then {_path set [(count _path)-1,_goal]};
 _path
};

// Read from a single frame snapshot. No vehicle benefits from update order.
// Follow velocity along the route. Never turn aside to pass a moving hull in a
// throat. Lean away from a parked one and pass it with 5.4 m between centres.
// The fourth value tells the caller that it queues behind a hull on the move.
FC_Separate = {
 private ["_id","_ux","_uy","_limit","_own","_i","_rx","_ry","_d","_ahead","_along","_gap","_queue","_side","_idle","_lean","_meet","_half","_room"];
 _id=_this select 0; _ux=_this select 1; _uy=_this select 2; _limit=_this select 3;
 _own=FC_Snapshot select _id; _i=0; _queue=false; _lean=0; _room=4.6;
 {
  if (_i!=_id && {count _x>0}) then {
   _rx=(_x select 0)-(_own select 0); _ry=(_x select 1)-(_own select 1);
   _d=_rx*_rx+_ry*_ry;
   if (_d<2025) then {
    _ahead=_rx*_ux+_ry*_uy; _side=_rx*_uy-_ry*_ux;
    // Who gives way at a causeway stands still for everyone but its own column. Of
    // two that wait for each other, on crossing ways or side by side with each a
    // little ahead of the other's nose, the first in the list goes round.
    _idle=(_x select 4)<1.2 && {if (_x select 5) then {
     _along=(_x select 6)*_ux+(_x select 7)*_uy;
     (_along<0.5 && (_x select 8)) || {_i>_id && (_own select 4)<1.5 && {_along<0.5 || {(_x select 6)*_rx+(_x select 7)*_ry<0}}}
    } else {(_x select 4)<0.2}};
    // Rows after the sixteen hulls are field bays: a long truck, east to west.
    _half=if (_i>15) then {4.4+2*abs _uy} else {4.4};
    // Nose to nose both keep right. Close up either lean gets steep enough
    // to swing round without a stop.
    _meet=(_x select 5) && (_x select 6)*_ux+(_x select 7)*_uy<-0.5; if (_meet) then {_idle=true};
    if (_idle && {_ahead>-5} && {_ahead<(if (_meet) then {42} else {26})} && {abs _side<(if (_meet) then {7.5} else {12})}) then {
     _gap=(1 min ((if (_meet) then {(7.5-abs _side)/3} else {(12-abs _side)/7})))*(1 min ((if (_meet) then {46-_ahead} else {30-_ahead})/14));
     if (_ahead<14 && _ahead>0 && {abs _side<_half}) then {_gap=1.7};
     // A bay stands where all neighbour cells are open: ten metres each side.
     if (_i>15) then {_room=9};
     _lean=_lean+(if (_side>(if (_meet) then {1} else {0})) then {_gap} else {-_gap});
    };
    if (_ahead>(if (_x select 8) then {5} else {0}) && {abs _side<(if (_idle) then {_half} else {9.5})}) then {
     _along=0 max ((_x select 2)*_ux+(_x select 3)*_uy);
     _gap=sqrt _d-(if (_idle) then {7.4} else {if ((_x select 4)<0.2) then {10} else {14}});
     _gap=0 max (_along+0.95*_gap);
     // Close up but with the nose already turned clear: creep past, never stand.
     if (_idle && _gap<2.5 && {abs (_rx*(_own select 7)-_ry*(_own select 6))>4.1}) then {_gap=2.5};
     if (_gap<_limit) then {_limit=_gap; _queue=_x select 5};
    };
   };
  };
  _i=_i+1;
 } forEach FC_Snapshot;
 _lean=(_lean max -1.7) min 1.7;
 // The lane ends about five metres off the line, so the lean fades out there, unless
 // the ground on that side is open as well, here and one cell further on.
 _along=_this select 4;
 if (_lean*_along<0 && {abs _along>3} && {_room<9}) then {
  _d=if (_lean>0) then {6} else {-6}; _rx=(_own select 0)-_d*_uy; _ry=(_own select 1)+_d*_ux;
  if ([_own,[_rx,_ry]] call FC_Walk && {[[_rx,_ry],[_rx+8*_ux,_ry+8*_uy]] call FC_Walk}) then {_room=9};
 };
 if (_lean*_along<0) then {_lean=_lean*(0 max (1 min ((_room-abs _along)/1.5)))};
 [_ux-_lean*_uy,_uy+_lean*_ux,_limit,_queue]
};

// Require an authored outgoing edge for every cell transition, even on a turn.
FC_Walk = {
 private ["_a","_b","_k"];
 _a=(_this select 0) call FC_Cell; _b=(_this select 1) call FC_Cell;
 if (_a<0 || _b<0 || {(FC_Edges select _b)==0}) exitWith {false};
 if (_a==_b) exitWith {true};
 _k=FC_Offsets find (_b-_a);
 _k>=0 && {floor ((FC_Edges select _a)/(FC_Bits select _k)) mod 2==1}
};

// The same for a straight line of any length, in steps of four metres.
FC_Open = {
 private ["_from","_to","_n","_dx","_dy","_q","_ok"];
 _from=_this select 0; _to=_this select 1; _dx=(_to select 0)-(_from select 0); _dy=(_to select 1)-(_from select 1);
 _n=1+floor ((sqrt (_dx*_dx+_dy*_dy))/4); _ok=true;
 for "_i" from 1 to _n do {
  _q=[(_to select 0)-_dx*(_n-_i)/_n,(_to select 1)-_dy*(_n-_i)/_n,0];
  if (!([_from,_q] call FC_Walk)) exitWith {_ok=false};
  _from=_q;
 };
 _ok
};

// The route planner already clears a 5.8 m disc. Correct only actual drift
// towards a wall, using a softer normal inside the 4.8 m steering envelope.
FC_Cushion = {
 private ["_p","_dir","_look","_guide","_ux","_uy","_limit","_cell","_px","_py","_box","_rx","_ry","_w","_h","_c","_s","_u","_v","_gap","_gain"];
 _p=_this select 0; _dir=_this select 1; _look=5 min (0.35*(_this select 2)); _guide=_this select 3;
 _ux=_guide select 0; _uy=_guide select 1; _limit=_guide select 2;
 _cell=_p call FC_Cell;
 if (_cell<0) exitWith {FC_Error="hull outside grid"; [_ux,_uy,0]};
 _px=(_p select 0)+_look*sin _dir; _py=(_p select 1)+_look*cos _dir;
 {
  _box=FC_Boxes select _x;
  _rx=_px-(_box select 0); _ry=_py-(_box select 1);
  _w=_box select 2; _h=_box select 3; _c=_box select 4; _s=_box select 5;
  _u=_rx*_c-_ry*_s; _v=_rx*_s+_ry*_c;
  _u=_u-((_u max (-_w)) min _w); _v=_v-((_v max (-_h)) min _h);
  _gap=sqrt (_u*_u+_v*_v);
  if (_gap<4.8 && _gap>0.001) then {
   _gain=(0.95 min ((4.8-_gap)*0.45))/_gap;
   _ux=_ux+(_u*_c+_v*_s)*_gain; _uy=_uy+(_v*_c-_u*_s)*_gain;
   _limit=_limit min (3 max (_gap*1.7));
  };
 } forEach (FC_Near select _cell);
 [_ux,_uy,_limit]
};

FC_ApplyMotion = {
 private ["_v","_p","_speed","_dir","_up","_dx","_dy","_dot","_axis","_vel","_slip","_vz","_vx","_vy"];
 _v=_this select 0; _p=_this select 1; _speed=_this select 2; _dir=_this select 3;
 _up=surfaceNormal _p; _dx=sin _dir; _dy=cos _dir;
 _dot=_dx*(_up select 0)+_dy*(_up select 1);
 _axis=[_dx-_dot*(_up select 0),_dy-_dot*(_up select 1),-_dot*(_up select 2)];
 _vel=velocity _v;
 _slip=0.28*((_vel select 0)*_dy-(_vel select 1)*_dx);
 // Match the grade on the ground. Leave gravity in charge over a crest.
 _vz=_vel select 2;
 if ((_p select 2)<0.15) then {_vz=(_axis select 2)*_speed};
 if (_v getVariable ["fcWheel",false]) then {
  _slip=_slip*0.52;
  if ((_p select 2)<0.26) then {
   _vz=0.76*(_axis select 2)*_speed+0.24*(((_vel select 2) max -2.6) min 2.6);
  } else {_vz=_vz min 0.6};
 };
 if (_v==FC_Seat) then {_slip=0};
 _vz=_vz min 3.2;
 if (!isEngineOn _v) then {_v engineOn true};
 if (FC_Proof && {_v==FC_Seat}) then {
  private ["_pt","_al","_cp","_sp","_ax","_ay","_az","_na","_nu"];
  _pt=_v getVariable ["fcPitch",0];
  if (abs _pt>0.01) then {
   _al=(sqrt ((_axis select 0)*(_axis select 0)+(_axis select 1)*(_axis select 1)+(_axis select 2)*(_axis select 2))) max 0.001;
   _ax=(_axis select 0)/_al; _ay=(_axis select 1)/_al; _az=(_axis select 2)/_al;
   _cp=cos _pt; _sp=sin _pt;
   _na=[_ax*_cp+(_up select 0)*_sp,_ay*_cp+(_up select 1)*_sp,_az*_cp+(_up select 2)*_sp];
   _nu=[(_up select 0)*_cp-_ax*_sp,(_up select 1)*_cp-_ay*_sp,(_up select 2)*_cp-_az*_sp];
   _v setVectorDirAndUp [_na,_nu];
  } else {
   _v setVectorDirAndUp [_axis,_up];
  };
 } else {
  _v setVectorDirAndUp [_axis,_up];
 };
 private ["_q"];
 _vx=(_axis select 0)*_speed+_slip*_dy; _vy=(_axis select 1)*_speed-_slip*_dx;
 _q=[(_p select 0)+0.12*_vx,(_p select 1)+0.12*_vy,0];
 if (!([_p,_q] call FC_Walk) || {!(_q call FC_Dry)}) then {
  // At the edge of a lane keep the half of the motion that still fits.
  _vz=_vz min 0; _q=[_p select 0,(_p select 1)+0.12*_vy,0]; _dot=[(_p select 0)+0.12*_vx,_p select 1,0];
  if (_v!=FC_Seat && abs _vy>0.4 && {[_p,_q] call FC_Walk} && {_q call FC_Dry}) then {_vx=0; _vy=(_vy max -6) min 6} else {
   if (_v!=FC_Seat && abs _vx>0.4 && {[_p,_dot] call FC_Walk} && {_dot call FC_Dry}) then {_vy=0; _vx=(_vx max -6) min 6} else {_vx=0; _vy=0; _vz=0};
  };
 };
 _v setVelocity [_vx,_vy,_vz];
};

// State: 0 vehicle, 1 ID, 2 order done, 3 path, 4 waypoint, 5 speed, 6 stall
// anchor, 7 last metre timestamp, 8 peak stall, 9 started at, 10 odometer,
// 11 previous position, 12 active path origin, 13 last reroute at,
// 14 reverse deadline, 15 reverse turn sign, 16 queueing, 17 glide deadline,
// 18 glide floor in m/s, 19 column rank as [serial, hull ahead, metres to the
// shared approach point from each waypoint], 20 traffic as [lean x, lean y,
// speed cap, queueing], 21 walls as [push x, push y, speed cap], 22 causeways ahead
// as [number, direction, keys], 23 giving way since or -1 with the right of way, 24
// anchor of the last stall in the log, 25 metres to the next causeway,
// its keys and, while giving way, the direction over it, 26 the way out from
// between parked neighbours as [until, x, y].
FC_NewState = {
 private ["_id","_p","_now"];
 _id=_this select 1; _p=_this select 4; _now=_this select 5;
 [_this select 0,_id,0,_this select 2,0,_this select 3,_p,_now,0,_now,0,_p,_p,_now,0,if (_id mod 2==0) then {1} else {-1},false,0,0,[],[],[],[],0,-1,[],[]]
};
// Metres left to the shared approach point. Negative once a hull has passed it.
FC_Left = {
 private ["_s","_p","_i","_aim"];
 _s=_this; _i=_s select 4;
 if (count (_s select 3)<=_i) exitWith {-1000};
 _p=getPosATL (_s select 0); _aim=_s select 3 select _i;
 sqrt (((_aim select 0)-(_p select 0))^2+((_aim select 1)-(_p select 1))^2)+(_s select 19 select 2 select _i)
};
// Zipper merge. The hull ahead in rank must lead by 14 m on the shared route.
// A finished, lost or re-ordered neighbour never holds the column.
FC_Rank = {
 private ["_s","_col","_ahead","_a","_lead"];
 _s=_this select 0; _col=_s select 19;
 if (count _col==0) exitWith {99};
 _ahead=_col select 1;
 if (_ahead<0) exitWith {99};
 _a=FC_States select _ahead;
 if (count _a==0 || {count (_a select 3)==0} || {count (_a select 19)==0} || {(_a select 19 select 0)!=(_col select 0)} || {!((_a select 0) call FC_Ready)}) exitWith {99};
 if ((_a select 0) distance (_s select 0)>60) exitWith {99};
 _lead=(_s call FC_Left)-(_a call FC_Left);
 0 max ((_a select 5)+0.95*(_lead-14))
};
// Search away from the frame callback. The hull keeps its old line until the
// answer is in, and the ticket drops an answer to a question nobody asks now. So
// does a new line: this one still has to lead to the goal of the detour.
FC_Detour = {
 private ["_id","_goal","_serial","_v","_from","_cell","_route"];
 _id=_this select 0; _goal=_this select 1; _serial=_this select 2; _v=FC_HullUnits select _id;
 if (!(_v call FC_Ready)) exitWith {};
 _route=FC_States select _id select 3;
 if (count _route==0 || {(_route select ((count _route)-1)) distance _goal>0.5}) exitWith {};
 _from=getPosATL _v; _cell=_from call FC_Cell;
 if (_cell<0 || {(FC_Blocked select _cell)==49}) then {_from=_from call FC_Road};
 if (count _from==0) exitWith {};
 _route=[_from,_goal] call FC_FindPath;
 if (count _route>0 && {(FC_Tickets select _id)==_serial} && {count (FC_Paths select _id)==0}) then {
  FC_Paths set [_id,[_serial,_goal,_route,[],true,_from]];
 };
};

// Two parked neighbours lean on a hull from both sides. The leans cancel out and it
// stops with its nose between them. The way out is the clear direction closest to
// its own: nobody within reach of the tracks for the next eleven metres.
FC_Slip = {
 private ["_p","_ux","_uy","_id","_out","_rows","_i","_dx","_dy","_rx","_ry","_ok"];
 _p=_this select 0; _ux=_this select 1; _uy=_this select 2; _id=_this select 3; _out=[]; _rows=[]; _i=0;
 {
  if (_i!=_id && {count _x>0} && {abs ((_x select 0)-(_p select 0))<16} && {abs ((_x select 1)-(_p select 1))<16}) then {
   _rows set [count _rows,[(_x select 0)-(_p select 0),(_x select 1)-(_p select 1),if (_i>15) then {2} else {0}]];
  };
  _i=_i+1;
 } forEach FC_Snapshot;
 {
  if (count _out==0) then {
   _dx=_ux*cos _x+_uy*sin _x; _dy=_uy*cos _x-_ux*sin _x; _ok=true;
   {
    _rx=_x select 0; _ry=_x select 1;
    if (_rx*_dx+_ry*_dy>0.5 && {_rx*_dx+_ry*_dy<13} && {abs (_rx*_dy-_ry*_dx)<4.3+(_x select 2)*abs _dy}) exitWith {_ok=false};
   } forEach _rows;
   if (_ok && {[_p,[(_p select 0)+11*_dx,(_p select 1)+11*_dy,0]] call FC_Open}) then {_out=[_dx,_dy]};
  };
 } forEach [15,-15,30,-30,45,-45,60,-60,80,-80,100,-100,125,-125,150,-150,180];
 _out
};

FC_Step = {
 private ["_s","_dt","_now","_v","_id","_p","_anchor","_dx","_dy","_stall","_prev","_path","_i","_last","_aim","_dist","_rate","_top","_speed","_dir","_limit","_guide","_error","_turn","_fraction","_hold"];
 private ["_origin","_sx","_sy","_deviation","_cell","_goal","_bUntil","_bSign","_passed","_next","_bend","_near","_wall","_ux","_uy","_off"];
 _s=_this select 0; _dt=_this select 1; _now=_this select 2;
 _v=_s select 0; _id=_s select 1;
 if (count (_s select 3)==0) exitWith {_v setVelocity [0,0,0]};
 _p=getPosATL _v;
 _prev=_s select 11; _dx=(_p select 0)-(_prev select 0); _dy=(_p select 1)-(_prev select 1);
 _s set [10,(_s select 10)+sqrt (_dx*_dx+_dy*_dy)]; _s set [11,_p];
 _anchor=_s select 6; _dx=(_p select 0)-(_anchor select 0); _dy=(_p select 1)-(_anchor select 1);
 _stall=_now-(_s select 7);
 if (_dx*_dx+_dy*_dy>=1) then {_s set [6,_p]; _s set [7,_now]; _stall=0};
 _path=_s select 3; _i=_s select 4; _last=(count _path)-1;
 _bUntil=_s select 14; _bSign=_s select 15;
 // A place in a moving queue is not a stall until it has lasted nine seconds.
 _hold=if (_s select 16) then {9} else {3};
 if (!(_s select 16)) then {_s set [8,(_s select 8) max _stall]; FC_Worst=FC_Worst max _stall};
 if (_stall>3 && {(_s select 24)!=(_s select 7)}) then {[_s,_p,_stall] call FC_LogStall};
 if (_stall>2.9 && _i==_last && {_p distance (_path select _last)<24}) exitWith {
  // Someone holds the exact spot. Close enough beats grinding against a hull.
  _v setVelocity [0,0,0]; [_s,_p] call FC_Arrive;
 };
 if (_stall>_hold && _now>=_bUntil) then {
  FC_Backouts=FC_Backouts+1; _bUntil=_now+0.85; _bSign=-_bSign;
  _s set [14,_bUntil]; _s set [15,_bSign]; _s set [13,_now-2]; _s set [7,_now-1]; _s set [24,_now-1];
 };
 if (_now<_bUntil) exitWith {
  _dir=((_v getVariable ["fcDir",getDir _v])+_bSign*72*_dt+360) mod 360;
  _v setVariable ["fcDir",_dir]; _s set [5,-7.5];
  [_v,_p,-7.5,_dir] call FC_ApplyMotion;
 };
 if (_bUntil>0) then {_s set [14,0]; _s set [5,0]};
 _dist=0;
 while {_i<=_last} do {
  _aim=_path select _i; _dx=(_aim select 0)-(_p select 0); _dy=(_aim select 1)-(_p select 1);
  _dist=sqrt (_dx*_dx+_dy*_dy);
  _origin=if (_i>0) then {_path select (_i-1)} else {_s select 12};
  _sx=(_origin select 0)-(_p select 0); _sy=(_origin select 1)-(_p select 1);
  if (_dist>8 && {_now-(_s select 13)>1} && {(FC_Tickets select _id)>=0}) then {
   // A pass can leave an obstruction across the original line. Recompute
   // beyond 8.5 m cross-track without touching clock, stall or order count.
   _deviation=abs (_dx*_sy-_dy*_sx);
   if (_deviation>8.5*sqrt ((_dx-_sx)*(_dx-_sx)+(_dy-_sy)*(_dy-_sy))) then {
    _cell=_p call FC_Cell; _goal=_path select _last;
    if (_cell>=0 && {_cell!=(_goal call FC_Cell)}) then {
     _s set [13,_now];
     if (!(_id call FC_Queued)) then {FC_Replans=FC_Replans+1; [[_id],FC_Tickets select _id,FC_Detour,[_id,_goal,FC_Tickets select _id]] call FC_Launch};
    };
   };
  };
  // A corner taken at speed counts once the hull is level with it.
  _passed=_dist<1.8 || {_dist<6 && {_dx*(_dx-_sx)+_dy*(_dy-_sy)<0}};
  // A corner under a field bay counts from beside it. A bay only stands where
  // all eight neighbour cells are open, so the short cut is clear ground.
  if (!_passed && _dist<13 && {_i<_last} && {count FC_Bays>0}) then {_passed=({(_x select 2) distance _aim<6} count FC_Bays)>0};
  // So does a corner beside somebody who waits at a causeway, if the way on is clear.
  if (!_passed && _dist<8 && {_i<_last} && {count FC_Causeways>0} && {count (_s select 20)>0} && {(_s select 20 select 2)<4 || {abs (_s select 20 select 0)+abs (_s select 20 select 1)>0.3}}) then {
   _passed=(_p call FC_Cell)==(_aim call FC_Cell) || {[_p,_path select (_i+1)] call FC_Open};
  };
  if (!_passed || _i==_last) exitWith {};
  _i=_i+1;
 };
 _s set [4,_i];
 if (_i==_last && _dist<2) exitWith {_v setVelocity [0,0,0]; [_s,_p] call FC_Arrive};
 _rate=68; _top=14;
 if ((_v getVariable ["fcRole",0])==1) then {_rate=85; _top=17};
 _speed=_s select 5; _dir=_v getVariable ["fcDir",getDir _v];
 if (_i==_last) then {_limit=_top min sqrt (16*(0 max (_dist-1.8)))} else {
  // Brake for the turn that is coming, not for the point on the map.
  _next=_path select (_i+1); _sx=(_next select 0)-(_aim select 0); _sy=(_next select 1)-(_aim select 1);
  _bend=(_dx*_sx+_dy*_sy)/((_dist*sqrt (_sx*_sx+_sy*_sy)) max 0.01);
  _bend=_top*(0.27 max (1.6*_bend-0.6));
  _limit=_top min sqrt (_bend*_bend+18*(0 max (_dist-1)));
 };
 if (_now<(_v getVariable ["fcCreep",0])) then {_limit=_limit min 3.5};
 // Hold the certified line between two corners. Aiming straight at a far
 // corner would cut into the wall beside a lane mouth. Around soldiers and
 // parked hulls the pull is softer, so there is room to lean clear.
 _bend=_v getVariable ["fcShy",0];
 _origin=if (_i>0) then {_path select (_i-1)} else {_s select 12}; _off=0;
 _ux=_dx/_dist; _uy=_dy/_dist;
 _sx=(_aim select 0)-(_origin select 0); _sy=(_aim select 1)-(_origin select 1); _cell=sqrt (_sx*_sx+_sy*_sy);
 if (_dist>14 && _cell>14) then {
  _sx=_sx/_cell; _sy=_sy/_cell;
  _dx=(_p select 0)-(_origin select 0); _dy=(_p select 1)-(_origin select 1);
  // Lean at most four metres off the line: past that there may be a wall.
  _off=_dx*_sy-_dy*_sx;
  if (_bend*_off<0) then {_bend=_bend*(0 max (1-abs _off/4))};
  _deviation=(0 max (_dx*_sx+_dy*_sy))+(if (_bend==0 && {count (_s select 20)==0 || {abs (_s select 20 select 0)+abs (_s select 20 select 1)<0.05}}) then {13} else {32});
  if (_deviation<_cell) then {
   _ux=(_origin select 0)+_deviation*_sx-(_p select 0); _uy=(_origin select 1)+_deviation*_sy-(_p select 1);
   _cell=(sqrt (_ux*_ux+_uy*_uy)) max 0.01; _ux=_ux/_cell; _uy=_uy/_cell;
  };
 };
 // Traffic and walls refresh on alternate frames and hold for one frame.
 if (count (_s select 21)==0 || {(diag_frameNo+_id) mod 2==0}) then {
  _hold=[_s] call FC_Rank;
  _next=if (count (_s select 22)>0) then {[_s,_p,_now] call FC_GiveWay} else {[99,0]}; _hold=_hold min (_next select 0); _next=_next select 1;
  _guide=[_id,_ux,_uy,99,_off] call FC_Separate;
  if (_next!=0) then {_guide set [0,(_guide select 0)+_next*_uy]; _guide set [1,(_guide select 1)-_next*_ux]};
  _s set [20,[(_guide select 0)-_ux,(_guide select 1)-_uy,_hold min (_guide select 2),(_guide select 3 && {(_guide select 2)<1.5}) || _hold<1.5]];
  // Its turn in the file has come. The wait was not a stall.
  if (_s select 16 && !(_s select 20 select 3)) then {_s set [7,(_s select 7) max (_now-1)]};
  _s set [16,_s select 20 select 3];
  if (_stall>0.8 && {_hold>1.5} && {(_guide select 2)<0.6} && {!(_s select 16)} && {count (_s select 26)==0 || {_now>=(_s select 26 select 0)}}) then {
   _next=[_p,_ux,_uy,_id] call FC_Slip;
   if (count _next>0) then {_s set [26,[_now+2.5,_next select 0,_next select 1]]};
  };
 };
 if (count (_s select 21)==0 || {(diag_frameNo+_id) mod 2==1}) then {_s set [21,[_p,_dir,_speed,[0,0,99]] call FC_Cushion]};
 _near=_s select 20; _wall=_s select 21;
 _guide=[_ux+(_near select 0)+(_wall select 0),_uy+(_near select 1)+(_wall select 1),_limit min (_near select 2) min (_wall select 2)];
 if (_bend!=0) then {_guide set [0,(_guide select 0)-_bend*_uy]; _guide set [1,(_guide select 1)+_bend*_ux]};
 if (count (_s select 26)>0) then {
  if (_now<(_s select 26 select 0)) then {_guide=[(_s select 26 select 1)+(_wall select 0),(_s select 26 select 2)+(_wall select 1),3 min (_wall select 2)]} else {_s set [26,[]]};
 };
 _error=((((_guide select 0) atan2 (_guide select 1))-_dir+540) mod 360)-180;
 _turn=_rate*_dt; _dir=(_dir+((_error max (-_turn)) min _turn)+360) mod 360;
 _v setVariable ["fcDir",_dir];
 _fraction=abs _error/40;
 // A stationary tracked hull can miss the next orientation update.
 _limit=if (abs _error>40) then {0.6 min (_guide select 2)} else {(_guide select 2) min (_top*(1-0.7*_fraction*_fraction))};
 // A fresh order inside 45 degrees keeps the way on. Hulls and walls ahead win.
 if (_now<(_s select 17) && {abs _error<=45}) then {_limit=_limit max ((_s select 18) min (_guide select 2))};
 _speed=(_speed+9*_dt) min ((_speed-14*_dt) max _limit);
 _s set [5,_speed];
 [_v,_p,_speed,_dir] call FC_ApplyMotion;
};
FC_Arrive = {
 private ["_s","_p","_id","_want"];
 _s=_this select 0; _p=_this select 1; _id=_s select 1; _want=FC_Wanted select _id;
 _s set [2,1]; _s set [3,[]]; _s set [5,0]; _s set [16,false]; _s set [19,[]]; FC_Done=FC_Done+1;
 if (count _want>2 || {count _want>0 && {(_want select 0) distance _p<35}}) then {FC_Wanted set [_id,[]]};
};

FC_DriveTick = {
 private ["_now","_dt","_v","_p","_speed","_dir","_active","_held","_nose"];
 if (FC_Frame==diag_frameNo || FC_Error!="") exitWith {};
 FC_Frame=diag_frameNo; _now=diag_tickTime;
 _dt=((_now-FC_LastTime) max 0.005) min 0.05; FC_LastTime=_now;
 FC_MinFps=FC_MinFps min diag_fps;
 FC_Snapshot=[]; _active=[];
 {
  FC_Snapshot set [count FC_Snapshot,[]];
  if (count _x>0) then {
   _v=_x select 0;
   if (_v call FC_Ready) then {
    if (!isNull driver _v) then {FC_Error="occupied driver seat"};
    _active set [count _active,_x];
    _p=getPosATL _v;
    if (!(_p call FC_Dry)) then {
     if (getTerrainHeightASL _p<=FC_WaterMaxZ) then {FC_Wet=FC_Wet+1};
     _p=_v getVariable ["fcSafe",_x select 11]; _v setVelocity [0,0,0]; _v setPosATL _p;
    } else {_v setVariable ["fcSafe",_p]};
    _dir=_v getVariable ["fcDir",getDir _v]; _speed=_x select 5;
    // A hull that gives way at a causeway counts as headed for it, however it stands.
    _held=count (_x select 25)>2; _nose=if (_held) then {_x select 25 select 2} else {[sin _dir,cos _dir]};
    FC_Snapshot set [_x select 1,[_p select 0,_p select 1,_speed*sin _dir,_speed*cos _dir,_speed,count (_x select 3)>0,_nose select 0,_nose select 1,_held]];
   };
  };
 } forEach FC_States;
 // A field bay is one more parked hull. Traffic leans around it.
 {
  _v=_x select 0;
  if (!isNull _v) then {_p=getPosATL _v; FC_Snapshot set [count FC_Snapshot,[_p select 0,_p select 1,0,0,0,false,0,1,false]]};
 } forEach FC_Bays;
 if (FC_Error!="") exitWith {};
 {[_x,_dt,_now] call FC_Step} forEach _active;
};

// --- causeways of one lane ---------------------------------------------------
// [from, waypoints] -> the causeways this line crosses in the order of the way, as
// [number, direction, keys]. The keys are the signed numbers of this causeway and of
// those that follow within thirty metres: nobody waits between two of them. A line
// that starts on a causeway beyond its middle and leaves it holds that one too. A
// causeway: [x, y, axis (0 east, 1 north), half its length].
FC_Fords = {
 private ["_from","_to","_out","_i","_u0","_v0","_u1","_v1","_axis","_row","_keys","_a","_b","_next"];
 _from=_this select 0; _out=[];
 if (count FC_Causeways==0) exitWith {_out};
 {
  _to=_x; _i=0; _next=[];
  {
   _axis=_x select 2;
   _u0=(_from select _axis)-(_x select _axis); _u1=(_to select _axis)-(_x select _axis);
   if (_u0*_u1<=0 && {_u0!=_u1}) then {
    _v0=(_from select (1-_axis))-(_x select (1-_axis)); _v1=(_to select (1-_axis))-(_x select (1-_axis));
    if (abs (_v0+(_v1-_v0)*_u0/(_u0-_u1))<8) then {_next set [count _next,[_u0/(_u0-_u1),[_i,if (_u1>_u0) then {1} else {-1},[]]]]};
   } else {
    if (_u0*_u1>0 && {abs _u0<(_x select 3)} && {abs _u1>=(_x select 3)} && {abs ((_from select (1-_axis))-(_x select (1-_axis)))<8} && {({(_x select 0)==_i} count _out)==0}) then {
     _next set [count _next,[0,[_i,if (_u1>_u0) then {1} else {-1},[]]]];
    };
   };
   _i=_i+1;
  } forEach FC_Causeways;
  // One straight line may cross two of them. The nearest one comes first.
  if (count _next>1) then {_next=_next call FC_Sorted};
  {_out set [count _out,_x select 1]} forEach _next;
  _from=_to;
 } forEach (_this select 1);
 _keys=[]; _b=[];
 for "_i" from (count _out)-1 to 0 step -1 do {
  _row=_out select _i; _a=FC_Causeways select (_row select 0);
  if (count _b>0 && {sqrt (((_a select 0)-(_b select 0))^2+((_a select 1)-(_b select 1))^2)>(_a select 3)+(_b select 3)+30}) then {_keys=[]};
  _keys=[(_row select 1)*(1+(_row select 0))]+_keys; _row set [2,_keys]; _b=_a;
 };
 _out
};
// Never two directions at once. A hull on the causeway drives on, and so do those of
// its own column close behind it. Else the nearest one goes. Whoever comes the other
// way keeps right and holds short of the mouth: a place in a queue and no stall.
// After twenty-four seconds it stops being polite. Returns [speed cap, lean right].
FC_GiveWay = {
 private ["_s","_p","_now","_row","_c","_axis","_sign","_a","_b","_d","_keys","_id","_held","_near","_train","_o","_od","_lean"];
 _s=_this select 0; _p=_this select 1; _now=_this select 2; _row=_s select 22 select 0; _id=_s select 1;
 _c=FC_Causeways select (_row select 0); _axis=_c select 2; _sign=_row select 1; _keys=_row select 2;
 _a=_sign*((_p select _axis)-(_c select _axis)); _b=(_p select (1-_axis))-(_c select (1-_axis)); _d=-_a-(_c select 3);
 if (_a>(_c select 3)+(if (count _keys>1) then {1} else {10}) || {_d<0 && abs _b>11}) exitWith {
  // Over it. The right of way goes on to the next one if that is close by.
  _s set [22,(_s select 22) call FC_Tail]; _s set [23,if (count _keys>1) then {-1} else {0}]; _s set [25,[]]; [99,0]
 };
 if (_d>90) exitWith {_s set [25,[]]; [99,0]};
 if ((_s select 23)<0) then {_d=_d min 0};
 _s set [25,[_d,_keys]];
 if (_d<3) exitWith {[99,0]};
 _held=false; _near=false; _train=false;
 {
  if (count _x>0 && {(_x select 1)!=_id} && {count (_x select 3)>0} && {count (_x select 25)>0} && {(_x select 0) call FC_Ready}) then {
   _o=_x select 25; _od=_o select 0; _o=_o select 1;
   if (({(-_x) in _o} count _keys)>0) then {
    if (_od<3) then {_held=true} else {
     if ((_od<_d || {_od==_d && (_x select 1)<_id}) && {(_x select 5)>0.5 || (_x select 23)>0 || _od<14}) then {_near=true};
    };
   } else {if (_od<3 && {(_keys select 0) in _o}) then {_train=true}};
  };
 } forEach FC_States;
 if (!_held && (!_near || {_train && _d<34})) exitWith {[99,0]};
 _s set [7,(_s select 7) max (_now-1)]; _s set [25,[_d,_keys,if (_axis==1) then {[0,_sign]} else {[_sign,0]}]];
 if ((_s select 23)==0 && _d<30) then {_s set [23,_now]; FC_Yields=FC_Yields+1};
 if ((_s select 23)>0 && {_now-(_s select 23)>24}) exitWith {_s set [25,[_d,_keys]]; [99,0]};
 // Between the two lines of cells, so there is room on either side of him, where the
 // ground on the right is open here and one cell further on.
 _lean=0; _a=_sign*(if (_axis==1) then {1} else {-FC_Cols}); _b=_b*(if (_axis==1) then {_sign} else {-_sign});
 _o=_p call FC_Cell; _od=_sign*(if (_axis==1) then {FC_Cols} else {1});
 if (_d<60 && {_o>=0} && {(FC_Edges select ((_o+_a) max 0))>0} && {(FC_Edges select (((_o+_a+_od) max 0) min ((count FC_Edges)-1)))>0}) then {_lean=-0.7 max (1.1 min (0.37*(5.5-_b)))};
 [0 max (0.95*(_d-14)),_lean]
};
// Everything but the first entry.
FC_Tail = {
 private ["_out","_i"];
 _out=[]; for "_i" from 1 to ((count _this)-1) do {_out set [_i-1,_this select _i]};
 _out
};
// One line for every hull that has not moved a metre for three seconds: where, who
// is next to it and which gate is near.
FC_LogStall = {
 private ["_s","_p","_id","_near","_gate","_d","_i"];
 _s=_this select 0; _p=_this select 1; _id=_s select 1; _s set [24,_s select 7]; FC_Stalls=FC_Stalls+1;
 _near=[-1,999]; _gate=[-1,999]; _i=0;
 {if (_i!=_id && {!isNull _x} && {alive _x}) then {_d=_x distance _p; if (_d<(_near select 1)) then {_near=[_i,_d]}}; _i=_i+1} forEach FC_HullUnits;
 _i=0; {_d=_p distance _x; if (_d<(_gate select 1)) then {_gate=[_i,_d]}; _i=_i+1} forEach FC_Gates;
 diag_log format ["IV_FC|STALL|slot=%1|pos=[%2,%3]|near=%4|gate=%5|queue=%6|leg=%7|of=%8|seconds=%9|t=%10",_id,_p select 0,_p select 1,_near,_gate,_s select 16,_s select 4,count (_s select 3),_this select 2,diag_tickTime-FC_Start];
};

// --- one queue for every search in the background ----------------------------
// Row: [units, ticket, code, arguments]. A row dies when none of its units holds the
// ticket any more, so a newer order takes the place of one that still waits, and
// nobody searches for it. Two rows start in a tenth of a second, each on a frame of
// its own: a dodge first, then the player's units, then the rest in order.
FC_PlansReset = {
 FC_Plans=[]; FC_PlanSent=[0,0]; FC_PlanMost=0; FC_PlanBurst=0; FC_PlanDropped=0; FC_Reissues=[]; FC_ReissueAt=[0,0];
 FC_PathFrame=-1; FC_PathAt=0; FC_Yields=0; FC_Stalls=0;
};
FC_Launch = {
 private ["_row"];
 _row=_this; isNil {FC_Plans set [count FC_Plans,_row]};
};
FC_Queued = {
 private ["_id"];
 _id=_this; ({_id in (_x select 0)} count FC_Plans)>0
};
FC_PlanTick = {
 private ["_now","_keep","_pick","_best","_rank","_row","_i","_ticket"];
 _now=diag_tickTime;
 if (count FC_Reissues>0) then {_now call FC_ReissueTick};
 if (count FC_Plans==0 || {_now-(FC_PlanSent select 0)<0.1}) exitWith {};
 _keep=[]; _pick=-1; _best=-1;
 {
  _row=_x; _ticket=_row select 1;
  if (({(FC_Tickets select _x)==_ticket} count (_row select 0))==0) then {FC_PlanDropped=FC_PlanDropped+1} else {
   _i=_row select 0 select 0; _rank=if (_i mod 16<8) then {1} else {0};
   if (({(_x select 0)==_i} count FC_Dodges)>0) then {_rank=2};
   if (_rank>_best) then {_best=_rank; _pick=count _keep};
   _keep set [count _keep,_row];
  };
 } forEach FC_Plans;
 FC_PlanMost=FC_PlanMost max count _keep; FC_Plans=_keep;
 if (_pick<0) exitWith {};
 _row=_keep select _pick; _keep set [_pick,-1]; FC_Plans=_keep-[-1];
 FC_PlanSent=[FC_PlanSent select 1,_now]; FC_PlanBurst=FC_PlanBurst max (if (_now-(FC_PlanSent select 0)<0.1) then {2} else {1});
 // Finished handles are dropped so the list stays short.
 if (count FC_Planners>40) then {
  _keep=FC_Planners; FC_Planners=[];
  {if (!scriptDone _x) then {FC_Planners set [count FC_Planners,_x]}} forEach _keep;
 };
 FC_Planners set [count FC_Planners,(_row select 3) spawn (_row select 2)];
};
call FC_PlansReset;
