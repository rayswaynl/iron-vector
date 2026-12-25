// Personality budgets in order: squads, light, armor, construction.
FC_Budgets=[[25,10,50,15],[35,35,20,10],[35,10,30,25]];
// Units in the field before the enemy may save, by difficulty: first for the
// Support Yard, then for its top tier. Recruit never saves for the top tier.
FC_YardAt=[4,5,6]; FC_TopAt=[99,6,7];
// Saving stops after this many seconds without a new unit.
FC_Patience=108;
FC_BrainReset = {
 FC_Guards=[]; FC_Raiders=[]; FC_RaidEnd=-1; FC_RaidSite=-1; FC_NextRaid=90; FC_Raids=0;
 FC_AlarmUntil=-1; FC_AlarmHull=true; FC_HomeHP=1; FC_NextGuard=0; FC_Defends=0;
 FC_SiteHP=[0,0,0,0,0,0]; FC_AlarmSite=3; FC_SiteUntil=-1;
 FC_LastBuy=0; FC_Waves=0;
};
FC_Army = {
 private ["_side","_out"];
 _side=_this; _out=[];
 {
  if (count (FC_Slots select _x)>0 && {(FC_Slots select _x select 0)==_side} && {!(_x in FC_Retiring)} && {(_x call FC_Leader) call FC_Ready}) then {_out set [count _out,_x]};
 } forEach FC_Commanders;
 _out
};
FC_LogWave = {
 FC_Waves=FC_Waves+1;
 diag_log format ["IV_FC|AI|WAVE|index=%1|unit=%2|slot=%3|army=%4|t=%5",FC_Waves,_this select 1,_this select 0,count (1 call FC_Army),diag_tickTime-FC_Start];
};
FC_Buy = {
 private ["_ok"];
 _ok=[1,_this select 0] call FC_Train;
 if (_ok) then {FC_LastBuy=_this select 1};
 _ok
};
// A queued unit whose building is gone blocks every later one. Cancel it on the
// player's own terms (FC_Cancel), or the enemy may never buy again.
FC_Unblock = {
 private ["_q","_job","_row"];
 _q=FC_Queues select 1;
 if (count _q==0) exitWith {};
 _job=_q select 0; _row=FC_Products select 1 select (_job select 0);
 if (([1,_row select 3] call FC_Producer)>=0) exitWith {};
 _q set [0,-1]; FC_Queues set [1,_q-[-1]];
 FC_RP set [1,(FC_RP select 1)+(_row select 1)*(if ((_job select 1)<0.1) then {1} else {0.75*(1-(_job select 1))})];
};
FC_Spend = {
 private ["_t","_weights","_bucket","_idx","_kind","_options","_factory","_yard","_ok","_next","_army","_calm","_patient","_wait"];
 _t=_this; _weights=FC_Budgets select FC_Style;
 _factory=[1,1] call FC_Producer; _yard=[1,2] call FC_Producer; call FC_Unblock;
 // Without a factory he saves for a new one, but not while he is under attack
 // with fewer than two units: then the squad below comes first.
 if (_factory<0 && {count (FC_Sites select 4)==0} && {_t>=FC_AlarmUntil || {(FC_RP select 1)>=350} || {count (1 call FC_Army)>1}}) exitWith {[1,4,1] call FC_BeginSite};
 if (_factory>=0 && {(FC_Doc select 1)<0}) then {[1,if (FC_Style==0) then {1} else {0}] call FC_Pick};
 _army=count (1 call FC_Army); _calm=_t>=FC_AlarmUntil; _patient=_t-FC_LastBuy<FC_Patience; _wait=false;
 if (_calm && {_army>=([5,4,3] select FC_Level)} && {_t-FC_LastBuy<(call FC_SavesPower)}) exitWith {};
 // Save only behind a real army, never under attack, and never for so long
 // that the field empties. Losses drop the count and free the wallet again.
 if (_calm && _factory>=0 && {count (FC_Sites select 5)==0} && {_army>=(FC_YardAt select FC_Level)}) then {
  _wait=([1,5,2] call FC_BeginSite) || _patient;
 };
 if (_wait) exitWith {};
 if (_calm && _yard>=0 && _factory>=0 && {_army>=(FC_TopAt select FC_Level)} && {[1,7] call FC_Capacity} &&
     {({count _x>0 && {(_x select 0)==1} && {(_x select 1)==7}} count FC_Slots)==0} &&
     {({(_x select 0)==7} count (FC_Queues select 1))==0}) then {
  _wait=([7,_t] call FC_Buy) || _patient;
 };
 if (_wait) exitWith {};
 if (_calm && _patient && FC_AINeedsSupport && {(FC_RP select 1)<320}) exitWith {};
 if (count (FC_Queues select 1)>=2) exitWith {};
 // Under attack the first affordable answer to the attacker comes first.
 if (!_calm) exitWith {
  _options=if (_factory<0) then {[3,0]} else {if (FC_AlarmHull) then {[2,4,3,0]} else {[1,3,0]}};
  {if ([_x,_t] call FC_Buy) exitWith {}} forEach _options;
 };
 _bucket=(FC_AIPlan*37+9) mod 100;
 _idx=0;
 while {_idx<3 && _bucket>=(_weights select _idx)} do {_bucket=_bucket-(_weights select _idx); _idx=_idx+1};
 // The second unit out is never the one that takes a minute to save for.
 if (_idx==2 && {FC_Waves+count (FC_Queues select 1)<2}) then {_idx=1};
 _ok=false;
 if (_idx==3) then {
  {if ([1,_x,1] call FC_BeginSite) exitWith {_ok=true}} forEach [6,7];
  if (!_ok) then {_idx=0};
 };
 if (!_ok) then {
  _options=[[0,2,1],[3],[5,4,6]] select _idx;
  if ((FC_Choices select 1)==1) then {_options=[[0,2],[3,1,6],[5,4]] select _idx};
  if (_factory<0) then {_options=[0,3]};
  _next=FC_AIPlan mod count _options; _kind=_options select _next;
  if (_kind==5 && _yard<0) then {_kind=4};
  if (!([1,_kind] call FC_Capacity)) then {
   _kind=-1; {if ([1,_x] call FC_Capacity) exitWith {_kind=_x}} forEach [0,3,2,1];
  };
  if (_kind>=0) then {_ok=[_kind,_t] call FC_Buy};
  if (!_ok && !_patient) then {{if ([_x,_t] call FC_Buy) exitWith {_ok=true}} forEach [4,2,3,0,1]};
 };
 if (_ok) then {FC_AIPlan=FC_AIPlan+1};
};

// Skip an order that would only repeat the one in hand.
FC_Settled = {
 private ["_cell"];
 _cell=FC_Berths select (_this select 0);
 _cell>=0 && {(_cell call FC_Point) distance (_this select 1)<32}
};
FC_Send = {
 if ((_this select 0) call FC_Dodging || {_this call FC_Settled}) exitWith {false};
 [_this select 0,_this select 1,false] call FC_RequestOrder
};
FC_Unassign = {FC_Guards=FC_Guards-[_this]; FC_Raiders=FC_Raiders-[_this]};

// Base alarm. A hit on the command post or any hostile inside 150 m turns part
// of the army around: a third (at least two units), or half (at least three)
// against armor. Everyone inside 170 m always stays, however many that is.
// Against armor the hull nearest to the post always comes as well, on top of
// the home defenders if it stands farther out. Only then do distant guards
// keep their job, and the rest is picked by distance: against armor hulls count
// as 400 m closer, squads without rockets as 90 m farther away.
FC_HomeGuard = {
 private ["_t","_site","_base","_hp","_hurt","_foe","_near","_d","_army","_home","_want","_rows","_goal","_p","_r","_new","_first","_count","_hull","_best","_rank","_ring","_key","_hit"];
 _t=_this; _site=FC_Sites select 3; _key=3; _ring=170; _hit=false;
 if (count _site==0) exitWith {};
 _base=[_site select 7 select 0,_site select 7 select 1,0]; _hp=(_site select 3) getVariable ["fcHP",1];
 _hurt=_hp<FC_HomeHP-0.0005; FC_HomeHP=_hp; _foe=objNull; _near=150;
 {
  if (_x call FC_Ready && {!(_x getVariable ["fcBuilding",false])}) then {
   _d=_x distance _base;
   if (_d<_near) then {_near=_d; _foe=_x};
  };
 } forEach (FC_Forces select 0);
 // Factory and yard call for help as well, but only when they are hit: the yard
 // stands beside a sector, so a hostile driving past is no attack on it.
 {
  _site=FC_Sites select _x; _d=if (count _site>0) then {(_site select 3) getVariable ["fcHP",0]} else {0};
  if (count _site>0 && {_d<(FC_SiteHP select _x)-0.0005}) then {FC_AlarmSite=_x; FC_SiteUntil=_t+10; _hit=true};
  FC_SiteHP set [_x,_d];
 } forEach [5,4];
 if (!_hurt && {isNull _foe} && {_t<FC_SiteUntil} && {count (FC_Sites select FC_AlarmSite)>0}) then {
  _key=FC_AlarmSite; _ring=90; _hurt=_hit; _site=FC_Sites select _key;
  _base=[_site select 7 select 0,_site select 7 select 1,0];
  {
   if (_x call FC_Ready && {!(_x getVariable ["fcBuilding",false])}) then {
    _d=_x distance _base;
    if (_d<_near) then {_near=_d; _foe=_x};
   };
  } forEach (FC_Forces select 0);
 };
 _first=_t>=FC_AlarmUntil;
 if (_hurt || {!isNull _foe}) then {FC_AlarmUntil=_t+10};
 if (_t>=FC_AlarmUntil) exitWith {
  if (count FC_Guards>0) then {
   diag_log format ["IV_FC|AI|CLEAR|guards=%1|hp=%2|t=%3",FC_Guards,_hp,_t];
   FC_Guards=[]; FC_NextAI=_t min FC_NextAI;
  };
 };
 if (_first) then {FC_NextGuard=0; FC_NextAI=_t; FC_Raiders=[]};
 if (_t<FC_NextGuard) exitWith {};
 FC_NextGuard=_t+2;
 if (!isNull _foe) then {FC_AlarmHull=!(_foe isKindOf "Man")};
 _army=1 call FC_Army;
 if (count _army==0) exitWith {};
 _home=0; _hull=-1; _best=10000;
 {
  _d=(_x call FC_Leader) distance _base;
  if (_d<_ring) then {_home=_home+1};
  if (FC_AlarmHull && _x<16 && {_d<_best}) then {_best=_d; _hull=_x};
 } forEach _army;
 _count=({(_x call FC_Leader) distance _base<_ring} count (0 call FC_Army)) max _home;
 _want=(if (FC_AlarmHull) then {(ceil (count _army/2)) max 3} else {(ceil (count _army/3)) max 2}) max _count;
 if (_hull>=0 && _best>=_ring) then {_want=_want max (_home+1)};
 _want=_want min count _army;
 // Rank 3 home, 2 nearest hull against armor, 1 distant guard, 0 anyone else.
 // The map is under 800 m across, so 2000 m per rank keeps the ranks apart.
 _rows=[];
 {
  _d=(_x call FC_Leader) distance _base;
  _rank=if (_d<_ring) then {3} else {if (_x==_hull) then {2} else {if (_x in FC_Guards) then {1} else {0}}};
  if (FC_AlarmHull && _rank<2) then {
   if (_x<16) then {_d=_d-400} else {if (((_x call FC_Leader) getVariable ["fcRole",4])!=2) then {_d=_d+90}};
  };
  _rows set [count _rows,[_d-2000*_rank,_x]];
 } forEach _army;
 _rows=_rows call FC_Sorted; _new=[]; _r=0;
 for "_i" from 0 to (_want-1) do {_new set [_i,_rows select _i select 1]};
 _goal=(FC_Pads select _key select 4 select 0) call FC_Point;
 if (!isNull _foe) then {
  // Meet the attacker on the line to the post, inside gun range of it.
  _p=getPosATL _foe; _d=(_near max 1); _r=((_near-45) max 16) min 70;
  _p=[(_base select 0)+_r*((_p select 0)-(_base select 0))/_d,(_base select 1)+_r*((_p select 1)-(_base select 1))/_d,0];
  _p=_p call FC_Road;
  if (count _p>0) then {_goal=_p};
 };
 FC_Guards=_new; _count=0;
 {if ([_x,_goal] call FC_Send) then {_count=_count+1}} forEach FC_Guards;
 if (_first || _count>0) then {
  FC_Defends=FC_Defends+1;
  diag_log format ["IV_FC|AI|DEFEND|guards=%1|army=%2|foe=%3|distance=%4|hp=%5|t=%6",FC_Guards,count _army,if (isNull _foe) then {"unseen"} else {_foe getVariable ["fcName",typeOf _foe]},_near,_hp,_t];
 };
};

// From 90 s on, a small party visits the player's production, or the command
// post while nothing else stands. Hammer sends
// its heaviest hull, Jackal two fast hulls, Warden a squad.
FC_RaidTick = {
 private ["_t","_army","_free","_target","_rows","_key","_row","_n","_goal","_slot"];
 _t=_this;
 if (count FC_Raiders>0) exitWith {
  if (_t>=FC_RaidEnd || {count (FC_Sites select FC_RaidSite)==0}) then {FC_Raiders=[]};
 };
 if (_t<FC_NextRaid || _t<FC_AlarmUntil) exitWith {};
 _target=-1; _army=1 call FC_Army; _free=_army-FC_Guards;
 {if (count (FC_Sites select _x)>0 && {(FC_Sites select _x select 0)==0}) exitWith {_target=_x}} forEach (([[1,2],[2,1],[2,1]] select FC_Style)+[6,7,0]);
 if (_target<0 || count _army<3 || count _free==0) exitWith {FC_NextRaid=_t+8};
 _goal=(FC_Pads select _target select 4 select 0) call FC_Point; _rows=[];
 {
  _slot=FC_Slots select _x; _row=FC_Products select 1 select (_slot select 1);
  _key=((_x call FC_Leader) distance _goal)/100;
  if (FC_Style==0) then {_key=_key+(if (_x<16) then {-(_row select 1)/50} else {20})};
  if (FC_Style==1) then {_key=_key+(if (_x<16) then {if ((_row select 6)==1) then {-40} else {-20}} else {0})};
  if (FC_Style==2) then {_key=_key+(if (_x>=16) then {-20} else {0})};
  _rows set [count _rows,[_key,_x]];
 } forEach _free;
 _rows=_rows call FC_Sorted;
 _n=(if (FC_Style==1 || count _army>=7) then {2} else {1}) min count _rows;
 for "_i" from 0 to (_n-1) do {FC_Raiders set [_i,_rows select _i select 1]};
 {[_x,_goal] call FC_Send} forEach FC_Raiders;
 FC_RaidSite=_target; FC_RaidEnd=_t+55; FC_NextRaid=_t+([95,80,65] select FC_Level); FC_Raids=FC_Raids+1;
 diag_log format ["IV_FC|AI|RAID|index=%1|style=%2|units=%3|pad=%4|t=%5",FC_Raids,FC_Style,FC_Raiders,_target,_t];
};
FC_AI = {
 private ["_t","_max","_units","_id","_u","_i","_j","_s","_p","_value","_best","_pick","_alt","_goal","_flank","_enemy","_d","_nearest","_attack","_hold","_order","_cover","_road","_rear","_count","_called","_scores","_front","_rank"];
 _t=_this;
 if (_t<FC_NextAI) exitWith {};
 FC_NextAI=_t+([16,10,5] select FC_Level); FC_ThinkCount=FC_ThinkCount+1;
 _max=[2,4,6] select FC_Level;
 _t call FC_Spend;
 _units=[];
 {if (!(_x in FC_Guards) && {!(_x in FC_Raiders)} && {!(_x call FC_Dodging)} && {(_x call FC_Leader) call FC_Ready}) then {_units set [count _units,_x]}} forEach [8,24,9,25,10,26,11,27,12,28,13,29,14,30,15,31];
 if (count _units==0) exitWith {
  if ((FC_RP select 1)>=120 && {count (FC_Queues select 1)==0} && {count (1 call FC_Army)==0}) then {[0,_t] call FC_Buy};
  diag_log format ["IV_FC|AI|style=%1|target=0|orders=0|think=%2",FC_Style,FC_ThinkCount];
 };
 _front=(_units select 0) call FC_Leader;
 _scores=[]; _i=-1; _best=-10000; _pick=1;
 {
  _i=_i+1; _s=_x select 3; _p=_x select 1;
  _value=if ((_s select 0)==1) then {0} else {55};
  if (_s select 3) then {_value=_value+35};
  _value=_value+([[0,28,0],[32,-20,32],[8,0,8]] select FC_Style select _i);
  if ((FC_Losses select _i)>diag_tickTime) then {_value=_value-30};
  _count={_x distance _p<65} count (FC_Forces select 0);
  _value=_value-([3,14,5] select FC_Style)*_count-(_front distance _p)*0.07;
  if (FC_Style==2 && (_s select 0)==1 && _count>0) then {_value=_value+95};
  if (FC_ThinkCount==1) then {_value=if (FC_Style==2) then {-(_front distance _p)} else {[[0,100,0],[100,0,99],[0,0,0]] select FC_Style select _i}};
  if (_value>_best) then {_pick=_i; _best=_value};
  _scores set [_i,_value];
 } forEach FC_Sectors;
 _alt=(_pick+1) mod 3; _j=(_pick+2) mod 3;
 if ((_scores select _j)>(_scores select _alt)) then {_alt=_j};
 _enemy=objNull; _nearest=130;
 {
  if (_x call FC_Ready && {!(_x getVariable ["fcBuilding",false])}) then {
   _d=_x distance (FC_Rally select _pick);
   if (_d<_nearest) then {_nearest=_d; _enemy=_x};
  };
 } forEach (FC_Forces select 0);
 FC_FocusFire=_enemy;
 _attack=FC_Rally select _pick;
 // Holding C with the player at the middle crossing, the enemy drops the span.
 if (FC_Twist=="Causeway" && _t>80 && {(FC_Sectors select 2 select 3 select 0)==1} && {!isNull _enemy} && {_enemy distance (FC_GatesDynamic select 0 select 0)<85}) then {0 call FC_Detonate};
 _called=false;
 if (FC_Level>0 && {([1,3] call FC_Producer)>=0} && {_t>=24}) then {
  _p=if (isNull _enemy) then {[222,512,0]} else {getPosATL _enemy};
  if ((FC_Doc select 1) in [1,3]) then {
   _p=[];
   {if ((_x select 3 select 0)==1) exitWith {_p=_x select 1}} forEach FC_Sectors;
  };
  if (count _p>0 && {FC_AINeedsSupport || {FC_ThinkCount mod 3==0 && {({count _x>0 && {(_x select 0)==1} && {(_x select 1)==7}} count FC_Slots)>0}}}) then {
   _called=[1,3,_p] call FC_CallIn;
   if (_called) then {FC_AINeedsSupport=false};
  };
 };
 if (!_called && !FC_AINeedsSupport && FC_Level>0 && _t>=24 && !isNull _enemy && (FC_RP select 1)>=180 && {({count _x>0 && {(_x select 0)==1} && {(_x select 1)==7}} count FC_Slots)>0} && {FC_ThinkCount mod 4==0}) then {
  _called=false;
  if (FC_ThinkCount mod 3==0) then {
   _p=getPosATL _enemy;
   if ((FC_Doc select 1) in [1,3]) then {
    {if ((_x select 3 select 0)==1) exitWith {_p=_x select 1}} forEach FC_Sectors;
   };
   _called=[1,3,_p] call FC_CallIn;
  };
  if (!_called && FC_ThinkCount mod 8==0) then {_called=[1,0,getPosATL _front] call FC_CallIn};
  if (!_called) then {_called=[1,1,getPosATL _enemy] call FC_CallIn};
  if (!_called) then {[1,0,getPosATL _front] call FC_CallIn};
 };
 _i=0; _order=0;
 {
  _rank=(_i+(FC_ThinkCount-1)*_max) mod count _units;
  _id=_units select _rank; _u=_id call FC_Leader;
  _goal=_attack; _flank=false;
  if (FC_Style==0 && _rank>=ceil (0.6*count _units)) then {_goal=FC_Rally select _alt};
  if (FC_Style==1) then {
   if (_rank mod 2==1) then {_goal=FC_Rally select _alt};
   _flank=FC_ThinkCount>1;
   if (!isNull _enemy && {_u distance _enemy<105} && {_id<16}) then {
    _rear=getDir _enemy; _p=getPosATL _enemy;
    _goal=[(_p select 0)-35*sin _rear,(_p select 1)-35*cos _rear,0];
   } else {
    {if (count (FC_Sites select _x)>0 && {(FC_Sites select _x select 0)==0}) exitWith {_goal=getPosATL (FC_Sites select _x select 3)}} forEach [6,7];
   };
  };
  if (FC_Style==2 && FC_ThinkCount>1) then {
   if (_rank mod 2==1) then {_goal=FC_Rally select _alt};
   if (_id>=16) then {
    { _road=[(_goal select 0)+10*cos _x,(_goal select 1)+10*sin _x,0] call FC_Road;
      if (count _road>0 && {_road distance _goal<16} && {_road call FC_InCover}) exitWith {_goal=_road};
    } forEach [0,45,90,135,180,225,270,315];
   };
   if ((FC_Held select 1)>=2 && _id<16 && isNull _enemy) then {_goal=[247,477,0]};
  };
  if (FC_Level==2 && FC_ThinkCount>1) then {
   if (_rank mod 3==1 || {FC_Style==1 && _rank mod 2==0}) then {_flank=true};
   if ((_u getVariable ["fcTaken",damage _u])>0.65) then {_goal=[777,437,0]; _flank=false};
  };
  if (!([_id,_goal] call FC_Settled)) then {[_id,_goal,_flank] call FC_RequestOrder; _order=_order+1};
  _i=_i+1;
  if (_order>=_max) exitWith {};
 } forEach _units;
 diag_log format ["IV_FC|AI|style=%1|target=%2|orders=%3|think=%4",FC_Style,_pick,_order,FC_ThinkCount];
};
