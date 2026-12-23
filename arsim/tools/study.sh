#!/usr/bin/env bash
# Run a list of runs, one eSE run per Erlang node, PARALLEL at a time, every run as a JSON line appended to OUT.
# A line "Crisis|Lever|Value" is an ars_policy run (Lever "combined" for a map of levers, e.g. with seed => N);
# any other line is an ars_study run (e.g. outage:7:3:14). Policy lines already in OUT (same crisis and value) are
# skipped, so an interrupted policy study resumes.
#
#   PARALLEL=2 tools/study.sh runs.txt results/<date>/<study>.jsonl
set -euo pipefail
cd "$(dirname "$0")/.."
RUNS=${1:?runs file}; OUT=${2:?output .jsonl}
PARALLEL=${PARALLEL:-2}
rebar3 compile >/dev/null
EBIN=$(ls -d _build/default/lib/*/ebin | sed 's/^/-pa /' | tr '\n' ' ')
touch "$OUT"
TODO=$(mktemp)
python3 - "$RUNS" "$OUT" > "$TODO" <<'PY'
import json, sys
done = set()
for l in open(sys.argv[2]):
    if l.strip():
        r = json.loads(l); done.add((r["crisis"], r["value"]))
for l in open(sys.argv[1]):
    l = l.strip()
    if not l: continue
    if "|" in l:
        c, _, v = l.split("|", 2)
        if (c, v) in done: continue
    print(l)
PY
echo "$(wc -l < "$TODO") runs to do, $PARALLEL at a time" >&2
xargs -P "$PARALLEL" -d '\n' -I{} sh -c '
  case "$1" in *"|"*) M=ars_policy ;; *) M=ars_study ;; esac
  erl -noshell '"$EBIN"' -eval "$M:run_line([\"$1\"])" 2>/dev/null | grep "^{" >> "'"$OUT"'"' _ {} < "$TODO"
rm -f "$TODO"
