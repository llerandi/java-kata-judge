#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  java-kata-judge test suite
#  Tests the judge infrastructure, not kata solutions.
# ─────────────────────────────────────────────────────────────

set -euo pipefail

PASS=0
FAIL=0

ok() {
  echo "  [ OK ] $1"
  (( PASS++ )) || true
}

fail() {
  echo "  [FAIL] $1"
  (( FAIL++ )) || true
}

echo ""
echo "Running judge test suite..."
echo "--------------------------------------------------"

# Test 1: passing kata exits 0 without --strict
bash judge.sh tests/passing > /dev/null 2>&1 \
  && ok "passing kata: exits 0" \
  || fail "passing kata: exits 0"

# Test 2: passing kata exits 0 with --strict
bash judge.sh tests/passing --strict > /dev/null 2>&1 \
  && ok "passing kata: exits 0 with --strict" \
  || fail "passing kata: exits 0 with --strict"

# Test 3: failing kata exits non-zero with --strict
bash judge.sh tests/failing --strict > /dev/null 2>&1 \
  && fail "failing kata: exits 1 with --strict" \
  || ok "failing kata: exits 1 with --strict"

# Test 4: failing kata exits 0 without --strict
bash judge.sh tests/failing > /dev/null 2>&1 \
  && ok "failing kata: exits 0 without --strict" \
  || fail "failing kata: exits 0 without --strict"

# Test 5: missing directory exits non-zero
bash judge.sh tests/nonexistent > /dev/null 2>&1 \
  && fail "missing directory: exits non-zero" \
  || ok "missing directory: exits non-zero"

# Test 6: --help exits 0
bash judge.sh --help > /dev/null 2>&1 \
  && ok "--help: exits 0" \
  || fail "--help: exits 0"

echo "--------------------------------------------------"
echo ""

if [[ $FAIL -eq 0 ]]; then
  echo "All $PASS test(s) passed"
  echo ""
  exit 0
else
  echo "$FAIL of $(( PASS + FAIL )) test(s) failed"
  echo ""
  exit 1
fi
