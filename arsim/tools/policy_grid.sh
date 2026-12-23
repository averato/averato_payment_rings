#!/usr/bin/env bash
# Grid study: every combination of the given lever values under one crisis (ars_policy:grid_runs/2), one eSE run per
# Erlang node, PARALLEL at a time; prints the combinations ranked by the crisis impact score, with their costs, and writes
# every run as a JSON line to OUT.
#
#   tools/policy_grid.sh c_d '[{firm_credit_days,[20,40,80]},{internal_share_pct,[60,80,95]}]'
set -euo pipefail
cd "$(dirname "$0")/.."
CRISIS=${1:?crisis}; GRID=${2:?grid as an Erlang list}
PARALLEL=${PARALLEL:-4}
OUT=${OUT:-grid_${CRISIS}.jsonl}
rebar3 compile >/dev/null
EBIN=$(ls -d _build/default/lib/*/ebin | sed 's/^/-pa /' | tr '\n' ' ')
erl -noshell $EBIN -eval "
  [io:format(\"~s|combined|~s~n\", [C, io_lib:format(\"~w\", [L])]) || {C, L} <- ars_policy:grid_runs($CRISIS, $GRID)], halt()." > "$OUT.runs"
echo "$(wc -l < "$OUT.runs") runs, $PARALLEL at a time" >&2
: > "$OUT"
xargs -P "$PARALLEL" -d '\n' -I{} sh -c "erl -noshell $EBIN -eval 'ars_policy:run_line([\"{}\"])' 2>/dev/null | grep '^{' >> '$OUT'" < "$OUT.runs"
python3 - "$OUT" <<'PY'
import json, sys
runs = sorted((json.loads(l) for l in open(sys.argv[1]) if l.strip()), key=lambda r: r["score"])
print(f"\n{'combination':66} {'score':>5} {'cont':>4} {'empl':>4} {'cons':>4} {'ess':>3} {'cut':>4} | {'end empl':>8} {'end cons':>8} | {'debt end':>9} {'w-off':>6} {'prices':>6}")
for r in runs:
    print(f"{r['value']:66} {r['score']:5} {r['continuity_loss']:4} {r['employment_loss'] or 0:4} {r['consumption_loss'] or 0:4} "
          f"{r['essential_loss']:3} {r['households_cut_off_max']:4} | {r['end_employment'] or 0:8} {r['end_consumption'] or 0:8} | "
          f"{r['credit_drawn_end']:9} {r['written_off']:6} {r['prices_max']:6}")
PY
