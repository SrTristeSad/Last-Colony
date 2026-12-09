@echo off
setlocal
set "ROOT=%~dp0"
if not exist "%ROOT%engine\openmw.exe" goto missing
if not exist "%ROOT%data\lastcolony-startup.omwgame" goto missing
if not exist "%ROOT%profile\local" mkdir "%ROOT%profile\local"
if not exist "%ROOT%profile\userdata" mkdir "%ROOT%profile\userdata"
if not exist "%ROOT%profile\openmw.cfg" >"%ROOT%profile\openmw.cfg" echo replace=config
set "LC_TRAFFIC_GRAPH=%ROOT%data\lastcolony-traffic.lcr"
pushd "%ROOT%engine"
openmw.exe --config "%ROOT%profile" --replace config data content fallback-archive groundcover --data "%ROOT%engine\resources\vfs-mw" --data "%ROOT%data" --data-local "%ROOT%profile\local" --content lastcolony-startup.omwgame --content lastcolony.omwscripts --user-data "%ROOT%profile\userdata" --resources "%ROOT%engine\resources" --start "LC Donor Geometry" --skip-menu --no-sound
set "RESULT=%ERRORLEVEL%"
popd
if not "%RESULT%"=="0" (
  echo Last Colony encerrou com erro %RESULT%. Veja a pasta profile.
  pause
)
exit /b %RESULT%
:missing
echo Extraia todos os arquivos do ZIP antes de iniciar o jogo.
pause
exit /b 1
