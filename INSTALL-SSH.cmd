@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "LOG=%TEMP%\1ClickSSH-install.log"
set "MEDIA=%~dp0"
set "PUBLIC_KEY=%MEDIA%audit_ed25519.pub"
set "PE="
reg query "HKLM\SYSTEM\CurrentControlSet\Control\MiniNT" >nul 2>&1
if not errorlevel 1 set "PE=1"

if defined PE if /i not "%SystemDrive%"=="X:" goto winpe_drive
fltmc >nul 2>&1
if errorlevel 1 (
    whoami /user /fo csv /nh | findstr /c:"S-1-5-18" >nul
    if errorlevel 1 goto admin
)

set "ROOT=%ProgramData%\VM-SSH-CMD"
if defined PE set "ROOT=X:\VM-SSH-CMD"
set "BIN=%ROOT%\bin"
set "DATA=%ROOT%\data"
set "CFG=%DATA%\sshd_config"
set "KEY=%DATA%\authorized_keys"
set "SOURCES=any"
set "RULE=1ClickSSH-2222"
set "SERVICE_CREATED="
set "ACCOUNT_CREATED="
set "RULE_CREATED="
set "ROOT_CREATED="
>"%LOG%" echo [%date% %time%] Starting 1ClickSSH setup.
for %%T in (sc.exe net.exe icacls.exe findstr.exe) do (
    if not exist "%SystemRoot%\System32\%%T" (
        echo Missing %%T.>>"%LOG%"
        goto failed
    )
)
sc query sshd >>"%LOG%" 2>&1
if not "%errorlevel%"=="1060" (
    echo SSHD already exists or cannot be checked. Existing setup was left intact.
    goto failed
)
if exist "%ROOT%" (
    echo Setup folder already exists. See START-SSH.cmd or inspect the folder.
    goto failed
)

set "SSHUSER=%USERNAME%"
if defined PE set "SSHUSER=vmpeaudit"
if not defined PE if /i not "%USERDOMAIN%"=="%COMPUTERNAME%" goto admin
echo(%SSHUSER%| findstr /r /x "[A-Za-z0-9_.-][A-Za-z0-9_.-]*" >nul
if errorlevel 1 goto failed
set "SSHUSER=%SSHUSER:A=a%"
set "SSHUSER=%SSHUSER:B=b%"
set "SSHUSER=%SSHUSER:C=c%"
set "SSHUSER=%SSHUSER:D=d%"
set "SSHUSER=%SSHUSER:E=e%"
set "SSHUSER=%SSHUSER:F=f%"
set "SSHUSER=%SSHUSER:G=g%"
set "SSHUSER=%SSHUSER:H=h%"
set "SSHUSER=%SSHUSER:I=i%"
set "SSHUSER=%SSHUSER:J=j%"
set "SSHUSER=%SSHUSER:K=k%"
set "SSHUSER=%SSHUSER:L=l%"
set "SSHUSER=%SSHUSER:M=m%"
set "SSHUSER=%SSHUSER:N=n%"
set "SSHUSER=%SSHUSER:O=o%"
set "SSHUSER=%SSHUSER:P=p%"
set "SSHUSER=%SSHUSER:Q=q%"
set "SSHUSER=%SSHUSER:R=r%"
set "SSHUSER=%SSHUSER:S=s%"
set "SSHUSER=%SSHUSER:T=t%"
set "SSHUSER=%SSHUSER:U=u%"
set "SSHUSER=%SSHUSER:V=v%"
set "SSHUSER=%SSHUSER:W=w%"
set "SSHUSER=%SSHUSER:X=x%"
set "SSHUSER=%SSHUSER:Y=y%"
set "SSHUSER=%SSHUSER:Z=z%"

if not exist "%PUBLIC_KEY%" goto missing_key
findstr /x /l /c:"# Replace this line with your own Ed25519 public key before installing." "%PUBLIC_KEY%" >nul 2>&1
if not errorlevel 1 goto placeholder_key

mkdir "%ROOT%" >>"%LOG%" 2>&1
if errorlevel 1 goto failed
set "ROOT_CREATED=1"
mkdir "%BIN%" "%DATA%" >>"%LOG%" 2>&1
if errorlevel 1 goto failed
xcopy "%MEDIA%OpenSSH-Win64\*" "%BIN%\" /q /y >>"%LOG%" 2>&1
if errorlevel 1 goto failed

copy /b "%PUBLIC_KEY%" "%KEY%" >>"%LOG%" 2>&1
if errorlevel 1 goto key_copy_failed
call :validate_key
if errorlevel 1 goto invalid_key
attrib -r "%KEY%"
set "DATA_SSH=%DATA:\=/%"
(
    echo Port 2222
    echo AddressFamily inet
    echo HostKey "%DATA_SSH%/ssh_host_ed25519_key"
    echo PubkeyAuthentication yes
    echo AuthenticationMethods publickey
    echo PasswordAuthentication no
    echo KbdInteractiveAuthentication no
    echo PermitEmptyPasswords no
    echo AuthorizedKeysFile "%DATA_SSH%/authorized_keys"
    echo AllowUsers %SSHUSER%
    echo DisableForwarding yes
    echo MaxAuthTries 3
    echo LoginGraceTime 30
    echo LogLevel VERBOSE
    echo Subsystem sftp sftp-server.exe
) >"%CFG%"
"%BIN%\ssh-keygen.exe" -q -t ed25519 -N "" -f "%DATA%\ssh_host_ed25519_key" >>"%LOG%" 2>&1
if errorlevel 1 goto failed
icacls "%DATA%" /inheritance:r /grant:r "*S-1-5-18:(OI)(CI)F" "*S-1-5-32-544:(OI)(CI)F" >>"%LOG%" 2>&1
if errorlevel 1 goto failed
rem Clear any explicit entries added when ssh-keygen created the host key.
icacls "%DATA%\ssh_host_ed25519_key" /reset >>"%LOG%" 2>&1
if errorlevel 1 goto failed
for %%F in (authorized_keys ssh_host_ed25519_key sshd_config) do (
    icacls "%DATA%\%%F" /inheritance:r /grant:r "*S-1-5-18:F" "*S-1-5-32-544:F" >>"%LOG%" 2>&1
    if errorlevel 1 goto failed
)

icacls "%DATA%\ssh_host_ed25519_key" /setowner "*S-1-5-32-544" >>"%LOG%" 2>&1
if errorlevel 1 goto failed

if defined PE call :peaccount
if errorlevel 1 goto failed
"%BIN%\sshd.exe" -t -f "%CFG%" >>"%LOG%" 2>&1
if errorlevel 1 goto failed
sc create sshd binPath= "\"%BIN%\sshd.exe\" -f \"%CFG%\" -E \"%ROOT%\sshd.log\"" start= demand DisplayName= "1ClickSSH" >>"%LOG%" 2>&1
if errorlevel 1 goto failed
set "SERVICE_CREATED=1"
netsh advfirewall firewall add rule name="%RULE%" dir=in action=allow protocol=TCP localport=2222 remoteip=%SOURCES% >>"%LOG%" 2>&1
if errorlevel 1 (
    echo Firewall rule unavailable. Existing firewall settings may block TCP port 2222.
) else (
    set "RULE_CREATED=1"
)
sc start sshd >>"%LOG%" 2>&1
if errorlevel 1 goto failed
set "WAIT=10"
:wait
sc query sshd | findstr /r /c:"STATE *: *4 " >nul
if not errorlevel 1 goto ready
set /a WAIT-=1 >nul
if %WAIT% LEQ 0 goto failed
ping -n 2 127.0.0.1 >nul
goto wait

:ready
>"%ROOT%\installed-by-vm-ssh-cmd" echo VM-SSH-CMD
set "OUT=%TEMP%\SSH-READY.txt"
(
    echo SSH READY
    echo USER: %SSHUSER%
    echo PORT: 2222
    ipconfig
    echo HOST KEY:
    "%BIN%\ssh-keygen.exe" -lf "%DATA%\ssh_host_ed25519_key.pub"
) >"%OUT%"
type "%OUT%"
echo Details: "%OUT%"
goto done

:validate_key
findstr /b /l /c:"ssh-ed25519 " "%KEY%" >nul 2>&1
if errorlevel 1 exit /b 1
set "KEY_LINE_COUNT=0"
for /f "usebackq delims=" %%N in ("%KEY%") do set /a KEY_LINE_COUNT+=1 >nul
if not "%KEY_LINE_COUNT%"=="1" exit /b 1
"%BIN%\ssh-keygen.exe" -l -E sha256 -f "%KEY%" >"%DATA%\key-fingerprint.txt" 2>>"%LOG%"
if errorlevel 1 exit /b 1
findstr /e /l /c:"(ED25519)" "%DATA%\key-fingerprint.txt" >nul
if errorlevel 1 exit /b 1
set "KEY_FINGERPRINT="
for /f "usebackq tokens=2" %%K in ("%DATA%\key-fingerprint.txt") do set "KEY_FINGERPRINT=%%K"
if not defined KEY_FINGERPRINT exit /b 1
if "%KEY_FINGERPRINT%"=="SHA256:HUGaJg8mlvFufOXU4AnVsfCPmAeWAssShE5Y/LGk4Wo" exit /b 1
del /q "%DATA%\key-fingerprint.txt" >nul 2>&1
exit /b 0

:peaccount
net user "%SSHUSER%" >nul 2>&1
if not errorlevel 1 (
    echo WinPE already has this user. It was left intact.>>"%LOG%"
    exit /b 1
)
set "PASSWORD=Vm!%RANDOM%%RANDOM%%RANDOM%%RANDOM%%RANDOM%%RANDOM%aZ"
net user "%SSHUSER%" "%PASSWORD%" /add >>"%LOG%" 2>&1
if errorlevel 1 exit /b 1
set "PASSWORD="
set "ACCOUNT_CREATED=1"
set "ADMINGROUP="
for /f "tokens=1 delims=," %%G in ('whoami /groups /fo csv /nh ^| findstr /c:"S-1-5-32-544"') do set "ADMINGROUP=%%~nxG"
if not defined ADMINGROUP set "ADMINGROUP=Administrators"
net localgroup "%ADMINGROUP%" "%SSHUSER%" /add >>"%LOG%" 2>&1
exit /b %errorlevel%

:winpe_drive
echo WinPE must use X: as its system drive.
goto abort

:admin
echo Open Command Prompt as administrator and run INSTALL-SSH.cmd.
goto abort

:missing_key
set "KEY_ERROR=audit_ed25519.pub is missing from the installer folder."
goto key_help

:placeholder_key
set "KEY_ERROR=audit_ed25519.pub still contains the 1ClickSSH placeholder."
goto key_help

:key_copy_failed
set "KEY_ERROR=Could not copy audit_ed25519.pub. Check that the file is readable."
goto key_help

:invalid_key
set "KEY_ERROR=audit_ed25519.pub must contain one valid Ed25519 public key of your own."

:key_help
echo %KEY_ERROR%
>>"%LOG%" echo %KEY_ERROR%
echo Copy only your Ed25519 .pub file into the installer folder as audit_ed25519.pub.
echo Keep the private key on the computer you connect from.

:failed
echo Setup failed. Log: "%LOG%"
if defined SERVICE_CREATED (
    sc stop sshd >>"%LOG%" 2>&1
    sc delete sshd >>"%LOG%" 2>&1
)
if defined RULE_CREATED netsh advfirewall firewall delete rule name="%RULE%" >>"%LOG%" 2>&1
if defined ACCOUNT_CREATED net user "%SSHUSER%" /delete >>"%LOG%" 2>&1
if defined ROOT_CREATED (
    if exist "%ROOT%\sshd.log" copy /y "%ROOT%\sshd.log" "%TEMP%\1ClickSSH-sshd.log" >nul
    rmdir /s /q "%ROOT%"
)
:abort
pause
exit /b 1

:done
pause
exit /b 0
