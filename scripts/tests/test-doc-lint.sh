#!/usr/bin/env bash
# Seeded-violation tests for scripts/doc-lint.sh: a gate that cannot fail is
# not a gate. Each case builds a fixture tree, runs the gate, and asserts the
# verdict and (where useful) the message.
# Usage: bash scripts/tests/test-doc-lint.sh
set -u
REPO=$(cd "$(dirname "$0")/../.." && pwd)
LINT="$REPO/scripts/doc-lint.sh"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
PASS=0 FAILS=0
D=""

ok()  { PASS=$((PASS + 1)); }
bad() { FAILS=$((FAILS + 1)); echo "FAIL: $*"; }

new_case() { D="$TMP/$1"; mkdir -p "$D"; }

# Minimal tree that passes every tier-s check.
clean_tree() {
  printf '# Fixture\n\n## Where the truth lives\n\n| Concern | File      |\n| ------- | --------- |\n| Spec    | `SPEC.md` |\n' > "$D/AGENTS.md"
  printf '# Fixture spec\n\n> **Status: CURRENT (v1.0.0).**\n\n**Oracle:** golden.txt\n\nOne rule.\n' > "$D/SPEC.md"
  printf '# Fixture\n\n- [SPEC](SPEC.md)\n' > "$D/llms.txt"
  printf '1\n' > "$D/golden.txt"
  printf '# Fixture\n' > "$D/README.md"
}

run_case() {  # name want_rc pattern tier [extra-arg]
  local name=$1 want=${2:-} pat=${3:-} tier=$4 extra=${5:-}
  local out rc
  out=$(cd "$D" && "$LINT" "$tier" $extra 2>&1)
  rc=$?
  if [ -n "$want" ] && [ "$rc" -ne "$want" ]; then
    bad "$name: exit $rc, want $want. Output: $(printf '%s' "$out" | tail -3 | tr '\n' ' ')"
    return
  fi
  if [ -n "$pat" ] && ! printf '%s' "$out" | grep -qF "$pat"; then
    bad "$name: missing '$pat'. Output: $(printf '%s' "$out" | tail -3 | tr '\n' ' ')"
    return
  fi
  ok
}

EM=$(printf '\342\200\224')

new_case clean;      clean_tree
run_case clean 0 "" s

new_case emdash;     printf '# Bad\n\nText %s more.\n' "$EM" > "$D/bad.md"
run_case emdash 1 "em-dash present" d

new_case frozen;     printf '# F\n\n> **Status: FROZEN.**\n' > "$D/frozen.md"
run_case frozen 1 "FROZEN stamp without ISO date" d

new_case superseded; printf '# S\n\n> **Status: SUPERSEDED.**\n' > "$D/sup.md"
run_case superseded 1 "SUPERSEDED stamp without successor" d

# A stamp inside a fenced example must not trip the checker (2026-11-16
# incident regression).
new_case fence;      printf '# F\n\n```markdown\n> **Status: FROZEN**\n```\n' > "$D/fenced.md"
run_case fence 0 "" d

new_case notable;    printf '# No table\n' > "$D/AGENTS.md"; printf '# L\n' > "$D/llms.txt"
run_case notable 1 "truth table has no path rows" s

new_case badpath
printf '# F\n\n## Where the truth lives\n\n| Concern | File |\n|---|---|\n| X | `MISSING.md` |\n' > "$D/AGENTS.md"
printf '# L\n' > "$D/llms.txt"
run_case badpath 1 "truth-table path missing: MISSING.md" s

new_case nollms;     clean_tree; rm "$D/llms.txt"
run_case nollms 1 "llms.txt missing" s

new_case llmstodo;   clean_tree; printf '# L\n\nTODO: fill\n' > "$D/llms.txt"
run_case llmstodo 1 "llms.txt contains placeholders" s

new_case nooracle;   clean_tree; printf '# Fixture spec\n\nOne rule.\n' > "$D/SPEC.md"
run_case nooracle 1 "no 'Oracle:' or 'No-oracle:' line" s

# The REQ cross-check is advisory before 2027-01-01 and blocking after, so
# only the message is asserted, not the exit code.
new_case reqorphan;  clean_tree
printf '# Fixture spec\n\n> **Status: CURRENT (v1.0.0).**\n\n**Oracle:** golden.txt\n\n| REQ | Statement | Verified by |\n|---|---|---|\n| REQ-FIX-001 | It works | test_one |\n' > "$D/SPEC.md"
run_case reqorphan "" "no code tag" s --req-check

# A REQ id quoted inside backticks is a definition, not a requirement
# (REQ-WIRE-001 false positive, 2026-12-27).
new_case reqcodespan; clean_tree
printf '# Fixture spec\n\n> **Status: CURRENT (v1.0.0).**\n\n**Oracle:** golden.txt\n\nIds look like `REQ-EXM-001`.\n' > "$D/SPEC.md"
run_absent reqcodespan 0 "REQ-EXM-001" s --req-check

echo "test-doc-lint: $PASS passed, $FAILS failed"
[ "$FAILS" -eq 0 ]
