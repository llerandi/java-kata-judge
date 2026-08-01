@echo off
REM ---------------------------------------------------------
REM  java-kata-judge - run JUnit tests for a Java kata (Windows)
REM  Usage: judge.bat [kata-dir] [--strict] [--all]
REM ---------------------------------------------------------

setlocal EnableDelayedExpansion

set "KATA_DIR="
set "STRICT=false"
set "RUN_ALL=false"
set "SCRIPT_DIR=%~dp0"
set "KATAS_DIR=%SCRIPT_DIR%katas"
set "LIB_DIR=%SCRIPT_DIR%lib"
set "PROGRESS_FILE=%SCRIPT_DIR%.progress"

REM -- Parse arguments ----------------------------------------
:parse_args
if "%~1"=="" goto :end_parse
if /i "%~1"=="--strict" (
  set "STRICT=true"
  shift
  goto :parse_args
)
if /i "%~1"=="--all" (
  set "RUN_ALL=true"
  shift
  goto :parse_args
)
if /i "%~1"=="--help" goto :help
if /i "%~1"=="-h"     goto :help
if "!KATA_DIR!"=="" set "KATA_DIR=%~1"
shift
goto :parse_args
:end_parse

REM -- Find JUnit jar -----------------------------------------
set "JAR="
for %%F in ("%LIB_DIR%\junit-platform-console-standalone-*.jar") do set "JAR=%%F"

if "!JAR!"=="" (
  echo [ERROR] JUnit jar not found in lib\
  echo Download it from https://repo1.maven.org/maven2/org/junit/platform/junit-platform-console-standalone/
  echo and place it in the lib\ directory.
  exit /b 1
)

REM -- Run all katas ------------------------------------------
if "!RUN_ALL!"=="true" (
  if not exist "!KATAS_DIR!" (
    echo [ERROR] katas\ directory not found
    exit /b 1
  )
  set "ANY_FAILED=false"
  for /d %%D in ("!KATAS_DIR!\*") do (
    call :judge_kata "%%D"
    if errorlevel 1 set "ANY_FAILED=true"
  )
  call :show_progress
  if "!ANY_FAILED!"=="true" if "!STRICT!"=="true" exit /b 1
  exit /b 0
)

REM -- Auto-detect kata dir -----------------------------------
if "!KATA_DIR!"=="" (
  if not exist "!KATAS_DIR!" (
    echo [ERROR] No kata directory specified and katas\ not found
    echo Usage: judge.bat [kata-dir] [--all]
    exit /b 1
  )
  set "COUNT=0"
  set "FOUND_DIR="
  for /d %%D in ("!KATAS_DIR!\*") do (
    set /a COUNT+=1
    set "FOUND_DIR=%%D"
  )
  if "!COUNT!"=="1" (
    set "KATA_DIR=!FOUND_DIR!"
  ) else if "!COUNT!"=="0" (
    echo [ERROR] No kata directories found in katas\
    exit /b 1
  ) else (
    echo [WARNING] Multiple kata directories found. Please specify one:
    for /d %%D in ("!KATAS_DIR!\*") do echo   %%D
    exit /b 1
  )
)

if not exist "!KATA_DIR!" (
  echo [ERROR] Directory not found: !KATA_DIR!
  exit /b 1
)

call :judge_kata "!KATA_DIR!"
if errorlevel 1 (
  set "KATA_FAILED=true"
) else (
  set "KATA_FAILED=false"
)
call :show_progress
if "!STRICT!"=="true" if "!KATA_FAILED!"=="true" exit /b 1
exit /b 0

REM -- Judge a single kata directory --------------------------
:judge_kata
  set "DIR=%~1"
  for %%D in ("%DIR%") do set "KATA_NAME=%%~nxD"

  echo.
  echo Kata: !KATA_NAME!
  echo --------------------------------------------------

  if not exist "!DIR!\Solution.java" (
    echo [ERROR] !DIR!\Solution.java not found
    exit /b 1
  )
  if not exist "!DIR!\SolutionTest.java" (
    echo [ERROR] !DIR!\SolutionTest.java not found
    exit /b 1
  )

  set "TMPDIR=%TEMP%\java-kata-judge-%RANDOM%"
  mkdir "!TMPDIR!" 2>nul

  echo Compiling...
  javac -cp "!JAR!" -d "!TMPDIR!" "!DIR!\Solution.java" "!DIR!\SolutionTest.java" 2>"!TMPDIR!\errors.txt"
  if errorlevel 1 (
    echo [FAIL] Compilation failed:
    echo.
    type "!TMPDIR!\errors.txt"
    call :mark_failed "!KATA_NAME!"
    rmdir /s /q "!TMPDIR!" 2>nul
    exit /b 1
  )

  echo Compiled successfully
  echo Running tests...
  echo.

  java -jar "!JAR!" --classpath "!TMPDIR!" --scan-classpath --disable-banner --details=tree > "!TMPDIR!\output.txt" 2>&1
  if errorlevel 1 (
    for /f "usebackq delims=" %%L in ("!TMPDIR!\output.txt") do echo   %%L
    echo.
    echo --------------------------------------------------
    echo [FAIL] Tests failed
    call :mark_failed "!KATA_NAME!"
    rmdir /s /q "!TMPDIR!" 2>nul
    exit /b 1
  )

  for /f "usebackq delims=" %%L in ("!TMPDIR!\output.txt") do echo   %%L
  echo.
  echo --------------------------------------------------
  echo [ OK ] All tests passed
  call :mark_passed "!KATA_NAME!"
  rmdir /s /q "!TMPDIR!" 2>nul
  exit /b 0

REM -- Progress tracking --------------------------------------
:mark_passed
  set "KATA=%~1"
  findstr /x /c:"!KATA!" "!PROGRESS_FILE!" >nul 2>&1 || echo !KATA!>>"!PROGRESS_FILE!"
  exit /b 0

:mark_failed
  set "KATA=%~1"
  if exist "!PROGRESS_FILE!" (
    set "TMP_FILE=%TEMP%\progress_tmp_%RANDOM%.txt"
    findstr /v /x /c:"!KATA!" "!PROGRESS_FILE!" > "!TMP_FILE!" 2>nul
    if exist "!TMP_FILE!" move /y "!TMP_FILE!" "!PROGRESS_FILE!" >nul
  )
  exit /b 0

:show_progress
  set "TOTAL=0"
  set "DONE=0"
  echo.
  echo Progress:
  echo --------------------------------------------------
  if exist "!KATAS_DIR!" (
    for /d %%D in ("!KATAS_DIR!\*") do (
      set /a TOTAL+=1
      for %%D2 in ("%%D") do set "KN=%%~nxD2"
      if exist "!PROGRESS_FILE!" (
        findstr /x /c:"!KN!" "!PROGRESS_FILE!" >nul 2>&1
        if not errorlevel 1 (
          echo   [DONE] !KN!
          set /a DONE+=1
        ) else (
          echo   [    ] !KN!
        )
      ) else (
        echo   [    ] !KN!
      )
    )
  )
  echo.
  echo !DONE! / !TOTAL! katas completed
  echo.
  exit /b 0

:help
echo Usage: judge.bat [kata-dir] [--strict] [--all]
echo.
echo   kata-dir   Path to a kata directory containing Solution.java and SolutionTest.java
echo              Optional if only one kata directory exists
echo   --strict   Exit with code 1 if any test fails
echo   --all      Run all katas in the katas\ directory
echo.
echo Examples:
echo   judge.bat katas\01-fizzbuzz
echo   judge.bat katas\01-fizzbuzz --strict
echo   judge.bat --all
exit /b 0
