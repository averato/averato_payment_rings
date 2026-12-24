# Averato Payment Rings

A payment design under study, and the simulator that tests it. Averato is building a payment system in three
**rings**:
- the **Consumer Ring** (AVER, 1 AVER = 1 kWh of electricity) for people and businesses;
- the **Agent Ring** (AVERa) for AI agents acting for their owners;
- the **Investor Ring** (AVERi) for financing new production capacity.

All three have strict rules: **no interest, no financial speculation, no transaction fees.** This repository holds:
- the specification, now v0.0.6;
- the economic and mathematical model, v0.2.0, with its registries of parameters, state variables, transitions and
  experiments;
- **arsim**, the simulator that checks the rules before the production system adopts them: how the rings behave in
  ordinary months, and above all **in crises**.

**The main question:** which parameters of the rings protect citizens' everyday payments (food, electricity, wages)
when the banking system, prices or trade are hit?

## What this is not

- **Not a forecast.** It is a model, and a young one.
- **Not a financial product, an investment offer or a promise of returns.** AVERi in particular is under legal review.
- **Not the production system.** The Ledger, the contracts and the Messenger are separate repositories. Nothing here
  moves money.

## Limits you should know before using any result

- **The historical check is weak.** We fed the model the shocks of **ten real crises** (2001–2022: the dot-com
  slowdown, the 2008 crisis in Bulgaria and the euro area, Greece's debt crisis, Cyprus's bail-in, Corporate
  Commercial Bank's failure, COVID-19 and the energy crisis in Bulgaria and the euro area). We then compared its path
  with Eurostat's (`results/2026-12-13b/history_check.json`). In the model's euro baseline:
  - **real consumption** follows the real path well in only **2 of the 10** (correlation ≥ 0.5), moves the **wrong
    way in 3**, and does not move at all in 1 (the dot-com slowdown);
  - **prices** follow reasonably in **7 of 9** (one episode has no price movement);
  - **employment** follows poorly.
  So use the rings comparisons as **relative** results (configuration A against B under the same shock), not as
  predictions of levels.
- **One run per crisis and configuration** in most published results, with **no uncertainty ranges** yet.
- **City and country sizes are scaled** from sampled households and firms (cohorts), not modelled one by one, except
  in the individual-participant runs.
- **Payments and electricity only:** food, water and medicines are not separate goods in the model.
- **Behaviour is simple:** decision level D0 (rules) and a small number of AI households. The profiles are
  illustrative, not calibrated.

We would rather you criticise the model than trust it. Open an issue (see CONTRIBUTING.md) when you think it is wrong.

## Licence, security, contributing

- **Licence:** Apache-2.0 (LICENSE). "Averato" is a name of Averato and is not licensed (NOTICE).
- **Third parties:** THIRD_PARTY_LICENSES.md.
- **Security:** SECURITY.md.
- **Contributing:** CONTRIBUTING.md (DCO sign-off). To say the model is wrong somewhere, or to propose an experiment,
  open an issue: there is a form for each.
- **Citing:** CITATION.cff (GitHub shows "Cite this repository").
- **Conduct:** CODE_OF_CONDUCT.md.
- **Contact:** contact@averato.com.

## What is where

| Folder | Content |
|---|---|
| `specification/` | Payment Rings v0.0.2 → **v0.0.6 (current)**, the Mathematical Model v0.2.0 with its registries, the findings for each version |
| `plan/` | Implementation plan v0.1: the simulation track (arsim) and the build track |
| `sizing/` | First-pass E-15 (reserve lifecycle cost) and E-16 (money quantity and velocity): `python3 sizing/sizing.py` |
| `arsim/` | The simulator: an Erlang/OTP 27 umbrella on [PQCF](https://github.com/quanterall/pqcf) and the [eAgent swarm engine](https://github.com/quanterall/eagent-swarm-engine) |
| `docs/` | Data formats (results, replays, history, policy), the architecture, the Agent and Investor rings |
| `viz/` | The process view: animated replays of runs |

**Results:** the historical-crisis check (ten real crises, both economies) and its replays are in `results/`, with
what each file is in `results/README.md` and a script that reruns a crisis and compares it with the published run
(`tools/reproduce_history.sh`). The other results the documents mention are not published yet.

## arsim

```sh
cd arsim
rebar3 compile          # PQCF's Rust NIF builds only where cargo is present; the pure-Erlang parts work without it
rebar3 eunit            # tests (PropEr properties included)
rebar3 xref && rebar3 dialyzer
```

Full build with PQCF's NIF (OTP 27 + Rust 1.90): `docker build -t arsim-dev . && docker run --rm arsim-dev`.

```erlang
%% configurations K-0 … K-4b (spec v0.0.5 §5.4) × seeds, run as PQCF tasks with provenance
ars_exp:run(["K-1", "K-4"], [1, 2, 3], local, #{}).
ars_exp:run(["K-4"], [1], {nodes, ['arsim@dgx1', 'arsim@dgx2']}, #{}).
%% the simulated economy (D0) in each configuration, 12 months
ars_exp:run(["K-0", "K-1", "K-4", "K-4b"], [1], local, #{economy => #{profile => agent_heavy, months => 12}}).
```

**Status — phase S1 (accounting kernel):** `ars_kernel` holds the state, a double-entry posting engine, invariants
and 42 atomic transitions:

- **Consumer Ring:** delivery issuance with the F4 loss fund, debt settlement, electricity paid in CT, interest-free
  credit (open, draw, repay, classify, partial write-off), loss models F5 (the producer that financed the debt bears it)
  and F6 (voluntary, interest-free guarantee pool with pro-rata shares).
- **Consumer Ring, reserve-backed (RC-1 / RC-2, for K-1 and K-2):** reserve lots (verify, deposit, allocate, release),
  issuance within ρ · allocated reserve, holder burn, redemption at par (RC-2 only), environmental loss making the ring
  IMPAIRED (issuance stops, payments continue). Mutual-credit mechanisms are refused under this model.
- **Agent Ring:** AT-3 (bridge in and out with principal ceilings) or AT-1 (locked issuance released on the principal's
  CT settlement, with an agent-liability ceiling) — alternatives, never combined; AT transfers; electricity paid in AT.
- **Escrow** in any ring: open, deposit, release, refund; escrowed money is money but not available.
- **Investment Ring:** capacity series (P90 cap, issuance at the formula price from euro subscriptions, fulfilment in
  kind with carried remainders, write-downs, transfers between eligible investors at the formula price only).
- **Gate:** authorised classes recorded in the external ledger; currency conversion refused.
- **Period close:** report of total / available CT, balance classes (active, dormant, locked, escrow), debts by kind and
  class, payment value and velocity (E-085–E-088).

Invariants after every transition: balanced rings, no negative balances, CT + AT = outstanding debts (mutual credit) or
within the reserve cap unless impaired (reserve), one attribution per delivery, ring separation, ceilings, IT within its
P90 cap, no euro in a token ledger, no member blocked without a non-performing debt. **Golden traces** (`ars_trace`): run, write, read and replay a transition sequence
with outcomes, postings and state digests — the conformance contract for the Ledger. Kernel tests include worked
scenarios with exact amounts and property tests over random state-aware sequences (atomicity, no fees, no debt growth,
single attribution, exact transfers, currency conversion never accepted, transitions of another configuration never
succeeding) in three suites — mutual credit with IT and Gate, reserve-backed with escrow, AT-1; 20,000 sequences each pass. xref and Dialyzer clean.

**Status — phase S2/S3 (economy, decision level D0):** `ars_econ` builds a city from a configuration (K-0 has no
Agent Ring; K-1/K-2 a reserve-backed Consumer Ring; K-3/K-4 prefunded agents; K-4b locked issuance) and runs it month
by month, every action going through the kernel: daily electricity deliveries, wages, businesses distributing surplus
above a working buffer, households buying from firms (in proportion to firm size) and holding a money buffer, agents
buying compute (standing-order top-ups under AT-3, weekly settlement under AT-1), month-end settlement with interest-
free credit, delinquency, and write-off of bad debts from the loss fund. Reports per month: the period report plus
payments requested / paid by kind, Payment Continuity Ratio and Essential Consumption Coverage. Profiles `human` and
`agent_heavy` are illustrative, not calibrated. Tests: 69 in all; xref and Dialyzer clean.

**Results export** (`ars_export`, format `arsim.results/1`): per experiment one JSON file (runs with parameters,
provenance and monthly reports) and one CSV file (a row per run × month). Amounts are exact decimal strings. This is
the data contract for the visualisation. **Sweeps** (`ars_sweep`): configurations × economy parameters as PQCF tasks,
for example the E-16 sweep of money demand × credit depth (36 economies in about 15 s on one machine).

First comparison (20 households, 5 firms, 12 months; continuity ‰ from month 2 on):

| | K-0 | K-1 | K-3 / K-4 | K-4b |
|---|---|---|---|---|
| human | 999 | 999 | 999 | 999 |
| agent_heavy | 989–999 | 999 | 904–978, recurring | 913–988 |

The agent-heavy cycle is explained: firms' credit must cover all idle balances. Findings for the next spec version,
with the runs that reproduce them: [`specification/FINDINGS_arsim_for_v0.0.6.md`](specification/FINDINGS_arsim_for_v0.0.6.md).

**Large populations** (`ars_scale`): 0.5–100 million households as weighted cohorts on the same kernel — regions
with Zipf sizes, Pareto income classes, local and national firms, regional producers, a national compute provider;
reports by region group (HQ / other) and the Ledger load. Cost grows with the number of regions, not households: 100 M
households (400 regions, 4,000 cohorts) run a year in a few minutes; 30 runs to 100 M took 8.5 minutes on PQCF.
Kernel scaling: per-debtor debt index and running total (invariant I11), and an optional touched-only check per
transition with a full check every simulated day. The first sweeps' results are not published yet.

**Individual participants on eSE** (`ars_swarm`, the public eSE 0.7.0; AI households ask an OpenAI-compatible model through eSE's model gate, `ars_model_openai`): every household, firm,
producer, provider and AI agent is an eSE entity stepped once a simulated day; it proposes, and the arsim kernel —
an on_step hook after eSE's barrier — applies all proposals in a fixed order and publishes the view read next day, as
agents and the Ledger will in the real system. Identical runs whatever the partitioning; about 13 µs per applied
transition (10,000 households: 30 s per simulated month). Crisis scenarios C-B, C-C, C-D and C-E
(`ars_swarm_crisis`) are scheduled as eSE clock events: faults injected into participants, governance actions given to
the Ledger; a crisis matrix of 26 runs gave findings F-7–F-9 (its results are not published yet). Real AI agents (eAgent
owners) followed in the Agent Ring, their approvals decided by a recorded simulated owner.

**Finding from S1:** with prefunded agents (AT-3), CT bridged into AT stays backed by the same debts, so spec E-085
holds for **CT + AT together**, not for CT alone (recorded in spec v0.0.6).

The sections above follow the order the simulator was built in. What came after them, and what is still open, is in
`specification/FINDINGS_arsim_for_v0.0.6.md` (findings F-1 to F-35) and `plan/`.

PQCF is the platform for complex mathematics in all Averato projects: capabilities it lacks are implemented in PQCF
itself (plan §3.5), never as private copies here.
