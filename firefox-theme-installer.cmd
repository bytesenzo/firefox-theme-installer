@echo off
set "PROJECT_NAME=Firefox Theme Installer - Bytes Enzo" 
set "PROJECT_URL=https://github.com/bytesenzo/firefox-theme-installer"
set "SUCCESS=0"
echo ========================================
echo   %PROJECT_NAME%
echo ========================================
echo:
echo Options:
echo	/h    Displays help
echo	/a    Installs theme to all profiles
echo	/m    Presents installation menu
echo:
echo Whithout option, theme will be installed to default profile

if not exist chrome (
	echo ERROR - chrome folder not found
	echo Place the Firefox theme's chrome folder in the same folder as this script.
	exit /b 1
)

set "FIREFOX_DIR=%APPDATA%\Mozilla\Firefox"
if not exist "%FIREFOX_DIR%\profiles.ini" (
    echo Firefox profiles.ini not found at "%FIREFOX_DIR%\profiles.ini"
	exit /b 1
)

if /I "%1" == "/h" goto :Done
if /I "%1" == "/a" goto :AllProfiles
if /I "%1" NEQ "/m" goto :DefaultProfile

echo:
echo WARNING - Installation will replace any existing Firefox custom theme in the selected profile^(s^).
echo:
echo Installation scope:
echo   A = All Firefox profiles
echo   D = Default Firefox profile
echo   X = Exit without installation
echo:
choice /c ADX /n /m "Select option: "

if %errorlevel% EQU 3 (
	echo:
	echo Installation aborted 
	goto :Done
)
if %errorlevel% EQU 1 goto :AllProfiles

:: Fallthrough to :DefaultProfile

:DefaultProfile
:: Find default Firefox profile
set "PROFILE="
for /f "tokens=2 delims==" %%A in (
    'findstr /b "Default=" "%FIREFOX_DIR%\profiles.ini"'
) do if not defined PROFILE set "PROFILE=%%A"

echo:
echo Installing theme to default profile
call :InstallProfile "%PROFILE%"
if errorlevel 1 (
	echo Installation to default profile failed
) else (
	echo Installation to default profile was succcessful
	set "SUCCESS=1"
)

goto :Done


:AllProfiles
:: Loop through all Firefox profiles
echo:
echo Installing theme to all profiles
for /f "tokens=2 delims==" %%A in (
    'findstr /b "Path=" "%FIREFOX_DIR%\profiles.ini"'
) do (
    call :InstallProfile "%%A"
	if errorlevel 1 (
		echo Installation to profile %%A failed
	) else (
		echo Installation to profile %%A was succcessful
		set "SUCCESS=1"
	)
)

goto :Done


:InstallProfile
set "PROFILE=%~1"

:: Normalize profile path
set "PROFILE=%PROFILE:/=\%"
if exist "%FIREFOX_DIR%\%PROFILE%" set "PROFILE=%FIREFOX_DIR%\%PROFILE%"

if not exist "%PROFILE%" (
    echo ERROR - Firefox profile not found at "%PROFILE%"
	exit /b 1
)

echo Profile: %PROFILE%

:: Remove previous version
if exist "%PROFILE%\chrome" rd /s /q "%PROFILE%\chrome"
if errorlevel 1 (
    echo ERROR - Failed to remove previous theme at "%PROFILE%\chrome"
	exit /b 1
)

:: Copy theme
md "%PROFILE%\chrome" >nul 2>&1
xcopy /q /s "chrome\*.*" "%PROFILE%\chrome" >nul 2>&1
if errorlevel 1 (
    echo ERROR - Failed to write files to "%PROFILE%\chrome"
	exit /b 1
)

:: Write user preferences (if not already done before)
set "USER_JS=%PROFILE%\user.js"

findstr /c:"// %PROJECT_NAME%" "%USER_JS%" >nul 2>&1
if errorlevel 1 (
    (
        echo:
        echo // %PROJECT_NAME%
        echo // %PROJECT_URL%
        echo user_pref^("toolkit.legacyUserProfileCustomizations.stylesheets", true^);
        echo user_pref^("svg.context-properties.content.enabled", true^);
        echo user_pref^("browser.startup.preXulSkeletonUI", false^);
    ) >> "%USER_JS%"
    if errorlevel 1 (
        echo ERROR - Failed to write settings to "%USER_JS%"
		exit /b 1
    )
)
exit /b 0


:Done
if "%SUCCESS%"=="1" (
	echo:
	echo Restart Firefox to take effect
)

:pauseWhenDoubleClicked
:: Pause when started from File Explorer
setlocal enabledelayedexpansion
set testl=%cmdcmdline:"=%
set testr=!testl:%~nx0=!
if not "%testl%" == "%testr%" pause

exit /b
