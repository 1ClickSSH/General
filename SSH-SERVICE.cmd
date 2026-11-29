@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "ROOT=%ProgramData%\VM-SSH-CMD"
set "PE="
reg query "HKLM\SYSTEM\CurrentControlSet\Control\MiniNT" >nul 2>&1
if not errorlevel 1 (
    set "PE=1"
    set "ROOT=X:\VM-SSH-CMD"
)
if not exist "%ROOT%\installed-by-vm-ssh-cmd" goto missing
sc qc sshd | findstr /i /l /c:"%ROOT%\bin\sshd.exe" >nul
if errorlevel 1 goto missing
if /i "%~1"=="stop" goto stop
if /i not "%~1"=="start" exit /b 1
if defined PE (
    net user vmpeaudit /active:yes >nul
    if errorlevel 1 exit /b 1
)
sc config sshd start= demand
if errorlevel 1 exit /b 1
sc query sshd | findstr /r /c:"STATE *: *4 " >nul
if not errorlevel 1 exit /b 0
sc start sshd
exit /b %errorlevel%

:stop
sc config sshd start= disabled
if errorlevel 1 exit /b 1
sc query sshd | findstr /r /c:"STATE *: *1 " >nul
if not errorlevel 1 goto stopped
sc stop sshd
if errorlevel 1 goto stop_failed
set "WAIT=10"

:stop_wait
sc query sshd | findstr /r /c:"STATE *: *1 " >nul
if not errorlevel 1 goto stopped
set /a WAIT-=1 >nul
if %WAIT% LEQ 0 goto stop_failed
ping -n 2 127.0.0.1 >nul
goto stop_wait

:stopped
if defined PE (
    net user vmpeaudit /active:no
    if errorlevel 1 exit /b 1
)
echo 1ClickSSH service is stopped.
exit /b 0

:stop_failed
echo Could not confirm that the 1ClickSSH service stopped.
exit /b 1

:missing
echo No SSH service installed by 1ClickSSH was found.
exit /b 1
