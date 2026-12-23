# Averato Rings — Implementation Plan

**Version:** 0.1 — for discussion  
**Date:** 2026-12-11  
**Based on:** *Averato Payment Rings* v0.0.5 (research specification; owner decisions OD-1 three-ring base, OD-2 no interest, no speculation, zero transaction fees) and *Averato Rings Economic Mathematical Model* v0.2.0  
**Scope:** two tracks — **S, the simulation of the model** and **B, the building of the system** — inside the Averato ecosystem and its technologies (Erlang/OTP, Sophia contracts on our æternity fork, PostgreSQL, React front ends), with **PQCF** (`github.com/quanterall/pqcf`) as the platform for scientific computation and distributed experiment execution.

---

## 1. Summary

| Track | Purpose | Main technology | Ends with |
|---|---|---|---|
| **S — Simulation** | Find which mechanisms, inside the decided three-ring base, produce the strongest economy, and test crisis resilience | Erlang/OTP application `arsim` on PQCF (tasks, provenance, distribution over DGX nodes), PropEr property tests, Lean 4 certificates | Comparative results for K-0…K-4b, experiments E-15–E-25, crisis scenarios C-A–C-E; mathematical model v0.3.0 |
| **B — Build** | Implement the selected mechanisms in the Averato system | Erlang/OTP Ledger (`al_*`), Sophia contracts on our æternity Hyperchain fork, metering service, React front ends | Three-ring system on the test city, then a pilot, then live — each behind explicit gates |

**The link between the tracks is one versioned transition catalogue** (TR-001…TR-054). The simulator's accounting kernel is the **reference implementation** of every transition; the Ledger and the contracts must produce the same postings for the same transitions (conformance testing, §7). Because both are Erlang, the kernel can be shared as a library.

**Order:** S runs first. B starts with the parts that do not depend on simulation results (zero-fee chain, distributed validators, accounting kernel library, attribution and delivery IDs), and implements the economic mechanisms only after the simulation and the design decisions select them.

---

## 2. Principles for both tracks

1. **Constitutional constraints are tests, not intentions.** FI-01…FI-12 (zero fees, zero interest, no time-based debt growth, no penalties, no leverage, no derivatives, no short selling, no double collateralisation, productive investment only, no speculative conversion, no speculative secondary market, no disguised fees) run as property tests on every transition in the simulator, the Ledger and the contracts.
2. **Accounting before behaviour.** Every mechanism passes an isolated accounting test before it joins a larger economy (spec v0.0.5 §17).
3. **Integer units only in ledgers.** Balances and physical quantities in integer subunits (µCT, µAT, µkWh; Erlang integers are unbounded); floating point only in behavioural rules, rounded by declared rules before posting.
4. **Determinism and provenance.** Every run is reproducible from its configuration, seed and code version; every result carries a PQCF provenance record.
5. **No undocumented defaults.** An OPEN question (spec §19) is either a named configuration, a set of alternatives, explicitly disabled, or a blocker.
6. **No production change from research results alone.** B mechanisms reach live only through the gates of §8.

---

## 3. Track S — Simulation

### 3.1 Where it lives

```
averato_city_platform/averato_rings/
├── specification/            spec v0.0.2–v0.0.5, model v0.2.0 (+ v0.3.0 to come), registries, review registers
├── sizing/                   first-pass E-15 / E-16 (existing)
├── catalogue/                transition catalogue v0.3.0 as Erlang terms (generated from CSV) — shared with Track B
└── arsim/                    rebar3 umbrella
    ├── apps/ars_kernel/      accounting kernel: state, ledgers, transitions, invariants   (library, shared with B)
    ├── apps/ars_mech/        mechanisms: CT reserve / mutual credit, loss F4–F6, AT-3 / AT-1, IT capacity / original, Gate, attribution
    ├── apps/ars_econ/        agents (D0 heuristics, D1 cohorts), markets and rationing, labour, production, crisis state machine
    ├── apps/ars_exp/         configurations, experiment registry, runs as PQCF tasks, metrics, reports
    └── test/                 PropEr properties (FI, accounting), Common Test scenarios, golden traces
```

**Dependencies:** OTP 27 (as the Ledger and PQCF); PQCF as a rebar3 dependency (application `pq`; its Rust NIF built with the pinned toolchain in PQCF's container image); PropEr; Lean 4 through `quanterall/erlang-lean4` for certificates.

### 3.2 What PQCF provides

| Need (spec v0.0.5, model v0.2.0) | PQCF facility | Use in `arsim` |
|---|---|---|
| Runs, replications, scale sweeps; results independent of how work is spread | `pq_task` behaviour; `pq_rexec:map/3` over this node or one owner's Erlang nodes (later the FVLLMP federation) | Each run = `{pq_task, ars_run_task, {Config, Seed, Horizon}}`; Monte Carlo and parameter sweeps spread over the DGX nodes |
| Reproducibility record for every result (model v0.2.0 §20, Appendix B) | `pq_rexec:map_traced/3` provenance: task SHA-256, module and code checksum, node, version, times | Stored with every experiment result in the experiment registry |
| Only approved code runs on shared nodes | Per-node allow-list of task modules | `ars_run_task` allowed on Averato nodes only |
| Deterministic random streams | Seeded ChaCha8 stream in PQCF's kernels | Behavioural randomness and shocks; if the stream is not yet exposed through PQCF's public API, **the public API is added in PQCF** (§3.5), not duplicated in `arsim` |
| Exact symbolic analysis and gradients | `pq_symbolic` (exact rationals, differentiation, compiled programs) | Closed-form checks (E-083 coverage, E-091–E-096 issuance and transfer formulas), exact sensitivities of metrics to parameters |
| Continuous dynamics | `pq_jet` (Taylor integration of ODE systems), `pq_ode` | System-dynamics parts: reserve state of charge, innovation diffusion (spec v0.0.2 §6.6), aggregate cross-checks of agent results |
| Formal certificates | Lean 4 certificates through `erlang-lean4` | Selected accounting invariants (E-085, E-089–E-090, E-100–E-101) and FI properties proved for the transition kernel |
| Analysis and charts | JSON service and Python client `pqcf` | Optional analysis notebooks and figures from experiment outputs |

PQCF is not a monetary ledger and has no economic models; those are `arsim`'s. PQCF supplies execution, provenance, randomness, exact mathematics and certification.

**Owner's direction (11 December 2026):** PQCF is the platform for the more complex mathematical calculations in **all** Averato projects. Where PQCF lacks a capability that the rings work needs, the capability is **implemented in PQCF** as a general, reusable module, not inside `arsim` (§3.5).

### 3.3 Design of the simulator

- **State:** one immutable Erlang map per period: energy (assets, deliveries with IDs), CT/AT/IT ledgers, claims ledgers (CT credit, AT exposure, IT claims), external capital (subscription register), real economy, crisis states, governance parameters.
- **Transitions:** one function per catalogue ID, `tr(Id, Proposal, State) -> {ok, State1, Postings, Events} | {error, Code}`; preconditions on the pre-state, double-entry postings, postconditions, invariants; atomic by construction (a failed transition returns the unchanged state).
- **Agents propose, the kernel decides:** agents (households, firms, producers, compute providers, AI agents with principals, investors, project companies) only submit proposals.
- **Time:** hourly energy and agent-payment steps; monthly economic close (model v0.2.0 §16); period close fails with `RECONCILIATION_FAILED` on any unexplained residual.
- **Configuration:** the `SimulationConfig` of spec v0.0.5 §17 as an Erlang map validated by `ars_exp_config`; recorded with every result.
- **Metrics:** monetary, energy, real-economy, investment, isolation, crisis and the ten participant-protection indicators (spec §13.5), per participant class.
- **Scale:** cohort weights for 500,000 to 100 million inhabitants (model v0.2.0 §15); aggregation error measured against a higher-resolution run.

### 3.4 Phases

| Phase | Content | Exit criteria |
|---|---|---|
| **S0 — Foundations** | Umbrella app; PQCF dependency built; CI; registries (state, parameters, transitions, experiments) parsed from CSV into Erlang terms; configuration schema; verify PQCF RNG access | Build and CI green; a trivial `pq_task` run traced across two nodes |
| **S1 — Accounting kernel** | Ledgers with balance classes (active, dormant, locked, escrow); claims ledgers; transitions of model v0.2.0 (TR-001…TR-027) and the v0.0.5 additions needed by K-1/K-4 (TR-028…TR-054); invariants E-085…E-101; FI-01…FI-12 as PropEr properties | All properties pass on ≥ 10⁶ random transition sequences; period close exact; golden traces recorded |
| **S2 — Mechanisms in isolation** | CT reserve (RC-1/2/3); CT mutual credit (delivery and credit issuance, classification, partial write-off, F4/F5/F6); AT-3 (bridge in, spending, provider use incl. electricity in AT, bridge out) and AT-1; IT capacity series (P90, price, fulfilment, write-down, formula transfers); Gate and subscription register; physical attribution with delivery IDs | Each mechanism's own reconciliation identities hold in isolated tests; E-089/E-090 hold for AT-3 at every close |
| **S3 — Aggregate economy (D0)** | One cohort per agent type; deterministic market matching and rationing; production, labour, prices; configurations K-0…K-4b; E-15 second pass (environment, geography); E-16 behavioural run | K-0…K-4b run reproducibly; E-16 answers whether delivery issuance + observed velocity carries transactions per scenario |
| **S4 — Heterogeneous agents (D1) and mechanism experiments** | Cohort heterogeneity; AI agents with principals, limits, breakers, resource quotas; compute providers with the resource schedule; E-17…E-25 | Each experiment registered with numeric thresholds before running; pass/fail/inconclusive reported |
| **S5 — Crisis and continuity** | Crisis state machines per ring; protected essential-service accounts; essential credit ceiling; C-A…C-E incl. **C-D simultaneous crisis** | All participant-protection indicators per class; C-D results published |
| **S6 — Scale and Monte Carlo** | 500K, 1M, 10M, 100M; replications on DGX nodes through `pq_rexec`; aggregation error and computational metrics | Scale suite complete with provenance for every run |
| **S7 — Formal verification and model v0.3.0** | Lean certificates for the kernel's key invariants via `erlang-lean4`; mathematical model v0.3.0 (three-ring base, claims ledgers, TR-028…TR-054, FI invariants) | Certificates checked; model v0.3.0 and catalogue v0.3.0 published |

**Dependencies on open decisions (spec §19):** S2 implements all options as configurations (F4/F5/F6; O-1/O-2/O-3; S1/S2/S3; P1a/P1b), so no decision blocks S. Decisions are needed for **B**, informed by S3–S5 results.

### 3.5 PQCF extensions to implement (general capabilities, reusable across projects)

Rule: **general mathematics goes into PQCF; economic meaning stays in `arsim`.** Each extension follows PQCF's own practice: a decision record in `docs/decisions/`, validation against an established reference tool, tests, and additive API changes only (API frozen until 2.0).

| Extension | Why the rings need it | Other Averato uses | Validate against |
|---|---|---|---|
| **Public seeded random-stream API** (ChaCha8 streams, independent sub-streams per agent/run, jump-ahead) | Reproducible behaviour and shocks across nodes | Any Monte Carlo work | PQCF's existing stream tests (S7) |
| **Probability distributions and sampling** (normal, log-normal, beta, gamma, Poisson, Weibull, empirical; correlated draws via copulas) | Defaults, output forecasts (P90), demand, outages | Energy forecasts, risk models | SciPy reference values |
| **Monte Carlo statistics** (confidence intervals, quantiles incl. exceedance P50/P90, convergence diagnostics, variance reduction) | Experiment reporting; IT issuance (E-092) | Energy yield, investment risk | Published test sets; SciPy |
| **Global sensitivity analysis** (Sobol indices, Morris screening) on top of `pq_rexec` | Which parameters drive results (model v0.2.0 §20.5) | All models | SALib reference results |
| **Optimisation and linear programming** (LP/MILP interface, constrained least squares) | Market clearing and rationing, dispatch, credit allocation | Energy dispatch, scheduling, logistics | HiGHS / GLPK results |
| **Sparse linear algebra and input–output models** (Leontief systems) | Sector production model (Q13) | Supply-chain analysis | Reference solvers |
| **Stochastic and system-dynamics integration** (SDEs, delays, stock-flow integration with conservation checks) | Aggregate cross-checks, reserve and diffusion dynamics | Energy and physical models | Analytical cases; `pq_jet` |
| **Time-series tools** (seasonal profiles, load and solar shapes, autocorrelation) | Hourly energy inputs; measured DGX data | Metering analytics | Standard references |
| **Calibration and estimation** (maximum likelihood, Bayesian calibration with MCMC) | Calibrating behaviour to test-city and pilot data | Any data-driven model | Published examples |
| **Resource-aware scheduling** (`pq_task:resources/1` — marked "to come" in PQCF) and the **federation executor** | Scale suite (S6) on many DGX nodes | All distributed workloads (GenHub2, Averato) | PQCF determinism tests |

These are scheduled alongside the simulation phases: the random-stream API and distributions in S0–S1; Monte Carlo statistics and exceedance quantiles in S2 (needed for IT issuance); optimisation in S3 (market clearing); sensitivity analysis and calibration in S4–S6; resource scheduling and federation in S6.

### 3.6 Measurement inputs (feeding S4)

From the DGX measurement programme (spec v0.0.5 §18): whole-node energy (node meter), GPU telemetry, GPU-hours and tokens by workload class → `e_r` with uncertainty for the resource schedule. Collected by the existing metering service, stored as a dataset with its own provenance. **A node-level power meter is required** (the GB10 exposes GPU power only).

---

## 4. Track B — Building the system

### 4.1 Components and technologies

| Layer | Component | Technology | Exists today | Change |
|---|---|---|---|---|
| Chain | Averato Chain | Our æternity v7.3.0 fork (Erlang), Hyperchain + Averato Clock | Yes (all nodes on one machine) | **Zero-fee execution** (C-3) with protocol-level anti-spam; distributed validators |
| Contracts | Ring tokens and mechanisms | Sophia | AverToken, EnergyMint, AverEscrow, MarketEscrow, AveriToken | New: CT ring, AT ring, IT series factory, mutual-credit mint, loss fund, CT–AT bridge, capacity series, attribution registry |
| Ledger | Averato Ledger | Erlang/OTP (Nova, PostgreSQL), `al_*` modules | Yes | New modules (§4.3); shared accounting kernel `ars_kernel` as a library |
| Gateway | Chain gateway | Node.js today | Yes | Keep for now; long-term option: move to Erlang beside the Ledger (separate decision) |
| Metering | Meter gateway, attestation | Node.js service on the test city today; real meters via TechUpgrade | Simulated meters | Real meters; DGX node meters; delivery IDs and attribution |
| Apps | Messenger wallet, producer dashboard, investment platform, vending, agent payments | React front ends; Erlang back ends | Yes | Three-ring wallet; provider and agent views; capacity-share subscriptions; removal of currency conversion |
| Operations | Deployment, monitoring, backups | Gitea Actions, Ansible, Docker Compose (Averato plan of 6 Dec 2026) | Partly manual | Automated pipeline; crisis and continuity dashboards |

### 4.2 Chain work (does not depend on simulation results)

1. **Zero-fee execution (C-3, FI-01).** Target: transactions carry no fee at protocol level on the Averato Chain. Work in our fork:
   - minimum gas price of zero accepted by validators and mempool, with protocol-level admission control replacing fees as spam protection: registered identities (generalized accounts or an allow-list of participant accounts), per-account quotas and rate limits, contract execution limits;
   - test on the test city, then a protocol release under the fork's versioning (`v7.3.x-averato.n`) with an announced activation height.
   
   Interim on the test city only: fee sponsorship by an infrastructure account is acceptable for testing but **does not satisfy C-3** and must not go live.
2. **Distributed validators:** three validators on three machines with three owners; API nodes; private network (from the Averato plan of 6 Dec 2026).
3. **Multi-signer administration** (decision D6) before any ring contract is deployed live.

### 4.3 Ledger modules (Erlang/OTP)

| Module | Function | Spec |
|---|---|---|
| `ars_kernel` (shared library) | Reference transitions, postings, invariants, FI checks | §7, §12, §14 |
| `al_attribution` | Delivery IDs; physical disposition vs financial attribution; one competing claim per portion | §12.2 |
| `al_credit` | Credit lines, limits, classification (performing, delinquent, bad), credit-risk inputs, crisis limit schedule | §8.5 |
| `al_loss` | Loss models F4/F5/F6; partial write-off | §8.6–8.7 |
| `al_agents` | Principals, agent registration, liability ceilings, aggregate limits, rolling breakers, quotas | §9.2, §9.5 |
| `al_bridge` | CT–AT bridge in/out with limits; E-089/E-090 reconciliation | §7.3, §9.4 |
| `al_resource_schedule` | Resource classes, measured `e_r` with uncertainty, versioned schedules, margin cap | §9.6 |
| `al_capacity` | IT series, output contracts, P90 issuance, price, allocation, fulfilment, write-down, formula transfers | §10 |
| `al_subscription` | Project subscription register; external capital ledger | §10.9, §11 |
| `al_gate` | All external flows by class; isolation metrics | §11 |
| `al_continuity` | Ring crisis states, protected essential-service accounts, essential credit ceiling, indicators | §13 |
| `al_recon` (extended) | E-085…E-090, E-100/E-101 at every close | §7, §12 |

**Removals (C-2):** the exchange (AVER bought for euros) and sell-back through AverEscrow; the 5 % exchange discount (FI-12).

### 4.4 Contracts (Sophia)

| Contract | Responsibility |
|---|---|
| `RingToken` (CT, AT) | Typed accounts per ring; transfers only between registered accounts of the right ring; no fee field; no time-based balance change |
| `MutualCreditMint` | Delivery issuance from attested deliveries (delivery ID used once); credit draw and repayment; interest-free by construction |
| `LossFund` | F4 issuance allocation / F5 pro-rata allocation / F6 guarantee pool, per decision |
| `RingBridge` | CT burn ↔ AT mint at 1:1 within principal and system limits; reconciliation events |
| `CapacitySeriesFactory` / `CapacitySeries` | One contract per IT series: issuance cap (P90), price, holders, fulfilment, write-down, formula-price transfers between eligible investors only |
| `AttributionRegistry` | Delivery IDs and their financial attribution, preventing double use |

Every contract has property tests for FI-01…FI-12 and conformance tests against `ars_kernel` traces (§7).

### 4.5 Applications

- **Messenger wallet:** CT wallet; AT agent accounts per principal with limits, ceilings and breakers; IT holdings view; no currency conversion screens.
- **Producer dashboard:** delivery issuance, debts, loss fund, internal supply policy, exports (Gate), AT receipts.
- **Provider console (new):** resource schedule, AT receipts and use, bridge-out, bonds.
- **Investment platform:** capacity-share series, output contracts, subscription register, fulfilment.
- **Vending:** CT payments (and AT for agent purchases where relevant).
- **Agent payments:** A2A protocol with AT; state channels with limits, collateral and dispute rules.

### 4.6 Build phases

| Phase | Content | Depends on |
|---|---|---|
| **B0 — Independent foundations** | Zero-fee execution prototype on the test city; distributed validators; multi-signer admin; `ars_kernel` as a library; delivery IDs and attribution in metering and Ledger; deployment automation | Nothing from S (can start now) |
| **B1 — Mechanisms on the test city** | Implement the configuration selected after S3–S5 (expected K-4: mutual credit, AT-3, capacity shares) in Ledger and contracts; removal of currency conversion on the test city; conformance tests | S3 results; decisions on F4–F6, O-1–O-3, credit authority, S1–S3 |
| **B2 — Applications on the test city** | Wallet, provider console, producer dashboard, investment platform, agent payments | B1 |
| **B3 — Pilot** | One producer with certified meters, a few consumers and providers, real agents, capped supply, test-city chain or a pilot chain | S5 (C-D results), legal opinion, security audit, Gate B of the Averato plan |
| **B4 — Live** | Phased rollout | Pilot exit criteria met for three months; zero-fee protocol release live; validators distributed |

---

## 5. Synergies between the tracks

| Shared element | How |
|---|---|
| Transition catalogue v0.3.0 | One source in `averato_rings/catalogue/`; simulator, Ledger and contracts reference the same IDs and versions |
| Accounting kernel | `ars_kernel` is used by the simulator and called by the Ledger to validate every posting batch before commit |
| Property tests | The same FI and accounting properties run against the simulator kernel, the Ledger and the contracts |
| Golden traces | Simulator runs produce transition traces that the Ledger and contracts must replay with identical postings |
| Measurement data | DGX and meter data feed both the simulator's resource schedule and the Ledger's published schedule |
| Crisis indicators | Computed by the same functions in the simulator and in `al_continuity` dashboards |

---

## 6. Testing and verification

| Level | Tool | Scope |
|---|---|---|
| Properties | PropEr | FI-01…FI-12; reconciliation identities; atomicity (failed transition leaves state unchanged); no double attribution |
| Unit and scenario | EUnit, Common Test | Each transition; each mechanism in isolation; configurations K-0…K-4b |
| Determinism | PQCF tasks with 1 and N workers/nodes | Same results however spread; provenance recorded |
| Formal | Lean 4 via `erlang-lean4` | Selected kernel invariants and FI properties |
| Conformance | Golden-trace replay | Ledger and contracts vs `ars_kernel` |
| Chain | Hyperchain partition and fee tests | Zero-fee admission control under spam load |
| Economic validation | Registered experiments | Pre-registered numeric thresholds; pass / fail / inconclusive |

---

## 7. Conformance between simulation and system

1. A transition sequence from a simulator run is exported as a golden trace (proposals, expected postings, expected post-state digests).
2. The Ledger (on a test database) and the contracts (on the test chain) execute the same proposals.
3. Postings and state digests must match exactly; any difference fails the build.
4. Traces cover every transition ID and every failure code at least once, plus crisis sequences from C-A…C-E.

---

## 8. Gates

| Gate | Condition | Opens |
|---|---|---|
| G-S1 | Accounting kernel passes all properties; period close exact | S2, B0 kernel library |
| G-S3 | K-0…K-4b comparative results; E-16 behavioural answer | Design decisions; B1 |
| G-S5 | C-D simultaneous-crisis results with all protection indicators | B3 pilot (with G-L, G-A) |
| G-L | Written legal opinion (MiCA, payments, crowdfunding, energy) | B3 |
| G-A | External security audit of contracts and our fork changes | B3 |
| G-C | Zero-fee protocol release proven on the test city under spam load | B4 |
| G-P | Pilot runs three months with no gap between tokens and metered deliveries | B4 |

---

## 9. Indicative sequence

Durations are indicative for planning discussion, not commitments; they assume one engineering team working with Claude and the DGX nodes available.

| Period | Simulation | Build |
|---|---|---|
| Month 1 | S0, S1 | B0: zero-fee prototype design, validator distribution, kernel library skeleton |
| Month 2 | S2 | B0: delivery IDs and attribution; deployment automation |
| Month 3 | S3 (first comparative results, E-16 behavioural) | B0 complete; preparation of B1 |
| Months 4–5 | S4, S5 (crisis C-A…C-E) | B1 on the test city (after G-S3 and decisions) |
| Month 6 | S6, S7 (scale, Lean, model v0.3.0) | B2 applications on the test city |
| After | Ongoing experiments | B3 pilot after G-S5, G-L, G-A; B4 after G-C, G-P |

---

## 10. Risks

| Risk | Mitigation |
|---|---|
| Zero-fee execution weakens spam protection | Identity-based admission, quotas, rate limits; spam load tests before G-C |
| Mutual-credit losses or credit contraction | E-22, C-B; published limit-cut schedule; loss models compared |
| AT accumulation with providers | AT-3 bridge-out; E-25 |
| Simulator and system diverge | Shared kernel; golden-trace conformance |
| PQCF API changes | PQCF's API is frozen until 2.0 (additive only); pin a release |
| A needed capability is missing in PQCF | Implement it in PQCF (§3.5) with a decision record and reference validation; never a private copy in `arsim` |
| Legal classification blocks a mechanism | Legal review in parallel; mechanisms stay configurable |
| Measurement gaps (no node meter) | Procure node-level meters for DGX nodes early |

---

## 11. First concrete steps

1. Create `averato_rings/arsim` with the PQCF dependency; build PQCF's NIF in its container; CI.
2. Write the PQCF decision records for the first extensions (public random-stream API, distributions, Monte Carlo statistics with exceedance quantiles) and implement them in PQCF.
3. Generate catalogue v0.3.0 terms from the CSV registries plus TR-028…TR-054.
4. Implement the ledger structures, balance classes and the first transitions (mint, transfer, burn for CT/AT/IT; delivery issuance; bridge in/out) with FI properties.
5. Start the zero-fee execution study in our æternity fork (mempool and validator minimum gas price, admission control).
6. Order a node-level power meter for the DGX node(s).

## Document control

| Item | Value |
|---|---|
| Name | Averato Rings — Implementation Plan |
| Version | 0.1 |
| Date | 2026-12-11 |
| Based on | Payment Rings v0.0.5; Mathematical Model v0.2.0; PQCF 1.4.0 (commit 8bc04c6) |
| Next | 0.2 after S0 (PQCF integration verified) and the first design decisions |
