#!/usr/bin/env bash
# Seeded-violation tests for scripts/spec-audit.py: a gate that cannot fail is
# not a gate. Repo-mode fixtures run from their own directory, as `make audit`
# does. Registry-mode fixtures are offline (no --remote).
# Usage: bash scripts/tests/test-spec-audit.sh
set -u
REPO=$(cd "$(dirname "$0")/../.." && pwd)
AUDIT="$REPO/scripts/spec-audit.py"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
PASS=0 FAILS=0
D=""

ok()  { PASS=$((PASS + 1)); }
bad() { FAILS=$((FAILS + 1)); echo "FAIL: $*"; }

new_case() { D="$TMP/$1"; mkdir -p "$D"; }

clean_tree() {
  printf '# Fixture\n\n## Where the truth lives\n\n| Concern | File |\n| ------- | --------- |\n| Spec    | `SPEC.md` |\n' > "$D/AGENTS.md"
  printf '# Fixture spec\n\n> **Status: CURRENT (v1.0.0).**\n\n**Oracle:** golden.txt\n\nOne rule.\n' > "$D/SPEC.md"
  printf '# Fixture\n\n- [SPEC](SPEC.md)\n' > "$D/llms.txt"
  printf '1\n' > "$D/golden.txt"
}

run_case() {  # name want_rc pattern -- argv...
  local name=$1 want=${2:-} pat=${3:-}; shift 3
  local out rc
  out=$(cd "$D" && python3 "$AUDIT" "$@" 2>&1)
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

# --- repo mode -------------------------------------------------------------
new_case clean; clean_tree
run_case clean 0 "" --repo . --tier s

new_case nocon
run_case nocon 1 "no AGENTS.md or README.md" --repo . --tier s

new_case nohead; printf '# Fixture\n' > "$D/AGENTS.md"; printf '# L\n' > "$D/llms.txt"
run_case nohead 1 "missing '## Where the truth lives' heading" --repo . --tier s

new_case badpath
printf '# F\n\n## Where the truth lives\n\n| Concern | File |\n| ------- | ------------ |\n| X       | `MISSING.md` |\n' > "$D/AGENTS.md"
printf '# L\n' > "$D/llms.txt"
run_case badpath 1 "truth-table path missing: MISSING.md" --repo . --tier s

new_case nooracle; clean_tree; printf '# Fixture spec\n\nOne rule.\n' > "$D/SPEC.md"
run_case nooracle 1 "no 'Oracle:' or 'No-oracle:' line" --repo . --tier s

new_case nollms; clean_tree; rm "$D/llms.txt"
run_case nollms 1 "llms.txt missing" --repo . --tier s

# At k the same condition is advisory until 2027-04, so only the message is
# asserted, not the exit code.
new_case nollmsk; clean_tree; rm "$D/llms.txt"
run_case nollmsk "" "llms.txt missing" --repo . --tier k

new_case llmstodo; clean_tree; printf '# L\n\nTODO: fill\n' > "$D/llms.txt"
run_case llmstodo 1 "llms.txt contains placeholders" --repo . --tier s

# Freshness (git-dependent): llms.txt committed before the newest spec
# commit, strict mode turns the advisory into a failure.
new_case fresh; clean_tree
(
  cd "$D" || exit 1
  git init -q .
  git add AGENTS.md llms.txt SPEC.md
  GIT_AUTHOR_DATE=2026-01-01T00:00:00 GIT_COMMITTER_DATE=2026-01-01T00:00:00 \
    git -c user.email=t@t -c user.name=t commit -qm one -- AGENTS.md llms.txt
  GIT_AUTHOR_DATE=2026-01-02T00:00:00 GIT_COMMITTER_DATE=2026-01-02T00:00:00 \
    git -c user.email=t@t -c user.name=t commit -qm two -- SPEC.md
)
run_case fresh 1 "predates the newest spec/contract commit" --repo . --tier s --strict-freshness

# --- registry mode ---------------------------------------------------------
new_case reggood
cat > "$D/estate.yml" <<'YAML'
repos:
  fixture-repo:
    docs:
      tier: s
      specs: [docs/SPEC.md]
      truth_table: AGENTS.md
      llms_txt: true
      status: current
      last_audit: "2026-12-01"
YAML
run_case reggood 0 "" --registry estate.yml

new_case regfield
cat > "$D/estate.yml" <<'YAML'
repos:
  fixture-repo:
    docs:
      tier: s
      status: current
      last_audit: "2026-12-01"
      colour: blue
YAML
run_case regfield 1 "unknown docs fields" --registry estate.yml

new_case regtier
cat > "$D/estate.yml" <<'YAML'
repos:
  fixture-repo:
    docs:
      tier: x
      status: current
      last_audit: "2026-12-01"
YAML
run_case regtier 1 "tier 'x' not in" --registry estate.yml

new_case regfuture
cat > "$D/estate.yml" <<'YAML'
repos:
  fixture-repo:
    docs:
      tier: s
      status: current
      last_audit: "2099-01-01"
YAML
run_case regfuture 1 "last_audit is in the future" --registry estate.yml

new_case regempty; printf 'repos: {}\n' > "$D/estate.yml"
run_case regempty 1 "no 'repos:' entries" --registry estate.yml

new_case regnodocs; printf 'repos:\n  fixture-repo: {}\n' > "$D/estate.yml"
run_case regnodocs 0 "no docs block" --registry estate.yml

echo "test-spec-audit: $PASS passed, $FAILS failed"
[ "$FAILS" -eq 0 ]
