// The radio box in the lower third: portrait, call sign and words. It has a title layer
// of its own, so somebody can speak while a cutscene hides the panel. A new message
// takes the place of the old one at once.
FC_CommsKeys=["vng_cmd","vng_pilot","vng_crew","srf_cmd","bst_cmd","bst_arty"];
FC_CommsCast=[
["COL. VANCE   //   VANGUARD HQ","\iv_portraits\vng_cmd.paa"],
["CAPT. KESTREL   //   RECON & AIR","\iv_portraits\vng_pilot.paa"],
["SGT. ANVIL 1-1   //   ARMOR LEAD","\iv_portraits\vng_crew.paa"],
["CMDR. AL-RASHID   //   SALT REEF FRONT","\iv_portraits\srf_cmd.paa"],
["GEN. KOVAL   //   BASTION COMMAND","\iv_portraits\bst_cmd.paa"],
["MAJ. MOLOT   //   SIEGE BATTERY","\iv_portraits\bst_arty.paa"]
];
FC_CommsUntil=-1;
// Who leads the player's side, by faction.
FC_CommsLead = {["vng_cmd","srf_cmd","bst_cmd"] select (FC_Choices select 0)};
// [fade, seconds] for the five controls. No box, no work: a second commander may hear
// the siege before his screen is up.
FC_CommsFade = {
 disableSerialization;
 private ["_disp","_ctrl","_i"];
 _disp=uiNamespace getVariable ["FC_CommsDisplay",displayNull];
 if (isNull _disp) exitWith {};
 for "_i" from 700 to 704 do {_ctrl=_disp displayCtrl _i; _ctrl ctrlSetFade (_this select 0); _ctrl ctrlCommit (_this select 1)};
};
// [speaker, line, seconds].
FC_CommsSay = {
 disableSerialization;
 private ["_key","_line","_id","_name","_pic","_disp"];
 if (FC_Head) exitWith {};
 _key=_this select 0; _line=_this select 1; _id=FC_CommsKeys find _key;
 if (_id<0) exitWith {};
 _name=FC_CommsCast select _id select 0; _pic=FC_CommsCast select _id select 1;
 _disp=uiNamespace getVariable ["FC_CommsDisplay",displayNull];
 if (!isNull _disp) then {
  (_disp displayCtrl 701) ctrlSetText _pic; (_disp displayCtrl 702) ctrlSetText _name; (_disp displayCtrl 704) ctrlSetText _line;
  [0,0.15] call FC_CommsFade;
 };
 FC_CommsUntil=diag_tickTime+(_this select 2);
 diag_log format ["IV_FC|COMMS|speaker=%1|portrait=%2|line=%3",_key,_pic,_line];
};
FC_CommsHide = {FC_CommsUntil=-1; [1,0.18] call FC_CommsFade};
FC_CommsTick = {if (FC_CommsUntil>=0 && {diag_tickTime>=FC_CommsUntil}) then {call FC_CommsHide}};
