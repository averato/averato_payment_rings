# Policy studies: format arsim.policy/1

**Date:** 12 December 2026
**For:** TechUpgrade's "Averato Rings (simulation)" tenant, and anyone reading arsim's policy results
**Why:** the simulation's goal is to find the parameters that protect citizens in crises. Policy studies answer it: each
run puts one set of parameter values ("levers") through one crisis and scores the damage.

## 1. Where the files are

- `results/<date>/<study>.policy.json`, one file per study. Published files never change; a new study is a new file.
- `results/index.json` (format `arsim.index/1`) lists them under a new key `policy_studies`, beside `experiments` and
  `replays`:

```json
{"study": "sectors", "json": "2026-12-12/sectors.policy.json", "title": "Goods produced inside the rings, by sector",
 "created": "2026-12-12T23:00:00Z", "runs": 14, "crises": ["c_a", "c_d"],
 "levers": ["firm_credit_days", "household_essential_credit_days", "internal_sectors", "sectors"]}
```

- The raw JSON lines (`*.jsonl`) next to them are working files; read the `.policy.json` files.

## 2. A study file

```json
{"format": "arsim.policy/1", "study": "sectors", "title": "...", "question": "Which set of internally produced goods protects most?",
 "created": "2026-12-12T23:00:00Z",
 "baseline": {"population": 2000, "market": true, "firm_credit_days": 10, "...": "..."},
 "score": "continuity_loss + employment_loss + consumption_loss + 10 x essential_loss + 3 x essential_goods_loss; per mille; lower is better",
 "runs": [ { "crisis": "c_a",
             "levers": {"sectors": true, "internal_sectors": ["food"], "firm_credit_days": 80, "household_essential_credit_days": 30},
             "score": 102,
             "impact": {"continuity_loss": 48, "employment_loss": 0, "consumption_loss": 51, "essential_loss": 0, "essential_goods_loss": 1,
                        "end_continuity": 984, "end_employment": 921, "end_consumption": 1048, "end_essential_goods": 1000,
                        "households_cut_off_max": 0},
             "costs": {"written_off": 0, "credit_drawn_end": 1500000, "bad_debt_end": 0, "prices_max": 1228},
             "sectors_end": {"food": 1282, "health": 785, "...": "..."},
             "other": {} } ] }
```

- **`baseline`:** the economy every run starts from. A run's `levers` override it; anything not in `levers` is the
  baseline value.
- **`crisis`:**
  - `c_a`: external financial collapse;
  - `c_b`: internal credit contraction;
  - `c_c`: energy crisis;
  - `c_d`: simultaneous crisis;
  - `c_e`: agent economy disruption;
  - `none`: normal times.
- **`levers`:** JSON values. Numbers are numbers, lists are lists (for example `internal_sectors`), names are strings.
- **`impact`** (all per mille, ‰):
  - `*_loss`: the average shortfall over the crisis and recovery months against the last normal month. Lower is better.
  - `end_*`: the level in the last month (1000 = as before the crisis).
  - `essential_loss`: households' electricity.
  - `essential_goods_loss`: food and health, only when `sectors` is on (otherwise null).
  - `households_cut_off_max`: the most households cut off from electricity at once.
- **`costs`:**
  - `written_off`: debts written off over the run, in CT.
  - `credit_drawn_end`: interest-free credit still drawn at the end, in CT.
  - `bad_debt_end`: bad debt still outstanding at the end, in CT.
  - `prices_max`: the highest price level (1000 = base).
  - `reserve_*`: only with an energy reserve. Its size and the energy drawn (kWh), and its lowest level (‰).
- **`sectors_end`:** real consumption of each sector in the last month (‰ of what was wanted). Present only when
  `sectors` is on.
- **`other`:** study-specific fields. For the `owner_agents` study:
  - `services_paid` and `services_wanted`: agents' services, in CT;
  - `goods_spent`: CT;
  - `electricity_kwh`;
  - `at_end` and `ct_end`: money in circulation in each ring;
  - `transitions_per_day`: the Ledger's load;
  - `agents`;
  - `continuity_by_month`.
- **Comparing scores:**
  - Scores compare within a study, and across studies with the same baseline.
  - Studies with `sectors` on add the essential-goods term, so their scores are higher. Don't compare them with studies
    without sectors.
  - The `owner_agents` study has its own baseline (in its file).

## 3. Suggested views

| Study (index `study`) | View |
|---|---|
| `lever_study_c_d` | Bars: each lever value's score against the baseline run (`levers` = {}), sorted: which lever helps most |
| `grid_c_a` … `grid_c_e` | Heat map per crisis: firm credit days × internal share, one map per essential credit value; colour = score, best cell marked |
| `energy_reserve_c_c`, `credit_depth_and_reserve` | Line: parameter value (x) against score and its parts (y) |
| `sectors` | Bars in order of the internal set (nothing → food → … → all), one bar group per crisis; below, small multiples of `sectors_end` per sector |
| `owner_agents` | Two lines over adoption 0–100 %: crisis score with agents' electricity essential and non-essential; plus services traded against goods spending and electricity in normal times |
| All | A "best per crisis" table: the run with the lowest score per crisis, with its levers and costs |

A recommendation file (the full recommended parameter set under every crisis) follows as study `full_set`.

## 4. Bank closure study (`bank_closure`, from 13 December 2026)

A new crisis: every bank in the world is closed for a number of days.
- **What a closure does:**
  - no euro moves at the Gate (imports can't be paid, exports aren't paid, external credit stops);
  - in today's economy, where domestic money is bank money, deposits are also frozen (only 20 % cash usable) and bank
    credit pauses;
  - in the rings economy the Averato Ledger keeps working.
- **How runs differ:** by `other.economy` (`euro`, `rings`, `rings_all`) and the levers `closure_days` and
  `bank_aftermath_months` (months of collapsed world trade and credit after reopening).
- **Monthly series in `other`:** `employment_by_month`, `consumption_by_month`, `essential_goods_by_month`,
  `continuity_by_month` (‰, 12 months, the closure starting at the end of month 2).
- **Suggested view:**
  - lines of the monthly series, today's economy against the rings, one panel per closure length, with the closure shaded;
  - a bar of the score for each run.

## 5. Investment eAgent study (`investment_eagent`, from 13 December 2026)

The question: do the Investment eAgent's rules protect citizens, compared with investing freely?
(docs/INVESTMENT_AGENT.md, owner's decisions OD-9, ID-1)

- **Levers:**
  - `invest_mode`:
    - `none`: no household invests;
    - `unrestricted`: half of the household's balance each month, whatever its electricity needs;
    - `restricted`: the Investment eAgent's rules, at most 20 % of the balance above its essential cover, and nothing
      while it owes on a credit line.
  - `household_essential_credit_days`: 30 or 0, with and without the safety net.
  - `crisis`: `c_b` (credit contraction) or `c_d` (simultaneous).
- **Fixed for every run:** the other recommended parameters.
- **Results:** 12 runs, the same fields as every policy study. The ones to show first:
  - `households_cut_off_max`;
  - `essential_loss` (households' electricity);
  - `consumption_loss`;
  - the costs `credit_drawn_end`, `bad_debt_end`, `written_off`.
- **Suggested view:** for each crisis, a 3 × 2 grid: investment behaviour (none / free / Investment eAgent) by essential
  credit (30 / 0 days).
  - Colour each cell by score; write households cut off and bad debt in it.
  - The reader should see at a glance whether the Investment eAgent's cells match "no investment" (protected) while the
    "free" cells are worse.
  - The headline is the "0 days of essential credit" column. That is where the rules, not the safety net, have to do
    the protecting.

## 6. Draws and offline caps (13 December 2026)

Two studies use lever values that need a word:

- **`seed`** (study `full_set_seeds`): which draw of the same economy a run used. The simulation's "random" choices
  (who works where, which households run agents, who a crisis reaches) depend on it; seed 0, or no `seed`, is the draw
  of every earlier study. Compare runs with the same other levers across seeds to see how much a result depends on the
  draw: the spread, not one value, is the result.
- **`offline_cap_hh_days`, `offline_cap_firm_days`** (study `ledger_outage_caps`, crisis `ledger_outage`): how much each
  kind of payer may pay while the Ledger is down, as text: `"0"` none, a number of days (households: of their basket;
  firms: of an average firm's wage bill), `"own<N>"` N days of each firm's own wage bill, `"inf"` no cap.
  `outage_days` is how long the Ledger is down.

Findings F-29 and F-30 (`specification/FINDINGS_arsim_for_v0.0.6.md`) are drawn from these two studies.

## 7. Job protections and adoption on several draws (14 December 2026)

- **`energy_priority`** (study `job_levers`): a list of sectors, e.g. `["food", "health", "housing_utilities"]`. When
  generation falls short, households get electricity first, then these sectors' firms, then the others. `[]` = no
  priority (the earlier rule).
- **`job_retention_pct`** (study `job_levers`): short-time work, 0–100. When sales fall, a firm keeps this share of the
  jobs the fall alone would cut, paying the wages from its interest-free credit.
- **`adoption_mode`, `adoption_pct`, `seed`** (study `adoption_seeds`): `random` or `essential` (essential producers
  and their workers first), the share of households and firms in the rings, and the draw.
- A useful view for `job_levers`: crisis `c_d`, a 2×2 of `energy_priority` (empty / not) × `job_retention_pct`
  (0 / 80), showing `score`, `end_employment` and `essential_goods_loss`, one column per seed.

Findings F-31 and F-32 (`specification/FINDINGS_arsim_for_v0.0.6.md`) come from these two studies.

## 8. A study that replaces another (19 December 2026)

An index entry may carry **`superseded_by`**: the `study` id of the study that replaces it. The old file never changes.
Show the successor, and the old one only as superseded. Today: `ledger_outage` → `ledger_outage_v2`, and
`ledger_outage_caps` → `ledger_outage_caps_v2` (both corrected after refused purchases stopped counting as goods
bought, rings 03acad7).
