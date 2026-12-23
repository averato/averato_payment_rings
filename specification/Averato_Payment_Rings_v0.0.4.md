# Averato Payment Rings
## Functional and Simulation Specification

**Version:** 0.0.4 — research proposal for discussion  
**Status:** Research design draft. Not an implementation specification. No production contract or ledger is to be changed on its basis.  
**Date:** 2026-12-11  
**Previous versions:** 0.0.3 proposal (2026-12-11), 0.0.2 (2026-12-06)  
**Companion:** *Averato Rings Economic Mathematical Model* v0.2.0 (2026-12-10) — remains the reference for the original two-ring architecture; a model revision is required for the alternatives in this document (§16)  
**Basis of this revision:** the external technical review of v0.0.3 (11 December 2026, issues R01–R26) and the first-pass experiments E-15 and E-16 (§3)

---

## Document purpose and status

Version 0.0.4 is a **focused correction** of the v0.0.3 proposal. It does not add new monetary features. It:

1. corrects the economic findings that the review showed to be overstated or wrongly computed (§2, §3);
2. reports the first quantitative results of E-15 (reserve lifecycle cost) and E-16 (money quantity with explicit velocity) (§3);
3. turns the architecture question into an explicit **comparison of three models, M-A, M-B and M-C**, instead of proposing a third ring as the new baseline (§5);
4. corrects and completes the monetary accounting: total versus circulating money, the default fund, credit, agent payments and capacity shares, with double-entry postings (§6–§10);
5. defines one Gate with authorised transaction classes and separates currency conversion from project capital (§11);
6. adds the claims and liabilities ledgers and the no-double-counting rule for physical output (§12);
7. revises the transitions, parameters and experiments to an executable form (§13–§15);
8. maps every review issue to where it is addressed or why it stays open (Appendix C).

**Status labels**

| Label | Meaning |
|---|---|
| **FINDING** | A result of stated arithmetic under stated assumptions, or an observed test-city event; can be checked |
| **CANDIDATE** | A design to be built as a simulator configuration and compared |
| **RETAINED** | An alternative from v0.0.2 or model v0.2.0 kept in the comparison |
| **OPEN** | A question for the owner, economists or lawyers; must not be filled by a code default |

All figures marked *approximate* are orders of magnitude for discussion. Reproducible inputs and outputs are in `averato_rings/sizing/assumptions.json` and `averato_rings/sizing/results.md`.

---

## 0. Change summary from v0.0.3

| # | Change | Review issue |
|---|---|---|
| 1 | Reserve finding restated as **infeasible under the reference assumptions**, with full lifecycle cost (capital, operation, replacement, losses, conversion, power, carrying) | R01 |
| 2 | Money-quantity finding recomputed with **explicit velocity and circulating share**; the "25 times too little" claim withdrawn | R02 |
| 3 | The three-link argument restated with its assumptions | R03 |
| 4 | The AI-dominated economy becomes a **scenario**, with three separate parameters | R04 |
| 5 | Three rings are no longer proposed as the baseline; **M-A, M-B, M-C are compared** | R05 |
| 6 | IT becomes **asset-specific series**; units of CT, AT and IT defined per their economic function | R06, R15 |
| 7 | **Currency conversion, project capital subscription and capacity-share issuance** are separated | R07 |
| 8 | "No run is possible" replaced by a precise statement | R08 |
| 9 | **Total and circulating money** separated; the default fund no longer deducted from the money supply; fund postings defined | R09 |
| 10 | A **credit-risk model** specified for mutual credit | R10 |
| 11 | **Three agent-payment architectures** (locked issuance, clearing, prefunded) defined for comparison | R11 |
| 12 | Resource units defined by technical characteristics and service level; measurement boundary specified | R12, R23 |
| 13 | Agent liability ceilings and provider exposure limits | R13, R14 |
| 14 | Distributable output, expected versus contracted output, write-downs | R15, R18 |
| 15 | CT procurement source for projects listed as explicit options | R16 |
| 16 | IT issuance quantity and allocation rules | R17 |
| 17 | Seven ledgers; the **no-double-counting rule for physical output** | R19 |
| 18 | Transitions with postings; parameters with units; experiments in a ten-field registration form | R20–R22 |
| 19 | Pilot agent registered under an internal principal | R24 |
| 20 | Four implementation-status levels for the built system | R25 (part) |
| 21 | Correction of the test-city finding (§4.3) | — |

---

# 1. Objectives (unchanged)

The objective hierarchy of v0.0.2 is unchanged:

1. **Monetary and financial isolation**, with strict ring separation;
2. **Crisis resilience** of every ring;
3. **Long-term productive development** through investment and R&D.

**Design principle added by the review and adopted:** *economic separation is based on different monetary functions and risks, not on the identity of the participant.* A new ring is justified only if it solves a problem that restricted accounts within an existing ring cannot.

---

# 2. Corrected findings

## 2.1 FINDING — full backing by idle electrical storage is economically infeasible under the reference assumptions

v0.0.2's sizing case (10,000 people, €1,500 per person per month, money stock one month of spending, 1 CT = 1 kWh at €0.15, battery capacity €200 per kWh) gives a capital cost of €20 billion — 111 years of the economy's annual spending. The arithmetic is confirmed by the review and reproduced exactly by `sizing.py`.

The full lifecycle comparison (§3.1) shows the result depends strongly on the reserve class:

- electrical storage (batteries, pumped hydro) costs more per year than the economy spends or comparable to it;
- hydrogen in salt caverns is borderline and site-dependent;
- fuel inventories (a commodity reserve) and a targeted crisis buffer for essential load are affordable under the assumptions.

**The finding is limited to the stated assumptions.** It does not prove that every reserve configuration is impossible. Reserve selection must use full system cost: energy content, recoverable electricity, round-trip efficiency, discharge power, life, replacement, maintenance, geography and delivery infrastructure — never the storage vessel cost alone.

## 2.2 FINDING — whether energy-delivery issuance can carry the economy depends on velocity

Money stock and transaction volume are different quantities. With

```
M_required = (P · Y) / V_target                                           (E-082)
```

where `P · Y` is nominal transaction value per period and `V_target` the velocity per period, the question is not "how much smaller is delivery-issued money than one month of spending" but **"what velocity would delivery-issued money need, and is that velocity plausible for the participants?"**

Delivery-issued CT outstanding is about one settlement cycle of internal electricity use at par. Its capacity to carry transactions is:

```
Coverage = s · c · k · V                                                  (E-083)

  s : energy (electricity) share of spending
  c : settlement cycle, in months
  k : circulating share (CT not locked in escrow, credit reserves, programme or fund accounts)
  V : velocity per month
```

Coverage ≥ 1 means delivery issuance alone is sufficient. First-pass results are in §3.2. In summary: in a human economy (s ≈ 2–5 %) delivery issuance alone needs velocities of about 20–60 per month, which are implausible for people; in an agent-dominated scenario (s ≈ 25–40 %) about 3–7 per month, which machine-to-machine payments may reach. **Credit lines are needed only for the gap, and the gap is scenario-dependent.** The v0.0.3 statement that delivery issuance is "about 25 times too little" is withdrawn: it implicitly assumed a velocity of 1 per month.

## 2.3 FINDING (with assumptions) — the three energy links

A money can be tied to energy by its **unit** (prices in kWh), its **quantity** (issuance bound to an amount of energy) and **redemption** (tokens turned into energy at par).

**Assumptions:** money demand follows total transaction value; energy is a minority share of transaction value; velocity is bounded by participants' behaviour; a full stored reserve is costed as in §3.1.

**Under these assumptions,** keeping all three links at full strength produces either too little money (if quantity follows the energy flow and velocity is bounded) or an unaffordable reserve (if quantity follows a stored stock). Each candidate therefore states which links it keeps (§5.3). If an assumption changes — for instance, energy becomes most of transaction value (scenario §4.4) — the conclusion must be re-tested.

## 2.4 What survives from v0.0.2 unchanged

All accounting principles of v0.0.2 and model v0.2.0: three primary ledgers, atomic transitions, zero unexplained residuals, ring separation, energy versus power coverage, crisis states, visible impairment, role separation for attestation, issuance separate from distribution, pre-registered experiments, and the simulator roadmap.

---

# 3. First experimental results (first pass, deterministic sizing)

Source: `averato_rings/sizing/sizing.py`, inputs in `assumptions.json` (each labelled with its basis). **Results hold only under these assumptions.**

## 3.1 E-15 — annual lifecycle cost of a full reserve

Full reserve for one month of spending (1 CT = 1 kWh at €0.15). Annual cost = capital recovery (4 %/year over asset life) + operation + standing losses + carrying cost of the energy held + conversion/delivery power. Results are independent of population because every term scales with it.

| Reserve class | Storage cost point (€/kWh) | Annual cost / annual spending | Annual cost per person |
|---|---|---|---|
| Battery | 100 | ≈ 650 % | ≈ €117,000 |
| Battery | 200 | ≈ 1,300 % | ≈ €234,000 |
| Battery | 380 (≈ Berkeley Lab 2025 installed sample, cited in the review) | ≈ 2,500 % | ≈ €445,000 |
| Pumped hydro | 20 / 60 / 100 | ≈ 72 % / 214 % / 356 % | ≈ €13,000 / €38,000 / €64,000 |
| Hydrogen, salt cavern | 0.5 / 1 / 2.5 (upper ≈ 2025 study cited in the review) | ≈ 6 % / 10 % / 23 % | ≈ €1,100 / €1,900 / €4,200 |
| Fuel inventory | 0.01 / 0.03 / 0.05 | ≈ 0.8 % / 1.1 % / 1.3 % | ≈ €150 / €190 / €230 |

Sensitivity to the money stock (mid cost points), annual cost / annual spending:

| Reserve class | 0.5 month | 1 month | 2 months |
|---|---|---|---|
| Battery | ≈ 650 % | ≈ 1,300 % | ≈ 2,600 % |
| Pumped hydro | ≈ 107 % | ≈ 214 % | ≈ 428 % |
| Hydrogen, salt cavern | ≈ 5.6 % | ≈ 10.3 % | ≈ 19.7 % |
| Fuel inventory | ≈ 0.7 % | ≈ 1.1 % | ≈ 1.8 % |

Crisis buffer for essential load only (battery, €200/kWh):

| Essential share of load | Duration | Energy per person | Annual cost / annual spending |
|---|---|---|---|
| 10 % | 72 h | ≈ 4 kWh | ≈ 0.5 % |
| 10 % | 168 h | ≈ 10 kWh | ≈ 1.3 % |
| 20 % | 72 h | ≈ 8 kWh | ≈ 1.1 % |
| 20 % | 168 h | ≈ 19 kWh | ≈ 2.5 % |

**Simplifications to remove in the next pass:** battery and pumped-hydro power equipment is included in their energy cost; hydrogen electrolysis is folded into a per-kW conversion cost; replacement within life is in the capital recovery; no geographic or delivery-network cost.

## 3.2 E-16 — can delivery-issued CT carry the transactions?

Coverage (E-083) for a monthly cycle and 80 % of CT circulating:

| Scenario (energy share of spending) | V = 1 | V = 2 | V = 4 | V = 8 | V = 15 (per month) |
|---|---|---|---|---|---|
| Human economy, low (2 %) | 2 % | 3 % | 6 % | 13 % | 24 % |
| Human economy, mid (4 %) | 3 % | 6 % | 13 % | 26 % | 48 % |
| Human economy, high (5 %) | 4 % | 8 % | 16 % | 32 % | 60 % |
| Mixed (10 %) | 8 % | 16 % | 32 % | 64 % | 120 % |
| Agent-heavy (25 %) | 20 % | 40 % | 80 % | 160 % | 300 % |
| Agent-dominated (40 %) | 32 % | 64 % | 128 % | 256 % | 480 % |

Velocity required for delivery issuance alone (V = 1 / (s · c · k)):

| Scenario | 1-month cycle, 100 % circulating | 1 month, 80 % | 1 month, 60 % | half-month, 80 % |
|---|---|---|---|---|
| Human, 2 % | 50 | 62.5 | 83 | 125 |
| Human, 4 % | 25 | 31 | 42 | 62.5 |
| Human, 5 % | 20 | 25 | 33 | 50 |
| Mixed, 10 % | 10 | 12.5 | 17 | 25 |
| Agent-heavy, 25 % | 4 | 5 | 6.7 | 10 |
| Agent-dominated, 40 % | 2.5 | 3.1 | 4.2 | 6.2 |

**Interpretation, limited to this pass:** whether participants actually spend at these velocities is a behavioural question for the agent-based model (money demand, precautionary balances, settlement timing, concentration of holdings). E-16 is therefore re-registered (§15) to **test** whether delivery issuance plus realistic velocity suffices, rather than assume that credit lines are needed.

---

# 4. What is already built — status and corrections

## 4.1 Implementation status levels

| Level | Meaning |
|---|---|
| **Implemented** | Software or contract exists |
| **Tested** | Behaviour demonstrated in a controlled environment |
| **Operating** | Running in an internal environment |
| **Production-validated** | Tested under real economic usage and operational conditions |

## 4.2 Inventory (as of 11 December 2026)

| Component | What it does | Status |
|---|---|---|
| Averato Chain (æternity Hyperchain, our fork v7.3.0-averato.1) | Proof of stake, 3 validators, 3 s blocks, private parent chain | Operating — **all validators on one machine**, so a functioning configuration, not yet distributed fault tolerance |
| AverToken (AVER), 1 AVER = 1 kWh | Transfers only between registered accounts; spending limits | Operating; live supply 0 |
| EnergyMint | AVER from matched, meter-signed hourly readings; debt per cycle; settlement destroys AVER | Tested — **with simulated meters only**; no independent verification of physical delivery yet |
| AverEscrow, MarketEscrow | Sell-back to a producer; marketplace with no administrator | Operating (AverEscrow), Tested (MarketEscrow, test city) |
| Averato Ledger | Accounts, operations, journal, reconciliation, exchange, payment requests, refunds, agents with own keys | Operating |
| AveriToken (AVERi), 1 AVERi = 1,000,000 kWh at the euro price | Investment token bought for euros, retired when shares are entered | Implemented and tested; not deployed live |
| Metering service, producer dashboard | Signed hourly readings; creation, sales, programmes, payouts, market price | Tested (test city, simulated meters) |
| Messenger and wallet | P2P, post-quantum; AVER wallet; marketplace; agents through their owner's phone | Operating (market on test city) |
| Vending (AVER) | QR payment request, signed paid command, refunds | Tested (bench) |
| Investment Platform | Projects, investor checks, payouts, book of partners | Implemented (demo mode) |

None of the above is production-validated.

## 4.3 Corrected test-city finding

Between 6 and 10 December 2026 the test city's simulated consumers could not settle their energy debt, and no new AVER was created. **Three causes:**

1. a Ledger update allowing the producer to confirm that euros arrived was committed on 5 December but not deployed to the test city until 10 December (an operational error);
2. the producer's sales account had run empty;
3. 6 of 55.38 AVER given to a prize programme were never spent, so the consumers could not buy enough to settle in full.

Cause 3 is the structural observation and is kept as experiment E-21. Following the review, it is **not** concluded that programmes must pay out within the cycle; liquidity, timing, grace periods, dormant balances and credit availability are tested instead (§15).

## 4.4 Conflicts between the built system and the specifications

| # | Built | Specification | Status |
|---|---|---|---|
| 1 | AVER from energy produced and used | v0.0.2: backing must be stored deliverable energy | Compared in M-A versus M-B/M-C |
| 2 | Citizens buy AVER for euros; investors buy AVERi for euros | Model v0.2.0: the Gate cannot convert fiat into tokens | §11: currency conversion prohibited in all candidates; project capital handled separately |
| 3 | 1 AVERi = 1,000,000 kWh | 1 IT = 1 MWh | OPEN; must be resolved before any new IT is issued |
| 4 | New AVER goes to the producer | Issuance separate from distribution | OPEN; model v0.2.0 E-04 |
| 5 | AVERi retired when shares are entered | Commitment, procurement and inputs tracked separately | §10 |

---

# 5. Architecture comparison: M-A, M-B, M-C

## 5.1 The three models

| Model | Consumer Ring | Agents | Investment Ring |
|---|---|---|---|
| **M-A** | Original CT architecture (v0.0.2 reserve regimes; RC-1/2/3 of model v0.2.0) | Restricted CT agent accounts (§8.2) | Original IT model |
| **M-B** | Energy-denominated mutual credit (§7) | Restricted CT agent accounts (§8.2) | Capacity-share IT series (§10) |
| **M-C** | Energy-denominated mutual credit (§7) | Separate Agent Ring with AT (§9) | Capacity-share IT series (§10) |

Monetary comparators retained alongside: **Candidate A** (commodity reserve: fuel or hydrogen inventory with a battery buffer) and **Candidate C** (managed currency with an energy unit). Model v0.2.0's R1–R4 regimes and RC-1/2/3 remain the accounting baseline.

## 5.2 What the comparison measures

Monetary complexity; ring isolation; agent transaction security; liquidity; operational complexity; crisis contagion (agent failure reaching people's payments); administrative overhead; reserve and credit-loss cost; investment capacity. **The objective is not to show that three rings beat two, but to find which architecture produces the strongest economy.**

## 5.3 Energy links kept by each model (§2.3)

| Model / candidate | Unit | Quantity | Redemption |
|---|---|---|---|
| M-A (full reserve regimes) | kWh | Bound to stored reserve | Per regime (R1–R4) |
| M-B, M-C Consumer Ring | kWh | Delivery issuance plus credit | End-use acceptance at par (§7.3) |
| M-C Agent Ring | kWh | Per agent-payment architecture (§9.4) | Accepted by providers at the resource schedule |
| Capacity-share IT | Output of a named asset | Bound to the asset's distributable output | In kind, as produced |
| Candidate A | kWh | Bound to commodity inventory | Full redemption |
| Candidate C | kWh | Policy-set | None (price target) |

## 5.4 Stored energy

In M-B and M-C stored energy is a **crisis buffer** for essential load, sized by shortfall and duration (E-15: ≈ 0.5–2.5 % of annual spending under the assumptions). Its energy and power requirements are separate parameters (§14).

---

# 6. Monetary accounting (corrected)

## 6.1 Total and circulating money

For the Consumer Ring in M-B and M-C, assuming every CT is issued against one of two kinds of debt:

```
M_CT,total       = D_delivery + D_credit                                  (E-084)
M_CT,circulating = M_CT,total − B_locked − B_escrow                       (E-085)
```

- `D_delivery`: outstanding delivery debts (energy used, not yet settled);
- `D_credit`: outstanding drawn credit;
- `B_locked`: CT in restricted accounts not available for ordinary transactions (default fund, programme reserves, credit reserves);
- `B_escrow`: CT held in escrow.

Each account belongs to exactly one of: circulating, locked, escrow. No account is counted twice. **Money held in the default fund remains part of total money** (correction of v0.0.3 E-084, review R09).

## 6.2 Velocity

```
V_CT,t = Transactions_CT,t / mean(M_CT,circulating over t)               (E-086)
```

measured separately for: goods and services; energy settlement; credit repayment; agent payments (in M-A/M-B, agent CT accounts are a separate transaction class).

## 6.3 Double-entry rule

Every transition posts balanced entries. Mint and burn post against the issuer counterpart account of the relevant ring; debt creation and extinction post against the claims ledger (§12). A one-sided entry is invalid.

---

# 7. CANDIDATE — Consumer Ring as energy-denominated mutual credit (M-B, M-C)

## 7.1 Issuance

1. **Delivery issuance:** when a licensed producer's metered output is used by a metered consumer inside the city in the same hour, CT is minted to the producer and the consumer incurs an equal delivery debt, due at the end of the settlement cycle.
2. **Credit-line issuance:** a member draws CT against an approved kWh-denominated credit line and incurs an equal credit debt, repayable within its term.

Both are extinguished, and the CT burned, when the debt is settled.

## 7.2 Postings

| Operation | Monetary ledger (CT) | Claims ledger |
|---|---|---|
| Delivery issuance of x | Producer +x; issuer counterpart −x (mint) | Consumer owes x to the ring (delivery debt) |
| Credit draw of x | Member +x; issuer counterpart −x (mint) | Member owes x to the ring (credit debt) |
| Settlement of debt x | Debtor −x; issuer counterpart +x (burn) | Debt −x |
| Default-fund contribution on a settlement of x (Option F1, reference) | Debtor −f·x; fund +f·x (transfer, not burned) | — |
| Write-off of an unrecoverable debt y | Fund −y; issuer counterpart +y (burn) | Debt −y; loss recorded |

**Default-fund options to compare** (review §5.2):

| Option | Mechanism | Effect |
|---|---|---|
| **F1 (reference)** | Debtor pays the debt in full (burned) plus a separate contribution f·x transferred to the fund | Debt fully extinguished; fund holds locked CT; total money unchanged by the contribution |
| F2 | Creditor's receipt is reduced: f·x of the producer's delivery issuance goes to the fund | Cost borne by producers/creditors |
| F3 | Contribution created as a separate fee debt | Adds a liability; more complex |

A write-off burns fund CT equal to the debt so that `M_CT,total = D_delivery + D_credit` keeps holding. If the fund is insufficient, the ring enters STRESS and the residual bad debt is recorded and published as outstanding (`D_bad`), never hidden.

## 7.3 Value anchor — precise statement

Every licensed producer accepts CT for electricity at par (1 CT per kWh) for actual use at the holder's own meter.

**End-use-only par acceptance removes the conventional withdrawal mechanism against a redeemable energy stock, but does not eliminate payment, credit or physical-delivery crises** — for example producer delivery failure, simultaneous producer failures, loss of acceptance, electricity scarcity, accumulated unsettled debts or simultaneous credit withdrawal (correction of v0.0.3 §6.2, review R08).

## 7.4 Credit-risk model (new)

| Element | Definition |
|---|---|
| Creditor | The Consumer Ring as a whole (the issuer counterpart); losses fall on the default fund, then are published as bad debt |
| Credit approval | A rule-based credit authority applying published criteria; discretionary changes logged (v0.0.2 §5.8 roles) |
| Credit limit | `L_i = min(L_max, α · Turnover_i,trailing, β · History_i)`; new members start at `L_new` |
| Exposure | `E_i = D_delivery,i + D_credit,i` |
| Concentration | `E_i ≤ credit_max_share · Σ E` |
| Aggregate credit | `Σ D_credit ≤ credit_aggregate_max` (or a rule from E-16) |
| Expected loss | `EL = Σ PD_i · LGD_i · E_i`; recovery rate `RR = 1 − LGD` |
| Crisis | Credit limits may be reduced only by a published rule, never retroactively below drawn balances |
| Agents and firms | A principal's credit exposure includes its agents' CT obligations (§8.2) |

Open: who sits on the credit authority; whether consumers' limits rise automatically; treatment on firm failure (OPEN Q7–Q9, §17).

## 7.5 Settlement cycle and liquidity

- Settlement cycles are configurations (`cycle_CT`: daily, weekly, monthly).
- Grace period `grace_CT` before blocking.
- Liquidity mechanisms to test (instead of mandatory programme payout): grace periods; short credit to cover settlement timing; settlement staggering; buying from any producer (implemented on the test city).

---

# 8. Agents in the Consumer Ring (M-A, M-B)

## 8.1 Principle

An economy can be agent-based without a separate monetary ring for agents. In M-A and M-B agents act for people and firms **in CT**, through restricted accounts with their own permissions, budgets and limits.

## 8.2 Restricted CT agent accounts

| Property | Rule |
|---|---|
| Ownership | Each agent account belongs to exactly one principal |
| Limits | Per payment, per day, per period, signed by the principal (implemented for AVER agents) |
| Aggregate ceiling | `Σ_agents of principal spending ≤ L_principal,agents` |
| Liability ceiling | A principal's total obligation arising from its agents is capped (`L_principal,liability`) |
| Spending-speed breaker | Rolling-window limit (`velocity_agent_max` per window); the agent is frozen until the principal confirms |
| Provider exposure | A provider's unpaid exposure to one principal is capped (`L_provider,exposure`) |
| Transaction class | Agent payments are recorded as a separate class for velocity and contagion measurement |
| Resource quotas | Compute/inference consumption quotas independent of payment counts |

---

# 9. CANDIDATE (experimental) — Agent Ring with AT (M-C only)

## 9.1 Status

AT is an **experimental architecture**, compared against restricted CT agent accounts (§8). It is adopted only if M-C demonstrates a benefit that M-B cannot provide.

## 9.2 Motivation

Machine-speed transactions, runaway agents, spam, contagion. These are addressed in M-B by §8.2; M-C tests whether a separate unit adds protection or only complexity.

## 9.3 Definition

- **Unit:** 1 AT = 1 kWh-equivalent.
- **Holders:** agent accounts bound to a principal; provider settlement accounts. No person or firm holds AT. No external participant holds AT.

## 9.4 Agent-payment architectures (review R11) — to compare

The v0.0.3 design (mint AT to the provider at delivery, burn AT at the principal's settlement) fails when AT has circulated: the provider may no longer hold it. Three architectures are defined; **AT-3 and a simplified AT-2 are simulated first.**

| ID | Architecture | Postings | Trade-off |
|---|---|---|---|
| AT-1 | **Locked issuance** | Delivery: AT minted to a restricted account tied to the principal's debt; released to the provider only when the principal settles in CT, then circulates | Settlement always reconciles; restricts circulation |
| AT-2 | **Central clearing** | AT circulates freely; a clearing account nets outstanding principal debts against AT holdings each cycle; residual AT is burned against settled debts | Full circulation; needs a clearinghouse and claims model |
| AT-3 | **Prefunded agent accounts** | Principal transfers a working budget to the agent via the bridge (CT burned, AT minted, 1:1, within limits); the agent spends existing AT; no AT is created by delivery; unspent AT returns to the principal's CT (AT burned, CT minted) at closure | Simplest accounting; no delivery issuance; the bridge carries all flows |

## 9.5 The CT–AT bridge (all architectures)

The bridge is a direct connection between rings and is reported as a **P2-type restricted bridge**, never as strict separation. Required controls:

- hard principal liability ceiling and aggregate limit across the principal's agents;
- per-agent limits and rolling spending-speed breakers;
- provider exposure limits;
- rules for unpaid resource debt (provider loss after bond, then published);
- **an AT crisis may never automatically consume a principal's CT beyond the liability ceiling**;
- bridge flows have their own crisis experiments (E-18).

## 9.6 Resource units and the price schedule

**Resource units are defined by technical characteristics and service level, not by a count alone.**

| Resource | Unit definition (minimum fields) |
|---|---|
| Electricity | kWh at a meter boundary, time window |
| Compute | GPU-hour: chip model, memory, interconnect, minimum availability |
| Inference | 1 million tokens: model and version, input/output split, context length, batch/concurrency class, latency class, hardware |
| Storage | GB-month: durability and access class |
| Bandwidth | GB: route class |

**Measurement boundary** (for `e_r`): whole node (GPU, CPU, memory, networking, local storage) plus the attributable share of facility energy (cooling, idle infrastructure) by a declared allocation rule.

**Price formula (to be completed before implementation):**

```
p_r = e_r · (1 + w_r)                                                     (E-087)
w_r = (HardwareCost_r / Life_r / Units_r,per_year) / (e_r · v_kWh)        (E-088)
p_r ≤ (1 + m_cap) · e_r · (1 + w_r^ref)                                   (E-089)
```

with `HardwareCost_r` including servers, memory, networking, storage and facility infrastructure; `Units_r,per_year` the expected delivered units at declared utilisation. The schedule records **energy consumed** and **useful output delivered** separately: one kWh produces very different useful work across hardware, models and workloads.

## 9.7 State channels

æternity state channels reduce on-chain activity but do not by themselves stop spam or runaway use. Required: channel limits, opening collateral, rate limits, resource quotas, dispute handling, timeouts and provider protection. The simulator models resource consumption and financial exposure independently of transaction counts.

---

# 10. CANDIDATE — Investment Ring as asset-specific capacity shares (M-B, M-C)

## 10.1 Asset-specific series

IT is issued in **series per asset**, for example `IT-SOLAR-001`, `IT-WIND-002`, `IT-STORAGE-001`, `IT-DATACENTRE-001`. One Investment Ring; series are **not interchangeable**. Each series has its own output contract.

## 10.2 The output contract (minimum fields)

Ownership; asset and location; output type and unit (MWh at a meter boundary and time window, or a defined compute service); total expected lifetime output; net distributable output; IT quantity; investor allocation; delivery period and location; operating costs; failure and shortfall rules; investor loss allocation.

## 10.3 Distributable output

```
O_distributable = O_gross − O_own_use − O_losses − O_operating_obligations − O_prior_claims     (E-090)
```

Only output contractually allocated to IT holders fulfils their claims. **Expected output differs from contracted output:** IT is issued against a declared quantile of the distributable output forecast (`it_issue_quantile`, e.g. P90), not against the mean.

## 10.4 Issuance and allocation

```
IT_series,max = Q_quantile(O_distributable,lifetime) / IT_unit             (E-091)
IT_k = IT_series,issued · Contribution_k / Σ Contribution                  (E-092)
```

The relationship between a contribution and IT is a **project capital subscription** (§11.2), not currency conversion. The issuance price per IT is set per series in the output contract (OPEN: rule).

## 10.5 Payout and fulfilment

- Energy series: electricity credited at the holder's own meter, pro rata of distributable output delivered.
- Compute series: a defined compute service credited to the holder's agents (in M-C as AT-priced service; in M-B as a CT-account service credit).
- A unit is fulfilled when its share of output has been delivered; fulfilled units are burned.
- Write-down: when output is permanently below the contracted quantile, by a defined contractual procedure (trigger, independent attestation, notice, pro-rata loss allocation). OPEN: legal form.

## 10.6 CT for local procurement — options (review R16)

A project needs CT for local labour and materials; IT must never generate CT purchasing power. Options to compare:

| ID | Source |
|---|---|
| P1a | CT contributed by project sponsors |
| P1b | A CT credit line to the project company (M-B/M-C credit model, §7.4) |
| P1c | CT allocated by an existing company |
| P3 | Separate co-financing: CT holders subscribe CT independently and receive their own defined rights |

OPEN until simulated.

---

# 11. The Gate

## 11.1 One Gate, several authorised transaction classes

The Gate is an **accounting boundary**, not a group of producers. Every external flow is recorded.

| Class | Measurement | Token effect |
|---|---|---|
| Energy exports | kWh and euros | None |
| Energy imports | kWh and euros | None |
| Equipment imports | Units and euros | None |
| Fuel imports | Physical quantity and euros | None |
| External services | Services and euros | None |
| Project capital subscription | Euros contributed; rights granted (§11.2) | IT series issued under §10.4 |
| Electricity paid in euros by a resident | kWh and euros | None — the consumption is settled in euros, no CT is created |

## 11.2 Three concepts kept separate (review R07)

| Activity | Meaning | Status |
|---|---|---|
| **Currency conversion** | Euros exchanged for CT, AT or IT as monetary units, or the reverse | **Prohibited** in all candidates (removal of today's AVER purchase and sell-back) |
| **Project capital subscription** | Euros invested in a named productive asset | Permitted under a defined investment framework |
| **Capacity-share issuance** | Contractual rights to a defined portion of an asset's future output | Permitted per §10 |

**OPEN:** who legally qualifies as an internal investor (residents, registered companies, external investors through a registered vehicle). Without this definition, the Gate rules and the investment mechanism conflict.

## 11.3 Internal supply and external prices

External prices still reach the city: if the external electricity price rises from €0.15 to €0.30 per kWh, producers have an incentive to export rather than supply internally. The design must define internal supply obligations or incentives (`internal_supply_obligation`) and measure pass-through.

## 11.4 Isolation metrics (in addition to model v0.2.0 §9.7)

```
ExternalExposure        = ExternalCosts / TotalOperatingCosts                       (E-093)
ImportDependency        = CriticalImportedInputs / TotalCriticalInputs              (E-094)
EnergyPricePassThrough  = %ΔP_internal_energy / %ΔP_external_energy                 (E-095)
```

Also: external investment exposure, external equipment dependency, currency exposure, external supplier concentration, export dependence, indirect energy-price arbitrage.

---

# 12. Ledgers, claims and the physical-output rule

## 12.1 Ledgers

| Ledger | Records |
|---|---|
| CT monetary ledger | CT issuance, destruction, ownership; circulating / locked / escrow classification |
| CT credit ledger | Credit limits, drawn balances, repayments, defaults, write-offs |
| AT monetary ledger (M-C) | AT issuance, transfers, destruction |
| AT debt ledger (M-C) | Principal obligations from agent resource consumption (per AT architecture) |
| IT claims ledger | Series, output rights, fulfilment, write-downs |
| External capital ledger | Euro contributions, imported capital, rights granted |
| Physical delivery ledger | Energy, compute and other resource deliveries, with disposition |

Every outstanding liability has an identified creditor, debtor, amount, settlement condition and loss-allocation rule.

## 12.2 No double counting of physical output (new invariant)

For every metered delivery, the simulator records its economic disposition. The same metered energy cannot independently support CT creation, AT creation, IT fulfilment, a reserve deposit and an export.

```
Σ_d Portion_d(delivery) = VerifiedQuantity(delivery),  each portion with exactly one disposition   (E-096)
```

## 12.3 Further invariants

- `M_CT,total = D_delivery + D_credit` at every close (M-B, M-C);
- every account in exactly one of circulating / locked / escrow;
- AT reconciles to its architecture's debt rule (AT-1: AT locked ≤ unsettled debt; AT-2: cleared each cycle; AT-3: AT = prefunded budgets outstanding);
- IT issued per series ≤ E-091 limit;
- no euro amount appears in any token ledger;
- the bridge never exceeds its limits and never pays a third party.

---

# 13. Transitions (revised)

Status: **draft** — no transition has implementation status until its postings are complete and reviewed. Numbering continues from model v0.2.0 (TR-027).

| ID | Name | Preconditions | Postings | Still to define |
|---|---|---|---|---|
| TR-028 | MeterDelivery | Meters registered; hour complete; signatures valid; reading not yet used | Physical delivery ledger: verified quantity with disposition | Attestor role |
| TR-029 | MintCTOnDelivery | TR-028 disposition = CT; consumer not blocked; **reading id not previously minted** | CT: producer +x, issuer −x; claims: consumer delivery debt +x | — |
| TR-030 | SettleDeliveryDebt | Balance ≥ x (+ f·x under F1) | CT: debtor −x, issuer +x (burn); debtor −f·x, fund +f·x; claims: debt −x | Option F2/F3 |
| TR-031 | OpenCreditLine | Member verified; turnover evidence; within aggregate | Credit ledger: limit set | Credit-authority roles |
| TR-032 | DrawCredit | Drawn + x ≤ limit; member not blocked | CT: member +x, issuer −x; credit: debt +x | — |
| TR-033 | RepayCredit | Balance ≥ x | CT: member −x, issuer +x; credit: debt −x | — |
| TR-034 | DefaultWriteOff | Debt overdue > `default_after`; recovery exhausted | CT: fund −y, issuer +y (burn); credit: debt −y; loss record. If fund < y: ring STRESS; residual to `D_bad` | Recovery procedure |
| TR-035 | RedeemCTForElectricity | Metered end use at holder's meter | CT: holder −x, issuer +x; physical: disposition | Producer settlement of redeemed kWh |
| TR-036 | RegisterAgent | Principal verified; limits and liability ceiling signed | Agent account bound | — |
| TR-037 | AgentPaymentCT (M-A/M-B) | Within agent and principal limits; breaker clear | CT: agent −x, payee +x | — |
| TR-038 | BridgeFundAgent (M-C, AT-3) | Within bridge limits | CT: principal −x, CT issuer +x; AT: agent +x, AT issuer −x | AT-1/AT-2 variants |
| TR-039 | TransferAT (M-C) | Within limits; not frozen | AT: payer −x, payee +x | — |
| TR-040 | BridgeReturnAgent (M-C, AT-3) | Agent closure or budget return | AT: agent −x, AT issuer +x; CT: principal +x, CT issuer −x | — |
| TR-041 | ClearATCycle (M-C, AT-2) | Cycle end | Net AT holdings against principal debts; burn residual | Full clearing rules |
| TR-042 | OpenStateChannel / CloseStateChannel | Collateral posted; limits | Lock / net-settle | Unilateral close, evidence, timeouts |
| TR-043 | FreezeAgent | Rolling-window breaker triggered | State only | Window definitions |
| TR-044 | SlashProviderBond | Proven over-reporting; appeal window passed | Bond to affected principals | Proof and appeal rules |
| TR-045 | PublishResourceSchedule | Meter evidence; resource-class registry; within `m_cap` | Schedule version | Allocation rule for shared overhead |
| TR-046 | SubscribeProjectCapital | Investor eligible (OPEN); euros received (external capital ledger) | External capital ledger: contribution; rights pending | Eligibility |
| TR-047 | IssueCapacityShares | Output contract attested; ≤ E-091 | IT series: holders +q, series issuer −q | Issuance price rule |
| TR-048 | DeliverShareOutput | Output metered; disposition = IT | Physical: disposition; IT claims: fulfilment pro rata | Priority vs prior claims |
| TR-049 | FulfilShares | Share's output delivered | IT: burn fulfilled units | — |
| TR-050 | WriteDownShares | Contractual trigger; independent attestation; notice | IT: burn written-down units; loss record | Legal procedure |
| TR-051 | GateRecord | Any external flow | External ledgers only; no token posting | Classes per §11.1 |

---

# 14. Parameters (revised)

| ID | Symbol | Meaning | Unit | Status |
|---|---|---|---|---|
| P-083 | `cycle_CT` | Settlement cycle (configuration) | days | Configurations: 1, 7, 30 |
| P-084 | `grace_CT` | Grace before blocking | days | OPEN |
| P-085 | `f_default` | Default-fund contribution (Option F1) | share of settled debt | TBD/calibrate |
| P-086 | `credit_rule` | Credit sizing rule: (a) `α·Turnover`, (b) target velocity `V*`, (c) target price index | rule + parameters | E-16 |
| P-087 | `L_new`, `L_max` | Starting and maximum credit limit | CT | TBD |
| P-088 | `credit_max_share` | Concentration limit | share of total exposure | TBD |
| P-089 | `credit_aggregate_max` | Aggregate credit ceiling | CT | TBD / rule |
| P-090 | `default_after` | Overdue period before write-off | days | TBD |
| P-091 | `PD`, `LGD`, `RR` | Credit-risk inputs by member class | probability / share | Calibrate |
| P-092 | `L_principal,agents` | Aggregate agent spending per principal | CT (or AT) per period | TBD |
| P-093 | `L_principal,liability` | Principal liability ceiling from agents | CT | TBD |
| P-094 | `velocity_agent_max` | Spending-speed breaker | amount per rolling window (window configurable) | TBD |
| P-095 | `L_provider,exposure` | Provider exposure per principal | CT/AT | TBD |
| P-096 | `bridge_max_principal`, `bridge_max_system` | Bridge limits (M-C) | AT per period | TBD |
| P-097 | `cap_agent_balance` | Agent working balance cap | CT/AT (absolute) | TBD |
| P-098 | `e_r` | Measured energy per resource unit | kWh per unit (resource-class registry) | Measured (§16) |
| P-099 | `w_r^ref` | Reference wear factor per class | dimensionless (E-088) | Calculated |
| P-100 | `m_cap` | Provider margin cap | dimensionless | TBD |
| P-101 | `IT_unit` | Output per IT, per series | MWh or service units | OPEN: resolve before any issuance |
| P-102 | `it_issue_quantile` | Forecast quantile for IT issuance | quantile (e.g. P90) | TBD |
| P-103 | `buffer_energy`, `buffer_power` | Crisis buffer | kWh; kW (separate) | Derived from E-15 |
| P-104 | `internal_supply_obligation` | Share of output committed to internal supply | share | OPEN |
| P-105 | `ai_economic_activity_share` | Share of economic value produced by AI activity | share | Scenario |
| P-106 | `compute_energy_intensity` | Energy per unit of useful compute output | kWh per unit | Scenario / measured |
| P-107 | `ai_agent_transaction_share` | Share of transactions executed by agents | share | Scenario |
| P-108 | `velocity_per_month`, `circulating_share` | E-16 sweep | per month; share | Swept |

---

# 15. Experiments (re-registered)

## 15.1 Registration form (required for every experiment)

1. numerical hypothesis; 2. reference configuration; 3. changed parameters; 4. held-constant parameters; 5. required initial state; 6. metrics; 7. acceptance threshold; 8. falsification threshold; 9. replications (if stochastic); 10. expected failure modes. Thresholds marked TBD must be fixed before the final validation run.

## 15.2 Experiments

| ID | Hypothesis (numerical form) | Configurations | Metrics | Acceptance / falsification | Status |
|---|---|---|---|---|---|
| E-15 | Annual full-reserve cost ≤ `X%` of annual spending for class c | Reserve classes × cost points × money stock | Annual lifecycle cost / spending; per person | Accept class c if ≤ X % (TBD); first pass: battery ≈ 650–2,500 %, pumped hydro ≈ 70–360 %, hydrogen ≈ 6–23 %, fuel ≈ 1 %, buffer ≈ 0.5–2.5 % | First pass done (§3.1) |
| E-16 | Delivery-issued CT supports ≥ 100 % of transactions at participant velocity `V_obs` | Energy-share scenarios × cycle × circulating share × behavioural money demand | Coverage (E-083); V_obs; price index; queue of unsettled debts | Falsified if coverage < 100 % at V_obs in scenario s; then credit gap measured | First pass done (§3.2); behavioural run next |
| E-17 | Agent purchasing power in energy terms stays within ±Y % per year as compute gets cheaper | M-B vs M-C; `e_r` decline | Useful work per CT/AT; provider margins | Y TBD | Registered |
| E-18 | Agent failure causes CT settlement interruption ≤ Z minutes and principal loss ≤ liability ceiling | M-A, M-B, M-C; runaway agent; compromised agent; provider failure | Interruption (minutes); losses; contagion | Z TBD | Registered |
| E-19 | Capacity shares fund ≥ N viable projects at equal risk versus energy-backed IT, with zero immobilised reserve | IT designs; procurement options P1a/b/c, P3 | Projects funded; investor loss distribution; reserve immobilised | N TBD | Registered |
| E-20 | Prohibiting currency conversion raises isolation (E-093–E-095) without liquidity shortfall > W % | Gate variants | Isolation vector; CT liquidity | W TBD | Registered |
| E-21 | With a grace period and liquidity mechanisms, settlement completes ≥ Q % on time when Δ % of money is dormant | Grace, staggering, short credit, dormant balances | Blocked members; lost issuance; time to settle | Q TBD | Registered |

---

# 16. Measurement programme on Averato's computers

Purpose: replace assumed `e_r` with measured values (P-098) and test E-087–E-089.

**Boundary:** whole node (GPU, CPU, memory, networking, local storage) plus attributable facility energy. GPU telemetry alone is insufficient; a node-level meter is required (the first node, an NVIDIA GB10 system, exposes GPU power only).

**Per node, hourly, at least four weeks:** electricity (node meter, signed); GPU power (telemetry); GPU-hours by load; tokens per model with input/output split, context length and batch class; idle draw; cooling share where measurable.

**Derived:** kWh per GPU-hour by load; kWh per million tokens per model and workload class; useful output per kWh.

**Pilot (later):** an agent **registered under an internal principal**, using an internal agent account, buys inference from a node (review R24): in M-B paying in CT from its restricted account; in M-C through the bridge (AT-3).

---

# 17. Open questions for the design review

The review proposes five decision questions; its recommendations are shown.

| # | Question | Review recommendation |
|---|---|---|
| D1 | Should the energy reserve back all CT? | No; compare mutual credit and targeted physical buffers |
| D2 | Should CT be mutual credit? | Test seriously as Candidate B (M-B, M-C) |
| D3 | Should AT be a third ring? | Keep experimental; compare against restricted CT agent accounts |
| D4 | Should IT represent productive output? | Explore asset-specific capacity shares |
| D5 | Should euros enter through project investment? | Potentially, but distinguish capital investment from monetary conversion and define the claims |

Further open questions:

1. Default-fund option F1, F2 or F3.
2. Credit-authority composition and rules; treatment of new members.
3. Agent-payment architecture: AT-1, AT-2 or AT-3 (if M-C proceeds).
4. Resource-class registry ownership and attestation.
5. IT unit per series; issuance quantile; issuance price rule.
6. CT procurement source for projects (P1a/b/c, P3).
7. Who qualifies as an internal investor.
8. Internal supply obligation for producers.
9. Grace period and liquidity mechanisms.
10. Legal classification of CT, AT, IT and capacity shares; taxation of in-kind payouts; ownership of agents' holdings (principal).

---

# 18. Roadmap (revised, dependency-ordered)

| Priority | Task | Result |
|---|---|---|
| 1 | Design review of D1–D5 | Decisions recorded as configurations |
| 2 | Monetary accounting with complete double-entry postings (WP2) | Reliable CT/AT model |
| 3 | AT architecture choice for simulation (AT-3 + simplified AT-2) | Executable Agent Ring, if pursued |
| 4 | Capacity-share issuance and output claims (WP4) | Executable Investment Ring |
| 5 | Project CT procurement source | Complete investment financing |
| 6 | Gate accounting (WP5) | External economy model |
| 7 | **Mathematical model revision** (v0.3.0): third ring optional, claims ledgers, capacity claims, external capital, TR-028–TR-051, new invariants | Consistent framework; v0.2.0 kept as the two-ring reference |
| 8 | Comparative Python prototype: M-A, M-B, M-C (+ Candidates A, C) | First comparative results |
| 9 | E-16 behavioural run, E-15 second pass | Quantitative results |
| 10 | Agent behaviour and crisis simulations (E-17, E-18, E-21) | Full experiments |

**No blockchain migration and no change to production contracts on the basis of this proposal.**

---

## Appendix A — Arithmetic

**A.1 v0.0.2 example reproduced.** CT stock = 10,000 × 1,500 / 0.15 = 100,000,000 CT; reserve 100 GWh; capital cost at €200/kWh = €20 bn; annual spending €180 m; ratio ≈ 111 years.

**A.2 Lifecycle cost (E-15).** Annual cost = CAPEX × CRF(4 %, life) + opex share × CAPEX + standing loss × reserve × €0.15 + reserve × value of stored energy × 4 % + generation power CAPEX × CRF(4 %, 25 years). Storage capacity = reserve / discharge efficiency (battery √0.88, pumped hydro √0.78, hydrogen 0.5, fuel 0.4). Power sized at city peak load (5,000 kWh per person per year, peak/average 1.8).

**A.3 Coverage (E-16).** Coverage = s · c · k · V; required velocity = 1 / (s · c · k).

**A.4 GPU energy (v0.0.3 A.3, qualified).** ≈ 20 MWh over four years for a 700 W GPU at 70 % load and 1.2 cooling ≈ €3,000; compared with the GPU price only, so **not** an estimate of energy's share of total data-centre cost (which also includes servers, memory, networking, storage, facility, maintenance, financing, utilisation and replacement). To be measured (§16).

## Appendix B — Glossary

| Term | Meaning |
|---|---|
| CT | Consumer Token, 1 kWh-equivalent |
| AT | Agent Token, 1 kWh-equivalent (experimental, M-C only) |
| IT series | Asset-specific capacity shares, e.g. IT-SOLAR-001 |
| M_total / M_circulating | All outstanding money / money available for transactions |
| Delivery issuance | Tokens created when metered energy is used, matched by the user's debt |
| Mutual credit | Money created as members' credit with matching debts, destroyed on repayment |
| Distributable output | Output available to IT holders after own use, losses, obligations and prior claims |
| Project capital subscription | Euros invested in a named asset (distinct from currency conversion) |
| Gate | The accounting boundary for all external flows |
| Principal | The person or firm that owns an agent and answers for it |

## Appendix C — Review issue register: where each issue is addressed

| ID | Issue | Addressed in | Status |
|---|---|---|---|
| R01 | Reserve conclusion too absolute | §2.1, §3.1 | Done |
| R02 | Money shortage without velocity | §2.2, §3.2, E-082/E-083 | Done (first pass) |
| R03 | Three-link assumptions | §2.3 | Done |
| R04 | AI economy assumed | §0, P-105–P-107 | Done (scenario) |
| R05 | Three rings change architecture | §5 (M-A/M-B/M-C) | Done |
| R06 | Unit equivalence | §5.3, §10.1 | Done |
| R07 | Euros vs IT contradiction | §11.2 | Done (eligibility OPEN) |
| R08 | No-run claim | §7.3 | Done |
| R09 | Default fund deducted | §6.1, E-084/E-085, §7.2 | Done |
| R10 | Credit mechanisms | §7.4 | Specified; roles OPEN |
| R11 | AT settlement | §9.4 (AT-1/2/3) | Specified; choice OPEN |
| R12 | Resource pricing boundary | §9.6 | Specified; allocation rule OPEN |
| R13 | State channels vs spam | §9.7 | Done |
| R14 | Agent crisis reaching CT | §8.2, §9.5 | Specified |
| R15 | Output definitions | §10.2–10.3 | Specified |
| R16 | CT procurement source | §10.6 | Options; OPEN |
| R17 | IT issuance and allocation | §10.4 | Specified; price rule OPEN |
| R18 | Write-down procedures | §10.5 | Outline; legal OPEN |
| R19 | Reconciliation identities | §12 | Specified |
| R20 | Transition postings | §13 | Draft with gaps listed |
| R21 | Parameter units | §14 | Done |
| R22 | Numerical experiment criteria | §15 | Form done; thresholds TBD |
| R23 | Measurement boundary | §16 | Done |
| R24 | External-agent pilot | §16 | Done |
| R25 | Migration double-entry | §6.3, §18 | Principle; detail OPEN |
| R26 | Roadmap prerequisites | §18 | Done |

## Document control

| Item | Value |
|---|---|
| Name | Averato Payment Rings |
| Version | 0.0.4 — research proposal for discussion |
| Status | Research design draft; not an implementation specification |
| Date | 2026-12-11 |
| Previous | 0.0.3 proposal (2026-12-11); 0.0.2 (2026-12-06) |
| Companion | Mathematical Model v0.2.0 (two-ring reference); revision v0.3.0 required (§18 item 7) |
| Next target | 0.0.5 — after the design review (D1–D5) and WP2 accounting |
