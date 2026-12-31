@echo off
setlocal EnableExtensions EnableDelayedExpansion
if defined WPM_ENVIRONMENT_REGISTRY_KEY (
    set "WPM_REGKEY=%WPM_ENVIRONMENT_REGISTRY_KEY%"
)

rem --keep-data removes the program and the environment entries but leaves the
rem data root. "wpm remove wpm" needs it: WPM still uses the data root, and this
rem script itself runs from a staging directory inside it.
set "WPM_KEEP_DATA="
if /I "%~1"=="--keep-data" (
    set "WPM_KEEP_DATA=1"
    shift
)
set "WPM_INSTALL_SCOPE="
if /I "%~1"=="--user" (
    set "WPM_INSTALL_SCOPE=user"
    shift
)
if /I "%~1"=="--machine" (
    set "WPM_INSTALL_SCOPE=machine"
    shift
)
if not defined WPM_INSTALL_SCOPE (
    rem Match setup.cmd: NT 5.x predates UAC and installs machine-wide by
    rem default.
    set "WPM_LEGACY_WINDOWS="
    ver | findstr /R /C:" 5\.[0-2]\." >nul
    if not errorlevel 1 set "WPM_LEGACY_WINDOWS=1"
    if defined WPM_LEGACY_WINDOWS (
        set "WPM_INSTALL_SCOPE=machine"
    ) else (
        whoami /groups /fo csv /nh 2>nul | findstr /C:"S-1-16-12288" ^
/C:"S-1-16-16384" >nul
        if errorlevel 1 (
            set "WPM_INSTALL_SCOPE=user"
        ) else (
            set "WPM_INSTALL_SCOPE=machine"
        )
    )
)

if /I "%WPM_INSTALL_SCOPE%"=="user" (
    if not defined WPM_INSTALL_DIR set "WPM_INSTALL_DIR=%LocalAppData%\WPM"
    if not defined WPM_DATA_DIR set "WPM_DATA_DIR=%LocalAppData%\WPM\data"
    if not defined WPM_REGKEY set "WPM_REGKEY=HKCU\Environment"
) else if not defined WPM_INSTALL_DIR (
    if defined ProgramW6432 (
        set "WPM_INSTALL_DIR=%ProgramW6432%\WPM"
    ) else (
        set "WPM_INSTALL_DIR=%ProgramFiles%\WPM"
    )
)
if not defined WPM_DATA_DIR set "WPM_DATA_DIR=%ProgramData%\WPM"
if not defined WPM_REGKEY (
    set "WPM_REGKEY=HKLM\SYSTEM\CurrentControlSet"
    set "WPM_REGKEY=!WPM_REGKEY!\Control\Session Manager\Environment"
)

if defined WPM_KEEP_DATA (
    rem The user data root lies inside the installation directory by default,
    rem so only what setup.cmd puts there is deleted.
    for %%F in (
        wpm.exe
        wcrt.dll
        README.md
        LICENSE.txt
        THIRD_PARTY_NOTICES.md
    ) do (
        if exist "%WPM_INSTALL_DIR%\%%F" del /f /q "%WPM_INSTALL_DIR%\%%F"
        if exist "%WPM_INSTALL_DIR%\%%F" (
            echo Error: could not remove "%WPM_INSTALL_DIR%\%%F"
            exit /b 1
        )
    )
    if exist "%WPM_INSTALL_DIR%\docs" rmdir /s /q "%WPM_INSTALL_DIR%\docs"
    rem This fails, as it should, while anything else is in the directory.
    rmdir "%WPM_INSTALL_DIR%" >nul 2>nul
) else if exist "%WPM_INSTALL_DIR%" (
    rmdir /s /q "%WPM_INSTALL_DIR%"
    if errorlevel 1 (
        echo Error: could not remove WPM installation directory: ^
"%WPM_INSTALL_DIR%"
        exit /b 1
    )
)

if not defined WPM_KEEP_DATA if exist "%WPM_DATA_DIR%" (
    rmdir /s /q "%WPM_DATA_DIR%"
    if errorlevel 1 (
        echo Error: could not remove WPM data directory: "%WPM_DATA_DIR%"
        exit /b 1
    )
)

set "WPM_PATH="
set "WPM_QUERY=reg query "%WPM_REGKEY%" /v Path"
for /f "tokens=1,2,*" %%A in ('!WPM_QUERY! 2^>nul') do (
    if /I "%%A"=="Path" set "WPM_PATH=%%C"
)
if defined WPM_PATH (
    set "WPM_PATH=!WPM_PATH:;%%WPM%%=!"
    set "WPM_PATH=!WPM_PATH:%%WPM%%;=!"
    set "WPM_PATH=!WPM_PATH:%%WPM%%=!"
    rem A backslash before the closing quote would hide /f from reg, which would
    rem then ask for a confirmation that nobody gives. Two mean one.
    if "!WPM_PATH:~-1!"=="\" set "WPM_PATH=!WPM_PATH!\"
    reg add "%WPM_REGKEY%" /v Path /t REG_EXPAND_SZ /d "!WPM_PATH!" /f >nul
)
reg delete "%WPM_REGKEY%" /v WPM /f >nul 2>nul
if /I "%WPM_INSTALL_SCOPE%"=="user" reg delete "%WPM_REGKEY%" /v WPM_DATA_DIR ^
/f >nul 2>nul

echo WPM removed from "%WPM_INSTALL_DIR%"
if defined WPM_KEEP_DATA (
    echo WPM data kept in "%WPM_DATA_DIR%"
) else (
    echo WPM data removed from "%WPM_DATA_DIR%"
)
exit /b 0
