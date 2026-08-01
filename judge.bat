@echo off
REM ─────────────────────────────────────────────────────────────
REM  java-kata-judge - run JUnit tests for a Java kata (Windows)
REM  Usage: judge.bat [kata-dir] [--strict] [--all]
REM ─────────────────────────────────────────────────────────────

setlocal EnableDelayedExpansion

set "KATA_DIR="
set "STRICT=false"
set "RUN_ALL=false"
set "SCRIPT_DIR=%~dp0"
set "KATAS_DIR=%SCRIPT_DIR%katas"
set "LIB_DIR=%SCRIPT_DIR%lib"
set "PROGRESS_FILE=%SCRIPT_DIR%.progress"

REM ── Parse arguments ───────────────────────────────────────────
for %%A in (%*) do (
  if "%%A"=="--strict" set "STRICT=true"
  if "%%A"=="--all"    set "RUN_ALL=true"
  if "%%A"=="--help"   goto :help
  if "%%A"=="-h"       goto :help
  if not "%%A"=="--strict" if not "%%A"=="--all" if not "%%A"=="--help" if not "%%A"=="-h" (
    if "!KATA_DIR!"=="" set "KATA_DIR=%%A"
  )
)

REM ── Find JUnit jar ────────────────────────────────────────────
set "JAR="
for %%F in ("%LIB_DIR%\junit-platform-console-standalone-*.jar") do (
  set "JAR=%%F"
)

if "!JAR!"=="" (
  echo [ERROR] JUnit jar not found in lib\
  echo Download it from https://repo1.maven.org/maven2/org/junit/platform/junit-platform-console-standalone/
  echo and place it in the lib\ directory.
  exit /b 1
)

REM ── Run all katas ─────────────────────────────────────────────
if "%RUN_ALL%"=="true" (
  if not exist "%KATAS_DIR%" (
    echo [ERROR] katas\ directory not found
    exit /b 1
  )
  set "ANY_FAILED=false"
  for /d %%D in ("%KATAS_DIR%\*") do (
    call :judge_kata "%%D"
    if errorlevel 1 set "ANY_FAILED=true"
  )
  call :show_progress
  if "!ANY_FAILED!"=="true" if "%STRICT%"=="true" exit /b 1
  exit /b 0
)

REM ── Auto-detect kata dir ─────────────────────────────────────
if "%KATA_DIR%"=="" (
  if not exist "%KATAS_DIR%" (
    echo [ERROR] No kata directory specified and katas\ not found
    echo Usage: judge.bat [kata-dir] [--all]
    exit /b 1
  )
  set "COUNT=0"
  set "FOUND_DIR="
  for /d %%D in ("%KATAS_DIR%\*") do (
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
    for /d %%D in ("%KATAS_DIR%\*") do echo   %%D
    exit /b 1
  )
)

if not exist "%KATA_DIR%" (
  echo [ERROR] Directory not found: %KATA_DIR%
  exit /b 1
)

call :judge_kata "%KATA_DIR%"
set KATA_EXIT=%ERRORLEVEL%
call :show_progress
if "%STRICT%"=="true" if "!KATA_EXIT!" NEQ "0" exit /b 1
exit /b 0

REM ── Judge a single kata directory ─────────────────────────────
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
    rmdir /s /q "!TMPDIR!"
    call :mark_failed "!KATA_NAME!"
    exit /b 1
  )

  echo Compiled successfully
  echo Running tests...
  echo.

  java -jar "!JAR!" --classpath "!TMPDIR!" --scan-classpath --disable-banner --details=tree > "!TMPDIR!\output.txt" 2>&1
  set JUNIT_EXIT=!ERRORLEVEL!

  REM Display test results
  set "PASSED=0"
  set "FAILED_COUNT=0"
  for /f "usebackq delims=" %%L in ("!TMPDIR!\output.txt") do (
    set "LINE=%%L"
    echo !LINE! | findstr /i "PASSED SUCCESSFUL" >nul && (
      echo   [ OK ] %%L
      set /a PASSED+=1
    )
    echo !LINE! | findstr /i "FAILED FAILURE" >nul && (
      echo   [FAIL] %%L
      set /a FAILED_COUNT+=1
    )
  )

  echo.
  echo --------------------------------------------------

  if "!FAILED_COUNT!"=="0" (
    if !JUNIT_EXIT! EQU 0 (
      echo [ OK ] All !PASSED! test(s) passed
      call :mark_passed "!KATA_NAME!"
      rmdir /s /q "!TMPDIR!"
      exit /b 0
    ) else (
      echo [FAIL] Tests failed
      type "!TMPDIR!\output.txt"
      call :mark_failed "!KATA_NAME!"
      rmdir /s /q "!TMPDIR!"
      exit /b 1
    )
  ) else (
    echo [FAIL] !FAILED_COUNT! test(s) failed
    call :mark_failed "!KATA_NAME!"
    rmdir /s /q "!TMPDIR!"
    exit /b 1
  )

REM ── Progress tracking ─────────────────────────────────────────
:mark_passed
  set "KATA=%~1"
  findstr /x /c:"!KATA!" "!PROGRESS_FILE!" >nul 2>&1 || echo !KATA!>>"!PROGRESS_FILE!"
  exit /b 0

:mark_failed
  set "KATA=%~1"
  if exist "!PROGRESS_FILE!" (
    set "TMP_FILE=%TEMP%\progress_tmp_%RANDOM%.txt"
    findstr /v /x /c:"!KATA!" "!PROGRESS_FILE!" > "!TMP_FILE!" 2>nul || type nul > "!TMP_FILE!"
    move /y "!TMP_FILE!" "!PROGRESS_FILE!" >nul
  )
  exit /b 0

:show_progress
  set "TOTAL=0"
  set "DONE=0"
  echo.
  echo Progress:
  echo --------------------------------------------------
  if exist "%KATAS_DIR%" (
    for /d %%D in ("%KATAS_DIR%\*") do (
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
  echo !DONE! / !TOTAL! kata(s) completed
  echo.
  exit /b 0

:help
echo Usage: judge.bat [kata-dir] [--strict] [--all]
echo.
echo   kata-dir   Path to a kata directory (e.g. katas\01-fizzbuzz)
echo   --strict   Exit with code 1 if any test fails
echo   --all      Run all katas in the katas\ directory
echo.
echo Examples:
echo   judge.bat katas\01-fizzbuzz
echo   judge.bat katas\01-fizzbuzz --strict
echo   judge.bat --all
exit /b 0
