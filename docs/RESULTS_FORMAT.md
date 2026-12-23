# arsim results format — `arsim.results/1` and `arsim.index/1`

The data contract between the arsim simulator and anything that displays its results (the TechUpgrade dashboards
in the Averato Rings tenant). Everything in these files is **simulation output**. None of it is real city, Ledger
or customer data.

Versioning: the format name carries its version. Fields may be **added** within a version; nothing is renamed,
removed or changed in meaning without a new version (`arsim.results/2`). Readers must ignore fields they do not know.

## 1. Where the files are

Repository `tuadmin/averato_payment_rings`, folder `results/`:

```
results/
  index.json                      arsim.index/1 — the list of experiments (read this first)
  2026-12-11/size_sweep.json      arsim.results/1 — one experiment, all runs, all months
  2026-12-11/size_sweep.csv       the same, one row per run × month
  ...
```

New experiments are added in new dated folders and listed in `index.json`. Published files are never changed
afterwards; a corrected experiment gets a new name.

## 2. `index.json` — `arsim.index/1`

```json
{ "format": "arsim.index/1",
  "experiments": [
    { "experiment": "size_sweep", "created": "2026-12-11T15:11:40Z",
      "json": "2026-12-11/size_sweep.json", "csv": "2026-12-11/size_sweep.csv",
      "runs": 30, "months": 12, "configurations": ["K-0", "K-4", "K-4b"],
      "profiles": ["agent_heavy", "human"], "populations": [500000, 2000000, 10000000, 50000000, 100000000] } ] }
```

Paths are relative to `results/`. `populations` is empty for experiments of the small exact city.

## 3. Experiment file — `arsim.results/1`

```json
{ "format": "arsim.results/1",
  "experiment": "size_sweep",
  "created": "2026-12-11T15:11:40Z",
  "units": { "amounts": "decimal string, 1 CT = 1 AT = 1 kWh", "ratios": "per mille" },
  "runs": [ Run, ... ] }
```

### Run

| Field | Type | Meaning |
|---|---|---|
| `id` | text | unique within the experiment, e.g. `K-4/agent_heavy/engine=scale/population=10000000` |
| `configuration` | text | `K-0` … `K-4b` (see §5) |
| `engine` | text | `econ` (small exact city), `scale` (weighted cohorts) or `swarm` (individual participants on eSE). Missing in files before 11 Dec 2026 evening: read as `econ`, or from the id |
| `profile` | text | `human` or `agent_heavy`. Older files: the id's second part |
| `seed` | integer | random seed (results are deterministic for now) |
| `phase` | text | simulator phase that produced it (`s3_d0`) |
| `parameters` | object | every economy parameter used (wages, baskets, credit days, …) |
| `final_state` | text | SHA-256 of the final ledger state (reproducibility check) |
| `provenance` | object | PQCF run record: task hash, module, code checksum, node, PQCF version, start time, duration |
| `months` | array | one object per simulated month, in order (§4) |

## 4. Month

| Field | Type | Meaning |
|---|---|---|
| `month` | integer | 0-based month number |
| `payment_continuity` | integer ‰ or text `"undefined"` | share of requested payments (wages, purchases, energy, compute) actually paid |
| `essential_consumption` | integer ‰ | share of households' electricity actually supplied |
| `velocity` | integer ‰ | value of CT payments in the month / CT outstanding |
| `ct_total`, `ct_available`, `at_total` | amount | Consumer Ring money, of it available (not locked/escrowed), Agent Ring money |
| `ct_classes` | object of amounts | `active`, `dormant`, `locked`, `escrow` |
| `loss_fund` | amount | CT held in the F4 loss fund |
| `debts` | array | `{kind, class, amount}`: kind `delivery` / `credit` / `agent_resource`; class `performing` / `delinquent` / `bad` |
| `payments` | object | per kind (`wages`, `purchases`, `energy`, `essential_energy`, `compute`, `settlement`, `written_off`): `{requested, paid}` amounts |

Only for `engine` `scale` and `swarm` (large populations, regions):

| Field | Type | Meaning |
|---|---|---|
| `population` | integer | households |
| `regions`, `cohorts`, `agents` | integer | structure of the simulated country (cohorts = simulated groups; for `swarm` = households) |
| `ledger_tps` | integer | estimated average payments per second the real Ledger would carry |
| `transitions_per_day` | integer | `swarm` only: ledger transitions actually applied per simulated day |
| `groups` | object | `hq` (regions with the national firms' and data centres' headquarters) and `other`: `{continuity, essential, position}` — continuity and essential in ‰, position = CT held minus debts (amount) |

Only for `engine` `swarm` (individual participants), added 11 Dec 2026:

| Field | Type | Meaning |
|---|---|---|
| `firms_blocked`, `households_blocked` | integer | participants blocked at month end for unsettled debt |
| `max_settle_ms` | integer | wall-clock time of the Ledger's slowest day in the month (performance only; varies between machines and runs) |
| `principal_losses` | object | crisis C-E: what compromised agents took, `{total, max, principals, ceiling}` — `max` is the worst single principal's loss, `ceiling` its limit (amounts) |

The scenario of a run is in `parameters.crisis`: `none`, `c_b` (credit contraction), `c_c` (energy crisis), `c_d`
(simultaneous) or `c_e` (agent economy disruption); the crisis lasts from the end of month `parameters.crisis_start_month` for
`parameters.crisis_months` months (C-E: provider down 14 days, agents compromised 30 days).

**Amounts** are decimal strings with exactly six decimals (`"9738.725300"`), never floats — parse them as decimals.
**Ratios** are integers per mille (999 = 99.9 %). A ratio with nothing requested is `"undefined"` in JSON and empty in
CSV.

## 5. Configurations

| Id | Consumer Ring money | Agent Ring | Note |
|---|---|---|---|
| K-0 | mutual credit | none | control |
| K-1 | reserve-backed, cap only | prefunded | reserve given for free so far — not a fair comparison yet |
| K-2 | reserve-backed with redemption | prefunded | |
| K-3 | mutual credit | prefunded | |
| K-4 | mutual credit | prefunded | the proposed base architecture |
| K-4b | mutual credit | locked issuance | |

## 6. CSV

One header row, then one row per run × month, comma-separated, UTF-8, values quoted only when they contain a comma or
quote. Columns: `run, configuration, seed, month, payment_continuity, essential_consumption, velocity, ct_total,
ct_available, at_total, loss_fund, debt_performing, debt_delinquent, debt_bad, credit_owed, population, regions,
cohorts, agents, ledger_tps, hq_continuity, other_continuity, hq_essential, other_essential, hq_position,
other_position`, then `<kind>_requested, <kind>_paid` for each payment kind of §4, then (added 11 Dec 2026)
`crisis, firms_blocked, households_blocked, principal_loss_max, principal_ceiling, max_settle_ms`. Empty cell = not
applicable. Files written before a column was added simply end earlier: read columns by their header name.
