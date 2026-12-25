// Two commanders, one battle. The server owns every unit, point and clock: the
// hosting player, or a dedicated server without a player of its own (FC_Head).
// The second commander (FC_Wing) sees the same field through his own camera. He
// draws what the server publishes and asks for everything else through FC_MP.
FC_Coop=FC_SiegeOn && isMultiplayer;
FC_Wing=FC_Coop && !isServer;
FC_Inbox=[]; FC_NextView=0; FC_Views=0; FC_Over=0; FC_WingSeen=-1; FC_WingClock=0; FC_WingOver=0; FC_WingWave=0; FC_HeadStop=false; FC_WingDock=false;
// The best held wave this machine has booked, the corridors of the last picture as
// [x, y, axis, seconds left], and when the next glow is due.
FC_WingHeld=0; FC_WingLanes=[]; FC_WingGlow=0;

// --- what the gate may do in a real battle ---------------------------------
FC_MP_Bounds=[FC_Grid select 0,FC_Grid select 1,(FC_Grid select 0)+FC_Cols*FC_StepM,(FC_Grid select 1)+FC_Rows*FC_StepM];
FC_MP_Owns = {(_this in FC_Friends) && {_this!=FC_DirectId} && {(_this call FC_Leader) call FC_Ready}};
FC_MP_Bank = {FC_RP select 0};
FC_MP_Price = {
 private ["_cmd","_data"];
 _cmd=_this select 0; _data=_this select 1;
 if (_cmd=="train") exitWith {FC_Products select 0 select (_data select 1) select 1};
 if (_cmd=="build") exitWith {[0,350,300] select (_data select 2)};
 if (_cmd=="promo_cast") exitWith {FC_PowerCost select ([0,_data select 1] call FC_PowerOf)};
 0
};
FC_MP_Bar = {
 private ["_cmd","_data","_n"];
 _cmd=_this select 0; _data=_this select 1; _n=if (count _data>1) then {_data select 1} else {0};
 if (!FC_Running) exitWith {"closed"};
 if (_cmd=="build" && {!(_n in [1,2,6,7])}) exitWith {"ownership"};
 if (_cmd=="train" && {([0,FC_Products select 0 select _n select 3] call FC_Producer)<0}) exitWith {"producer"};
 if (_cmd=="train" && {!([0,_n] call FC_Capacity)}) exitWith {"capacity"};
 if (_cmd=="promo_unlock" && {!([0,_n] call FC_CanUnlock)}) exitWith {"locked"};
 if (_cmd=="promo_cast" && {(FC_Owned select 0 select _n)==0}) exitWith {"locked"};
 if (_cmd=="promo_cast" && {diag_tickTime<(FC_PowerAt select 0 select _n)}) exitWith {"cooldown"};
 ""
};
FC_MP_Run = {
 private ["_cmd","_data","_ids","_p","_ok"];
 _cmd=_this select 0; _data=_this select 1; _ok=false;
 if (_cmd=="promo_cast") exitWith {_p=_data select 2; [0,_data select 1,[_p select 0,_p select 1,0]] call FC_Invoke};
 if (_cmd=="order") then {
  _ids=_data select 1; _p=[_data select 2 select 0,_data select 2 select 1,0];
  {{_x setVariable ["fcAttackGate",objNull]} forEach (FC_Slots select _x select 3)} forEach _ids;
  _ok=if (count _ids==1) then {[_ids select 0,_p,_data select 3] call FC_RequestOrder} else {[_ids,_p] call FC_Column};
 };
 if (_cmd=="build") then {_ok=_data call FC_BeginSite};
 if (_cmd=="train") then {_ok=_data call FC_Train};
 if (_cmd=="promo_unlock") then {_ok=_data call FC_Unlock};
 if (_ok) then {""} else {"refused"}
};
FC_MP_Facts = {[FC_Wave,FC_VP select 0,FC_RP select 0,FC_Rise select 0,FC_MP_Orders,call FC_MedalMask]};

// --- server: requests in, picture out --------------------------------------
// A packet waits for the battle loop, so it never lands in the middle of a sum.
FC_CoopOpen = {
 call FC_MP_Reset; FC_Inbox=[]; FC_NextView=0; FC_Over=0;
 FC_MP_Deliver={if (count FC_Inbox<32) then {FC_Inbox set [count FC_Inbox,_this]}};
 call FC_MP_Start;
};
// The strike or the mortar mission of the enemy. Siege corridors travel apart.
FC_Warned = {
 private ["_at"];
 _at=[];
 if (count (FC_Active select 1)>0) then {_at=FC_Active select 1 select 1};
 if (count (FC_Volley select 1)>0) then {_at=FC_Volley select 1 select 2};
 +_at
};
FC_ViewRow = {
 private ["_slots","_sites","_states","_waits","_i","_s","_u"];
 _slots=[]; _sites=[]; _states=[]; _waits=[];
 {
  _s=FC_Slots select _x;
  if (count _s>0 && {!(_x in FC_Retiring)}) then {
   _u=_x call FC_Leader;
   if (!isNull _u) then {_slots set [count _slots,[_x,_s select 0,_s select 1,+(_s select 3),_u getVariable ["fcTaken",0],[_u getVariable ["fcCall","Reserve"],_u getVariable ["fcRank",0],_u getVariable ["fcXP",0]]]]};
  };
 } forEach FC_Commanders;
 _i=-1;
 {_i=_i+1; if (count _x>0) then {_sites set [count _sites,[_i,_x select 0,_x select 1,_x select 2,_x select 3,(_x select 3) getVariable ["fcHP",0]]]}} forEach FC_Sites;
 {_states set [count _states,+(_x select 3)]} forEach FC_Sectors;
 {_waits set [count _waits,(_x-diag_tickTime) max 0]} forEach (FC_PowerAt select 0);
 [diag_tickTime-FC_Start,+FC_Choices,_slots,_sites,_states,+FC_RP,+FC_VP,+FC_Queues,+FC_Supply,+FC_Held,+FC_Yield,+FC_Doc,[FC_Merit select 0,FC_Rise select 0,FC_Points select 0,+(FC_Owned select 0)],_waits,call FC_Warned,FC_SiegeLine,[FC_Wave,FC_WaveHeld,FC_SiegeMedal],FC_Over,call FC_LanesDue,+FC_Clouds]
};
FC_ViewSend = {IV_MP_View=call FC_ViewRow; FC_Clouds=[]; publicVariable "IV_MP_View"};
FC_CoopTick = {
 private ["_old"];
 _old=FC_Inbox; FC_Inbox=[];
 {_x call FC_MP_HandleReq} forEach _old;
 if (_this<FC_NextView) exitWith {};
 FC_NextView=_this+0.5; FC_Views=FC_Views+1;
 {if (isPlayer _x && {side (group _x)==west}) then {[_x,0] call FC_MP_Enlist}} forEach playableUnits;
 if (FC_Views mod 2==0) then {call FC_MP_Beat};
 if (({!isNull (_x select 0) && {!local (_x select 0)}} count FC_MP_Commanders)>0) then {call FC_ViewSend} else {FC_Clouds=[]};
};
FC_CoopEnd = {
 FC_Over=if ((FC_VP select 0)>0 && (FC_VP select 1)<=0) then {1} else {2};
 call FC_MP_Beat; call FC_ViewSend;
};

// --- a server without a player ---------------------------------------------
// One whole siege. The probe on the engine starts the same function.
FC_HeadRun = {
 FC_Phase=0; FC_BaseCount=call FC_Units; call FC_PrepareBook; FC_Record=diag_tickTime;
 diag_log "IV_FC|HEAD|OPEN";
 [] spawn {waitUntil {isNil {call FC_FrameLive}; FC_HeadStop}};
 call FC_NewMatch;
 if (FC_Error=="") then {call FC_Battle};
 FC_HeadStop=true;
 if (FC_Error!="") exitWith {call FC_Abort};
 diag_log format ["IV_FC|HEAD|CLOSE|over=%1|held=%2",FC_Over,FC_WaveHeld];
};
FC_HeadMain = {
 waitUntil {uiSleep 0.5; ({isPlayer _x} count playableUnits)>0};
 call FC_HeadRun;
 if (FC_Error=="") then {uiSleep 15; endMission "END1"};
};

// --- the second commander --------------------------------------------------
FC_WingNote = {FC_Notice=_this; FC_NoticeEnd=diag_tickTime+2.5; ["iv_blocked",2] call FC_Cue};
FC_WingPaint = {
 private ["_v","_skin","_n","_i"];
 _v=_this select 0; _skin=_this select 1;
 if ((_v getVariable ["fcPaint",""])==_skin) exitWith {};
 _n=count (getArray (configFile >> "CfgVehicles" >> typeOf _v >> "hiddenSelections")); _v setVariable ["fcPaint",_skin];
 for "_i" from 0 to ((if (_n>4) then {_n-2} else {_n})-1) do {_v setObjectTexture [_i,_skin]};
};
// [picture] from the server. One pass outside the scheduler: no frame of the
// second commander ever sees half of it.
FC_ViewTake = {
 private ["_v","_slots","_hulls","_teams","_i","_id","_side","_kind","_units","_u","_crew","_taken","_sites","_name","_promo","_war","_first","_held","_medal"];
 if (typeName (_this select 0)!="ARRAY") exitWith {};
 _v=_this select 0; _first=FC_WingSeen<0;
 if (count _v!=20) exitWith {};
 if (FC_WingSeen<0 || {str FC_Choices!=str (_v select 1)}) then {FC_Choices=+(_v select 1); call FC_ChooseSides; FC_WingDock=true};
 FC_WingSeen=diag_tickTime; FC_WingClock=_v select 0;
 _slots=[]; _hulls=[]; _teams=[]; _sites=[];
 for "_i" from 0 to 31 do {_slots set [_i,[]]; if (_i<16) then {_hulls set [_i,objNull]; _teams set [_i,[[],[],0,0,0]]}};
 {
  _id=_x select 0; _side=_x select 1; _kind=_x select 2; _units=_x select 3; _taken=_x select 4; _crew=_x select 5; _u=_units select 0; _name=FC_Products select _side select _kind select 0;
  _slots set [_id,[_side,_kind,group _u,_units,objNull]];
  {if (!isNull _x) then {_x setVariable ["fcSide",_side]; _x setVariable ["fcUnit",_name]}} forEach _units;
  if (_id>=16) then {_teams set [_id-16,[_units,[],0,0,0]]} else {
   _hulls set [_id,_u];
   if (!isNull _u) then {
    _u setVariable ["fcTaken",_taken]; _u setVariable ["fcCall",_crew select 0]; _u setVariable ["fcRank",_crew select 1]; _u setVariable ["fcXP",_crew select 2];
    [_u,FC_Skins select _side] call FC_WingPaint;
   };
  };
 } forEach (_v select 2);
 FC_Slots=_slots; FC_HullUnits=_hulls; FC_FootTeams=_teams;
 for "_i" from 0 to (count FC_Pads-1) do {_sites set [_i,[]]};
 {
  _u=_x select 4;
  if (!isNull _u) then {_u setVariable ["fcBuilding",true]; _u setVariable ["fcSide",_x select 1]; _u setVariable ["fcHP",_x select 5]};
  _sites set [_x select 0,[_x select 1,_x select 2,_x select 3,_u,[],[],objNull,[0,0,0],1,1]];
 } forEach (_v select 3);
 FC_Sites=_sites; _i=0;
 {(FC_Sectors select _i) set [3,_x]; _i=_i+1} forEach (_v select 4);
 FC_RP=_v select 5; FC_VP=_v select 6; FC_Queues=_v select 7; FC_Supply=_v select 8; FC_Held=_v select 9; FC_Yield=_v select 10; FC_Doc=_v select 11;
 _promo=_v select 12; FC_Merit set [0,_promo select 0]; FC_Rise set [0,_promo select 1]; FC_Points set [0,_promo select 2]; FC_Owned set [0,_promo select 3];
 _i=0; {(FC_PowerAt select 0) set [_i,if (_x>0) then {diag_tickTime+_x} else {0}]; _i=_i+1} forEach (_v select 13);
 _u=_v select 14; FC_Volley set [1,if (count _u>0) then {[0,8,_u]} else {[]}];
 FC_SiegeLine=_v select 15; _war=_v select 16; FC_Wave=_war select 0; FC_WaveHeld=_war select 1;
 // Every better wave goes into his own book, also what was held before he came.
 _held=FC_WaveHeld>FC_WingHeld; _medal=0;
 if (_held) then {FC_WingHeld=FC_WaveHeld; [FC_MapId,FC_WaveHeld call FC_MedalFor,FC_WaveHeld] call FC_SaveMedal};
 if ((_war select 2)>FC_SiegeMedal) then {
  FC_SiegeMedal=_war select 2; _medal=FC_SiegeMedal;
  if (!_first) then {diag_log format ["IV_FC|WING|MEDAL|medal=%1|wave=%2",FC_MedalNames select FC_SiegeMedal,FC_WaveHeld]};
 };
 if (_held && !_first) then {[FC_WaveHeld,_medal] call FC_SayHeld};
 if (count (_v select 18)>count FC_WingLanes) then {call FC_SayLane};
 FC_WingLanes=_v select 18;
 {_x call FC_SmokeCloud} forEach (_v select 19);
 if (FC_Wave>FC_WingWave) then {
  FC_WingWave=FC_Wave; _u=FC_SiegeTable select (FC_Wave-1);
  [if (_u select 5) then {"iv_m14_boss_alarm"} else {"iv_m14_wave_horn"},6] call FC_Cue;
  [FC_Wave] call FC_SayWave;
 };
 FC_WingOver=_v select 17;
};
// Keys and clicks end in FC_Inputs, as they do on the server. Here they leave
// as requests. Call-ins, doctrines, refunds and the gunner seat stay with the
// server side: the protocol has no command for them.
FC_WingSend = {
 private ["_old","_p","_pad"];
 _old=FC_Inputs; FC_Inputs=[];
 {
  if (typeName _x=="ARRAY") then {
   if ((_x select 1)>3) then {_p=_x select 2; ["promo_cast",[0,(_x select 1)-4,[_p select 0,_p select 1]]] call FC_MP_Ask} else {"Call-ins belong to the first commander" call FC_WingNote};
  } else {
   if (_x==48) then {
    _pad=1;
    if (count (FC_Sites select 1)>0) then {{if (count (FC_Sites select _x)==0 && {(FC_Sectors select (2*(_x-6)) select 3 select 0)==0}) exitWith {_pad=_x}} forEach [6,7]};
    ["build",[0,_pad,1]] call FC_MP_Ask;
   };
   if (_x==49) then {["build",[0,2,2]] call FC_MP_Ask};
   if (_x>=59 && _x<=66) then {["train",[0,[0,2,3,4,5,1,6,7] select (_x-59)]] call FC_MP_Ask};
   if (_x==14) then {"Refunds belong to the first commander" call FC_WingNote};
  };
 } forEach _old;
};
FC_WingFrame = {
 disableSerialization;
 private ["_now","_dt"];
 if (FC_Error!="") exitWith {};
 _now=diag_tickTime; _dt=((_now-FC_LastTime) max 0.001) min 0.05; FC_LastTime=_now;
 if (FC_Toggle) then {FC_Toggle=false; "The gunner seat belongs to the first commander" call FC_WingNote};
 call FC_WingSend; _dt call FC_View; call FC_BandDraw;
 if (diag_frameNo mod 2==0) then {call FC_HudFrame; call FC_OrderRing; call FC_Warnings} else {
  if (_now>=FC_NextHud || FC_HudPart>0) then {(FC_WingClock+_now-FC_WingSeen) call FC_HudStep};
 };
 // His own draw budget and the glow of the corridors.
 if (_now>=FC_NextFeel) then {FC_NextFeel=_now+0.45; FC_FxLeft=64};
 if (_now>=FC_WingGlow) then {FC_WingGlow=_now+0.2; call FC_LaneGlow};
 call FC_CommsTick;
};
// An empty field, as somebody has it who comes in the middle of a battle.
FC_WingClear = {
 call FC_Reset; call FC_AudioReset; call FC_ResetSupport; call FC_CineReset; FC_Yield=[0,0];
 {FC_Sectors set [count FC_Sectors,[_x select 0,_x select 1,_x select 2,[-1,-1,0,false],objNull,-1,-1]]} forEach FC_Landmarks;
 FC_WingSeen=-1; FC_WingClock=0; FC_WingOver=0; FC_WingWave=0; FC_WingHeld=0; FC_WingLanes=[]; FC_MP_Seen=[]; FC_MP_SeenRev=-1;
};
// Nobody plays before the server has answered: late or early, it is the same.
FC_WingHello = {
 private ["_ask"];
 _ask=0;
 waitUntil {
  if (diag_tickTime>=_ask) then {_ask=diag_tickTime+3; ["jip_sync",[0]] call FC_MP_Ask};
  uiSleep 0.1; FC_WingSeen>=0 && count FC_MP_Seen==8
 };
};
// All that he needs before he has a panel. The probe on the engine stops here.
FC_WingOpen = {
 call FC_PrepareBook; call FC_ChooseSides; call FC_WingClear;
 FC_Order={
  private ["_ids","_p"];
  _ids=[]; _p=_this select 1; {if ((_x call FC_Leader) call FC_Ready) then {_ids set [count _ids,_x]}} forEach (_this select 0);
  if (count _ids==0) exitWith {false};
  [_p,_this select 3] call FC_Ping; ["order",[0,_ids,[_p select 0,_p select 1],_this select 2]] call FC_MP_Ask;
  true
 };
 FC_Unlock={if (_this call FC_CanUnlock) then {["promo_unlock",[0,_this select 1]] call FC_MP_Ask; true} else {false}};
 FC_Pick={"Doctrines belong to the first commander" call FC_WingNote; false};
 FC_Smoke={"Smoke belongs to the first commander" call FC_WingNote};
 "IV_MP_View" addPublicVariableEventHandler {[_this select 1] call FC_ViewTake};
 call FC_MP_Start; call FC_WingHello;
};
FC_WingMain = {
 private ["_kd","_ku"];
 call FC_WingOpen; call FC_HudOpen;
 if (FC_Error!="") exitWith {call FC_Abort};
 FC_Focus=[327,512,0]; [FC_Focus,205,0,1] call FC_Pan; FC_LastTime=diag_tickTime; FC_Running=true;
 _kd=(findDisplay 46) displayAddEventHandler ["KeyDown","_this call FC_KeyDown"];
 _ku=(findDisplay 46) displayAddEventHandler ["KeyUp","_this call FC_KeyUp"];
 call FC_Dock; false call FC_Layer; call FC_OpenCommand;
 diag_log format ["IV_FC|WING|OPEN|rev=%1|wave=%2",FC_MP_SeenRev,FC_Wave];
 onEachFrame {call FC_WingFrame};
 waitUntil {
  call FC_Mix; if (FC_WingDock) then {FC_WingDock=false; call FC_Dock};
  // The last picture brings the last words along. They are heard out.
  (FC_WingOver>0 && {FC_CommsUntil<0}) || FC_Error!="" || diag_tickTime-FC_WingSeen>25
 };
 FC_Running=false; onEachFrame {}; call FC_CommsHide; if (!isNull (findDisplay 4500)) then {closeDialog 0};
 (findDisplay 46) displayRemoveEventHandler ["KeyDown",_kd]; (findDisplay 46) displayRemoveEventHandler ["KeyUp",_ku];
 if (FC_Error!="") exitWith {call FC_Abort};
 diag_log format ["IV_FC|WING|CLOSE|over=%1|held=%2|medal=%3|synced=%4|desync=%5",FC_WingOver,FC_WaveHeld,FC_MedalNames select FC_SiegeMedal,FC_MP_Synced,FC_MP_Desync];
 titleText [format ["%1\n\nWAVES HELD  %2 / %3     MEDAL  %4",["SERVER LOST","THE BASIN HOLDS","COMMAND POST LOST"] select FC_WingOver,FC_WaveHeld,FC_SiegeLast,FC_MedalNames select FC_SiegeMedal],"PLAIN",0.3];
 uiSleep 10; endMission "END1";
};
