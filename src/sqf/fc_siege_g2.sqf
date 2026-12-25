// Hold the Basin. Ten fixed waves of Bastion armor come for the player's command
// post. The siege owns what arrives, when, and on which lane. The usual combat,
// drive, order and promotion code does the rest.
//
// Wave row: [name, units, mortar strikes, artillery corridors, corridors at once,
// boss]. Unit: [roster row, lane 0 to 2, flank]. A flank unit hunts production.
FC_SiegeTable=[
["Recon probe",[[3,1,false],[0,1,false]],0,0,1,false],
["Motor probe",[[3,0,false],[3,2,false],[0,1,false],[1,1,false]],0,0,1,false],
["Mechanized push",[[4,1,false],[3,0,false],[0,1,false],[2,1,false]],1,0,1,false],
["Mechanized assault",[[4,1,false],[4,2,false],[0,1,false],[0,2,false],[2,1,false]],1,0,1,false],
["Armored spearhead",[[5,1,false],[7,1,false],[4,1,false],[2,1,false]],0,1,1,true],
["Combined pincer",[[4,0,false],[4,2,false],[6,1,false],[0,0,false],[1,2,false],[2,1,false]],0,0,1,false],
["Breacher pincer",[[5,1,false],[4,2,false],[6,1,false],[2,0,false],[2,2,false],[0,1,false]],1,0,1,false],
["Heavy assault",[[5,1,false],[5,1,false],[4,1,false],[3,0,true],[3,2,true],[2,1,false],[0,1,false]],0,2,1,false],
["Saturation assault",[[7,1,false],[5,1,false],[4,1,false],[6,1,false],[3,0,true],[3,2,true],[2,1,false],[2,0,false]],0,3,1,false],
["Command spearhead",[[7,1,false],[7,1,false],[5,1,false],[6,1,false],[4,0,false],[4,2,false],[0,1,false],[2,1,false]],0,2,2,true]
];
FC_SiegeLast=10;
FC_MedalNames=["NONE","BRONZE","SILVER","GOLD"];
FC_MedalFor = {if (_this>=FC_SiegeLast) then {3} else {if (_this>=7) then {2} else {if (_this>=4) then {1} else {0}}}};
// The three theaters that keep a medal, by map number.
FC_SiegeMaps=[1,3,8];
// Seconds: before the first wave, between waves and for the red smoke by
// difficulty, then the longest a wave may hold up the next one.
FC_SiegeRest=[40,30,22]; FC_SiegeLead=[7,6,5]; FC_SiegeFirst=45; FC_SiegePatience=170;
// A wave breaks when its last vehicle is gone and no more than this many men are
// left, but not before it has lasted this long. The men fight on.
FC_SiegeRemnant=2; FC_SiegeFloor=20;
// Seconds between two units at the pad, then when the first one may leave the sector
// for the post and how long the next one waits after it.
// Two lanes of one cell are the only way to the post on Manifest Quay. One
// column of heavy hulls there meets its defenders one by one, so it comes in files.
FC_SiegeGap=if (FC_MapId==3) then {[6,30,12]} else {[1.4,0,0]};
// Points a held wave gives back to the command post, never above the full 500.
FC_SiegeMend=35;
// Places for a compressed proof, one row per unit: [x, y, heading]. Empty in play.
FC_SiegeSpots=[]; FC_SiegePlan=[0,1,2,3,4,5,6,7,8,9]; FC_SiegePace="full";
FC_StartRP=if (FC_SiegeOn) then {[800,0]} else {[500,500]};

// All clocks are battle seconds, so a pause needs no correction here.
FC_SiegeReset = {
 private ["_i"];
 FC_Wave=0; FC_WaveHeld=0; FC_WaveStep=0; FC_WaveOn=false; FC_WaveAt=FC_SiegeFirst; FC_WaveFrom=0; FC_WaveQueue=[]; FC_WaveNext=0; FC_WaveUnits=0;
 FC_SiegeVolleys=[]; FC_SiegePrep=0; FC_SiegeLeft=0; FC_SiegeSalvo=1; FC_SiegeGunAt=0; FC_NextDrive=0; FC_SiegeMarks=0; FC_SiegeRounds=0;
 FC_LaneStep=0; FC_SiegeSpread=[0,0]; FC_SiegeBosses=[]; FC_BossKills=0; FC_SiegeMedal=0; FC_SiegeLine=""; FC_SiegeLanes=[];
 for "_i" from 0 to 31 do {FC_SiegeLanes set [_i,[1,false,0]]};
 FC_DriveList=[];
};
call FC_SiegeReset;

// [speaker, notice on the panel, line on the radio].
FC_SiegeSay = {
 FC_Notice=_this select 1; FC_NoticeEnd=diag_tickTime+4;
 [_this select 0,_this select 2,4.5] call FC_CommsSay;
};
// What both commanders hear: [wave] when it starts, [wave, new medal or 0] when it
// is held.
FC_SayWave = {
 private ["_n","_row","_boss"];
 _n=_this select 0; _row=FC_SiegeTable select (_n-1); _boss=_row select 5;
 [if (_boss) then {"bst_arty"} else {"bst_cmd"},format ["WAVE %1 / %2     %3",_n,FC_SiegeLast,_row select 0],
  format [if (_boss) then {"Wave %1 of %2. %3. All batteries, fire for the heavy armor."} else {"Wave %1 of %2. %3. Roll over their command post."},_n,FC_SiegeLast,_row select 0]] call FC_SiegeSay;
};
FC_SayHeld = {
 private ["_n","_medal","_done","_grant","_note","_line"];
 _n=_this select 0; _medal=_this select 1; _done=_n==FC_SiegeLast; _grant=_n call FC_WaveGrant;
 _note=if (_medal>0) then {format ["%1 MEDAL     WAVE %2",FC_MedalNames select _medal,_n]} else {if (_done) then {"THE BASIN HOLDS"} else {format ["WAVE %1 HELD     +%2 RP  +%3 VP",_n,_grant,FC_SiegeMend]}};
 _line=if (_done) then {"Command wave broken. The basin holds."} else {format [if (FC_SiegeTable select (_n-1) select 5) then {"Boss wave %1 broken."} else {"Wave %1 held."},_n]};
 _line=_line+(if (_medal>0) then {format [" That is a %1 medal for this company.",toLower (FC_MedalNames select _medal)]} else {format [" %1 RP and %2 VP are in. Repair and dig in.",_grant,FC_SiegeMend]});
 [call FC_CommsLead,_note,_line] call FC_SiegeSay;
};
FC_WaveGrant = {60+15*_this};
FC_SayLane = {["bst_arty","ARTILLERY     LEAVE THE RED CORRIDOR","Artillery corridor locked. Clear the red zone."] call FC_SiegeSay};
FC_SiegeClock = {diag_tickTime-FC_Start};

// --- waves -----------------------------------------------------------------
FC_WaveStart = {
 private ["_t","_row","_n","_boss","_hulls","_i"];
 _t=_this; _n=(FC_SiegePlan select FC_WaveStep)+1; _row=FC_SiegeTable select (_n-1); _boss=_row select 5;
 FC_Wave=_n; FC_WaveOn=true; FC_WaveFrom=_t; FC_WaveNext=_t; FC_NextDrive=_t+3; _hulls=0; _i=0;
 {
  FC_WaveQueue set [count FC_WaveQueue,[_x select 0,_x select 1,_x select 2,_i,_n]]; _i=_i+1;
  if ((FC_Products select 1 select (_x select 0) select 6)<2) then {_hulls=_hulls+1};
 } forEach (_row select 1);
 FC_WaveUnits=count (_row select 1); FC_SiegePrep=_row select 2; FC_SiegeLeft=_row select 3; FC_SiegeSalvo=_row select 4;
 FC_SiegeGunAt=_t+(if (FC_SiegePace=="full") then {18} else {2.5});
 // The enemy has no income in a siege. This pays his mortars and his powers.
 FC_RP set [1,(FC_RP select 1)+60+20*_n+180*FC_SiegePrep];
 [if (_boss) then {"iv_m14_boss_alarm"} else {"iv_m14_wave_horn"},6] call FC_Cue;
 diag_log format ["IV_FC|SIEGE|WAVE|n=%1|state=start|name=%2|units=%3|hulls=%4|boss=%5|prep=%6|corridors=%7|salvo=%8|t=%9",_n,_row select 0,FC_WaveUnits,_hulls,_boss,FC_SiegePrep,FC_SiegeLeft,FC_SiegeSalvo,_t];
 [_n] call FC_SayWave;
};
// One by one, from the first enemy pad with a free exit.
FC_WaveField = {
 private ["_t","_item","_id","_lane","_spot"];
 _t=_this;
 if (count FC_WaveQueue==0 || _t<FC_WaveNext) exitWith {};
 _item=FC_WaveQueue select 0; _lane=_item select 1; _id=-1; FC_WaveNext=_t+(FC_SiegeGap select 0);
 if (count FC_SiegeSpots>0) then {
  FC_WaveNext=_t+0.25; _spot=FC_SiegeSpots select FC_WaveStep select (_item select 3);
  _id=[1,_item select 0,[_spot select 0,_spot select 1,0]] call FC_Spawn;
  if (_id>=0 && _id<16) then {(FC_HullUnits select _id) setDir (_spot select 2); (FC_HullUnits select _id) setVariable ["fcDir",_spot select 2]};
 } else {
  {if (_id<0) then {_id=[1,_item select 0,_x] call FC_Dispatch}} forEach ([[4,3,5],[3,4,5],[5,3,4]] select _lane);
 };
 if (_id<0) exitWith {};
 FC_WaveQueue set [0,-1]; FC_WaveQueue=FC_WaveQueue-[-1];
 FC_SiegeLanes set [_id,[_lane,_item select 2,(FC_SiegeGap select 1)+(_item select 3)*(FC_SiegeGap select 2)]];
 if (FC_SiegeTable select ((_item select 4)-1) select 5 && {(_item select 0) in [5,7]}) then {FC_SiegeBosses set [count FC_SiegeBosses,_id call FC_Leader]};
 diag_log format ["IV_FC|SIEGE|FIELD|wave=%1|slot=%2|unit=%3|lane=%4|flank=%5|left=%6|t=%7",_item select 4,_id,FC_Products select 1 select (_item select 0) select 0,_lane,_item select 2,count FC_WaveQueue,_t];
 [_id,_id call FC_SiegeGoal,_item select 2] call FC_RequestOrder;
};
// First the sector of the lane, then the command post. After a minute everyone
// goes for the post. Flank units look for production first.
FC_SiegeGoal = {
 private ["_row","_goal","_pad","_age"];
 _row=FC_SiegeLanes select _this; _pad=0; _goal=[];
 if (_row select 1) then {
  {if (count (FC_Sites select _x)>0 && {(FC_Sites select _x select 0)==0}) exitWith {_pad=_x}} forEach [1,2,6,7];
 } else {
  _age=(call FC_SiegeClock)-FC_WaveFrom;
  if (_age<(_row select 2) || {(FC_Sectors select (_row select 0) select 3 select 0)!=1 && {_age<60 || FC_SiegePace!="full"}}) then {_goal=FC_Rally select (_row select 0)};
 };
 if (count _goal==0) then {_goal=(FC_Pads select _pad select 4 select 0) call FC_Point};
 _goal
};
// Every six seconds a look at the whole army, but two new orders at most in a tick.
FC_WaveDrive = {
 private ["_goal","_id","_sent"];
 if (_this>=FC_NextDrive) then {FC_NextDrive=_this+6; FC_DriveList=+(1 call FC_Army)};
 _sent=0;
 while {_sent<2 && count FC_DriveList>0} do {
  _id=FC_DriveList select 0; FC_DriveList=FC_DriveList call FC_Tail;
  if ((_id call FC_Leader) call FC_Ready && {!(_id call FC_Dodging)}) then {
   _goal=_id call FC_SiegeGoal;
   if (!([_id,_goal] call FC_Settled)) then {[_id,_goal,FC_SiegeLanes select _id select 1] call FC_RequestOrder; _sent=_sent+1};
  };
 };
};
FC_WaveEnd = {
 private ["_t","_how","_row","_grant","_medal"];
 _t=_this select 0; _how=_this select 1; _row=FC_SiegeTable select (FC_Wave-1);
 // The post and the last attacker may fall in the same tick. Then the siege is
 // lost: no points, no repair and no medal. The match loop ends it in this pass.
 if ((FC_VP select 0)<=0) exitWith {diag_log format ["IV_FC|SIEGE|WAVE|n=%1|state=lost|how=%2|army=%3|vp=0|t=%4",FC_Wave,_how,count (1 call FC_Army),_t]};
 FC_WaveOn=false; FC_WaveHeld=FC_WaveHeld max FC_Wave; FC_WaveStep=FC_WaveStep+1;
 _grant=FC_Wave call FC_WaveGrant; FC_RP set [0,(FC_RP select 0)+_grant]; FC_VP set [0,((FC_VP select 0)+FC_SiegeMend) min 500]; FC_SiegePrep=0; FC_SiegeLeft=0;
 FC_WaveAt=_t+(if (FC_SiegePace=="full") then {FC_SiegeRest select FC_Level} else {1.2});
 diag_log format ["IV_FC|SIEGE|WAVE|n=%1|state=held|how=%2|seconds=%3|army=%4|grant=%5|vp=%6|t=%7",FC_Wave,_how,_t-FC_WaveFrom,count (1 call FC_Army),_grant,floor (FC_VP select 0),_t];
 if (_row select 5) then {["iv_m14_siege_clear",6] call FC_Cue};
 _medal=FC_WaveHeld call FC_SiegeReward;
 [FC_Wave,_medal] call FC_SayHeld;
};
// A wave counts the moment it is held, also when the post falls later. The book
// takes every wave and keeps the best one. Only a better medal is announced.
FC_SiegeReward = {
 private ["_medal","_best"];
 _medal=_this call FC_MedalFor; _best=[FC_MapId,_medal,_this] call FC_SaveMedal;
 if (_medal<=FC_SiegeMedal) exitWith {0};
 FC_SiegeMedal=_medal;
 diag_log format ["IV_FC|SIEGE|MEDAL|theater=%1|medal=%2|wave=%3|best=%4|book=%5",FC_Title,FC_MedalNames select _medal,_this,FC_MedalNames select (_best select 0),if (FC_Proof) then {"proof"} else {"profile"}];
 _medal
};

// --- artillery corridors ---------------------------------------------------
// Same lane as the third Bastion power: 80 m long, 18 m wide, sixteen shells.
// The battery stands off the map, so it needs no sight and no RP. A row has the
// shape FC_Danger and FC_Evade read: [serial, power, centre, first shell, index,
// rounds, jammed, stopped, spent, axis, smoke at, hulls inside at the smoke].
FC_SiegeMark = {
 private ["_not","_own","_foes","_p","_sum","_best","_pick","_u"];
 _not=_this; _own=FC_Forces select 1; _foes=[]; _best=0; _pick=[];
 {if (_x call FC_Ready && {!(_x getVariable ["fcBuilding",false])}) then {_foes set [count _foes,_x]}} forEach (FC_Forces select 0);
 {
  _p=getPosATL _x; _sum=0;
  {if (_x distance _p<=26) then {_sum=_sum+(_x call FC_WorthOf)}} forEach _foes;
  if (_sum>_best && {(_p call FC_Cell)>=0} && {({_x distance _p<34} count _own)==0} && {({_x distance _p<40} count _not)==0}) then {_best=_sum; _pick=[_p select 0,_p select 1,0]};
 } forEach _foes;
 _pick
};
FC_SiegeInside = {
 private ["_v","_out"];
 _v=_this; _out=[];
 {if (_x call FC_Ready && {(_x getVariable ["fcSide",-1])==0} && {([_v,getPosATL _x] call FC_Danger)>0}) then {_out set [count _out,_x]}} forEach FC_HullUnits;
 _out
};
FC_SiegeLay = {
 private ["_p","_t","_lead","_axis","_v"];
 _p=_this select 0; _t=_this select 1; _lead=if (FC_SiegePace=="full") then {FC_SiegeLead select FC_Level} else {5};
 _axis=if (count _this>2) then {_this select 2} else {_p call FC_LaneAxis};
 FC_VolleyId=FC_VolleyId+1; FC_SiegeMarks=FC_SiegeMarks+1;
 _v=[FC_VolleyId,8,_p,_t+_lead,0,16,false,0,[],_axis,_t,[]];
 _v set [11,_v call FC_SiegeInside];
 // One plume marks the centre. FC_LaneGlow and the marks on the screen show the rim.
 ["SmokeShellRed",_p,0.2,_lead+6] call FC_Plume;
 diag_log format ["IV_FC|SIEGE|TELEGRAPH|wave=%1|id=%2|x=%3|y=%4|axis=%5|length=80|width=18|inside=%6|eta=%7|t=%8",FC_Wave,FC_VolleyId,_p select 0,_p select 1,_axis,count (_v select 11),_lead,_t];
 // Armed when its warning is out, so no frame jams it before that.
 FC_SiegeVolleys set [count FC_SiegeVolleys,_v];
 _axis
};
// The rim of the danger area in metres from its centre, along and across the lane:
// four corners, then the middle of each side. Outside of it FC_Danger is negative.
FC_LaneRim=[[46,17],[46,-17],[-46,-17],[-46,17],[46,0],[0,-17],[-46,0],[0,17]];
FC_LanePoint = {
 private ["_row","_rim","_a","_f","_w"];
 _row=_this select 0; _rim=_this select 1; _a=_row select 2; _f=_rim select 0; _w=_rim select 1;
 [(_row select 0)+_f*sin _a+_w*cos _a,(_row select 1)+_f*cos _a-_w*sin _a,0]
};
// Every corridor on the ground as [x, y, axis, seconds to the first shell]. Zero
// while the shells are leaving. The second commander knows them from the picture.
FC_LanesDue = {
 private ["_out","_t"];
 _out=[];
 if (FC_Wing) exitWith {
  {_out set [count _out,[_x select 0,_x select 1,_x select 2,((_x select 3)-diag_tickTime+FC_WingSeen) max 0]]} forEach FC_WingLanes;
  _out
 };
 _t=call FC_SiegeClock;
 {_out set [count _out,[_x select 2 select 0,_x select 2 select 1,_x select 9,if ((_x select 4)==0) then {((_x select 3)-_t) max 0} else {0}]]} forEach FC_SiegeVolleys;
 _out
};
// Five times a second: a glow in the centre and two flares that walk the rim. They
// come from the shared draw budget of FC_Puff.
FC_LaneGlow = {
 private ["_row","_p"];
 FC_LaneStep=(FC_LaneStep+1) mod 4;
 {
  _row=_x;
  if ((_row select 3)>0) then {
   [[_row select 0,_row select 1,0.6],[0,0,5],1.3,[1.4,4.5],[1,0.1,0.05,0.75]] call FC_Puff;
   {_p=[_row,FC_LaneRim select _x] call FC_LanePoint; _p set [2,0.5]; [_p,[0,0,2.2],1.1,[1.2,2.6],[1,0.16,0.06,0.9]] call FC_Puff} forEach [FC_LaneStep,FC_LaneStep+4];
  };
 } forEach (call FC_LanesDue);
};
FC_WaveGuns = {
 private ["_t","_marks","_p","_axis","_q","_side"];
 _t=_this;
 if (_t<FC_SiegeGunAt) exitWith {};
 if (FC_SiegePrep>0) exitWith {
  FC_SiegeGunAt=_t+4; _p=[] call FC_SiegeMark;
  if (count _p>0 && {[1,1,_p] call FC_CallIn}) then {FC_SiegePrep=FC_SiegePrep-1; diag_log format ["IV_FC|SIEGE|PREP|wave=%1|x=%2|y=%3|t=%4",FC_Wave,_p select 0,_p select 1,_t]};
 };
 if (FC_SiegeLeft<=0) exitWith {};
 _p=[] call FC_SiegeMark; FC_SiegeGunAt=_t+3;
 if (count _p==0) exitWith {};
 _axis=[_p,_t] call FC_SiegeLay; FC_SiegeLeft=FC_SiegeLeft-1; FC_SiegeGunAt=_t+20;
 ["iv_m11_alert_barrage",6] call FC_Cue; call FC_SayLane;
 if (FC_SiegeSalvo>1 && FC_SiegeLeft>0) then {
  // The second corridor takes the next group, or runs beside the first.
  _marks=[_p] call FC_SiegeMark;
  if (count _marks>0) then {[_marks,_t] call FC_SiegeLay} else {
   _side=38; _q=[(_p select 0)+_side*cos _axis,(_p select 1)-_side*sin _axis,0];
   if ((_q call FC_Cell)<0) then {_q=[(_p select 0)-_side*cos _axis,(_p select 1)+_side*sin _axis,0]};
   [_q,_t,_axis] call FC_SiegeLay;
  };
  FC_SiegeLeft=FC_SiegeLeft-1;
 };
};
FC_SiegeShell = {
 private ["_v","_i","_c","_a","_f","_w","_p","_shell"];
 _v=_this select 0; _i=_v select 4; _c=_v select 2; _a=_v select 9;
 _f=-37.5+5*((_i*7) mod 16); _w=[-6,3,-2,7] select (_i mod 4);
 _p=[(_c select 0)+_f*sin _a+_w*cos _a,(_c select 1)+_f*cos _a-_w*sin _a,0];
 _shell=createVehicle ["Sh_81_HE",[_p select 0,_p select 1,80],[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_shell];
 if (isNull _shell) exitWith {FC_Error="siege shell"};
 _shell setVelocity [0,0,-95]; FC_SiegeRounds=FC_SiegeRounds+1;
 [1,"Siege Battery",_p,11,"Sh_81_HE",0.12] call FC_MarkFall;
 diag_log format ["IV_FC|SIEGE|ROUND|id=%1|index=%2|x=%3|y=%4|t=%5",_v select 0,_i,_p select 0,_p select 1,_this select 1];
};
// What the first shell finds: who was inside at the smoke and who still is.
FC_SiegeOpen = {
 private ["_v","_now","_was","_still"];
 _v=_this select 0; _now=_v call FC_SiegeInside; _was=count (_v select 11); _still={_x in _now} count (_v select 11);
 FC_SiegeSpread set [0,(FC_SiegeSpread select 0)+_was]; FC_SiegeSpread set [1,(FC_SiegeSpread select 1)+_was-_still];
 diag_log format ["IV_FC|SIEGE|CORRIDOR|id=%1|inside=%2|dispersed=%3|caught=%4|jammed=%5|t=%6",_v select 0,_was,_was-_still,count _now,_v select 6,_this select 1];
};
FC_SiegeShut = {
 diag_log format ["IV_FC|SIEGE|DONE|id=%1|rounds=%2|t=%3",_this select 0,_this select 1,_this select 2];
};
// Every frame. A Radar Jammer over the corridor delays it once, as it does for
// a commander's strike.
FC_SiegeFrame = {
 private ["_t","_keep","_v","_i"];
 if (count FC_SiegeVolleys==0) exitWith {};
 _t=call FC_SiegeClock; _keep=[];
 {
  _v=_x; _i=_v select 4;
  if (_i==0 && !(_v select 6)) then {
   if (({(_x select 0)==0 && {(_x select 1) distance (_v select 2)<=55}} count FC_Veils)>0) then {_v set [6,true]; _v set [3,(_v select 3)+FC_JamDelay]; [0,_v select 0] call FC_LogJam};
  };
  if (_t>=(_v select 3) && _i<(_v select 5)) then {
   if (_i==0) then {[_v,_t] call FC_SiegeOpen};
   [_v,_t] call FC_SiegeShell; _i=_i+1; _v set [4,_i]; _v set [3,_t+0.16]; FC_InCombat=diag_tickTime+10;
  };
  if (_i<(_v select 5)) then {_keep set [count _keep,_v]} else {[_v select 0,_i,_t] call FC_SiegeShut};
 } forEach FC_SiegeVolleys;
 FC_SiegeVolleys=_keep;
};

// --- five times a second ---------------------------------------------------
FC_SiegeTick = {
 private ["_t","_left","_dead","_men"];
 _t=_this;
 // The enemy's points show what is left of the siege: fifty for each wave.
 FC_VP set [1,50*(FC_SiegeLast-FC_WaveHeld)];
 _dead={isNull _x || {!(_x call FC_Ready)}} count FC_SiegeBosses;
 if (_dead>FC_BossKills) then {diag_log format ["IV_FC|SIEGE|BOSS|down=%1|of=%2|wave=%3|t=%4",_dead,count FC_SiegeBosses,FC_Wave,_t]};
 FC_BossKills=_dead;
 call FC_LaneGlow;
 _left=count FC_WaveQueue+count (1 call FC_Army);
 if (!FC_WaveOn) exitWith {
  if (FC_WaveStep>=count FC_SiegePlan) exitWith {FC_SiegeLine=format ["Held %1 / %2   /   %3",FC_WaveHeld,FC_SiegeLast,FC_MedalNames select FC_SiegeMedal]};
  FC_SiegeLine=format ["Wave %1 / %2 in %3 s   /   %4",(FC_SiegePlan select FC_WaveStep)+1,FC_SiegeLast,ceil ((FC_WaveAt-_t) max 0),FC_MedalNames select FC_SiegeMedal];
  if (_t>=FC_WaveAt) then {_t call FC_WaveStart};
 };
 _t call FC_WaveField; _t call FC_WaveGuns; _t call FC_WaveDrive;
 _left=count FC_WaveQueue+count (1 call FC_Army);
 FC_SiegeLine=format ["Wave %1 / %2   %3   /   %4 left",FC_Wave,FC_SiegeLast,FC_SiegeTable select (FC_Wave-1) select 0,_left];
 if (_left==0) exitWith {[_t,"clear"] call FC_WaveEnd};
 _men=0; {if (_x>=16) then {_men=_men+({alive _x} count (FC_FootTeams select (_x-16) select 0))} else {_men=99}} forEach (1 call FC_Army);
 if (FC_Wave<FC_SiegeLast && count FC_WaveQueue==0 && _men<=FC_SiegeRemnant && _t>=FC_WaveFrom+FC_SiegeFloor) exitWith {[_t,"broken"] call FC_WaveEnd};
 // A lost straggler never stops the siege, except in the last wave. A boss does.
 if (FC_Wave<FC_SiegeLast && _t>=FC_WaveFrom+FC_SiegePatience && FC_BossKills==count FC_SiegeBosses) then {[_t,"clock"] call FC_WaveEnd};
};
FC_SiegeEnd = {
 diag_log format ["IV_FC|SIEGE|END|held=%1|wave=%2|medal=%3|vp=%4|corridors=%5|rounds=%6|spread=%7|pace=%8",FC_WaveHeld,FC_Wave,FC_MedalNames select FC_SiegeMedal,floor (FC_VP select 0),FC_SiegeMarks,FC_SiegeRounds,FC_SiegeSpread,FC_SiegePace];
};
