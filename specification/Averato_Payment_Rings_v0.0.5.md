# Averato Payment Rings
## Functional and Simulation Specification

**Version:** 0.0.5 — research specification  
**Status:** Research design draft. Not an implementation specification. No production contract or ledger is changed on its basis.  
**Date:** 2026-12-11  
**Previous versions:** 0.0.4 (2026-12-11), 0.0.3 proposal (2026-12-11), 0.0.2 (2026-12-06)  
**Companion:** *Averato Rings Economic Mathematical Model* v0.2.0 (two-ring reference). A model revision v0.3.0 is required for the three-ring base architecture (§20).  
**Reproducibility:** numerical results in this document come from `averato_rings/sizing/` in the `averato_city_platform` repository, revision `a479d9d` (inputs `assumptions.json`, program `sizing.py`, output `results.md`).

---

## Document purpose and status

Version 0.0.5 records two **owner decisions** and applies three sets of review comments on v0.0.4.

**Owner decisions (11 December 2026) — binding for this and later versions:**

| ID | Decision |
|---|---|
| **OD-1** | **Three rings form the base architecture:** Consumer Ring (CT), Agent Ring (AT) and Investment Ring (IT). The Agent Ring is not an optional variant. |
| **OD-2** | **No interest, no financial speculation and zero transaction fees are strict, non-negotiable requirements.** Every mechanism must satisfy them (§1.2, §6). |

**Reviews applied:**

- **Review of v0.0.4** (accounting and architecture): bad-debt accounting, partial write-offs, electricity payment versus debt extinguishment, physical disposition versus financial attribution, P90 definition, capacity-share rights and issuance price, project procurement configurations, the complete Agent Ring circulation, the project subscription register, internal supply policies, experiments E-22 to E-25, one configurable simulator.
- **Crisis-protection review:** the Economic Continuity Principle, five protected capabilities, three protection layers, crisis scenarios A–E, participant-protection indicators (§13).
- **Financial-integrity review:** zero fees (not zero prices), no speculation, no interest-bearing debt; invariants FI-01 to FI-12; financing of infrastructure without transaction charges (§6).

Where a reviewer recommended keeping the Agent Ring experimental, OD-1 prevails. The two-ring configuration is kept **only as a measurement control** (§5.4), never as an architectural option.

**Status labels**

| Label | Meaning |
|---|---|
| **DECIDED** | Owner decision; binding |
| **FINDING** | Result of stated arithmetic under stated assumptions, or an observed test-city event |
| **CANDIDATE** | A mechanism to be built as a simulator configuration and compared |
| **CONTROL** | A configuration used only to measure the effect of a decided element |
| **OPEN** | A question for the owner, economists or lawyers; never filled by a code default |

---

## 0. Change summary from v0.0.4

| # | Change | Source |
|---|---|---|
| 1 | Three rings are the base architecture | OD-1 |
| 2 | No interest, no speculation, zero transaction fees made constitutional, with invariants FI-01–FI-12 | OD-2, financial-integrity review |
| 3 | Default fund funded by a charge on settlement **withdrawn** (it was a transaction fee); replaced by fee-free options F4–F6 | OD-2 |
| 4 | Objective hierarchy extended: isolation, economic continuity, loss containment, productive investment, development | Crisis review |
| 5 | Economic Continuity Framework (§13) | Crisis review |
| 6 | CT supply identity includes delinquent and bad debt; partial write-off rule | Review v0.0.4 §4.1–4.2 |
| 7 | Electricity payment and debt extinguishment separated | Review v0.0.4 §4.3 |
| 8 | Balance classes: active, dormant, locked, escrow; velocity by value | Review v0.0.4 §2 |
| 9 | Physical disposition separated from financial attribution; delivery IDs | Review v0.0.4 §5 |
| 10 | P90 defined as 90 % exceedance; IT = contractual output claim, ownership separate; IT issuance price | Review v0.0.4 §6 |
| 11 | Complete Agent Ring circulation (providers' use of AT, return path) | Review v0.0.4 §7 |
| 12 | Separation terminology: strict separation, restricted functional interaction, general convertibility | Review v0.0.4 §7 |
| 13 | Project subscription register; three internal supply policies | Review v0.0.4 §8 |
| 14 | Configuration grid with controls; one configurable simulator; isolated accounting tests | Review v0.0.4 §3, §10 |
| 15 | Experiments E-22–E-25 and crisis scenarios C-A–C-E | Both reviews |
| 16 | Reserve analysis: environmental criterion, geography, stored-commodity equation | Review v0.0.4 §1 |

---

# 1. Principles and objectives

## 1.1 Objective hierarchy

| Priority | Objective | Required outcome |
|---|---|---|
| 1 | **Financial isolation** | External financial crises do not directly destabilise internal monetary mechanisms |
| 2 | **Economic continuity** | Participants can continue essential payments, production and consumption during crises |
| 3 | **Loss containment** | The failure of one participant does not automatically become a systemic crisis |
| 4 | **Productive investment** | Long-term investment maintains and expands real productive capacity |
| 5 | **Development** | Productivity improvements progressively reduce real costs and improve living standards |

Objectives 4 and 5 must never undermine objectives 1–3. **Maintaining monetary invariants is necessary but not sufficient for success:** a system whose balances reconcile while production stops has failed.

## 1.2 Constitutional constraints — DECIDED (OD-2)

These are absolute. A mechanism that violates one is rejected, whatever its other merits.

| ID | Constraint | Meaning |
|---|---|---|
| **C-1** | **No interest** | No debt grows because time passes: no interest, no compound interest, no penalty interest, no disguised interest |
| **C-2** | **No financial speculation** | No derivatives, short selling, leverage, margin, naked positions, rehypothecation, speculative currency trading or speculative secondary markets in CT, AT or IT |
| **C-3** | **Zero transaction fees** | No payment, transfer, settlement, conversion, smart-contract execution or blockchain fee, and no percentage commission on moving CT, AT or IT |

**Zero fees are not zero prices.** Goods and services keep prices set economically; a provider may charge for electricity, food, compute or inference. What is prohibited is a charge for the act of paying or settling.

## 1.3 Design principles

1. Economic separation follows monetary function and risk.
2. Every flow has a source, destination, unit and time; every posting is double-entry.
3. No asset, output or claim is counted or pledged twice.
4. Interest-free does not mean risk-free: risks and losses are explicit and allocated by published rules.
5. Discover rather than assume: benefits of these rules are measured, not asserted (§16).

---

# 2. Findings (from v0.0.4, refined)

## 2.1 FINDING — full backing by idle electrical storage is economically infeasible under the reference assumptions

Unchanged from v0.0.4 §2.1. Refinements requested by the review of v0.0.4:

**Stored commodity equation (fuel, hydrogen).** Deliverable electricity `E_del` requires stored chemical energy `E_store = E_del / η_conv`. The cost model uses the full stored quantity:

```
Capacity_store  = E_del / η_conv                                          (E-082)
Value_inventory = E_store · p_commodity = E_del · (p_commodity / η_conv)  (E-083)
Carrying        = Value_inventory · r                                     (E-084)
```

Example: 100 GWh of deliverable electricity at 40 % conversion needs 250 GWh of stored fuel; storage capacity, inventory value and carrying cost are computed on 250 GWh. (The first-pass E-15 already does this: `sizing.py` divides capacity by the discharge efficiency and values the inventory per delivered kWh at commodity cost divided by efficiency.)

**Environmental criterion.** Reserve classes are also compared on emissions, conversion efficiency, replenishment and external dependency: natural gas, hydrogen, synthetic fuels, biogas and other locally producible carriers.

**Geography.** Salt caverns, pumped hydro and fuel storage are site-dependent; feasibility is assessed per site and scale.

## 2.2 FINDING — whether delivery issuance carries the economy depends on velocity

Unchanged from v0.0.4 §2.2, with the definitions of §7.2 (velocity measured by **value** of transactions; dormant balances counted once).

## 2.3 FINDING (with assumptions) — the three energy links

Unchanged from v0.0.4 §2.3.

---

# 3. First experimental results (first pass)

Unchanged from v0.0.4 §3; reproducible from repository revision `a479d9d`.

| E-15 reserve class (one month of spending) | Annual cost / annual spending |
|---|---|
| Battery | ≈ 650–2,500 % |
| Pumped hydro | ≈ 72–356 % |
| Hydrogen, salt cavern | ≈ 6–23 % |
| Fuel inventory | ≈ 0.8–1.3 % (environmental criterion not yet applied) |
| Battery crisis buffer, essential load only | ≈ 0.5–2.5 % |

| E-16 scenario | Velocity needed for delivery issuance alone (monthly cycle, 80 % circulating) |
|---|---|
| Human economy, electricity 2–5 % of spending | ≈ 25–62 per month |
| Mixed, 10 % | ≈ 12.5 per month |
| Agent-heavy to agent-dominated, 25–40 % | ≈ 3–5 per month |

These are first-pass, deterministic results under stated assumptions; the behavioural E-16 run is required before any conclusion about credit lines.

---

# 4. The built system and the constitutional constraints

The inventory and status levels of v0.0.4 §4 are unchanged (nothing is production-validated). The strict constraints of §1.2 imply these changes **if and when** the specification is implemented:

| Built today | Conflict | Required |
|---|---|---|
| Citizens buy AVER for euros; merchants sell AVER back to producers for euros | C-2 (speculative currency conversion channel) and the Gate rule | Remove currency conversion (§11) |
| Chain transactions pay network fees in the chain's own coin, sponsored by the Ledger's gateway | C-3 (a fee exists, even if users do not see it) | Zero-fee execution at protocol level in our æternity fork, or a fee-free execution path; anti-spam by identity, quotas and rate limits (§6.4) |
| Exchange discount (5 %) between kWh price and AVER price | Possible disguised fee | Review against C-3 |
| Test-city default handling via blocking | Compatible (blocking is a non-monetary consequence) | Keep |
| AVERi bought for euros at a price | Must become a project capital subscription with output claims (§10) | Redesign |

---

# 5. Base architecture — three rings (DECIDED, OD-1)

## 5.1 The rings

| Ring | Token | Unit | Holders | Function |
|---|---|---|---|---|
| **Consumer Ring** | CT | 1 CT = 1 kWh-equivalent | People, firms | Everyday exchange and circulation |
| **Agent Ring** | AT | 1 AT = 1 kWh-equivalent | Agents (each bound to a principal), resource providers | Machine-to-machine payment for energy, compute, inference, storage, bandwidth and agent services |
| **Investment Ring** | IT series | Contractual output of a named asset | Investors (eligible, §11.3) | Financing productive capacity; claims on real output |

No external participant holds CT, AT or IT.

## 5.2 Separation terminology

| Term | Meaning | Where it applies |
|---|---|---|
| **Strict separation** | No conversion, netting or shared balances | CT–IT, AT–IT |
| **Restricted functional interaction** | A defined, limited, audited flow between two rings, at 1:1 in the common unit, with ceilings | CT–AT bridge (§9.5) |
| **General convertibility** | Free exchange between rings or with external currency | **Prohibited** everywhere |

## 5.3 Mechanism configurations (CANDIDATE)

The three-ring base is fixed; the **mechanisms inside** each ring are compared.

| Dimension | Options |
|---|---|
| Consumer money model | `reserve` (v0.0.2 regimes / model v0.2.0 RC-1/2/3) · `mutual_credit` (§8) |
| Agent payment model | `prefunded` (AT-3, reference) · `locked_issuance` (AT-1) · `clearing` (AT-2, deferred until AT-3 shows a limitation) |
| Investment model | `original` (v0.0.2 IT) · `capacity_shares` (§10) |
| Default-fund model | F4 · F5 · F6 (§8.6) |
| Procurement source | P1a · P1b (§10.7) |
| Internal supply policy | S1 · S2 · S3 (§11.4) |
| Reserve model | `essential_crisis_buffer` · `commodity_reserve` (Candidate A) |
| Gate model | `no_currency_conversion` (fixed by C-2) |

## 5.4 Configuration grid

| Config | Consumer money | Agent Ring | Investment | Purpose |
|---|---|---|---|---|
| K-1 | reserve | prefunded AT | original | Three-ring base with the original money and investment |
| K-2 | reserve | prefunded AT | capacity shares | Isolates the effect of capacity shares |
| K-3 | mutual credit | prefunded AT | original | Isolates the effect of mutual credit |
| **K-4** | **mutual credit** | **prefunded AT** | **capacity shares** | **Reference candidate** |
| K-4b | mutual credit | locked-issuance AT | capacity shares | Agent payment alternative |
| **K-0 (CONTROL)** | mutual credit | none — agents in restricted CT accounts | capacity shares | **Measurement control only**: quantifies what the Agent Ring adds (containment, liquidity, complexity). Not an architectural option (OD-1) |

Comparators kept: Candidate A (commodity reserve), Candidate C (managed currency with an energy unit), model v0.2.0 RC-1/2/3.

---

# 6. Financial Integrity Framework (DECIDED principles, OD-2)

## 6.1 Invariants

Each is a formally tested property of the transition engine (property-based tests; selected Lean proofs).

| ID | Invariant | Requirement |
|---|---|---|
| FI-01 | Zero transaction fees | `Fee(tx) = 0` for every transition |
| FI-02 | Zero interest | `AccruedInterest(debt) = 0` |
| FI-03 | No time-based growth | A debt's amount changes only by drawdown, repayment, write-off or recorded correction |
| FI-04 | No penalty charges | Late settlement causes only non-monetary consequences (blocking, limit review), never an added amount |
| FI-05 | No leverage | No position larger than the holder's own balance or approved credit; no borrowing to buy claims |
| FI-06 | No derivatives | No contract whose value derives from another claim's price |
| FI-07 | No short selling | No sale of an unowned token or claim |
| FI-08 | No double collateralisation | One asset or claim supports at most one obligation |
| FI-09 | Productive investment only | Every IT unit corresponds to a defined claim on a named asset's distributable output |
| FI-10 | No speculative conversion | No CT/AT/IT exchange with external currency; no market between rings |
| FI-11 | No speculative secondary market | IT transfers only at the formula price to eligible investors (§10.6) |
| FI-12 | No disguised fees | No charge proportional to a payment or settlement amount, including loss-fund contributions and exchange spreads |

## 6.2 What is allowed

Prices of goods and services; providers' charges for resources at the published schedule (§9.6); contractual shares of real output to investors (§10); non-monetary consequences of default; explicit, published loss allocation.

## 6.3 Financing the system without fees

Infrastructure (validators, metering, verification, reserve management, audit, credit administration, investment administration) consumes real resources. Options, to be compared:

| ID | Mechanism | Note |
|---|---|---|
| O-1 | **Infrastructure operators are providers** paid for their services by the system's operating budget, in AT or CT | The budget source is O-2 or O-3 |
| O-2 | **Issuance allocation:** a published share of delivery issuance is distributed to an infrastructure account (issuance and distribution are separate, v0.0.2 §5.8) | Not a per-transaction charge; dilution effects measured |
| O-3 | **Members' operating contributions** set as fixed periodic amounts by member class, independent of transaction volume | Must not vary with payment amounts (FI-12) |

## 6.4 Spam and abuse without fees

Identity and registration; per-account quotas and rate limits; spending-speed breakers; state channels for frequent payments with channel limits and collateral; provider bonds. Resource consumption is modelled independently of transaction counts.

---

# 7. Monetary accounting

## 7.1 Consumer Ring supply (mutual-credit configuration)

```
M_CT,total = D_delivery + D_performing + D_delinquent + D_bad              (E-085)
```

- `D_delivery` — outstanding delivery debts within their cycle;
- `D_performing` — drawn credit within terms;
- `D_delinquent` — debts past due, not yet written off;
- `D_bad` — debts declared unrecoverable and not yet covered by loss allocation.

**No debt disappears from the accounting when it becomes unrecoverable**; it moves between categories until a write-off or loss-allocation transition burns matching CT.

## 7.2 Balance classes and velocity

Every CT account is in exactly one class:

| Class | Meaning |
|---|---|
| Active | Unrestricted and used in the period |
| Dormant | Unrestricted, not used for a declared period |
| Locked | Restricted (loss fund, programme reserves) |
| Escrow | Held in escrow |

```
M_CT,available = M_CT,total − B_locked − B_escrow                          (E-086)
V_CT,t        = Value(Transactions_CT,t) / mean(M_CT,available)             (E-087)
Coverage      = s · c · k · V,   k = M_CT,available / M_CT,total            (E-088)
```

Velocity is measured by **value**, not count. Dormant balances are included in `k` and lower the observed `V`; they are not deducted twice. Velocity is reported separately for goods and services, energy settlement, credit repayment and bridge flows.

## 7.3 Agent Ring supply (prefunded configuration, AT-3)

```
AT_total = AT_agents + AT_providers + AT_escrow                            (E-089)
AT_total = Σ BridgeIn_CT→AT − Σ BridgeOut_AT→CT                            (E-090)
```

At every close both identities hold; the CT burned on bridge-in and reminted on bridge-out reconcile with them.

## 7.4 Double-entry rule

Mint and burn post against the ring's issuer counterpart account; debts post in the claims ledgers (§12). A one-sided entry is invalid.

---

# 8. Consumer Ring — mutual credit (CANDIDATE mechanism)

## 8.1 Issuance

1. **Delivery issuance:** a licensed producer's metered output used by a metered consumer in the same hour → CT minted to the producer; the consumer owes an equal delivery debt, due at the end of the cycle.
2. **Credit issuance:** a member draws CT against an approved, **interest-free** credit line → equal credit debt.

## 8.2 Paying for electricity versus extinguishing a debt

These are two different operations (review of v0.0.4 §4.3):

| Operation | What happens |
|---|---|
| **Payment for electricity** | The consumer transfers CT to the producer for electricity delivered. CT changes hands; supply unchanged. The producer accepts CT at par (1 CT per kWh) for end use at the consumer's meter. |
| **Extinguishment of a delivery debt** | Where electricity was delivered under delivery issuance, the consumer owes the ring; the consumer burns CT equal to the debt, and the debt falls. The producer was already paid at issuance. |

A delivery is handled by exactly one of the two (§12.3): either it created delivery issuance (and a debt), or it is paid directly in CT (no issuance).

## 8.3 Value anchor — precise statement

End-use-only par acceptance removes the conventional withdrawal mechanism against a redeemable energy stock, but does not eliminate payment, credit or physical-delivery crises.

## 8.4 No interest, no penalty

Credit lines carry no interest (C-1). Late settlement leads only to blocking of new issuance and credit, and to limit review (FI-04).

## 8.5 Credit-risk model

As v0.0.4 §7.4 (creditor = the ring; limits by turnover and history; concentration and aggregate ceilings; expected loss; new-member limits), plus:

- **Credit authority:** composition, powers and accountability defined by governance (OPEN); rule-based decisions, discretionary changes logged and time-limited.
- **Crisis rule:** limits are reduced only gradually by a published schedule and never below drawn balances; abrupt credit contraction is tested in E-22.

## 8.6 Loss allocation without fees (replaces v0.0.4 Option F1)

v0.0.4's reference option charged a share of each settlement into the default fund. That is a charge proportional to a settlement (FI-12) and is **withdrawn**. Fee-free options:

| ID | Mechanism | Postings | Trade-off |
|---|---|---|---|
| **F4** | **Issuance-allocated loss fund:** a published share of delivery issuance is minted to the locked loss fund instead of to the producer | Mint to fund; producer receives the remainder | Cost borne through issuance distribution; no charge on any payment |
| **F5** | **Pro-rata loss sharing:** an unrecoverable debt is allocated pro rata to the ring's creditors of that debt (producers who received its issuance) by burning CT from their balances or recording their share | Burn from creditors pro rata; debt −y | Losses fall on those who extended the credit; transparent |
| **F6** | **Voluntary guarantee pool:** members voluntarily lock CT as guarantees and receive no interest; losses drawn pro rata | Transfer to locked pool; burn on loss | Voluntary; may be under-funded |

## 8.7 Partial write-off rule

If an unrecoverable debt `y` exceeds available loss cover `F`:

1. burn `min(y, F)` from the loss cover and reduce the debt by the same amount;
2. keep `y − min(y, F)` as `D_bad`;
3. enter the ring's STRESS state;
4. publish the loss and the remaining bad debt;
5. apply the next layer of the loss allocation (e.g. F5) under published rules.

## 8.8 Settlement cycle and liquidity

Settlement cycles are configurations (daily, weekly, monthly); grace periods and liquidity mechanisms (staggered settlement, short interest-free credit for timing gaps, buying from any producer) are tested in E-21 instead of mandating programme payouts.

---

# 9. Agent Ring (DECIDED as part of the base, OD-1)

## 9.1 Function

Machine-to-machine payment for energy, compute, inference, storage, bandwidth and agent services, with containment suited to machine-speed activity.

## 9.2 Holders and identity

Agent accounts, each bound to one principal who signs its limits and liability ceiling; provider settlement accounts with typed CT and AT sub-ledgers. No person, firm or external party holds AT directly.

## 9.3 Unit

1 AT = 1 kWh-equivalent.

## 9.4 Payment architecture — AT-3 (prefunded) as reference

1. **Bridge in:** a principal funds an agent: CT burned from the principal, AT minted to the agent, 1:1, within limits.
2. **Spending:** the agent pays providers and other agents in AT within its limits (zero fee).
3. **Provider use of AT** (complete circulation):
   - pay other providers (compute, storage, bandwidth);
   - **pay energy producers for electricity in AT at par** — producers accept AT, as they accept CT, which closes the energy loop;
   - pay agents for services;
   - hold a capped working balance.
4. **Bridge out:** AT that a provider or an agent's principal cannot use inside the Agent Ring returns to CT: AT burned, CT minted to the holder's CT sub-ledger or principal, 1:1, within limits. This prevents AT accumulating in provider accounts.
5. **Closure:** unspent agent AT returns to the principal's CT.

**AT-1 (locked issuance)** is kept as the alternative (K-4b). **AT-2 (clearing)** is deferred unless AT-3 shows a limitation.

## 9.5 The CT–AT bridge — restricted functional interaction

Controls: per-principal and system-wide bridge limits; a hard principal liability ceiling and an aggregate limit across all of a principal's agents, enforced at bridge-in (an agent cannot be funded beyond the principal's ceiling) and at spending (aggregate counter per principal); per-agent rolling spending-speed breakers; provider exposure limits; an AT crisis never consumes a principal's CT beyond the ceiling.

## 9.6 Resource schedule

As v0.0.4 §9.6: resource units defined by technical characteristics and service level; measurement boundary = whole node plus attributable facility energy; price `p_r = e_r · (1 + w_r)` with a margin cap. Added: **schedule versioning** (each version with effective time and evidence) and **measurement uncertainty** (each `e_r` carries an uncertainty band; the price uses the published central value). Provider prices are service prices, not transaction fees (C-3 compatible).

## 9.7 Containment

Spending-speed breakers; resource quotas; provider bonds; state channels with limits, collateral, dispute rules and timeouts; Agent Ring crisis states with essential-agent priority; no bailout from CT reserves or Consumer Ring loss cover.

---

# 10. Investment Ring — asset-specific capacity shares (CANDIDATE mechanism)

## 10.1 What an IT unit is

An IT unit is an **asset-specific contractual output claim**. It is not equity: ownership of the asset is recorded separately, and IT carries no voting right, no residual-value right and no revenue right unless the series' output contract defines one. Series are not interchangeable (`IT-SOLAR-001`, `IT-WIND-002`, `IT-STORAGE-001`, `IT-DATACENTRE-001`).

## 10.2 Output contract (minimum fields)

Owner; asset and location; output type and unit; delivery boundary and windows; total expected lifetime output; distributable output; IT quantity; issuance price; investor allocation; delivery period; operating costs; output priority versus other claims; failure, shortfall and insolvency rules; investor loss allocation.

## 10.3 Distributable output

```
O_distributable = O_gross − O_own_use − O_losses − O_operating_obligations − O_prior_claims     (E-091)
```

## 10.4 Issuance quantity — P90 as exceedance

`O_P90` is the lifetime distributable output exceeded with at least 90 % probability:

```
P( O_distributable,lifetime ≥ O_P90 ) ≥ 0.90                               (E-092)
IT_series,max = O_P90 / IT_unit                                            (E-093)
```

## 10.5 Issuance price and allocation

```
Price_IT,a = CapitalRequired_a / IT_series,issued                          (E-094)
IT_k       = Contribution_k / Price_IT,a                                    (E-095)
```

`CapitalRequired_a` covers both imported equipment (euros) and local procurement (CT, §10.7); the price is a capital-allocation reference, not a market price. Over- and under-subscription rules are part of the series contract.

## 10.6 Transfers — no speculative market (C-2)

IT transfers are allowed only between eligible investors, recorded in the register, at the **formula price**:

```
TransferPrice = Price_IT,a · (RemainingContractedOutput / InitialContractedOutput)   (E-096)
```

No auctions, no free-price trading, no lending of IT, no use of IT as collateral for other positions (FI-05, FI-08, FI-11). Succession rules apply on death or dissolution.

## 10.7 Local procurement in CT — configurations

| ID | Source | In first simulator |
|---|---|---|
| P1a | CT provided by project sponsors | Yes |
| P1b | An interest-free CT credit line to the project company (§8.5) | Yes |
| P1c | CT allocated by an existing company | Later |
| P3 | Independent CT co-financing with its own defined rights | Later |

**IT issuance never creates CT purchasing power.**

## 10.8 Returns, shortfall, insolvency

Investors receive real output, delivered pro rata of distributable output; there is no interest and no guaranteed financial return (C-1). Fulfilled units are burned. Write-down follows a contractual procedure (trigger, independent attestation, notice, pro-rata loss). Insolvency: output priority and creditor ranking defined in the series contract (OPEN: legal form).

## 10.9 Project subscription register

| Variable | Description |
|---|---|
| External capital received | Euros contributed (external capital ledger) |
| Internal capital received | Any other permitted contribution |
| Equipment imported | Physical assets purchased |
| CT procurement funding | Source (P1a/P1b) and amount |
| IT output claims issued | Series, quantity, price |
| Ownership | Legal owner of the productive asset |
| Output rights | Rights assigned to investors |

---

# 11. The Gate

## 11.1 Accounting boundary

One Gate, recording every external flow: energy exports and imports (kWh, euros), equipment imports (units, euros), fuel imports (quantity, euros), external services (euros), project capital subscriptions (euros, rights), electricity paid in euros by residents (kWh, euros; no tokens).

## 11.2 Three concepts kept separate

| Activity | Status |
|---|---|
| Currency conversion (euros ↔ CT/AT/IT as money) | **Prohibited** (C-2, FI-10) |
| Project capital subscription (euros into a named asset) | Permitted under the investment framework, recorded in the subscription register |
| Capacity-share issuance (output claims) | Permitted per §10 |

## 11.3 Investor eligibility — OPEN

Who may hold IT (residents, registered companies, external investors through a registered internal vehicle) must be defined legally before any issuance.

## 11.4 Internal supply policies (to compare)

| ID | Policy |
|---|---|
| S1 | No internal obligation: producers choose freely between internal supply and export |
| S2 | Contractual internal supply: a defined share of eligible output committed internally |
| S3 | Priority-based supply: essential internal demand first, surplus exportable |

## 11.5 Isolation metrics

External exposure, import dependency, energy-price pass-through (E-093–E-095 of v0.0.4, renumbered E-097–E-099), external investment exposure, equipment dependency, supplier concentration, export dependence, indirect arbitrage, and the External Contagion Index (§13.5).

---

# 12. Ledgers, attribution and invariants

## 12.1 Ledgers

CT monetary; CT credit (performing, delinquent, bad); AT monetary; AT bridge and principal exposure; IT claims (per series); external capital (subscription register); physical delivery.

## 12.2 Physical disposition versus financial attribution

Each metered delivery has a **unique delivery ID**.

- **Physical disposition** (exactly one per portion): consumption, storage, export, curtailment, losses.
- **Financial and contractual attribution** (at most one competing financial claim per portion): CT delivery issuance; AT resource delivery; IT output fulfilment; direct CT/AT payment; export sale.

One physical delivery may carry several related accounting records (for example consumption, delivery issuance and the consumer's debt); it may not support two **competing** financial claims.

```
Σ_portions Quantity = VerifiedQuantity(delivery_id)                        (E-100)
∀ portion: |CompetingFinancialClaims(portion)| ≤ 1                         (E-101)
```

## 12.3 Invariants

E-085 to E-090 at every close; every account in exactly one balance class; no IT beyond E-093; no euro amount in any token ledger; bridge limits never exceeded; FI-01 to FI-12.

---

# 13. Economic Continuity Framework

## 13.1 Principle

**Averato must maintain the ability of its participants to conduct essential economic activity during financial, monetary, credit and energy crises.** It protects the functioning of the economy, not the nominal value of every financial asset.

## 13.2 Five protected capabilities

| Capability | What is protected |
|---|---|
| Payment continuity | Participants can make permitted payments |
| Purchasing power | Consumers keep access to essential goods and services |
| Production continuity | Firms can maintain essential production |
| Investment continuity | Viable productive projects keep operating |
| Infrastructure continuity | Essential energy and computing services remain available |

## 13.3 Maximum exposure per participant

| Participant | Protection |
|---|---|
| Consumer | Defined personal credit and payment limits |
| Small firm | Limited credit exposure; transparent settlement conditions |
| Large firm | Exposure and concentration controls |
| Provider | Limits on unpaid customer exposure |
| Investor | Explicit asset-specific risks; no leverage |
| Agent | Spending limits; principal liability ceiling |

## 13.4 Three protection layers

| Layer | Purpose | Mechanisms |
|---|---|---|
| **Prevention** | Stop instability arising | Isolation; strict accounting; exposure limits; no leverage, interest or speculation; ring separation; agent limits; no double counting |
| **Containment** | Stop failures spreading | Account freezing; credit restrictions; ring crisis states; provider exposure limits; loss allocation (F4–F6); limited bridge; **protected essential-service accounts** that keep receiving CT/AT and energy in STRESS |
| **Recovery** | Restore activity | Crisis buffer use; published crisis settlement rules; controlled interest-free liquidity; project restructuring; staged return to NORMAL |

**Link between energy and payments:** essential-service providers hold protected accounts; in STRESS they keep access to interest-free credit within a published essential-service ceiling, so the crisis buffer's energy can be paid for and essential production continues.

## 13.5 Participant-protection indicators

Reported separately for households, firms, investors and providers:

| Indicator | Measures |
|---|---|
| Payment Continuity Ratio | Share of legitimate payments settled |
| Essential Consumption Coverage | Share of essential household demand met |
| Firm Survival Rate | Share of viable firms still operating |
| Employment Retention | Share of employment maintained |
| Credit Loss Ratio | Credit losses / outstanding credit |
| Investment Continuity | Share of viable projects continuing |
| Essential Energy Coverage | Energy available to critical services |
| Crisis Recovery Time | Time to return to NORMAL |
| External Contagion Index | Degree to which external shocks reach the internal economy |
| Wealth Loss Distribution | How losses are spread across participants |

Protection must be balanced: protecting firms while households lose essential goods, or protecting consumers by shifting unlimited losses to providers, both fail.

## 13.6 Crisis scenarios

| ID | Scenario | Assumptions | Primary measures |
|---|---|---|---|
| C-A | External financial collapse | Euro depreciation; external credit unavailable; import costs up | Payment continuity; price pass-through; production; CT circulation; provider survival |
| C-B | Internal credit contraction | 30 % of firms with repayment difficulty; limits reduced; large creditors insolvent | Unpaid obligations; loss-cover use; liquidity; employment; essential goods |
| C-C | Energy crisis | Generation −40 % for six months; external energy prices ×2 | Essential services; buffer depletion; issuance; power coverage; production loss |
| **C-D** | **Simultaneous systemic crisis** | C-A + C-C + firm defaults + lower consumption + investment interruption | **All indicators — the most important experiment** |
| C-E | Agent economy disruption | Compromised agents; provider failure; transaction floods; compute shortage | Maximum principal losses; CT settlement interruption; AT liquidity; essential services |

---

# 14. Transitions (revised)

Status: **draft** until every posting and failure path is complete. Numbering continues from model v0.2.0 (TR-027).

| ID | Name | Postings (summary) | Notes |
|---|---|---|---|
| TR-028 | MeterDelivery | Physical ledger: delivery ID, verified quantity, disposition | Unique delivery ID |
| TR-029 | MintCTOnDelivery | CT: producer +x (and loss fund +a·x under F4), issuer −x; claims: consumer `D_delivery` +x | Delivery ID not previously attributed |
| TR-030 | ExtinguishDeliveryDebt | CT: consumer −x, issuer +x (burn); claims: `D_delivery` −x | No charge (FI-01, FI-12) |
| TR-031 | PayElectricityCT | CT: consumer −x, producer +x | Delivery attributed to direct payment, no issuance |
| TR-032 | PayElectricityAT | AT: provider/agent −x, producer AT sub-ledger +x | Closes the Agent Ring energy loop |
| TR-033 | OpenCreditLine | Credit ledger: limit | Interest-free |
| TR-034 | DrawCredit | CT: member +x, issuer −x; `D_performing` +x | — |
| TR-035 | RepayCredit | CT: member −x, issuer +x; `D_performing` −x | — |
| TR-036 | ClassifyDelinquent / ClassifyBad | Credit ledger reclassification | No amount added (FI-04) |
| TR-037 | WriteOffPartial | Burn `min(y, F)` from loss cover; `D_bad` −min; remainder stays `D_bad`; ring STRESS if remainder > 0 | §8.7 |
| TR-038 | AllocateLossProRata (F5) | Burn from creditors pro rata; `D_bad` −y | Published rule |
| TR-039 | RegisterAgent | Agent bound; limits and liability ceiling | — |
| TR-040 | BridgeIn (AT-3) | CT: principal −x, CT issuer +x; AT: agent +x, AT issuer −x | Ceiling and aggregate checks |
| TR-041 | TransferAT | AT: payer −x, payee +x | Zero fee; breaker check |
| TR-042 | BridgeOut (AT-3) | AT: holder −x, AT issuer +x; CT: holder's CT sub-ledger or principal +x, CT issuer −x | Limits |
| TR-043 | Open/CloseStateChannel | Lock / net settle | Collateral, disputes, timeouts |
| TR-044 | FreezeAgent | State only | Rolling window |
| TR-045 | SlashProviderBond | Bond to affected principals | Proof and appeal |
| TR-046 | PublishResourceSchedule | Schedule version with evidence and uncertainty | — |
| TR-047 | SubscribeProjectCapital | External capital ledger; subscription register | Eligibility (OPEN) |
| TR-048 | IssueCapacityShares | IT series: holders +q at Price_IT; series issuer −q | ≤ E-093 |
| TR-049 | DeliverShareOutput | Physical attribution: IT fulfilment; IT claims pro rata | Priority per contract |
| TR-050 | FulfilShares | Burn fulfilled IT | — |
| TR-051 | WriteDownShares | Burn written-down IT; loss record | Contractual procedure |
| TR-052 | TransferShares | IT: seller −q, buyer +q at E-096 formula price; register | Eligibility; no free price |
| TR-053 | GateRecord | External ledgers only | No token posting |
| TR-054 | DistributeInfrastructureAllocation (O-2) | Mint share of issuance to infrastructure account | Published share |

---

# 15. Parameters (revised)

| ID | Symbol | Meaning | Unit | Status |
|---|---|---|---|---|
| P-083 | `cycle_CT` | Settlement cycle | days | Configurations 1, 7, 30 |
| P-084 | `grace_CT` | Grace before blocking | days | OPEN |
| P-085 | `a_loss` | Share of delivery issuance minted to the loss fund (F4) | share | TBD — replaces v0.0.4 `f_default` |
| P-086 | `a_infra` | Share of issuance distributed to infrastructure (O-2) | share | TBD |
| P-087 | `credit_rule` | Credit sizing rule | rule + parameters | E-16 |
| P-088 | `L_new`, `L_max` | Starting and maximum credit limits | CT | TBD |
| P-089 | `credit_max_share`, `credit_aggregate_max` | Concentration and aggregate ceilings | share; CT | TBD |
| P-090 | `default_after` | Overdue period before classification as bad | days | TBD |
| P-091 | `PD`, `LGD`, `RR` | Credit-risk inputs | probability; share | Calibrate |
| P-092 | `limit_cut_schedule` | Maximum reduction of credit limits per period in crisis | share per period | TBD |
| P-093 | `L_principal,agents`, `L_principal,liability` | Aggregate agent spending; liability ceiling | CT/AT per period; CT | TBD |
| P-094 | `velocity_agent_max` | Spending-speed breaker | amount per rolling window | TBD |
| P-095 | `L_provider,exposure` | Provider exposure per principal | CT/AT | TBD |
| P-096 | `bridge_max_principal`, `bridge_max_system` | Bridge limits | AT per period | TBD |
| P-097 | `cap_agent_balance`, `cap_provider_AT` | Working balance caps | AT | TBD |
| P-098 | `e_r`, `σ_e_r` | Measured energy per resource unit; its uncertainty | kWh per unit | Measured |
| P-099 | `w_r^ref` | Reference wear factor | dimensionless | Calculated |
| P-100 | `m_cap` | Provider margin cap | dimensionless | TBD |
| P-101 | `IT_unit` | Output per IT, per series | MWh or service units | OPEN, before issuance |
| P-102 | `it_issue_exceedance` | Exceedance probability for issuance | probability (0.90) | Reference 0.90 |
| P-103 | `buffer_energy`, `buffer_power` | Crisis buffer | kWh; kW | From E-15 |
| P-104 | `supply_policy`, `internal_share` | Internal supply policy and share | S1/S2/S3; share | Configurations |
| P-105 | `essential_credit_ceiling` | Interest-free credit for essential providers in STRESS | CT | TBD |
| P-106 | `ai_economic_activity_share` | AI share of economic value | share | Scenario |
| P-107 | `ai_agent_transaction_share` | Agent share of transactions | share | Scenario |
| P-108 | `compute_energy_intensity`, `rebound` | Energy per useful compute; efficiency rebound | kWh/unit; elasticity | Scenario |
| P-109 | `dormancy_period` | Inactivity before a balance counts as dormant | days | TBD |

---

# 16. Experiments

## 16.1 Registration form

Numerical hypothesis; reference configuration; changed and held-constant parameters; initial state; metrics; acceptance and falsification thresholds; replications; expected failure modes. TBD thresholds are fixed before final validation runs.

## 16.2 Mechanism experiments

| ID | Question | Configurations | Primary metrics |
|---|---|---|---|
| E-15 | Reserve lifecycle cost (second pass with environment and geography) | Reserve classes, sites | Annual cost / spending; emissions; dependency |
| E-16 | Does delivery issuance plus observed behavioural velocity carry the economy? | K-1…K-4 × scenarios | Coverage; observed V; price index; unsettled debt |
| E-17 | Agent purchasing power under compute deflation | K-4, K-4b | Useful work per AT; provider margins |
| E-18 | Agent failure containment | K-4, K-4b vs K-0 control | CT interruption; principal losses vs ceiling |
| E-19 | Capacity shares vs original IT | K-2/K-4 vs K-1/K-3; P1a, P1b | Projects funded; investor loss distribution |
| E-20 | Isolation versus liquidity | Supply policies S1–S3 | Isolation vector; liquidity |
| E-21 | Settlement with dormant money and grace | Grace, staggering, short credit | Blocked members; time to settle |
| E-22 | CT credit contraction | Limit cuts 10/25/50 %; indebtedness; cycles | Unmet demand; firm failures; employment; prices; recovery |
| E-23 | Producer failure and par acceptance | One/several producers fail; regional shortage; external prices up | Share of energy still accepted in CT/AT; unmet demand; purchasing power |
| E-24 | IT output shortfall | Shortfall 10/20/40/60 %; exceedance levels; diversification | Investor losses; fulfilled vs outstanding claims |
| E-25 | Agent Ring liquidity concentration | AT-3 with/without bridge-out limits | Provider balances; concentration; AT velocity; trapped liquidity |

## 16.3 Constitutional-rule experiments

Measure, not assert, the effects of C-1 to C-3: Can interest-free mutual credit maintain liquidity? Can long projects be financed without interest? Does zero fee improve participation? Can IT finance development without a speculative market? Does the absence of derivatives reduce contagion? How is infrastructure funded with zero fee (O-1/O-2/O-3)?

## 16.4 Crisis experiments

C-A to C-E (§13.6), each with all participant-protection indicators (§13.5). **C-D is mandatory before any claim of crisis resilience.**

---

# 17. Simulator architecture

One simulator with configurable mechanisms, not separate programs per configuration:

```python
SimulationConfig(
    consumer_money_model = "mutual_credit",        # "reserve" | "mutual_credit"
    agent_payment_model  = "prefunded",            # "prefunded" | "locked_issuance" | "none" (control K-0 only)
    investment_model     = "capacity_shares",      # "original" | "capacity_shares"
    loss_model           = "F4",                   # "F4" | "F5" | "F6"
    procurement          = "P1b",                  # "P1a" | "P1b"
    supply_policy        = "S3",                   # "S1" | "S2" | "S3"
    reserve_model        = "essential_crisis_buffer",
    gate_model           = "no_currency_conversion",
    population           = 500_000,
    seed                 = 1,
)
```

Rules: shared accounting and economic engines; the configuration is recorded with every result; **every mechanism passes an isolated accounting test before joining the full economy**; FI-01–FI-12 run as property tests on every transition.

---

# 18. Measurement programme

As v0.0.4 §16: whole-node energy (node meter, signed) plus attributable facility energy, including idle infrastructure and shared facilities; GPU telemetry; GPU-hours by load; tokens per model by workload class; derived kWh per GPU-hour and per million tokens with uncertainty. Pilot later: an agent registered under an internal principal buys inference in AT via AT-3.

---

# 19. Open questions

1. Loss model: F4, F5, F6 or a layered combination.
2. Infrastructure financing: O-1 with O-2 or O-3.
3. Credit authority: composition, powers, accountability.
4. IT unit per series; investor eligibility; insolvency ranking; legal form of write-downs.
5. Internal supply policy.
6. Zero-fee execution in our æternity fork and its anti-spam design.
7. Legal classification of CT, AT, IT; taxation of in-kind output; ownership of agents' holdings (principal).
8. Whether the 5 % exchange discount in the built system survives FI-12 (expected: removed with currency conversion).

---

# 20. Roadmap

| Priority | Task | Result |
|---|---|---|
| 1 | CT debt, bad-debt and loss accounting (F4–F6, partial write-off) | Complete monetary identities |
| 2 | Electricity payment and extinguishment postings | Executable CT settlement |
| 3 | Physical disposition and attribution with delivery IDs | No double counting |
| 4 | Capacity-share rights, P90, price, transfers | Complete IT definition |
| 5 | Project CT procurement (P1a, P1b) | Executable investment financing |
| 6 | AT-3 complete accounting incl. bridge-out | Reconciled Agent Ring |
| 7 | Gate and subscription register | External accounting |
| 8 | FI-01–FI-12 as property tests | Constitutional rules enforced |
| 9 | Mathematical model v0.3.0 (three-ring base, claims ledgers, TR-028–TR-054) | Consistent framework |
| 10 | Configurable simulator; isolated mechanism tests; grid K-0…K-4b | Comparative prototype |
| 11 | E-15 second pass, E-16 behavioural run | Quantitative results |
| 12 | E-17–E-25 and crisis C-A–C-E | Full experiments |

No blockchain migration and no change to production contracts on the basis of this document.

---

## Appendix A — Review of v0.0.4: where each point is addressed

| Review point | Addressed |
|---|---|
| Environmental criterion; stored commodity value; geography | §2.1 (E-082–E-084) |
| Velocity by value; dormant balances | §7.2 (E-086–E-088) |
| Intermediate controls (M-A1, M-A2) | §5.4 grid K-1…K-4 (Agent Ring always on, OD-1) |
| Bad debt in the supply identity | §7.1 (E-085) |
| Partial write-off | §8.7, TR-037 |
| Electricity payment vs extinguishment | §8.2, TR-030–TR-032 |
| Physical disposition vs attribution; delivery IDs | §12.2 (E-100, E-101) |
| P90 as exceedance | §10.4 (E-092) |
| Ownership vs output claims | §10.1 |
| Issuance price | §10.5 (E-094, E-095) |
| Procurement P1a, P1b | §10.7 |
| AT accumulation with providers | §9.4 (provider use, bridge-out), E-25 |
| Separation terminology | §5.2 |
| Project subscription register | §10.9 |
| Internal supply policies | §11.4 |
| E-22–E-25 | §16.2 |
| One configurable simulator; isolated tests | §17 |
| Reproducibility link | Header (revision `a479d9d`) |
| Credit authority; aggregate agent liability; schedule versioning and uncertainty; asset insolvency | §8.5, §9.5, §9.6, §10.8 |

## Appendix B — Crisis review: where each point is addressed

Economic Continuity Principle, five capabilities, maximum exposures, three layers, essential-service payment link, indicators, scenarios A–E: §13. Objective hierarchy: §1.1.

## Appendix C — Financial-integrity review: where each point is addressed

Zero fees vs prices: §1.2. Prohibitions: §1.2, §6.1. Interest rules A–F: §1.2, §8.4, FI-02–FI-04, §10.8. FI-01–FI-10 (extended to FI-12): §6.1. Financing without fees: §6.3. Spam without fees: §6.4. Measuring the rules: §16.3. Withdrawn default-fund charge: §8.6.

## Document control

| Item | Value |
|---|---|
| Name | Averato Payment Rings |
| Version | 0.0.5 — research specification |
| Status | Research design draft; not an implementation specification |
| Date | 2026-12-11 |
| Previous | 0.0.4 (2026-12-11) |
| Owner decisions | OD-1 three-ring base; OD-2 no interest, no speculation, zero transaction fees |
| Companion | Mathematical Model v0.2.0 (two-ring reference); v0.3.0 required |
| Next target | 0.0.6 — after accounting work packages 1–8 of §20 |
