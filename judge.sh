#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  java-kata-judge - run JUnit tests for a Java kata
#  Usage: ./judge.sh [kata-dir] [--strict] [--all]
# ─────────────────────────────────────────────────────────────

set -euo pipefail

# ── Colors ────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

# ── Script location ───────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="$SCRIPT_DIR/lib"
KATAS_DIR="$SCRIPT_DIR/katas"
PROGRESS_FILE="$SCRIPT_DIR/.progress"

# ── Arguments ─────────────────────────────────────────────────
KATA_DIR=""
STRICT=false
RUN_ALL=false

for arg in "$@"; do
  case $arg in
    --strict) STRICT=true ;;
    --all)    RUN_ALL=true ;;
    --help|-h)
      echo -e "Usage: ./judge.sh [kata-dir] [--strict] [--all]"
      echo -e ""
      echo -e "  kata-dir   Path to a kata directory containing Solution.java and SolutionTest.java"
      echo -e "             Optional if only one kata directory exists"
      echo -e "  --strict   Exit with code 1 if any test fails (useful for CI)"
      echo -e "  --all      Run all katas in the katas/ directory and show progress"
      echo -e ""
      echo -e "Examples:"
      echo -e "  ./judge.sh katas/01-fizzbuzz"
      echo -e "  ./judge.sh katas/01-fizzbuzz --strict"
      echo -e "  ./judge.sh --all"
      exit 0
      ;;
    *)
      if [[ -z "$KATA_DIR" && ! "$arg" =~ ^-- ]]; then
        KATA_DIR="$arg"
      fi
      ;;
  esac
done

# ── Check JUnit jar ───────────────────────────────────────────
JAR=""
if [[ -d "$LIB_DIR" ]]; then
  JAR="$(find "$LIB_DIR" -name "junit-platform-console-standalone-*.jar" | sort | tail -1)"
fi

if [[ -z "$JAR" ]]; then
  echo -e "${RED}ERROR: JUnit jar not found in lib/${RESET}"
  echo -e "Download it from https://repo1.maven.org/maven2/org/junit/platform/junit-platform-console-standalone/"
  echo -e "and place it in the lib/ directory."
  exit 1
fi

# ── Progress tracking ─────────────────────────────────────────
load_progress() {
  if [[ -f "$PROGRESS_FILE" ]]; then
    cat "$PROGRESS_FILE"
  fi
}

mark_passed() {
  local kata="$1"
  local existing
  existing="$(load_progress)"
  if ! echo "$existing" | grep -qxF "$kata"; then
    echo "$kata" >> "$PROGRESS_FILE"
  fi
}

mark_failed() {
  local kata="$1"
  if [[ -f "$PROGRESS_FILE" ]]; then
    local tmp
    tmp="$(mktemp)"
    grep -vxF "$kata" "$PROGRESS_FILE" > "$tmp" || true
    mv "$tmp" "$PROGRESS_FILE"
  fi
}

# ── Judge a single kata directory ─────────────────────────────
judge_kata() {
  local dir="$1"
  local kata_name
  kata_name="$(basename "$dir")"

  echo -e ""
  echo -e "${BOLD}${CYAN}Kata: $kata_name${RESET}"
  echo -e "${CYAN}$(printf '%.0s-' {1..50})${RESET}"

  # Validate required files
  if [[ ! -f "$dir/Solution.java" ]]; then
    echo -e "${RED}ERROR: $dir/Solution.java not found${RESET}"
    return 1
  fi
  if [[ ! -f "$dir/SolutionTest.java" ]]; then
    echo -e "${RED}ERROR: $dir/SolutionTest.java not found${RESET}"
    return 1
  fi

  local tmpdir
  tmpdir="$(mktemp -d)"
  local result=0

  echo -e "${CYAN}Compiling...${RESET}"

  # Compile both source and test
  if ! javac -cp "$JAR" -d "$tmpdir" "$dir/Solution.java" "$dir/SolutionTest.java" 2>"$tmpdir/errors.txt"; then
    echo -e "${RED}Compilation failed:${RESET}"
    echo ""
    sed "s|$PWD/||g" "$tmpdir/errors.txt"
    rm -rf "$tmpdir"
    mark_failed "$kata_name"
    return 1
  fi

  echo -e "${GREEN}Compiled successfully${RESET}"
  echo -e "${CYAN}Running tests...${RESET}"
  echo ""

  # Run JUnit and capture output
  local junit_output
  local junit_exit=0
  junit_output="$(java -jar "$JAR" \
    --classpath "$tmpdir" \
    --scan-classpath \
    --disable-banner \
    --details=tree \
    2>&1)" || junit_exit=$?

  # Parse and display test results
  local passed=0
  local failed=0
  local aborted=0

  while IFS= read -r line; do
    if echo "$line" | grep -qE "^\[.*\] .*(PASSED|SUCCESSFUL)"; then
      local test_name
      test_name="$(echo "$line" | sed 's/.*\] //')"
      echo -e "  ${GREEN}PASS${RESET}  $test_name"
      (( passed++ )) || true
    elif echo "$line" | grep -qE "^\[.*\] .*(FAILED|FAILURE)"; then
      local test_name
      test_name="$(echo "$line" | sed 's/.*\] //')"
      echo -e "  ${RED}FAIL${RESET}  $test_name"
      (( failed++ )) || true
    elif echo "$line" | grep -qE "^\[.*\] .*ABORTED"; then
      local test_name
      test_name="$(echo "$line" | sed 's/.*\] //')"
      echo -e "  ${YELLOW}ABRT${RESET}  $test_name"
      (( aborted++ )) || true
    fi
  done <<< "$junit_output"

  # Extract summary line from JUnit output
  local summary_line
  summary_line="$(echo "$junit_output" | grep -E "tests (found|passed|failed|skipped)" | tail -1 || true)"

  echo ""
  echo -e "${CYAN}$(printf '%.0s-' {1..50})${RESET}"

  local total=$(( passed + failed + aborted ))

  if [[ $failed -eq 0 && $aborted -eq 0 && $total -gt 0 ]]; then
    echo -e "${GREEN}${BOLD}All $passed test(s) passed${RESET}"
    mark_passed "$kata_name"
    result=0
  elif [[ $total -eq 0 ]]; then
    # JUnit output format may differ - fall back to raw exit code
    if [[ $junit_exit -eq 0 ]]; then
      echo -e "${GREEN}${BOLD}All tests passed${RESET}"
      mark_passed "$kata_name"
      result=0
    else
      echo -e "${RED}${BOLD}Tests failed${RESET}"
      echo ""
      # Print raw output for debugging
      echo "$junit_output" | grep -v "^$" | tail -20
      mark_failed "$kata_name"
      result=1
    fi
  else
    echo -e "${RED}${BOLD}$failed of $total test(s) failed${RESET}"
    mark_failed "$kata_name"

    # Print failure details
    echo ""
    local in_failure=false
    while IFS= read -r line; do
      if echo "$line" | grep -qE "FAILED|AssertionError|Exception"; then
        in_failure=true
      fi
      if $in_failure; then
        echo -e "  ${RED}$line${RESET}"
        # Stop after a few lines of detail
        if echo "$line" | grep -qE "^\s*$"; then
          in_failure=false
        fi
      fi
    done <<< "$junit_output"

    result=1
  fi

  echo ""
  rm -rf "$tmpdir"
  return $result
}

# ── Show progress summary ─────────────────────────────────────
show_progress() {
  local all_katas=()
  local passed_katas=()

  if [[ -d "$KATAS_DIR" ]]; then
    while IFS= read -r -d '' d; do
      all_katas+=("$(basename "$d")")
    done < <(find "$KATAS_DIR" -mindepth 1 -maxdepth 1 -type d -print0 | sort -z)
  fi

  if [[ -f "$PROGRESS_FILE" ]]; then
    while IFS= read -r line; do
      [[ -n "$line" ]] && passed_katas+=("$line")
    done < "$PROGRESS_FILE"
  fi

  local total=${#all_katas[@]}
  local done_count=${#passed_katas[@]}

  echo -e ""
  echo -e "${BOLD}${CYAN}Progress: $done_count / $total kata(s) completed${RESET}"
  echo -e "${CYAN}$(printf '%.0s-' {1..50})${RESET}"

  for kata in "${all_katas[@]}"; do
    if [[ ${#passed_katas[@]} -gt 0 ]] && printf '%s\n' "${passed_katas[@]}" | grep -qxF "$kata"; then
      echo -e "  ${GREEN}[DONE]${RESET}  $kata"
    else
      echo -e "  ${RED}[    ]${RESET}  $kata"
    fi
  done
  echo ""
}

# ── Run all katas ─────────────────────────────────────────────
run_all() {
  if [[ ! -d "$KATAS_DIR" ]]; then
    echo -e "${RED}ERROR: katas/ directory not found${RESET}"
    exit 1
  fi

  local dirs=()
  while IFS= read -r -d '' d; do
    dirs+=("$d")
  done < <(find "$KATAS_DIR" -mindepth 1 -maxdepth 1 -type d -print0 | sort -z)

  if [[ ${#dirs[@]} -eq 0 ]]; then
    echo -e "${YELLOW}No kata directories found in katas/${RESET}"
    exit 0
  fi

  local any_failed=false

  for dir in "${dirs[@]}"; do
    judge_kata "$dir" || any_failed=true
  done

  show_progress

  if $any_failed && $STRICT; then
    exit 1
  fi
}

# ── Main ──────────────────────────────────────────────────────
if $RUN_ALL; then
  run_all
  exit 0
fi

# Auto-detect kata dir if not provided
if [[ -z "$KATA_DIR" ]]; then
  if [[ ! -d "$KATAS_DIR" ]]; then
    echo -e "${RED}ERROR: No kata directory specified and katas/ not found${RESET}"
    echo -e "Usage: ./judge.sh [kata-dir] [--all]"
    exit 1
  fi

  mapfile -t found < <(find "$KATAS_DIR" -mindepth 1 -maxdepth 1 -type d | sort)

  if [[ ${#found[@]} -eq 1 ]]; then
    KATA_DIR="${found[0]}"
  elif [[ ${#found[@]} -eq 0 ]]; then
    echo -e "${RED}ERROR: No kata directories found in katas/${RESET}"
    exit 1
  else
    echo -e "${YELLOW}Multiple kata directories found. Please specify one:${RESET}"
    printf '  %s\n' "${found[@]}"
    exit 1
  fi
fi

# Validate the directory exists
if [[ ! -d "$KATA_DIR" ]]; then
  echo -e "${RED}ERROR: Directory not found: $KATA_DIR${RESET}"
  exit 1
fi

exit_code=0
judge_kata "$KATA_DIR" || exit_code=$?

show_progress

if [[ $exit_code -ne 0 ]] && $STRICT; then
  exit 1
fi
