@echo off
REM ─────────────────────────────────────────────────────────────
REM  java-kata-judge test suite (Windows)
REM  Tests the judge infrastructure, not kata solutions.
REM ─────────────────────────────────────────────────────────────

setlocal EnableDelayedExpansion

set "PASS=0"
set "FAIL=0"

echo.
echo Running judge test suite...
echo --------------------------------------------------

REM Test 1: passing kata exits 0 without --strict
cmd /c judge.bat tests\passing >nul 2>&1
if not errorlevel 1 (
  echo   [ OK ] passing kata: exits 0
  set /a PASS+=1
) else (
  echo   [FAIL] passing kata: exits 0
  set /a FAIL+=1
)

REM Test 2: passing kata exits 0 with --strict
cmd /c judge.bat tests\passing --strict >nul 2>&1
if not errorlevel 1 (
  echo   [ OK ] passing kata: exits 0 with --strict
  set /a PASS+=1
) else (
  echo   [FAIL] passing kata: exits 0 with --strict
  set /a FAIL+=1
)

REM Test 3: failing kata exits non-zero with --strict
cmd /c judge.bat tests\failing --strict >nul 2>&1
if errorlevel 1 (
  echo   [ OK ] failing kata: exits 1 with --strict
  set /a PASS+=1
) else (
  echo   [FAIL] failing kata: exits 1 with --strict
  set /a FAIL+=1
)

REM Test 4: failing kata exits 0 without --strict
cmd /c judge.bat tests\failing >nul 2>&1
if not errorlevel 1 (
  echo   [ OK ] failing kata: exits 0 without --strict
  set /a PASS+=1
) else (
  echo   [FAIL] failing kata: exits 0 without --strict
  set /a FAIL+=1
)

REM Test 5: missing directory exits non-zero
cmd /c judge.bat tests\nonexistent >nul 2>&1
if errorlevel 1 (
  echo   [ OK ] missing directory: exits non-zero
  set /a PASS+=1
) else (
  echo   [FAIL] missing directory: exits non-zero
  set /a FAIL+=1
)

echo --------------------------------------------------
echo.

if "!FAIL!"=="0" (
  echo All !PASS! test(s) passed
  echo.
  exit /b 0
) else (
  set /a TOTAL=PASS+FAIL
  echo !FAIL! of !TOTAL! test(s) failed
  echo.
  exit /b 1
)
