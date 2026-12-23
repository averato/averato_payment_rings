# arsim replay format — `arsim.replay/1`

The data contract for the **process view**: an animated replay of a simulated economy, payment by payment or flow by
flow, day by day, in the Consumer Ring (CT), the Agent Ring (AT) and the Investment Ring (IT), separately or together.
It complements `arsim.results/1` (monthly results, `docs/RESULTS_FORMAT.md`). Everything in it is **simulation
output**, never real data.

Versioning works as for `arsim.results/1`: fields may be added within the version, nothing is renamed or removed.
Readers must ignore fields they do not know.

A reference implementation of the view is in `viz/index.html` (plain HTML and JavaScript, no libraries).

## 1. Where the files are

`results/<date>/replays/<name>.json`, listed in `results/index.json` under `replays` (added to `arsim.index/1`):

```json
{ "replay": "ind_60_crisis", "json": "2026-12-11/replays/ind_60_crisis.json", "detail": "individual",
  "configuration": "K-4", "profile": "agent_heavy", "crisis": "c_d", "households": 60, "days": 360 }
```

`detail` is `individual` (every participant and every payment) or `groups` (flows between groups of participants).
Published files never change.

## 2. File

```json
{ "format": "arsim.replay/1",
  "run": { ... }, "units": { ... }, "groups": [ ... ], "months": [ ... ], "days": [ ... ],
  "participants": [ ... ], "payments": [ ... ], "hq_regions": [1] }
```

`participants`, `payments` and `hq_regions` are present only when `detail` is `individual`.

### `run`

| Field | Meaning |
|---|---|
| `name`, `configuration`, `profile`, `commit` | the replay's name, configuration K-0…K-4b, profile `human` / `agent_heavy`, simulator commit |
| `population` | households |
| `regions` | `[{region, households}]` |
| `hq_regions` | the regions with the headquarters of the national firm and the data centre |
| `days_per_month` | 30 |
| `crisis`, `crisis_start_month`, `crisis_months` | as in `arsim.results/1`: the crisis runs from the end of month `crisis_start_month` (0-based months) for `crisis_months` months (`c_e`: 30 days) |
| `agent_settlement` | `automatic` or `prudent` (AT-1, finding F-9) |

### `groups`

`[{id, members}]`: every group and how many participants it has. Group ids:

| Id | Group |
|---|---|
| `households/<r>`, `firms/<r>`, `agents/<r>`, `investors/<r>`, `producer/<r>` | in region `<r>` |
| `national_firm`, `data_centre` | national participants |
| `mint` | issuance: money created (CT when electricity is delivered and credit is drawn; AT when it is locked-issued; IT units when a series is issued) |
| `burn` | burning: money destroyed (debts settled, units fulfilled in kind) |
| `loss_fund`, `locked_at`, `escrow`, `rogue` | the F4 loss fund; AT locked until settlement (AT-1); escrow; the attacker in crisis C-E |

### `months`

`[{month, payment_continuity, essential_consumption, firms_blocked, households_blocked}]`, with ratios per mille, as in
`arsim.results/1`.

### `days` (one entry per simulated day, in order)

| Field | Meaning |
|---|---|
| `day` | 1-based day of the run |
| `flows` | `[[from, to, ring, amount]]`: the money that moved between groups that day. `ring` is `ct`, `at`, `it` or `bridge` (a conversion between CT and AT: money given up as CT by `from` and received as AT by `to`, or the reverse). `amount` is in whole CT/AT, or in IT units |
| `stocks` | `{group: {ct, at, it}}`: what each group holds at the end of the day (whole units; IT in units) |
| `debts` | `{group: amount}`: outstanding debts by debtor group |
| `blocked` | `{group: count}`: members blocked for unsettled debt |
| `paid` | `{kind: [requested, paid]}` for the day: `wages`, `purchases`, `energy` (kWh), `essential_energy` (households' kWh), `compute`, `settlement`, `written_off`, `stolen`, `it_fulfilment` (kWh delivered in kind) |
| `conditions` | `{generation: {producer/<r>: percent}, firms_losing_demand, provider_down, governance: [action]}`: the crisis in force that day |
| `events` | Investment Ring and Gate events: `{minute, kind: subscription, investor, eur_cents}`, `{minute, kind: issue, series, units}`, `{minute, kind: transfer, from, to, units, eur_cents}` (euros are recorded at the Gate, outside the token rings) |

### `participants` (individual detail)

`[{i, id, kind, region, class}]`: `i` is the index used in `payments`. Indexes 0–5 are the special groups `issuance`, `burning`,
`loss_fund`, `locked_at`, `escrow`, `rogue` (they have `kind` only). Then every participant follows:
- `kind`: `household`, `firm` (`fn` is the national firm, region 0), `producer`, `provider` (the data centre, `dc`, region 0),
  `agent` (id `{a,<owner household id>}`) or `investor`;
- `region`: 0 for national participants;
- `class`: the household's income class, 1 (lowest) to 5.

### `payments` (individual detail)

`[[day, minute, from, to, ring, amount]]`, one entry per payment, in the Ledger's order within each day:

- `minute` is the time of day, 0–1439;
- `from` and `to` are participant indexes;
- `ring`: 0 CT, 1 AT, 2 bridge (CT ↔ AT), 3 IT;
- `amount` is in hundredths of a CT or AT, or hundredths of an IT unit.

**The time of day is for display.** The Ledger settles once per simulated day; each payment is given the time its kind has
in a real day:

| Kind | Time |
|---|---|
| electricity metered (issuance to the producer), agents' compute | around the clock |
| AT returned to CT | 06:00 |
| agent top-ups | 07:00–07:30 |
| wages | 09:00–09:30 |
| shopping | 08:00–20:00 |
| owners' income | 18:00–18:30 |
| month-end bills, settlements, write-offs | 23:00 on the last day of the month |

A view must say so wherever it shows times.

## 3. Building the view: what we recommend

- **Layout:**
  - one cluster per region, households on its outer ring ordered by income class, firms inside, the producer at the centre,
    investors near the producer and each agent just outside its owner;
  - national participants between the regions;
  - issuance at the top and burning at the bottom.
- **Rings:** a selector for all rings, CT, AT or IT, with one colour per ring and bridges in their own colour, shown in both
  the CT and the AT view.
- **Time scale:** 1 second of playback = 1 hour, 1 day, 1 week or 1 month. At high speed, more payments happen than can be
  drawn: draw a sample and say how many payments each point stands for.
- **Grouped replays:** one node per group, sized by members; spread each day's flows over the day as several points; show
  the share of a group's members blocked (`blocked` / `members`).
- **Timeline:** crisis months shaded; a scrubber.
- **Panel:** the clock, the day's `paid`, `stocks` by ring, the month's continuity, `conditions`, and the `events` ticker.
- **Banner:** "Simulation results — not real data".

## 4. Phase C (live runs)

The same day record (`days[]` entry, and for individual detail that day's `payments`) is what arsim would publish per
simulated day over MQTT for live runs (`averato/rings/sim/<run>/day`, payload `arsim.live/1`), so a view built on replays
also serves live runs.


## 6. Additions for every crisis, side by side (13 December 2026, within version 1; asked on TechUpgrade #17)

Readers that don't know these fields ignore them, as the version rule requires.

### 6.1 Pairing and labels: in `run` and in the index entry

| Field | Meaning |
|---|---|
| `economy` | `euro` (today's economy: no rings protection), `rings` (the recommended set), `rings_all` (also manufactured goods inside) |
| `study`, `crisis` | the policy study and crisis it belongs to (`full_set` + `c_a`, `bank_closure` + `90`, …) |
| `episode` | a historical episode id (`debt_el`, …), instead of `study` |
| `label` | short words for the viewer: `"none"`, `"set"`, `"90 days"`, … |
| `pair` | the same value on the two (or three) replays to show side by side |
| `month_labels` | for a historical episode, the real month of each simulated month (`["2009-12", "2010-01", …]`), so the timeline reads in calendar months |

### 6.2 The ring `eur`: euros, outside the token rings

`ring` in `flows` and in `payments` may be `eur` (in `payments`: 4).
- **Today's economy (`economy: euro`):** the domestic money is bank money (deposits and cash), so its flows are `eur`,
  not `ct`. The model uses the same accounting for both economies, with today's rules (bank credit of 10 days, no
  essential credit, no essential first, normal imports). `eur` there means "the same payments, made in bank money".
- **In every replay:** euros crossing the border at the Gate are `eur` flows between a firm and the group `gate`
  (imports paid, exports earned, external credit drawn and repaid). The rings' own money never converts (spec §11.2).

New groups:

| Id | Group |
|---|---|
| `gate` | the border: euros paid for imports and earned by exports, and external credit |
| `bank` | today's banks: bank credit drawn (flow `bank` → firm) and repaid (firm → `bank`); deposits frozen in a bank closure (flow member → `bank`, returned the other way when the banks reopen) |

`stocks` gain `eur` (whole euros of bank money in `economy: euro` runs; euro balances at the Gate in every run) and
`eur_frozen` (deposits frozen in a bank closure, held by the group whose members own them).

### 6.3 Day level for historical episodes

Historical replays stay at day level (`days_per_month` 30). The model runs day by day (wages, purchases, settlements),
and only its shocks change monthly. A bank closure or a lockdown starts on a day, and a monthly replay would lose the
timing. Use `month_labels` for the calendar.

### 6.4 When a closure or an outage is in force (19 December 2026, within version 1; TechUpgrade #17)

- **`run.closure_start_day`, `run.closure_days`:** for a bank closure, the day it starts (the end of month
  `crisis_start_month`, i.e. day `crisis_start_month × days_per_month`) and how many days it lasts; `null` otherwise.
  **`run.outage_start_day`, `run.outage_days`:** the same for an outage of the Averato Ledger.
- **`conditions.banks_closed`, `conditions.deposits_frozen`, `conditions.ledger_down`** (each day, `true`/`false`):
  what is in force that day. Shade by these, not by `eur_frozen`: a rings-only replay has no frozen deposits.
- **Replays published before 19 December** carry neither. Their index entries now carry `closure_start_day` and
  `closure_days` (the published files never change); the new `conditions` flags appear in replays made from now on.
- **A month's report is taken at the end of its last day.** A crisis that starts on a month boundary (day 60 for
  `crisis_start_month` 2) is already in force on that day, so the report of the month **before** it shows the crisis's
  first instant: e.g. `households_blocked` 1 724 in month 1 of `bank_closure_*_euro`, the moment deposits froze. It is
  real, but it belongs to the crisis, not to the month before. Use `closure_start_day` to place it.
