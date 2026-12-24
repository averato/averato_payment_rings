#!/bin/sh
# Reruns the historical check and compares each run with the published one (results/2026-12-13b/history_runs.jsonl).
#
#   tools/reproduce_history.sh                    one crisis, the shortest (ktb_bg, euro): about 7 minutes
#   tools/reproduce_history.sh debt_el rings      one crisis in one economy (euro | rings)
#   tools/reproduce_history.sh all                all ten crises in both economies: several hours
#
# The runs are deterministic, so a rerun with the same code gives the same numbers. It compares the model's raw series
# (`model_raw`: employment, real consumption, prices, month by month); the published `model` has the no-shock drift
# removed on top. Needs Erlang/OTP 27 and rebar3. Exit status 0 only if every rerun matches.
set -eu
cd "$(dirname "$0")/.."
PUBLISHED=results/2026-12-13b/history_runs.jsonl
EP=${1:-ktb_bg}
MODES=${2:-euro}
[ "$MODES" = both ] && MODES="euro rings"
if [ "$EP" = all ]; then
  EPISODES=$(python3 -c "import json;print(' '.join(e['id'] for e in json.load(open('arsim/data/history/episodes.json'))['episodes']))")
  MODES="euro rings"
else
  EPISODES=$EP
fi
(cd arsim && rebar3 compile >/dev/null)
OUT=$(mktemp -d)
status=0
for e in $EPISODES; do
  for m in $MODES; do
    (cd arsim && erl -noshell -pa _build/default/lib/*/ebin -eval "ars_history:run_line([\"$e|$m\"])") > "$OUT/$e.$m.json"
    if python3 - "$PUBLISHED" "$OUT/$e.$m.json" "$e" "$m" <<'EOF'
import json, sys
pub_file, new_file, ep, mode = sys.argv[1:]
pub = next(json.loads(l) for l in open(pub_file) if json.loads(l).get('episode') == ep and json.loads(l).get('mode') == mode)
new = json.load(open(new_file))
a, b = pub.get('model_raw', pub['model']), new['model']        # a fresh run's `model` is raw; publishing removes the drift
diffs = [k for k in a if a[k] != b.get(k)]
print(f"{ep} {mode}: {'reproduced exactly' if not diffs else 'DIFFERENT in ' + ', '.join(diffs)}")
sys.exit(1 if diffs else 0)
EOF
    then :; else status=1; fi
  done
done
rm -rf "$OUT"
exit $status
