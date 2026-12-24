# Results: the simulator against the historical crises

The simulator (`arsim`) fed the measured shocks of **ten real crises of 2001–2022** and compared with what really
happened (Eurostat). Each crisis is run twice:
- **`euro`:** today's economy, without the rings. Compared with reality, this is **the check of the model**.
- **`rings`:** the same shocks with the recommended rings parametrization (spec §13.6a). This shows what the rings
  would have changed, and is shown only where the check is credible.

The crises: the dot-com slowdown (euro area, 2001), the global financial crisis (Bulgaria and euro area, 2008), the
sovereign debt crisis (Greece, 2009), the bank bail-in (Cyprus, 2012), the Corporate Commercial Bank failure
(Bulgaria, 2014, a small control shock), COVID-19 (Bulgaria and euro area, 2020), and the energy and inflation crisis
(Bulgaria and euro area, 2021).

The inputs are in `arsim/data/history/` (`eurostat.json`, the Eurostat series; `episodes.json`, the episodes and how
the shocks are derived from the data). The file formats are in `docs/HISTORY_FORMAT.md` and `docs/REPLAY_FORMAT.md`.

## The files

| Folder | What | Findings |
|---|---|---|
| `2026-12-13/` | **First check.** `history_check.json` (all ten crises, real against model, both economies); `history_runs.jsonl` (every run); `history_baseline.jsonl` (the no-shock baseline); `history_runs_first_attempt.jsonl` (the attempt before two model errors were found and fixed: kept on purpose) | spec `FINDINGS_arsim_for_v0.0.6.md` F-22 |
| `2026-12-13b/` | **Second check, after three model fixes** (export earnings follow export prices; bank credit to firms tightens with credit stress; a hiring rule without drift). The same files. **This is the current check.** | F-24 |
| `2026-12-14/replays/history_*` | Day-by-day replays of each crisis, `_euro` and `_rings`, for the process view (`viz/`) | — |

## How good the model is (from `2026-12-13b/history_check.json`)

Read the results as **comparisons between configurations under the same shock, not as predictions of levels.** In the
euro baseline, against the real paths:
- **real consumption** follows well (correlation ≥ 0.5) in only 2 of the 10, the wrong way in 3, and not at all in 1;
- **prices** follow reasonably in 7 of 9 (one episode has no price movement);
- **employment** follows poorly.

The findings say where the model is credible and where it is not, and why (for example, the 2008 crisis and Cyprus
run through a domestic credit crunch and construction busts the model does not have). One run per crisis and
configuration, with no uncertainty ranges yet.

## Reproducing

The runs are deterministic: the same code and parameters give the same numbers. `tools/reproduce_history.sh` reruns
a crisis and compares it with the published run, month by month:

```sh
tools/reproduce_history.sh                  # the shortest crisis (ktb_bg, euro): about 7 minutes
tools/reproduce_history.sh debt_el rings    # one crisis, one economy
tools/reproduce_history.sh all              # all ten, both economies: several hours
```

Checked on 24 Dec 2026 with this repository's code (including the TR-040 change of that day): **all ten crises in
both economies, 20 runs, reproduced exactly** (`tools/reproduce_history.sh all`). The run records do not name
the code version that made them; the reproduction check is the evidence that this code still gives these numbers. The
runs are made by `ars_history` (`arsim/apps/ars_swarm/src/ars_history.erl`).

Other results the documents mention (sweeps, policy studies, synthetic crisis scenarios) are not published yet.
