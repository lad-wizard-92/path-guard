#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/bin/path_guard.sh"
CONFIG="$ROOT/config/path_guard.toml"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fail() {
  printf 'not ok - %s\n' "$1" >&2
  exit 1
}

pass() {
  printf 'ok - %s\n' "$1"
}

mkdir -p "$TMP/one" "$TMP/two"

got="$(PATH="$TMP/one:$TMP/two:$TMP/one" "$SCRIPT" --config "$CONFIG" --quiet)"
[[ "$got" == "$TMP/one:$TMP/two" ]] || fail "deduplicates while preserving order"
pass "deduplicates while preserving order"

warn="$(PATH="$TMP/one:$TMP/missing" "$SCRIPT" --config "$CONFIG" 2>&1 >/dev/null || true)"
[[ "$warn" == *"missing directory"* ]] || fail "warns about missing directories"
pass "warns about missing directories"

cat > "$TMP/drop.toml" <<'TOML'
[path_guard]
drop_missing = true
quiet = true
TOML
got="$(PATH="$TMP/one:$TMP/missing" "$SCRIPT" --config "$TMP/drop.toml")"
[[ "$got" == "$TMP/one" ]] || fail "drops missing directories when configured"
pass "drops missing directories when configured"

got="$(PATH="$TMP/one" "$SCRIPT" --config "$CONFIG" --export)"
[[ "$got" == export\ PATH=* ]] || fail "prints an export line"
pass "prints an export line"

if PATH="$TMP/one:$TMP/one" "$SCRIPT" --config "$CONFIG" --check --quiet; then
  fail "check mode detects duplicate entries"
fi
pass "check mode detects duplicate entries"

if PATH="$TMP/one" "$SCRIPT" --config "$CONFIG" --check --quiet; then
  pass "check mode accepts a clean PATH"
else
  fail "check mode accepts a clean PATH"
fi

printf 'all tests passed\n'
