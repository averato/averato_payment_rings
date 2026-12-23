#!/usr/bin/env bash
# Which parameters reduce the effect of a crisis? One-at-a-time study: the baseline, then each lever's other values
# (ars_policy:levers/0), the rest at baseline; one eSE run per Erlang node, PARALLEL at a time. Prints the levers ranked
# by how much they reduce the crisis impact score, and writes every run as a JSON line to OUT.
#
#   tools/policy_study.sh c_d                      all levers under the simultaneous crisis
#   tools/policy_study.sh c_a internal_share_pct   one lever
#   PARALLEL=4 OUT=results/policy_c_d.jsonl tools/policy_study.sh c_d
set -euo pipefail
cd "$(dirname "$0")/.."
CRISIS=${1:?crisis: c_a c_b c_c c_d c_e}; shift || true
WHICH=${*:-all}
PARALLEL=${PARALLEL:-4}
OUT=${OUT:-policy_${CRISIS}.jsonl}
rebar3 compile >/dev/null
EBIN=$(ls -d _build/default/lib/*/ebin | sed 's/^/-pa /' | tr '\n' ' ')
LIST=$(echo "$WHICH" | awk '{ if ($0 == "all") print "all"; else { printf "["; for (i = 1; i <= NF; i++) printf "%s%s", (i > 1 ? "," : ""), $i; printf "]" } }')
erl -noshell $EBIN -eval "
  [io:format(\"~s|~s|~s~n\", [C, case maps:keys(L) of [] -> \"baseline\"; [K] -> atom_to_list(K) end,
                              case maps:values(L) of [] -> \"-\"; [V] -> io_lib:format(\"~w\", [V]) end])
   || {C, L} <- ars_policy:study_runs($CRISIS, $LIST)], halt()." > "$OUT.runs"
echo "$(wc -l < "$OUT.runs") runs, $PARALLEL at a time" >&2
: > "$OUT"
xargs -P "$PARALLEL" -I{} sh -c "erl -noshell $EBIN -eval 'ars_policy:run_line([\"{}\"])' 2>/dev/null | grep '^{' >> '$OUT'" < "$OUT.runs"
python3 - "$OUT" <<'PY'
import json, sys
runs = [json.loads(l) for l in open(sys.argv[1]) if l.strip()]
base = next(r for r in runs if r["lever"] == "baseline")
print(f"\nCrisis {base['crisis']}: baseline score {base['score']} (continuity loss {base['continuity_loss']}, employment loss "
      f"{base['employment_loss']}, consumption loss {base['consumption_loss']}, essential loss {base['essential_loss']})\n")
print(f"{'lever':34} {'value':10} {'score':>6} {'vs base':>8} {'cont':>5} {'empl':>5} {'cons':>5} {'ess':>4} {'cut off':>7}")
for r in sorted([r for r in runs if r["lever"] != "baseline"], key=lambda r: r["score"]):
    print(f"{r['lever']:34} {r['value']:10} {r['score']:6} {r['score'] - base['score']:+8} {r['continuity_loss']:5} "
          f"{r['employment_loss'] or 0:5} {r['consumption_loss'] or 0:5} {r['essential_loss']:4} {r['households_cut_off_max']:7}")
PY
