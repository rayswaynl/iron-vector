@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "COMMON=%ProgramFiles(x86)%\Steam\steamapps\common"
for /f "tokens=2,*" %%a in ('reg query "HKCU\Software\Valve\Steam" /v SteamPath 2^>nul ^| findstr /i "SteamPath"') do set "COMMON=%%b\steamapps\common"
if not defined IV_OA set "IV_OA=%COMMON%\Arma 2 Operation Arrowhead"
if not exist "%IV_OA%\ArmA2OA.exe" if exist "%COMMON%\Arma 2 Operation Arrowhead 33930\ArmA2OA.exe" set "IV_OA=%COMMON%\Arma 2 Operation Arrowhead 33930"
if not defined IV_A2 set "IV_A2=%COMMON%\Arma 2"
if not exist "%IV_OA%\ArmA2OA.exe" goto missing
if not exist "%IV_A2%\AddOns\Ca.pbo" goto missing
set "BACKUP=%IV_OA%\Missions\_IronVector_Backup"
if not exist "%IV_OA%\Missions" mkdir "%IV_OA%\Missions"
if not exist "%IV_OA%\MPMissions" mkdir "%IV_OA%\MPMissions"
set "FAILED="
rem Iron Vector missions of the seven previous releases move to the backup folder.
for %%f in ("%IV_OA%\Missions\M8_*.iv_map0?_*.pbo" "%IV_OA%\Missions\M9_*.iv_map0?_*.pbo" "%IV_OA%\Missions\M10_*.iv_map0?_*.pbo" "%IV_OA%\Missions\M11_*.iv_map0?_*.pbo" "%IV_OA%\Missions\M13_*.iv_map0?_*.pbo" "%IV_OA%\Missions\M14_*.iv_map0?_*.pbo" "%IV_OA%\Missions\G1_*.iv_map0?_*.pbo" "%IV_OA%\MPMissions\M14_*_Siege.iv_map0?_*.pbo" "%IV_OA%\MPMissions\G1_*_Siege.iv_map0?_*.pbo") do call :keep "%%~ff"
for %%f in ("%~dp0pbo\G2_*_Skirmish.iv_*.pbo" "%~dp0pbo\G2_Ch01_SaltLineBreak.iv_*.pbo" "%~dp0pbo\G2_Ch02_DerrickHoldout.iv_*.pbo" "%~dp0pbo\G2_Ch03_QuayPincer.iv_*.pbo" "%~dp0pbo\G2_Ch04_IronSpearhead.iv_*.pbo") do call :install "%%~ff"
for %%f in ("%~dp0pbo\G2_Ch05_SwitchyardBreach.iv_*.pbo" "%~dp0pbo\G2_Ch06_LockgateSqueeze.iv_*.pbo" "%~dp0pbo\G2_Ch07_SignalHold.iv_*.pbo" "%~dp0pbo\G2_Ch08_CrownFinale.iv_*.pbo") do call :install "%%~ff"
rem A siege is played alone from Missions and with two commanders from MPMissions.
for %%f in ("%~dp0pbo\G2_*_Siege.iv_*.pbo") do call :install "%%~ff"
for %%f in ("%~dp0pbo\G2_*_Siege.iv_*.pbo") do call :install "%%~ff" MPMissions
if defined FAILED goto locked
start "" /D "%IV_OA%" "%IV_OA%\ArmA2OA.exe" -nosplash -skipIntro -noPause "-mod=%IV_A2%;Expansion;ca;%~dp0@IronVector"
exit /b 0

:install
rem Same bytes: nothing to do. Different bytes: keep the old file, then copy.
set "PLACE=%~2"
if not defined PLACE set "PLACE=Missions"
set "TARGET=%IV_OA%\%PLACE%\%~nx1"
if exist "%TARGET%" fc /b "%~1" "%TARGET%" >nul && exit /b 0
if exist "%TARGET%" call :keep "%TARGET%"
if exist "%TARGET%" exit /b 1
copy /b "%~1" "%TARGET%" >nul
fc /b "%~1" "%TARGET%" >nul || set "FAILED=%~nx1"
exit /b 0

:keep
rem Never overwrite an earlier backup. Number the next one.
if not exist "%BACKUP%" mkdir "%BACKUP%"
set "SAVED=%BACKUP%\%~nx1"
set /a COPYNO=1
:free
if exist "%SAVED%" (
 set /a COPYNO+=1
 call set "SAVED=%BACKUP%\%~n1.%%COPYNO%%%~x1"
 goto free
)
move "%~1" "%SAVED%" >nul || set "FAILED=%~nx1"
exit /b 0

:missing
echo Set IV_OA and IV_A2 to the two Steam game folders and try again.
pause
exit /b 1
:locked
echo Could not replace %FAILED% in the Missions or MPMissions folder.
echo Close Operation Arrowhead, check write access and try again.
pause
exit /b 1
