@echo off
REM ---------------------------------------------------------
REM  java-kata-judge test suite (Windows)
REM  Tests the judge infrastructure, not kata solutions.
REM ---------------------------------------------------------

setlocal EnableDelayedExpansion

set "PASS=0"
set "FAIL=0"

echo.
echo Running judge test suite...
echo --------------------------------------------------

REM Test 1: passing kata exits 0 without --strict
set "TLOG=%TEMP%\judge_test1.txt"
cmd /c judge.bat tests\passing > "!TLOG!" 2>&1
set "EC=%ERRORLEVEL%"
if "!EC!"=="0" (
  echo   [ OK ] passing kata: exits 0
  set /a PASS+=1
) else (
  echo   [FAIL] passing kata: exits 0 (got exit code !EC!)
  type "!TLOG!"
  set /a FAIL+=1
)

REM Test 2: passing kata exits 0 with --strict
set "TLOG=%TEMP%\judge_test2.txt"
cmd /c judge.bat tests\passing --strict > "!TLOG!" 2>&1
set "EC=%ERRORLEVEL%"
if "!EC!"=="0" (
  echo   [ OK ] passing kata: exits 0 with --strict
  set /a PASS+=1
) else (
  echo   [FAIL] passing kata: exits 0 with --strict (got exit code !EC!)
  type "!TLOG!"
  set /a FAIL+=1
)

REM Test 3: failing kata exits non-zero with --strict
set "TLOG=%TEMP%\judge_test3.txt"
cmd /c judge.bat tests\failing --strict > "!TLOG!" 2>&1
set "EC=%ERRORLEVEL%"
if "!EC!" NEQ "0" (
  echo   [ OK ] failing kata: exits 1 with --strict
  set /a PASS+=1
) else (
  echo   [FAIL] failing kata: exits 1 with --strict (got exit code !EC!)
  type "!TLOG!"
  set /a FAIL+=1
)

REM Test 4: failing kata exits 0 without --strict
set "TLOG=%TEMP%\judge_test4.txt"
cmd /c judge.bat tests\failing > "!TLOG!" 2>&1
set "EC=%ERRORLEVEL%"
if "!EC!"=="0" (
  echo   [ OK ] failing kata: exits 0 without --strict
  set /a PASS+=1
) else (
  echo   [FAIL] failing kata: exits 0 without --strict (got exit code !EC!)
  type "!TLOG!"
  set /a FAIL+=1
)

REM Test 5: missing directory exits non-zero
set "TLOG=%TEMP%\judge_test5.txt"
cmd /c judge.bat tests\nonexistent > "!TLOG!" 2>&1
set "EC=%ERRORLEVEL%"
if "!EC!" NEQ "0" (
  echo   [ OK ] missing directory: exits non-zero
  set /a PASS+=1
) else (
  echo   [FAIL] missing directory: exits non-zero (got exit code !EC!)
  type "!TLOG!"
  set /a FAIL+=1
)

echo --------------------------------------------------
echo.

if "!FAIL!"=="0" (
  echo All !PASS! tests passed
  echo.
  exit /b 0
) else (
  set /a TOTAL=PASS+FAIL
  echo !FAIL! of !TOTAL! tests failed
  echo.
  exit /b 1
)
