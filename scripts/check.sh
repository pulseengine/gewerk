#!/usr/bin/env bash
# The checks of this repository. Run from its root:
#   scripts/check.sh requirements   rivet validate on artifacts/
#   scripts/check.sh model          spar analyze on every system in the models
# An exit code alone isn't trusted: each check also counts what it looked at,
# and nothing checked is red (SC-3). Needs jq. Runs on bash 3.2.
set -euo pipefail

RIVET=${RIVET:-rivet}
SPAR=${SPAR:-spar}

red() { echo "RED: $*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || red "tool not found: $1"; }

requirements() {
  need "$RIVET"
  local written loaded out rc=0
  written=$(find artifacts -name '*.yaml' -exec cat {} + | grep -cE '^ *- id: ' || true)
  [ "$written" -gt 0 ] || red "no artifacts written in artifacts/, nothing to check"
  out=$("$RIVET" validate --format json) || rc=$?
  jq -e 'has("errors") and has("warnings") and has("result")' >/dev/null <<<"$out" \
    || red "rivet validate gave no result (exit $rc)"
  jq -r '.diagnostics[] | select(.severity != "info") | "\(.severity): \(.artifact_id): \(.message)"' <<<"$out"
  jq -e '.result == "PASS" and .errors == 0 and .warnings == 0' >/dev/null <<<"$out" \
    || red "rivet validate: $(jq -r '"\(.errors) errors, \(.warnings) warnings"' <<<"$out")"
  [ "$rc" -eq 0 ] || red "rivet validate ended with exit $rc"
  loaded=$("$RIVET" list --format json | jq '.count')
  [ "$loaded" = "$written" ] || red "rivet loaded $loaded artifacts, but $written are written"
  echo "GREEN: rivet validate: $loaded of $written artifacts, 0 errors, 0 warnings"
}

systems=0
parts=0

# One group of AADL files that belong together.
group() {
  local f roots written root out rc n
  for f in "$@"; do
    [ -s "$f" ] || red "missing or empty model file: $f"
  done
  "$SPAR" parse "$@" || red "spar parse: $*"
  roots=$("$SPAR" items --format json "$@" | jq -r \
    '.[] | .name as $p | .component_impls[] | select(.category == "system") | "\($p)::\(.name)"')
  written=$(cat "$@" | grep -cE '^ *system implementation ' || true)
  n=$(grep -c . <<<"$roots" || true)
  [ "$written" -gt 0 ] || red "no system implementation in: $*"
  [ "$n" = "$written" ] || red "spar found $n systems, but $written are written in: $*"
  for root in $roots; do
    rc=0
    out=$("$SPAR" analyze --root "$root" --format json "$@") || rc=$?
    jq -e '(.diagnostics | type == "array") and (.instance | type == "object")' >/dev/null <<<"$out" \
      || red "spar analyze $root gave no result (exit $rc)"
    # A property spar can't look up is only a warning there. Here it is red,
    # because it means "not checked".
    jq -r '.diagnostics[] | select(.severity == "error" or .analysis == "property_sets")
      | "\(.severity): \(.path | join("/")): \(.message)"' <<<"$out"
    jq -e '[.diagnostics[] | select(.severity == "error" or .analysis == "property_sets")] == []' \
      >/dev/null <<<"$out" || red "spar analyze $root"
    [ "$rc" -eq 0 ] || red "spar analyze $root ended with exit $rc"
    n=$(jq '[.instance | recurse(.children[]?)] | length - 1' <<<"$out")
    [ "$n" -gt 0 ] || red "$root has no parts, nothing was checked"
    echo "$root: $n parts, 0 errors, $(jq '[.diagnostics[] | select(.severity == "warning")] | length' <<<"$out") warnings"
    systems=$((systems + 1))
    parts=$((parts + n))
  done
}

model() {
  need "$SPAR"
  local dir example found
  local checked=(model/*.aadl)
  group "${checked[@]}"
  for dir in examples/*/; do
    example=("$dir"*.aadl)
    group model/pe_build.aadl "${example[@]}"
    checked+=("${example[@]}")
  done
  found=$(find . -name '*.aadl' -not -path './target/*' | grep -c .)
  [ "${#checked[@]}" -eq "$found" ] || red "$found model files exist, but only ${#checked[@]} were checked"
  echo "GREEN: spar analyze: $found files, $systems systems, $parts parts, 0 errors"
}

need jq
case "${1:-}" in
  requirements) requirements ;;
  model) model ;;
  *) red "usage: scripts/check.sh requirements|model" ;;
esac
