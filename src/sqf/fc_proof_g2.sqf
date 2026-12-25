// Five recorded proofs. Kinds 4 and 5 are two whole chapters, Lockgate Squeeze and
// Signal Hold, from the opening scene to the report, on the money, the enemies and
// the clock that a player gets. Their company comes out of a book in memory with the
// chapters before them done. The first three last sixty seconds each. Kind 1 is a cut of the siege on
// Foundry Basin: waves 1 and 5 of the ten, enemy units on given spots, merit that
// counts several times. Kind 2 shows four commander powers on Manifest Quay: both
// commanders get their merit at the start, a row of the pilot calls the enemy's
// strike, and the player's command passes from the Salt Reef Front to Bastion
// half-way. Kind 3 is a skirmish on Crown Basin with the whole enemy brain, where
// hulls and squads cross the moat. In those three units start in the field, and
// all of this is in the log. The waves, the artillery, the powers, the combat and
// the traffic come from the same code as the game. The pilot below uses the real
// keys and the real pointer. From the first battle second nothing here moves,
// aims, heals or damages a unit.
FC_ProofEvent = {if (FC_Proof) then {diag_log _this}};
FC_FightSamples=[]; FC_FightFloor=1000;
if (FC_Proof) then {
 FC_Choices=+FC_ProofChoices; FC_ProofBook=call FC_BlankBook; FC_ProofSiege=call FC_BlankSiege;
 // Outside the skirmish the enemy commander has his reflexes and nothing else.
 FC_MeritRate=FC_ProofRate; FC_Reflex=FC_ProofKind<4; FC_LiveAI=FC_ProofKind==3;
 if (FC_ProofKind>3) then {
  private ["_flags","_i"];
  _flags=[]; for "_i" from 0 to 7 do {_flags set [_i,if (_i<FC_MapId-1) then {1} else {0}]};
  FC_ProofBook=[[["Anvil 1-1",2,9,7],["Spear 1-2",1,4,3],["Ridge 1-3",1,3,2]],FC_MapId-1,(FC_MapId-1) call FC_Unlocks,_flags];
 };
 if (FC_ProofKind==1) then {
  FC_SiegePlan=FC_ProofPlan; FC_SiegeSpots=FC_ProofSpots; FC_SiegePace="compressed"; FC_SiegeFirst=1;
  FC_SiegePatience=28; FC_SiegeRemnant=6; FC_SiegeFloor=12;
 };
} else {FC_OpenView=[[0,0,0],0]; FC_CutLift=84; FC_ProofRP=[0,0]; FC_ProofRate=1; FC_ProofPlan=[]; FC_ProofSpots=[]};
// Every frame of the recording. Frames in a fight are counted apart as well.
FC_ProofSample = {
 FC_Samples set [count FC_Samples,diag_fps]; FC_FloorFPS=FC_FloorFPS min diag_fps;
 if (FC_Running && {diag_tickTime<FC_InCombat}) then {FC_FightSamples set [count FC_FightSamples,diag_fps]; FC_FightFloor=FC_FightFloor min diag_fps};
};
// The same view for loading, for the first recorded frame and for the battle.
FC_ProofView = {
 FC_Look=+(FC_OpenView select 0); FC_Zoom=FC_OpenView select 1;
 [FC_Look,FC_Zoom,0,1] call FC_Pan;
 diag_log format ["IV_FC|CAMERA|%1|focus=%2|lift=%3",_this,FC_Focus,FC_Z];
};
FC_FieldUnit = {
 private ["_id","_v"];
 _id=[_this select 0,_this select 1,_this select 2] call FC_Spawn;
 if (_id<0) exitWith {FC_Error=format ["proof deployment %1",_this]; -1};
 if (_id<16) then {_v=FC_HullUnits select _id; _v setDir (_this select 3); _v setVariable ["fcDir",_this select 3]};
 diag_log format ["IV_FC|FIELD|slot=%1|unit=%2",_id,FC_Products select (_this select 0) select (_this select 1) select 0];
 _id
};
FC_ProofInit = {
 private ["_p","_z","_id"];
 FC_Peak=0; FC_NextState=0; FC_Row=0; FC_Wedged=[]; FC_Company=[]; FC_Posted=[]; FC_CutTo=[]; FC_CutEnd=0;
 FC_Dodged=-1; FC_FootWet=0; FC_Errands=[]; FC_Reached=[0,0]; FC_OverGates=[]; FC_GateCount=[0,0];
 FC_Home=+(FC_OpenView select 0); FC_HomeLift=FC_OpenView select 1; FC_NextPress=0;
 if (count FC_ProofRP>0) then {FC_RP=+FC_ProofRP};
 {
  _p=_x select 0; _z=getTerrainHeightASL _p;
  if (abs (_z-(_x select 1))>0.05) then {FC_Error="terrain probe"};
 } forEach FC_Heights;
 {
  _id=_x call FC_FieldUnit;
  if ((_x select 0)==0) then {FC_Company set [count FC_Company,_id]} else {FC_Posted set [count FC_Posted,_id]};
  uiSleep 0.05;
 } forEach FC_DemoUnits;
 // A chapter has fielded its own company.
 if (FC_ProofKind>3) then {{if ((FC_HullUnits select _x) call FC_Ready) then {FC_Company set [count FC_Company,_x]}} forEach [0,1,2,3,4,5,6,7]};
 if (FC_ProofKind!=1) exitWith {diag_log format ["IV_FC|PROOF|SETUP|kind=%1|merit=%2|units=%3|rp=%4|brain=%5",FC_ProofKind,FC_MeritRate,count FC_DemoUnits,FC_RP,FC_LiveAI]};
 _p=[]; {_p set [count _p,_x+1]} forEach FC_SiegePlan;
 diag_log format ["IV_FC|SIEGE|PACE|mode=%1|waves=%2|of=%3|merit=%4|units=%5|rp=%6|brain=%7|patience=%8|remnant=%9",FC_SiegePace,_p,FC_SiegeLast,FC_MeritRate,count FC_DemoUnits,FC_RP,FC_LiveAI,FC_SiegePatience,FC_SiegeRemnant];
};

// The real key and pointer handlers. The lock on proof input is lifted for
// these calls only.
FC_Press1 = {
 private ["_d"];
 _d=findDisplay 46; FC_Driving=true;
 [_d,_this select 0,_this select 1,false,false] call FC_KeyDown; [_d,_this select 0,_this select 1,false,false] call FC_KeyUp;
 FC_Driving=false;
};
FC_Point1 = {
 FC_Driving=true; FC_ClickFrame=-1;
 [displayNull,0,_this select 0,_this select 1,false,false,false] call FC_Click;
 FC_Driving=false;
};
// Enemy hulls that no smoke of their own covers, the most of them within 30 m of
// one another. Two at least, or nobody.
FC_BareGroup = {
 private ["_bare","_u","_near","_best"];
 _bare=[]; _best=[];
 {if (_x call FC_Ready && {(_x getVariable ["fcSide",-1])==1} && {diag_tickTime-(_x getVariable ["fcSmokeAt",-100])>12.5}) then {_bare set [count _bare,_x]}} forEach FC_HullUnits;
 {
  _u=_x; _near=[];
  {if (_x distance _u<30) then {_near set [count _near,_x]}} forEach _bare;
  if (count _near>count _best) then {_best=_near};
 } forEach _bare;
 if (count _best<2) then {[]} else {_best}
};
// Where a power goes: a place, or the middle of the living boss hulls, of an enemy
// group in the open, of the own company.
FC_ProofAt = {
 private ["_list","_p","_n","_x0","_y0"];
 if (typeName _this=="ARRAY") exitWith {_this};
 _list=[]; _x0=0; _y0=0;
 if (_this=="boss") then {_list=FC_SiegeBosses};
 if (_this=="cluster") then {_list=call FC_BareGroup};
 if (_this=="company") then {{if (_x<16) then {_list set [count _list,FC_HullUnits select _x]}} forEach FC_Company};
 _n=0;
 {if (_x call FC_Ready) then {_p=getPosATL _x; _x0=_x0+(_p select 0); _y0=_y0+(_p select 1); _n=_n+1}} forEach _list;
 if (_n==0) exitWith {[]};
 [_x0/_n,_y0/_n,0]
};
// Chapters: press a real key about once a second until the match answers. True at the
// answer. The keys are dead in a scene, as they are for a player.
FC_Insist = {
 private ["_done"];
 _done=call (_this select 1);
 if (_done || FC_InScene || {diag_tickTime<FC_NextPress}) exitWith {_done};
 FC_NextPress=diag_tickTime+1; [_this select 0,false] call FC_Press1;
 call (_this select 1)
};
// One row of the pilot. True when it is done, so the next one may start.
FC_PilotRow = {
 private ["_row","_what","_n","_id","_p","_pt","_ids"];
 _row=_this; _what=_row select 1;
 if (_what=="look") exitWith {FC_Home=+(_row select 2); FC_HomeLift=_row select 3; true};
 if (_what=="order") exitWith {
  _ids=[]; {_ids set [count _ids,FC_Company select _x]} forEach (_row select 2);
  [_ids,_row select 3,false,[],false] call FC_Order; _ids call FC_Errand; true
 };
 if (_what=="unlock") exitWith {
  _n=_row select 2;
  if (!([0,_n] call FC_CanUnlock)) exitWith {false};
  [2+_n,true] call FC_Press1; (FC_Owned select 0 select _n)==1
 };
 // Kind 2 only: merit for both, smoke, a strike and an order of the enemy, the change
 // of command.
 if (_what=="screen") exitWith {{((FC_Posted select _x) call FC_Leader) call FC_DefensiveSmoke} forEach (_row select 2); true};
 if (_what=="merit") exitWith {{[_x,_row select 2,"proof"] call FC_Earn} forEach [0,1]; true};
 if (_what=="strike") exitWith {
  _p=(_row select 2) call FC_ProofAt;
  if (count _p==0) exitWith {false};
  [1,2] call FC_Unlock; ([1,2,_p] call FC_Invoke)==""
 };
 if (_what=="foe") exitWith {{if ((FC_Posted select (_x select 0)) call FC_Leader call FC_Ready) then {[FC_Posted select (_x select 0),_x select 1,false] call FC_RequestOrder}} forEach (_row select 2); true};
 if (_what=="command") exitWith {
  if (count (FC_Volley select 0)>0 || count FC_Missiles>0) exitWith {false};
  _n=_row select 2;
  diag_log format ["IV_FC|PROMO|COMMAND|side=0|from=%1|to=%2|points=3|t=%3",FC_Choices select 0,_n,diag_tickTime-FC_Start];
  FC_Choices set [0,_n]; FC_Points set [0,3]; FC_Owned set [0,[0,0,0]]; FC_PowerAt set [0,[0,0,0]];
  true
 };
 // Kinds 4 and 5: wait for a phase, the span and the charges on L, a site or a unit on
 // its key, and Close Lance on K with a click.
 if (_what=="phase") exitWith {FC_Stage>=(_row select 2)};
 if (_what=="span") exitWith {[38,{0 in FC_Changed}] call FC_Insist};
 if (_what=="charge") exitWith {[38,{FC_Charge>=0}] call FC_Insist};
 if (_what=="yard") exitWith {[49,{([0,2] call FC_Producer)>=0}] call FC_Insist};
 if (_what=="apex") exitWith {[66,{count (FC_Queues select 0)>0}] call FC_Insist};
 if (_what=="lance") exitWith {
  if (FC_InScene || {(FC_Cool select 0 select 3)>0}) exitWith {false};
  _p=_row select 2; FC_CutTo=+_p; FC_CutEnd=diag_tickTime+(_row select 3);
  if (FC_Focus distance _p>12) exitWith {false};
  _pt=worldToScreen _p;
  if (count _pt<2 || {(_pt call FC_Zone)!=0}) exitWith {false};
  [37,false] call FC_Press1;
  if (FC_Aim!=3) exitWith {false};
  _pt call FC_Point1; true
 };
 // A power: look at the target, press Shift and its key, click the target.
 _n=_row select 2; _id=[0,_n] call FC_PowerOf; _p=(_row select 3) call FC_ProofAt;
 if ((FC_Owned select 0 select _n)==0 || {diag_tickTime<(FC_PowerAt select 0 select _n)} || {(FC_RP select 0)<(FC_PowerCost select _id)} || {count _p==0}) exitWith {false};
 FC_CutTo=+_p; FC_CutEnd=diag_tickTime+(_row select 4);
 if (FC_Focus distance _p>12) exitWith {false};
 _pt=worldToScreen _p;
 if (count _pt<2 || {(_pt call FC_Zone)!=0}) exitWith {false};
 [34+_n,true] call FC_Press1;
 if (FC_Aim!=4+_n) exitWith {false};
 _pt call FC_Point1;
 true
};

// --- orders and crossings of the moat proof ---------------------------------
// Row: [slot, sent at, done]. A new order takes the place of the old one.
FC_Errand = {
 private ["_id","_old"];
 {
  _id=_x; _old=FC_Errands; FC_Errands=[];
  {if ((_x select 0)!=_id || (_x select 2)) then {FC_Errands set [count FC_Errands,_x]}} forEach _old;
  FC_Errands set [count FC_Errands,[_id,diag_tickTime,false]];
 } forEach _this;
};
FC_LogArrived = {
 diag_log format ["IV_FC|PROOF|ARRIVED|slot=%1|kind=%2|seconds=%3|t=%4",_this select 0,["hull","squad"] select (_this select 1),diag_tickTime-(_this select 2),diag_tickTime-FC_Start];
};
FC_LogCauseway = {
 diag_log format ["IV_FC|PROOF|CROSS|slot=%1|kind=%2|gate=%3|x=%4|y=%5|t=%6",_this select 0,["hull","squad"] select (_this select 1),_this select 2,_this select 3 select 0,_this select 3 select 1,diag_tickTime-FC_Start];
};
// An order is complete when the unit stands on the cell it was given.
FC_ErrandTick = {
 private ["_id","_u","_cell","_k"];
 {
  _id=_x select 0; _u=_id call FC_Leader; _cell=FC_Berths select _id;
  if (!(_x select 2) && {diag_tickTime-(_x select 1)>1.5} && {_u call FC_Ready} && {_cell>=0} && {(getPosATL _u) distance (_cell call FC_Point)<11}) then {
   _k=if (_id<16) then {0} else {1}; _x set [2,true]; FC_Reached set [_k,(FC_Reached select _k)+1];
   [_id,_k,_x select 1] call FC_LogArrived;
  };
 } forEach FC_Errands;
};
// Who comes over a causeway of the moat, each unit once for each of them. A squad
// counts with the first man on it.
FC_CrossTick = {
 private ["_id","_men","_gate","_k","_g","_i"];
 {
  _id=_x; _men=if (count (FC_Slots select _id)>0) then {FC_Slots select _id select 3} else {[]}; _g=-1;
  {
   _g=_g+1; _gate=_x;
   if (!((32*_g+_id) in FC_OverGates) && {({_x call FC_Ready && {_x distance _gate<9}} count _men)>0}) then {
    FC_OverGates set [count FC_OverGates,32*_g+_id]; _k=if (_id<16) then {0} else {1}; FC_GateCount set [_k,(FC_GateCount select _k)+1];
    [_id,_k,_g,_gate] call FC_LogCauseway;
   };
  } forEach FC_Gates;
 } forEach FC_Commanders;
};
FC_FootInWater = {
 private ["_n"];
 _n=0;
 {{if (!isNull _x && {alive _x} && {getTerrainHeightASL (getPosATL _x)<=FC_WaterMaxZ}) then {_n=_n+1}} forEach (_x select 0)} forEach FC_FootTeams;
 _n
};

FC_LogState = {
 diag_log format ["IV_FC|STATE|t=%1|own=%2|enemy=%3|rp=%4|vp=%5|held=%6|xp=%7|fps=%8",_this select 0,_this select 1,_this select 2,FC_RP,FC_VP,FC_Held,FC_Merit,diag_fps];
};
FC_ProofTick = {
 private ["_t","_own","_enemy","_v","_row","_seen","_place"];
 _t=_this;
 if (FC_Row<count FC_Pilot) then {
  _row=FC_Pilot select FC_Row;
  if (_t>=(_row select 0) && {_row call FC_PilotRow}) then {FC_Row=FC_Row+1};
 };
 // The player reads the red marks and scatters, half a second after he sees them.
 _v=if (FC_ProofKind==1) then {if (count FC_SiegeVolleys>0) then {FC_SiegeVolleys select 0} else {[]}} else {FC_Volley select 1};
 if (count _v>0) then {
  _seen=(if (FC_ProofKind==1) then {call FC_SiegeClock} else {diag_tickTime})-(_v select 10);
  if (_seen<4) then {FC_CutTo=+(_v select 2); FC_CutEnd=diag_tickTime+0.5};
  if ((_v select 0)!=FC_Dodged && _seen>=0.5) then {FC_Dodged=_v select 0; [0,_v] call FC_Evade};
 };
 if (FC_ProofKind==3) then {call FC_ErrandTick; call FC_CrossTick};
 _own=count (0 call FC_Army); _enemy=count (1 call FC_Army); FC_Peak=FC_Peak max (_own+_enemy);
 // Hulls are counted by the driver on every frame, men here.
 FC_FootWet=FC_FootWet+(call FC_FootInWater);
 if (_t>=FC_NextState) then {FC_NextState=_t+5; [_t,_own,_enemy] call FC_LogState};
};
FC_ProofFrame = {
 private ["_i"];
 if (diag_tickTime<FC_CutEnd && {count FC_CutTo>0}) then {FC_Look=FC_CutTo; FC_Zoom=FC_CutLift} else {FC_Look=FC_Home; FC_Zoom=FC_HomeLift};
 // The charges of a chapter: look at the post that goes up.
 if (FC_ProofKind>3 && {FC_Charge>=0}) then {FC_Look=getPosASL FC_Raider; FC_Look set [2,0]; FC_Zoom=96};
 if (diag_frameNo mod 10==0) then {
  _i=-1;
  {_i=_i+1; if (count _x>0 && {(_x select 8)>3} && {!(_i in FC_Wedged)}) then {FC_Wedged set [count FC_Wedged,_i]}} forEach FC_States;
 };
};
FC_CueCount = {
 private ["_n"];
 _n=0; {if (_x in FC_History) then {_n=_n+1}} forEach _this; _n
};
// The part all reports share: [ok, text, frame goal reached]. It gets [frames, ms,
// kills, shots, hits]. A pass needs 50 fps on 95 of 100 frames, in a fight as well. The
// goal of G2 is 55 and orders in 20 ms.
FC_ReportBase = {
 private ["_duration","_p5","_p95","_hits","_f5","_floor","_ok"];
 _duration=diag_tickTime-FC_Record; _p5=[FC_Samples,0.05] call FC_Quantile; _p95=[FC_PathMs,0.95] call FC_Quantile;
 _f5=0; _floor=0; if (count FC_FightSamples>0) then {_f5=[FC_FightSamples,0.05] call FC_Quantile; _floor=FC_FightFloor};
 _hits=(FC_Hits select 0)+(FC_Hits select 1)+(FC_Hits select 2)+FC_FootHits;
 _ok=FC_BakedOk && _p5>=(_this select 0) && _f5>=(_this select 0) && _duration>=FC_Duration && _duration<FC_Duration+1 && _p95<=(_this select 1) && FC_Wet==0 && count FC_Wedged==0;
 _ok=_ok && FC_Row==count FC_Pilot && FC_Shots>=(_this select 3) && _hits>=(_this select 4) && _hits<=FC_Shots && FC_Kills>=(_this select 2) && FC_EvadePeak<=FC_EvadeMost;
 [_ok,format ["matched=%1|p5=%2|minFps=%3|combatP5=%4|combatMinFps=%5|duration=%6|peak=%7|shots=%8|hits=%9|kills=%10|sfx=%11|p95Ms=%12|maxMs=%13|smokes=%14|clouds=%15|evadePeak=%16|wedges=%17|backouts=%18",
  FC_ObjectCount,_p5,FC_FloorFPS,_f5,_floor,_duration,FC_Peak,FC_Shots,_hits,FC_Kills,FC_SfxCount,_p95,FC_MaxPathMs,FC_SmokeUsed,FC_CloudCount,FC_EvadePeak,count FC_Wedged,FC_Backouts],_p5>=55 && _f5>=55 && _p95<=20]
};
FC_ReportSiege = {
 private ["_base","_ok","_cues","_best"];
 _base=[50,250,4,10,5] call FC_ReportBase; _cues=["iv_m14_wave_horn","iv_m14_boss_alarm","iv_m14_siege_clear"] call FC_CueCount;
 _best=call FC_ReadSiege select (FC_MapId-1);
 _ok=(_base select 0) && FC_FootWet==0 && _cues==3 && FC_WaveHeld==5 && FC_WaveStep==2 && count FC_SiegeBosses==2 && FC_BossKills==2 && FC_SiegeMedal==1 && (_best select 0)==1 && (_best select 1)==5;
 _ok=_ok && FC_SiegeMarks>=1 && FC_SiegeRounds==16*FC_SiegeMarks && (FC_SiegeSpread select 0)>=2 && (FC_SiegeSpread select 1)>=2 && (FC_Scattered select 0)>=2 && FC_MarkFrames>=60;
 diag_log format ["IV_FC|G2SIEGE|%1|pace=%2|%3|held=%4|of=%5|medal=%6|telegraphs=%7|rounds=%8|spread=%9|dispersed=%10|bosses=%11|cues=%12|powers=%13|markFrames=%14|wet=%15|strikeHits=%16|goal=[55,20]|goalMet=%17",if (_ok) then {"PASS"} else {"FAIL"},FC_SiegePace,_base select 1,FC_WaveHeld,FC_SiegeLast,FC_MedalNames select FC_SiegeMedal,FC_SiegeMarks,FC_SiegeRounds,FC_SiegeSpread,FC_Scattered select 0,FC_BossKills,_cues,FC_PowerUse select 0,FC_MarkFrames,FC_Wet+FC_FootWet,FC_StrikeHits,_base select 2];
 _ok
};
FC_ReportPowers = {
 private ["_base","_ok","_cues"];
 _base=[50,250,2,10,5] call FC_ReportBase; _cues=["iv_m13_promo_rankup","iv_m13_srf_jammer","iv_m13_vng_strike","iv_m13_aa_intercept"] call FC_CueCount;
 _ok=(_base select 0) && FC_FootWet==0 && _cues==4 && FC_Jams==1 && FC_Stops==1 && FC_AmbushTeams==2 && (FC_StrikeRounds select 0)==4 && (FC_StrikeHits select 0)>=1 && (FC_StrikeRounds select 1)==3 && FC_Breaks==1 && FC_HardHits>=1;
 _ok=_ok && (FC_Scattered select 0)>=2 && str (FC_PowerUse select 0)=="[1,2,1]" && str (FC_PowerUse select 1)=="[0,0,1]";
 diag_log format ["IV_FC|G2POWERS|%1|%2|jams=%3|intercepts=%4|ambushTeams=%5|missiles=%6|shells=%7|breakthroughs=%8|hardHits=%9|strikeHits=%10|dispersed=%11|counters=%12|powers=%13|enemyPowers=%14|cues=%15|wet=%16",if (_ok) then {"PASS"} else {"FAIL"},_base select 1,FC_Jams,FC_Stops,FC_AmbushTeams,FC_StrikeRounds select 0,FC_StrikeRounds select 1,FC_Breaks,FC_HardHits,FC_StrikeHits,FC_Scattered select 0,FC_Counters,FC_PowerUse select 0,FC_PowerUse select 1,_cues,FC_Wet+FC_FootWet];
 _ok
};
// Hulls may never be in the water. A man whom the engine leads through a corner is
// put back on dry ground: infFix counts that, infWetTicks how often one was seen
// before it, and nobody may stand in the water at the end.
FC_ReportMoat = {
 private ["_base","_ok","_end","_gates"];
 _base=[50,250,1,10,5] call FC_ReportBase; _end=call FC_FootInWater; _gates=[];
 {if (!(floor (_x/32) in _gates)) then {_gates set [count _gates,floor (_x/32)]}} forEach FC_OverGates;
 _ok=(_base select 0) && _end==0 && (FC_GateCount select 0)>=3 && (FC_GateCount select 1)>=2 && count _gates>=2 && (FC_Reached select 0)>=2 && (FC_Reached select 1)>=1 && FC_ThinkCount>=1;
 diag_log format ["IV_FC|G2MOAT|%1|%2|crossings=%3|gates=%4|arrived=%5|orders=%6|thinks=%7|vehWet=%8|infFix=%9|infWetTicks=%10|infWetEnd=%11",if (_ok) then {"PASS"} else {"FAIL"},_base select 1,FC_GateCount,count _gates,FC_Reached,count FC_Errands,FC_ThinkCount,FC_Wet,FC_FootFix,FC_FootWet,_end];
 _ok
};
// Milliseconds of every whole scene of one kind, in playing order. A skipped or a
// shortened scene does not count.
FC_SceneTimes = {
 private ["_out"];
 _out=[]; {if ((_x select 0)==_this && {(_x select 1)>=3} && {!(_x select 3)}) then {_out set [count _out,_x select 2]}} forEach FC_CineLog;
 _out
};
// One scene, and its length between two bounds.
FC_Whole = {count (_this select 0)==1 && {(_this select 0 select 0)>=(_this select 1)} && {(_this select 0 select 0)<=(_this select 2)}};
FC_ReportChapter = {
 private ["_base","_ok","_open","_turn","_flags","_row","_more","_own"];
 _base=[50,250,if (FC_MapId==6) then {1} else {4},4,2] call FC_ReportBase;
 _open="open" call FC_SceneTimes; _turn="beat" call FC_SceneTimes; _flags={_x==1} count (FC_ProofBook select 3);
 _ok=(_base select 0) && FC_Evacuated==0 && FC_Won && FC_Complete && FC_Stage==FC_LastPhase+1 && 0 in FC_Changed;
 _ok=_ok && (FC_Book select 1)==FC_MapId && (FC_ProofBook select 1)==FC_MapId && _flags==FC_MapId && (FC_ProofBook select 3 select (FC_MapId-1))==1;
 _ok=_ok && {[_open,10000,12500] call FC_Whole} && {[_turn,3000,4200] call FC_Whole};
 _own={_x call FC_Ready} count (FC_Forces select 0); _more="";
 if (FC_MapId==6) then {
  _ok=_ok && count FC_Crossed>=2 && FC_LanceOnPost && FC_LanceShots>=2 && {2 call FC_Holds};
  _more=format ["crossed=%1|lance=%2|sector=C|held=%3",count FC_Crossed,FC_LanceShots,2 call FC_Holds];
 } else {
  _row={(_x getVariable ["fcUnit",""])=="Apex Heavy"} count (FC_Forces select 0);
  _ok=_ok && FC_Raid==4 && FC_Grants==1 && FC_YardReady && _row==1 && {1 call FC_Holds};
  _more=format ["raids=%1|grants=%2|yard=%3|apex=%4|sector=B|held=%5",floor (FC_Raid/2),FC_Grants,FC_YardReady,_row,1 call FC_Holds];
 };
 diag_log format ["IV_FC|G2CH0%1|%2|%3|from=%4|cp=%5|done=%6|open=%7|turns=%8|span=%9|%10|won=%11|own=%12|lost=%13|vehWet=%14|evacuated=%15",FC_MapId,if (_ok) then {"PASS"} else {"FAIL"},_base select 1,FC_OpeningBook select 1,FC_ProofBook select 1,_flags,_open,_turn,if (0 in FC_Changed) then {1} else {0},_more,FC_Won,_own,FC_Fallen,FC_Wet,FC_Evacuated];
 _ok
};
FC_Report = {(call ([FC_ReportSiege,FC_ReportPowers,FC_ReportMoat,FC_ReportChapter,FC_ReportChapter] select (FC_ProofKind-1))) call FC_Finish};
FC_Finish = {if (_this) then {diag_log "IV_DEMO|DONE|status=PASS"} else {diag_log "IV_DEMO|DONE|status=FAILED"}};
