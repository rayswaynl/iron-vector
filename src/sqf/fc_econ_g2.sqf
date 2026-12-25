FC_BaseIncome=6;
// Reserve supply, personnel and slots when a job is queued. Queue item [kind, fraction].
FC_Capacity = {
 private ["_side","_items","_kind","_row","_supply","_hulls","_teams","_foot"];
 _side=_this select 0; _kind=_this select 1; _items=[];
 {if (count _x>0 && {(_x select 0)==_side}) then {_items set [count _items,_x select 1]}} forEach FC_Slots;
 {_items set [count _items,_x select 0]} forEach (FC_Queues select _side);
 if (_kind>=0) then {_items set [count _items,_kind]};
 _supply=0; _hulls=0; _teams=0; _foot=0;
 {
  _row=FC_Products select _side select _x; _supply=_supply+(_row select 2);
  if ((_row select 6)<2) then {_hulls=_hulls+1} else {_teams=_teams+1; _foot=_foot+count (_row select 5)};
 } forEach _items;
 if (_kind<0) then {FC_Supply set [_side,_supply]};
 _hulls<=8 && _teams<=8 && _foot<=30 && _supply<=40
};
FC_Producer = {
 private ["_side","_tier","_id","_i"];
 _side=_this select 0; _tier=_this select 1; _i=-1; _id=-1;
 // Resolve again each queue tick so loss of either structure pauses training.
 if (_tier==3 && FC_Campaign && _side==0 && {count (FC_Book select 2)==0}) exitWith {-1};
 if (_tier==3) exitWith {
  if ((FC_Doc select _side)<0 || {([_side,2] call FC_Producer)<0}) then {-1} else {[_side,1] call FC_Producer}
 };
 {
  _i=_i+1;
  if (count _x>0 && {(_x select 0)==_side} && {(_x select 1)==_tier} && {(_x select 2)>=1} && {(_x select 3) call FC_Ready}) then {_id=_i};
 } forEach FC_Sites;
 _id
};
FC_Train = {
 private ["_side","_kind","_row","_q","_cost"];
 _side=_this select 0; _kind=_this select 1; _row=FC_Products select _side select _kind;
 _cost=_row select 1; _q=FC_Queues select _side;
 if ((FC_RP select _side)<_cost || {([_side,_row select 3] call FC_Producer)<0} || {!(_this call FC_Capacity)}) exitWith {false};
 FC_RP set [_side,(FC_RP select _side)-_cost]; _q set [count _q,[_kind,0]];
 true
};
FC_Cancel = {
 private ["_q","_job","_cost","_fraction","_pad","_i"];
 _q=FC_Queues select 0; _cost=0; _fraction=0;
 if (count _q>0) then {
  _job=_q select 0; _cost=FC_Products select 0 select (_job select 0) select 1; _fraction=_job select 1;
  _q set [0,-1]; FC_Queues set [0,_q-[-1]];
 } else {
  _i=-1;
  {
   _i=_i+1;
   if (count _x>0 && {(_x select 0)==0} && {(_x select 2)<1}) exitWith {
    _cost=[0,350,300] select (_x select 1); _fraction=_x select 2; _i call FC_ClearSite;
   };
  } forEach FC_Sites;
 };
 FC_RP set [0,(FC_RP select 0)+_cost*(if (_fraction<0.1) then {1} else {0.75*(1-_fraction)})];
 _cost>0
};
FC_ClearExit = {
 private ["_p"];
 _p=_this;
 count (nearestObjects [_p,["LandVehicle","Man","Air"],12])==0
};
FC_Dispatch = {
 private ["_side","_kind","_idx","_id","_pos","_cell"];
 _side=_this select 0; _kind=_this select 1; _idx=_this select 2; _id=-1;
 {
  _cell=_x; _pos=_cell call FC_Point;
  if ((FC_Edges select _cell)>0 && {_pos call FC_ClearExit}) exitWith {
   _id=[_side,_kind,_pos] call FC_Spawn;

  };
 } forEach (FC_Pads select _idx select 4);
 if (_id>=0) then {diag_log format ["IV_FC|EXIT|pad=%1|cell=%2|slot=%3|pos=%4",_idx,_cell,_id,_pos]};
 _id
};
FC_QueueTick = {
 private ["_side","_dt","_q","_item","_row","_idx","_kind","_id","_dest"];
 _side=_this select 0; _dt=_this select 1; _q=FC_Queues select _side;
 if (count _q==0) exitWith {};
 _item=_q select 0; _kind=_item select 0; _row=FC_Products select _side select _kind;
 _idx=[_side,_row select 3] call FC_Producer;
 if (_idx<0) exitWith {};
 _item set [1,1 min ((_item select 1)+_dt/(_row select 4))];
 if ((_item select 1)<1) exitWith {};
 _id=[_side,_kind,_idx] call FC_Dispatch;
 if (_id<0) exitWith {};
 _q set [0,-1]; FC_Queues set [_side,_q-[-1]];
 _dest=if (_idx>=6) then {2*(_idx-6)} else {(_id+1) mod 3};
 // A fresh enemy unit stays home while the base alarm is on.
 if (!FC_Scripted && {_side==0 || FC_Campaign || {diag_tickTime-FC_Start>=FC_AlarmUntil}}) then {[_id,FC_Rally select _dest,false] call FC_RequestOrder};
 if (_side==1) then {[_id,_row select 0] call FC_LogWave};
 if (_kind==7) then {
  diag_log format ["IV_FC|GRADUATE|side=%1|pad=%2|slot=%3",_side,_idx,_id];
  if (_side==1) then {FC_AINeedsSupport=true};
 };
 if (_side==0 && _idx==1) then {FC_Trained=FC_Trained+1; FC_Graduate=_id};
};
FC_ActionKeys=[48,49,59,60,61,62,63,64,65,66,14];
FC_Action = {
 private ["_key","_ok","_idx"];
 _key=_this; _ok=false;
 if (FC_Campaign && {_key==66 && FC_MapId==4 && FC_Stage==2} && {!FC_DeployedHeavy}) exitWith {call FC_DeployHeavy};
 if (_key==48) then {
  _idx=1;
  if (count (FC_Sites select 1)>0) then {
   {if (count (FC_Sites select _x)==0 && {(FC_Sectors select (2*(_x-6)) select 3 select 0)==0}) exitWith {_idx=_x}} forEach [6,7];
  };
  _ok=[0,_idx,1] call FC_BeginSite;
 };
 if (_key==49) then {_ok=[0,2,2] call FC_BeginSite};
 if (_key>=59 && _key<=66) then {_ok=[0,[0,2,3,4,5,1,6,7] select (_key-59)] call FC_Train};
 if (_key==14) then {_ok=call FC_Cancel};
 if (_ok && _key==14) then {["iv_refund",2] call FC_Cue};
 if (!_ok) then {["iv_blocked",2] call FC_Cue; FC_Notice="Check RP / tier / capacity"; FC_NoticeEnd=diag_tickTime+1.6};
};
FC_Economy = {
 private ["_dt","_side","_inputs","_income","_lead"];
 _dt=_this;
 _dt call FC_SectorTick;
 FC_MendTick=FC_MendTick+1; _dt call FC_BuildTick; call FC_SupportTick; _dt call FC_PromoTick;
 {
  _side=_x; _income=_side call FC_SectorIncome;
  if (([_side,0] call FC_Producer)>=0) then {_income=_income+FC_BaseIncome};
  // In a siege every wave brings its own points.
  if (_side==1) then {_income=if (FC_SiegeOn) then {0} else {_income*([0.75,1,1.25] select FC_Level)}};
  if (_side==0) then {FC_Earned=FC_Earned+_dt*_income};
  FC_RP set [_side,(FC_RP select _side)+_dt*_income];
  [_side,_dt] call FC_QueueTick;
  [_side,-1] call FC_Capacity;
 } forEach [0,1];
 _inputs=FC_Inputs; FC_Inputs=[];
 // Keys 4 to 6 of an aimed order are the commander powers of rank 1 to 3.
 {if (typeName _x=="ARRAY") then {
   if ((_x select 1)>3) then {[_x select 0,(_x select 1)-4,_x select 2] call FC_PlayerPower} else {
   if (!(_x call FC_CallIn)) then {FC_Notice="Check RP / target / cooldown / yard"; FC_NoticeEnd=diag_tickTime+2; ["iv_blocked",2] call FC_Cue}};
  } else {_x call FC_Action}} forEach _inputs;
 if (!FC_Campaign && !FC_SiegeOn && diag_tickTime-FC_Start>=900) then {
  _lead=40*((FC_Held select 0)-(FC_Held select 1))+count (FC_Forces select 0)-count (FC_Forces select 1);
  if (_lead>=0) then {FC_VP set [1,0 max ((FC_VP select 1)-2.5*_dt)]};
  if (_lead<=0) then {FC_VP set [0,0 max ((FC_VP select 0)-2.5*_dt)]};
 };
};
