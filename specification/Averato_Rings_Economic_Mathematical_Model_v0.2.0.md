# Averato Rings Economic Mathematical Model

## Mathematical Specification

**Document version:** 0.2.0  
**Status:** Research specification — AB-SFC baseline with frozen prototype configurations  
**Date:** 2026-12-10  
**Companion document:** *Averato Payment Rings — Functional and Simulation Specification*, version 0.0.2  
**Purpose:** Define an implementable Agent-Based / Stock-Flow Consistent (AB-SFC) mathematical economy, including state variables, accounting identities, atomic transitions, market allocation, agent decision rules, scale experiments and falsification criteria.

---

# Executive summary

## Purpose and strategic objectives

The **Averato Rings Economic Mathematical Model** is the quantitative research specification for studying the behaviour of the Consumer Ring (CT), Investment Ring (IT), physical energy reserve and external Gate as one dynamic economy. It is not a claim that the proposed monetary architecture is already feasible or superior to alternatives.

The model investigates three strategic objectives:

1. **Isolation:** whether the internal monetary system can be insulated from external monetary and financial instability while maintaining controlled access to real energy, goods, services and other permitted external inputs.
2. **Crisis protection:** whether both rings can preserve their defined accounting and reserve rules, and maintain essential economic activity, through energy shortages, reserve losses, redemption surges, production crises and external shocks.
3. **Productive development:** whether investment can finance real projects and R&D that improve quality-adjusted productivity, lower real unit costs and improve affordability.

The modelling philosophy is **discover rather than assume**. The simulator must be capable of showing that a reserve design is infeasible, a Gate rule transmits external shocks, an investment mechanism fails to procure real resources, or a crisis policy produces unacceptable shortages.

## Method

The baseline method is **Agent-Based Stock-Flow Consistent modelling (AB-SFC)**. Stock-flow consistency provides the accounting identities; system-dynamics equations represent feedback and delays; agents propose economic decisions. A deterministic transition engine validates and applies every proposal. No agent can create money, energy, inventory or capital by decision alone.

The core system has four connected model modules and one cross-cutting mechanism:

- **Energy and reserve:** generation, storage, energy and power availability, losses, eligibility, reserve costs and delivery.
- **Monetary rings:** CT/IT stocks, accounts, transfers, issuance, destruction, backing regimes and redemption.
- **Real economy:** households, firms, labour, production, goods, services, inventories, prices and capital.
- **Investment and projects:** IT commitment, procurement, project execution, productive assets and R&D.
- **External Gate:** verified energy acquisition, external trade, fiat exposure, redemption boundary and arbitrage channels.

## Frozen reference configurations for the first prototype

The broader design space remains open, but the first prototype must run three fully labelled reference configurations:

- **RC-1 — Reserve-constrained issuance + P1 strict separation:** no par redemption claim; issuance is capped by eligible ring-specific reserve. IT projects obtain CT procurement funding independently. This is the primary deterministic accounting baseline, not an endorsement of non-redeemable issuance.
- **RC-2 — Full-par backing + rate-limited delivery + P1:** all outstanding tokens retain the defined par energy claim; delivery is rate-limited by power and operational capacity. Procurement remains strictly separated. This tests the full-liability reserve case.
- **RC-3 — Reserve-constrained issuance + P2 project-only energy-parity bridge:** the bridge is permitted only for an approved project, under a fixed rate/volume limit, through burn/reallocation/reissue accounting at the defined energy denomination. It is not general CT/IT wallet convertibility. This is a counterfactual, not an adopted policy.

P3 separate co-financing remains an explicit alternative in investment experiments. These reference configurations are for MM-1 to MM-4 and must be recorded with every result.

## First implementation target

The first deliverable remains deliberately small and deterministic: a few reserve assets, separate CT/IT allocations, token issuance/transfer/burn, one household cohort, one firm, one investor, one provider, one project, one Gate transaction, and reserve-loss/crisis transitions. All three reference configurations must be executable. No sophisticated learning or language-model agent is required.

## Accounting principles

At each monthly close, energy, CT/IT, real-economy and (when enabled) claims ledgers must reconcile. There must be **zero unexplained residuals**. Rounding is explicit and recorded. A transition is atomic, precondition-checked and auditable. A committed physical event is not erased; a correction is represented by a compensating event. Protocol actions must preserve the applicable backing floor; environmental losses may cause impairment and must trigger it observably.

## Key open decisions

The largest unresolved decisions remain: backing/redemption rights (Q1), delivery boundary (Q2), reserve asset eligibility (Q3), IT rights and project procurement (Q5–Q6), verification and governance (Q8–Q9), import/export boundary (Q10), and crisis rationing (Q12). The dependency table in §24 identifies the minimum answer required for each model milestone.

## How to read this document

- **Economists:** begin with §§0–4 for boundaries, states and accounting; then §§5–12 for economic mechanisms and policy.
- **Implementers:** begin with §§1–4, §§13, 16–17 and the transition catalogue. Use the machine-readable state, parameter and transition registries supplied with this document.
- **Formal-methods reviewers:** focus on §§2, 3, 4, 11, 17 and 21. Treat the transition catalogue as the shared contract between the Python simulator and Lean model.
- **Governance and policy reviewers:** focus on §§4, 9, 11, 12, 19 and 24. Distinguish rule choices from empirical parameters.

The long state-variable dictionary is maintained in `averato_state_variable_registry_v0.2.0.csv`; parameters are in `averato_parameter_registry_v0.2.0.csv`; transitions are in `averato_transition_catalogue_v0.2.0.csv`; experiment registrations are in `averato_experiment_registry_v0.2.0.csv`; frozen prototype choices are recorded in `averato_reference_configurations_v0.2.0.json`. The registries are versioned with the specification and form part of the normative implementation package.

## Module and dependency map

```text
          EXTERNAL INPUTS / SHOCKS
                     |
                     v
             EXTERNAL GATE (§9)
                     |
   +-----------------+-----------------+
   |                 |                 |
   v                 v                 v
ENERGY & RESERVE  MONETARY RINGS   REAL ECONOMY
    (§3)             (§4)          (§5–6, 8, 10)
   |                 |                 |
   +----------+------+-----------------+
              |
              v
       INVESTMENT / PROJECTS (§7)
              |
              v
       PRODUCTIVITY / R&D (§8)
              |
              v
       PRICES / DEMAND / OUTPUT (§5–6, 10)
              |
              v
       CRISIS & POLICY FEEDBACK (§11–12)
              |
              v
      MONTH-END LEDGER RECONCILIATION (§2, 17)
              |
              v
       EXPERIMENTS / SCALE / VALIDATION (§15, 19–21)
```

Cross-cutting: agent proposals (§13) enter the transition engine (§16); the engine validates all updates against the ledgers and invariants (§17). Hourly energy calculations feed monthly economic periods.

# 0. Document status, scope and modelling philosophy

## 0.1 Purpose

This document defines the mathematical model used to investigate the behaviour of the Averato double-ring economy and its external Gate. It is intended to be sufficiently precise to implement as a deterministic simulator, extend with stochastic behaviour and heterogeneous agents, and selectively formalise in Lean 4.

The model represents five connected elements:

1. The physical energy system and ring-specific energy reserve.
2. The Consumer Ring, denominated in Consumer Tokens (CT).
3. The Investment Ring, denominated in Investment Tokens (IT).
4. The real economy: households, firms, labour, goods, services, capital and projects.
5. The external Gate through which permitted real-world interactions occur.

The model's primary purpose is not to prove that Averato is successful. It is to discover under which assumptions, parameters and institutional rules the system is feasible, stable, resilient and capable of supporting productive development.

## 0.2 Relationship to the functional specification

The Payment Rings Functional and Simulation Specification defines the intended system, goals and operational principles. This document defines a mathematical representation for testing them.

Where a system design decision remains unresolved, this document defines alternative model configurations. It must not silently choose an architecture simply to make the equations easier to implement.

The mathematical model does not itself specify production smart contracts, legal rights, tax rules, regulatory treatment or a live deployment. Those are outside the present scope.

## 0.3 Strategic objectives represented by the model

The model must allow the following objectives to be investigated separately and jointly:

**Objective 1 — Isolation.** Determine whether the internal monetary system can be insulated from external monetary and financial instability while retaining explicitly controlled access to real energy, goods, services and other permitted external inputs.

**Objective 2 — Crisis protection.** Determine whether the integrity and continuity of each ring can be maintained during energy shortages, reserve losses, redemption surges, production crises and external shocks.

**Objective 3 — Productive development.** Determine whether the Investment Ring can finance real development, R&D and productive investment that raise productivity, improve quality, lower quality-adjusted real unit costs and support sustainable growth in the Consumer Ring's real economic activity.

These are hypotheses to test, not results to assume.

## 0.4 Modelling approach

The model combines three complementary approaches:

- **Stock-flow-consistent accounting (SFC):** every stock and flow must reconcile. Token transfers do not create money; goods sales transfer ownership; energy cannot be counted twice.
- **System dynamics:** feedback loops, delays, reserve dynamics, production capacity, prices and crises evolve over time.
- **Agent-based modelling (ABM):** consumers, firms, investors and providers make decisions according to explicit, configurable rules.

These are not separate economies. They are three views of one coherent model. The same accounting identities apply whether an economic participant is represented individually, as a cohort or as an aggregate sector.

## 0.5 Modelling principles

1. **Accounting before behaviour.** Implement and test conservation identities before adding sophisticated decision rules.
2. **Stocks and flows are distinct.** A balance at a point in time must not be confused with a flow over a period.
3. **Physical and monetary quantities are distinct.** A kWh, CT, IT and unit of a good are different dimensions.
4. **No assumed money-equals-inventory identity.** Total CT is not required to equal the current value of unsold goods.
5. **No assumed productivity outcome.** Innovation and productivity improvements must be exogenous in early experiments and endogenous only in later, separately tested experiments.
6. **No assumed market-price parity.** An energy denomination does not automatically make CT or IT redeemable at an external electricity price.
7. **No hidden cross-ring conversion.** Any proposed interaction between CT and IT must be an explicit, separately selectable settlement mechanism.
8. **No unbacked issuance.** The exact reserve test depends on the selected redemption/backing regime, which is an explicit model parameter.
9. **Scale-independent rules.** The same equations apply at 500,000, 1 million, 10 million and 100 million inhabitants; population size changes the state and parameters, not the accounting logic.
10. **Reproducibility.** Every run records its parameter set, initial state, random seed, model version and experiment identifier.

## 0.6 Model boundaries

The initial economic model contains the following principals:

- Households / Consumers.
- Firms.
- Investors.
- Energy Providers.
- Investment Projects (including project accounts or project entities).
- Reserve Custodian(s).
- Independent energy / asset attestation functions.
- Monetary Policy Authority (represented initially by deterministic policy rules).
- External participants and external markets.

For the first simulator, the reserve custodian, attestor and policy authority may be modelled as institutional processes rather than intelligent agents. Consumers, Firms, Investors and Providers are the core economic agents.

The intended blockchain is an execution and record-keeping layer. Its Proof-of-Stake consensus and zero transaction-cost design do not alter the economic equations. Transaction fees are set to zero in the baseline unless a later implementation experiment introduces other operational costs.


## 0.7 Baseline methodology: AB-SFC

The baseline is explicitly an **Agent-Based Stock-Flow Consistent (AB-SFC)** model. The same entity state and ledger entries are used by both the aggregate accounting model and the agent layer.

The implementation sequence for decision rules is:

- **D0 — Transparent deterministic heuristics:** fixed, inspectable rules for household consumption, firm production, investor project selection and provider operation. D0 is mandatory for MM-1 through MM-4.
- **D1 — Heterogeneous cohorts:** distributions of income, preferences, productivity, firm size, risk tolerance and information. Cohort aggregation must preserve stock-flow totals and be validated against a higher-resolution reference.
- **D2 — Adaptive expectations and learning:** optional bounded updates to forecasts, routines or strategies. D2 is not part of the first prototype and must be compared with a non-learning control.

System-dynamics feedback is represented through the same transition equations and delayed state updates. No separate aggregate model may bypass agent-level or sector-level accounting.

## 0.8 Frozen reference configurations for MM-1 to MM-4

The following configurations are frozen as **reference experiments**, not as final monetary policy decisions. Implementations must support them without changing the underlying ledger or transition definitions.

| ID | Q1 backing regime | Q6 procurement architecture | Redemption / settlement interpretation | Purpose |
|---|---|---|---|---|
| RC-1 | Regime C: reserve-constrained issuance, no par redemption claim | P1: strict separation | Reserve determines issuance cap; holders do not have a fixed kWh redemption claim. Project procurement requires an independently funded CT budget. In the deterministic prototype, this budget is transferred from a pre-funded CT project-sponsor/firm treasury account; its CT source and original distribution are recorded, and no new CT is created by IT commitment. | Primary deterministic accounting baseline |
| RC-2 | Regime A: full par redemption | P1: strict separation | Full reserve liability for all outstanding CT/IT; delivery may be rate-limited by power and an explicit service schedule. | Test the physical and economic cost of full redemption |
| RC-3 | Regime C: reserve-constrained issuance, no par redemption claim | P2: project-only energy-parity bridge | Approved projects may use a capped burn/reallocate/reissue settlement at the reference energy denomination. No general wallet exchange or secondary cross-ring market is permitted. | Counterfactual test of investment procurement and ring-separation trade-offs |

**Reference assumptions common to RC-1/2/3:** one delivery region and one energy node for MM-1 to MM-4; hourly reserve asset updates coupled to monthly economic accounting; no internal debt or trade credit in MM-1 to MM-4; zero blockchain transaction fee; no stochastic agent learning; deterministic market matching and rationing; reserve lots are uniquely identified; all external Gate energy is measured at the specified delivery boundary. Physical, monetary and economic parameter values remain in the parameter registry and are not silently hard-coded.

**RC-3 P2 transition definition:** a project must be approved and have a verified procurement need. A bridge execution burns the specified IT amount from project escrow, releases the matching eligible energy allocation from the IT reserve bucket, allocates the same net eligible energy amount to the CT reserve bucket, and mints or transfers the corresponding CT to a project-restricted CT procurement escrow. The conversion ratio, rounding, maximum IT/CT-equivalent volume per month, maximum fraction of total IT supply per period, reserve checks and project whitelist are explicit. The initial limits are parameterised as `P2_bridge_rate_max` and `P2_bridge_share_max`; values remain TBD until the design authority sets them. If any leg fails, the whole transition is rejected. This is a restricted cross-ring conversion and must be reported as such; it must never be described as strict ring separation. Before the IT burn commits, the project must record any investor ownership, participation or return rights in the project-rights/claims registry. Burning IT does not silently erase a separately defined project right; if no project right is defined, the run must record that the IT commitment carries no continuing financial claim.

**P1 definition:** IT is committed to project escrow and records the investment allocation/rights. Project labour, equipment, materials and services are paid from a separate CT procurement budget funded by an identified CT source. IT does not itself create CT purchasing power or real inputs.

**P3 definition:** investor IT commitment and independently contributed CT procurement funds are both required; neither is converted into the other. P3 remains an experiment alternative but is not one of the three frozen reference runs.


---

## 0.9 Equation numbering

The core displayed equations retained from v0.1.0 are numbered `E-001` through `E-070`. Supplemental v0.2.0 equations are numbered `E-071` through `E-081` by module topic. Equation IDs are stable references and are not intended to imply document-line order; comparator formulae in E-13 are labelled by comparator ID within that section. The short name preceding each equation is its stable human-readable identifier. Equation references in implementation comments, experiment manifests and reviews should use these IDs. A material change to an equation requires a specification change record; IDs are not reused for different meanings.

## 0.10 Change summary from v0.1.0

Version 0.2.0 retains the v0.1.0 economic model and adds: (a) an explicit AB-SFC methodology and D0/D1/D2 agent decision hierarchy; (b) three frozen reference configurations RC-1/2/3; (c) a dependency graph and minimum viable answers for Q1–Q15; (d) atomic proposal-validation-commit transitions, compensating events, rounding accounts and month-end zero-unexplained-residual requirements; (e) deterministic market matching and rationing; (f) project resource-security tracking, including IT committed but not yet backed by secured real inputs; (g) quantitative Gate/isolation measures; (h) aggregation-error and computational reporting for all scale runs; (i) pre-registered falsification rules; (j) skeletal mathematical comparators; (k) a shared versioned transition catalogue and priority Lean proof targets; and (l) machine-readable state-variable and parameter registries.

# 1. Notation, indices, units and time

## 1.1 Indices

| Symbol | Meaning |
|---|---|
| `t` | Monthly economic period |
| `h` | Hourly energy interval |
| `n` | Consumer or household agent / cohort |
| `i` | Firm agent |
| `k` | Investor agent |
| `v` | Energy provider |
| `p` | Investment or R&D project |
| `g` | Goods or services category |
| `s` | Production sector |
| `a` | Energy reserve asset |
| `r` | Region, location or delivery node |
| `m` | External market or counterparty class |

## 1.2 Time resolutions

The baseline coupling is:

- Energy generation, storage, dispatch, losses and delivery: hourly.
- Production, labour, wages, consumption, pricing and investment accounting: monthly.
- Long-run reporting: annual and multi-year.

A month contains the actual number of hourly intervals for that calendar month in production software. For initial experiments, a fixed 30-day month may be used, but the convention must be recorded.

Let `H(t)` be the set of hourly intervals belonging to month `t`. Monthly energy quantities are the sum of the hourly quantities, not a second independently generated estimate.

## 1.3 Units

| Quantity | Unit |
|---|---|
| Energy | kWh or MWh |
| Power | kW or MW |
| Money in Consumer Ring | CT |
| Money in Investment Ring | IT |
| CT reference denomination | 1 CT = 1 kWh-equivalent reference quantity |
| IT reference denomination | 1 IT = 1 MWh = 1,000 kWh-equivalent reference quantity |
| Goods | physical units, kg, litres, service-hours or sector-specific units |
| Prices | CT per unit of good/service, unless explicitly an external numeraire |
| Labour | person-hours or full-time-equivalent months |
| Productive capital | physical capacity or constant-price capital units |
| Productivity | output per unit of labour, energy, material or capital |
| Time | hours, months, years |

Define the denomination constants:

**E-001 — Energy denomination constants.**

\[
q_{CT}=1\;\text{kWh-equivalent per CT}, \qquad q_{IT}=1000\;\text{kWh-equivalent per IT}.
\]

The denomination is an accounting reference. It is not, by itself, a guarantee of redemption, a market price or a statement that one CT always purchases one kWh of electricity.

## 1.4 Numerical representation

The reference mathematical model may use rational numbers. The executable simulator should use fixed-point or integer subunits wherever balances and physical units require exact conservation. Floating-point calculations may be used for behavioural functions, optimization and statistical summaries, but their results must be rounded under explicit rules before authoritative ledger updates.

Rounding residuals must be recorded in a named rounding account or carried forward. They must never silently create CT, IT or energy.

## 1.5 Sign convention

For flow equations, inflows are positive and outflows are negative unless a formula explicitly writes additions and subtractions. All flows must identify the account or physical location from which they originate and the destination to which they move.

---

# 2. System state and accounting architecture

## 2.1 Global state

The economy at monthly time `t` is represented by:

**E-002 — Global economy state vector.**

\[
S_t = (S_t^E,S_t^{CT},S_t^{IT},S_t^R,S_t^P,S_t^X,S_t^G),
\]

where:

- `S^E`: physical energy generation, storage, reserve allocation and delivery state.
- `S^CT`: Consumer Token balances and monetary flows.
- `S^IT`: Investment Token balances and monetary flows.
- `S^R`: real-economy stocks, including inventories and productive capital.
- `S^P`: investment projects and R&D state.
- `S^X`: external Gate and external-sector state.
- `S^G`: governance, verification and crisis-state variables.

The state transition is:

**E-003 — Dynamic state transition.**

\[
S_{t+1}=F(S_t,U_t,\Theta,\varepsilon_t),
\]

where `U_t` contains agent decisions and policy actions, `Θ` contains model parameters and `ε_t` contains exogenous shocks and random draws.

The transition function is implemented as a sequence of atomic, auditable sub-transitions. A model period is complete only after all ledgers reconcile.

## 2.2 The three primary ledgers

The system must maintain three distinct primary ledgers:

1. **Physical energy ledger:** generation, imports, storage, charging, discharging, consumption, exports, losses, reserve allocation and delivery power.
2. **Monetary ledgers:** CT and IT issuance, destruction, transfers, balances, escrow, redemption and settlement.
3. **Real-economy ledger:** production, inventory, sales, consumption, capital formation, depreciation, labour and project outputs.

These ledgers interact only through explicitly defined transactions. For example, a firm purchasing electricity with CT changes its CT balance and its energy consumption, but it does not change the total CT supply.

## 2.3 Optional financial claims ledger

If the model introduces loans, trade credit, leases, project claims, ownership shares or other financial contracts, it must maintain an additional claims ledger. Every claim must have:

- an issuer;
- a holder;
- a denomination;
- a maturity or settlement rule;
- a repayment or distribution rule;
- a default/loss allocation rule;
- an accounting counterpart.

The baseline monetary backing must not count external debt, derivatives, collateralized claims or financial assets as eligible energy reserve. Internal trade credit may be introduced only as an explicit extension and must not create CT or IT.

## 2.4 Sector balance reconciliation

For each sector, the simulator must reconcile changes in CT/IT balances with transactions, income, transfers, issuance, destruction and any authorised distribution. At the aggregate level:

**E-004 — CT account reconciliation.**

\[
\sum_{a\in\mathcal{A}_{CT}} B^{CT}_{a,t}=M^{CT}_t,
\]

**E-005 — IT account reconciliation.**

\[
\sum_{a\in\mathcal{A}_{IT}} B^{IT}_{a,t}=M^{IT}_t,
\]

where `A_CT` and `A_IT` are the permitted account sets and `B` denotes balances. Escrow and system settlement accounts are included exactly once. A token held in escrow is not counted again as belonging to its depositor.

## 2.5 Principal and agent distinction

An economic principal is the household, firm, investor, provider or institution whose assets, liabilities, rights and obligations are represented. An agent is a decision process acting for that principal under an explicit mandate. A principal may be represented by one agent, several functional agents, or an aggregate cohort in the simulation. The number of software agents must not change the accounting identity or economic role.

## 2.6 Initial state and genesis conditions

The model must define a complete initial state before the first simulation period. Initial conditions include:

- population and household cohorts;
- firms, sectors, production technologies and productive capital;
- initial goods inventories and essential supply capacity;
- energy generation assets and reserve assets;
- verified, deliverable and uniquely identified reserve lots;
- CT and IT outstanding supply and every initial wallet/escrow balance;
- investors, projects and project lifecycle states;
- external Gate counterparties and permitted external flows;
- initial wages, prices, expectations and behavioural parameters.

No CT or IT may exist in the initial state unless it was created by a defined genesis issuance transition that satisfies the selected backing regime. At genesis:

**E-006 — Genesis monetary reconciliation.**

\[
\sum_a B^{CT}_{a,0}=M^{CT}_0,\qquad
\sum_a B^{IT}_{a,0}=M^{IT}_0,
\]

and all initial ring-specific reserve allocations must satisfy the applicable backing requirement or begin in an explicitly declared non-operational/IMPAIRED state. Goods and productive capital may exist at genesis as initial real assets, but their valuation must not be used to fabricate token backing.

The initial CT distribution, IT distribution and initial inventories must be documented. They are economically important because different initial distributions can produce different prices, liquidity and wealth outcomes.

## 2.7 State initialization checks

Before a run starts, the simulator must verify:

1. all initial physical and monetary quantities are non-negative;
2. every initial token is represented in exactly one account;
3. every reserve lot has one unique eligibility and allocation status;
4. no reserve lot is allocated to both rings;
5. all initial projects have valid funding and procurement states;
6. the energy system can satisfy its declared initial balance;
7. all agent weights sum to the specified population;
8. all required parameters have units and valid ranges.


## 2.8 Atomic transition contract

Every state-changing operation must be represented by a versioned transition with the following fields:

1. unique transition ID and version;
2. initiating principal/agent and authority scope;
3. preconditions evaluated against one immutable pre-state;
4. complete list of debits, credits and physical state changes;
5. postconditions and invariant checks;
6. event timestamp and idempotency key;
7. audit record and rejection reason if validation fails.

A transition is **atomic**: either every ledger posting and state update is committed, or none is committed. Agents submit proposals only; they never directly mutate authoritative balances, reserves, inventories or crisis state. The transition engine validates the proposal and commits it atomically.

A committed physical event cannot always be literally reversed (for example, consumed electricity or delivered goods). Reversibility therefore means **accounting reversibility**: a transaction may be cancelled before commit; after commit, any correction must be a new, linked compensating event with a complete audit trail. No historical event is silently deleted or rewritten.

## 2.9 Reconciliation residuals, rounding and tolerances

The following residuals are first-class state/reporting variables:

- `R_energy[r,h]`: energy-balance residual by node and hour;
- `R_CT[t]`, `R_IT[t]`: monetary account-to-supply residuals;
- `R_goods[g,t]`: goods inventory residual;
- `R_capital[s,t]`: capital stock-flow residual;
- `R_claims[c,t]`: claims-ledger residual, when enabled;
- `R_round_CT[t]`, `R_round_IT[t]`, `R_round_E[t]`: explicit rounding carry/residual accounts.

At every month-end close, the energy, CT/IT, real-economy and (if enabled) claims ledgers must reconcile. The requirement is **zero unexplained residual**. A declared rounding residual may be non-zero only if it is fully explained by the specified fixed-point conversion and is carried in a named account; its magnitude and cumulative drift must remain within pre-registered bounds.

No numerical tolerance may be used to hide a structural accounting error. Tolerances are for representation/solver diagnostics only and must be stated with units. The parameter registry must define `tol_energy`, `tol_money`, `tol_goods`, `tol_capital`, the reserve coefficients `rho_CT` and `rho_IT`, the P2 rate/volume limits, and the smallest monetary/physical subunits. The deterministic prototype must demonstrate exact reconciliation in integer/fixed-point ledger units.

## 2.10 Ledger close and no-unexplained-residual rule

A monthly period can be marked complete only after the following closing tests pass:

- sum of CT account balances equals outstanding CT after authorised issuance and burn;
- sum of IT account balances equals outstanding IT after authorised issuance and burn;
- hourly energy balances reconcile and monthly energy totals are the sum of hourly entries;
- goods, materials and inventory balances reconcile;
- capital additions, depreciation and disposals reconcile;
- project escrow and committed funds reconcile;
- any enabled claims ledger reconciles issuer and holder positions;
- every rounding residual is posted and within its declared bound.

If any test fails, the period is marked `RECONCILIATION_FAILED`; no next-period economic actions may be committed until the failure is diagnosed or a formal correction event is posted.


## 2.11 Transaction counterpart and sector-flow consistency

Every transaction must identify both sides of the transfer. For an ordinary CT payment of amount `x`, the payer account is debited by `x` and the payee account is credited by `x`; the same rule applies to IT transfers. Wages, sales receipts, rents, fees, project contributions, Gate payments and distributions must all have a named source and destination account. A one-sided entry is invalid.

For sector `s`, a generic CT balance identity is:

**E-071 — Sector CT stock-flow identity.**

\[
B^{CT}_{s,t+1}=B^{CT}_{s,t}+R^{CT}_{s,t}-P^{CT}_{s,t}+T^{CT,in}_{s,t}-T^{CT,out}_{s,t}+Mint^{CT}_{s,t}-Burn^{CT}_{s,t},
\]

where `R` and `P` are operating receipts/payments excluding separately recorded transfers, and `T_in/T_out` are transfers from/to other sectors. The same form applies to IT with IT-typed accounts. Summing all sectors cancels internal transfers; the aggregate change in outstanding money is explained only by authorised mint and burn. A separate system/issuer counterpart account must record the accounting counterpart of issuance and destruction under the selected backing regime.

When a claims/credit extension is enabled, every financial asset must have a matching liability in another sector. The sum of sector net lending/borrowing positions, including the external sector, must reconcile to zero within the declared accounting boundary. Credit must not be introduced without this claims ledger.


---

# 3. Energy system and reserve model

## 3.1 Energy generation and physical balance

For each location `r` and hour `h`, energy balance is:

**E-007 — Hourly nodal energy balance.**

\[
G_{r,h}+I_{r,h}+D_{r,h}+F^{in}_{r,h}
= C_{r,h}+X_{r,h}+L_{r,h}+Ch_{r,h}+Curt_{r,h}+F^{out}_{r,h},
\]

where:

- `G`: generation;
- `I`: external energy imports;
- `D`: storage discharge delivered to the local bus;
- `F^in`, `F^out`: network transfers in and out;
- `C`: final and productive consumption;
- `X`: exports;
- `L`: network and conversion losses not already embedded in asset efficiency;
- `Ch`: energy sent to storage;
- `Curt`: curtailed generation.

If a simplified single-node model is used, network transfer terms are zero, but imports, exports and losses must remain explicit.

For each hour, the balance residual must be zero within the declared numerical tolerance. In exact accounting mode, it must be exactly zero.

## 3.2 Energy reserve asset classes

The reserve may consist of several asset types. Candidate classes include:

- battery storage;
- pumped-hydro storage;
- hydrogen or other chemical energy stores with a verified electricity conversion route;
- fuel inventories linked to registered generation equipment;
- other physical energy carriers accepted by the reserve eligibility policy.

An asset is not eligible merely because it exists or has a market value. It must have verified ownership/control, measured inventory, a defined conversion path, a deliverability location, conversion efficiency, operating limits, maintenance status and an auditable custodian.

Historical cumulative energy production, nameplate generating capacity, unverified future production and financial claims are not reserve energy.

## 3.3 Asset-level reserve dynamics

For a generic energy storage asset `a` during hour `h`:

**E-008 — Storage asset state transition.**

\[
E_{a,h+1}=(1-\sigma_a)E_{a,h}+\eta^{ch}_a C_{a,h}-\frac{D_{a,h}}{\eta^{dis}_a}-L^{other}_{a,h},
\]

subject to:

**E-009 — Storage energy bounds.**

\[
0\le E_{a,h}\le E^{max}_a,
\]

**E-010 — Storage power bounds.**

\[
0\le C_{a,h}\le P^{ch}_a\Delta h,
\qquad
0\le D_{a,h}\le P^{dis}_a\Delta h.
\]

Here:

- `σ_a`: hourly self-discharge or standing loss rate;
- `ηch_a`: charge efficiency;
- `ηdis_a`: discharge efficiency;
- `Pch_a`, `Pdis_a`: charging and discharging power limits;
- `Emax_a`: usable energy capacity;
- `Δh`: duration of the interval, normally one hour.

For fuel or hydrogen inventories, the state variable may be measured in MWh-thermal, kg or another carrier unit. The model must convert that inventory into **net deliverable electrical kWh** using conservative, asset-specific conversion factors and power limits. Different carriers must not be added as raw physical quantities.

## 3.4 Net deliverable reserve energy

For each reserve asset, define:

**E-011 — Net deliverable reserve energy.**

\[
E^{net}_{a,horizon}=E^{inventory}_a\times\eta^{conversion}_a\times(1-h_a)-E^{committed}_a,
\]

where `h_a` is a haircut for uncertainty, degradation, location, conversion risk or operational unavailability. This simple expression is a screening formula. The authoritative calculation should simulate the actual delivery path and constraints over a specified horizon.

Reserve energy must be expressed as net deliverable electrical energy at a defined delivery boundary. A stored carrier that cannot be converted or delivered under the applicable conditions is not fully eligible.

## 3.5 Location and time constraints

Energy is not homogeneous across time and location. The reserve model must therefore support reserve assets grouped by:

- location or delivery node;
- technology and carrier;
- custodian;
- expected delivery window;
- discharge power band;
- verification status.

For a multi-node model, define the deliverability matrix `A_{r,a}` describing whether asset `a` can deliver energy to node `r` and at what effective capacity. A reserve asset at one node must not be treated as immediately available to a disconnected or constrained node.

## 3.6 Separate allocation buckets

Every eligible reserve lot must be assigned to exactly one of:

- `E_CT`: energy allocated to CT backing;
- `E_IT`: energy allocated to IT backing;
- `E_U`: verified but unallocated reserve energy;
- `E_O`: energy not eligible or not yet verified.

At any time:

**E-012 — Exclusive reserve allocation bound.**

\[
E_{CT}+E_{IT}+E_U\le E_{eligible,total}.
\]

The same reserve lot cannot appear in more than one bucket, cannot be pledged to an external party and cannot simultaneously support both rings.

The model must retain lot-level identifiers or equivalent unique allocation keys so that double counting can be tested.

## 3.7 Energy and power coverage

For ring `j` (`j∈{CT,IT}`), define required backing energy `R^{req}_{j,t}` according to the selected backing regime in §4. Under Regimes A/B, it is the full redemption liability. Under Regime C, it is the reserve quantity required to comply with the issuance cap; this is a policy-cap denominator, not a holder redemption claim. For Regime C, `rho_j` must be positive whenever the ring has positive outstanding supply.

**E-072 — Regime-C reserve-cap compliance quantity.**

\[
R^{req}_{j,t}=\frac{q_jM_{j,t}}{\rho_j}.
\]

Energy coverage is:

**E-013 — Ring energy coverage.**

\[
CR^E_{j,t}=\frac{E^{net,allocated}_{j,t}}{R^{req}_{j,t}},
\]

where the ratio is undefined if the requirement is zero and should then be recorded as not applicable rather than infinity.

Power coverage over a defined stress or redemption window `w` is:

**E-014 — Ring power coverage.**

\[
CR^P_{j,t,w}=\frac{P^{net,deliverable}_{j,t,w}}{P^{required}_{j,t,w}}.
\]

Energy coverage and power coverage must always be reported separately. A ring can have enough kWh but insufficient kW to meet its delivery obligations.


For a redemption regime, `P^{required}_{j,t,w}` must be derived from the contractual delivery schedule or maximum promised delivery over window `w`; it is not simply the average monthly energy divided by hours. The delivery schedule, queue rules and location constraints together define the power obligation.

**E-073 — Scheduled redemption power requirement.**

\[
P^{required}_{j,t,w}=\max_{h\in w}\,P^{promised}_{j,t,h},
\]

unless the redemption contract explicitly permits a different peak/scheduling convention. The simulator must also report the cumulative energy required over the same window, so a high power rating cannot conceal an insufficient kWh reserve.

Power requirement must be derived from the redemption promise and a declared stress profile. It must not be inferred from monthly average energy consumption alone.

## 3.8 Reserve maintenance cost

Annualised reserve cost includes, where applicable:

**E-015 — Annual reserve cost identity.**

\[
C^{reserve}_t=C^{capital}_t+C^{maintenance}_t+C^{custody}_t+C^{audit}_t+C^{loss}_t+C^{delivery}_t+C^{replacement}_t.
\]

Capital cost may be represented by annualised capital recovery or by explicit cash-flow schedules. The model must avoid double counting depreciation and capital recovery.

Required metrics include:

**E-016 — Reserve cost share of output.**

\[
ReserveCostRatio^{output}_t=\frac{C^{reserve}_t}{GDP^{real}_t},
\]

**E-017 — Reserve cost share of investment.**

\[
ReserveCostRatio^{investment}_t=\frac{C^{reserve}_t}{I^{real}_t},
\]

where denominators are defined in the same time units and in a constant-price numeraire. The ratio is not meaningful when a denominator is zero; that case must be flagged.

## 3.9 Reserve operation and cycling

A reserve may be operated in different ways:

- **Static reserve:** held primarily for backing and emergency delivery.
- **Operational reserve:** charged/discharged within a controlled operating band while preserving minimum coverage and delivery capability.
- **Revenue-generating reserve:** allowed to participate in energy markets under explicit rules, with all discharged energy removed from backing until replenished and re-verified.

The simulator must never count energy sold or discharged as still-backed energy. Reserve cycling is a policy alternative to compare, not an accounting exception.

---

# 4. Monetary rings, backing and redemption regimes

## 4.1 Ring definitions

**Consumer Ring:** CT is used for ordinary household and firm transactions, subject to the wallet and settlement rules of the functional specification.

**Investment Ring:** IT is used for long-term investment allocation and project-related rights/commitments as defined by the selected investment architecture. The model must not assume that IT is a direct purchasing medium for ordinary goods unless a future rule explicitly says so.

## 4.2 Token stocks

Let:

- `M_CT,t`: total outstanding CT;
- `M_IT,t`: total outstanding IT;
- `Mint_CT,t`, `Burn_CT,t`: CT issued and destroyed during period `t`;
- `Mint_IT,t`, `Burn_IT,t`: IT issued and destroyed during period `t`.

Then:

**E-018 — CT stock-flow identity.**

\[
M_{CT,t+1}=M_{CT,t}+Mint_{CT,t}-Burn_{CT,t},
\]

**E-019 — IT stock-flow identity.**

\[
M_{IT,t+1}=M_{IT,t}+Mint_{IT,t}-Burn_{IT,t}.
\]

Transfers between wallets do not appear in these aggregate equations because they do not change total supply.

## 4.3 Reserve denomination constants

For a full energy-parity backing design:

**E-020 — Token denomination constants.**

\[
q_{CT}=1\;\mathrm{kWh/CT},\qquad q_{IT}=1000\;\mathrm{kWh/IT}.
\]

These constants determine the energy quantity corresponding to one token under a defined backing promise. They do not determine the market-clearing price of other goods or guarantee the token's purchasing power.

## 4.4 Alternative backing and redemption regimes

The simulator must support, at minimum, the following regimes as separate model configurations.

### Regime A — Full par redemption

Each outstanding CT and IT unit has a full, legally and operationally specified claim to the corresponding net deliverable energy quantity. For ring `j`:

**E-021 — Full-par redemption liability.**

\[
R^{req}_{j,t}=q_jM_{j,t}.
\]

The required coverage is at least 1, plus any explicitly specified operating buffer:

**E-022 — Full-par reserve floor.**

\[
E^{net,allocated}_{j,t}\ge (1+b_j)q_jM_{j,t}.
\]

Rate-limiting the timing of redemption does not remove the full liability if every token remains redeemable at par eventually. A queue is not a substitute for backing.

### Regime B — Full backing with rate-limited delivery

The aggregate backing requirement remains the same as Regime A. The system limits the rate, location or schedule of delivery, but holders retain the full defined claim. The model therefore tests power coverage, redemption queues and waiting times in addition to energy coverage.

### Regime C — Reserve-constrained issuance without par redemption

Averato defines an issuance cap linked to eligible reserve energy, but token holders do not have an individual right to redeem a fixed kWh quantity at par. The system must state what rights holders do have. Coverage is monitored as a policy constraint, but it must not be represented as a full redemption liability. The model tests whether the reserve cap provides a meaningful issuance discipline and how token value is determined by supply, demand and confidence.

### Regime D — Hybrid or tiered reserve

Different claims or token classes may have different redemption, delivery or haircut terms. Every class must have an explicit claim, reserve pool, priority, conversion rule and loss allocation. The model must not combine all classes into one coverage ratio if their claims are not equivalent.

## 4.5 Critical distinction: rate limit versus reduced claim

A rate limit changes **when** a valid claim can be delivered. It does not automatically change **how much** is owed. A partial reserve requirement changes the underlying claim or the loss-sharing rule. It must be treated as a different monetary design, not as a technical adjustment to full redemption.

## 4.6 Issuance constraint

For full backing regimes, maximum incremental issuance in ring `j` is bounded by the eligible reserve not already committed:

**E-023 — Maximum reserve-backed issuance.**

\[
Mint^{max}_{j,t}\le
\max\left(0,\frac{E^{net,free}_{j,t}}{q_j(1+b_j)}\right),
\]

where `E^net,free` is verified, deliverable and unallocated energy after required buffers and existing claims are accounted for. The actual mint may be lower due to policy, demand or ring-size limits.

For non-par issuance-cap regimes, the issuance function must be separately specified and must not be described as a full backing guarantee.


For the reserve-constrained, non-par reference regime, define the ring-specific issuance cap explicitly:

**E-074 — Reserve-constrained issuance cap (non-par regime).**

\[
Cap^{issue}_{j,t}=\rho_j\frac{E^{net,allocated}_{j,t}}{q_j},
\qquad M_{j,t}\le Cap^{issue}_{j,t},
\]

where `ρ_j` is the declared reserve-issuance coefficient. `ρ_j` is a policy parameter, not a redemption promise. For the initial RC-1/RC-3 parity-denomination reference, use `ρ_CT=ρ_IT=1` as the comparison baseline and include sensitivity runs. Changing `ρ_j` changes the issuance cap; it does not create an individual right to redeem energy. The maximum new issuance is `max(0, Cap^{issue}_{j,t}-M_{j,t})`, after accounting for pending burn/mint transitions in the same atomic batch.

For RC-3 P2, the bridge uses matched energy denomination. With `x` IT burned, the reference conversion is:

**E-075 — RC-3 P2 project-only bridge quantities.**

\[
Burn_{IT}=x,\qquad Release_{IT}=\frac{q_{IT}x}{\rho_{IT}},\qquad Allocate_{CT}=Release_{IT},
\qquad Mint_{CT}=\frac{\rho_{CT}}{\rho_{IT}}\frac{q_{IT}}{q_{CT}}x.
\]

This transition is permitted only when both reserve lots can be released/reallocated without violating either ring's cap/floor, `rho_IT` and `rho_CT` are positive, and the P2 rate and project-volume limits are satisfied. In the initial parity reference, `rho_CT=rho_IT=1` and `q_IT/q_CT=1000`, so one IT burned releases 1,000 kWh-equivalent from the IT bucket and permits up to 1,000 CT to be minted to the restricted project escrow. The ratio is a project-only settlement rule, not a general exchange rate or a freely exercisable conversion right. Any investor rights surviving the IT burn are recorded separately under the project-rights/claims rules; they are not represented by the newly issued CT.


**E-076 — P2 bridge execution limit.**

\[
x_t\le \min\left(IT^{eligible,escrow}_{p,t},\ P2^{rate,max},\ P2^{share,max}M_{IT,t},\ \frac{\rho_{IT}q_{CT}}{\rho_{CT}q_{IT}}\,Headroom^{CT}_t\right),
\]

where `Headroom^CT` is the permitted additional CT issuance capacity in the CT reserve-cap regime after all existing claims/allocations and policy limits are applied. The exact units of `P2_rate_max` must be IT per period; `P2_share_max` is a dimensionless share. This bound is in addition to the project approval, real-resource need, and reserve-lot eligibility checks.

## 4.7 Ring-specific reserve constraints

For all regimes with ring-specific reserve allocations:

**E-024 — Total reserve allocation cap.**

\[
E_{CT}+E_{IT}+E_U\le E_{eligible,total},
\]

and a reserve lot assigned to CT cannot also be assigned to IT. Transfers of reserve allocation between rings require a formal release from the first ring, recalculation of its coverage, and a separately verified allocation to the second ring. No reallocation may leave either ring below its required floor.

For a newly verified reserve deposit `ΔE_t`, the allocation policy may define shares:

**E-025 — Reserve allocation shares.**

\[
\alpha_{CT,t}+\alpha_{IT,t}+\alpha_{U,t}=1,
\qquad \alpha_{j,t}\ge0,
\]

with candidate allocations:

**E-026 — Reserve deposit allocation.**

\[
\Delta E_{CT,t}=\alpha_{CT,t}\Delta E_t,\quad
\Delta E_{IT,t}=\alpha_{IT,t}\Delta E_t,\quad
\Delta E_{U,t}=\alpha_{U,t}\Delta E_t.
\]

These shares are applied only after asset-level deliverability, location, haircut and eligibility checks. Allocation policies to compare include fixed shares, target-coverage allocation and rule-based allocation responsive to ring demand or stress. The allocation rule must never override the reserve constraints.

## 4.8 CT and IT wallet constraints

The baseline model enforces:

- Consumers: CT accounts only.
- Firms: CT accounts only, plus real assets and inventories.
- Investors: IT accounts only, plus project interests as defined by the investment model.
- Providers: separately defined operational settlement accounts; any temporary holding exception must be time-limited, fully reconciled and excluded from ordinary cross-ring convertibility.
- Projects: escrow and project accounts with explicitly typed CT and IT subaccounts; an escrow account is not a loophole for mixing tokens.

Every account balance must be non-negative unless a future, explicit credit model defines an authorised liability.

## 4.9 Issuance, distribution and provider revenue

The authority to attest eligible energy or initiate a mint does not imply that the energy provider must receive all newly issued tokens. Issuance and distribution are separate transitions.

Let `d_{j,a,t}` be the share of newly minted ring `j` units assigned to eligible recipients or allocation accounts `a`. Then:

**E-027 — Mint distribution shares.**

\[
\sum_a d_{j,a,t}=1,\qquad d_{j,a,t}\ge0.
\]

The distribution policy is a scenario parameter and must be documented. At minimum, experiments should compare provider compensation, broad participant allocation and policy-directed allocation. The simulator must report distributional effects and any first-recipient advantage.

## 4.10 Token destruction

Token destruction occurs only through explicit transitions such as redemption under the selected regime, voluntary burn, contractually defined project closure or other authorised rules. Burning CT or IT reduces both the outstanding supply and the associated reserve requirement, but reserve release occurs only after the destruction is final and the ledger is reconciled.

---

# 5. Households and Consumer Ring behaviour

## 5.1 Household state

A household or consumer cohort `n` has:

- population weight `w_n`;
- CT balance `B^CT_{n,t}`;
- labour supply `L^s_{n,t}`;
- wage and other CT income;
- preferences and consumption parameters;
- essential consumption requirements;
- savings propensity;
- expectations and optional behavioural heterogeneity parameters.

The total represented population is:

**E-028 — Population aggregation identity.**

\[
N=\sum_n w_n.
\]

If the household agent represents an aggregate cohort, its balances and flows are aggregate cohort quantities, not individual quantities. Per-capita metrics divide by `w_n` or by total population as appropriate.

## 5.2 Household income

Disposable CT income before separate transfers is:

**E-029 — Household disposable income.**

\[
Y^d_{n,t}=W_{n,t}+Y^{other}_{n,t}-T_{n,t},
\]

where:

- `W`: wage income;
- `Yother`: other permitted income or distributions;
- `T`: taxes or required contributions, if included.

Transfers received and paid are recorded separately as `TRin` and `TRout` in the wallet equation. The initial baseline may set taxes to zero and include wages plus explicitly defined distributions. These settings must be recorded rather than assumed universally.

## 5.3 Household budget constraint

For consumption categories `g`, the closing-balance form of the budget constraint is:

**E-030 — Household closing budget constraint.**

\[
\sum_g p_{g,t}c_{n,g,t}+TR^{out}_{n,t}+Burn_{n,t}+R^{other}_{n,t}+B^{CT}_{n,t+1}
= B^{CT}_{n,t}+Y^d_{n,t}+TR^{in}_{n,t},
\]

where:

- `p_g`: CT price per unit;
- `c_ng`: household consumption quantity;
- `TRout`: transfers paid to other accounts;
- `Burn`: CT destroyed under an authorised transition;
- `Rother`: other authorised CT obligations not already listed;
- `B^CT_{n,t+1}`: closing CT balance;
- `TRin`: transfers received that are not already included in disposable income.

The budget must not allow negative CT balances in the baseline. Transfers must be included exactly once. The closing-balance equation is reconciled with the wallet update in §5.5.

## 5.4 Baseline consumption rule

For the first deterministic prototype, use a transparent propensity-to-consume rule:

**E-031 — Baseline household consumption budget.**

\[
C^{budget}_{n,t}=c_nY^d_{n,t}+\chi_n\max(0,B^{CT}_{n,t}-B^{target}_{n,t}),
\]

bounded by the available budget after transfers and other obligations, and by the cost and physical availability of accessible goods. Here `c_n` is a propensity to consume from current income and `χ_n` controls spending from balances above a desired buffer. The amount not spent remains in the closing CT balance; it is not also recorded as a separate outflow.

The allocation across goods may use a Constant Elasticity of Substitution (CES) demand system or a simpler fixed-share basket for M1/M2. For a CES specification:

**E-032 — CES household utility.**

\[
U_n(c)=\left(\sum_g\omega_{n,g}c_{n,g}^{(\sigma_n-1)/\sigma_n}\right)^{\sigma_n/(\sigma_n-1)},
\]

with `ω_ng≥0`, `Σ_g ω_ng=1`, and elasticity `σ_n>0`. Demand is chosen subject to the budget and physical availability constraints.

Essential goods should be represented separately, for example by minimum desired quantities `\bar c_{n,g}`. When supply is insufficient, the model must record unmet essential demand and apply an explicit rationing rule. It must not create goods or allow a household to purchase unavailable quantities. In the first baseline, household purchases are assumed to be consumed within the same monthly period. A later model may separate purchases from consumption and maintain household inventories using `HouseholdInventory_{n,g,t+1}=HouseholdInventory_{n,g,t}+Purchases_{n,g,t}-Consumption_{n,g,t}-HouseholdSpoilage_{n,g,t}`.

## 5.5 Household balance update

**E-033 — Household CT balance update.**

\[
B^{CT}_{n,t+1}=B^{CT}_{n,t}+Y^d_{n,t}+TR^{in}_{n,t}-C^{spend}_{n,t}-TR^{out}_{n,t}-Burn_{n,t}-R^{other}_{n,t}.
\]

All transfer terms must be mirrored in counterpart accounts. Consumption spending is transferred to firms or providers; it is not destroyed unless a separate burn is explicitly applied.

## 5.6 Heterogeneity

Households may differ in income, labour skills, savings propensity, essential needs, preferences, access to energy and exposure to shocks. Distributions must be calibrated or marked as experimental. The model should initially use a small number of transparent cohorts (for example income and consumption groups) before introducing fine-grained variation.

## 5.7 Household outputs

Record at least:

- real consumption per capita;
- essential demand fulfilment;
- CT balances and distribution;
- income and wage distribution;
- savings rate;
- basket affordability;
- poverty or minimum-needs shortfall indicator, if defined;
- exposure to price and energy shocks.

---

# 6. Firms, production, labour and goods markets

## 6.1 Firm state

A firm `i` has:

- sector `s(i)`;
- CT balance `B^{CT}_{i,t}`;
- productive capital `K_{i,t}`;
- labour employed `L_{i,t}`;
- energy and material inputs;
- productive capacity;
- inventory by product;
- productivity `A_{i,t}`;
- price/markup parameters;
- outstanding contracts and project participation;
- failure/default state, if included.

## 6.2 Production function

The baseline production function may use Cobb-Douglas:

**E-034 — Firm production function.**

\[
Q_{i,t}=A_{i,t}K_{i,t}^{\alpha_i}L_{i,t}^{\beta_i}E_{i,t}^{\gamma_i}M_{i,t}^{\delta_i},
\]

where:

- `Q`: physical output;
- `K`: productive capital services;
- `L`: labour input;
- `E`: electrical energy input;
- `M`: intermediate material input;
- `A`: total factor productivity;
- `α,β,γ,δ`: non-negative output elasticities.

The exponents must be calibrated or tested. Constant returns to scale may be imposed by `α+β+γ+δ=1`, but this is an assumption, not a universal fact. A Leontief or CES production function may be more appropriate for sectors with hard input constraints. The simulator should allow production technology to differ by sector in later versions.

Production is also bounded by capacity, input availability, working capital and technical constraints:

**E-035 — Firm production capacity bound.**

\[
Q_{i,t}\le Q^{max}_{i,t},
\]

and all input quantities must be non-negative and physically available.

## 6.3 Production planning rule

A simple first firm rule is:

**E-036 — Firm production plan.**

\[
Q^{plan}_{i,t}=\min\{Q^{max}_{i,t},\;\widehat D_{i,t}+\zeta_i(I^{target}_{i,t}-I_{i,t})\},
\]

where:

- `Dhat`: forecast demand;
- `I`: current inventory;
- `Itarget`: desired inventory;
- `ζ`: inventory adjustment coefficient.

The plan is then reduced if labour, energy, materials, capacity or CT working capital are insufficient. More sophisticated optimisation can be added later; the first model should use an explainable rule.

## 6.4 Firm input demand and CT constraint

A firm purchases labour, energy services and materials under an explicit settlement rule. Its CT expenditure must not exceed opening CT plus authorised receipts or permitted credit:

**E-037 — Firm working-capital constraint.**

\[
W_{i,t}+P^E_{i,t}E_{i,t}+\sum_g p_{g,t}M_{i,g,t}+C^{other}_{i,t}
\le B^{CT}_{i,t}+Receipts_{i,t}+Credit^{authorised}_{i,t}.
\]

The baseline may set `Credit_authorised=0`. If internal trade credit is later introduced, it must be entered as a liability and receivable; it does not create CT.

The provider's CT settlement account or provider operating role must be explicitly defined in the functional model. The simulator must not silently allow Providers to hold ordinary CT balances if the wallet rules prohibit it.

## 6.5 Labour market

Total labour demand and supply are:

**E-038 — Labour demand and supply.**

\[
L^d_t=\sum_i L_{i,t},\qquad L^s_t=\sum_n L^s_{n,t}.
\]

Employment is bounded by available labour and firms' demand:

**E-039 — Employment allocation.**

\[
L^{employed}_t=\min(L^d_t,L^s_t),
\]

subject to skills and location matching where modelled.

A simple wage adjustment rule is:

**E-040 — Wage adjustment.**

\[
\ln w_{t+1}=\ln w_t+\lambda_w\frac{L^d_t-L^s_t}{L^s_t+\epsilon_w},
\]

with bounds to avoid unreasonable jumps. A more detailed model may separate wages by sector and skill.

Unemployment rate:

**E-041 — Unemployment rate.**

\[
u_t=1-\frac{L^{employed}_t}{L^s_t},
\]

where labour supply is positive. If no labour is supplied, unemployment is not applicable.

## 6.6 Inventory accounting

For firm `i` and good `g`:

**E-042 — Goods inventory conservation.**

\[
Inv_{i,g,t+1}=Inv_{i,g,t}+Q_{i,g,t}+Imp_{i,g,t}-Sales_{i,g,t}-Spoil_{i,g,t}-Exp_{i,g,t}.
\]

All inventory quantities must remain non-negative. Sales transfer ownership; consumer use or destruction is recorded as consumption in the household or final-demand ledger.

## 6.7 Price formation

Prices are economic outcomes, not reserve accounting identities. The baseline uses a market-clearing or gradual price-adjustment rule.

Define excess demand:

**E-043 — Goods excess demand.**

\[
ED_{g,t}=D_{g,t}-S_{g,t}.
\]

A bounded gradual adjustment rule is:

**E-044 — Goods price adjustment.**

\[
\ln p_{g,t+1}=\ln p_{g,t}+\lambda_{p,g}\frac{D_{g,t}-S_{g,t}}{S_{g,t}+\epsilon_g},
\]

where `λp` is a price adjustment parameter. The resulting price is bounded by policy or numerical limits only where explicitly justified. Market power, markups, contracts, administered prices and price stickiness are optional extensions.

The model must distinguish:

- nominal CT prices;
- real prices in a selected internal consumption basket or constant-price numeraire;
- external fiat prices;
- quality-adjusted real unit costs.

A decline in cost does not guarantee an equal decline in selling price. The pass-through depends on competition, market power, demand and supply elasticity, contracts and strategic behaviour.

## 6.8 Firm income and failure

Firm CT revenue is:

**E-045 — Firm sales revenue.**

\[
Rev_{i,t}=\sum_g p_{g,t}Sales_{i,g,t}.
\]

Operating surplus is revenue minus wages, energy, intermediate inputs, maintenance, taxes/contributions and other explicit operating costs. It is not automatically identical to net profit or project return; depreciation and capital costs must be accounted for separately.

A firm may fail if it cannot meet defined obligations or sustain operations. Failure rules must be explicit and must specify treatment of inventory, productive capital, wages, contracts and any claims. Failure must not erase balances or liabilities without a corresponding loss allocation.

## 6.9 Firm outputs

Record:

- output and value added by sector;
- capacity utilisation;
- labour demand and employment;
- energy and material intensity;
- inventory and stockout rates;
- unit cost and selling price;
- operating surplus and failure rate;
- CT liquidity and working-capital constraints.

## 6.10 Aggregate output and real GDP measurement

The simulator must avoid double counting intermediate goods. For sector `s`, real gross value added at base prices may be calculated as:

**E-046 — Sector real value added.**

\[
GVA^{real}_{s,t}=\sum_{i\in s}\Bigl(\sum_g p^0_g Q_{i,g,t}-\sum_m p^0_m Input_{i,m,t}\Bigr),
\]

where `p0` denotes fixed base-period prices and `Input` includes intermediate goods and services. Real GDP is:

**E-047 — Real GDP identity.**

\[
GDP^{real}_t=\sum_s GVA^{real}_{s,t}+Taxes^{real}_t-Subsidies^{real}_t,
\]

if taxes and subsidies are included in the model. Otherwise the reported measure must be labelled total real gross value added rather than GDP. Nominal output is calculated at current CT prices and must not be used as a substitute for real growth.

The base-price index, quality adjustments and treatment of new products must be documented. At minimum, the simulator should report both physical output measures by sector and a constant-price aggregate measure.

Energy productivity and energy intensity are:

**E-048 — Energy productivity and intensity.**

\[
Productivity^{energy}_t=\frac{GDP^{real}_t}{E^{final}_t},\qquad
Intensity^{energy}_t=\frac{E^{final}_t}{GDP^{real}_t},
\]

where `Efinal` is the declared final energy-use denominator. Production energy use and total economy energy use should be reported separately.

---

# 7. Investors, projects and the Investment Ring

## 7.1 Investment Ring purpose

The Investment Ring exists to allocate resources to long-term productive projects, including infrastructure, research, development, technology deployment and productive capacity expansion. IT must not be treated as ordinary CT or assumed to be a direct purchasing medium for labour, equipment or consumer goods.

The model must explicitly separate:

1. IT allocation or commitment;
2. project selection and governance;
3. the project's procurement budget and settlement medium;
4. real resource use during construction and operation;
5. project outputs and returns;
6. closure, failure and loss allocation.

## 7.2 Investor state and budget

Investor `k` has IT balance `B^{IT}_{k,t}`, risk preferences, project-selection parameters and a portfolio of project commitments.

For each investor:

**E-049 — Investor budget constraint.**

\[
\sum_p Commit_{k,p,t}+B^{IT}_{k,t+1}\le B^{IT}_{k,t}+Receipts^{IT}_{k,t},
\]

with exact equality once all IT flows are recorded. Commitments transfer IT to a project escrow or another explicitly typed account; they do not destroy IT unless the project rule says so.

## 7.3 Project lifecycle

Each project follows a defined state machine, for example:

`PROPOSED → REVIEW → APPROVED → FUNDING → FUNDED → UNDER_CONSTRUCTION → OPERATIONAL → DEPRECIATING → CLOSED`.

Alternative terminal or exceptional states include `REJECTED`, `CANCELLED`, `FAILED`, `PAUSED` and `DEFAULTED`.

Each transition has preconditions, a time stamp, account updates and an audit record. Project completion does not automatically mean project success or profitability.

## 7.4 Project state variables

For project `p`:

- IT committed and escrow balance;
- CT procurement budget, if applicable;
- required labour, energy and materials;
- project duration and progress;
- capital cost;
- probability of technical success;
- expected capacity or knowledge output;
- expected operating cost and maintenance;
- adoption requirements;
- realised output and cash flow;
- project ownership and return-sharing rights;
- failure and closure costs;
- `IT_committed_unsecured`: IT committed to an approved project for which the corresponding real resources (CT procurement funds, labour, equipment, materials, energy delivery slots or legally available inputs) have not yet been secured;
- `R_need_unsecured`: the remaining real-resource requirement by input category, quantity, location and delivery date;
- `CT_procurement_secured`: CT budget actually available in a project-restricted account, not merely promised;
- `Resource_contracts_secured`: verified contracts or allocations for required non-CT physical inputs.

The project must distinguish **IT committed**, **CT procurement funded**, **real inputs contracted**, **inputs delivered** and **productive capacity operational**. An IT allocation alone never creates real resources, supplier capacity, CT balances or purchasing power.


For reporting, define a project-specific resource-security ratio `SR_{p,t}` using a declared constant-price procurement budget that values labour, equipment, materials and energy on a common project accounting basis. It is the value of verified inputs and binding contracts secured divided by the value of total required inputs, bounded to `[0,1]`. It is not a claim that heterogeneous inputs are physically interchangeable.

**E-077 — Unsecured IT commitment indicator.**

\[
IT^{unsecured}_{p,t}=IT^{committed}_{p,t}(1-SR_{p,t}).
\]

This is a monitoring allocation of committed IT, not a second IT liability or additional token balance. Across projects, it must not exceed the IT commitments already recorded in escrow. Report the underlying unsecured resource quantities separately by input type and delivery date.

## 7.5 Procurement alternatives — unresolved design gate


Procurement architecture is a mandatory experiment dimension. Every investment-related run must identify `P1`, `P2` or `P3`; results without this label are incomplete. The RC-3 P2 definition in §0.8 is the initial counterfactual implementation contract. Other possible bridge designs must receive distinct IDs rather than being grouped under an ambiguous P2 label.

A project may require CT or another accepted settlement mechanism to pay firms and workers. Strictly separated IT cannot pay ordinary CT invoices unless the specification defines a lawful, auditable mechanism.

The simulator must compare at least these alternatives:

**P1 — Strict separation with independently funded CT procurement.** IT records investment commitment/rights and is assigned to a project, while procurement has a separate CT budget obtained through an explicitly identified source. This preserves ring separation but may constrain project formation and must not pretend that IT automatically finances CT expenditure.

**P2 — Restricted project settlement bridge.** A project-specific, rate-limited, auditable mechanism permits a defined settlement operation while preserving ring-specific reserve coverage. This is a counterfactual until its legal and economic semantics are specified. It must not be implemented as unrestricted wallet conversion.

**P3 — Separate co-financing or project subscription.** IT funds the investment allocation while CT is contributed or subscribed independently by firms, providers or other permitted CT holders. The model records both contributions and the rights each receives.

The simulator must not select one option silently. Results must identify the option used.

## 7.6 Investor project choice

For early deterministic experiments, an investor can select a project using a transparent score:

**E-050 — Project selection score.**

\[
Score_{k,p}=\omega_1 Return^{real}_{p}+\omega_2 Impact_p+\omega_3 Resilience_p-\omega_4 Risk_p-\omega_5 Duration_p,
\]

subject to project eligibility, available IT, risk limits and any portfolio constraints. This is a behavioural rule, not a universal investment valuation formula.

Later models may use heterogeneous risk preferences, strategic investment, portfolio diversification and negotiations.

## 7.7 Project production and real returns

A project can produce:

- new physical capital;
- new energy generation or storage capability;
- knowledge or intellectual output;
- process improvements;
- reduced resource use per unit of output;
- quality improvements;
- resilience improvements.

A project must not produce monetary tokens merely because it succeeds. Project outputs enter the real-economy ledger. Any CT/IT distribution, fee, profit share, ownership claim or token destruction must follow an explicit separate rule.

## 7.8 No-interest principle and real returns

“No interest” does not necessarily mean “no economic return”. The model may allow a project to distribute a share of real output, revenue or realised surplus under defined ownership/contract rules, without treating it as a guaranteed interest payment on a debt claim. The exact investor rights remain a governance and investment design decision.

The baseline must not assume that every project earns a positive return. Delays, failure, obsolescence, maintenance and loss are modelled.

---

# 8. Innovation, R&D, productivity and real cost reduction

## 8.1 Two-stage research design

The model must separate two different hypotheses.

**Stage A — Exogenous innovation.** Productivity changes are introduced independently of Averato's investment mechanism. The experiment asks whether the monetary and market architecture transmits a productivity gain into lower real costs, improved affordability and sustainable output without violating reserve rules.

**Stage B — Endogenous innovation.** R&D projects financed through the Investment Ring generate uncertain knowledge, technology and adoption outcomes. The experiment asks whether Averato's investment architecture improves the financing, selection, completion and diffusion of innovation relative to comparators.

This separation prevents circular reasoning in which the simulator assumes that IT creates innovation and then reports that IT creates innovation.

## 8.2 Exogenous productivity process

For firm `i` in sector `s`:

**E-051 — Exogenous productivity process.**

\[
A_{i,t+1}=A_{i,t}(1+g^{exo}_{s,t}),
\]

where `g_exo` is an externally specified process. It may be zero, deterministic, stochastic or sector-specific. Identical innovation paths must be applied to comparator monetary systems when testing monetary transmission.

## 8.3 Endogenous R&D project process

For R&D project `p`, define:

- research expenditure / resource commitment;
- research duration;
- technical success probability;
- quality or productivity improvement if successful;
- adoption cost;
- diffusion speed;
- obsolescence rate;
- complementary skills and infrastructure requirements.

The success event may be:

**E-052 — Project success event.**

\[
Z_p\sim Bernoulli(\pi_p),
\]

where `πp` is the project-specific probability of technical success. The probability may depend on project characteristics and prior knowledge, but must be estimated or varied in sensitivity analysis.

A successful project produces a potential productivity increment `ΔA_p` or resource-intensity reduction. That increment is not applied to every firm immediately.

## 8.4 Adoption and diffusion

For firm `i`, the fraction of an available innovation adopted in period `t` can follow a bounded adoption rule:

**E-053 — Innovation adoption function.**

\[
Adopt_{i,p,t}=\frac{1}{1+\exp[-(\theta_{0,p}+\theta_{1,p}Benefit_{i,p,t}-\theta_{2,p}Cost_{i,p,t}+\theta_{3,p}Network_{i,p,t})]}.
\]

A simpler discrete adoption decision may be used in the first ABM implementation. The model must account for adoption investment, training, downtime, complementary capital and the possibility that a technically successful innovation is not commercially adopted.

## 8.5 Productivity update with innovation

A possible combined process is:

**E-054 — Firm productivity update.**

\[
\ln A_{i,t+1}=\ln A_{i,t}+g^{exo}_{s,t}+\sum_p Adopt_{i,p,t}\Delta a_p-\delta^A_i,
\]

where `δA` represents obsolescence or lost productivity. The exact functional form is a modelling choice and must be tested.

## 8.6 Real unit cost and quality-adjusted affordability

For good `g`:

**E-055 — Quality-adjusted real unit cost.**

\[
RealUnitCost_{g,t}=\frac{RealResourceCost_{g,t}}{QualityAdjustedOutput_{g,t}}.
\]

Real resource cost should include labour, energy, intermediate inputs, depreciation and other real inputs using consistent constant-price weights. It must not use nominal CT as if it were a stable external numeraire.

A representative consumption basket cost can be defined as:

**E-056 — Representative basket cost.**

\[
BasketCost_t=\sum_g p^{real}_{g,t}\bar c_g,
\]

where `\bar c_g` is a fixed or quality-adjusted basket quantity.

Affordability for household `n`:

**E-057 — Household affordability.**

\[
Affordability_{n,t}=\frac{Y^{real,disp}_{n,t}}{BasketCost_t}.
\]

The simulator must also track quality, durability, reliability and accessibility where material. A lower nominal CT price alone is not evidence of lower real cost or improved affordability.

---

# 9. External Gate and the surrounding economy

## 9.1 Gate purpose

The Gate is the controlled boundary between Averato and external participants. It permits specified real-economy interactions while protecting the internal monetary system from direct external fiat, credit and speculative financial claims.

The Gate must be represented as a structural part of the baseline model wherever external energy, equipment or other real inputs are used. It must not appear only as an occasional shock event.

## 9.2 Energy acquisition through the Gate

Let:

- `F^{ext}_t`: external fiat paid by an authorised participant;
- `p^{ext}_{E,t}`: external price per unit of delivered eligible energy;
- `E^{imp}_t`: energy acquired through the Gate;
- `Cost^{gate}_t`: fees, transport, conversion, inspection and other acquisition costs.

A simplified acquisition constraint is:

**E-058 — External Gate acquisition budget.**

\[
F^{ext}_t\ge p^{ext}_{E,t}E^{imp}_t+Cost^{gate}_t.
\]

Fiat itself does not enter the CT or IT reserve ledger. Only the delivered, verified, eligible physical energy or energy carrier enters the reserve ledger after the applicable checks.

## 9.3 External price transmission

External energy prices can affect:

- the cost of replenishing the reserve;
- the opportunity cost of reserving energy;
- provider generation and operating costs;
- the viability of redemption or resale arbitrage;
- the cost of imported inputs and infrastructure.

The model must report these channels even if direct fiat/CT convertibility is prohibited.

## 9.4 Redemption boundary and arbitrage

If CT or IT is redeemable for energy, the model must specify:

- who can redeem;
- what physical quantity and quality is delivered;
- where delivery occurs;
- whether redemption is for end-use only;
- whether resale or export is allowed;
- delivery rate and queue policy;
- fees, delays and verification requirements;
- who bears transport and conversion costs.

A potential arbitrage margin can be represented as:

**E-059 — External arbitrage margin.**

\[
\Pi^{arb}_t=V^{ext}_{energy,t}-C^{redemption}_t-C^{transport}_t-C^{fees}_t-C^{delay/risk}_t,
\]

where all terms are converted to a common external analytical numeraire. A positive margin creates an incentive for resale or cross-market activity unless access rules, cost or legal restrictions prevent it.

The model must not assume that a ban on resale eliminates arbitrage incentives. It must test evasion, indirect resale and enforcement failure as extensions.

## 9.5 External real trade beyond energy

The initial Gate model may include external energy imports and energy exports. Other imports/exports—food, equipment, components, services and technology—must be represented as real flows with explicit settlement arrangements. If no authorised settlement method has been specified, the model must mark that trade as unavailable or exogenous in-kind supply; it must not invent a CT/IT conversion mechanism.

## 9.6 Isolation metrics

Record:

- external fiat accepted and rejected;
- external energy share of reserve;
- external energy-price pass-through;
- reserve replenishment cost sensitivity;
- external debt/financial claims counted as eligible backing (must be zero in the baseline);
- external resale/arbitrage volume and estimated margin;
- critical import dependency;
- exposure to external supplier concentration.

---


## 9.7 Quantitative monetary-isolation metrics

Isolation is not a binary label. Every Gate experiment must report the following metrics, with definitions and denominators unchanged across comparators. All monetary values in a ratio must be converted into one declared reporting numeraire using the exchange-rate convention fixed for that experiment.

**Direct external-fiat exposure ratio.** Let `V^{fiat-linked}_t` be the internal settlement value of transactions whose execution or continuity directly depends on an external fiat payment or external fiat credit line during the declared look-back/horizon. Count each internal transaction once, even if it has several external dependencies. Let `V^{internal}_t` be the total internal CT-denominated settlement value converted to the same reporting numeraire. Then:

**E-078 — Direct external-fiat exposure.**

\[
X^{fiat}_t=\frac{V^{fiat-linked}_t}{V^{internal}_t},
\]

when the denominator is positive; if internal settlement value is zero, report `N/A` and do not infer zero exposure. Report separately the direct Gate acquisition exposure `F^{Gate}_t / V^{external-acquisition}_t`, and the share of reserve deposits acquired using external fiat. These measures are not interchangeable.

**External energy-price pass-through.** In a controlled external energy-price shock, with all other exogenous inputs held fixed, estimate the horizon-specific response of an internal real-price index:

**E-079 — External energy-price pass-through.**

\[
PT_E(H)=\frac{\Delta\ln P^{real,int}_{t+H}}{\Delta\ln p^{ext,E}_t},
\]

where `H` is stated in months and `P^{real,int}` is a declared internal real-price index in a fixed numeraire. Report the impulse response by horizon, not only one selected value. For zero or near-zero external price shocks, the ratio is not evaluated; use finite differences over a declared shock range instead.

**Arbitrage margin.** Use E-059 for gross route value and cost. Define the net route margin after fees, transport, settlement delay, failure probability and risk costs. Report gross and risk-adjusted margins by route, participant class and settlement horizon. An indirect route counts if an agent can repeatedly obtain a positive risk-adjusted return through intermediaries, energy substitution, related-party trade or resale outside the designated delivery boundary.

**Effective convertibility risk.** Define the feasible conversion share as the maximum quantity of outstanding CT/IT that can be transformed, directly or indirectly, into external fiat or externally saleable energy within horizon `H`, divided by outstanding CT/IT measured in a common declared equivalent. Report maximum volume and the share of holders with access to the route. A prohibition on resale is not evidence that convertibility risk is zero; indirect channels must be tested.

**Gate concentration and dependency.** For reserve and Gate throughput, report the share held by the largest site, provider, technology class, custodian and external counterparty. The concentration ratio is the maximum single-entity share within each dimension. The reference model must include concentration limits as explicit policy parameters and test failure of the largest single site/custodian.

**Effective convertibility volume.** Let `V^{conv,max}_{H,t}` be the maximum CT/IT-equivalent value that can reach external fiat or externally saleable energy by any feasible direct or indirect route within horizon `H`, subject to real delivery and all legal/operational restrictions.

**E-080 — Effective convertibility share.**

\[
X^{conv}_{H,t}=\frac{V^{conv,max}_{H,t}}{V^{outstanding}_{t}},
\]

where numerator and denominator use the same declared reporting numeraire; report separately for CT and IT where their conversion routes differ. If no route exists in the model, report zero only after testing direct and indirect channels, not merely because resale is prohibited in the rule text.

No single metric proves isolation. The report must provide a vector of exposures, distribution across participants and shock-response profiles.

# 10. Money demand, circulation and price dynamics

## 10.1 Monetary stock is not the same as spending flow

CT stock is the total number of CT units outstanding. CT transaction volume is the value of CT transfers over a period. Velocity is a derived statistic:

**E-060 — CT velocity diagnostic.**

\[
V^{CT}_t=\frac{NominalTransactions^{CT}_t}{\overline{M}^{CT}_t},
\]

where the numerator must be defined consistently (for example, final goods and services transactions, or all transactions). The chosen definition must be stable across experiments.

IT velocity may be measured as eligible project allocation/settlement volume divided by average IT stock, but it is not directly comparable to CT velocity because their roles differ.

## 10.2 Money demand

The model must not assume that issuance automatically equals transaction demand. Household and firm agents maintain desired CT balances based on expected spending, uncertainty, payment frequency and access to settlement.

An aggregate diagnostic money-demand relation may be:

**E-061 — CT money-demand relation.**

\[
M^{d,CT}_t=k_t\,P_tY^{nom,real}_t,
\]

or equivalently:

**E-062 — Quantity-theory velocity diagnostic.**

\[
V^{CT}_t=\frac{P_tY_t}{M^{CT}_t}.
\]

Here `k_t` may vary with uncertainty, payment technology and behaviour. This is a diagnostic relation, not a compulsory issuance formula. Agent-level cash/balance rules should determine actual holdings in the ABM.

## 10.3 Savings and liquidity distribution

The same aggregate CT stock can produce different economic outcomes depending on who holds it and how rapidly it circulates. The model must therefore track:

- household CT balances by cohort;
- firm working-capital CT balances;
- provider settlement balances;
- escrow and other permitted accounts;
- liquidity concentration;
- transaction volume and payment delay;
- unmet transactions due to balance constraints.

Aggregate supply is not sufficient to measure liquidity availability.

## 10.4 Inflation and deflation measurement

The model must distinguish CT-denominated price changes from real price changes. A price index may be constructed using a fixed or chained consumption basket:

**E-063 — CT price index.**

\[
P_t=\sum_g \omega_g p^{CT}_{g,t},\qquad \sum_g\omega_g=1.
\]

A chain-index alternative may be used when product composition and quality change. Deflation is a decline in the chosen price index; it is not automatically beneficial or harmful. Its effects depend on wages, nominal balances, debt if any, expectations and production decisions.

## 10.5 Productivity and a constrained money supply

A productivity improvement can lower unit cost and increase potential supply even if CT stock does not grow. The resulting adjustment may involve lower prices, higher real output, greater velocity, changes in savings, or changes in capacity utilisation. The model must allow these outcomes to emerge. It must not force CT issuance to expand merely because output or productivity grows.

---

# 11. Crisis and reserve-protection dynamics

## 11.1 Crisis states

Each ring has its own operational state:

`NORMAL`, `WATCH`, `STRESS`, `EMERGENCY`, `IMPAIRED`, `RECOVERY`.

The system may also have an overall status derived from the two ring states and critical energy-service availability.

## 11.2 Objective impairment condition

For a ring with a positive required backing level, define its backing floor `CR^{floor}_j` from the selected regime and risk policy. The ring is `IMPAIRED` exactly when verified reserve coverage is below that floor:

**E-064 — Ring impairment condition.**

\[
State_{j,t}=IMPAIRED\iff CR^E_{j,t}<CR^{floor}_j
\]

or when a separately defined mandatory delivery condition is breached, such as a critical power coverage floor. If energy coverage and power coverage have different states, the specification must record which one triggers `IMPAIRED` and why.

The transition must be automatic, observable and auditable. A policy authority may not suppress a measured impairment by changing the measurement or threshold retrospectively. Under full-par regimes, `IMPAIRED` denotes a breach of the redemption backing or mandatory delivery floor. Under non-par Regime C, it denotes a breach of the reserve-constrained issuance cap/coverage policy; it does **not** create or imply an individual par redemption claim. The status reason must identify which condition failed.

## 11.3 Protocol versus environmental transitions

Distinguish:

**Protocol transitions:** mint, burn, transfer, allocate, release, settle, redeem. These must obey preconditions and must not cause a ring to fall below its required backing floor.

**Environmental transitions:** degradation, theft, fire, meter correction, equipment failure, natural disaster, cyber-physical loss or delivery-path failure. These may reduce verified reserve coverage. The system must recalculate coverage and trigger the relevant state immediately.

No protocol can prevent all physical losses. The formal guarantee is that protocol actions cannot create an underbacked state and environmental losses are detected and handled according to the declared crisis policy.

## 11.4 Issuance brakes

A possible deterministic issuance policy is:

**E-065 — Crisis issuance brake.**

\[
Mint_{j,t}=0 \quad \text{if } State_{j,t}\in\{STRESS,EMERGENCY,IMPAIRED\},
\]

unless a future, separately verified rule explicitly permits limited issuance. In the baseline model, no issuance is permitted in `IMPAIRED`.

In `WATCH` or `STRESS`, issuance may be reduced by a policy factor `μ_j∈[0,1]`, but never beyond the reserve-derived maximum.

## 11.5 Redemption queues

For each ring, let `Q^{red}_{j,t}` be queued redemption demand and `Cap^{red}_{j,t}` be deliverable capacity over the period. Executed redemption is:

**E-066 — Redemption queue execution.**

\[
Red_{j,t}=\min(Q^{red}_{j,t},Cap^{red}_{j,t},E^{available}_{j,t}/q_j),
\]

subject to the claim rights of the selected regime. Unserved claims carry forward only if the regime provides a valid queue/claim rule. Waiting times, queue growth and abandonment (if allowed) must be measured.

In a full-redemption regime, limiting delivery rate does not erase the outstanding redemption liability; required backing remains tied to all outstanding claims.

## 11.6 Crisis priority and essential services

If delivery is constrained, the simulator may compare different prioritisation rules, such as:

- pro-rata redemption;
- time-priority queue;
- essential end-use priority;
- geographic or critical-infrastructure priority.

Every priority rule changes distributional outcomes and must be explicit. The model must report who receives energy and who waits.

## 11.7 Recovery

A ring exits `IMPAIRED` only after independently verified reserve restoration and delivery capability satisfy the declared recovery conditions for the required confirmation period. `RECOVERY` may have stricter issuance and redemption conditions than `NORMAL`.

## 11.8 Reserve buffer derivation

The reserve buffer should be derived from expected degradation, replenishment delay, forecast uncertainty, asset failure and required delivery power. A first-order buffer estimate may be:

**E-067 — Reserve buffer lower bound.**

\[
B_j\ge L^{expected}_{j}(\tau^{replenish})+U_j+F_j,
\]

where:

- `Lexpected`: expected net reserve loss during replenishment lag;
- `τreplenish`: time to replenish and verify;
- `U`: uncertainty margin;
- `F`: stress allowance for correlated asset failure or delivery constraints.

This is a framework for calibration, not a fixed numerical formula. The buffer must be tested against historical or constructed loss scenarios and not chosen only for convenience.

---

# 12. Monetary policy, allocation and governance functions

## 12.1 Deterministic authority in the mathematical baseline

The first model should represent the Monetary Policy Authority as a transparent policy function rather than as an autonomous discretionary agent. Its inputs include:

- energy and power coverage;
- CT and IT outstanding supply;
- reserve replenishment and degradation;
- payment and redemption queues;
- essential-goods availability;
- economic activity and liquidity indicators;
- external Gate activity;
- crisis-state triggers.

Its outputs include:

- issuance limits and allocation shares;
- reserve buffer requirements;
- issuance pause or release;
- redemption queue policy;
- crisis-state transitions;
- reporting and disclosure requirements.

Policy alternatives may later be compared, but all rules must be fully parameterised and recorded.

## 12.2 Governance and attestation

The physical evidence chain is part of the monetary base. The model must represent distinct functions for:

- provider declaration;
- meter measurement;
- independent attestation;
- ownership and custody verification;
- reserve eligibility decision;
- issuance authorisation;
- audit and correction.

A blockchain consensus mechanism does not independently prove that physical energy exists or is deliverable. In the simulator, attestation error, fraud, delay, collusion and system failure should be represented as explicit probabilities or scenarios.

## 12.3 Issuance allocation policies to compare

At minimum:

1. Provider compensation / first-recipient allocation.
2. Pro-rata allocation to eligible participants or designated pools.
3. Policy-directed allocation according to declared objectives.
4. Demand- or target-based allocation subject to reserve constraints.

Record the initial distribution of balances and long-run concentration for each policy.

## 12.4 Policy credibility and rule changes

A policy parameter may be changed only through a recorded governance transition. Every run stores the rule version active at each period. Retrospective threshold changes must be treated as a governance shock and reported, not silently applied.

---

# 13. Agent decision functions and interaction rules

## 13.1 Agent model definition

For this mathematical model, an agent is a decision-making representation of an economic principal. It does not require a large language model or a separate software-agent platform. The first implementation uses deterministic rules and optional stochastic variation.

An agent is represented by:

**E-068 — Agent state representation.**

\[
Agent_a=(Role_a,State_a,Objective_a,Constraints_a,Policy_a,Information_a).
\]

## 13.2 Required agent roles

| Agent | Main decisions |
|---|---|
| Consumer / Household | Labour supply, consumption, savings, basket choice |
| Firm | Production, employment, input demand, pricing, inventory and expansion |
| Investor | IT allocation, project selection and portfolio constraints |
| Energy Provider | Generation, energy supply, reserve deposit and operating decisions |
| External Participant | Eligible energy acquisition, deliveries, external trade and Gate use |

Reserve custodians, attestors and the policy authority may initially be deterministic institutional processes.

## 13.3 Information constraints

Agents may use only information available under their information rule. The baseline may assume perfect information for debugging and then introduce partial information, delay, forecast error and strategic disclosure. Perfect-information and bounded-information results must not be mixed without labelling.

## 13.4 Decision cycle

At each monthly period, agents receive a defined information set, update expectations and choose permitted actions. Each proposed action is checked by the accounting/constraint engine before execution. An invalid action is rejected and recorded; it must not partially update the state.

## 13.5 Deterministic and stochastic behaviour

Begin with deterministic rules to establish cause and effect. Later introduce randomness in:

- demand and preferences;
- production shocks;
- generation and outages;
- project success and delay;
- price adjustment;
- external market prices;
- agent information and decisions.

Every random draw must be reproducible from the run seed.

## 13.6 Agent aggregation

The simulator may represent many economic participants using weighted cohorts or representative firms. Aggregation must preserve total balances, population, output, labour, demand and resource use. It must not merely multiply agent behaviour by an arbitrary factor when nonlinear interactions or thresholds matter.

---


## 13.7 Decision-rule hierarchy

The model must implement agent behaviour in a controlled sequence:

- **D0 deterministic heuristics:** explicit rules, no learning, fixed tie-breaking and reproducible decisions. Mandatory for the first prototype.
- **D1 heterogeneous cohorts:** distributions over D0 parameters and states, with weights preserving all balances and flows. Mandatory before large-scale heterogeneity experiments.
- **D2 adaptive expectations:** agents update forecasts using a declared rule (for example, bounded exponential smoothing) and use only information permitted by §13.3. Optional after D0/D1 validation.
- **D3 learning/strategy adaptation:** optional reinforcement, search or optimisation rules. Not required for the initial model; must be evaluated against a D0/D1 control and must not modify accounting or policy constraints.

Every behavioural extension must have an ablation experiment showing the effect of adding it. Learning parameters belong in the machine-readable parameter registry.

## 13.8 Proposal-only agent interface

Agents may submit proposed actions such as bids, offers, production plans, labour offers, project allocations, Gate requests or redemption requests. A proposal is not an executed transaction. Only the deterministic transition engine may commit state changes after checking identity, authority, funds, reserve, physical availability, market allocation and all relevant invariants.

Rejected and partially rationed proposals must be recorded with a reason code. An agent must not be able to bypass the validator by calling another agent, using a project account, changing a local copy of its state or submitting duplicate requests.

## 13.9 Market matching and rationing protocols

Markets must not assume instantaneous unconstrained clearing. Each market uses a declared matching mechanism. The initial prototype uses deterministic batch collection and allocation, avoiding sequential first-mover advantage.

**Goods market (D0 default):** collect firm offers and household/firm demand for the period; compute a provisional price using the configured price-adjustment rule; allocate available inventory at that price. If demand exceeds supply, allocate pro rata within the same priority class, with deterministic tie-breaking by stable agent ID. Unfilled demand is recorded as unmet demand or carried only if the product is explicitly orderable. Sales, payment, inventory transfer and CT postings commit atomically.

**Labour market (D0 default):** collect labour supply and firm demand; apply the configured wage rule; match available labour to firms. If demand exceeds supply, allocate using a declared priority (for example, essential sectors first, then pro rata within each tier). Employed hours cannot exceed household supply or firm demand. Unfilled vacancies and unemployed labour are both recorded.

**Energy market (hourly default):** dispatch physical supply subject to generation, network, storage and power limits. When supply is insufficient, use a declared priority ladder: (1) safety-critical and essential services, (2) contracted critical production, (3) ordinary firm demand, (4) flexible/discretionary demand. Within a tier, allocate proportionally unless a different policy is explicitly selected. Report curtailed demand and location. The same priority cannot be used to silently alter a full-par monetary redemption right; service allocation and token redemption are separately accounted.

**Redemption queue:** in full-redemption regimes, all outstanding valid claims remain liabilities. The initial operational rationing comparator is pro-rata within equal claim class and submission window, with explicit queue carry-forward and ageing. FIFO, priority-class and other policies are separate experiment settings. Rate-limited delivery does not reduce the outstanding claim. In non-par issuance-cap regimes, redemption is disabled unless a separate holder right is specified.

**Gate matching:** external Gate requests are validated against registered counterparties, eligible delivery boundary, measurement/attestation, external payment and reserve allocation. A request cannot be accepted based only on an off-chain promise or an unverified future energy quantity.

The matching protocol, priority order and tie-break rule are recorded in every experiment configuration.

## 13.10 Expectations and adaptive extensions

The baseline uses deterministic expectations: known announced schedules and simple lagged observations. An optional expectation rule may be:

`ExpectedX[t+1] = (1-λ_X) ExpectedX[t] + λ_X ObservedX[t]`, with `0 ≤ λ_X ≤ 1`.

Expectation updates are agent state changes and must be recorded. They do not alter actual market outcomes or physical availability. Adaptive expectations are enabled only in experiments that identify the rule and compare it with fixed expectations.

# 14. External shocks and scenario inputs

The simulator must distinguish endogenous dynamics from exogenous inputs.

## 14.1 Exogenous input classes

- population and demographic change;
- weather and renewable generation conditions;
- fuel and external energy prices;
- equipment and technology costs;
- external financial crisis indicators;
- import/export availability;
- supply-chain disruptions;
- natural disasters;
- innovation and technical knowledge shocks;
- policy or governance shocks.

## 14.2 Shock representation

A shock is defined by:

- affected variable(s);
- magnitude;
- start time;
- duration;
- spatial scope;
- correlation with other shocks;
- recovery path;
- whether it is anticipated or unexpected.

For example, an energy shock may reduce provider generation by 40% for six months. It must be clear whether the shock affects energy production, imports, reserve assets, delivery power or all of them.

## 14.3 Compound shocks

The experiment engine must support simultaneous shocks, including energy shortage plus storage failure plus redemption surge, or external financial crisis plus energy-price spike plus critical import disruption. The individual contribution of each shock should also be tested separately.

---

# 15. Population scale and model scalability

## 15.1 Required reference populations

The same mathematical model must be runnable for at least:

| Scenario | Population |
|---|---:|
| City-500K | 500,000 |
| City-1M | 1,000,000 |
| Metro-10M | 10,000,000 |
| Region-100M | 100,000,000 |

Smaller test economies may be used for unit tests and debugging. The four reference populations are mandatory scale scenarios.

## 15.2 Population and agent weights

Let agent/cohort `n` represent weight `w_n` inhabitants:

**E-069 — Population cohort weight identity.**

\[
N=\sum_n w_n.
\]

The model must distinguish an agent count from the population represented by agents. A cohort's economic balance, labour, consumption and income are aggregate values for that cohort or per-capita values multiplied by its weight, consistently and exactly once.

A preliminary computational configuration may be:

| Population | Initial consumer cohorts | Average represented people per cohort |
|---:|---:|---:|
| 500,000 | 5,000 | 100 |
| 1,000,000 | 10,000 | 100 |
| 10,000,000 | 50,000 | 200 |
| 100,000,000 | 100,000 | 1,000 |

These are starting experiment sizes, not fixed limits. The number of firms, investors and providers must be derived from a declared sectoral and institutional structure, not simply assumed to match population.

## 15.3 Scaling categories

The simulator must distinguish:

**Proportional scale variables:** population, household count, baseline labour force and some consumption quantities under controlled experiments.

**Infrastructure variables:** energy generation, storage, transport, water, logistics and productive capital. They may scale nonlinearly due to density, network effects, geography and economies of scale.

**Policy variables:** ring reserve rules, allocation policy, buffer floors, crisis thresholds and settlement restrictions. These should generally be held constant in pure scale-independence experiments, then varied in policy experiments.

**Behavioural variables:** preferences, propensities, productivity and risk. Their distributions should be held comparable in controlled scale experiments unless heterogeneity itself is being tested.

## 15.4 Three required scale experiments

### S-A — Proportional scaling

Hold per-capita quantities, agent behaviour and infrastructure ratios constant while population increases. Test whether normalised monetary and economic dynamics remain comparable.

### S-B — Infrastructure-constrained growth

Increase population faster than energy generation, reserve capacity, delivery power or productive infrastructure. Measure scarcity, prices, unemployment, reserve stress, shortages and recovery.

### S-C — Increasing economic complexity

Increase sector diversity, income inequality, technology mix, spatial distribution, firm-size distribution, provider concentration and external dependence. Test the consequences of heterogeneity and network structure.

## 15.5 Scale-normalised metrics

At minimum:

- CT per capita;
- IT per investor or per capita, with denominator stated;
- energy reserve per capita;
- energy generation and consumption per capita;
- real output per capita;
- employment and unemployment rates;
- consumption basket affordability;
- investment per capita;
- productive capital per worker;
- reserve cost as share of output;
- reserve and power coverage;
- essential unmet demand per capita;
- transaction volume per unit of CT stock.

## 15.6 Scale independence versus scale effects

Pure scale independence is tested under proportional assumptions. Real-world scale effects are tested separately. The model must not classify a result as a scale bug when it is caused by deliberately changed density, infrastructure, market structure or external dependency.

---


## 15.7 Aggregation levels and error measurement

The simulator must declare its aggregation level for each run:

- **L0 — Individual:** one computational entity per represented economic principal.
- **L1 — Cohort:** weighted agents grouped by similar characteristics and decision rules.
- **L2 — Sector aggregate:** representative sector balance and production functions; used only where agent interactions are not required for the question.

The level may differ by agent role, but the choice must be reported. The same monetary and physical transitions apply at every level.

For key outcome `x`, compare a lower-resolution run against a higher-resolution reference under matched initial conditions and random seeds where possible:

**E-081 — Relative aggregation error.**

\[
AggError_x=\frac{|x_{low}-x_{ref}|}{\max(|x_{ref}|,x_{floor})}.
\]

For distributions, compare at least selected quantiles and concentration measures, not only means. Mandatory outcomes include CT/IT distribution, consumption, price index, employment, firm failure, reserve coverage, essential unmet demand, project outcomes and crisis duration. The chosen `x_floor`, acceptable `AggError` and reference resolution must be pre-registered. A scale result is not accepted merely because aggregate accounting balances.

## 15.8 Computational performance reporting

Every scale run must report:

- simulated population and number of represented agents/cohorts by role;
- aggregation level by process;
- wall-clock runtime and simulated-time/wall-time ratio;
- peak and steady-state memory;
- event/transition count and throughput;
- hourly energy calculation count;
- reconciliation residuals and numerical precision;
- aggregation error against the higher-resolution reference;
- hardware/software environment and version.

Economic outcomes and computational performance are separate result groups. Faster execution is not evidence of economic validity.

## 15.9 Required time resolution by process

**Hourly or finer in the reference energy module:** generation availability, dispatch, reserve charging/discharging, power limits, transmission constraints, losses, delivery capability and energy-reserve coverage where intra-month timing matters.

**Monthly baseline:** household income and consumption, firm production and inventories, labour, wages, price adjustment, IT allocation, project progress and monetary reconciliation.

**Reduced-order approximations permitted:** population aggregation, firm sector aggregation, long-lived asset degradation between detailed inspections and non-critical process simulation. Any approximation must state its omitted dynamics and report aggregation error.

Hourly energy detail may be represented through precomputed hourly profiles in early experiments, but it may not be replaced by a monthly average for redemption-run or power-adequacy experiments.

# 16. Simulation period sequence and numerical execution

## 16.1 Hourly energy sequence

For each hour:

1. Load generation, import, demand and weather inputs.
2. Dispatch energy sources and network flows.
3. Apply charging and discharging decisions.
4. Update storage inventories and losses.
5. Calculate net deliverable reserve energy and power.
6. Update reserve allocation eligibility and verification flags.
7. Record energy-balance residuals and delivery constraints.

## 16.2 Monthly economic sequence

At each month `t`:

1. Apply scheduled external and exogenous shocks.
2. Aggregate hourly energy results and determine monthly available energy and binding power constraints.
3. Verify reserve assets and recalculate CT/IT coverage and ring status.
4. Apply issuance and crisis policy limits.
5. Execute permitted mint, burn and reserve allocation transitions.
6. Firms forecast demand and plan production.
7. Firms and providers submit input demand; labour and energy allocations are resolved.
8. Production occurs subject to real input and CT working-capital constraints.
9. Wages and other permitted income are distributed.
10. Goods and services markets clear or adjust prices; CT payments settle.
11. Households consume goods; inventory and consumption ledgers update.
12. Investors allocate IT to eligible projects under the chosen investment procurement architecture.
13. Projects progress, complete, fail or enter operation; capital and knowledge outputs are recorded.
14. Apply depreciation, obsolescence, maintenance and project operating costs.
15. Reconcile all energy, monetary, claims and real-economy ledgers.
16. Record indicators, state transitions, rejected actions and experiment outputs.

The exact within-month timing must be versioned. Alternative sequencing may be tested because it can affect short-run results. No transition may be applied twice.

## 16.3 Numerical stability

The simulator must:

- use explicit units and dimensional checks;
- prevent negative physical inventory and wallet balances;
- cap price and production adjustment steps where numerically necessary;
- detect divide-by-zero and undefined ratios;
- handle zero supply and zero demand explicitly;
- preserve exact monetary and energy totals;
- record rounding residuals;
- use stable random number generation and seeds;
- distinguish numerical solver failure from economic infeasibility.

---

# 17. Required invariants and validation properties

## 17.1 Energy conservation

For every node and hour, energy inflows equal energy outflows plus losses and storage changes. No energy can be created by an accounting update.

## 17.2 Reserve exclusivity

A reserve lot can be allocated to at most one ring or unallocated bucket at a time. Total ring allocations cannot exceed verified eligible reserve.

## 17.3 Backing property

For full-par regimes:

**E-070 — Ring-specific backing floor.**

\[
E^{net,allocated}_{j,t}\ge (1+b_j)q_jM_{j,t}
\]

for all non-impaired states. Environmental events may violate this condition, but must trigger impairment immediately. Protocol transitions may not cause the violation.

For non-par issuance-cap regimes, the relevant policy cap must be checked instead; the system must not claim a redemption guarantee it does not provide.

## 17.4 Ring separation

No ordinary transaction transfers CT into an IT wallet or IT into a CT wallet. Any future restricted bridge is a separate, explicit transition with its own proof obligations and experiment flag.

## 17.5 Monetary conservation

Transfers preserve total CT and total IT. Only authorised mint and burn transitions change total supply.

## 17.6 Non-negative balances and inventories

All wallet balances, project escrow balances, storage inventories, goods inventories and physical resources must be non-negative unless an explicit debt/liability model permits a negative net position in a separately tracked account.

## 17.7 Goods and capital conservation

Inventory, production, sales, consumption, spoilage, imports and exports reconcile. Productive capital changes only through investment completion, depreciation, destruction or revaluation explicitly defined by the model.

## 17.8 Project accounting

IT commitments, IT escrow, CT procurement budgets, real resource use, project output, distributions and losses reconcile independently. IT allocation does not create real resources by itself.

## 17.9 Gate isolation

External fiat cannot directly increase CT or IT. Only a permitted Gate transition may bring eligible physical assets into the reserve. External borrowing and financial claims do not count as reserve backing in the baseline.

## 17.10 State-machine correctness

Crisis-state transitions obey deterministic trigger rules. `IMPAIRED` cannot be hidden or overridden by an unauthorised discretionary action.

## 17.11 Property-based tests

In addition to fixed test cases, the simulator must generate random valid states and sequences of transitions to test accounting identities, ring separation, non-negativity, reserve exclusivity and recovery behaviour.

---


## 17.12 Rounding and residual invariants

1. Every fixed-point conversion uses a named rounding mode and a declared smallest unit.
2. Every rounding remainder is posted to the appropriate rounding carry/residual account or retained at higher precision; it is never discarded.
3. Rounding residuals are not eligible backing, not spendable CT/IT and not real inventory.
4. At period close, all residuals must be zero or explicitly explained by a named, bounded rounding account. Unexplained residuals must be exactly zero.
5. Cumulative rounding drift is measured and tested against its pre-registered bound.

## 17.13 Atomicity and compensating-event invariant

For every transition, tests must prove that a failed precondition leaves every ledger and state variable unchanged. A successful transition posts all debits, credits and physical changes together. Post-commit corrections use a linked compensating transition; history is append-only. No transition may produce a partial update.

## 17.14 Period-close reconciliation

Every monthly close must reconcile the energy ledger (from hourly records), CT ledger, IT ledger, real-economy inventory and capital ledgers, project accounts, and claims ledger if enabled. A period with a material unexplained residual cannot advance to the next economic period.

## 17.15 Required property-based test families

Generate random valid initial states and random sequences of proposals to test: (a) conservation under transfers; (b) mint/burn limits; (c) reserve exclusivity; (d) backing-floor protection by protocol actions; (e) impairment after environmental loss; (f) non-negative accounts and inventories; (g) atomic rejection; (h) project-resource accounting; (i) market rationing never allocates more than available supply; (j) deterministic replay under the same seed; and (k) consistency between aggregated and individual representations within declared error bounds.

# 18. Model outputs and performance indicators

## 18.1 Monetary indicators

- CT and IT outstanding;
- CT/IT issuance and destruction;
- CT/IT per capita and distribution;
- velocity under declared definitions;
- wallet liquidity distribution;
- unserved CT transactions;
- ring-specific energy coverage and power coverage;
- reserve buffer and unallocated reserve.

## 18.2 Energy indicators

- generation, imports, exports and consumption;
- energy stored and discharged by asset class;
- energy reserve by ring and location;
- conversion efficiency and losses;
- available discharge power;
- energy and power coverage;
- reserve degradation and replacement;
- reserve capital and operating cost;
- energy not served and curtailment.

## 18.3 Real-economy indicators

- real output and value added;
- output per capita;
- consumption per capita;
- employment and unemployment;
- labour and energy productivity;
- inventory and stockout rates;
- real unit costs;
- price indices;
- household basket affordability;
- firm survival and failure rates;
- essential unmet demand.

## 18.4 Investment and innovation indicators

- IT committed and deployed;
- projects by lifecycle state;
- project completion, delay and failure;
- real project resources consumed;
- new productive capacity;
- R&D success and adoption;
- diffusion speed;
- productivity gain by sector;
- quality-adjusted real unit-cost change;
- real output created per unit of project resource;
- capital depreciation and maintenance.

## 18.5 Isolation and Gate indicators

- external fiat used for eligible energy acquisition;
- external energy-price exposure;
- external import dependency;
- Gate throughput and rejection rate;
- redemption and resale volume;
- arbitrage incentive and realised activity;
- external financial claims used as backing (zero in baseline);
- provider and custodian concentration.

## 18.6 Crisis and resilience indicators

- time spent in each ring state;
- energy and power coverage during shocks;
- redemption backlog and waiting time;
- essential-service continuity;
- essential unmet demand;
- firm failure and unemployment changes;
- project interruption;
- time to recovery;
- distributional impact of crisis rules.

## 18.7 Computational indicators

- number of represented inhabitants;
- number of agents/cohorts by type;
- number of firms, projects and reserve assets;
- simulation wall-clock time;
- memory use;
- number of hourly energy steps;
- number of economic transitions;
- solver convergence or failure;
- aggregation error against a more detailed reference run.

---


## 18.8 Aggregation and numerical quality indicators

- aggregation error by metric and role;
- individual-versus-cohort differences in distribution quantiles;
- rounding residual by ledger and cumulative drift;
- energy, monetary, inventory and claims reconciliation residuals;
- rejected transition count by reason;
- partial-fill and unmet-demand rates by market;
- market queue length and age distribution.

## 18.9 Quantitative isolation indicators

- direct external-fiat exposure ratio;
- Gate energy-acquisition share and counterparty concentration;
- external energy-price pass-through coefficient by horizon;
- arbitrage margin by route, gross and risk-adjusted;
- feasible conversion volume and convertibility-access share;
- indirect resale/substitution exposure;
- share of reserve controlled by largest site, technology, provider and custodian.

# 19. Experiment programme

Each experiment must specify the hypothesis, baseline, changed parameters, shock path, duration, number of replications, metrics and acceptance criteria before execution.

## 19.1 E-01 — Accounting baseline

**Purpose:** Verify that all ledgers reconcile with no shocks and simple deterministic behaviour.

**Expected result:** Zero unexplained energy, CT, IT, inventory or capital residuals. No negative balances. No cross-ring transfer.

## 19.2 E-02 — Reserve architecture feasibility

Compare full par backing, full backing with rate-limited delivery, reserve-constrained issuance and hybrid/tiered reserve. Vary population, reserve asset mix, efficiency, power, degradation, asset concentration and cost.

**Key questions:** What reserve investment is required? What is its annualised cost as a share of real output and investment? Can the energy and power obligations be met? Which assets are actually deliverable?

## 19.3 E-03 — External energy Gate and arbitrage

Vary external energy prices, gate fees, delivery delays, redemption access and resale restrictions. Calculate acquisition costs and arbitrage incentives.

**Key question:** Can external energy-market economics materially undermine the intended monetary isolation?

## 19.4 E-04 — CT/IT allocation policy

Compare fixed split, target-based allocation and other explicitly specified rules. Measure reserve coverage, liquidity, consumption, investment and distributional outcomes.

## 19.5 E-05 — Money demand and velocity

Vary household and firm desired balances, saving propensity, payment frequency and uncertainty. Measure unserved transactions, prices, liquidity concentration and output.

## 19.6 E-06 — Energy supply shock

Apply reductions in generation/imports, such as 20% and 40%, over specified durations. Distinguish flow shortages from reserve asset failures and power constraints.

## 19.7 E-07 — Redemption run

Apply sudden increases in redemption requests. Compare pro-rata, queue, essential-use priority and other permitted rules. Measure energy coverage, power coverage, waiting times and distributional outcomes.

## 19.8 E-08 — Compound crisis

Combine an energy shock, reserve asset failure, external energy-price spike, redemption surge and production disruption. Run both correlated and independent shock versions.

## 19.9 E-09 — Investment procurement architecture

Compare P1 strict separation, P2 restricted project bridge and P3 separate co-financing. Every run must report the exact procurement variant, its sub-type/version and backing regime. Measure IT committed but unsecured, CT procurement secured, real resources contracted/delivered, project delay/failure, CT liquidity, reserve coverage and ring-separation properties.

## 19.10 E-10 — Exogenous productivity shock

Apply the same externally generated productivity improvement to Averato and comparator economies. Measure prices, real unit costs, affordability, output, employment and money circulation. This experiment must not depend on Averato IT funding.

## 19.11 E-11 — Endogenous R&D

Introduce uncertain projects and compare different investment rules. Measure research duration, failure, adoption, diffusion, productivity and quality-adjusted real costs. Include a no-R&D and alternative-financing comparator.

## 19.12 E-12 — Population scale

Run City-500K, City-1M, Metro-10M and Region-100M under proportional, infrastructure-constrained and complexity-increasing scenarios.

## 19.13 E-13 — Comparative monetary architectures

Compare Averato against clearly specified alternatives, such as conventional fiat with a stabilisation authority, a non-redeemable energy-constrained token, a commodity-reserve monetary design and alternative Averato ring-settlement arrangements. Comparators must face equivalent real shocks and resource assumptions. The purpose is to test relative outcomes, not to assume Averato is superior.


**Comparator C-1 — Fiat with a stabilisation authority:** one fiat unit of account, no physical energy redemption promise, a central monetary authority with an explicit rule-based response to inflation/output or financial stress, and a banking/credit sector only if enabled in the same experiment. A minimal money-stock equation is `M^{F}_{t+1}=M^{F}_t+\Delta M^{CB}_t+\Delta M^{Bank}_t-Burn^{F}_t`; if a central-bank policy rate is modelled, use a declared reaction function such as `i_t=i^*+\phi_\pi(\pi_t-\pi^*)+\phi_y(y_t-y^*)`. The coefficients, credit rules and crisis facilities must be parameterised; no hidden discretionary intervention is permitted.

**Comparator C-2 — Non-redeemable energy-capped token:** one transferable token, no individual redemption claim, issuance cap determined by the same net eligible energy measurement and reserve-cost assumptions used by Averato. A minimal cap rule is `M^{E}_t \leq E^{net}_t/q_E` and `Mint^{E}_t \leq \max(0,E^{net,free}_t/q_E)`. It has no separate Consumer/Investment rings; investment is funded through the comparator's declared budget/contract mechanism. This isolates the effect of the dual-ring structure from the energy cap.

**Comparator C-3 — Single-ring commodity-reserve currency:** one currency backed by a declared commodity reserve `Q_t`, with a specified commodity conversion constant `q_C`, haircut and delivery rule. Under a full-claim version, its reserve test is `Q^{net}_t \geq (1+b_C)q_C M^{C}_t`; under a cap-only version, the issuance cap is separately defined and no redemption claim is implied. Custody, eligibility, conversion, external price and shock assumptions must be explicit. No separate IT ring is present.

**Comparator C-4 — Averato configuration variants:** RC-1, RC-2 and RC-3, each labelled separately. P1/P2/P3 and the backing regime must be explicit.

Comparators use the same underlying real-economy agent distributions, population, physical resource endowments, shock path and simulation horizon where possible. If a comparator requires a different institution (for example a bank credit sector), the difference must be declared and its resources/claims accounted for. Results must not compare a fully specified Averato against an under-specified or disadvantaged comparator.

## 19.14 E-14 — Governance and verification failure

Test false meter readings, delayed attestations, custodian failure, collusion, compromised accounts and unauthorised policy changes. Measure the effect on issuance, reserve coverage and recovery.

---

## 19.15 Mandatory experiment registration and falsification criteria

Every experiment must have a registration record created **before** its final validation run. The initial machine-readable register is `averato_experiment_registry_v0.2.0.csv`; each final run must store its completed registration record with the output. Frozen prototype variants are defined in `averato_reference_configurations_v0.2.0.json`. At minimum it records: experiment ID; hypothesis; reference configuration (RC-1/2/3 or other named variant); comparator; changed variables; held-constant variables; initial condition; shock magnitude/path/duration; time resolution; population/aggregation level; number of stochastic replications; primary and secondary metrics; acceptance threshold; falsification threshold; expected failure modes; and software/specification versions.

The following failure criteria are mandatory. Numerical policy thresholds marked `TBD` must be selected by the design authority before a final validation run; until then the experiment is exploratory, not a pass/fail validation.

| Experiment | Falsification / failure condition | Required reported evidence |
|---|---|---|
| E-02 Reserve feasibility | Required reserve cannot be physically delivered under the selected regime; required energy/power coverage fails; or reserve capex/carrying cost exceeds pre-registered `θ_reserve_capex`, `θ_reserve_carry`, or `θ_reserve_output`. | Asset mix, net deliverable kWh, discharge kW, site concentration, cost/output, cost/investment, degradation and replenishment lag. |
| E-03 Gate / arbitrage | A permitted or indirect route yields positive risk-adjusted arbitrage beyond `θ_arb`; external price pass-through exceeds `θ_pass`; or external-fiat exposure exceeds `θ_fiat`. | Route-by-route gross/net margins, conversion volumes, end-use boundary, delay, fees, counterparties and pass-through response. |
| E-07 Redemption run | A full-par claim cannot be serviced within the pre-registered delivery schedule; energy or power coverage violates its floor; or queues/wait times exceed `θ_wait`. | Outstanding claim liability, reserve energy, discharge power, queue size/age, allocation by holder class and loss distribution. |
| E-09 Investment procurement | IT commitments cannot be matched to secured CT procurement and real inputs; `IT_committed_unsecured` or resource backlog exceeds `θ_unsecured` for longer than `τ_project`; or projects repeatedly stall/fail because funding is only nominal. | P1/P2/P3 label, IT committed, CT secured, resource contracts, real inputs delivered, delay, abandonment and productivity outcomes. |
| E-12 Scale | Aggregation error exceeds `θ_agg`; unexplained residual appears; computational limits are breached; or normalised results diverge under a pure proportional-scaling test beyond `θ_scale`. | Economic and compute metrics, reference-resolution comparisons, seed and hardware/software versions. |
| E-13 Comparators | Results are not matched on population, real resources, shock path, horizon or calibration basis; or Averato advantage disappears under plausible sensitivity ranges. | Comparator equations, common assumptions, distribution of outcomes and uncertainty intervals. |

A successful experiment is not necessarily a successful design. It means only that the registered hypothesis was not falsified under the tested conditions. All negative, null and unstable results must be retained.

# 20. Calibration, uncertainty and statistical reporting

## 20.1 Parameter registry

Every parameter used by an equation, decision rule, transition, experiment or numerical approximation must be present in the versioned machine-readable parameter registry. Required fields:

- stable parameter ID and symbol;
- plain-language name and definition;
- unit and dimension;
- parameter class: physical, behavioural, economic, policy, governance or computational;
- baseline value, range or categorical alternatives;
- uncertainty range / distribution and correlation assumptions;
- source, evidence or explicit justification;
- status: measured, sourced analogue, estimated, assumed, policy choice or TBD;
- affected equations/modules and experiments;
- owner/reviewer and version/change history where applicable.

A parameter with `TBD` value may be used only in symbolic design or exploratory runs that explicitly report the unresolved input. It may not be silently replaced by an arbitrary point estimate in a final validation experiment. The companion CSV `averato_parameter_registry_v0.2.0.csv` is the initial registry; it is intentionally marked incomplete where values and sources remain unknown.

## 20.2 Parameter classes

1. Physical engineering parameters: storage efficiency, power, degradation, generation availability, conversion losses.
2. Economic parameters: production elasticities, wage rules, demand elasticities, markups, depreciation.
3. Behavioural parameters: consumption propensity, savings, risk preferences, forecast rules.
4. Policy parameters: reserve floors, issuance limits, allocation shares, Gate rules and crisis thresholds.
5. Computational parameters: cohort counts, tolerances, solver steps, aggregation rules.

## 20.3 Calibration hierarchy

Use measured physical/engineering data where available. Use observed economic data where an appropriate real-world analogue exists. Where Averato has no observed data, define plausible ranges and sensitivity scenarios rather than presenting one arbitrary point estimate as fact.

## 20.4 Monte Carlo design

For stochastic experiments, run multiple replications with recorded seeds. Report:

- mean and median;
- standard deviation;
- selected quantiles;
- confidence intervals where statistically appropriate;
- probability and duration of crisis states;
- tail outcomes and worst-case stress results.

A mean result must not conceal a dangerous tail risk.

## 20.5 Sensitivity analysis

Use one-at-a-time sensitivity for initial debugging and global sensitivity methods when the parameter count and model stability permit. Identify which assumptions most strongly affect reserve feasibility, crisis resilience, affordability and productive growth.

## 20.6 Pre-registered criteria

The project must define pass/fail or target criteria before a final validation run. Illustrative criteria may include maximum essential unmet demand during a declared shock, maximum redemption wait, minimum reserve coverage and maximum recovery duration. Numerical thresholds remain TBD until the design authority selects them; the simulator must not invent thresholds after seeing results.

---

# 21. Formal verification and correspondence with the simulator

## 21.1 Formal verification scope

Lean 4 should verify the deterministic accounting kernel first, not the full economic behaviour model. Priority proof targets for the first prototype are:

1. CT and IT account-sum conservation under transfers;
2. exact authorised mint/burn stock updates;
3. unique reserve-lot allocation and no double allocation;
4. energy ledger conservation for a closed transition;
5. non-negative CT/IT balances and reserve/inventory stocks;
6. ring separation under the selected transition catalogue;
7. protocol actions preserve the regime-specific backing floor;
8. environmental reserve-loss transitions recompute coverage and trigger `IMPAIRED` exactly under the stated predicate;
9. project escrow and procurement postings reconcile;
10. rejected transitions leave the complete state unchanged.

The initial proofs should use the same simplified reference configuration and transition semantics as MM-1 to MM-4. Economic claims such as fairness, resilience or welfare are not Lean proof targets; they are empirical/model-experiment questions.

## 21.2 Model versus simulation

Formal verification proves properties of the encoded rules. It does not prove that the economy is efficient, fair, stable or desirable. Economic outcomes require experiments, calibration and comparative analysis.

The Lean model and Python simulator must share a versioned transition specification. At minimum, every simulator transition covered by a Lean theorem must have test cases that compare its state updates against the formal definition.

## 21.3 Exactness

Rational arithmetic is suitable for mathematical statements. The executable simulator should use defined fixed-point or integer subunits for authoritative ledgers. Conversion and rounding functions must be specified and tested.

---

# 22. Proposed software implementation

## 22.1 Initial technology

Python is sufficient for the first implementation. A minimal stack may use:

- Python for the transition engine and agent rules;
- NumPy for arrays and numerical calculations;
- SciPy for selected optimisation or statistical routines;
- pandas or Polars for experiment outputs;
- Matplotlib for plots;
- pytest and property-based testing tools for validation;
- Lean 4 for selected formal properties.

A specialised ABM framework is not required initially. The simulator should be built around explicit state objects, transition functions and ledgers so the mathematical model remains visible.

## 22.2 Module boundaries

```text
averato-model/
├── specification/
│   ├── Averato_Rings_Economic_Mathematical_Model_v0.2.0.md
│   ├── averato_state_variable_registry_v0.2.0.csv
│   ├── averato_parameter_registry_v0.2.0.csv
│   ├── averato_transition_catalogue_v0.2.0.csv
│   └── averato_experiment_registry_v0.2.0.csv
├── model/
│   ├── state.py
│   ├── units.py
│   ├── energy_ledger.py
│   ├── reserve.py
│   ├── monetary_ledger.py
│   ├── real_economy_ledger.py
│   ├── households.py
│   ├── firms.py
│   ├── investors.py
│   ├── providers.py
│   ├── projects.py
│   ├── gate.py
│   ├── markets.py
│   ├── crisis_policy.py
│   └── transitions.py
├── simulation/
│   ├── engine.py
│   ├── hourly_energy.py
│   ├── monthly_economy.py
│   └── scenarios.py
├── experiments/
│   ├── baseline.py
│   ├── reserve_feasibility.py
│   ├── gate_arbitrage.py
│   ├── crisis.py
│   ├── investment.py
│   ├── innovation.py
│   └── scale_sweep.py
├── validation/
│   ├── accounting_tests.py
│   ├── property_tests.py
│   └── regression_tests.py
├── analysis/
└── spec/lean/
```

This is a suggested organisation, not a mandatory implementation technology choice.

The specification package must include the versioned state-variable, parameter, transition and experiment registries, plus the machine-readable reference configurations JSON. The Python implementation and Lean definitions must reference the same transition IDs and semantic version. A transition change requires a catalogue version increment and corresponding simulator regression tests and formal proof updates.

## 22.3 Deterministic core

All accounting updates must be deterministic and independent of agent reasoning. Agent decisions supply proposed actions; transition functions validate and apply them atomically. This keeps the model auditable and allows the same economics to run with simple or sophisticated behavioural rules.

---

# 23. Development stages and deliverables

The mathematical model is developed incrementally. The stages are research and implementation milestones, not promises that a design is viable.

| Stage | Deliverable | Exit condition |
|---|---|---|
| MM-1 | State-variable dictionary, units and system boundaries | Every stock and flow has a definition and unit |
| MM-2 | Three reconciled accounting ledgers | Deterministic tests have zero unexplained residuals |
| MM-3 | Reserve and backing alternatives | Full, rate-limited, cap and hybrid regimes are separately executable |
| MM-4 | Aggregate real-economy model | Production, labour, goods, prices and CT circulation reconcile |
| MM-5 | Investment and project model | IT allocation and project procurement alternatives are traceable |
| MM-6 | Basic agent-based behaviour | Consumers, firms, investors and providers make reproducible decisions |
| MM-7 | Gate and crisis model | External energy, redemption, reserve loss and crisis states are represented |
| MM-8 | Scale suite | 500K, 1M, 10M and 100M populations run under defined configurations |
| MM-9 | Innovation and R&D model | Exogenous and endogenous innovation experiments are separated |
| MM-10 | Validation and formal properties | Reproducible experiments, tests and selected Lean proofs are complete |

## 23.2 Dependency-ordered implementation gates

- **Design Gate / before MM-1:** choose RC-1 as the minimum deterministic reference and retain RC-2/RC-3 as executable comparison variants; specify units, state scope and transition catalogue. Full legal redemption terms and governance design may remain open if represented as explicit configuration inputs.
- **MM-1:** requires only variable definitions, units, initial state and accounting boundaries. It does not require final behavioural calibration.
- **MM-2:** requires exact account sets, reserve-lot eligibility, token mint/burn semantics, rounding rules and atomic transition behaviour. Q1 needs one fully specified regime per reference run; Q8 needs a deterministic attestation stub with explicit error/failure states.
- **MM-3:** requires Q1–Q4 to be represented as explicit reference configurations, asset classes and parameters. Numerical cost inputs may remain ranges/TBD for exploratory runs.
- **MM-4:** requires minimum working answers to Q7, Q10, Q11 and Q13: a distribution rule, a bounded external trade boundary, an explicit no-credit baseline (or fully specified credit ledger), and a simple executable production/price mechanism.
- **MM-5 onward:** Q5–Q6 must be selected or tested as P1/P2/P3; Q9 and Q12 must have operational rules before governance/crisis validation; Q14 must have comparator equations and thresholds before comparative claims; Q15 must define spatial detail before claiming realistic 100M-node delivery.

The dependency graph and minimum viable answers are given in §24.

## 23.1 Immediate first deliverable

The first implementation should not be a full agent-based economy. It should be a deterministic accounting prototype containing:

1. a small number of energy reserve assets;
2. separate CT and IT reserve allocations;
3. CT and IT issuance, transfer and burn;
4. one household cohort;
5. one firm;
6. one investor;
7. one provider;
8. one simple project;
9. one external energy Gate transaction;
10. reserve loss and crisis-state transitions.

This prototype validates the model's accounting and transaction semantics. Only after it passes should population and behavioural complexity increase.

---

# 24. Open mathematical and economic decisions and dependency graph

The questions below remain open. The first prototype is not blocked by every final policy decision: each question has a minimum viable answer for MM-1 to MM-4. A question may remain open beyond that point only if the current reference configuration supplies a fully labelled provisional rule.

## 24.1 Open-question dependency table

| ID | Open question | Main dependent modules / experiments | Minimum viable answer required for MM-1 | Minimum viable answer required for MM-2 to MM-4 |
|---|---|---|---|---|
| Q1 | Backing/redemption regime: full par, rate-limited full claim, reserve-capped non-par or hybrid? | Reserve, monetary core, crisis; E-02, E-07 | Declare RC-1/2/3 regime and required state variables | Implement at least RC-1 and RC-2 backing/issuance predicates; no ambiguity about whether a holder has a par claim |
| Q2 | Redemption delivery boundary and eligible recipient? | Energy dispatch, Gate, crisis; E-03, E-07 | Define a single reference delivery node/meter boundary | Validate registered end-use delivery at that boundary; resale/indirect channels separately flagged |
| Q3 | Eligible energy carriers and conversion paths? | Reserve eligibility; E-02 | Define data fields for carrier, conversion and location | Use at least one fully specified storage asset; other carriers remain disabled/TBD, not assumed equivalent |
| Q4 | May reserve cycle or earn revenue? | Reserve operation; E-02, E-03 | Declare static reserve for core accounting | Add operational cycling only as a separate policy variant with discharged energy removed from backing until replenished |
| Q5 | Legal/economic rights attached to IT? | Investor/project state; E-09, E-11 | Define IT as an accounting unit with no assumed goods-redemption right | For P1/P2/P3, specify investor claim, project rights, loss/return terms and closure treatment |
| Q6 | How can projects procure CT-denominated labour, equipment and services? | Project finance and real economy; E-09 | Include separate IT and CT project accounts in state | Run P1 independently funded procurement and P2 restricted bridge; P3 co-financing as a third explicit experiment |
| Q7 | Who receives newly issued CT and IT? | Monetary distribution, demand and wealth; E-04, E-05 | Define recipient account types | Select a deterministic initial distribution rule for prototype and compare alternatives before behavioural validation |
| Q8 | Who verifies meters, custody and reserve eligibility? | Reserve, issuance and governance; E-02, E-14 | Define verified/unverified states and attestation field | Use a deterministic trusted attestor stub plus explicit delay/error/failure transitions; no unverified energy may support issuance |
| Q9 | Who changes thresholds and declares crises? | Policy and governance; E-08, E-14 | Encode thresholds as immutable run parameters | Define a rule-based authority and a logged policy-change transition; discretionary authority is a later comparator |
| Q10 | Which non-energy imports/exports are permitted and how settled? | External sector and Gate; E-03, E-13 | Define external sector accounts and currency units | Use a restricted baseline trade list or zero non-energy trade; any enabled trade has explicit settlement and physical flows |
| Q11 | Is internal credit/trade debt permitted? | Firm working capital, insolvency; E-05, E-09 | Declare credit disabled in prototype state | Baseline MM-4 remains no-credit; any credit extension adds issuer/holder/maturity/default claims ledger before use |
| Q12 | What essential-goods and energy priority applies during shortages? | Rationing and crisis; E-06 to E-08 | Define priority-class fields | Define deterministic priority ladder and pro-rata allocation within tiers; report distributional effects |
| Q13 | Which production functions and sector structures? | Real economy, prices, R&D; E-10 to E-12 | Define sector/good identifiers and input-output structure | One firm with a simple declared production function; no-credit, bounded production and inventory updates executable |
| Q14 | Which comparators and acceptance thresholds? | Comparative validation; E-13 | Define comparator IDs in the experiment registry | Provide executable skeletal comparator equations; thresholds may be TBD for exploratory runs but must be fixed before final validation |
| Q15 | What spatial/network detail is required by scale? | Energy and logistics; E-02, E-07, E-12 | Single-node abstraction for prototype | Single-node for MM-1 to MM-4; multi-node topology required before spatially realistic claims at 10M/100M |

## 24.2 Dependency map

```text
Q1 backing/redemption ------> Energy & monetary core (MM-2/MM-3)
   |                         -> Coverage, issuance, redemption, impairment
   +--> Q2 delivery boundary -> Hourly dispatch, Gate, power coverage (MM-3/MM-7)
   +--> Q3 carrier eligibility -> Reserve feasibility (MM-3 / E-02)
   +--> Q4 reserve cycling -> Reserve operating policy (E-02/E-03)

Q5 IT rights + Q6 procurement -> Investment architecture (MM-5 / E-09)
   |                            -> IT commitments, CT procurement, project resources
   +--> P1/P2/P3 labels in every investment experiment

Q7 distribution ------------> Household/firm balances and demand (MM-4/MM-6)
Q8 attestation --------------> Eligibility, issuance and reserve-security tests (MM-2/MM-3)
Q9 governance ---------------> Crisis-state and rule-change controls (MM-7/E-14)
Q10 external trade ----------> Gate and comparator boundary (MM-4/MM-7/E-03)
Q11 credit ------------------> Working capital and claims ledger (MM-4+ extension)
Q12 rationing ---------------> Market/crisis allocation (MM-4/MM-7)
Q13 production --------------> Aggregate economy and price formation (MM-4)
Q14 comparators/thresholds --> Final validation and claims of advantage (E-13)
Q15 spatial topology --------> Multi-node hourly energy/large-scale realism (MM-8)

MM-1 state/units -> MM-2 ledgers/transitions -> MM-3 reserve/backing
                 -> MM-4 aggregate economy -> MM-5 investment -> MM-6 agents
                 -> MM-7 Gate/crisis -> MM-8 scale -> MM-9 R&D -> MM-10 validation
```

## 24.3 Decision discipline

An unresolved question must be one of: (a) fixed by a named reference configuration; (b) represented by separately executable alternatives; (c) explicitly disabled for a milestone; or (d) listed as a blocker. It must never be filled by an undocumented default. Every run reports its Q1–Q15 configuration choices.

# 25. Acceptance criteria for the mathematical model

The specification is considered ready for a first reference implementation when:

1. Every state variable has a name, definition, unit, scope and update rule.
2. Every flow has a source, destination, unit and time interval.
3. Energy, CT, IT, goods inventory and capital accounting identities are explicit.
4. Backing and redemption regimes are mathematically distinct and configurable.
5. CT/IT ring separation is testable as a transaction property.
6. The external Gate cannot directly convert fiat into tokens.
7. The investment procurement problem is represented without hidden conversion.
8. The baseline consumer, firm, investor and provider rules are executable.
9. The crisis-state and impairment conditions are unambiguous.
10. The model supports hourly reserve calculations and monthly economic calculations.
11. The reference population scenarios of 500,000, 1 million, 10 million and 100 million can be configured.
12. The experiment registry contains hypotheses, changed variables, metrics and pre-registered acceptance thresholds or explicit TBD markers.
13. Deterministic accounting tests pass before stochastic agent behaviour is introduced.
14. Model assumptions and empirical inputs are clearly distinguished.
15. All state variables and parameters are present in versioned machine-readable registries.
16. Every state-changing operation follows the atomic transition contract and failed proposals leave state unchanged.
17. Market allocation and rationing rules are explicit; no market silently assumes instantaneous clearing.
18. Each final validation experiment is pre-registered with falsification criteria.
19. Scale runs report aggregation error and computational metrics as well as economic outputs.
20. The Python and Lean models refer to the same transition catalogue version.

---

# Appendix A. Machine-readable state-variable and parameter registries

The full state-variable dictionary has been moved to `averato_state_variable_registry_v0.2.0.csv`. This keeps the mathematical core readable while providing a machine-readable source of truth for implementation. Each field identifies symbol, definition, unit, state/flow/parameter type, temporal frequency, account/owner scope and update/validation location.

The parameter registry is `averato_parameter_registry_v0.2.0.csv`. It records the parameter ID, symbol, definition, unit, class, baseline/range, uncertainty, provenance/justification, status and affected modules/experiments. Entries marked TBD are intentional open inputs and must not be silently assigned values.

Registry versions must match the specification version. Registry schema changes require a versioned change record.

# Appendix B. Minimum run configuration

Every experiment configuration must contain at least:

- model version and experiment identifier;
- population and cohort counts;
- number and type of firms, investors and providers;
- simulation start state and duration;
- hourly energy inputs or generation processes;
- reserve asset mix, capacity, power, efficiency, degradation, location and custodian;
- selected backing/redemption regime;
- CT/IT denomination and ring reserve policy;
- initial CT/IT supply and distribution;
- household, firm, investor and provider behavioural parameters;
- production and market-clearing functions;
- external Gate access, prices, fees and restrictions;
- crisis thresholds and policy rules;
- shock schedule;
- random seed and Monte Carlo replication count;
- numerical precision, rounding and tolerances;
- output metrics and acceptance criteria.

No experiment is considered reproducible if any of these settings are omitted when they affect the result.

# Appendix C. Versioned transition catalogue

The initial catalogue is supplied as `averato_transition_catalogue_v0.2.0.csv`. It defines stable transition IDs, initiator, preconditions, postings, postconditions, atomicity behaviour, failure codes and corresponding invariant tests. Python transition functions and Lean transition constructors must use the same IDs and semantic versions.

# 26. Final modelling principle

Averato should not be designed so that the mathematical model guarantees the desired conclusions. It should be designed so that the rules, constraints and agent decisions can produce success, failure, instability or unexpected outcomes depending on the assumptions and environment.

The model must discover rather than assume:

- whether the energy reserve is physically and economically feasible;
- whether the Gate preserves the intended degree of monetary isolation;
- whether the two rings can remain stable during crises;
- whether the Investment Ring can finance real projects without undermining ring separation;
- whether greater productivity can lower quality-adjusted real costs and improve affordability;
- whether the architecture behaves consistently from a 500,000-person city to a 100-million-person region.

**The goal of this specification is to create one coherent, auditable mathematical economy that can be simulated at different scales and tested against alternatives.**

---

**End of Averato Rings Economic Mathematical Model — Version 0.2.0**
