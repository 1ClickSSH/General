@echo off
setlocal
call "%~dp0SSH-SERVICE.cmd" stop
set "STOP_RESULT=%errorlevel%"
pause
exit /b %STOP_RESULT%
