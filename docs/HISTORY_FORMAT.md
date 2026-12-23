# Historical check: format arsim.history_check/1

**Date:** 13 December 2026
**For:** TechUpgrade's "Averato Rings (simulation)" tenant
**Why:** the simulator is checked against the real crises of 2000–2026. Each crisis is run twice:
- **without the rings ("euro"):** today's economy is fed only the measured shocks of that crisis, and the result is
  compared with what really happened. This is the check of the model.
- **with the rings ("rings"):** the same shocks with the recommended parametrization (spec §13.6a). This shows what the
  rings would have changed.

## 1. Where the files are

- `results/<date>/history_check.json`, one file per check.
- `results/index.json` lists it under a new key `history_checks`: `{"json": ..., "created": ..., "episodes": ["gfc_bg", ...]}`.
- The inputs, `arsim/data/history/eurostat.json` and `episodes.json`, are reference data; the dashboards don't need them.

## 2. The file

```json
{"format": "arsim.history_check/1", "created": "...",
 "data": {"source": "Eurostat dissemination API 1.0", "retrieved": "2026-12-13", "rules": "how shocks and outcomes are derived"},
 "economies": {"euro":  {"description": "today's economy: no rings protection", "parameters": {...}},
               "rings": {"description": "the recommended rings parametrization", "parameters": {...}}},
 "episodes": [
   {"id": "debt_el", "title": "Sovereign debt crisis and austerity, Greece", "geo": "EL", "reference": "2009-12",
    "months": ["2009-12", "2010-01", ...],
    "shocks": {"import_price_pct": [...], "export_index_pct": [...], "credit_limit_pct": [...], "consumption_pct": [...]},
    "real":   {"employment": [...], "real_consumption": [...], "prices": [...]},
    "model":  {"euro":  {"employment": [...], "real_consumption": [...], "prices": [...]},
               "rings": {"employment": [...], "real_consumption": [...], "prices": [...]}},
    "fit":    {"euro":  {"employment": {"real_min": 798, "model_min": 0, "real_max": 0, "model_max": 0, "mean_abs_gap": 0, "correlation": 0.0},
                         "real_consumption": {...}, "prices": {...}},
               "rings": {...}}} ]}
```

- **Arrays line up with `months`.** The first month is the reference month, the last month before the crisis; every
  series is 1000 there.
- **`real` and `model` series** are per mille (‰) of the reference month:
  - `employment` is (100 − unemployment rate) against the reference;
  - `real_consumption` is retail trade volume (real) and real consumption (model);
  - `prices` is the consumer price index (real) and the price level (model).
  - A `real` value can be null where Eurostat has no data.
- **`shocks`** are what the model was fed, in percent of normal:
  - `import_price_pct`: import prices;
  - `export_index_pct`: export demand;
  - `credit_limit_pct`: external credit still available (from the long-term interest-rate spread over Germany);
  - `consumption_pct`: households' spending allowed after austerity, electricity prices and lockdowns.
- **`fit`** shows how close each model path is to the real one:
  - `real_min` / `model_min`: the deepest point;
  - `real_max` / `model_max`: the highest (the one to use for prices);
  - `mean_abs_gap`: the average distance, in ‰;
  - `correlation`: −1 to 1, null when a path is flat.
- **`model_raw`** (from the second check on): the same paths with nothing divided out. **Use `model_raw` to compare the
  two economies** (without against with the rings) and `model` only to compare one economy with the real path. The two
  economies drift differently with no shocks, so dividing hides some of today's economy's crisis losses inside its drift
  (F-22, the COVID case).
- **Drift removed:** each `model` path is divided, month by month, by the same economy's path with no shocks at all
  (`results/<date>/history_baseline.jsonl`). What remains is the effect of the episode's shocks. The raw paths are in
  `history_runs.jsonl` as `model_raw`.
- **The model has no growth trend;** real economies grew. A real line rising over a crisis is growth the model doesn't
  have, not a model error.

## 2a. Versions of the check

Each check is a new file; published files never change.
- `2026-12-13/history_check.json` was the first published check.
- The second check (model fixes: export prices, bank credit following credit stress, a hiring rule that doesn't drift)
  is a new dated file, listed beside it in `history_checks`.

Show the newest by default, and let the viewer compare versions: did the fixes bring the model closer to history?

## 3. Suggested views

1. **Episode page:**
   - three charts side by side (employment, consumption, prices) over the episode's months;
   - lines: real (solid black), model without the rings (dashed grey), model with the rings (solid green);
   - beneath them, four thin strips with the shocks (import prices, export demand, credit available, consumption allowed),
     so the viewer sees what drove each move.
2. **Model check table:**
   - one row per episode, columns per outcome: real deepest point, model (without the rings) deepest point, mean gap,
     correlation;
   - colour by gap: within 20 ‰ green, within 50 ‰ amber, worse red.
   - Title it "Does the model reproduce history?"
3. **What the rings would have changed:**
   - one row per episode: the deepest employment and consumption, without the rings against with them, **from
     `model_raw`**;
   - shown only next to the model check, never alone: the counterfactual is credible only where the check is good.
