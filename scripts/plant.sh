#!/usr/bin/env bash
# Shows that scripts/check.sh can fail: each fault is planted in a fresh copy,
# and the check must turn red and name that fault. Red for another reason
# counts as a miss. Run from the root of the repository, on bash 3.2.
set -euo pipefail

root=$PWD
tmp=$(mktemp -d)
trap 'rm -rf "${tmp:?}"' EXIT
planted=0
missed=0

fresh() {
  rm -rf "${tmp:?}/copy"
  mkdir "$tmp/copy"
  cp -R "$root/rivet.yaml" "$root/no-part.json" "$root/artifacts" "$root/model" "$root/examples" "$tmp/copy/"
  cd "$tmp/copy"
}

# Change one file, and stop if the text to change isn't there.
edit() {
  sed "$1" "$2" > "$tmp/edited"
  if cmp -s "$tmp/edited" "$2"; then
    echo "MISS: the plant '$1' changes nothing in $2" >&2
    exit 1
  fi
  cat "$tmp/edited" > "$2"
}

# expect <check> <text the red output must hold> <name of the fault>
expect() {
  local out rc=0
  planted=$((planted + 1))
  out=$("$BASH" "$root/scripts/check.sh" "$1" 2>&1) || rc=$?
  if [ "$rc" -eq 1 ] && grep -qF "$2" <<<"$out"; then
    echo "caught: $3"
    grep -F "$2" <<<"$out" | head -n 1 | sed 's/^/        /'
  else
    echo "MISS: $3 (exit $rc, expected exit 1 with '$2')"
    echo "$out"
    missed=$((missed + 1))
  fi
}

# The untouched copy has to be green, or red below would mean nothing.
fresh
"$BASH" "$root/scripts/check.sh" requirements | tail -n 1
"$BASH" "$root/scripts/check.sh" model | tail -n 1
"$BASH" "$root/scripts/check.sh" parts | tail -n 1

fresh
edit '/id: REQ-002/,/target:/s/target: SC-1/target: SC-999/' artifacts/requirements.yaml
expect requirements "REQ-002: link 'constraint-satisfies' targets 'SC-999'" "a requirement links to nothing"

fresh
find artifacts -name '*.yaml' -exec rm {} +
expect requirements "nothing to check" "no artifacts at all"

fresh
edit 's/^artifacts:/artefacts:/' artifacts/dev/decisions.yaml
expect requirements "RED: rivet" "a file of artifacts isn't read"

fresh
RIVET=$tmp/none expect requirements "tool not found" "rivet is missing"

fresh
edit 's/reference (machine)/reference (nowhere)/' model/gewerk.aadl
expect model "references 'nowhere' which does not exist" "a part runs on a machine that isn't there"

fresh
edit 's/PE_Build::Steps/PE_Build::Stepz/' model/gewerk.aadl
expect model "does not declare a property 'Stepz'" "a part asks with a property nobody declared"

fresh
: > model/gewerk.aadl
expect model "missing or empty model file" "an empty model"

fresh
edit '/^  system implementation/,/^  end Product.host/d' model/gewerk.aadl
expect model "no system implementation" "a model without a system"

fresh
mkdir model/more
cp model/gewerk.aadl model/more/
expect model "but only 3 were checked" "a model file that no check reads"

fresh
edit 's/target: REQ-001}/target: REQ-999}/' artifacts/parts.yaml
expect requirements "AADL-Gewerk-Tool: link 'allocated-from' targets 'REQ-999'" "a part names a requirement that doesn't exist"

fresh
edit '/id: AADL-Two_Parts-Safety/,/target: EX-002/d' examples/two-parts/artifacts/two-parts.yaml
expect parts "AADL-Two_Parts-Safety has steps in the model, but no requirement" "a part with steps isn't in rivet"

fresh
edit '/allocated-from/d' artifacts/parts.yaml
edit 's/^    links:$//' artifacts/parts.yaml
expect parts "AADL-Gewerk-Tool has steps in the model, but no requirement" "a part with steps has no requirement"

fresh
edit 's/PE_Build::Steps.*to control, safety;/PE_Build::Steps => (compile) applies to control;/' examples/two-parts/two_parts.aadl
expect parts "AADL-Two_Parts-Safety is in rivet, but no part" "rivet names a part that the model doesn't build"

fresh
edit '/PE_Build::Steps/d' model/gewerk.aadl
expect parts "no part with steps" "no part has a step"

fresh
echo '[{"id": "REQ-021", "reason": " "}]' > no-part.json
expect parts "REQ-021 has an exception without a reason" "an exception without a reason"

fresh
edit 's/REQ-021/REQ-005/' no-part.json
expect parts "REQ-005 has an exception, but also a part" "an exception for a requirement that has a part"

fresh
edit 's/REQ-021/REQ-921/' no-part.json
expect parts "REQ-921 has an exception, but rivet has no such requirement" "an exception for a requirement that doesn't exist"

fresh
echo '[]' > no-part.json
expect parts "REQ-021 has no part and no exception" "a requirement without a part and without an exception"

fresh
SPAR=$tmp/none expect model "tool not found" "spar is missing"

cd "$root"
echo "$((planted - missed)) of $planted planted faults caught"
[ "$missed" -eq 0 ]
