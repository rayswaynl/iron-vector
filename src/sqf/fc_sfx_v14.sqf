// All effects enter a short priority queue. Rate limiting uses a sliding window.
FC_AudioReset = {
 FC_Pending=[]; FC_Played=[]; FC_SoundIds=[]; FC_NextCue=[]; FC_History=[];
 FC_SfxCount=0; FC_InCombat=0; FC_Track=""; FC_MusicAt=0; FC_FadeAt=-1;
 FC_VpBand=0;
};
FC_Cue = {
 private ["_id","_priority","_i","_now"];
 _id=_this select 0; _priority=_this select 1; _now=diag_tickTime;
 _i=FC_SoundIds find _id;
 if (_i<0) then {_i=count FC_SoundIds; FC_SoundIds set [_i,_id]; FC_NextCue set [_i,0]};
 if (_now<(FC_NextCue select _i)) exitWith {};
 FC_NextCue set [_i,_now+(if (_priority>=4) then {0.32} else {1.1})];
 FC_Pending set [count FC_Pending,[_id,_priority,_now+0.78]];
};
FC_Mix = {
 private ["_now","_old","_i","_top","_best","_id","_want","_band","_vp"];
 _now=diag_tickTime;
 _old=FC_Played; FC_Played=[];
 {if (_now-_x<=0.5) then {FC_Played set [count FC_Played,_x]}} forEach _old;
 _old=FC_Pending; FC_Pending=[];
 {if ((_x select 2)>_now) then {FC_Pending set [count FC_Pending,_x]}} forEach _old;
 if (count FC_Played<3 && count FC_Pending>0) then {
  _i=-1; _best=-1; _top=0;
  {_i=_i+1; if ((_x select 1)>_best) then {_best=_x select 1; _top=_i}} forEach FC_Pending;
  _id=FC_Pending select _top select 0;
  FC_Pending set [_top,-1]; FC_Pending=FC_Pending-[-1];
  if (isClass (configFile >> "CfgSounds" >> _id)) then {
   playSound _id; FC_Played set [count FC_Played,_now]; FC_SfxCount=FC_SfxCount+1;
   if (!(_id in FC_History)) then {FC_History set [count FC_History,_id]; ("IV_FC|CUE|"+_id) call FC_ProofEvent};
  } else {FC_Error="missing cue "+_id};
 };
 _vp=FC_VP select 0;
 _band={_vp<=_x} count [250,125,50];
 if (_band>FC_VpBand) then {FC_VpBand=_band; ["iv_vp",4] call FC_Cue};
 _want=if (_vp<=125) then {"iv_mus_critical"} else {if (_now<FC_InCombat) then {"iv_mus_combat"} else {"iv_mus_calm"}};
 if (_want!=FC_Track || _now>=FC_MusicAt || FC_FadeAt>=0) then {
  if (FC_FadeAt<0) then {0.65 fadeMusic 0; FC_FadeAt=_now+0.7};
  if (_now>=FC_FadeAt) then {
   FC_Track=_want; FC_FadeAt=-1;
   FC_MusicAt=_now+(getNumber (configFile >> "CfgMusic" >> _want >> "duration"))-0.8;
   playMusic _want; 1.1 fadeMusic 0.26;
  };
 };
};

FC_ScoreMusic = {
 playMusic _this;
 1 fadeMusic 0.3;
};
// Short foreground accents survive modal transitions, even after the simulation stops.
FC_Accent = {
 if (!(isClass (configFile >> "CfgSounds" >> _this))) exitWith {FC_Error="missing accent "+_this};
 playSound _this;
 diag_log format ["IV_FC|AUDIO|%1",_this];
};
