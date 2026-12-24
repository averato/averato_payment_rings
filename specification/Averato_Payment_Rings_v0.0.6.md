# Averato Payment Rings
## Functional and Simulation Specification

**Version:** 0.0.6 — research specification  
**Status:** Research design draft. Not an implementation specification. No production contract or ledger is changed on its basis.  
**Date:** 2026-12-11  
**Previous versions:** 0.0.5 (2026-12-11), 0.0.4 (2026-12-11), 0.0.3 proposal (2026-12-11), 0.0.2 (2026-12-06)  
**Companion:** *Averato Rings Economic Mathematical Model* v0.2.0 (two-ring reference). A model revision v0.3.0 is required for the three-ring base architecture (§20).  
**Reproducibility:** the first-pass sizing results (§3.1) come from `sizing/` (revision `a479d9d`). The simulation results (§2.4, §3.2, Appendix D) come from the simulator **arsim** in the repository `tuadmin/averato_payment_rings` (revision `2643adc` and later). Each finding names the command that reproduces it (`specification/FINDINGS_arsim_for_v0.0.6.md`), and the result files are in `results/2026-12-11/`.

---

## Document purpose and status

Version 0.0.6 records the owner's decisions of 12 December 2026 on the messenger (OD-3 to OD-6, below) and adds the **first simulation evidence**: twenty-three findings (S-1 to S-23) from the simulator arsim, and six
mechanisms built and tested against the failures they address. It makes no new owner decision: OD-1 and OD-2 stand.
The changes are listed in §0. Everything else is unchanged from v0.0.5, which recorded two owner decisions and applied
three sets of review comments on v0.0.4 (summarised below).

**Owner decisions (11 December 2026) — binding for this and later versions:**

| ID | Decision |
|------------|------------------------------------------------------------|
| **OD-1** | **Three rings form the base architecture:** Consumer Ring (CT), Agent Ring (AT) and Investment Ring (IT). The Agent Ring is not an optional variant. |
| **OD-2** | **No interest, no financial speculation and zero transaction fees are strict, non-negotiable requirements.** Every mechanism must satisfy them (§1.2, §6). |
| **OD-3** (12 Dec) | **Averato Messenger is the only instrument citizens use to pay inside the ecosystem.** Today's AVER is the Consumer Ring's CT. |
| **OD-4** (12 Dec) | **The euro exchange stays for now** (citizens buy and sell AVER from licensed producers). It ends when delivery issuance and credit are live on the Ledger, at an end date to be published then. AVER already held stays CT and keeps circulating. |
| **OD-5** (12 Dec, revised) | **No monetary relay compensation in the marketplace.** A relay is compensated in kind, with introductions: a seller who wants an offer passed to N of a relay's contacts introduces N of their own contacts to the relay, each only with that contact's consent (anonymous introductions, as the messenger works). No percentage, no fee, nothing paid (C-3, FI-12 hold). The 1.5 % of the first decision is withdrawn. Formats v0.3 and the consent flow are on the test city; the escrow fix is tested on a development node, pending a redeploy of the test chain. |
| **OD-7** (12 Dec) | **The euro exchange's 5 % discount stays** while the exchange stays (OD-4). |
| **OD-8** (12 Dec) | **The rings are implemented on the Averato Ledger the messenger uses**, on Averato's fork of the æternity blockchain (`averato_ledger`, contracts `aver_token`, `energy_mint`, `averi_token`, `aver_escrow`). No separate ledger; the simulator's kernel is checked against it (§17, golden traces). |
| **OD-9** (13 Dec) | **Investment only through the Investment eAgent.** A separate type of eagent executes every investment action inside the rings, under the FVLLMP Charter's rules. It represents one real investor (a natural person, a company or other legal entity, or an authorised representative). It is the only possible type of investor inside the rings, so investment is regulated and the rings are protected (§10.11, docs/INVESTMENT_AGENT.md). |
| **OD-10** (13 Dec) | **The rings' tokens are one family: AVER (Consumer Ring), AVERa (Agent Ring), AVERi (Investment Ring); 1 AVERi = 1 MWh.** These are the official names in the specification, the API and documents; CT, AT and IT remain their short symbols in formulas and identifiers (AT-1, IT-S, …). Where a person reads an amount, the ring is always named in words beside it (§5.1). |
| **C8** (13 Dec) | **A household is never cut off for unsettled debt.** Overdue debt restricts it (no new credit and no moving AVER to its agents; its consumption still counts and still creates AVER for its producer); only a company's supply may be stopped. *(Wording corrected on 24 Dec 2026 after the conformance check: it said "no new credit or issuance".)* EnergyMint changed accordingly (Ledger 3f50d1d, not deployed). |
| **C4** (13 Dec) | **A household's essential credit is drawn only in an operation it signs.** The settlement text names how much comes from its money and how much from its essential line; there is no standing permission. An overdue household that doesn't sign stays restricted and keeps its electricity (C8). Built in EnergyMint (`settle_with_credit`, platform 68a4126). |
| **OD-6** (12 Dec) | **Order of work:** electricity bills and essential-first settlement in the messenger first, then three rings in the wallet and agents in AT; test city first. |

**Reviews applied:**

- **Review of v0.0.4** (accounting and architecture): bad-debt accounting, partial write-offs, electricity payment versus debt extinguishment, physical disposition versus financial attribution, P90 definition, capacity-share rights and issuance price, project procurement configurations, the complete Agent Ring circulation, the project subscription register, internal supply policies, experiments E-22 to E-25, one configurable simulator.
- **Crisis-protection review:** the Economic Continuity Principle, five protected capabilities, three protection layers, crisis scenarios A–E, participant-protection indicators (§13).
- **Financial-integrity review:** zero fees (not zero prices), no speculation, no interest-bearing debt; invariants FI-01 to FI-12; financing of infrastructure without transaction charges (§6).

Where a reviewer recommended keeping the Agent Ring experimental, OD-1 prevails. The two-ring configuration is kept **only as a measurement control** (§5.4), never as an architectural option.

**Status labels**

| Label | Meaning |
|----------------|--------------------------------------------------------|
| **DECIDED** | Owner decision; binding |
| **FINDING** | Result of stated arithmetic under stated assumptions, or an observed test-city event |
| **CANDIDATE** | A mechanism to be built as a simulator configuration and compared |
| **TESTED** | A mechanism built in the simulator and run against the failure it addresses; simulation evidence under illustrative assumptions, not calibrated, not production-validated |
| **CONTROL** | A configuration used only to measure the effect of a decided element |
| **OPEN** | A question for the owner, economists or lawyers; never filled by a code default |

---

## 0. Change summary from v0.0.5

| # | Change | Section | Source |
|------|----------------------------------------------|--------------|--------|
| 1 | Simulation findings S-1–S-23 recorded, with a recommended parametrization (§13.6a) | §2.4 | arsim |
| 2 | Simulation results: E-16 behavioural, size sweep to 100 million households, crisis matrix C-B–C-E, AI agents pilot | §3.2 | arsim |
| 3 | Money supply identity stated for CT and AT together | §7.1 (E-085) | S-1 |
| 4 | Credit capacity must cover idle balances; credit sized from measured money demand; early-warning indicator | §7.5, §8.5, §13.5 | S-2 |
| 5 | Loss fund (F4) gets a target size — TESTED | §8.6 | S-3 |
| 6 | Settlement order: essential bills before agent debts and top-ups — TESTED | §8.8, §9.5 | S-9, S-10 |
| 7 | AT-1: the principal's ceiling also bounds agent liabilities per period — TESTED | §9.4 | S-7 |
| 8 | Fee-free rate limits on agent payments at Ledger admission — TESTED | §6.4, §9.7 | S-8 |
| 9 | Regional return path for agent spending (regional compute procurement) | §9.8 | S-4, S-10 |
| 10 | Agent micropayments aggregated (metered sessions) | §9.8 | S-5 |
| 11 | Individual-participant simulation and cohort simulation: cohorts are an upper bound | §17 | S-6 |
| 12 | Simulator architecture replaced by the built simulator arsim | §17 | — |
| 13 | Parameters P-110–P-117 | §15 | — |
| 14 | Experiment status; open questions; roadmap | §16, §19, §20 | — |
| 15 | Simulation evidence index | Appendix D | — |
| 16 | External economy and C-A; complete C-D; Gate classes for goods trade and external credit | §3.2, §11.1, §16.4 | S-12 |
| 17 | Prices and employment in the simulation; households' essential credit — TESTED; counter-cyclical question OPEN | §13.4, §16.4, §19 | S-13 |
| 18 | Internal production share as a lever; a crisis-impact score and a lever study; firms' credit depth as the counter-cyclical instrument | §8.5, §15, §19 | S-14, S-15 |

### Change summary of v0.0.5 (from v0.0.4), for reference

| # | Change | Source |
|------|-------------------------------------------|-------------------------|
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
| 17 | Token names AVER / AVERa / AVERi (OD-10); machine values `AVER`/`AVERa`/`AVERi` (exact); rings named in words on person's screens; 1 AVERi = 1 MWh | §5.1 | Owner, 13 Dec |

---

# 1. Principles and objectives

## 1.1 Objective hierarchy

| Priority | Objective | Required outcome |
|---------|--------------------|--------------------------------------------|
| 1 | **Financial isolation** | External financial crises do not directly destabilise internal monetary mechanisms |
| 2 | **Economic continuity** | Participants can continue essential payments, production and consumption during crises |
| 3 | **Loss containment** | The failure of one participant does not automatically become a systemic crisis |
| 4 | **Productive investment** | Long-term investment maintains and expands real productive capacity |
| 5 | **Development** | Productivity improvements progressively reduce real costs and improve living standards |

Objectives 4 and 5 must never undermine objectives 1–3. **Maintaining monetary invariants is necessary but not sufficient for success:** a system whose balances reconcile while production stops has failed.

## 1.2 Constitutional constraints — DECIDED (OD-2)

These are absolute. A mechanism that violates one is rejected, whatever its other merits.

| ID | Constraint | Meaning |
|--------|----------------------|-------------------------------------------|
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

## 2.4 Simulation findings (arsim, 11 December 2026)

Evidence from the simulator arsim (§17). All runs use illustrative profiles (`human`, `agent_heavy`); thresholds depend on
them, directions and mechanisms are the findings. Full tables and reproduction commands:
`specification/FINDINGS_arsim_for_v0.0.6.md`.

| ID | FINDING | Consequence in this version |
|-------|---------------------------------|---------------------------------|
| **S-1** | With an Agent Ring (AT-3 or AT-1), CT bridged or issued into AT stays backed by the same debts: the identity holds for **CT + AT together**, not CT alone | E-085 restated (§7.1) |
| **S-2** | In mutual credit every unit held idle is somebody's debt. Delivery debts clear monthly, so between settlements the firms' interest-free credit must cover all idle balances (household buffers, agent wallets, providers' AT float, the loss fund). Otherwise firms cannot settle and a recurring shortfall cycle appears, with or without agents (K-0 included). E-16 sweep: 15 days of firm credit kept continuity at 999 ‰ in every configuration; 10 days gave 708–994 ‰ | §7.5, §8.5, indicator §13.5 |
| **S-3** | The F4 loss fund without a target size only grows; in a healthy economy it absorbed the firms' whole credit capacity by year 8 and locked over 60 % of all money (continuity 910 ‰ from then on) | Target size, TESTED (§8.6) |
| **S-4** | When data centres are concentrated in one region, agent spending everywhere pays for electricity and owners' income there, and nothing returns it. Regions without data centres fell to 480–606 ‰ continuity in agent-heavy economies (0.5–100 million households); the overall result worsened with size. AT-1 does not help: the drain is regional | Regional return path (§9.8) |
| **S-5** | The Ledger's load is dominated by agent payments: at 100 million households about 2,400 payments a second without agents, 8,200 with the human profile, 50,000 agent-heavy (averages; 50 compute payments per agent a day assumed) | Aggregation (§9.8) |
| **S-6** | Simulating households individually (eSE) rather than as cohorts gives the same directions but lower continuity: a cohort pools a region's firms and hides the single firm that runs short. Cohort results are an upper bound | §17 |
| **S-7** | Under AT-1 the ceiling bounds the agent liability outstanding at any moment, not the losses over time: with compromised agents (C-E) the worst principal lost 3.7 × the ceiling, because weekly settlement reopened the room | Period cap, TESTED (§9.4) |
| **S-8** | Without fees, floods of tiny agent payments overload the Ledger (C-E, AT-1: 78,000 transitions a day instead of 20,000; the slowest day 9.7 s instead of 0.3 s) | Fee-free rate limits, TESTED (§6.4) |
| **S-9** | Under AT-1 with automatic settlement, agent debts are paid before the electricity bill: in the drained region up to 419 households were cut off and essential coverage fell to 370 ‰ in an energy crisis | Essential first, TESTED (§8.8) |
| **S-11** | Regional compute (R-2) removes most of the regional drain (other region 646 → 867 ‰); AI assistants' choice of data centre does not follow the economics (they pay the premium most where it brings nothing) | Regional routing as a rule (§9.8) |
| **S-12** | C-A (import prices +50 %, export demand −30 %, external credit frozen) and the complete C-D reach the economy through production (firms paid for about half their imported inputs), not through essentials or the payment system: no household cut off, households' electricity 1000 ‰, payments back to 961 ‰ after C-D (human profile) | §16.4: crisis claim possible within the stated limits |
| **S-13** | With prices and employment in the model, crises spiral: in C-D employment fell to about half and was under 65 % four months later; prices stayed about 1.38 × base with fixed wages. Unemployed households could not pay their electricity (351 cut off, agent-heavy). An interest-free **essential credit line for households** brought that to zero; keeping firms' credit limits changed almost nothing; nothing in the rings stops the spiral | Households' essential credit, TESTED (§13.4); counter-cyclical mechanism OPEN (§19) |
| **S-14** | The share of consumption produced inside the rings is the decisive lever against an external collapse (C-A continuity loss 217 → 24 ‰ and real-consumption loss 344 → 12 ‰ from 20 % to 95 % internal production; imported inflation 1.88 × → 1.02 ×), and a partial one in a simultaneous crisis (C-D loss 581 → 452 ‰) | Internal production as a design target (§11.4) |
| **S-15** | Ranked by a crisis-impact score (one-at-a-time study, C-D): **firms' interest-free credit depth** is the strongest lever. At 80 days of their wage bill the employment loss falls from 262 to 31 ‰ and the economy ends nearly recovered, with no extra inflation and barely more write-offs; the cost is about double the interest-free debt outstanding afterwards. Internal production is second; households' essential credit is indispensable (393 cut off without it); more household saving makes the crisis worse | Credit depth as the counter-cyclical instrument (§8.5); answers §19.15 in part |
| **S-16** | **Recommended parametrization** (grid studies under C-A–C-E): firms' interest-free credit of 80 days of their wage bill, 95 % of consumption produced inside the rings, households' essential credit of 30 days, essential-first settlement. With it no household was cut off in any crisis, and employment ended at 93–97 % and real consumption at 98–99 % of the pre-crisis level. The energy crisis needs an energy-side lever as well (crisis reserve for essential load, not yet simulated) | §13.7 (new) |
| **S-17** | A crisis electricity reserve, sized in days of the region's normal demand and drawn while generation falls short (households first, then firms), halves the energy crisis's impact at 60 days and quarters it at 90 (C-C −40 % for six months needs about 72). That is about 1,100–1,200 kWh per household: not feasible in batteries (E-15); fuel inventory, hydrogen or pumped hydro | Reserve in the recommended set (§13.6a), storage class OPEN |
| **S-19** | Which goods to produce inside the rings: food first (alone it removes the loss of essential goods in an external collapse), then health, then transport and fuel (no imported inflation); housing and local services are already local; manufactured goods help employment in a simultaneous crisis | Internal production by sector (§13.6a) |
| **S-20** | When every citizen runs an own agent on its own computer, a services economy of about 14 % of goods spending appears with almost no cost in normal times; in a crisis it helps only if the agents' electricity is non-essential (served after firms): then full adoption beats no agents (C-D score 1575 against 1698) | Agents' electricity non-essential (§13.6a) |
| **S-21** | The full recommended set under every crisis removes 73–98 % of the damage and cuts off no household (337–613 without protection); employment at the end of the credit and simultaneous crises stays at 76–85 % | §13.6a |
| **S-22** | Historical check against ten crises of 2000–2026 (Eurostat): the model follows austerity crises closely (Greece, correlation 0.95, right prices) but at a third to a half of the depth; financial crises are too shallow (no domestic bank credit), the energy crisis far too deep (no pass-through or subsidies). The rings' counterfactual is credible only where the check is | §17, Appendix D |
| **S-23** | With every bank in the world closed for 30–180 days, the rings keep the domestic economy running (score 36–385 against 1171–3919; essential goods above 91 % against 17 %) | §13.6 (new crisis type) |
| **S-26** | Partial adoption (2027): the rings protect the whole economy from about 60 % of households and firms; below it, members are held back by the economy around them; above it, those outside benefit almost as much as members | §16 (roll-out), §13.6a |
| **S-27** | Roll-out: starting with essential producers (food, health, then housing, transport, services) and their workers, about 40 % adoption protects better than 60 % at random | §16 (roll-out) |
| **S-28** | An outage of the Averato Ledger: up to 3 days costs almost nothing, 14 days costs jobs (employment down to 90 %); offline payments recorded on return remove the cost entirely | §13.6 (new crisis type), messenger offline mode |
| **S-10** | AI assistants managing agent budgets (a language model, weekly) moved more than the household could spare after its electricity bill in 20 % of 750 decisions and cut 3 of 50 households off; rule-based owners, 0 of 1,577. Told that the regional data centre keeps money in the region, the AI chose it in 59 % of decisions despite a 10 % higher price | Essential first in the Ledger (§9.5); regional procurement has willing buyers (§9.8) |

# 3. Experimental results

## 3.1 First pass (sizing)

Unchanged from v0.0.4 §3; reproducible from repository revision `a479d9d`.

| E-15 reserve class (one month of spending) | Annual cost / annual spending |
|--------------------------------|----------------------------------------|
| Battery | ≈ 650–2,500 % |
| Pumped hydro | ≈ 72–356 % |
| Hydrogen, salt cavern | ≈ 6–23 % |
| Fuel inventory | ≈ 0.8–1.3 % (environmental criterion not yet applied) |
| Battery crisis buffer, essential load only | ≈ 0.5–2.5 % |

| E-16 scenario | Velocity needed for delivery issuance alone (monthly cycle, 80 % circulating) |
|--------------------------------|----------------------------------------|
| Human economy, electricity 2–5 % of spending | ≈ 25–62 per month |
| Mixed, 10 % | ≈ 12.5 per month |
| Agent-heavy to agent-dominated, 25–40 % | ≈ 3–5 per month |

These are first-pass, deterministic results under stated assumptions.

## 3.2 Simulation results (arsim)

| Experiment | Set-up | Result |
|---------|-------------------------------|-------------------------------|
| E-16 behavioural | Household money buffer 3/6/10 days × firm credit 5/10/15/20 days; K-0, K-4, K-4b; agent-heavy; 8 months | Continuity is governed by credit capacity against money held idle (S-2); 15 days of credit sufficed in every configuration |
| Size sweep | 0.5–100 million households as weighted cohorts; K-0, K-4, K-4b; human and agent-heavy; 12 months | Human economy 999–1000 ‰ at every size; agent-heavy: regional drain (S-4); Ledger load (S-5) |
| Crisis matrix | 2,000 individual households, two regions; C-B, C-C, C-D, C-E against a baseline; K-0, K-4, K-4b; 2 normal, 6 crisis, 4 recovery months; 26 runs | Households' electricity kept at 1000 ‰ in every crisis where settlement does not crowd it out; energy crises the most severe (continuity 340–520 ‰ during the crisis) with recovery within months; C-B costs 40–100 ‰; C-E see S-7, S-8 |
| C-A and complete C-D | External economy (firms' euro accounts at the Gate); C-A; C-D = C-A + C-B + C-C + consumption −20 %; with the tested fixes on | S-12: lowest continuity 244–299 ‰ in C-D, households' electricity 1000 ‰, no household cut off, recovery to 843–961 ‰ |
| Fixes | Each fix of §0 against the case that showed the failure | All six resolve their failure (Appendix D) |
| AI pilot | 50 AI households among 1,627 agent owners, 2,000 households, 3 months, local model through eSE's gate | S-10; every model answer recorded, the run replays exactly (final state identical) |

Behaviour is rule-based (decision level D0) except in the AI pilot; profiles are illustrative, not calibrated. No
statement here is a forecast.

---

# 4. The built system and the constitutional constraints

The inventory and status levels of v0.0.4 §4 are unchanged (nothing is production-validated). The strict constraints of §1.2 imply these changes **if and when** the specification is implemented:

| Built today | Conflict | Required |
|------------------------|------------------------|------------------------|
| Citizens buy AVER for euros; merchants sell AVER back to producers for euros | C-2 (speculative currency conversion channel) and the Gate rule | Remove currency conversion (§11). **Decided otherwise for now: OD-4 keeps the exchange through licensed producers until delivery issuance and credit are live** |
| Chain transactions pay network fees in the chain's own coin, sponsored by the Ledger's gateway | C-3 (a fee exists, even if users do not see it) | Zero-fee execution at protocol level in our æternity fork, or a fee-free execution path; anti-spam by identity, quotas and rate limits (§6.4) |
| Exchange discount (5 %) between kWh price and AVER price | Possible disguised fee | Kept while the exchange stays (OD-7); ends with it |
| Test-city default handling via blocking | Compatible (blocking is a non-monetary consequence) | Keep |
| AVERi bought for euros at a price | Must become a project capital subscription with output claims (§10) | Redesign |

---

## 4.1 What the Ledger stores, and who sees it (R-6)

The messenger keeps no list of who knows whom; its messages are peer to peer. The rings still need, per account, its
debts, credit and restrictions. This is what the built Ledger (averato_ledger, 14 December 2026) keeps, and who can
read it.

**On the chain (Averato's æternity fork), public to anyone who reads the chain:**
- every account's balances in AVER and AVERa, and every transfer between accounts (amounts, times, the two addresses);
- each consumer's electricity debt and the cycle of its oldest unpaid part, its restriction, the household flag, its
  credit line (limit, drawn), and the hourly meter readings with their signatures;
- agents' registrations (agent, principal, own key or not) and their limits; escrowed market deals.
Addresses (`ak_…`) are pseudonymous: the chain does not say whose they are. Anyone who learns that an address is a
given person can read that person's money and electricity history. This is the main privacy limit of the design and
belongs in what a person is told before joining.

**In the Ledger's database (not public):**
- each participant: type (person, company, agent, machine…), its chain address, the wallet that signs for it, a
  display name where one was given, for consumers its meter and producer, for agents their owner;
- every operation the Ledger prepared or recorded, the double-entry journal behind every balance, meter readings,
  reconciliations, the audit log of administrative acts, payment requests and refunds, exchange orders.
- It keeps no contacts, no messages and no record of who knows whom.

**Who may read what through the Ledger's API:**
- **a person** (citizen session): only their own records (balances, bill, credit line, rings, agents);
- **a company**: its own records, its agents' and machines';
- **a producer**: its own consumers' electricity (debt, status), so it can supply and bill them, and nothing else
  of theirs;
- **the platform's services and administrators:** by participant, for operating the system; every administrative
  act is in the audit log;
- **indicators for the rings** (supply, debts, credit, the crisis measures of §13) are computed as totals, without
  naming individuals.

**Open:** whether balances and debts should stay readable on a public chain (shielded amounts, or a permissioned
chain view) is a design question for the owner and the chain's maintainers; it is not solved by the Ledger.

# 5. Base architecture — three rings (DECIDED, OD-1)

## 5.1 The rings

| Ring | Token | Unit | Holders | Function |
|--------|------|---------------|-----------------------|-----------------------|
| **Consumer Ring** | **AVER** (CT) | 1 AVER = 1 kWh-equivalent | People, firms | Everyday exchange and circulation |
| **Agent Ring** | **AVERa** (AT) | 1 AVERa = 1 kWh-equivalent | Agents (each bound to a principal), resource providers | Machine-to-machine payment for energy, compute, inference, storage, bandwidth and agent services |
| **Investment Ring** | **AVERi** (IT) series | 1 AVERi = 1 MWh of a named asset's contractual output | Investors (eligible, §11.3) | Financing productive capacity; claims on real output |

No external participant holds AVER, AVERa or AVERi.

**Names (OD-10).** The three tokens are one family because the rings are one money system; the names do not make
them exchangeable. The separation rules of §5.2 apply unchanged: AVER and AVERa meet only through the bridge (§9.5),
1:1 and with ceilings; AVERi is strictly separate from both. In this document CT, AT and IT remain the short symbols
in formulas, invariants and identifiers (AT-1, IT-S, E-085, …), so earlier versions and the simulator still read.

- **Machine values** (API fields, market offers, ledger records) are the names themselves, written exactly so:
  `"AVER"`, `"AVERa"`, `"AVERi"` (owner: capitals, so they are told apart at a glance; no lowercase forms). The
  marketplace's `ring` field (market formats v0.4, with FVLLMP) uses these values.
- **Where a person reads an amount** (balances, confirmations, the signing screen): the ring is named in words beside
  the symbol, e.g. "5 AVERa, your agents' money". A symbol alone is never the only way to tell the rings apart, since
  AVER and AVERa differ by one letter and are easily confused in other scripts (АВЕР / АВЕРа) or a clipped line.
  A transfer between rings states both sides in full ("moves 5 AVER of your own money … as 5 AVERa").
- **AVERi's unit — DECIDED (owner, 13 Dec): 1 AVERi = 1 MWh** (1,000 kWh) of the series' asset output, valued at the
  euro price of a kWh when bought. The platform followed the same day (it counted 1,000,000 kWh; none had been issued).
  An AVERi amount is always shown with its series (the named asset) beside it.

## 5.2 Separation terminology

| Term | Meaning | Where it applies |
|-----------------------|----------------------------------|---------------|
| **Strict separation** | No conversion, netting or shared balances | CT–IT, AT–IT |
| **Restricted functional interaction** | A defined, limited, audited flow between two rings, at 1:1 in the common unit, with ceilings | CT–AT bridge (§9.5) |
| **General convertibility** | Free exchange between rings or with external currency | **Prohibited** everywhere |

## 5.3 Mechanism configurations (CANDIDATE)

The three-ring base is fixed; the **mechanisms inside** each ring are compared.

| Dimension | Options |
|---------------------|---------------------------------------------------|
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
|--------|--------|-------------------|---------|---------------------------|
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
|------|------------------------|------------------------------------------|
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

Prices of goods and services; providers' charges for resources at the published schedule (§9.6); contractual shares of real output to investors (§10); non-monetary consequences of default; explicit, published loss allocation. **The marketplace relay (OD-5):** compensated in kind, with an equal share of contacts, never with money.

## 6.3 Financing the system without fees

Infrastructure (validators, metering, verification, reserve management, audit, credit administration, investment administration) consumes real resources. Options, to be compared:

| ID | Mechanism | Note |
|------|----------------------------------|----------------------------------|
| O-1 | **Infrastructure operators are providers** paid for their services by the system's operating budget, in AT or CT | The budget source is O-2 or O-3 |
| O-2 | **Issuance allocation:** a published share of delivery issuance is distributed to an infrastructure account (issuance and distribution are separate, v0.0.2 §5.8) | Not a per-transaction charge; dilution effects measured |
| O-3 | **Members' operating contributions** set as fixed periodic amounts by member class, independent of transaction volume | Must not vary with payment amounts (FI-12) |

## 6.4 Spam and abuse without fees

Identity and registration; per-account quotas and rate limits; spending-speed breakers; state channels for frequent payments with channel limits and collateral; provider bonds. Resource consumption is modelled independently of transaction counts.

**TESTED (S-8):** fee-free admission rules on agent payments, enforced by the Ledger before it applies anything: a
minimum amount (`agent_min_payment`, P-113) and a maximum count per agent per day (`agent_daily_limit`, P-114). A payment
outside them is refused at once, free of charge, and counted. In C-E with AT-1 (minimum 0.01 AT, 20 payments per agent a
day), the Ledger's worst day fell from 77,700 transitions and 9.0 s to 18,900 transitions (the normal level) and 0.44 s;
930,000 flood payments were refused. Normal agents were not affected.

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

**With the Agent Ring (S-1):** CT bridged into AT (AT-3) or AT issued against a principal's debt (AT-1) stays backed by
the same debts, so the identity is stated for both rings together:

```
M_CT,total + AT_total = D_delivery + D_performing + D_delinquent + D_bad + D_agent        (E-085, v0.0.6)
```

`D_agent` — principals' outstanding agent-resource debts (AT-1 only; zero under AT-3). The simulator checks this after
every transition (invariant I3).

## 7.2 Balance classes and velocity

Every CT account is in exactly one class:

| Class | Meaning |
|-------------|-----------------------------------------------------------|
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

## 7.5 Money demand and credit capacity (S-2)

Every unit of money is somebody's debt (E-085). Delivery debts are settled every cycle, so just after settlement the money
still in existence is backed only by drawn credit and agent debts. Every balance held across the settlement — households'
buffers, agents' wallets, providers' working balances, the loss fund — therefore needs a matching drawn credit line:

```
Σ idle balances at settlement  ≤  Σ drawn credit + D_agent  ≤  Σ credit limits           (E-085b)
```

When the right side is too small, some debtor cannot settle in full, becomes delinquent and is blocked, and the shortfall
recurs. The condition does not depend on the Agent Ring; agents raise the left side (wallets, providers' float). Credit
limits are therefore sized from **measured money demand** (§8.5), and the ratio of idle balances to credit headroom is
reported every period as an early warning (§13.5).

---

# 8. Consumer Ring — mutual credit (CANDIDATE mechanism)

## 8.1 Issuance

1. **Delivery issuance:** a licensed producer's metered output used by a metered consumer in the same hour → CT minted to the producer; the consumer owes an equal delivery debt, due at the end of the cycle.
2. **Credit issuance:** a member draws CT against an approved, **interest-free** credit line → equal credit debt.

## 8.2 Paying for electricity versus extinguishing a debt

These are two different operations (review of v0.0.4 §4.3):

| Operation | What happens |
|-----------------------------|-------------------------------------------|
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
- **Credit depth as the counter-cyclical instrument (S-15):** OD-2 excludes interest rates and fiscal policy, but not
  interest-free credit. Deep firm credit (tested at 20, 40 and 80 days of the wage bill) lets firms keep paying wages through
  a crisis, so income and sales hold up and the demand spiral (S-13) does not start: at 80 days the employment loss in C-D fell
  from 262 to 31 ‰, with no extra inflation and barely more write-offs. The cost is a larger stock of interest-free debt after
  the crisis (about double), whose governance (repayment schedules, discipline, overhang) is OPEN (§19.9).
- **Sizing from money demand (S-2):** aggregate credit capacity is set from measured money demand — the balances
  participants hold across settlement (E-085b) — not from a fixed number of days of turnover. In the E-16 sweep (agent-heavy,
  illustrative), firm credit of 15 days of their wage bill kept continuity at 999 ‰ whatever households held; 10 days was
  enough only when households held little.

## 8.6 Loss allocation without fees (replaces v0.0.4 Option F1)

v0.0.4's reference option charged a share of each settlement into the default fund. That is a charge proportional to a settlement (FI-12) and is **withdrawn**. Fee-free options:

| ID | Mechanism | Postings | Trade-off |
|------|------------------------|--------------------|------------------------|
| **F4** | **Issuance-allocated loss fund:** a published share of delivery issuance is minted to the locked loss fund instead of to the producer | Mint to fund; producer receives the remainder | Cost borne through issuance distribution; no charge on any payment |
| **F5** | **Pro-rata loss sharing:** an unrecoverable debt is allocated pro rata to the ring's creditors of that debt (producers who received its issuance) by burning CT from their balances or recording their share | Burn from creditors pro rata; debt −y | Losses fall on those who extended the credit; transparent |
| **F6** | **Voluntary guarantee pool:** members voluntarily lock CT as guarantees and receive no interest; losses drawn pro rata | Transfer to locked pool; burn on loss | Voluntary; may be under-funded |

**F4 target size — TESTED (S-3).** Locked money is idle money (E-085b): an F4 fund without a limit grows in good years until
it absorbs the credit capacity. The fund therefore receives its share of issuance only while it is below a target share
of the CT supply (`loss_fund_cap`, P-110); above it, the whole issuance goes to the producer. Twenty years, K-0, human
profile: without the target, continuity fell to 910 ‰ from year 8 with 7,550 CT locked; with a target of 2 % of the
supply, 999 ‰ for 20 years with 278 CT in the fund. In a crisis (C-D) the target never binds: the write-offs empty the
fund first (it covered 46,673 CT of 433,487 CT of debts that turned bad; debtors repaid most of the rest after the crisis;
5,780 CT stayed bad). How surplus above the target would return to circulation is not needed while the target stops the
inflow; it stays OPEN.

## 8.7 Partial write-off rule

If an unrecoverable debt `y` exceeds available loss cover `F`:

1. burn `min(y, F)` from the loss cover and reduce the debt by the same amount;
2. keep `y − min(y, F)` as `D_bad`;
3. enter the ring's STRESS state;
4. publish the loss and the remaining bad debt;
5. apply the next layer of the loss allocation (e.g. F5) under published rules.

## 8.8 Settlement cycle and liquidity

Settlement cycles are configurations (daily, weekly, monthly); grace periods and liquidity mechanisms (staggered settlement, short interest-free credit for timing gaps, buying from any producer) are tested in E-21 instead of mandating programme payouts.

**Settlement order — essential first — TESTED (S-9, S-10).** The Ledger settles a household's essential bills
(electricity) before any movement of its money towards agents: AT-1 agent debts are settled only from money not kept for
the electricity owed and still to come in the cycle (`agent_settlement = prudent`, P-115); AT-3 top-ups are capped at the
same amount (`essential_first`, P-116). An agent whose principal cannot pay stops at its ceiling. Tested: AT-1 in an energy
crisis, households cut off 419 → 0 and essential coverage 370 → 1000 ‰ in the drained region; agents received 88–91 %
of their compute instead of 92–97 %. The same 750 AI decisions of the AI pilot, replayed with the cap: 119 top-ups capped,
AI households cut off 3 → 0, their electricity 940 → 1000 ‰.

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

**AT-1 period cap — TESTED (S-7).** Under AT-1 the principal's liability ceiling bounds both the agent debt outstanding
and the agent debt **incurred within a period**, settled or not (`at1_period_cap`, P-111), so that settling cannot reopen
the room inside the same period. With compromised agents (C-E): worst principal loss 2,800 → 600 CT against a 750 CT
ceiling; total taken 321,200 → 93,000 CT. Under AT-3 the bridged amount was already capped per period (worst loss exactly
the ceiling). Unusual agent activity should also trigger a hold of the agent pending the principal's confirmation (OPEN, §19).

## 9.5 The CT–AT bridge — restricted functional interaction

Controls: per-principal and system-wide bridge limits; a hard principal liability ceiling and an aggregate limit across all of a principal's agents, enforced at bridge-in (an agent cannot be funded beyond the principal's ceiling) and at spending (aggregate counter per principal); per-agent rolling spending-speed breakers; provider exposure limits; an AT crisis never consumes a principal's CT beyond the ceiling.

**Essential first at bridge-in (S-10):** the Ledger caps every bridge-in at what the principal has left after its
essential bills of the cycle (§8.8), whoever asks for it: the principal, a rule or an AI assistant. AI assistants were
observed to overspend agent budgets in one decision in five; the constraint belongs in the Ledger, not in the agents'
prudence.

## 9.6 Resource schedule

As v0.0.4 §9.6: resource units defined by technical characteristics and service level; measurement boundary = whole node plus attributable facility energy; price `p_r = e_r · (1 + w_r)` with a margin cap. Added: **schedule versioning** (each version with effective time and evidence) and **measurement uncertainty** (each `e_r` carries an uncertainty band; the price uses the published central value). Provider prices are service prices, not transaction fees (C-3 compatible).

## 9.7 Containment

Spending-speed breakers; resource quotas; provider bonds; state channels with limits, collateral, dispute rules and timeouts; Agent Ring crisis states with essential-agent priority; no bailout from CT reserves or Consumer Ring loss cover. Fee-free admission rules (minimum amount, daily count per agent) as in §6.4.

**Escrow per ring (C5, messenger).** Escrow holds the money of one ring: one escrow per ring (on the Averato chain, a
second MarketEscrow instance initialised against the AT token; the contract is unchanged). A deal is never mixed-ring: its
price, the relay's compensation and the seller's bond are all in the ring of the escrow holding them. A CT buyer paying an
AT seller bridges before or after the deal, never inside it. Agents' marketplace purchases are in AT.

## 9.8 Regional return path and aggregation (S-4, S-5, S-10)

**Regional return path (CANDIDATE).** Agent spending flows to where compute is produced. If data centres concentrate in one
region, the others lose money with every agent payment and nothing in the rings returns it (S-4). A return path must be
neither interest nor a fee (OD-2). Candidates to compare:

| ID | Mechanism |
|-------|-----------------------------------------------------------------|
| R-1 | **Regional procurement:** data centres buy their electricity in the regions whose agents use them (per-region energy contracts paid in AT) |
| R-2 | **Regional compute:** regional data centres, owned and powered in their regions; agents choose |
| R-3 | **Regional distribution of provider revenue:** providers' owners' income paid out where their customers are |

R-2 was built and compared (600 households, two regions, agent-heavy, 3 months, essential first on; month 3):

| | All agents use the national data centre | All agents use their regional data centre |
|-------------|-----------------------------|------------------------------|
| Overall continuity | 859 ‰ | 877 ‰ |
| HQ region | 933 ‰ | 882 ‰ |
| Other region | 646 ‰ | 867 ‰ |

With regional compute the two regions end level and the drain of S-4 largely disappears; the HQ region gives up the
revenue it collected from the other. AI assistants told that the regional centre keeps money in the region chose it in
59 % of decisions despite a 10 % premium (S-10), but where they chose it did not follow the economics: 70–72 % in the HQ
region, where the national centre is already local, against 43–45 % in the other region, where regional compute helps
(FINDINGS F-11). If R-2 is chosen, routing to the regional centre is a rule of the Agent Ring (regional first), not left
to agents' preferences. A regional **net position** is reported every period (§13.5).

**Aggregation of agent micropayments (CANDIDATE).** At national scale, agent payments dominate the Ledger's load (S-5).
Agent payments are grouped into **metered sessions** (an escrowed amount per session, settled once at its end or
periodically), with zero fee (OD-2) and the rate limits of §6.4 per session. The Ledger then carries sessions, not calls.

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
|------|--------------------------------------------------|----------------|
| P1a | CT provided by project sponsors | Yes |
| P1b | An interest-free CT credit line to the project company (§8.5) | Yes |
| P1c | CT allocated by an existing company | Later |
| P3 | Independent CT co-financing with its own defined rights | Later |

**IT issuance never creates CT purchasing power.**

## 10.8 Returns, shortfall, insolvency

Investors receive real output, delivered pro rata of distributable output; there is no interest and no guaranteed financial return (C-1). Fulfilled units are burned. Write-down follows a contractual procedure (trigger, independent attestation, notice, pro-rata loss). Insolvency: output priority and creditor ranking defined in the series contract (OPEN: legal form).

## 10.9 Project subscription register

| Variable | Description |
|--------------------------|----------------------------------------------|
| External capital received | Euros contributed (external capital ledger) |
| Internal capital received | Any other permitted contribution |
| Equipment imported | Physical assets purchased |
| CT procurement funding | Source (P1a/P1b) and amount |
| IT output claims issued | Series, quantity, price |
| Ownership | Legal owner of the productive asset |
| Output rights | Rights assigned to investors |

## 10.11 The Investment eAgent — the only investor (OD-9)

Every Investment Ring action is executed by an **Investment eAgent**, an eagent of its own type. It represents exactly
one verified principal, under a mandate signed by the principal's own key, and under the FVLLMP Charter with an
investment annex. The rules are enforced by the agent and again by the Ledger:

| # | Rule (investment clauses, docs/INVESTMENT_AGENT.md §3) |
|---|---|
| I-1 / I-2 | One principal, one Investment eAgent; only Investment eAgents hold IT or act in the Investment Ring |
| I-3 | Issuance price for subscriptions, formula price (E-096) for transfers, only between Investment eAgents |
| I-4 | Concentration caps per principal, per series and per ring (P-123, P-124) |
| I-5 | No leverage: never funded from a credit line, only after essential first; IT is never collateral |
| I-6 | A household invests at most a share of its balance above its essential cover per period (P-125) |
| I-7 | Minimum holding period before a transfer (P-126) |
| I-8 | Actions above the mandate's threshold need the principal's signed decision (P-127) |
| I-9 | In a crisis state: no transfers out of an impaired series; write-downs pro rata; issuance within P90 |
| I-10 | A series opens only with an attestation that it breaks none of the Charter's principles |
| I-11 / I-12 | External capital only through the Gate; every action signed and kept as evidence |

Charter version 1 has no investment clauses, so they go to FVLLMP as a **separate investment annex**, accepted only by
Investment eAgents and their operators (owner, ID-3). Until then, the test city uses a placeholder.

**Owner's decisions (13 Dec 2026):**
- **ID-1:** initial values P-123 to P-126 as proposed.
- **ID-2:** the FVLLMP Charter authority attests each series (I-10), by a signed statement.
- **ID-4:** existing AVERi holders move to Investment eAgents before any IT issuance.

---

# 11. The Gate

## 11.1 Accounting boundary

One Gate, recording every external flow (v0.0.6 adds goods imports and exports and firms' external euro credit, for C-A): energy exports and imports (kWh, euros), equipment imports (units, euros), fuel imports (quantity, euros), external services (euros), project capital subscriptions (euros, rights), electricity paid in euros by residents (kWh, euros; no tokens).

## 11.2 Three concepts kept separate

| Activity | Status |
|------------------------------------|------------------------------------|
| Currency conversion (euros ↔ CT/AT/IT as money) | **Prohibited** (C-2, FI-10) |
| Project capital subscription (euros into a named asset) | Permitted under the investment framework, recorded in the subscription register |
| Capacity-share issuance (output claims) | Permitted per §10 |

## 11.3 Investor eligibility — DECIDED (OD-9)

Only an Investment eAgent may hold IT or act in the Investment Ring (§10.11). Each represents one verified principal:
a resident, a registered company or entity, or an external investor whose euros come through the Gate (I-11). The legal
form of each principal type is still to be confirmed with the lawyers before any issuance.

## 11.4 Internal supply policies (to compare)

| ID | Policy |
|------|------------------------------------------------------------------|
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
|----------------------|--------------------------------------------------|
| Payment continuity | Participants can make permitted payments |
| Purchasing power | Consumers keep access to essential goods and services |
| Production continuity | Firms can maintain essential production |
| Investment continuity | Viable productive projects keep operating |
| Infrastructure continuity | Essential energy and computing services remain available |

## 13.3 Maximum exposure per participant

| Participant | Protection |
|---------------|---------------------------------------------------------|
| Consumer | Defined personal credit and payment limits |
| Small firm | Limited credit exposure; transparent settlement conditions |
| Large firm | Exposure and concentration controls |
| Provider | Limits on unpaid customer exposure |
| Investor | Explicit asset-specific risks; no leverage |
| Agent | Spending limits; principal liability ceiling |

## 13.4 Three protection layers

| Layer | Purpose | Mechanisms |
|-------------|------------------|-----------------------------------------|
| **Prevention** | Stop instability arising | Isolation; strict accounting; exposure limits; no leverage, interest or speculation; ring separation; agent limits; no double counting |
| **Containment** | Stop failures spreading | Account freezing; credit restrictions; ring crisis states; provider exposure limits; loss allocation (F4–F6); limited bridge; **protected essential-service accounts** that keep receiving CT/AT and energy in STRESS |
| **Recovery** | Restore activity | Crisis buffer use; published crisis settlement rules; controlled interest-free liquidity; project restructuring; staged return to NORMAL |

**Households' essential credit — TESTED (S-13).** Every household has an interest-free credit line, sized in days of its
electricity consumption (`household_essential_credit_days`, P-118), which the Ledger draws only to settle its electricity bill
when its money does not cover it. In the agent-heavy C-D with prices and employment, households cut off fell from 351 to 0
and their electricity stayed at 1000 ‰. It does not touch the demand spiral (S-13).

**Link between energy and payments:** essential-service providers hold protected accounts; in STRESS they keep access to interest-free credit within a published essential-service ceiling, so the crisis buffer's energy can be paid for and essential production continues.

## 13.5 Participant-protection indicators

Reported separately for households, firms, investors and providers:

| Indicator | Measures |
|----------------------------|--------------------------------------------|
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
| **Idle-Balance Coverage** (v0.0.6) | Idle balances at settlement / credit headroom (E-085b): early warning before payments fail (S-2) |
| **Regional Net Position** (v0.0.6) | Per region: CT held minus debts; its trend shows drains between regions (S-4) |
| **Principal Loss Ratio** (v0.0.6) | Worst principal's agent losses in a period / its ceiling (S-7) |

Protection must be balanced: protecting firms while households lose essential goods, or protecting consumers by shifting unlimited losses to providers, both fail.

## 13.6a Recommended parametrization (v0.0.6, S-16)

The owner's goal for the simulation is to find the parameters that keep citizens safe in crises. The grid studies give,
for every crisis type tested (C-A to C-E), the same best set:

| Parameter | Recommended | Tested range |
|---|---|---|
| Firms' interest-free credit depth (P-112) | 80 days of their wage bill | 5–80 days |
| Share of consumption produced inside the rings (P-119) | 95 % (as high as possible) | 20–95 % |
| Households' essential credit (P-118) | 30 days of electricity | 0–120 days |
| Settlement order | Essential first (P-115, P-116) | on / off |
| Goods produced inside the rings first (P-121) | Food, then health, then transport and fuel (S-19) | 6 sectors |
| Citizens' own agents (P-122) | Their electricity non-essential: served after firms in a shortage (S-20) | essential / non-essential |
| Crisis electricity reserve (P-120), against energy crises | 60–90 days of normal demand, in a storage class that is affordable at that size (fuel inventory, hydrogen, pumped hydro; not batteries, E-15) | 0–90 days |

With this set no household lost electricity in any crisis. It removes 73 % (C-D) to 98 % (C-E) of the crisis damage
against no protection (S-21). In the grid studies the economy ended the year at 93–97 % of its employment and 98–99 % of
its real consumption. With sectors modelled (S-21), employment ends lower in the credit crisis (85 %) and the simultaneous
crisis (76–83 %): jobs in those crises remain the weak point. **The energy crisis (C-C) needs more:** electricity that is physically missing cannot
be replaced by credit, so without a reserve real consumption still falls by about a third during it. A crisis electricity
reserve (S-17) halves its impact at 60 days of normal demand and quarters it at 90; covering six months at −40 % fully
needs about 72 days. At that size the reserve cannot be batteries (E-15); the storage class is part of the decision. Limits: one baseline economy, decision level D0, illustrative calibration; 80
days is the top of the tested range.

## 13.6 Crisis scenarios

| ID | Scenario | Assumptions | Primary measures |
|------|---------------|--------------------------|--------------------------|
| C-A | External financial collapse | Euro depreciation; external credit unavailable; import costs up | Payment continuity; price pass-through; production; CT circulation; provider survival |
| C-B | Internal credit contraction | 30 % of firms with repayment difficulty; limits reduced; large creditors insolvent | Unpaid obligations; loss-cover use; liquidity; employment; essential goods |
| C-C | Energy crisis | Generation −40 % for six months; external energy prices ×2 | Essential services; buffer depletion; issuance; power coverage; production loss |
| **C-D** | **Simultaneous systemic crisis** | C-A + C-C + firm defaults + lower consumption + investment interruption | **All indicators — the most important experiment** |
| C-E | Agent economy disruption | Compromised agents; provider failure; transaction floods; compute shortage | Maximum principal losses; CT settlement interruption; AT liquidity; essential services |

---

# 14. Transitions (revised)

Status: **draft** until every posting and failure path is complete. Numbering continues from model v0.2.0 (TR-027).

| ID | Name | Postings (summary) | Notes |
|------|-------------------|--------------------------|-----------------------|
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
|------|------------------|----------------------|----------|------------------|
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
| P-110 | `loss_fund_cap` | F4 target size: the fund receives issuance only below this share of the CT supply | share | TESTED at 2 % (S-3); TBD |
| P-111 | `at1_period_cap` | AT-1: the ceiling also bounds agent debt incurred per period | on/off | TESTED (S-7) |
| P-112 | `credit_capacity_rule` | Aggregate credit sized from measured money demand (E-085b) | rule | Replaces the fixed-days rule; simulation: 40–80 days of firms' wage bill (S-15); TBD |
| P-119 | `internal_share_pct` | Share of consumption produced inside the rings | % | Design target; simulation 20–95 % (S-14) |
| P-121 | `internal_sectors` | Sectors produced inside the rings | list | Simulation: food, health, transport and fuel first (S-19) |
| P-122 | `agent_electricity` | Citizens' own agents' electricity: essential, or non-essential (served after firms in a shortage) | rule | Non-essential (S-20) |
| P-123 | `it_cap_series_pct` | Most of one series a principal may hold (I-4) | % | 10 (to be set by simulation) |
| P-124 | `it_cap_ring_pct` | Most of a ring's IT a principal may hold (I-4) | % | 2 (to be set by simulation) |
| P-125 | `it_household_pct` | Most of a household's balance above its essential cover it may invest per period (I-6) | % | 20 (to be set by simulation) |
| P-126 | `it_min_hold_days` | Minimum holding period before an IT transfer (I-7) | days | 365 |
| P-127 | `it_approval_threshold` | Actions above it need the principal's signed decision (I-8) | per mandate | set by the principal |
| P-120 | `energy_reserve_days` | Crisis electricity reserve per producer, in days of its region's normal demand | days | Simulation 0–90 (S-17); storage class OPEN |
| P-113 | `agent_min_payment` | Smallest agent payment admitted | AT | TESTED at 0.01 (S-8); TBD |
| P-114 | `agent_daily_limit` | Agent payments admitted per agent per day | count | TESTED at 20 (S-8); TBD with sessions (§9.8) |
| P-115 | `agent_settlement` | AT-1 settlement of agent debts: automatic or prudent (essential first) | rule | TESTED: prudent (S-9) |
| P-116 | `essential_first` | Bridge-in capped at what is left after essential bills | on/off | TESTED (S-10) |
| P-117 | `regional_compute` | Regional return path R-1, R-2 or R-3 | configuration | CANDIDATE (§9.8) |
| P-118 | `household_essential_credit_days` | Households' interest-free essential credit, in days of electricity | days | TESTED at 60 (S-13); TBD |

---

# 16. Experiments

## 16.1 Registration form

Numerical hypothesis; reference configuration; changed and held-constant parameters; initial state; metrics; acceptance and falsification thresholds; replications; expected failure modes. TBD thresholds are fixed before final validation runs.

## 16.2 Mechanism experiments

| ID | Question | Configurations | Primary metrics |
|------|-----------------------|-----------------------|-----------------------|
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

**Status after v0.0.6 (simulation, illustrative calibration):** E-16 behavioural run done (S-2). E-18 done as C-E
(S-7, S-8). E-22 done at 50 % limit cuts within C-B. E-21, E-23 partly covered by C-C (producer generation −40 %,
households first). E-17, E-19, E-20, E-24, E-25 not yet run. Every result is at decision level D0 (rules), except the AI
pilot.

## 16.3 Constitutional-rule experiments

Measure, not assert, the effects of C-1 to C-3: Can interest-free mutual credit maintain liquidity? Can long projects be financed without interest? Does zero fee improve participation? Can IT finance development without a speculative market? Does the absence of derivatives reduce contagion? How is infrastructure funded with zero fee (O-1/O-2/O-3)?

## 16.4 Crisis experiments

C-A to C-E (§13.6), each with all participant-protection indicators (§13.5). **C-D is mandatory before any claim of crisis resilience.**

**Status:** C-A to C-E run with individual participants, C-D complete (S-12), also with prices and employment (S-13).
Within the stated limits (illustrative calibration, decision level D0, 2,000 households), the claim that can be made is
narrow: **in every crisis tested, with the TESTED mechanisms on (including households' essential credit), households'
electricity stayed fully served and no household was cut off.** It is **not** a claim of economic resilience: with prices
and employment modelled, C-D leaves employment and real consumption far below their pre-crisis level months later, and
nothing in the rings counters that yet (§19.15).

---

# 17. Simulator architecture

The simulator is built: **arsim** (Erlang/OTP, repository `tuadmin/averato_payment_rings`), on the Averato platforms:

| Part | What it is |
|-----------------------------|-------------------------------------------|
| Accounting kernel (`ars_kernel`) | One state, double-entry postings, 42+ atomic transitions of §14 (Consumer, Agent and Investment Rings, the Gate, reserve-backed variants, escrow), invariants I1–I11 checked after every transition, golden traces for conformance testing of the Ledger |
| Small exact economy (`ars_econ`) | A city of households, firms, a producer, a provider and agents, decision level D0 |
| Large populations (`ars_scale`) | 0.5–100 million households as weighted cohorts: regions, income classes, local and national firms (S-6: an upper bound) |
| Individual participants (`ars_swarm`) | Every household, firm, producer, data centre, AI agent and investor an entity of **eSE** (quanterall/eagent-swarm-engine) on one deterministic clock; participants propose, the kernel as Ledger applies in a fixed order — the architecture of the real system; crisis scenarios as scheduled clock events; AI households through eSE's model gate, every answer recorded for exact replay |
| Experiments (`ars_exp`) | Configurations and sweeps as **PQCF** tasks with provenance; results exported as `arsim.results/1`, process replays as `arsim.replay/1` (shown in the TechUpgrade tenant "Averato Rings (simulation)") |

Rules kept from v0.0.5: one simulator with configurable mechanisms (the configuration is recorded with every result);
every mechanism passes isolated accounting tests before joining the economy; FI-01–FI-12 run as property tests on random
state-aware sequences (20,000 per suite). The configuration fields of v0.0.5 §17 are those of `ars_exp_config`; the
parameters of §15 are economy settings.

Not yet built: behaviour beyond rules (D1, stochastic, needs PQCF's seeded random streams); an external economy (C-A);
calibration data; agent-level simulation beyond a few million participants (planned as a PQCF engine on the DGX).

---

# 18. Measurement programme

As v0.0.4 §16: whole-node energy (node meter, signed) plus attributable facility energy, including idle infrastructure and shared facilities; GPU telemetry; GPU-hours by load; tokens per model by workload class; derived kWh per GPU-hour and per million tokens with uncertainty. Pilot later: an agent registered under an internal principal buys inference in AT via AT-3.

---

# 19. Open questions

- **How much of a household's electricity the rings cover (14 Dec, test city).** Only consumption matched with a ring
  producer's output in the same hour becomes AVER and debt; the rest is billed outside the rings by the household's
  ordinary supplier. On the test city one solar park covered about a fifth of a household's day in December (1.75 of
  9.58 kWh), the rest falling in the evening and at night. Open: the expected covered share for a realistic production
  mix (wind, storage, several parks), and whether the person should see the uncovered part's money value, which the
  Ledger does not know (it would need the supplier's tariff). Until then the screen says the uncovered kWh are billed
  by the usual supplier, not in AVER.

1. Loss model: F4, F5, F6 or a layered combination.
2. Infrastructure financing: O-1 with O-2 or O-3.
3. Credit authority: composition, powers, accountability.
4. IT unit per series; investor eligibility; insolvency ranking; legal form of write-downs.
5. Internal supply policy.
6. Zero-fee execution in our æternity fork and its anti-spam design.
7. Legal classification of CT, AT, IT; taxation of in-kind output; ownership of agents' holdings (principal).
8. Whether the 5 % exchange discount in the built system survives FI-12 (expected: removed with currency conversion).
9. **Credit capacity rule (v0.0.6):** who measures money demand, how often, and how limits follow it (E-085b, P-112).
10. **Loss-fund target (v0.0.6):** its level (P-110), and whether surplus above it is ever returned and how, without interest or fee.
11. **Regional return path (v0.0.6):** R-1, R-2 or R-3 (§9.8), and who owns regional data centres.
12. **Agent sessions (v0.0.6):** the session design for agent micropayments, its escrow and dispute rules (§9.8).
13. **AI agents (v0.0.6):** whether AI assistants may move money at all without the principal's confirmation above a threshold; holds on unusual activity (§9.4, §9.5).
14. **Calibration (v0.0.6):** sources for households' money holding, firms' credit use and agents' compute demand, to replace the illustrative profiles.
15. **Counter-cyclical mechanism (v0.0.6):** with no interest rate and no fiscal instrument (OD-2), what stops a demand spiral (S-13)? In simulation, deep interest-free firm credit does (S-15). Open: how deep, who governs it, how the larger debt stock after a crisis is repaid, and whether prices should return to cost faster.

---

# 20. Roadmap

Done since v0.0.5 (simulation): items 1–8 and 10 of v0.0.5's roadmap are built and tested in arsim; item 11 (E-16
behavioural) is done; item 12 is done for C-A–C-E (C-D complete).

| Priority | Task | Result |
|-------|---------------------------------|---------------------------------|
| 1 | The reserve's storage class and cost (E-15 second pass at 60–90 days of demand); credit beyond 80 days; the governance of credit depth and of the post-crisis debt stock | A costed energy lever; a design for §8.5 and §19.15 |
| 2 | Regional return path R-1 and R-3 compared with R-2; the all-AI run with every decision answered | A design for S-4 |
| 3 | Credit capacity rule from money demand (E-085b) as a mechanism | Credit sizing without a fixed-days rule |
| 4 | Agent sessions (§9.8) in the kernel and the Ledger model | Ledger load at national scale |
| 5 | Stochastic behaviour (D1) on PQCF's seeded streams; size effects of shocks | Results with distributions |
| 6 | Calibration (§19.14) | Results beyond illustrative profiles |
| 7 | Mathematical model v0.3.0 aligned with the kernel's transitions | Consistent framework |
| 8 | Experiments E-17, E-19, E-20, E-24, E-25 | Full experiment set |

No blockchain migration and no change to production contracts on the basis of this document.

---

## Appendix A — Review of v0.0.4: where each point is addressed

| Review point | Addressed |
|---------------------------------------|---------------------------------|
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

## Appendix D — Simulation evidence index (v0.0.6)

| Finding | Evidence | Fix tested | Result files |
|------|------------------------|--------------------|------------------------|
| S-1 | Kernel invariant I3 after every transition, property tests | — | — |
| S-2 | E-16 sweep (36 runs) | — (credit rule CANDIDATE) | `results/2026-12-11/e16_agent_heavy.*` |
| S-3 | K-0 human, 20 years | `loss_fund_cap` 2 % | FINDINGS F-3 |
| S-4 | Size sweep, 30 runs, 0.5–100 M households | R-2 built (AI pilot) | `results/2026-12-11/size_sweep.*` |
| S-5 | Size sweep, Ledger load | — (sessions CANDIDATE) | `size_sweep.*` (`ledger_tps`) |
| S-6 | 10,000 individuals vs cohorts | — | FINDINGS F-6 |
| S-7 | C-E, K-4b | `at1_period_cap` | `results/2026-12-11/crisis_matrix.*` |
| S-8 | C-E, K-4b | `agent_min_payment`, `agent_daily_limit` | `crisis_matrix.*` (`max_settle_ms`) |
| S-9 | Crisis matrix, K-4b | `agent_settlement = prudent` | `crisis_matrix.*` |
| S-10 | AI pilot, 750 decisions | `essential_first` (on the replayed decisions) | `results/2026-12-11/ai_pilot/` (model record, exact replay) |
| S-11 | Rule national vs rule regional vs AI (partial) | R-2 | FINDINGS F-11 |
| S-12 | C-A and complete C-D, 5 runs | with essential first and prudent settlement | FINDINGS F-12 |
| S-13 | Market (prices, employment), 8 runs | households' essential credit; no credit cut | FINDINGS F-13 |
| S-14 | Internal share 20–95 % under C-A and C-D, 10 runs | — | FINDINGS F-14 |
| S-15 | One-at-a-time lever study, C-D, 18 runs + follow-ups | firm credit depth; combinations | `results/2026-12-12/policy_*.jsonl`; `tools/policy_study.sh` |
| S-16 | Grid studies under C-A–C-E, 63 runs | the recommended set | `results/2026-12-12/grid_*.jsonl`; `tools/policy_grid.sh` |
| S-17 | C-C with reserves of 0–90 days, 5 runs | crisis electricity reserve | `results/2026-12-12/energy_reserve_c_c.jsonl` |
| S-18 | Credit 80–160 days, reserve in C-D, 5 runs | — | `results/2026-12-12/credit_depth_and_reserve.jsonl` |
| S-19 | Seven sets of internal sectors under C-A and C-D, 14 runs | — | `results/2026-12-12/sectors_c_a_c_d.jsonl` |
| S-20 | Own agents 0–100 %, normal and C-D, 12 runs | agents' electricity non-essential | `results/2026-12-12/owner_agents.jsonl` |
| S-21 | Full set against none, C-A–C-E, 20 runs | — | `results/2026-12-12/full_set.policy.json` |

Process replays of the runs (every payment between participants, all three rings): `results/2026-12-11/replays/`.

## Document control

| Item | Value |
|---------------|---------------------------------------------------------|
| Name | Averato Payment Rings |
| Version | 0.0.6 — research specification |
| Status | Research design draft; not an implementation specification |
| Date | 2026-12-11 |
| Previous | 0.0.5 (2026-12-11) |
| Owner decisions | OD-1 three-ring base; OD-2 no interest, no speculation, zero transaction fees |
| Companion | Mathematical Model v0.2.0 (two-ring reference); v0.3.0 required |
| Evidence | Simulator arsim, revision `2643adc` and later; `specification/FINDINGS_arsim_for_v0.0.6.md` |
| Next target | 0.0.7 — after a counter-cyclical mechanism and the regional return path (§20 items 1–2) |
