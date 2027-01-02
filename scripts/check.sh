#!/usr/bin/env bash
# The checks of this repository. Run from its root:
#   scripts/check.sh requirements   rivet validate on artifacts/
#   scripts/check.sh model          spar analyze on every system in the models
#   scripts/check.sh parts          every part with steps has a requirement, and back
# An exit code alone isn't trusted: each check also counts what it looked at,
# and nothing checked is red (SC-3). The example is a project of its own, with its
# own requirements. Needs jq. Runs on bash 3.2.
set -euo pipefail

RIVET=${RIVET:-rivet}
SPAR=${SPAR:-spar}

red() { echo "RED: $*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || red "tool not found: $1"; }

requirements() {
  need "$RIVET"
  local dir
  for dir in . examples/*/; do
    (cd "$dir" && validate "$dir")
  done
}

validate() {
  local written loaded out rc=0
  written=$(find artifacts -name '*.yaml' -exec cat {} + | grep -cE '^ *- id: ' || true)
  [ "$written" -gt 0 ] || red "no artifacts written in $1, nothing to check"
  out=$("$RIVET" validate --format json) || rc=$?
  jq -e 'has("errors") and has("warnings") and has("result")' >/dev/null <<<"$out" \
    || red "rivet validate gave no result (exit $rc)"
  jq -r '.diagnostics[] | select(.severity != "info") | "\(.severity): \(.artifact_id): \(.message)"' <<<"$out"
  jq -e '.result == "PASS" and .errors == 0 and .warnings == 0' >/dev/null <<<"$out" \
    || red "rivet validate: $(jq -r '"\(.errors) errors, \(.warnings) warnings"' <<<"$out")"
  [ "$rc" -eq 0 ] || red "rivet validate ended with exit $rc"
  loaded=$("$RIVET" list --format json | jq '.count')
  [ "$loaded" = "$written" ] || red "rivet loaded $loaded artifacts, but $written are written"
  echo "GREEN: rivet validate in $1: $loaded of $written artifacts, 0 errors, 0 warnings"
}

systems=0
parts=0

# The systems in a group of files, as spar names them.
roots() {
  "$SPAR" items --format json "$@" | jq -r \
    '.[] | .name as $p | .component_impls[] | select(.category == "system") | "\($p)::\(.name)"'
}

# One group of AADL files that belong together.
group() {
  local f found written root out rc n
  for f in "$@"; do
    [ -s "$f" ] || red "missing or empty model file: $f"
  done
  "$SPAR" parse "$@" || red "spar parse: $*"
  found=$(roots "$@")
  written=$(cat "$@" | grep -cE '^ *system implementation ' || true)
  n=$(grep -c . <<<"$found" || true)
  [ "$written" -gt 0 ] || red "no system implementation in: $*"
  [ "$n" = "$written" ] || red "spar found $n systems, but $written are written in: $*"
  for root in $found; do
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

# In rivet, an aadl-component with allocated-from links says which requirements
# a part has. rivet validate finds an unknown requirement. It can't see a part
# that is missing altogether, so the two lists are compared here.
allocated() {
  local dir=$1 root wanted="" entries id n
  shift
  for root in $(roots "$@"); do
    wanted="$wanted $("$SPAR" instance --root "$root" --format json "$@" 2>/dev/null | jq -r '
      .instance // . | recurse(.children[]?)
      | select((.typed_properties["PE_Build::Steps"].items // []) != [])
      | "AADL-\(.package)-\(.impl_name as $i | if $i then "\(.type_name).\($i)" else .type_name end)"')"
  done
  entries=$(cd "$dir" && "$RIVET" list --type aadl-component --format json | jq -r '
    .artifacts[] | "\(.id) \([.links[] | select(.type == "allocated-from")] | length)"')
  # shellcheck disable=SC2086 # one id per word
  wanted=$(printf '%s\n' $wanted | sort -u)
  [ -n "$wanted" ] || red "no part with steps in $dir, nothing to check"
  for id in $wanted; do
    n=$(awk -v id="$id" '$1 == id { print $2 }' <<<"$entries")
    [ "${n:-0}" -gt 0 ] || red "$id has steps in the model, but no requirement in rivet"
    echo "$id: $n requirements"
  done
  while read -r id n; do
    grep -qxF -- "$id" <<<"$wanted" || red "$id is in rivet, but no part with steps in the model"
  done <<<"$entries"
}

# Every requirement has a part, or stands with a reason in the project's
# no-part.json. An entry that isn't needed any more is red too.
exceptions() {
  local dir=$1 all exempt='[]' problems
  [ ! -e "$dir/no-part.json" ] || exempt=$(jq -ce 'if type == "array" then . else error("not a list") end' "$dir/no-part.json") \
    || red "$dir/no-part.json can't be read"
  all=$(cd "$dir" && "$RIVET" list --format json)
  problems=$(jq -r --argjson exempt "$exempt" '
    [.artifacts[] | select(.type == "requirement").id] as $reqs
    | [.artifacts[] | select(.type == "aadl-component").links[] | select(.type == "allocated-from").target] as $have
    | [$exempt[].id] as $ids
    | ($exempt[] | select((.reason | type) != "string" or (.reason | test("\\S") | not)) | "\(.id) has an exception without a reason"),
      ($ids[] | select(IN($have[])) | "\(.) has an exception, but also a part"),
      ($ids - $reqs | .[] | "\(.) has an exception, but rivet has no such requirement"),
      ($reqs - $have - $ids | .[] | "\(.) has no part and no exception")' <<<"$all")
  [ -z "$problems" ] || red "$problems"
  echo "$dir: $(jq 'length' <<<"$exempt") requirements without a part, with a reason"
}

parts() {
  need "$SPAR"
  need "$RIVET"
  local dir
  allocated . model/*.aadl
  exceptions .
  for dir in examples/*/; do
    allocated "$dir" model/pe_build.aadl "$dir"*.aadl
    exceptions "$dir"
  done
  echo "GREEN: every part with steps has a requirement, every requirement a part or a reason"
}

need jq
case "${1:-}" in
  requirements) requirements ;;
  model) model ;;
  parts) parts ;;
  *) red "usage: scripts/check.sh requirements|model|parts" ;;
esac
