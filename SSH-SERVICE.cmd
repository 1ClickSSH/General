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
sc stop sshd
if defined PE net user vmpeaudit /active:no
sc query sshd
exit /b %errorlevel%

:missing
echo No SSH service installed by this CMD package was found.
exit /b 1
