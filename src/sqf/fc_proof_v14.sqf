// The recorded siege proof on Foundry Basin. It is a compressed cut, and the log
// says so: wave 1 and wave 5 of the ten, units that start in the field on given
// spots, and merit that counts several times. The waves, the artillery, the
// combat and the medal come from the same code as the full siege. The pilot
// below uses the real keys and the real pointer. From the first battle second
// nothing here moves, aims, heals or damages a unit.
FC_ProofEvent = {if (FC_Proof) then {diag_log _this}};
if (FC_Proof) then {
 FC_Choices=+FC_ProofChoices; FC_ProofBook=call FC_BlankBook; FC_ProofSiege=call FC_BlankSiege;
 // The enemy commander keeps his reflexes. He does not spend a power of his own.
 FC_MeritRate=FC_ProofRate; FC_Reflex=true; FC_LiveAI=false;
 FC_SiegePlan=FC_ProofPlan; FC_SiegeSpots=FC_ProofSpots; FC_SiegePace="compressed"; FC_SiegeFirst=1;
 FC_SiegePatience=28; FC_SiegeRemnant=6; FC_SiegeFloor=12;
} else {FC_OpenView=[[0,0,0],0]; FC_CutLift=84; FC_ProofRP=[0,0]; FC_ProofRate=1; FC_ProofPlan=[]; FC_ProofSpots=[]};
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
 private ["_p","_z"];
 FC_Peak=0; FC_NextState=0; FC_Row=0; FC_Wedged=[]; FC_Company=[]; FC_CutTo=[]; FC_CutEnd=0;
 FC_Dodged=-1; FC_Moved=0; FC_Home=+(FC_OpenView select 0); FC_RP=+FC_ProofRP; FC_HomeLift=FC_OpenView select 1;
 {
  _p=_x select 0; _z=getTerrainHeightASL _p;
  if (abs (_z-(_x select 1))>0.05) then {FC_Error="terrain probe"};
 } forEach FC_Heights;
 {FC_Company set [count FC_Company,_x call FC_FieldUnit]; uiSleep 0.05} forEach FC_DemoUnits;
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
// Where a power goes: a place, the living boss hulls or the own company.
FC_ProofAt = {
 private ["_list","_p","_n","_x0","_y0"];
 if (typeName _this=="ARRAY") exitWith {_this};
 _list=[]; _x0=0; _y0=0;
 if (_this=="boss") then {_list=FC_SiegeBosses} else {{if (_x<16) then {_list set [count _list,FC_HullUnits select _x]}} forEach FC_Company};
 _n=0;
 {if (_x call FC_Ready) then {_p=getPosATL _x; _x0=_x0+(_p select 0); _y0=_y0+(_p select 1); _n=_n+1}} forEach _list;
 if (_n==0) exitWith {[]};
 [_x0/_n,_y0/_n,0]
};
// One row of the pilot. True when it is done, so the next one may start.
FC_PilotRow = {
 private ["_row","_what","_n","_id","_p","_pt","_ids"];
 _row=_this; _what=_row select 1;
 if (_what=="look") exitWith {FC_Home=+(_row select 2); FC_HomeLift=_row select 3; true};
 if (_what=="order") exitWith {
  _ids=[]; {_ids set [count _ids,FC_Company select _x]} forEach (_row select 2);
  [_ids,_row select 3,false,[],false] call FC_Order; true
 };
 if (_what=="unlock") exitWith {
  _n=_row select 2;
  if (!([0,_n] call FC_CanUnlock)) exitWith {false};
  [2+_n,true] call FC_Press1; (FC_Owned select 0 select _n)==1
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
FC_LogState = {
 diag_log format ["IV_FC|STATE|t=%1|own=%2|enemy=%3|rp=%4|vp=%5|held=%6|xp=%7|fps=%8",_this select 0,_this select 1,_this select 2,FC_RP,FC_VP,FC_Held,FC_Merit,diag_fps];
};
FC_ProofTick = {
 private ["_t","_own","_enemy","_v","_row"];
 _t=_this;
 if (FC_Row<count FC_Pilot) then {
  _row=FC_Pilot select FC_Row;
  if (_t>=(_row select 0) && {_row call FC_PilotRow}) then {FC_Row=FC_Row+1};
 };
 // The player reads the red smoke and scatters, half a second after he sees it.
 if (count FC_SiegeVolleys>0) then {
  _v=FC_SiegeVolleys select 0;
  if ((call FC_SiegeClock)<(_v select 10)+2.5) then {FC_CutTo=+(_v select 2); FC_CutEnd=diag_tickTime+0.5};
  if ((_v select 0)!=FC_Dodged && {(call FC_SiegeClock)>=(_v select 10)+0.5}) then {FC_Dodged=_v select 0; FC_Moved=FC_Moved+(([0,_v] call FC_Evade) select 0)};
 };
 _own=count (0 call FC_Army); _enemy=count (1 call FC_Army); FC_Peak=FC_Peak max (_own+_enemy);
 {{if (getTerrainHeightASL (getPosATL _x)<=FC_WaterMaxZ) then {FC_Wet=FC_Wet+1}} forEach _x} forEach FC_Forces;
 if (_t>=FC_NextState) then {FC_NextState=_t+5; [_t,_own,_enemy] call FC_LogState};
};
FC_ProofFrame = {
 private ["_i"];
 if (diag_tickTime<FC_CutEnd && {count FC_CutTo>0}) then {FC_Look=FC_CutTo; FC_Zoom=FC_CutLift} else {FC_Look=FC_Home; FC_Zoom=FC_HomeLift};
 if (diag_frameNo mod 10==0) then {
  _i=-1;
  {_i=_i+1; if (count _x>0 && {(_x select 8)>3} && {!(_i in FC_Wedged)}) then {FC_Wedged set [count FC_Wedged,_i]}} forEach FC_States;
 };
};
FC_Report = {
 private ["_duration","_p5","_p95","_hits","_ok","_cues","_best"];
 _duration=diag_tickTime-FC_Record; _p5=[FC_Samples,0.05] call FC_Quantile; _p95=[FC_PathMs,0.95] call FC_Quantile;
 _hits=(FC_Hits select 0)+(FC_Hits select 1)+(FC_Hits select 2)+FC_FootHits;
 _cues=0; {if (_x in FC_History) then {_cues=_cues+1}} forEach ["iv_m14_wave_horn","iv_m14_boss_alarm","iv_m14_siege_clear"];
 _best=call FC_ReadSiege select (FC_MapId-1);
 _ok=FC_BakedOk && _p5>=50 && _duration>=FC_Duration && _duration<FC_Duration+1 && FC_Wet==0 && _p95<250 && count FC_Wedged==0;
 _ok=_ok && FC_Shots>=10 && _hits>=5 && _hits<=FC_Shots && FC_Kills>=4 && FC_Row==count FC_Pilot && _cues==3;
 _ok=_ok && FC_WaveHeld==5 && FC_WaveStep==2 && count FC_SiegeBosses==2 && FC_BossKills==2 && FC_SiegeMedal==1 && (_best select 0)==1;
 _ok=_ok && FC_SiegeMarks>=1 && FC_SiegeRounds==16*FC_SiegeMarks && (FC_SiegeSpread select 0)>=2 && (FC_SiegeSpread select 1)>=2 && FC_Moved>=2;
 diag_log format ["IV_FC|M14SIEGE|%1|pace=%2|matched=%3|p5=%4|minFps=%5|duration=%6|peak=%7|held=%8|of=%9|medal=%10|telegraphs=%11|rounds=%12|spread=%13|dispersed=%14|bosses=%15|cues=%16|powers=%17|shots=%18|hits=%19|kills=%20|sfx=%21|p95Ms=%22|wet=%23|wedges=%24|backouts=%25",if (_ok) then {"PASS"} else {"FAIL"},FC_SiegePace,FC_ObjectCount,_p5,FC_FloorFPS,_duration,FC_Peak,FC_WaveHeld,FC_SiegeLast,FC_MedalNames select FC_SiegeMedal,FC_SiegeMarks,FC_SiegeRounds,FC_SiegeSpread,FC_Moved,FC_BossKills,_cues,FC_PowerUse select 0,FC_Shots,_hits,FC_Kills,FC_SfxCount,_p95,FC_Wet,count FC_Wedged,FC_Backouts];
 _ok call FC_Finish;
};
FC_Finish = {if (_this) then {diag_log "IV_DEMO|DONE|status=PASS"} else {diag_log "IV_DEMO|DONE|status=FAILED"}};
