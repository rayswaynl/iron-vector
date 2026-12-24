// One authority for two commanders. This file needs nothing else: the siege
// missions and the engine probe test_mp_oa.sqf run the same gate.
//
// A client sends  IV_MP_Req  = [number, sender, command, payload].
// The server answers with
//                 IV_MP_Snap = [rev, wave, vp, rp, rank, orders, medals, hash].
// Payloads all start with the side they act for, and only side 0 is accepted:
//  order        [0, [unit, ...], [x, y], flank]
//  build        [0, pad, tier]
//  train        [0, roster row]
//  promo_unlock [0, power 0 to 2]
//  promo_cast   [0, power 0 to 2, [x, y]]
//  jip_sync     [0]
// OA does not tell a server which machine sent a variable. The gate therefore
// trusts the sender object only as far as the list of commanders goes.
FC_MP_Cmds=["order","build","train","promo_unlock","promo_cast","jip_sync"];
FC_MP_Sizes=[4,3,2,2,3,1];
// A request number may skip this many. Without a lid one forged number could
// lock a commander out for good.
FC_MP_Jump=256;
FC_MP_Bounds=[192,312,832,712];

// What the mission fills in. Untouched, the gate refuses everything.
// Owns: unit number -> true for a living unit of side 0.
// Price: [command, payload] -> RP. Bank: RP of side 0.
// Bar: [command, payload] -> "" or why not. Run: the same, and does it.
// Facts: [wave, vp, rp, rank, orders, medals], whole numbers from 0 to 999999.
FC_MP_Owns={false};
FC_MP_Price={0};
FC_MP_Bank={0};
FC_MP_Bar={"unready"};
FC_MP_Run={"unready"};
FC_MP_Facts={[0,0,0,0,0,0]};

// Commander row: [object, side, highest request number].
FC_MP_Reset = {
 FC_MP_Commanders=[]; FC_MP_Rev=0; FC_MP_Orders=0; FC_MP_Accepted=0; FC_MP_Refused=0; FC_MP_Reasons=[];
 FC_MP_LastFacts=[]; FC_MP_Seq=0; FC_MP_Seen=[]; FC_MP_SeenRev=-1; FC_MP_Synced=0; FC_MP_Desync=0;
};
call FC_MP_Reset;

FC_MP_Type = {
 private ["_v"];
 _v=_this select 0;
 if (isNil "_v") then {"NIL"} else {typeName _v}
};
// [value, least, most]: a whole number in range. Written so that anything the
// comparison cannot order counts as wrong.
FC_MP_Whole = {
 private ["_v"];
 if (([_this select 0] call FC_MP_Type)!="SCALAR") exitWith {false};
 _v=_this select 0;
 if (_v>=(_this select 1) && _v<=(_this select 2)) then {_v==floor _v} else {false}
};
FC_MP_Row = {
 private ["_who","_out"];
 _who=_this; _out=[];
 {if ((_x select 0)==_who) exitWith {_out=_x}} forEach FC_MP_Commanders;
 _out
};
FC_MP_Enlist = {
 // [object, side]. Keeps the number of a commander who is already listed.
 if (isNull (_this select 0) || {count ((_this select 0) call FC_MP_Row)>0}) exitWith {false};
 FC_MP_Commanders set [count FC_MP_Commanders,[_this select 0,_this select 1,0]];
 true
};
// "" for a place on the map, else why not.
FC_MP_Place = {
 private ["_p","_u","_v"];
 if (([_this select 0] call FC_MP_Type)!="ARRAY") exitWith {"malformed"};
 _p=_this select 0;
 if (count _p!=2) exitWith {"malformed"};
 if (([_p select 0] call FC_MP_Type)!="SCALAR" || {([_p select 1] call FC_MP_Type)!="SCALAR"}) exitWith {"malformed"};
 _u=_p select 0; _v=_p select 1;
 if (_u>=(FC_MP_Bounds select 0) && _u<(FC_MP_Bounds select 2) && _v>=(FC_MP_Bounds select 1) && _v<(FC_MP_Bounds select 3)) then {""} else {"bounds"}
};
// Who asks, for which side, with which number. Nothing is written here.
FC_MP_Who = {
 private ["_req","_from","_row","_data"];
 if (([_this select 0] call FC_MP_Type)!="ARRAY") exitWith {"malformed"};
 _req=_this select 0;
 if (count _req!=4) exitWith {"malformed"};
 if (([_req select 0] call FC_MP_Type)!="SCALAR" || {([_req select 1] call FC_MP_Type)!="OBJECT"} || {([_req select 2] call FC_MP_Type)!="STRING"} || {([_req select 3] call FC_MP_Type)!="ARRAY"}) exitWith {"malformed"};
 _from=_req select 1; _data=_req select 3;
 if (isNull _from) exitWith {"null-sender"};
 if (!alive _from) exitWith {"dead-sender"};
 _row=_from call FC_MP_Row;
 if (count _row==0) exitWith {"unauthorized"};
 if ((_row select 1)!=0) exitWith {"side"};
 if (count _data==0) exitWith {"malformed"};
 if (([_data select 0] call FC_MP_Type)!="SCALAR") exitWith {"malformed"};
 if ((_data select 0)!=0) exitWith {"side"};
 if (!([_req select 0,1,999999] call FC_MP_Whole)) exitWith {"malformed"};
 if ((_req select 0)<=(_row select 2)) exitWith {"replay"};
 if ((_req select 0)>(_row select 2)+FC_MP_Jump) exitWith {"skipped-ahead"};
 ""
};
// What is asked: known command, right shape, on the map, own unit, enough RP.
FC_MP_What = {
 private ["_cmd","_data","_kind","_why","_ids"];
 _cmd=_this select 0; _data=_this select 1; _kind=FC_MP_Cmds find _cmd; _why="";
 if (_kind<0) exitWith {"command"};
 if (count _data!=(FC_MP_Sizes select _kind)) exitWith {"malformed"};
 if (_kind==0) then {
  if (([_data select 1] call FC_MP_Type)!="ARRAY" || {([_data select 3] call FC_MP_Type)!="BOOL"}) exitWith {_why="malformed"};
  _ids=_data select 1;
  if (count _ids==0 || count _ids>16) exitWith {_why="malformed"};
  {if (!([_x,0,31] call FC_MP_Whole)) exitWith {_why="malformed"}} forEach _ids;
  if (_why!="") exitWith {};
  _why=[_data select 2] call FC_MP_Place;
  if (_why!="") exitWith {};
  {if (!(_x call FC_MP_Owns)) exitWith {_why="ownership"}} forEach _ids;
 };
 if (_kind==1 && {!([_data select 1,0,7] call FC_MP_Whole) || {!([_data select 2,1,2] call FC_MP_Whole)}}) then {_why="malformed"};
 if (_kind==2 && {!([_data select 1,0,7] call FC_MP_Whole)}) then {_why="malformed"};
 if (_kind in [3,4] && {!([_data select 1,0,2] call FC_MP_Whole)}) then {_why="malformed"};
 if (_kind==4 && _why=="") then {_why=[_data select 2] call FC_MP_Place};
 if (_why!="" || _kind==5) exitWith {_why};
 _why=_this call FC_MP_Bar;
 if (_why=="" && {(call FC_MP_Bank)<(_this call FC_MP_Price)}) then {_why="budget"};
 _why
};
// [packet]. Answers "" when the command ran, else the reason it did not. The
// number is spent before anything runs, so a second copy finds it used.
FC_MP_HandleReq = {
 private ["_req","_why","_cmd","_data","_from","_row"];
 if (!isServer) exitWith {"not the server"};
 _why=_this call FC_MP_Who;
 if (_why!="") exitWith {[_this select 0,_why] call FC_MP_Refuse; _why};
 _req=_this select 0; _from=_req select 1; _cmd=_req select 2; _data=+(_req select 3); _row=_from call FC_MP_Row;
 _row set [2,_req select 0]; _from setVariable ["fcMpSeq",_req select 0,true];
 _why=[_cmd,_data] call FC_MP_What;
 if (_why=="" && {_cmd!="jip_sync"}) then {_why=[_cmd,_data] call FC_MP_Run};
 if (_why!="") exitWith {[_req,_why] call FC_MP_Refuse; _why};
 if (_cmd=="jip_sync") exitWith {_from call FC_MP_SendTo; ""};
 FC_MP_Accepted=FC_MP_Accepted+1;
 if (_cmd=="order") then {FC_MP_Orders=FC_MP_Orders+1};
 call FC_MP_Publish;
 diag_log format ["IV_FC|MP|ACCEPT|cmd=%1|seq=%2|rev=%3|hash=%4",_cmd,_req select 0,FC_MP_Rev,IV_MP_Snap select 7];
 ""
};
// Only checked values reach the log. A packet may hold anything.
FC_MP_Refuse = {
 private ["_req","_cmd","_num","_text"];
 _cmd="?"; _num=-1;
 FC_MP_Refused=FC_MP_Refused+1;
 if (count FC_MP_Reasons<64) then {FC_MP_Reasons set [count FC_MP_Reasons,_this select 1]};
 if (FC_MP_Refused>200) exitWith {};
 if (!isNil {_this select 0}) then {
  _req=_this select 0;
  if (([_req] call FC_MP_Type)=="ARRAY") then {
   if (count _req==4) then {
    if (!isNil {_req select 0} && {[_req select 0,-999999,999999] call FC_MP_Whole}) then {_num=_req select 0};
    if (!isNil {_req select 2} && {([_req select 2] call FC_MP_Type)=="STRING"}) then {_text=_req select 2; if (_text in FC_MP_Cmds) then {_cmd=_text}};
   };
  };
 };
 diag_log format ["IV_FC|MP|REJECT|reason=%1|cmd=%2|seq=%3|refused=%4",_this select 1,_cmd,_num,FC_MP_Refused];
};

// --- the shared picture ----------------------------------------------------
// Whole numbers below a million stay exact in OA, so both machines get the
// same rolling sum from the same row.
FC_MP_HashOf = {
 private ["_h","_i"];
 _h=17;
 for "_i" from 0 to 6 do {_h=(_h*31+(_this select _i)) mod 65521};
 _h
};
FC_MP_Snapshot = {
 private ["_row"];
 _row=[FC_MP_Rev];
 {_row set [count _row,((floor _x) max 0) min 999999]} forEach (call FC_MP_Facts);
 _row set [7,_row call FC_MP_HashOf];
 _row
};
FC_MP_Publish = {
 FC_MP_Rev=FC_MP_Rev+1; IV_MP_Snap=call FC_MP_Snapshot; FC_MP_LastFacts=+IV_MP_Snap;
 publicVariable "IV_MP_Snap";
};
// The battle changes RP and VP without a command. Called once a second.
FC_MP_Beat = {
 private ["_new","_i","_same"];
 _new=call FC_MP_Snapshot; _same=count FC_MP_LastFacts==8;
 if (_same) then {for "_i" from 1 to 6 do {if ((_new select _i)!=(FC_MP_LastFacts select _i)) then {_same=false}}};
 if (!_same) then {call FC_MP_Publish};
};
// The current revision for one machine that joined late. No new revision.
FC_MP_SendTo = {
 private ["_id"];
 _id=owner _this; IV_MP_Snap=call FC_MP_Snapshot;
 if (!local _this) then {_id publicVariableClient "IV_MP_Snap"};
 diag_log format ["IV_FC|MP|JIP_SYNC|ok=true|rev=%1|hash=%2",IV_MP_Snap select 0,IV_MP_Snap select 7];
};

// --- the client ------------------------------------------------------------
// [snapshot]. An older revision never replaces a newer one.
FC_MP_Take = {
 private ["_s","_i","_ok"];
 if (([_this select 0] call FC_MP_Type)!="ARRAY") exitWith {false};
 _s=_this select 0; _ok=count _s==8;
 if (_ok) then {for "_i" from 0 to 7 do {if (!([_s select _i,0,999999] call FC_MP_Whole)) then {_ok=false}}};
 if (!_ok) exitWith {FC_MP_Desync=FC_MP_Desync+1; diag_log "IV_FC|MP|SYNC|ok=false|reason=shape"; false};
 if ((_s select 0)<FC_MP_SeenRev) exitWith {false};
 _ok=(_s call FC_MP_HashOf)==(_s select 7);
 if (_ok) then {FC_MP_Seen=+_s; FC_MP_SeenRev=_s select 0; FC_MP_Synced=FC_MP_Synced+1} else {FC_MP_Desync=FC_MP_Desync+1};
 // One line per command would be plenty. Every tenth beat of the battle is too.
 if (!_ok || {FC_MP_Synced<=12} || {(_s select 0) mod 10==0}) then {
  diag_log format ["IV_FC|MP|SYNC|ok=%1|rev=%2|wave=%3|vp=%4|rp=%5|rank=%6|orders=%7|medals=%8|hash=%9",_ok,_s select 0,_s select 1,_s select 2,_s select 3,_s select 4,_s select 5,_s select 6,_s select 7];
 };
 _ok
};
FC_MP_Post = {
 IV_MP_Req=_this;
 if (isServer) then {[_this] call FC_MP_HandleReq} else {publicVariableServer "IV_MP_Req"};
};
// [command, payload]. Someone who comes back into the same seat goes on after
// the last number the server has seen from it.
FC_MP_Ask = {
 FC_MP_Seq=(FC_MP_Seq max (player getVariable ["fcMpSeq",0]))+1;
 [FC_MP_Seq,player,_this select 0,_this select 1] call FC_MP_Post;
 FC_MP_Seq
};
// How a packet reaches the gate. The siege queues it for its own loop.
FC_MP_Deliver={_this call FC_MP_HandleReq};
FC_MP_Start = {
 if (isServer) then {
  "IV_MP_Req" addPublicVariableEventHandler {[_this select 1] call FC_MP_Deliver};
 } else {
  "IV_MP_Snap" addPublicVariableEventHandler {[_this select 1] call FC_MP_Take};
 };
 diag_log format ["IV_FC|MP|READY|server=%1",isServer];
};
