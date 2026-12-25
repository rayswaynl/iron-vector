// Commander promotions. Both commanders earn merit from real kills, captures,
// breaches and demolitions. A rank gives one point, a point unlocks one power.
// Power number = 3 * faction + rank - 1, factions in roster order VNG, SRF, BST.
FC_RankAt=[100,250,450];
FC_PowerNames=["Sabot Overdrive","Rapid Airlift","Precision Strike","Radar Jammer","Flank Ambush","ATGM Pack","Repair Bay","Smoke Breakthrough","Grad Salvo"];
// Who answers on the radio when the player uses a power, and the words.
FC_PowerVoice=[
["vng_cmd","Sabot Overdrive is live. Main guns, make every round count."],
["vng_pilot","Rapid Airlift inbound. Keep the landing zone clear."],
["vng_pilot","Precision Strike is on its way. Heads down."],
["srf_cmd","Radar Jammer is up. Their strikes will come late."],
["srf_cmd","Flank Ambush is in place. Let them drive into it."],
["srf_cmd","ATGM Pack away. Aim for the armor."],
["bst_cmd","Repair Bay is open. Pull the damaged hulls back to it."],
["bst_cmd","Smoke Breakthrough. Go while they are blind."],
["bst_arty","Grad Salvo on the way. Stay out of the impact zone."]
];
FC_PowerCost=[60,240,260,60,220,240,80,120,260];
FC_PowerWait=[75,120,150,70,120,140,90,90,150];
// Merit for a capture, a breached gate, a razed structure and a field bay.
FC_MeritFor=[40,40,80,20];
FC_AntiAir=["2S6M_Tunguska","M6_EP1","ZSU_TK_EP1","Ural_ZU23_TK_GUE_EP1"];
// Rounds only a strike fires, and every round that falls without a gunner.
FC_StrikeAmmo=["Sh_122_HE","M_AT10_AT"];
FC_RoundAmmo=["Sh_81_HE","Sh_120_HE","Sh_122_HE","M_AT10_AT"];
// Strike rows by faction: rounds, first launch and pause in seconds, reach in
// metres. A jammer adds JAM seconds.
FC_StrikeRows=[[3,3.22,0.5,25.5],[4,2.72,0.35,35],[16,3.24,0.16,46]];
// Seconds a shell takes from 80 m to the ground: first Sh_122_HE and Sh_120_HE,
// then Sh_81_HE. Timed on live captures. Height over launch speed
// gives half of that: a shell hangs for a third of a second first.
FC_FallFor=[0.66,1.58];
FC_JamDelay=2.5;
// A recorded proof may raise the merit rate, and arm the enemy's reflexes alone.
FC_MeritRate=1; FC_Reflex=false;

FC_ResetPromo = {
 FC_Merit=[0,0]; FC_Rise=[0,0]; FC_Points=[0,0]; FC_Owned=[[0,0,0],[0,0,0]];
 FC_PowerAt=[[0,0,0],[0,0,0]]; FC_PowerUse=[[0,0,0],[0,0,0]];
 FC_Volley=[[],[]]; FC_VolleyId=0; FC_Blasts=[]; FC_Falling=[]; FC_Missiles=[];
 FC_Pulses=[]; FC_Bays=[]; FC_Corridors=[]; FC_Veils=[]; FC_Dodges=[]; FC_Reacts=[];
 FC_StrikeHits=[0,0]; FC_Stops=0; FC_Counters=0; FC_Telegraphs=0; FC_Healed=0; FC_GateBy=[-1,-1];
 FC_GeneralAt=0; FC_NextPower=0;
 FC_Emitters=[]; FC_Jams=0; FC_AmbushTeams=0; FC_Breaks=0; FC_StrikeRounds=[0,0]; FC_MarkFrames=0;
 FC_Evading=[]; FC_EvadeSent=[]; FC_EvadePeak=0; FC_Scattered=[0,0]; FC_SmokeBurst=[[],[]]; FC_Clouds=[]; FC_CloudCount=0; FC_MendTick=0;
};
FC_ShiftPromo = {
 private ["_gap","_row","_i"];
 _gap=_this;
 {_row=_x; {if ((_row select _x)>0) then {_row set [_x,(_row select _x)+_gap]}} forEach [0,1,2]} forEach FC_PowerAt;
 {if (count _x>0) then {_x set [3,(_x select 3)+_gap]; _x set [10,(_x select 10)+_gap]}} forEach FC_Volley;
 {_x set [5,(_x select 5)+_gap]; _x set [6,(_x select 6)+_gap]} forEach FC_Blasts;
 {_x set [6,(_x select 6)+_gap]} forEach FC_Missiles;
 {_x set [2,(_x select 2)+_gap]; _x set [3,(_x select 3)+_gap]} forEach (FC_Pulses+FC_Veils);
 {_x set [3,(_x select 3)+_gap]; _x set [4,(_x select 4)+_gap]} forEach FC_Bays;
 {_x set [6,(_x select 6)+_gap]; _x set [7,(_x select 7)+_gap]} forEach FC_Corridors;
 {_x set [1,(_x select 1)+_gap]} forEach (FC_Dodges+FC_Reacts);
 {_row=_x; for "_i" from 0 to (count _row-1) do {_row set [_i,(_row select _i)+_gap]}} forEach FC_SmokeBurst;
 {_x set [1,(_x select 1)+_gap]} forEach FC_Emitters;
 {
  _row=_x;
  if (!isNull _row) then {{if (!isNil {_row getVariable _x}) then {_row setVariable [_x,(_row getVariable _x)+_gap]}} forEach ["fcOver","fcSmokeAt"]};
 } forEach FC_HullUnits;
};

// --- merit ----------------------------------------------------------------
// One line per event. None of these is written on a timer.
FC_LogRank = {diag_log format ["IV_FC|PROMO|RANK|side=%1|rank=%2|xp=%3",_this select 0,_this select 1,_this select 2]};
FC_LogJam = {FC_Jams=FC_Jams+1; diag_log format ["IV_FC|PROMO|JAM|side=%1|id=%2|delay=%3|t=%4",_this select 0,_this select 1,FC_JamDelay,diag_tickTime-FC_Start]};
FC_LogDone = {
 private ["_v"];
 _v=_this select 1;
 diag_log format ["IV_FC|PROMO|DONE|side=%1|power=%2|id=%3|rounds=%4|stopped=%5|t=%6",_this select 0,FC_PowerNames select (_v select 1),_v select 0,_v select 5,_v select 7,diag_tickTime-FC_Start];
};
FC_LogBay = {diag_log format ["IV_FC|PROMO|BAY|side=%1|state=%2|x=%3|y=%4|repaired=%5",_this select 0,_this select 1,_this select 2 select 0,_this select 2 select 1,_this select 3]};
// Captures come from the match loop and kills from a handler, so one entry is
// booked in one piece.
FC_Earn = {
 private ["_row"];
 _row=_this;
 if (FC_Running && {(_row select 0) in [0,1]}) then {isNil {_row call FC_Book1}};
};
FC_Book1 = {
 private ["_s","_gain","_xp","_rank"];
 _s=_this select 0;
 _gain=(_this select 1)*FC_MeritRate; _xp=(FC_Merit select _s)+_gain; FC_Merit set [_s,_xp];
 diag_log format ["IV_FC|PROMO|XP|side=%1|why=%2|gain=%3|xp=%4",_s,_this select 2,_gain,_xp];
 _rank=FC_Rise select _s;
 while {_rank<3 && {_xp>=(FC_RankAt select _rank)}} do {
  _rank=_rank+1; FC_Rise set [_s,_rank]; FC_Points set [_s,(FC_Points select _s)+1];
  [_s,_rank,_xp] call FC_LogRank;
  if (_s==0) then {
   ["iv_m13_promo_rankup",6] call FC_Cue;
   FC_Notice=format ["RANK %1   /   Shift+%1  %2",_rank,FC_PowerNames select ([0,_rank-1] call FC_PowerOf)]; FC_NoticeEnd=diag_tickTime+5;
   [call FC_CommsLead,format ["Rank %1 reached. %2 ready to unlock.",_rank,FC_PowerNames select ([0,_rank-1] call FC_PowerOf)],5] call FC_CommsSay;
  };
 };
};
FC_WorthOf = {_this getVariable ["fcWorth",if (_this isKindOf "Man") then {10} else {30}]};

// A round without a gunner still has an owner. Keep every open round as [side,
// name, x, y, reach, from, until, ammo, hull damage, hulls it has hurt]. Damage 0
// keeps the tuned number of its ammo family. The match loop must call this inside
// isNil: a frame could mark a round of its own halfway.
FC_Mark = {
 private ["_now","_p","_keep"];
 _now=diag_tickTime; _p=_this select 2; _keep=[];
 {if (_now<(_x select 6)) then {_keep set [count _keep,_x]}} forEach FC_Blasts;
 _keep set [count _keep,[_this select 0,_this select 1,_p select 0,_p select 1,_this select 3,_now+(_this select 4),_now+(_this select 5),_this select 6,_this select 7,[]]];
 FC_Blasts=_keep;
};
// The same for a shell that starts falling now. Open from a third of a second
// before it can land until half a second after: [side, name, place, reach, ammo,
// hull damage].
FC_MarkFall = {
 private ["_ammo","_fall"];
 _ammo=_this select 4; _fall=FC_FallFor select (if (_ammo=="Sh_81_HE") then {1} else {0});
 [_this select 0,_this select 1,_this select 2,_this select 3,_fall-0.35,_fall+0.5,_ammo,_this select 5] call FC_Mark;
};
// The open round of this ammo closest to the victim as [row, metres], or []. The
// engine reports splash from 60 m away as well. A round that has hurt this victim
// still owns the blast, but counts as out of reach.
FC_BlastOn = {
 private ["_v","_ammo","_now","_p","_best","_pick","_d"];
 _v=_this select 0; _p=getPosATL _v; _ammo=_this select 1; _now=diag_tickTime; _best=180; _pick=[];
 {
  if ((_x select 7)==_ammo && {_now>=(_x select 5)} && {_now<(_x select 6)}) then {
   _d=sqrt (((_p select 0)-(_x select 2))^2+((_p select 1)-(_x select 3))^2);
   if (_d<90) then {
    if (_v in (_x select 9)) then {_d=_d+90};
    if (_d<_best) then {_best=_d; _pick=_x};
   };
  };
 } forEach FC_Blasts;
 if (count _pick==0) exitWith {[]};
 [_pick,_best]
};
// Only a hostile round claims a victim. The last hostile hit wins, so a round
// clears the last shooter and FC_ArmorDamage clears the round.
FC_Struck = {
 private ["_v","_row","_side"];
 _v=_this select 0; _row=_this select 1;
 if (count _row==0) exitWith {};
 _row=_row select 0; _side=_v getVariable ["fcSide",-1];
 if ((_row select 0)!=1-_side) exitWith {};
 _v setVariable ["fcStruck",[_row select 0,_row select 1]]; _v setVariable ["fcLastSrc",objNull];
};
FC_ClaimOf = {
 private ["_row"];
 _row=_this getVariable ["fcStruck",[]];
 if (count _row==0) exitWith {""};
 if ((_row select 0)!=1-(_this getVariable ["fcSide",-1])) exitWith {""};
 format ["%1-%2",FC_Teams select (_row select 0),_row select 1]
};
FC_StrikeLog = {
 private ["_v","_row"];
 _v=_this select 0; _row=_this select 1;
 if ((_row select 0)==(_v getVariable ["fcSide",-1])) exitWith {};
 FC_StrikeHits set [_row select 0,(FC_StrikeHits select (_row select 0))+1];
 diag_log format ["IV_FC|PROMO|HIT|side=%1|power=%2|tgt=%3|dmg=%4|hp=%5",_row select 0,_row select 1,_v getVariable ["fcName",typeOf _v],_this select 2,_this select 3];
};
FC_Haste = {if (diag_tickTime<(_this getVariable ["fcOver",-1])) then {0.72} else {1}};

// --- unlocking and calling ------------------------------------------------
FC_PowerOf = {3*(FC_Choices select (_this select 0))+(_this select 1)};
FC_CanUnlock = {
 private ["_s","_n"];
 _s=_this select 0; _n=_this select 1;
 (FC_Points select _s)>0 && {(FC_Rise select _s)>_n} && {(FC_Owned select _s select _n)==0}
};
FC_Unlock = {
 private ["_s","_n","_id"];
 _s=_this select 0; _n=_this select 1;
 if (!(_this call FC_CanUnlock)) exitWith {false};
 FC_Points set [_s,(FC_Points select _s)-1]; (FC_Owned select _s) set [_n,1]; _id=_this call FC_PowerOf;
 diag_log format ["IV_FC|PROMO|UNLOCK|side=%1|power=%2|rank=%3|points=%4",_s,FC_PowerNames select _id,_n+1,FC_Points select _s];
 if (_s==0) then {
  ["iv_ready",5] call FC_Cue;
  FC_Notice=format ["%1   /   Shift+%2 and click",FC_PowerNames select _id,["G","H","J"] select _n]; FC_NoticeEnd=diag_tickTime+4;
 };
 true
};
// Shift+G, H, J or a click on the strip. Point first, then aim.
FC_AimPower = {
 private ["_n","_id","_wait"];
 _n=_this; _id=[0,_n] call FC_PowerOf; _wait=ceil ((FC_PowerAt select 0 select _n)-diag_tickTime);
 if ([0,_n] call FC_Unlock) exitWith {};
 FC_Aim=-1;
 if ((FC_Owned select 0 select _n)==0) then {FC_Notice=format ["%1   /   Rank %2 needed",FC_PowerNames select _id,_n+1]} else {
  if (_wait>0) then {FC_Notice=format ["%1   /   Ready in %2 s",FC_PowerNames select _id,_wait]} else {
   FC_Aim=4+_n; FC_Notice=format ["%1   %2 RP   /   Click target",FC_PowerNames select _id,FC_PowerCost select _id];
  };
 };
 FC_NoticeEnd=diag_tickTime+2.5;
};
// In one piece, like the click of a player: no frame sees half a strike or jams it
// before its warning is out.
FC_Invoke = {
 private ["_call","_why"];
 _call=_this; _why="";
 isNil {_why=_call call FC_InvokeNow};
 _why
};
// Check everything before RP is charged. An empty answer means the power runs.
FC_InvokeNow = {
 private ["_s","_n","_p","_id","_now","_why"];
 _s=_this select 0; _n=_this select 1; _p=+(_this select 2); _now=diag_tickTime; _id=[_s,_n] call FC_PowerOf;
 if ((FC_Owned select _s select _n)==0) exitWith {"locked"};
 if (count _p<2 || {(_p call FC_Cell)<0}) exitWith {"outside the field"};
 if (_now<(FC_PowerAt select _s select _n)) exitWith {"not ready"};
 if ((FC_RP select _s)<(FC_PowerCost select _id)) exitWith {format ["%1 RP needed",FC_PowerCost select _id]};
 _p set [2,0];
 _why=[_s,_p] call ([FC_Overdrive,FC_Airlift,FC_Strike,FC_Jammer,FC_Ambush,FC_Strike,FC_FieldBay,FC_Breakthrough,FC_Strike] select _id);
 if (_why!="") exitWith {_why};
 FC_RP set [_s,(FC_RP select _s)-(FC_PowerCost select _id)];
 (FC_PowerAt select _s) set [_n,_now+(FC_PowerWait select _id)];
 (FC_PowerUse select _s) set [_n,(FC_PowerUse select _s select _n)+1];
 diag_log format ["IV_FC|PROMO|CAST|side=%1|power=%2|rank=%3|x=%4|y=%5|rp=%6|t=%7",_s,FC_PowerNames select _id,_n+1,_p select 0,_p select 1,floor (FC_RP select _s),_now-FC_Start];
 if (_s==0) then {FC_Notice=FC_PowerNames select _id; FC_NoticeEnd=_now+3; [FC_PowerVoice select _id select 0,FC_PowerVoice select _id select 1,4] call FC_CommsSay};
 ""
};
FC_PlayerPower = {
 private ["_why"];
 _why=_this call FC_Invoke;
 if (_why=="") exitWith {};
 FC_Notice=format ["%1   /   %2",FC_PowerNames select ([0,_this select 1] call FC_PowerOf),_why]; FC_NoticeEnd=diag_tickTime+2.5;
 ["iv_blocked",2] call FC_Cue;
};
// [class, place, height, seconds]. A smoke grenade burns for a minute. Each one goes
// out when it has nothing left to say, so a long fight does not pile them up.
FC_Plume = {
 private ["_p","_shell"];
 _p=_this select 1;
 _shell=createVehicle [_this select 0,[_p select 0,_p select 1,if (count _this>2) then {_this select 2} else {0.2}],[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_shell];
 [_shell,if (count _this>3) then {_this select 3} else {24}] call FC_SmokeFor;
 _shell
};
FC_Emitters=[];
FC_SmokeFor = {FC_Emitters set [count FC_Emitters,[_this select 0,diag_tickTime+(_this select 1)]]};
FC_SmokeTick = {
 private ["_old"];
 if (count FC_Emitters==0) exitWith {};
 _old=FC_Emitters; FC_Emitters=[];
 {
  if (diag_tickTime<(_x select 1)) then {FC_Emitters set [count FC_Emitters,_x]} else {
   if (!isNull (_x select 0)) then {deleteVehicle (_x select 0)};
  };
 } forEach _old;
};
FC_HullsNear = {
 private ["_s","_p","_r","_out"];
 _s=_this select 0; _p=_this select 1; _r=_this select 2; _out=[];
 {if (_x call FC_Ready && {(_x getVariable ["fcSide",-1])==_s} && {_x distance _p<=_r}) then {_out set [count _out,_x]}} forEach FC_HullUnits;
 _out
};

// --- places ---------------------------------------------------------------
// Ground a commander may use: an owned drop, or a dry open lane with his own
// troops within 70 m and no enemy within 90 m.
FC_SafeSpot = {
 private ["_s","_p","_q","_pick","_road"];
 _s=_this select 0; _p=_this select 1;
 _q=[_s,_p,false] call FC_OwnedDrop;
 if (count _q>0 && {_q call FC_Firm}) exitWith {_q};
 _road=_p call FC_Road; _pick=[];
 if (count _road==0) exitWith {[]};
 {
  _q=_x call FC_Point;
  if (_q call FC_Firm && {_q call FC_ClearExit} && {({_x distance _q<90} count (FC_Forces select (1-_s)))==0} && {({_x distance _q<70} count (FC_Forces select _s))>0}) exitWith {_pick=_q};
 } forEach ([_road call FC_Cell,24] call FC_Flood);
 _pick
};
// A bay never fills a lane: take the nearest cell that is open on all sides.
FC_BaySpot = {
 private ["_q","_pick"];
 _pick=[];
 {
  _q=_x call FC_Point;
  if ((FC_Edges select _x)==255 && {(FC_Cost select _x)==0} && {_q call FC_Firm} && {_q call FC_ClearExit} && {({_x distance _q<14} count FC_Rally)==0}) exitWith {_pick=_q};
 } forEach ([_this call FC_Cell,40] call FC_Flood);
 _pick
};
// A quiet flank road: dry, clear, off the sector circles, away from the enemy
// and out of sight of his command post.
FC_FlankSpots = {
 private ["_s","_base","_eye","_out","_q","_cp","_z","_road","_d"];
 _s=_this select 0; _out=[]; _road=(_this select 1) call FC_Road; _cp=FC_Pads select (3*(1-_s));
 if (count _road==0) exitWith {[]};
 _base=[_cp select 1,_cp select 2,0]; _eye=[_cp select 1,_cp select 2,(getTerrainHeightASL _base)+6];
 {
  _q=_x call FC_Point; _d=_q distance _base;
  if (_d>=150 && {_q call FC_Firm} && {({_x distance _q<22} count FC_Rally)==0} && {({_x distance _q<45} count (FC_Forces select (1-_s)))==0} && {({_x distance _q<18} count _out)==0} && {_q call FC_ClearExit}) then {
   _z=[_q select 0,_q select 1,(getTerrainHeightASL _q)+1.5];
   if (_d>=200 || {terrainIntersectASL [_eye,_z]} || {lineIntersects [_eye,_z]}) then {_out set [count _out,_q]};
  };
  if (count _out>=2) exitWith {};
 } forEach ([_road call FC_Cell,140] call FC_Flood);
 _out
};

// --- rank 1 and 2 powers --------------------------------------------------
FC_Overdrive = {
 private ["_s","_p","_list","_until"];
 _s=_this select 0; _p=_this select 1; _list=[_s,_p,60] call FC_HullsNear; _until=diag_tickTime+18;
 if (count _list==0) exitWith {"no armor within 60 m"};
 {_x setVariable ["fcOver",_until]} forEach _list;
 ["F_40mm_Green",_p,70] call FC_Plume; ["SmokeShellGreen",_p] call FC_Plume;
 FC_Pulses set [count FC_Pulses,[_s,_p,_until,0]];
 ["iv_ready",4] call FC_Cue;
 diag_log format ["IV_FC|PROMO|OVERDRIVE|side=%1|hulls=%2|seconds=18",_s,count _list];
 ""
};
// Two points of crew experience, never less than the crew already had.
FC_Veteran = {
 private ["_v"];
 _v=_this;
 if (isNil {_v getVariable "fcBaseReload"}) exitWith {_v setVariable ["fcReload",(_v getVariable ["fcReload",1])*0.9]; _v setVariable ["fcRank",1]};
 if ((_v getVariable ["fcRank",0])<1) then {
  _v setVariable ["fcRank",1]; _v setVariable ["fcXP",2 max (_v getVariable ["fcXP",0])]; _v setVariable ["fcReload",(_v getVariable "fcBaseReload")*0.9];
 };
};
// A veteran IFV and, with room left, a scout. Against a commander with guided
// strikes the IFV is the anti-air variant.
FC_Airlift = {
 private ["_s","_p","_spot","_kind","_ids","_id","_q"];
 _s=_this select 0; _p=_this select 1; _spot=[_s,_p] call FC_SafeSpot; _ids=[];
 if (count _spot==0) exitWith {"no safe dry lane"};
 _kind=if ((FC_Choices select (1-_s))==2) then {4} else {8};
 {
  _kind=_x; _q=_spot;
  if (count _ids>0) then {
   _q=[]; {if (count _q==0 && {_x call FC_Point call FC_Firm} && {_x call FC_Point call FC_ClearExit}) then {_q=_x call FC_Point}} forEach ([_spot call FC_Cell,20] call FC_Flood);
  };
  if (count _q>0 && {[_s,_kind] call FC_Capacity}) then {
   _id=[_s,_kind,_q] call FC_Spawn;
   if (_id>=0) then {_ids set [count _ids,_id]; (FC_HullUnits select _id) call FC_Veteran; [_q,[0,0,1.2],1.6,[3,11],[0.66,0.55,0.38,0.5]] call FC_Puff};
  };
 } forEach [_kind,3];
 if (count _ids==0) exitWith {"no supply or slot"};
 ["SmokeShellBlue",_spot] call FC_Plume; ["iv_callin_warn",4] call FC_Cue;
 diag_log format ["IV_FC|PROMO|AIRLIFT|side=%1|slots=%2|units=%3|x=%4|y=%5",_s,_ids,count _ids,_spot select 0,_spot select 1];
 ""
};
FC_Jammer = {
 private ["_s","_p"];
 _s=_this select 0; _p=_this select 1;
 {["SmokeShell",[(_p select 0)+(_x select 0),(_p select 1)+(_x select 1),0]] call FC_Plume} forEach [[0,0],[17,9],[-17,-9]];
 FC_Veils set [count FC_Veils,[_s,_p,diag_tickTime+22,0,1]];
 ["iv_m13_srf_jammer",5] call FC_Cue;
 diag_log format ["IV_FC|PROMO|VEIL|side=%1|x=%2|y=%3|seconds=22",_s,_p select 0,_p select 1];
 ""
};
FC_Ambush = {
 private ["_s","_queue","_room","_spots","_ids","_id"];
 _s=_this select 0; _ids=[];
 // Room for both teams or none: book the first one while asking for the second.
 _queue=FC_Queues select _s; FC_Queues set [_s,_queue+[[2,0]]]; _room=[_s,2] call FC_Capacity; FC_Queues set [_s,_queue];
 if (!_room) exitWith {"no supply for two teams"};
 _spots=_this call FC_FlankSpots;
 if (count _spots<2) exitWith {"no hidden dry flank here"};
 {
  _id=[_s,2,_x] call FC_Spawn;
  if (_id>=0) then {
   _ids set [count _ids,_id]; {_x setUnitPos "MIDDLE"} forEach (FC_FootTeams select (_id-16) select 0);
   [_x,[0,0,0.6],2,[2,6],[0.7,0.58,0.4,0.4]] call FC_Puff;
  };
 } forEach _spots;
 if (count _ids==0) exitWith {"no free squad slot"};
 FC_AmbushTeams=FC_AmbushTeams+count _ids;
 ["iv_callin_warn",3] call FC_Cue;
 diag_log format ["IV_FC|PROMO|AMBUSH|side=%1|slots=%2|teams=%3|spots=%4",_s,_ids,count _ids,_spots];
 ""
};
// Bay row: [object, side, position, until, next rearm, repaired].
FC_FieldBay = {
 private ["_s","_p","_spot","_obj","_now"];
 _s=_this select 0; _p=_this select 1; _now=diag_tickTime; _spot=[_s,_p] call FC_SafeSpot;
 if (count _spot==0) exitWith {"no safe dry lane"};
 _spot=_spot call FC_BaySpot;
 if (count _spot==0) exitWith {"no open ground for a bay"};
 _obj=createVehicle ["UralRepair_TK_EP1",_spot,[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_obj];
 if (isNull _obj) exitWith {FC_Error="field bay"; "failed"};
 _obj setDir ([90,270] select _s); _obj setPosATL _spot; _obj setVehicleLock "LOCKED";
 _obj setVariable ["fcSide",_s]; _obj setVariable ["fcRole",5]; _obj setVariable ["fcBuilding",true]; _obj setVariable ["fcCP",false];
 _obj setVariable ["fcHP",0.6]; _obj setVariable ["fcPriority",520]; _obj setVariable ["fcBay",true]; _obj setVariable ["fcName",format ["%1-Repair Bay",FC_Teams select _s]];
 _obj addEventHandler ["HandleDamage",{
  if ((_this select 1)=="" && {(_this select 2)>0} && {count _this>4}) then {_this call FC_SiteDamage};
  0
 }];
 ["SmokeShellGreen",[(_spot select 0)+4,(_spot select 1)+3,0]] call FC_Plume; ["iv_build_start",3] call FC_Cue;
 FC_Bays set [count FC_Bays,[_obj,_s,_spot,_now+45,_now,0]];
 diag_log format ["IV_FC|PROMO|BAY|side=%1|state=open|x=%2|y=%3|repaired=0",_s,_spot select 0,_spot select 1];
 ""
};
// Corridor row: [side, x, y, unit x, unit y, length, until, next smoke, index].
FC_Breakthrough = {
 private ["_s","_p","_lead","_best","_d","_a","_len","_now"];
 _s=_this select 0; _p=_this select 1; _lead=objNull; _best=130; _now=diag_tickTime;
 {_d=_x distance _p; if (_d<_best) then {_best=_d; _lead=_x}} forEach ([_s,_p,130] call FC_HullsNear);
 if (isNull _lead) exitWith {"no armor within 130 m"};
 _a=getPosATL _lead; _len=(_best max 1) min 60;
 FC_Corridors set [count FC_Corridors,[_s,_a select 0,_a select 1,((_p select 0)-(_a select 0))/(_best max 1),((_p select 1)-(_a select 1))/(_best max 1),60 min (_len+20),_now+20,_now,0]];
 ["iv_callin_warn",4] call FC_Cue;
 FC_Breaks=FC_Breaks+1;
 diag_log format ["IV_FC|PROMO|BREAKTHROUGH|side=%1|x=%2|y=%3|length=%4|screens=4|front=0.75|seconds=20|t=%5",_s,_a select 0,_a select 1,60 min (_len+20),_now-FC_Start];
 ""
};

// --- rank 3 strikes -------------------------------------------------------
// Volley row: [serial, power, centre, next launch, index, rounds, jammed,
// stopped, spent guns, lane heading, smoked at, targets].
FC_Strike = {
 private ["_s","_p","_id","_f","_row","_now","_axis","_v","_eta"];
 _s=_this select 0; _p=_this select 1; _f=FC_Choices select _s; _id=3*_f+2; _now=diag_tickTime;
 if (count (FC_Volley select _s)>0) exitWith {"a strike is on its way"};
 _row=FC_StrikeRows select _f; FC_VolleyId=FC_VolleyId+1; FC_Telegraphs=FC_Telegraphs+1;
 _axis=if (_id==8) then {_p call FC_LaneAxis} else {0};
 _v=[FC_VolleyId,_id,_p,_now+(_row select 1),0,_row select 0,false,0,[],_axis,_now,[]];
 FC_Volley set [_s,_v];
 {[if (_id==5) then {"SmokeShellOrange"} else {"SmokeShellRed"},[(_p select 0)+_x*sin _axis,(_p select 1)+_x*cos _axis,0],0.2,11] call FC_Plume} forEach ([[0,5],[-14,14],[-32,0,32]] select _f);
 [["iv_m13_vng_strike","iv_m11_alert_barrage","iv_m13_bst_grad"] select _f,6] call FC_Cue;
 _eta=[3.5,3.5,4] select _f;
 diag_log format ["IV_FC|PROMO|TELEGRAPH|side=%1|power=%2|id=%3|x=%4|y=%5|axis=%6|eta=%7|t=%8",_s,FC_PowerNames select _id,FC_VolleyId,_p select 0,_p select 1,_axis,_eta,_now-FC_Start];
 if (_s==1) then {FC_Notice=format ["ENEMY %1   /   MOVE OUT",FC_PowerNames select _id]; FC_NoticeEnd=_now+4};
 if (_s==0 && {FC_LiveAI || FC_Reflex}) then {FC_Reacts set [count FC_Reacts,[FC_VolleyId,_now+([1.8,1.2,0.7] select FC_Level)]]};
 ""
};
// 0 when the open lane runs north and south, 90 when it runs east and west.
FC_LaneAxis = {
 private ["_p","_n","_e","_c","_k"];
 _p=_this; _n=0; _e=0;
 for "_k" from -4 to 4 do {
  _c=[_p select 0,(_p select 1)+10*_k] call FC_Cell; if (_c>=0 && {(FC_Edges select _c)>0}) then {_n=_n+1};
  _c=[(_p select 0)+10*_k,_p select 1] call FC_Cell; if (_c>=0 && {(FC_Edges select _c)>0}) then {_e=_e+1};
 };
 if (_e>_n) then {90} else {0}
};
// Metres inside the danger area of a strike. Negative outside.
FC_Danger = {
 private ["_v","_p","_c","_dx","_dy","_a"];
 _v=_this select 0; _p=_this select 1; _c=_v select 2; _a=_v select 9;
 _dx=(_p select 0)-(_c select 0); _dy=(_p select 1)-(_c select 1);
 if ((_v select 1)==8) exitWith {(46-abs (_dx*sin _a+_dy*cos _a)) min (17-abs (_dx*cos _a-_dy*sin _a))};
 (if ((_v select 1)==2) then {FC_StrikeRows select 0 select 3} else {36})-sqrt (_dx*_dx+_dy*_dy)
};
FC_Burst = {
 private ["_p","_gun","_i","_a"];
 _p=_this select 0; _gun=_this select 1;
 [_p,[0,0,0],0.2,[1.5,8],[1,0.9,0.55,1]] call FC_Puff;
 {[_p,[9*sin _x,9*cos _x,2],0.5,[0.5,0.1],[1,0.55,0.1,1]] call FC_Puff} forEach [0,72,144,216,288];
 [_p,[0,0,0.6],3.2,[2,8,11],[0.08,0.08,0.09,0.75]] call FC_Puff;
 if (!isNull _gun) then {
  // Tracers climb from the gun to the burst.
  _a=_gun modelToWorld [0,0,2.6];
  for "_i" from 1 to 6 do {
   [[(_a select 0)+((_p select 0)-(_a select 0))*_i/7,(_a select 1)+((_p select 1)-(_a select 1))*_i/7,(_a select 2)+((_p select 2)-(_a select 2))*_i/7],[0,0,0],0.32,[0.5,0.25],[1,0.62,0.2,1]] call FC_Puff;
  };
 };
 ["iv_m13_aa_intercept",6] call FC_Cue;
};
// Who stops the next guided round: a jammer veil once, then every anti-air
// hull within 180 m once per strike. One round always gets through.
FC_StopBy = {
 private ["_s","_v","_c","_out","_gun"];
 _s=_this select 0; _v=_this select 1; _c=_v select 2; _out=[];
 if ((_v select 7)>=(_v select 5)-1) exitWith {[]};
 {if ((_x select 0)==1-_s && {(_x select 4)>0} && {(_x select 1) distance _c<=55}) exitWith {_x set [4,0]; _out=["jam",objNull]}} forEach FC_Veils;
 if (count _out==0) then {
  {
   _gun=_x;
   if (_gun call FC_Ready && {(_gun getVariable ["fcSide",-1])==1-_s} && {(typeOf _gun) in FC_AntiAir} && {!(_gun in (_v select 8))} && {_gun distance _c<=180}) exitWith {_out=["aa",_gun]; (_v select 8) set [count (_v select 8),_gun]};
  } forEach FC_HullUnits;
 };
 if (count _out>0) then {_v set [7,(_v select 7)+1]};
 _out
};
FC_LogStop = {
 private ["_gun"];
 _gun=_this select 2; FC_Stops=FC_Stops+1;
 diag_log format ["IV_FC|PROMO|INTERCEPT|side=%1|by=%2|id=%3|round=%4|range=%5|height=%6|t=%7",1-(_this select 0),if (isNull _gun) then {"Radar Jammer"} else {_gun getVariable ["fcName",typeOf _gun]},_this select 1,_this select 3,if (isNull _gun) then {0} else {round (_gun distance (_this select 4))},round ((_this select 4) select 2),diag_tickTime-FC_Start];
};
FC_LogRound = {
 FC_StrikeRounds set [_this select 0,(FC_StrikeRounds select (_this select 0))+1];
 diag_log format ["IV_FC|PROMO|ROUND|side=%1|power=%2|id=%3|index=%4|x=%5|y=%6|t=%7",_this select 0,FC_PowerNames select (_this select 1),_this select 2,_this select 3,_this select 4 select 0,_this select 4 select 1,diag_tickTime-FC_Start];
};
// Three laser-guided shells. The basket is the reach in the strike row. A shell
// takes a hull in the basket and aims where the hull will be when it lands, but
// never past the rim. A hull that is outside, or will be 2.5 m outside by then, is
// safe from the laser. An empty basket gets a tight pattern.
FC_DropShell = {
 private ["_s","_v","_i","_c","_p","_r","_d","_list","_vel","_fall","_shell","_stop"];
 _s=_this select 0; _v=_this select 1; _i=_v select 4; _c=_v select 2;
 _r=FC_StrikeRows select 0 select 3; _fall=FC_FallFor select 0; _list=[];
 {
  _p=getPosATL _x; _vel=velocity _x; _p=[(_p select 0)+_fall*(_vel select 0),(_p select 1)+_fall*(_vel select 1),0];
  _d=_p distance _c;
  if (_d<=_r+2.5) then {
   _d=_r/(_d max _r);
   _list set [count _list,[(_c select 0)+_d*((_p select 0)-(_c select 0)),(_c select 1)+_d*((_p select 1)-(_c select 1)),0]];
  };
 } forEach ([1-_s,_c,_r] call FC_HullsNear);
 _p=if (count _list>0) then {_list select (_i mod count _list)} else {[(_c select 0)+5*sin (120*_i),(_c select 1)+5*cos (120*_i),0]};
 _stop=_this call FC_StopBy;
 _shell=createVehicle ["Sh_122_HE",[_p select 0,_p select 1,80],[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_shell];
 if (isNull _shell) exitWith {FC_Error="strike shell"};
 _shell setVelocity [0,0,-245];
 if (count _stop>0) then {FC_Falling set [count FC_Falling,[_shell,_s,_v select 0,_i,_stop select 1,_p]]} else {
  [_s,FC_PowerNames select 2,_p,9,"Sh_122_HE",0.34] call FC_MarkFall;
 };
 [_s,2,_v select 0,_i,_p] call FC_LogRound;
};
// Sixteen area shells walk over an 80 m lane, 18 m wide.
FC_DropRocket = {
 private ["_s","_v","_i","_c","_a","_f","_w","_p","_shell"];
 _s=_this select 0; _v=_this select 1; _i=_v select 4; _c=_v select 2; _a=_v select 9;
 _f=-37.5+5*((_i*7) mod 16); _w=[-6,3,-2,7] select (_i mod 4);
 _p=[(_c select 0)+_f*sin _a+_w*cos _a,(_c select 1)+_f*cos _a-_w*sin _a,0];
 _shell=createVehicle ["Sh_81_HE",[_p select 0,_p select 1,80],[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_shell];
 if (isNull _shell) exitWith {FC_Error="strike shell"};
 _shell setVelocity [0,0,-95];
 [_s,FC_PowerNames select 8,_p,11,"Sh_81_HE",0.12] call FC_MarkFall;
 [_s,8,_v select 0,_i,_p] call FC_LogRound;
};
// Fresh vehicle smoke or a wall on the line of fire breaks the lock.
FC_LockOn = {
 private ["_u","_ux","_uy","_a","_b"];
 _u=_this select 0; _ux=_this select 1; _uy=_this select 2;
 if (diag_tickTime-(_u getVariable ["fcSmokeAt",-100])<12) exitWith {"smoke"};
 _b=aimPos _u; _a=[(_b select 0)+45*_ux,(_b select 1)+45*_uy,(_b select 2)+2.5];
 if (terrainIntersectASL [_a,_b] || {lineIntersects [_a,_b,_u]}) exitWith {"cover"};
 ""
};
// Four missiles out of the caster's own half. Heavy hulls first, two missiles
// per hull at most. Row: [object, side, target, aim, serial, index, until,
// stopper, stopped, marked, start, free]. Free: on its last metres it keeps its
// course into the hull or the ground. Steered on, it turns round behind the aim.
// The middle of the hull. Zero of its model lies two metres up, so modelToWorld
// would send the missile over the roof.
FC_HullAim = {private "_p"; _p=getPosATL _this; [_p select 0,_p select 1,(_p select 2)+1.2]};
FC_FireMissile = {
 private ["_s","_v","_i","_c","_ux","_uy","_d","_u","_best","_pick","_score","_n","_why","_p","_from","_m","_stop","_cp"];
 _s=_this select 0; _v=_this select 1; _i=_v select 4; _c=_v select 2; _cp=FC_Pads select (3*_s);
 _ux=(_cp select 1)-(_c select 0); _uy=(_cp select 2)-(_c select 1); _d=(sqrt (_ux*_ux+_uy*_uy)) max 1; _ux=_ux/_d; _uy=_uy/_d;
 _best=-1; _pick=objNull;
 {
  _u=_x; _n={_x==_u} count (_v select 11); _score=(_u call FC_WorthOf)-60*_n;
  if (_n<2 && _score>_best) then {_best=_score; _pick=_u};
 } forEach ([1-_s,_c,35] call FC_HullsNear);
 _why="empty"; _p=[(_c select 0)+9*sin (90*_i),(_c select 1)+9*cos (90*_i),0.5];
 if (!isNull _pick) then {
  (_v select 11) set [_i,_pick]; _why=[_pick,_ux,_uy] call FC_LockOn; _p=_pick call FC_HullAim;
  if (_why=="smoke") then {_p=[(_p select 0)+11*_uy,(_p select 1)-11*_ux,0.3]};
  if (_why=="cover") then {_p=[(_p select 0)+9.5*_ux,(_p select 1)+9.5*_uy,1]};
 } else {(_v select 11) set [_i,objNull]};
 _from=[(_p select 0)+103*_ux+4*(_i-1.5)*_uy,(_p select 1)+103*_uy-4*(_i-1.5)*_ux,24];
 _stop=_this call FC_StopBy;
 _m=createVehicle ["M_AT10_AT",_from,[],0,"CAN_COLLIDE"]; FC_Helpers set [count FC_Helpers,_m];
 if (isNull _m) exitWith {FC_Error="strike missile"};
 FC_Missiles set [count FC_Missiles,[_m,_s,if (_why=="") then {_pick} else {objNull},_p,_v select 0,_i,diag_tickTime+2.2,if (count _stop>0) then {_stop select 1} else {objNull},count _stop>0,false,_from,false]];
 [_from,[0,0,0.5],1.5,[1.5,5],[0.75,0.75,0.78,0.7]] call FC_Puff;
 [_s,5,_v select 0,_i,_p] call FC_LogRound;
 if (_why!="") then {diag_log format ["IV_FC|PROMO|MISS|side=%1|id=%2|index=%3|why=%4",_s,_v select 0,_i,_why]};
};
FC_MissileFrame = {
 private ["_old","_m","_t","_p","_aim","_dx","_dy","_dz","_h","_d"];
 _old=FC_Missiles; FC_Missiles=[];
 {
  _m=_x select 0;
  if (!isNull _m && {alive _m}) then {
   _t=_x select 2; if (!isNull _t && {alive _t}) then {_x set [3,_t call FC_HullAim]};
   _aim=_x select 3; _p=getPosASL _m;
   _dx=(_aim select 0)-(_p select 0); _dy=(_aim select 1)-(_p select 1); _dz=(getTerrainHeightASL _aim)+(_aim select 2)-(_p select 2);
   _h=(sqrt (_dx*_dx+_dy*_dy)) max 0.01; _d=(sqrt (_h*_h+_dz*_dz)) max 0.01;
   if (_x select 8 && _d<62) then {
    _p=getPosATL _m; deleteVehicle _m; [_p,_x select 7] call FC_Burst;
    [_x select 1,_x select 4,_x select 7,_x select 5,_p] call FC_LogStop;
   } else {
    if (diag_tickTime>=(_x select 6)) then {deleteVehicle _m} else {
     if (!(_x select 11)) then {
      _m setVectorDirAndUp [[_dx/_d,_dy/_d,_dz/_d],[-(_dz/_d)*_dx/_h,-(_dz/_d)*_dy/_h,_h/_d]];
      _m setVelocity [118*_dx/_d,118*_dy/_d,118*_dz/_d];
      if (_d<8) then {_x set [11,true]};
     };
     if (_d<40 && !(_x select 9)) then {_x set [9,true]; [_x select 1,FC_PowerNames select 5,_aim,7,0,0.8,"M_AT10_AT",0.3] call FC_Mark};
     if (diag_frameNo mod 2==0) then {[getPosATL _m,[0,0,0.2],0.8,[0.5,1.8],[0.8,0.8,0.82,0.5]] call FC_Puff};
     FC_Missiles set [count FC_Missiles,_x];
    };
   };
  };
 } forEach _old;
};
FC_FallFrame = {
 private ["_old","_shell","_p"];
 _old=FC_Falling; FC_Falling=[];
 {
  _shell=_x select 0;
  if (!isNull _shell) then {
   _p=getPosATL _shell;
   if ((_p select 2)<50) then {
    deleteVehicle _shell; [_p,_x select 4] call FC_Burst; [_x select 1,_x select 2,_x select 4,_x select 3,_p] call FC_LogStop;
   } else {FC_Falling set [count FC_Falling,_x]};
  };
 } forEach _old;
};
// Every frame, so a launch is never late by a whole tick.
FC_StrikeFrame = {
 private ["_s","_v","_now","_row"];
 _now=diag_tickTime;
 if (count FC_Falling>0) then {call FC_FallFrame};
 if (count FC_Missiles>0) then {call FC_MissileFrame};
 {
  _s=_x; _v=FC_Volley select _s;
  if (count _v>0) then {
   if ((_v select 4)==0 && !(_v select 6)) then {
    if (({(_x select 0)==1-_s && {(_x select 1) distance (_v select 2)<=55}} count FC_Veils)>0) then {
     _v set [6,true]; _v set [3,(_v select 3)+FC_JamDelay];
     [1-_s,_v select 0] call FC_LogJam;
    };
   };
   if (_now>=(_v select 3)) then {
    if ((_v select 4)<(_v select 5)) then {
     _row=FC_StrikeRows select (FC_Choices select _s);
     [_s,_v] call ([FC_DropShell,FC_FireMissile,FC_DropRocket] select (FC_Choices select _s));
     _v set [4,(_v select 4)+1]; FC_InCombat=_now+10;
     _v set [3,_now+(if ((_v select 4)<(_v select 5)) then {_row select 2} else {2.4})];
    } else {
     [_s,_v] call FC_LogDone;
     FC_Volley set [_s,[]];
    };
   };
  };
 } forEach [0,1];
};

// --- counter-play ---------------------------------------------------------
// Everyone of one side inside the danger area: armor pops its smoke, and each
// unit gets a dry lane cell of its own just outside. One flood serves them all. A
// frame plans one unit and a tenth of a second two at most, so a whole company never
// lands on one frame. Whoever stands inside goes first. Returns the number of units
// that will be asked.
// Row: [side, volley, safe places, slots to ask, places taken, slots sent, smoked,
// last order at the alarm]. An order given after the alarm counts more than a dodge.
FC_EvadeStep=0.1; FC_EvadeMost=2;
FC_Evade = {
 private ["_s","_v","_safe","_todo","_rest","_q","_u","_d"];
 _s=_this select 0; _v=_this select 1; _safe=[]; _todo=[]; _rest=[];
 {
  _u=_x call FC_Leader;
  if (_x!=FC_DirectId && {_u call FC_Ready}) then {
   _d=[_v,getPosATL _u] call FC_Danger;
   if (_d>0) then {_todo set [count _todo,_x]} else {if (_d>-4) then {_rest set [count _rest,_x]}};
  };
 } forEach (if (_s==0) then {FC_Friends} else {FC_Commanders-FC_Friends});
 _todo=_todo+_rest;
 if (count _todo==0) exitWith {0};
 _q=(_v select 2) call FC_Footing;
 if (count _q>0) then {
  {
   _q=_x call FC_Point;
   if (([_v,_q] call FC_Danger)<-3 && {_q call FC_Firm}) then {_safe set [count _safe,_q]};
  } forEach ([_q call FC_Cell,170] call FC_Flood);
 };
 // In one go: a frame may take a finished row out of the list at any moment.
 isNil {FC_Evading set [count FC_Evading,[_s,_v,_safe,_todo,[],[],0,FC_Serial]]};
 count _todo
};
FC_EvadeOne = {
 private ["_job","_id","_u","_p","_dir","_best","_pick","_q","_d","_turn","_goals"];
 _job=_this select 0; _id=_this select 1; _u=_id call FC_Leader; _goals=_job select 4;
 if (_id==FC_DirectId || {!(_u call FC_Ready)}) exitWith {};
 _p=getPosATL _u; _dir=_u getVariable ["fcDir",getDir _u]; _best=10000; _pick=[];
 if (_id<16 && {!(_u getVariable ["fcSmoked",false])}) then {_u call FC_DefensiveSmoke; _job set [6,(_job select 6)+1]};
 // A dodge from the other corridor is no order of the commander.
 if ((FC_Tickets select _id)>(_job select 7) && {(FC_Tickets select _id)!=(_u getVariable ["fcDodge",-1])}) exitWith {};
 {
  // The cheap test goes first: most places are further than the best one so far.
  _q=_x; _d=_q distance _p;
  if (_d<_best && {({_x distance _q<13} count _goals)==0}) then {
   // A hull that turns on the spot loses seconds as well.
   _turn=abs ((((((_q select 0)-(_p select 0)) atan2 ((_q select 1)-(_p select 1)))-_dir+540) mod 360)-180);
   if (_id<16) then {_d=_d+0.13*_turn};
   if (_d<_best) then {_best=_d; _pick=_q};
  };
 } forEach (_job select 2);
 if (count _pick==0) exitWith {};
 if ([_id,_pick,false] call FC_RequestOrder) then {
  _u setVariable ["fcDodge",FC_Tickets select _id];
  (_job select 5) set [count (_job select 5),_id]; _goals set [count _goals,_pick]; FC_Dodges set [count FC_Dodges,[_id,diag_tickTime+6]];
  FC_Scattered set [_job select 0,(FC_Scattered select (_job select 0))+1];
 };
};
// Once a frame while somebody still waits. The match loop would be too late: under
// load it needs up to a second for one pass, and the first shell does not wait.
FC_EvadeTick = {
 private ["_now","_sent","_job","_todo","_ids"];
 _now=diag_tickTime; _sent=[];
 {if (_now-_x<FC_EvadeStep) then {_sent set [count _sent,_x]}} forEach FC_EvadeSent;
 if (count _sent>=FC_EvadeMost) exitWith {};
 _job=FC_Evading select 0; _todo=_job select 3;
 [_job,_todo select 0] call FC_EvadeOne; _todo set [0,-1]; _todo=_todo-[-1]; _job set [3,_todo];
 _sent set [count _sent,_now]; FC_EvadeSent=_sent; FC_EvadePeak=FC_EvadePeak max (count _sent);
 if (count _todo>0) exitWith {};
 FC_Evading set [0,-1]; FC_Evading=FC_Evading-[-1]; _ids=_job select 5;
 if (count _ids>0 || (_job select 6)>0) then {
  FC_Counters=FC_Counters+1;
  diag_log format ["IV_FC|PROMO|COUNTER|side=%1|id=%2|units=%3|smoked=%4|slots=%5|t=%6",_job select 0,_job select 1 select 0,count _ids,_job select 6,_ids,diag_tickTime-FC_Start];
 };
};
FC_Dodging = {
 private ["_id"];
 _id=_this;
 // Whoever still waits for a place is dodging as well.
 ({(_x select 0)==_id} count FC_Dodges)>0 || {({_id in (_x select 3)} count FC_Evading)>0}
};
FC_ReactTick = {
 private ["_old","_now","_id","_v"];
 _now=diag_tickTime; _old=FC_Reacts; FC_Reacts=[]; _v=FC_Volley select 0;
 {
  _id=_x select 0;
  if (count _v>0 && {(_v select 0)==_id}) then {
   if (_now<(_x select 1)) then {FC_Reacts set [count FC_Reacts,_x]} else {
    // A veil first: it buys the hulls two and a half seconds.
    if ((FC_Choices select 1)==1 && {({[_v,getPosATL _x] call FC_Danger>-4} count (FC_Forces select 1))>0}) then {[1,0,_v select 2] call FC_Invoke};
    [1,_v] call FC_Evade;
   };
  };
 } forEach _old;
 _old=FC_Dodges; FC_Dodges=[];
 {if (_now<(_x select 1)) then {FC_Dodges set [count FC_Dodges,_x]}} forEach _old;
};

// --- five times a second --------------------------------------------------
// Taken damage off a hull. A hull has one repair source in a tick: two bays, or a
// bay beside the Support Yard, never add up. The yard goes first, it is faster.
FC_Patch = {
 private ["_v","_hp","_new"];
 _v=_this select 0; _hp=_v getVariable ["fcTaken",0];
 if (_hp<=0 || {(_v getVariable ["fcMended",-1])==FC_MendTick}) exitWith {0};
 _new=0 max (_hp-(_this select 1)); _v setVariable ["fcMended",FC_MendTick]; _v setVariable ["fcTaken",_new]; _v setDamage _new;
 _hp-_new
};
FC_BayTick = {
 private ["_dt","_now","_keep","_obj","_s","_gain","_row","_arm","_state","_p"];
 // Publish the list in one write: the frame callback reads it at any moment.
 _dt=_this; _now=diag_tickTime; _keep=[];
 {
  _row=_x; _obj=_row select 0; _s=_row select 1; _state="";
  if (isNull _obj || {!alive _obj} || {(_obj getVariable ["fcHP",0])<=0}) then {_state="destroyed"} else {if (_now>=(_row select 3)) then {_state="expired"}};
  if (_state=="") then {
   _arm=_now>=(_row select 4); if (_arm) then {_row set [4,_now+9]};
   {
    if (_arm) then {_x setVehicleAmmo 1};
    _gain=[_x,0.016*_dt] call FC_Patch;
    if (_gain>0) then {
     _row set [5,(_row select 5)+_gain]; FC_Healed=FC_Healed+_gain;
     if (_arm) then {[_x modelToWorld [0,0,2],[0,0,1],1.2,[1,3],[0.3,0.82,1,0.45]] call FC_Puff};
    };
   } forEach ([_s,_row select 2,35] call FC_HullsNear);
   (FC_Forces select _s) set [count (FC_Forces select _s),_obj]; _keep set [count _keep,_row];
  } else {
   _p=+(_row select 2); _p set [2,1.5];
   if (_state=="destroyed") then {[_p,objNull] call FC_Wreck};
   if (!isNull _obj) then {deleteVehicle _obj};
   [_s,_state,_p,_row select 5] call FC_LogBay;
  };
 } forEach FC_Bays;
 FC_Bays=_keep;
};
FC_Wreck = {
 private ["_p"];
 _p=_this select 0;
 [_p,[0,0,1],0.35,[2,9],[1,0.7,0.3,1]] call FC_Puff;
 [_p,[0,0,2.4],3.5,[2,7,10],[0.06,0.06,0.06,0.8]] call FC_Puff;
 ["iv_hit_rear",4] call FC_Cue;
};
FC_CorridorTick = {
 private ["_now","_old","_row","_u","_a","_f","_w","_k"];
 _now=diag_tickTime; _old=FC_Corridors; FC_Corridors=[];
 {
  _row=_x;
  if (_now<(_row select 6)) then {
   if ((_row select 8)<4 && {_now>=(_row select 7)}) then {
    _k=_row select 8; _f=(_row select 5)*(_k+1)/4; _a=[(_row select 1)+_f*(_row select 3),(_row select 2)+_f*(_row select 4),0];
    ["SmokeShell",_a] call FC_Plume; [_a,[0,0,0.5],7,[5,13,15],[0.86,0.87,0.88,0.7]] call FC_Puff;
    if (_k==0) then {["iv_smoke",4] call FC_Cue};
    _row set [8,_k+1]; _row set [7,_now+1];
   };
   {
    _u=_x; _a=getPosATL _u; _f=((_a select 0)-(_row select 1))*(_row select 3)+((_a select 1)-(_row select 2))*(_row select 4);
    _w=abs (((_a select 0)-(_row select 1))*(_row select 4)-((_a select 1)-(_row select 2))*(_row select 3));
    if (_f>-14 && {_f<(_row select 5)+14} && {_w<16}) then {_u setVariable ["fcHard",_now+0.45]};
   } forEach ([_row select 0,[(_row select 1)+(_row select 5)*(_row select 3)/2,(_row select 2)+(_row select 5)*(_row select 4)/2,0],60] call FC_HullsNear);
   FC_Corridors set [count FC_Corridors,_row];
  };
 } forEach _old;
};
FC_PulseTick = {
 private ["_now","_old","_keep","_p","_a"];
 _now=diag_tickTime; _old=FC_Pulses; FC_Pulses=[];
 {
  if (_now<(_x select 2)) then {
   if (_now>=(_x select 3)) then {
    _x set [3,_now+1.4];
    {if ((_x getVariable ["fcOver",-1])>_now) then {[_x modelToWorld [0,0,2.6],[0,0,2.4],0.7,[0.5,1.6],[0.42,1,0.35,0.8]] call FC_Puff}} forEach FC_HullUnits;
   };
   FC_Pulses set [count FC_Pulses,_x];
  };
 } forEach _old;
 _keep=[];
 {
  if (_now<(_x select 2)) then {
   if (_now>=(_x select 3)) then {
    _x set [3,_now+1.1]; _p=_x select 1; _a=(diag_frameNo*47) mod 360;
    [[(_p select 0)+16*sin _a,(_p select 1)+16*cos _a,1],[0.4,0,0.4],6,[6,15,18],[0.78,0.62,0.36,0.62]] call FC_Puff;
    [[(_p select 0)-24*sin _a,(_p select 1)-24*cos _a,1],[0.4,0,0.4],6,[6,15,18],[0.78,0.62,0.36,0.55]] call FC_Puff;
   };
   _keep set [count _keep,_x];
  };
 } forEach FC_Veils;
 FC_Veils=_keep;
 // The smoke of a pending strike glows until its first round.
 {
  if (count _x>0 && {(_x select 4)==0}) then {[[_x select 2 select 0,_x select 2 select 1,0.6],[0,0,5],1.3,[1.4,4.5],if ((_x select 1)==5) then {[1,0.5,0.08,0.75]} else {[1,0.1,0.05,0.75]}] call FC_Puff};
 } forEach FC_Volley;
};
FC_PromoTick = {
 private ["_cool"];
 _this call FC_BayTick; call FC_CorridorTick; call FC_PulseTick; call FC_ReactTick;
 _cool=FC_PowerAt select 0;
 {if ((_cool select _x)>0 && {diag_tickTime>=(_cool select _x)}) then {_cool set [_x,0]; ["iv_ready",2] call FC_Cue}} forEach [0,1,2];
};

// --- the enemy commander --------------------------------------------------
// Where a power pays off for side 1, or [] to wait. He only aims at what one of
// his own units could have seen, and never on top of his own troops.
// [radius that counts, least worth, hulls only, distance to his own troops].
FC_Cluster = {
 private ["_reach","_floor","_hulls","_gap","_own","_foes","_best","_pick","_p","_sum","_n","_u"];
 _reach=_this select 0; _floor=_this select 1; _hulls=_this select 2; _gap=_this select 3; _own=FC_Forces select 1; _best=0; _pick=[]; _foes=[];
 {if (_x call FC_Ready && {!(_x getVariable ["fcBuilding",false])} && {!_hulls || {!(_x isKindOf "Man")}}) then {_foes set [count _foes,_x]}} forEach (FC_Forces select 0);
 {
  _u=_x; _p=getPosATL _u; _sum=0; _n=0;
  {if (_x distance _p<=_reach) then {_sum=_sum+(_x call FC_WorthOf); _n=_n+1}} forEach _foes;
  if (_sum>=_floor && _sum>_best && {({_x distance _p<_gap} count _own)==0} && {({_x distance _p<170} count _own)>0}) then {_best=_sum; _pick=_p};
 } forEach _foes;
 _pick
};
FC_AimPoint = {
 private ["_id","_own","_best","_pick","_u","_n","_p","_d","_q","_hurt"];
 _id=_this; _pick=[]; _best=0; _own=[]; {if (_x call FC_Ready && {(_x getVariable ["fcSide",-1])==1}) then {_own set [count _own,_x]}} forEach FC_HullUnits;
 if (_id==0) exitWith {
  {_u=_x; _n={_x distance _u<60 && {_x getVariable ["fcAiming",false]}} count _own; if (_n>_best) then {_best=_n; _pick=getPosATL _u}} forEach _own;
  if (_best<(2 min count _own)) then {[]} else {_pick}
 };
 if (_id==1) exitWith {
  if (!([1,4] call FC_Capacity)) exitWith {[]};
  {if ((_x select 3 select 0)==1 && {!(_x select 3 select 3)}) exitWith {_pick=_x select 1}} forEach FC_Sectors;
  if (count _pick==0 && {([1,1] call FC_Producer)>=0}) then {_p=FC_Pads select 4; _pick=[_p select 1,_p select 2,0]};
  _pick
 };
 if (_id==2) exitWith {[13,45,false,35] call FC_Cluster};
 if (_id==4) exitWith {
  if ((FC_Supply select 1)>32) exitWith {[]};
  {if ((_x select 3 select 0)==0 || (_x select 3 select 3)) exitWith {_pick=_x select 1}} forEach FC_Sectors;
  _pick
 };
 if (_id==5) exitWith {[34,27,true,43] call FC_Cluster};
 if (_id==6) exitWith {
  // For every hurt hull fall back toward his command post until the ground is
  // quiet. Badly hurt and close to quiet ground wins.
  _p=FC_Pads select 3;
  {
   _u=getPosATL _x; _hurt=_x getVariable ["fcTaken",0]; _d=(_u distance [_p select 1,_p select 2,0]) max 1;
   if (_hurt>0.15) then {
    {
     _q=[(_u select 0)+_x*((_p select 1)-(_u select 0))/_d,(_u select 1)+_x*((_p select 2)-(_u select 1))/_d,0]; _n=_hurt-0.006*_x+1;
     if (({_x distance _q<98} count (FC_Forces select 0))==0 && {({_x distance _q<62} count (FC_Forces select 1))>0}) exitWith {if (_n>_best) then {_best=_n; _pick=_q}};
    } forEach [0,20,40,60,80,100,120,140];
   };
  } forEach _own;
  _pick
 };
 if (_id==7) exitWith {
  _best=125;
  {
   _u=_x;
   if (({_x distance _u<40} count _own)>1) then {
    {if (_x call FC_Ready) then {_d=_x distance _u; if (_d<_best && _d>35) then {_best=_d; _pick=getPosATL _x}}} forEach (FC_Forces select 0);
   };
  } forEach _own;
  _pick
 };
 if (_id==8) exitWith {[24,54,false,33] call FC_Cluster};
 []
};
// How long he may go without buying a unit: 90 s for a strike that is his and
// ready, 40 s for a lesser power, 0 when he can already pay.
FC_SavesPower = {
 private ["_out"];
 _out=0;
 {if ((FC_Owned select 1 select _x)==1 && {diag_tickTime>=(FC_PowerAt select 1 select _x)} && {(FC_RP select 1)<(FC_PowerCost select ([1,_x] call FC_PowerOf))+(if (_x==2) then {0} else {[150,90,40] select FC_Level})}) exitWith {_out=if (_x==2) then {90} else {40}}} forEach [2,1,0];
 _out
};
// Hurt hulls park in the ring around a new bay, never against it, and stay out
// of the plan for a while.
FC_Mend = {
 private ["_bay","_id","_u","_q","_d","_best","_pick","_ring"];
 if (count FC_Bays==0) exitWith {};
 _bay=FC_Bays select (count FC_Bays-1) select 2; _ring=[];
 {_q=_x call FC_Point; _d=_q distance _bay; if (_d>16 && _d<31 && {_q call FC_Firm}) then {_ring set [count _ring,_q]}} forEach ([_bay call FC_Cell,48] call FC_Flood);
 {
  _id=_x; _u=_id call FC_Leader;
  if (_id<16 && {_u call FC_Ready} && {(_u getVariable ["fcTaken",0])>0.15} && {_u distance _bay<170}) then {
   _best=10000; _pick=[];
   {_d=_u distance _x; if (_d<_best) then {_best=_d; _pick=_x}} forEach _ring;
   if (count _pick>0 && {[_id,_pick,false] call FC_RequestOrder}) then {FC_Dodges set [count FC_Dodges,[_id,diag_tickTime+20]]};
  };
 } forEach (FC_Commanders-FC_Friends);
};
// Once a second. Points are spent at once. The strike comes first, then the
// cheap power, then the reinforcement. The lesser two keep a reserve for the
// factory and a pause that shrinks with the difficulty.
FC_General = {
 private ["_t","_n","_id","_p","_reserve","_ready","_saves"];
 _t=_this; _saves=false;
 if (_t<FC_GeneralAt) exitWith {};
 FC_GeneralAt=_t+1;
 {if ([1,_x] call FC_Unlock) exitWith {}} forEach [0,1,2];
 if (_t<FC_NextPower) exitWith {};
 _reserve=if (_t<FC_AlarmUntil) then {0} else {[150,90,40] select FC_Level};
 {
  _n=_x; _id=[1,_n] call FC_PowerOf;
  _ready=(FC_Owned select 1 select _n)==1 && {diag_tickTime>=(FC_PowerAt select 1 select _n)};
  // A strike that only waits for money goes before the reinforcement.
  if (_n==2 && _ready) then {_saves=(FC_RP select 1)<(FC_PowerCost select _id)};
  if (_ready && {_n!=1 || !_saves} && {(FC_RP select 1)>=(FC_PowerCost select _id)+(if (_n==2) then {0} else {_reserve})}) then {
   _p=_id call FC_AimPoint;
   if (count _p>0 && {([1,_n,_p] call FC_Invoke)==""}) exitWith {if (_id==6) then {call FC_Mend}; FC_NextPower=_t+([40,24,12] select FC_Level); FC_GeneralAt=_t+1.5};
  };
  if (_t<FC_NextPower) exitWith {};
 } forEach [2,0,1];
};
