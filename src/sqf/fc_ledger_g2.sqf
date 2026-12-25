FC_Ranks=["GREEN","VETERAN","ACE"];
FC_ResetLedger = {
 FC_UsedCalls=[]; FC_Reserve=+ (FC_OpeningBook select 0); FC_Book=+FC_OpeningBook;
 FC_Top="No armor deployed"; FC_TopXP=-1; FC_EnemyKills=0; FC_Fallen=0; FC_DirectKills=0; FC_Earned=0;
};
FC_CrewText = {
 format ["%1  %2  %3 XP",_this getVariable ["fcCall","Reserve"],FC_Ranks select (_this getVariable ["fcRank",0]),_this getVariable ["fcXP",0]]
};
FC_Enroll = {
 private ["_v","_id","_call","_row","_rank","_xp"];
 _v=_this select 0; _id=_this select 1;
 _call=format ["%1 1-%2",["Anvil","Spear","Ridge","Forge","Torch","Slate","Pike","Drum"] select _id,_id+1];
 _row=[_call,0,0,0];
 if (FC_Campaign && {count FC_Reserve>0}) then {
  _row=FC_Reserve select 0; FC_Reserve set [0,-1]; FC_Reserve=FC_Reserve-[-1];
 } else {
  if (FC_Campaign && {_call in FC_UsedCalls}) then {_call=format ["Steel %1-%2",FC_MapId,FC_NextActor]; _row set [0,_call]};
 };
 FC_UsedCalls set [count FC_UsedCalls,_row select 0];
 _rank=_row select 1; _xp=_row select 2;
 _v setVariable ["fcCall",_row select 0]; _v setVariable ["fcXP",_xp]; _v setVariable ["fcRank",_rank];
 _v setVariable ["fcKills",_row select 3];
 _v setVariable ["fcBaseReload",_v getVariable "fcReload"];
 _v setVariable ["fcBaseArmor",_v getVariable "fcArmor"];
 _v setVariable ["fcReload",(_v getVariable "fcBaseReload")*([1,0.90,0.82] select _rank)];
 _v setVariable ["fcArmor",(_v getVariable "fcBaseArmor")*([1,1,0.90] select _rank)];
 if (_xp>FC_TopXP) then {FC_TopXP=_xp; FC_Top=_v call FC_CrewText};
};
FC_RankFor = {if (_this>=5) then {2} else {if (_this>=2) then {1} else {0}}};
FC_Credit = {
 private ["_dead","_src","_hero","_xp","_rank"];
 _dead=_this select 0; _src=_this select 1; _hero=_this select 2;
 if ((_dead getVariable ["fcSide",-1])!=1) exitWith {};
 FC_EnemyKills=FC_EnemyKills+1;
 if (_hero) then {FC_DirectKills=FC_DirectKills+1};
 if (isNull _src || {(_src getVariable ["fcRole",4])>=2}) exitWith {};
 _src setVariable ["fcKills",(_src getVariable ["fcKills",0])+1];
 _xp=(_src getVariable ["fcXP",0])+(if (_hero || {FC_Campaign && FC_MapId==1 && {_dead==FC_Scout}}) then {2} else {1});
 _src setVariable ["fcXP",_xp]; _rank=_xp call FC_RankFor;
 if (_rank>(_src getVariable ["fcRank",0])) then {
  _src setVariable ["fcRank",_rank];
  _src setVariable ["fcReload",(_src getVariable "fcBaseReload")*([1,0.90,0.82] select _rank)];
  _src setVariable ["fcArmor",(_src getVariable "fcBaseArmor")*([1,1,0.90] select _rank)];
  FC_Notice=_src call FC_CrewText; FC_NoticeEnd=diag_tickTime+3;
  diag_log format ["IV_FC|LEDGER|RANKUP|crew=%1|rank=%2|xp=%3",_src getVariable "fcCall",FC_Ranks select _rank,_xp];
 };
 if (_xp>FC_TopXP) then {FC_TopXP=_xp; FC_Top=_src call FC_CrewText};
};

// Immutable chapter entry snapshot. Arrays in a profile are shared by reference.
// Rows are [callsign,rank,xp,kills], ordered by surviving armor slot.
// A book is [rows, chapters won, unlocks, one flag per chapter].
FC_Names=["Salt Line Break","Derrick Holdout","Quay Pincer","Iron Spearhead","Switchyard Breach","Lockgate Squeeze","Signal Hold","Crown Finale","Campaign complete"];
FC_LastChapter=8;
FC_BlankBook = {[[],0,[],[0,0,0,0,0,0,0,0]]};
// Books of older releases end at chapter four. Keep every crew, point and unlock and
// add the new chapters as open. The argument itself is never changed.
FC_UpgradeBook = {
 private ["_book","_done","_old"];
 _book=+_this; _done=+(_book select 3); _old=count _done;
 if (_old>=FC_LastChapter) exitWith {_book};
 while {count _done<FC_LastChapter} do {_done set [count _done,0]};
 _book set [3,_done];
 diag_log format ["IV_FC|LEDGER|UPGRADE|from=%1|to=%2|cp=%3|crews=%4",_old,count _done,_book select 1,count (_book select 0)];
 _book
};
FC_Unlocks = {if (_this>=2) then {["Close Lance","Pallet Burst"]} else {[]}};
FC_WriteBook = {
 // A recorded proof has a book of its own in memory. The profile stays shut.
 if (FC_Proof) exitWith {FC_ProofBook=+_this};
 profileNamespace setVariable ["IV_Campaign_V7",+_this];
 saveProfileNamespace;
};
FC_ReadBook = {
 if (FC_Proof) exitWith {+FC_ProofBook};
 (profileNamespace getVariable ["IV_Campaign_V7",call FC_BlankBook]) call FC_UpgradeBook
};
FC_PrepareBook = {
 FC_Book=call FC_ReadBook;
 FC_OpeningBook=FC_Book;
 if (FC_Campaign) then {
  FC_Choices=[0,if (FC_MapId<=2) then {1} else {2},1,if (FC_MapId==2) then {1} else {2}];
 };
};
FC_BookTop = {
 private ["_xp","_best"];
 _xp=-1; _best="Reserve";
 {if ((_x select 2)>_xp) then {_xp=_x select 2; _best=format ["%1 %2 %3 XP",_x select 0,FC_Ranks select (_x select 1),_xp]}} forEach (_this select 0);
 _best
};
FC_LoadBook = {
 if (FC_MapId==1) then {
  FC_OpeningBook=call FC_BlankBook;
  if (FC_Rebuild) then {FC_OpeningBook call FC_WriteBook};
 };
 FC_Book=FC_OpeningBook;
 diag_log format ["IV_FC|LEDGER|LOAD|chapter=%1|cp=%2|crews=%3|top=%4",FC_MapId,FC_Book select 1,count (FC_Book select 0),FC_Book call FC_BookTop];
};
FC_SaveBook = {
 private ["_rows","_h","_done","_cp"];
 if (!FC_Campaign || !FC_Won || !FC_Complete || (FC_Book select 1)!=FC_MapId-1) exitWith {};
 _rows=[];
 {
  _h=FC_HullUnits select _x;
  if (_h call FC_Ready) then {
   _rows set [count _rows,[_h getVariable "fcCall",_h getVariable "fcRank",_h getVariable "fcXP",_h getVariable "fcKills"]];
  };
 } forEach [0,1,2,3,4,5,6,7];
 _rows=_rows+FC_Reserve;
 _done=+(FC_Book select 3); _done set [FC_MapId-1,1]; _cp=(FC_Book select 1)+1;
 [_rows,_cp,_cp call FC_Unlocks,_done] call FC_WriteBook;
 FC_Book=call FC_ReadBook;
 diag_log format ["IV_FC|LEDGER|SAVE|chapter=%1|cp=%2|completed=%3|top=%4",FC_MapId,FC_Book select 1,FC_Book select 3,FC_Book call FC_BookTop];
};
// Siege medals keep a key of their own, one [medal, best wave] per map. The
// company book is untouched, so older releases still read it, and a new campaign
// does not cost a medal. Anything that is not eight such rows counts as empty.
FC_BlankSiege = {[[0,0],[0,0],[0,0],[0,0],[0,0],[0,0],[0,0],[0,0]]};
FC_CheckSiege = {
 private ["_book","_ok"];
 _book=_this select 0; _ok=typeName _book=="ARRAY";
 if (_ok) then {_ok=count _book==8};
 if (_ok) then {{if (typeName _x!="ARRAY") then {_ok=false} else {if (count _x!=2) then {_ok=false} else {if (typeName (_x select 0)!="SCALAR" || {typeName (_x select 1)!="SCALAR"}) then {_ok=false} else {if (!((_x select 0) in [0,1,2,3])) then {_ok=false}}}}} forEach _book};
 if (_ok) then {+_book} else {call FC_BlankSiege}
};
FC_ProofSiege=call FC_BlankSiege;
FC_ReadSiege = {
 if (FC_Proof) exitWith {+FC_ProofSiege};
 [profileNamespace getVariable ["IV_Siege_V14",[]]] call FC_CheckSiege
};
FC_WriteSiege = {
 if (FC_Proof) exitWith {FC_ProofSiege=+_this};
 profileNamespace setVariable ["IV_Siege_V14",+_this];
 saveProfileNamespace;
};
// [map, medal, wave]. A worse run never takes anything away. Returns the row.
FC_SaveMedal = {
 private ["_book","_row","_new"];
 _book=call FC_ReadSiege; _row=_book select ((_this select 0)-1);
 _new=[(_row select 0) max (_this select 1),(_row select 1) max (_this select 2)];
 if (str _new!=str _row) then {_book set [(_this select 0)-1,_new]; _book call FC_WriteSiege};
 _new
};
// Two bits per theater: Foundry Basin, Manifest Quay, Crown Basin.
FC_MedalMask = {
 private ["_book","_sum","_k"];
 _book=call FC_ReadSiege; _sum=0; _k=1;
 {_sum=_sum+_k*(_book select (_x-1) select 0); _k=_k*4} forEach FC_SiegeMaps;
 _sum
};
FC_SiegePanel = {
 disableSerialization;
 private ["_d","_i","_j","_c","_book","_row"];
 _d=_this; _book=call FC_ReadSiege; _i=0;
 (_d displayCtrl 640) ctrlSetText "SIEGE LEDGER   /   Bronze wave 4   /   Silver wave 7   /   Gold wave 10";
 {
  _row=_book select (_x-1);
  _c=_d displayCtrl (641+_i); _c ctrlSetText format ["%1   %2   best wave %3",FC_Theaters select (_x-1),FC_MedalNames select (_row select 0),_row select 1];
  _c ctrlSetFade 0; _c ctrlCommit 0; _i=_i+1;
 } forEach FC_SiegeMaps;
 for "_j" from _i to 7 do {_c=_d displayCtrl (641+_j); _c ctrlSetText ""; _c ctrlSetFade 1; _c ctrlCommit 0};
};
FC_BookPanel = {
 disableSerialization;
 private ["_d","_i","_j","_c","_row","_cp","_line"];
 if (FC_SiegeOn) exitWith {_this call FC_SiegePanel};
 _d=_this; _cp=FC_Book select 1;
 (_d displayCtrl 640) ctrlSetText format ["COMPANY LEDGER   /   %1 of %2 chapters   /   Next   %3",_cp,FC_LastChapter,FC_Names select _cp];
 _i=0;
 {
  _row=_x; _line=format ["%1   %2   %3 XP   %4 kills",_row select 0,FC_Ranks select (_row select 1),_row select 2,_row select 3];
  _c=_d displayCtrl (641+_i); _c ctrlSetText _line; _c ctrlSetFade 0; _c ctrlCommit 0; _i=_i+1;
 } forEach (FC_Book select 0);
 for "_j" from _i to 7 do {_c=_d displayCtrl (641+_j); _c ctrlSetText ""; _c ctrlSetFade 1; _c ctrlCommit 0};
};
