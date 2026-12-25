// Each numbered phase has one entry and one exit. Only a live, uncontested
// relay can finish the three-second demolition countdown. The last row of a
// chapter is the phase that breaks the enemy post.
FC_Tasks=[
 ["West road / Kill scout north of Anvil","[B] Factory then [F6] Drum Team","Hold B / [L] Raider relay"],
 ["Hold A + C / Repel Jackal west","[N] Support Yard / Push B","Hold A + C + B / [L] SRF post"],
 ["[H] Mortar north plug at 508,592","Send two hulls north through breach","[K] Lance at 677,657 / B + [L]"],
 ["Cover the detour to 508,432","[F8] Apex / Hit Siege Track","Barrage clear / [L] Citadel"],
 ["[H] Mortar Switchgate at 508,592","Push through / Kill the rail armor","Hold B / [L] Rail depot relay"],
 ["[L] Drop the center Lockgate","Send two hulls south by 408,432","[K] Lance at 802,512 / Hold C + [L]"],
 ["Hold B / Break both raids","[N] Support Yard / [F8] Apex","[L] Drop the span / Hold B + [L]"],
 ["[H] Mortar Bastion gate at 508,412","Kill Siege Track + Ridge Hunter","Hold B through the barrage","Hold B / [L] Grand Citadel"]
];
FC_LastPhase=count (FC_Tasks select (FC_MapId-1));
FC_PhaseIn = {
 FC_Stage=_this;
 FC_Objective=format ["%1 / %2",FC_Stage,FC_Tasks select (FC_MapId-1) select (FC_Stage-1)];
 diag_log format ["IV_FC|CH%1|PHASE|id=%2",FC_MapId,FC_Stage];
};
FC_Holds = {
 private ["_s"];
 _s=FC_Sectors select _this select 3;
 (_s select 0)==0 && {!(_s select 3)}
};
FC_Pumps = {(0 call FC_Holds) && {2 call FC_Holds}};
FC_Link = {
 if (FC_MapId==4) exitWith {FC_Duel && FC_RollShots==12};
 if (FC_MapId==6) exitWith {2 call FC_Holds};
 if (FC_MapId==7 && {!(0 in FC_Changed)}) exitWith {false};
 if (FC_MapId==2 && {!(call FC_Pumps)}) exitWith {false};
 1 call FC_Holds
};
// In two chapters the same key first drops the center span.
FC_SpanDue = {
 !(0 in FC_Changed) && {(FC_MapId==6 && FC_Stage==1) || (FC_MapId==7 && FC_Stage==3)}
};
FC_Signal = {
 if (call FC_SpanDue) exitWith {
  0 call FC_Detonate; "iv_m6_radio" call FC_Accent;
  diag_log format ["IV_FC|CH%1|SPAN|dropped",FC_MapId];
 };
 if (FC_Stage!=FC_LastPhase || FC_Charge>=0 || {!(call FC_Link)} || {!(FC_Raider call FC_Ready)}) exitWith {};
 FC_Charge=diag_tickTime+3; FC_Objective="Charges armed / Hold the link";
 "iv_m6_radio" call FC_Accent;
 diag_log format ["IV_FC|CH%1|CHARGE|armed",FC_MapId];
};
FC_BreakPost = {
 private ["_p"];
 if (!(call FC_Link)) exitWith {
  FC_Charge=-1; FC_Relay=false; FC_Objective=FC_Tasks select (FC_MapId-1) select (FC_LastPhase-1);
 };
 if (!FC_Relay) then {FC_Relay=true; "iv_m6_sector" call FC_Accent};
 if (FC_Charge>=0 && diag_tickTime>=FC_Charge && {FC_Raider call FC_Ready}) then {
  _p=getPosATL FC_Raider;
  [_p,[0,0,6],2,[4,13,22],[0.2,0.17,0.15,1]] call FC_Puff;
  ["iv_hit_rear",5] call FC_Cue;
  FC_Raider setVariable ["fcHP",0]; FC_Raider setDamage 1;
 };
 if (!(FC_Raider call FC_Ready)) then {
  FC_VP set [1,0]; FC_Complete=true; FC_Stage=FC_LastPhase+1;
  diag_log format ["IV_FC|CH%1|CP|destroyed",FC_MapId];
 };
};
FC_FieldHull = {
 private ["_id","_v"];
 _id=[_this select 0,_this select 1,_this select 2] call FC_Spawn;
 if (_id<0) exitWith {FC_Error="campaign deployment"; objNull};
 _v=FC_HullUnits select _id; _v setDir (_this select 3); _v setVariable ["fcDir",_this select 3];
 diag_log format ["IV_FC|FIELD|slot=%1|class=%2|crew=%3",_id,typeOf _v,_v getVariable ["fcCall","Hostile"]];
 _v
};
// Fixed infrastructure is already paid for. Use the same producer, repair,
// construction and teardown paths as a player-built site.
FC_BaseGrant = {
 private ["_side","_tier","_idx"];
 _side=_this select 0; _tier=_this select 1; _idx=_side*3+_tier;
 if (!([_side,_idx,_tier] call FC_BeginSite)) exitWith {FC_Error="base grant"};
 0 call FC_BuildTick; uiSleep 0.05;
};
// A company hull. With a fourth item it starts short of its place and rolls
// there in front of the camera, on a real order.
FC_Muster = {
 private ["_v"];
 _v=[0,_this select 0,_this select 1,_this select 2] call FC_FieldHull; uiSleep 0.05;
 if (count _this>3 && !isNull _v) then {FC_Rolls set [count FC_Rolls,[FC_HullUnits find _v,_this select 3]]};
 _v
};
FC_Hostile = {
 private ["_v"];
 _v=[1,_this select 0,_this select 1,_this select 2] call FC_FieldHull; uiSleep 0.05;
 FC_Foes set [count FC_Foes,_v]; _v
};
FC_FoesDown = {count FC_Inbound==0 && {({alive _x} count FC_Foes)==0}};
// Raiders come in one by one, each on the first free cell of the east ramp.
FC_RaidIn = {
 private ["_spot","_v"];
 if (count FC_Inbound==0) exitWith {};
 _spot=[];
 {if (count _spot==0 && {_x call FC_ClearExit}) then {_spot=_x}} forEach [[677,497,0],[677,527,0],[677,477,0],[677,547,0]];
 if (count _spot==0) exitWith {};
 _v=[1,FC_Inbound select 0,_spot,270] call FC_FieldHull;
 FC_Inbound set [0,-1]; FC_Inbound=FC_Inbound-[-1]; FC_Foes set [count FC_Foes,_v];
 [FC_HullUnits find _v,FC_Rally select 1,false] call FC_RequestOrder;
};
FC_Chapter = {
 FC_Raider=FC_Sites select 3 select 3;
 FC_Charge=-1; FC_Relay=false; FC_LanceOnPost=false; FC_Crossed=[]; FC_Duel=false;
 FC_DeployedHeavy=false; FC_Raid=0; FC_March=false; FC_Pincer=false; FC_SealAt=-1;
 FC_Foes=[]; FC_Inbound=[]; FC_RaidAt=0; FC_YardReady=false; FC_Grants=0;
 // Shells called near these points land on them.
 FC_PlugAt=if (FC_Twist=="Breach" && FC_MapId>=3) then {+(FC_GatesDynamic select 0 select 0)} else {[]};
 FC_LanceAt=if (FC_MapId==3) then {[677,657,0]} else {if (FC_MapId==6) then {[802,512,0]} else {[]}};
 if (FC_MapId==1) then {
  [5,[407,407,0],0,[407,447,0]] call FC_Muster;
  [4,[407,387,0],0,[407,427,0]] call FC_Muster;
  FC_Scout=[1,3,[407,567,0],0] call FC_FieldHull;
 };
 if (FC_MapId>=2) then {[0,1] call FC_BaseGrant};
 if (FC_MapId>=3 && FC_MapId!=7) then {[0,2] call FC_BaseGrant};
 if (FC_MapId>=3) then {[0,0] call FC_Pick};
 if (FC_MapId==2) then {
  [5,[407,477,0],0,[407,517,0]] call FC_Muster;
  [4,FC_Rally select 0,90] call FC_Muster;
  [4,FC_Rally select 2,90] call FC_Muster;
  [3,[467,517,0],90] call FC_Muster;
  FC_Scout=[1,3,[407,547,0],0] call FC_FieldHull;
  FC_ProofTarget=FC_Scout;
 };
 if (FC_MapId==3) then {
  [5,[507,487,0],0,[507,527,0]] call FC_Muster;
  [4,[507,467,0],0,[507,507,0]] call FC_Muster;
  [3,[507,447,0],0,[507,477,0]] call FC_Muster;
  FC_Siege=[1,7,[677,657,0],270] call FC_FieldHull; uiSleep 0.05;
  FC_ProofTarget=FC_Siege;
 };
 if (FC_MapId==4) then {
  [1,1] call FC_BaseGrant; [1,2] call FC_BaseGrant; [1,1] call FC_Pick;
  [5,[407,537,0],180,[407,497,0]] call FC_Muster;
 };
 if (FC_MapId==5) then {
  [5,[507,677,0],180,[507,637,0]] call FC_Muster;
  [4,[487,687,0],180,[487,647,0]] call FC_Muster;
  [6,[527,687,0],180,[527,647,0]] call FC_Muster;
  [3,[547,657,0],180] call FC_Muster;
  [4,[507,527,0],0] call FC_Hostile; [6,[537,537,0],0] call FC_Hostile;
 };
 if (FC_MapId==6) then {
  [5,[507,527,0],180,[507,487,0]] call FC_Muster;
  [4,[487,537,0],180,[487,497,0]] call FC_Muster;
  [6,[527,537,0],180,[527,497,0]] call FC_Muster;
  [4,[507,367,0],0] call FC_Hostile; [3,[527,357,0],0] call FC_Hostile;
 };
 if (FC_MapId==7) then {
  [5,[487,487,0],90,[527,487,0]] call FC_Muster;
  [4,[487,527,0],90,[527,527,0]] call FC_Muster;
  [6,[497,507,0],90] call FC_Muster;
  [4,[507,517,0],90] call FC_Muster;
 };
 if (FC_MapId==8) then {
  [1,1] call FC_BaseGrant; [1,2] call FC_BaseGrant; [1,1] call FC_Pick;
  // The Salt Reef lends the citadel one missile carrier. Copy the roster
  // first: the catalog itself is shared by every match.
  private ["_rows"];
  _rows=+(FC_Products select 1); _rows set [6,+(FC_Catalog select 1 select 7)]; FC_Products set [1,_rows];
  [7,[507,337,0],0,[507,377,0]] call FC_Muster;
  [5,[527,327,0],0,[507,357,0]] call FC_Muster;
  [5,[477,347,0],0] call FC_Muster;
  [4,[537,347,0],0] call FC_Muster;
  [6,[457,337,0],0] call FC_Muster;
  [7,[507,487,0],180] call FC_Hostile;
  ([6,[537,437,0],225] call FC_Hostile) setObjectTexture [0,FC_Paints select 1];
 };
 if (FC_Error!="") exitWith {};
 if (count FC_Rolls==0) exitWith {FC_Error="company"};
 FC_Staging=+(FC_Rolls select 0 select 1);
 1 call FC_PhaseIn;
};
FC_LogCross = {
 diag_log format ["IV_FC|CROSS|id=%1|mask=%2|pos=%3",_this select 0,FC_GateMask,_this select 1];
};
FC_CheckCross = {
 private ["_h","_p"];
 if (!(0 in FC_Changed) || FC_Stage>=3) exitWith {};
 // The Lockgate is gone, so a hull on the south bank came over another lock.
 if (FC_MapId==6) exitWith {
  {
   _h=FC_HullUnits select _x;
   if (!isNull _h && {alive _h} && {!(_h in FC_Crossed)}) then {
    _p=getPosATL _h;
    if ((_p select 1)<412) then {FC_Crossed set [count FC_Crossed,_h]; [_x,_p] call FC_LogCross};
   };
  } forEach [0,1,2,3,4,5,6,7];
 };
 {
  _h=FC_HullUnits select _x;
  if (!isNull _h && {alive _h} && {!(_h in FC_Crossed)}) then {
   _p=getPosATL _h;
   if (_p distance FC_CrossPoint<5) then {
    FC_Crossed set [count FC_Crossed,_h];
    [_x,_p] call FC_LogCross;
   };
  };
 } forEach [0,1,2,3,4,5,6,7];
};
FC_DeployHeavy = {
 private ["_v"];
 if (([0,3] call FC_Producer)<0 || {!([0,7] call FC_Capacity)}) exitWith {};
 if (!([507,507,0] call FC_ClearExit) || {!([507,557,0] call FC_ClearExit)}) exitWith {
  FC_Notice="Clear B for Apex"; FC_NoticeEnd=diag_tickTime+3;
 };
 _v=[0,7,[507,507,0],0] call FC_FieldHull;
 FC_Siege=[1,7,[507,557,0],0] call FC_FieldHull;
 FC_ProofTarget=FC_Siege; FC_DeployedHeavy=true;
 if (!([1,3,[507,497,0]] call FC_CallIn)) then {FC_Error="barrage"};
};
FC_AdvanceChapter = {
 if (FC_MapId==1) exitWith {
  if (FC_Stage==1 && {!alive FC_Scout}) then {2 call FC_PhaseIn};
  if (FC_Stage==2 && FC_Trained>0 && FC_Built>0) then {3 call FC_PhaseIn};
 };
 if (FC_MapId==2) exitWith {
  if (FC_Stage==1 && FC_Raid==2 && {call FC_Pumps}) then {2 call FC_PhaseIn};
  if (FC_Stage==2 && FC_YardReady && {1 call FC_Holds} && {call FC_Pumps}) then {3 call FC_PhaseIn};
 };
 if (FC_MapId==3) exitWith {
  if (FC_Stage==1 && FC_GateMask mod 2==1 && FC_Impacts>0) then {2 call FC_PhaseIn};
  if (FC_Stage==2 && count FC_Crossed>=2 && FC_Pincer) then {3 call FC_PhaseIn};
 };
 if (FC_MapId==5) exitWith {
  if (FC_Stage==1 && FC_GateMask mod 2==1 && FC_Impacts>0) then {2 call FC_PhaseIn; 0 call FC_CinemaBeat};
  if (FC_Stage==2 && {call FC_FoesDown}) then {3 call FC_PhaseIn};
 };
 if (FC_MapId==6) exitWith {
  if (FC_Stage==1 && 0 in FC_Changed) then {2 call FC_PhaseIn; 0 call FC_CinemaBeat};
  if (FC_Stage==2 && ({alive _x && {((getPosATL _x) select 1)<412}} count FC_Crossed)>=2) then {3 call FC_PhaseIn};
 };
 if (FC_MapId==7) exitWith {
  if (FC_Stage==1 && FC_Raid==4 && {1 call FC_Holds}) then {
   2 call FC_PhaseIn; FC_RP set [0,(FC_RP select 0)+900]; FC_Grants=FC_Grants+1;
   FC_Notice="Convoy in   /   +900 RP"; FC_NoticeEnd=diag_tickTime+4;
   diag_log format ["IV_FC|CH7|SUPPLY|rp=%1",floor (FC_RP select 0)];
  };
  if (FC_Stage==2 && FC_YardReady && {({alive _x && {(_x getVariable ["fcUnit",""])=="Apex Heavy"}} count (FC_Forces select 0))>0}) then {3 call FC_PhaseIn};
 };
 if (FC_MapId==8) exitWith {
  if (FC_Stage==1 && FC_GateMask mod 2==1 && FC_Impacts>0) then {2 call FC_PhaseIn; 0 call FC_CinemaBeat};
  if (FC_Stage==2 && {call FC_FoesDown}) then {
   3 call FC_PhaseIn;
   if ([1,3,[507,497,0]] call FC_CallIn) then {1 call FC_CinemaBeat} else {FC_Error="barrage"};
  };
  if (FC_Stage==3 && FC_RollShots==12 && {1 call FC_Holds}) then {4 call FC_PhaseIn};
 };
 if (FC_Stage==1 && FC_GateMask mod 2==1 && FC_Reissued>0 && count FC_Crossed>0) then {2 call FC_PhaseIn};
 if (FC_Stage==2 && FC_DeployedHeavy && FC_Duel && FC_RollShots==12 && {!alive FC_Siege}) then {3 call FC_PhaseIn};
};
FC_CampaignTick = {
 private ["_t"];
 _t=diag_tickTime-FC_Start;
 if (FC_MapId==2) then {
  if (!FC_March) then {
   FC_March=true; [8,if (FC_Proof) then {[407,567,0]} else {FC_Rally select 0},false] call FC_RequestOrder;
  };
  if (FC_Raid==0 && {!alive FC_Scout} && {[407,567,0] call FC_ClearExit}) then {
   FC_Raid=1; FC_Scout=[1,7,[407,567,0],0] call FC_FieldHull; FC_ProofTarget=FC_Scout;
   if (!FC_Proof) then {[(FC_HullUnits find FC_Scout),FC_Rally select 2,false] call FC_RequestOrder};
  };
  if (FC_Raid==1 && {!alive FC_Scout}) then {FC_Raid=2};
  FC_YardReady=([0,2] call FC_Producer)==2;
 };
 if (FC_MapId==3 && FC_Stage==2 && count FC_Crossed>=2) then {
  FC_Pincer=({alive _x && {((getPosATL _x) select 1)>613}} count FC_Crossed)>=2;
 };
 if (FC_MapId==4 && FC_Stage==1) then {
  if (!FC_March) then {
   FC_March=true; [0,[407,367,0],false] call FC_RequestOrder; FC_SealAt=_t+1.6;
  };
  if (_t>=FC_SealAt && !(0 in FC_Changed)) then {0 call FC_Detonate};
 };
 if (FC_MapId==6 && !FC_March && _t>6) then {
  FC_March=true; {[_x,FC_Rally select 1,false] call FC_RequestOrder} forEach [8,9];
 };
 if (FC_MapId==7) then {
  FC_YardReady=([0,2] call FC_Producer)==2;
  if (FC_Raid==0 && _t>4) then {FC_Raid=1; FC_Inbound=[3,4]};
  if (FC_Raid==1 && {call FC_FoesDown}) then {FC_Raid=2; FC_RaidAt=_t+3};
  if (FC_Raid==2 && _t>=FC_RaidAt) then {FC_Raid=3; FC_Inbound=[4,4]; 0 call FC_CinemaBeat};
  if (FC_Raid==3 && {call FC_FoesDown}) then {FC_Raid=4};
  call FC_RaidIn;
 };
 call FC_AdvanceChapter; call FC_TurnTick;
 if (FC_Stage!=FC_LastPhase) exitWith {};
 if (FC_MapId in [3,6] && !FC_LanceOnPost) exitWith {};
 call FC_BreakPost;
};
