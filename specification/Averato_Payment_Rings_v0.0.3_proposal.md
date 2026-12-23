# Averato Payment Rings
## Functional and Simulation Specification

**Version:** 0.0.3 — proposal for discussion  
**Status:** Research design draft. Nothing in this version is final. Every new element is a **candidate to test**, not a decision.  
**Date:** 2026-12-11  
**Previous version:** 0.0.2 (2026-12-06)  
**Companion:** *Averato Rings Economic Mathematical Model*, v0.2.0 (2026-12-10)  
**Prepared by:** Averato engineering (Claude, with the owner), from the review of v0.0.2 and model v0.2.0 on 10–11 December 2026  

---

## Document purpose and status

This version does not replace v0.0.2. It **adds** to it:

1. a review of v0.0.2's reserve design against its own feasibility arithmetic (§2);
2. a description of what is already built and running, mapped to the specification's terms (§3);
3. an analysis of an economy in which AI agents, not people, do most of the transacting (§4);
4. a candidate architecture with **three rings** instead of two, including a new **Agent Ring** (§5–§8);
5. the accounting identities, transitions, parameters and experiments needed to test the candidate in the simulator defined by model v0.2.0 (§9–§12);
6. a measurement programme on Averato's own computers to replace assumptions with data (§13);
7. the open questions for offline discussion (§15).

Where this version and v0.0.2 disagree, **both stay open** until the simulator has compared them. The principle of v0.0.2 and model v0.2.0 still applies: *discover rather than assume.*

Status labels used throughout:

| Label | Meaning |
|---|---|
| **FINDING** | A result of arithmetic or of running the test city; can be checked |
| **CANDIDATE** | A proposed design to be built as a simulator configuration and tested |
| **RETAINED** | An alternative from v0.0.2 or model v0.2.0 that stays in the comparison |
| **OPEN** | A question for the owner, the economists or the lawyers |

All monetary figures marked *approximate* are orders of magnitude for discussion, not sourced market data.

---

## 0. Change summary from v0.0.2

1. **FINDING — a full reserve of stored electricity cannot back the money stock.** v0.0.2's own sizing example implies a reserve costing about 110 years of the economy's total spending (§2.1). The cause is structural: storage capacity costs roughly 1,000 times the value of the energy it holds.
2. **FINDING — issuing money only from energy actually used (the built AVER model) produces too little money** for an economy in which electricity is a few percent of spending (§2.2).
3. **FINDING — a money cannot hold all three energy links at full strength:** an energy unit, energy-bound quantity, and redemption at par (§2.3).
4. **FINDING — in an economy dominated by AI agents, energy becomes a much larger share of total cost**, so an energy unit fits that economy far better than today's (§4).
5. **CANDIDATE — three rings:** Consumer Ring (CT), a new **Agent Ring (AT)**, and Investment Ring (IT), all denominated in energy (§5).
6. **CANDIDATE — the Consumer Ring as energy-denominated mutual credit**, anchored by producers' obligation to accept CT for electricity at par (§6).
7. **CANDIDATE — the Agent Ring:** one token, unit 1 kWh-equivalent; energy, compute, model inference, storage and bandwidth priced in that unit by **measured energy cost**, not by a basket or a market (§7).
8. **CANDIDATE — Investment Tokens as capacity shares:** 1 IT = a share of 1 MWh of the future output of a specific plant or data centre, paid out in kind (§8).
9. **CANDIDATE — the Gate restated:** licensed producers are the only link to euros, through energy exports and equipment purchases; **no euros are converted into any token** (§5.4).
10. **FINDING from the test city — AVER given away must return within the billing cycle**, or consumers cannot settle and the system stalls (§3.3).
11. **New transitions TR-028 to TR-047, parameters, and experiments E-15 to E-21** for the simulator (§10–§12).

---

# 1. Objectives (unchanged) and how this version serves them

The objective hierarchy of v0.0.2 is unchanged:

1. **Monetary and financial isolation**, with strict ring separation;
2. **Crisis resilience** of every ring;
3. **Long-term productive development** through investment and R&D.

This version serves them as follows:

| Objective | What this version adds |
|---|---|
| Isolation | Removes every euro-to-token conversion from the candidate design; makes producers the single, auditable euro boundary; records the one unavoidable bridge (principal → own agent) explicitly as a limited bridge |
| Crisis resilience | Gives agents their own ring, limits and crisis states, so a failure among machines cannot freeze people's payments; replaces an unaffordable full reserve with an affordable, targeted crisis buffer |
| Productive development | Makes Investment Tokens claims on real productive capacity (plants, data centres) that pay out in what they produce, which answers v0.0.2's open procurement and backing-duration questions (§10.7, §5.10 of v0.0.2) |

---

# 2. Review of the v0.0.2 reserve design

## 2.1 FINDING — the stored-energy reserve fails its own feasibility test

v0.0.2 §2.8 gives an illustrative sizing case:

| Input | Value |
|---|---|
| Population `P` | 10,000 |
| Monthly spending per person `S` | €1,500 |
| CT value `v_CT` | €0.15 per CT |
| Reserve per CT `u_CT` | 1 kWh |
| Storage capital cost `c_R` | €200 per kWh |
| Asset life `L` | 15 years |

Which gives:

| Quantity | Value | Comparison |
|---|---|---|
| Money stock (one month of spending) | €15 million = 100 million CT | — |
| Reserve required | 100 GWh | 10,000 kWh stored **per person** — several years of a household's electricity |
| Reserve capital cost | ≈ €20 billion | ≈ **110 years** of the whole economy's spending (€180 million a year) |
| Capital recovery alone | ≈ €1.33 billion a year | ≈ **7 times** what everyone spends in a year |

This is not a calibration issue. The cause is the ratio between what storage costs and what stored energy is worth:

| Storage class | Capital cost per kWh of capacity (*approximate*) | Value of the kWh held | Ratio |
|---|---|---|---|
| Batteries | €100–300 | ≈ €0.15 | ≈ 700–2,000 : 1 |
| Pumped hydro | €10–100 | ≈ €0.15 | ≈ 70–700 : 1 |
| Hydrogen in salt caverns (where geology allows) | ≈ €0.5–2 for the cavern, plus conversion plant | ≈ €0.15 | ≈ 3–15 : 1 plus conversion |
| Fuel inventories (gas, diesel) | ≈ €0.01–0.05 for the tank, plus the fuel itself and power plants | ≈ €0.15 | ≈ 1 : 1 (the fuel's own value dominates) |

A battery earns back its cost by cycling thousands of times. A reserve that must stay full never cycles, so it never earns its cost. Only fuel-type inventories can back money at a cost comparable to the money's own value — which is, in effect, a **commodity standard** (like gold), with fuel or hydrogen as the commodity, and generating plants needed for delivery power.

**Consequence:** stored energy can be an affordable **crisis buffer** for essential services, but not the backing of the whole money stock — except under a commodity-reserve design (§5.6, Candidate A).

## 2.2 FINDING — money issued only from energy used is too small

The system already built and running (§3) issues AVER only when a licensed producer's metered output is used by a metered consumer inside the city in the same hour; the consumer then owes that AVER and settling destroys it.

Strengths, measured against v0.0.2's goals:

- no euros become tokens (isolation);
- supply follows real, metered activity;
- quantity is fixed in **kWh**, not in prices, which avoids the classic flaw of issuing money against invoices whose nominal value rises with prices;
- supply is self-liquidating: every unit is destroyed within its billing cycle.

The weakness is quantity. Outstanding supply is at most about one billing cycle of electricity use. Electricity is a few percent of what people spend (roughly 2–5 %, *approximate*). In the sizing case of §2.1:

| Quantity | Value (*approximate*) |
|---|---|
| Monthly spending | €15 million |
| Electricity at ≈ 4 % of spending | €0.6 million ≈ 4 million kWh a month |
| Money issued from one cycle of energy use | ≈ 4 million CT |
| Money stock the economy needs (one month of spending, at €0.15 per CT) | ≈ 100 million CT |
| Shortfall | ≈ 25 times too little |

Either prices in CT fall to a twenty-fifth (and "1 CT = 1 kWh" then puts electricity far out of line with every other price, so producers would rather export energy for euros), or money must also come from somewhere else (§6).

## 2.3 FINDING — the three energy links cannot all be strong

A money can be tied to energy in three ways:

| Link | Meaning |
|---|---|
| **Unit** | Prices and balances are measured in kWh |
| **Quantity** | Issuance is bound to an amount of energy (stored or delivered) |
| **Redemption** | A holder can turn tokens into energy at par |

The amount of money an economy needs follows **all** of its activity; energy is only part of it. So at most two links can be strong:

- Unit + Quantity + Redemption, all full → the money is too small (flow) or too costly (stock).
- Unit + Redemption, quantity set by credit or policy → workable (§6, Candidates B and C).
- Unit + Quantity, no redemption → v0.0.2's R3 issuance cap; value has no anchor beyond acceptance.

Each candidate in §5.6 states which links it keeps.

## 2.4 What survives from v0.0.2 unchanged

Everything in v0.0.2 about **accounting** survives: three ledgers, atomic transitions, no unexplained residuals, ring separation, energy versus power coverage, crisis states, impairment visibility, role separation for attestation, distribution separate from issuance, pre-registered experiments, and the simulator roadmap. This version changes **what backs the money**, not how it is accounted for.

---

# 3. What is already built and running

## 3.1 Inventory (as of 11 December 2026)

| Component | What it does | Where it runs |
|---|---|---|
| Averato Chain | Own æternity Hyperchain (proof of stake, 3 validators, 3 s blocks), pinned to Averato Clock, a private parent chain; no link to the public æternity network | Live, all nodes on one machine for now |
| Our æternity fork | v7.3.0 plus two changes: a validator cut off from the others stops producing; sync retries after a failed fork-point search | Live |
| AverToken (AVER) | 1 AVER = 1 kWh; transfers only between registered accounts; agents' and machines' spending limits signed by their owner | Live; supply 0 |
| EnergyMint | Creates AVER only from matched, meter-signed hourly readings (producer output used by consumers in the same hour); capacity check; consumer debt per billing cycle; settling destroys AVER | Live; demonstrated on the test city with simulated meters |
| AverEscrow, MarketEscrow | Selling AVER back to a producer; marketplace deals with no administrator | Test city (MarketEscrow), live (AverEscrow) |
| Averato Ledger | Accounts, operations, journal, reconciliation, exchange, payment requests, refunds, agents with their own keys | Live and test city |
| AveriToken (AVERi) | Investment token, 1 AVERi = 1,000,000 kWh at the current euro price, bought for euros, retired when shares are entered | Built and tested; not on the live chain |
| Metering service and producer dashboard | Signed hourly readings; AVER created, sales, programmes, payouts, market price, alerts | Test city |
| Messenger and wallet | P2P, post-quantum encrypted; AVER wallet; marketplace; agents trading through their owner's phone | Live (market on test city) |
| Vending (AVER) | QR payment request, signed paid command to the machine, refunds | Test bench |
| Investment Platform | Projects (each its own variable-capital company), investor checks, payouts, book of partners | Demo mode |

## 3.2 Where the built system conflicts with v0.0.2 and model v0.2.0

| # | Built | v0.0.2 / model v0.2.0 | Status |
|---|---|---|---|
| 1 | AVER backed by energy produced and used | Backing must be stored, deliverable energy; past production is excluded | Resolved by this version's candidates (§5–§6) or by the comparison |
| 2 | Citizens buy AVER from the producer for euros; investors buy AVERi for euros | "The external Gate cannot directly convert fiat into tokens" (model acceptance criterion 6) | The candidate design removes euro-to-token purchases (§5.4) |
| 3 | 1 AVERi = 1,000,000 kWh | 1 IT = 1 MWh = 1,000 kWh | OPEN (§15) |
| 4 | New AVER goes to the producer | Issuance and distribution are separate; producer compensation is one policy among several | OPEN; experiment E-04 of model v0.2.0 |
| 5 | AVERi retired when shares are entered | Investor commitment, project CT budget and real inputs tracked separately | Candidate §8 |

## 3.3 FINDING from the test city — AVER given away must return within the cycle

Between 6 and 10 December 2026, the test city's simulated consumers could not settle their energy debt for four days, so no new AVER was created. Each cycle, consumers owe **every** AVER that cycle created. The producer had given 6 of 55.38 AVER to a prize programme, and nobody spent them, so the consumers could never buy enough to settle in full.

Lesson for every flow-based or credit-based design: **money given away (programmes, prizes, support) must come back into circulation within the settlement cycle**, or the cycle needs a grace period, or debtors may buy from any producer. The test city now does the last; the first two are design choices (§15).

---

# 4. The AI-agent economy

## 4.1 Assumption

The economy Averato is designed for will be dominated by AI agents acting for people and companies: agents buy and sell services, data, compute and inference from each other, at machine speed, in very small amounts. People remain the principals: they own the agents, answer for them legally, and hold the savings.

## 4.2 What agents need to work

| Input | Notes |
|---|---|
| Energy | Every computation ends as heat; physics sets a minimum energy per operation that chips can approach but never beat |
| Compute | Chips, measured in GPU-hours; in cost terms, energy plus hardware wear |
| Model inference | Priced per million tokens; quality differs by model |
| Memory, storage, bandwidth | Commodities, falling in price |
| Data, and rights to use it | Copyable; valuable while exclusive or fresh |
| Trust | Verified identity, reputation, attestations from others |
| A principal | A legal person who answers for the agent |
| Physical access | Robots, land, logistics — for actions in the real world |

## 4.3 Which of these can store value?

Five tests: durable, scarce, verifiable, interchangeable, cheap to hold.

| Candidate | Durable | Scarce | Verifiable | Interchangeable | Cheap to hold | Verdict |
|---|---|---|---|---|---|---|
| Energy (kWh) | Only if stored, at high cost | Yes, physically | Yes, by meters | Mostly (time and place matter) | No (§2.1) | **Best unit**; poor as a stored asset |
| Compute (GPU-hour) | No — an idle hour is gone | For now | Hard to prove useful work | No — chip generations differ | Hardware ages in 3–5 years | Good for paying; bad for saving |
| Model tokens | No | No — roughly 10× cheaper a year at equal quality (*approximate*) | Partly | No — models differ | n/a | A price list, not money |
| Model weights, data | Copies are free | Only while exclusive | Partly | No | Lose value as they age | Assets, not money |
| Reputation, identity | Yes | Yes | Yes | No — cannot be transferred | Yes | Collateral, not money |
| **Claims on productive capacity** (plants, data centres) | Yes, for the asset's life | Yes | Yes — metered output | By output type | Yes — they produce while held | **The store of value** |

Everything an agent consumes is perishable or keeps getting cheaper: an unused GPU-hour disappears; model tokens get roughly ten times cheaper a year (*approximate*); computation per kWh roughly doubles every two to three years. Under all of it sits one floor: **energy**.

## 4.4 FINDING — energy becomes a larger share of cost as agents dominate

Today energy is roughly 10–15 % of a data-centre GPU's lifetime cost (*approximate*: a 700 W chip draws about 20 MWh over four years including cooling, against a purchase price of tens of thousands of euros). Chip cost per computation falls faster than energy cost, so energy's share of the cost of computation keeps rising. And in an agent-dominated economy, computation is most of the activity.

**Consequence:** the quantity problem of §2.2 shrinks as agents dominate. The more of the economy is computation, the closer energy comes to measuring the whole economy, and the more nearly an energy-based money stock is the right size.

## 4.5 Implications for the design

1. The **kWh is the right unit of account** for an agent economy: an agent's budget in kWh buys a predictable amount of work, and more each year as efficiency improves.
2. **No compute or token unit should be money**: they lose value too fast and are not standard.
3. **Savings belong in productive capacity**, not in idle stocks of energy or in perishable compute.
4. **Agents need their own rules**: speed, spam and runaway risks are of a different kind from people's (§7.1).

---

# 5. CANDIDATE architecture: three rings, one unit, one boundary

## 5.1 Overview

| Ring | Token | Unit | Holders | Job |
|---|---|---|---|---|
| Consumer Ring | CT | 1 CT = 1 kWh-equivalent | People, firms | Everyday payments |
| **Agent Ring** | **AT** | **1 AT = 1 kWh-equivalent** | **Agents (bound to a principal), resource providers** | **Paying for energy, compute, inference, storage, bandwidth and agent services** |
| Investment Ring | IT | 1 IT = a share of 1 MWh of a named asset's future output | Investors, project escrows | Store of value: shares in plants and data centres |

All three use energy as the unit, so prices compare directly across rings. Ring separation is kept in accounts, balances, backing and crisis states; the single permitted link between CT and AT is defined in §7.6.

## 5.2 Which energy links each ring keeps (§2.3)

| Ring | Unit | Quantity | Redemption |
|---|---|---|---|
| CT (Candidate B) | kWh | From metered delivery **and** turnover-based credit | At par for electricity, at the holder's own meter, for actual use |
| AT | kWh | From metered resource delivery to agents | Accepted at par by providers for resources at the published schedule |
| IT | MWh of a named asset's output | Fixed by the asset's expected output | In kind: the asset's output, as it is produced |

## 5.3 Where stored energy fits

Stored energy becomes a **crisis buffer** for essential services (hospitals, water, communications, essential agents), sized by expected shortfall and duration, not by the money stock. Its cost is then proportionate to the protection it buys (experiment E-15).

## 5.4 The Gate: producers are the only link to euros

**Principle:** no euros are converted into any token, and no token is converted into euros.

Permitted flows:

| Flow | Direction | Through whom | Effect on tokens |
|---|---|---|---|
| Energy exports to the grid at market price | Euros in | Licensed energy producer | None |
| Purchase of imported equipment for a project | Euros out | Project company, funded by investors' euros | None |
| Investors' euros for a project | Euros in | Project company (which is or becomes a producer; OPEN §15) | IT issued as a share of the asset's output, not for the euros (§8.3) |
| A citizen paying their own electricity bill in euros | Euros in | Licensed producer | None — the consumption is simply not settled in CT |
| A provider buying hardware or fuel abroad | Euros out | Compute operator or producer, from its export income | None |

Forbidden in the candidate design (allowed today on the built system, to be removed):

- buying CT or IT for euros;
- selling CT or IT for euros (the built "sell back" through AverEscrow);
- any external participant holding CT, AT or IT.

The Gate remains a channel for external **prices** (energy, hardware), as v0.0.2 requires; this version only removes the **monetary** conversion.

## 5.5 Roles

| Role | Rings | Responsibility |
|---|---|---|
| Licensed energy producer | CT (settlement account), AT (provider account) | Delivers metered energy; accepts CT and AT for electricity at par; exports surplus for euros |
| Compute / inference provider | AT (provider account) | Delivers metered compute and inference at the published schedule; posts a bond |
| Principal (person or firm) | CT | Owns agents, signs their limits, settles their resource debts in CT |
| Agent | AT | Buys resources and services, sells services, within its principal's limits |
| Investor | IT | Holds capacity shares; receives output in kind |
| Project company | IT escrow, CT procurement account | Builds and runs the asset; pays local work in CT |
| Attestor, custodian, policy authority | none | As in v0.0.2 §5.8 |

## 5.6 Candidates to compare

| ID | Consumer Ring backing | Keeps | Main question |
|---|---|---|---|
| **A** | Commodity reserve: fuel or hydrogen inventory plus a battery buffer for delivery power; full redemption | Unit, quantity, redemption | Affordable at the scale, given fossil dependence or geology? |
| **B** | Energy-denominated mutual credit (§6), anchored by par acceptance of CT for electricity | Unit, redemption (end-use) | Does credit with limits and a default fund keep defaults and inflation low? |
| **C** | Managed currency with an energy unit: issuance set to keep the CT price of a reference basket (including electricity) stable; buffer only | Unit | How much trust in the authority does it need? |
| R1–R4 | v0.0.2's stored-reserve regimes | As defined there | RETAINED as comparators |
| RC-1/2/3 | Model v0.2.0's frozen reference configurations | As defined there | RETAINED as the accounting baseline |

The Agent Ring (§7) and capacity shares (§8) are compatible with A, B and C; they are tested with each.

---

# 6. CANDIDATE B in detail — the Consumer Ring as energy-denominated mutual credit

## 6.1 Idea

CT is a kWh-denominated clearing unit among the city's participants. It is created in two ways, both as **credit with a matching debt**, and destroyed when the debt is settled:

1. **Delivery issuance** (as built): when a licensed producer's metered output is used by a metered consumer in the same hour, CT is created for the producer and the consumer owes the same amount, due by the end of the billing cycle.
2. **Credit lines**: each member (firm or person) may draw a kWh-denominated overdraft, sized by its verified turnover and history, and repays it within its cycle. This supplies the rest of the money the economy needs (§2.2), as business currencies such as WIR (Switzerland, since 1934) and Sardex (Sardinia, since 2009) do.

## 6.2 Value anchor

Every licensed producer must accept CT for electricity **at par (1 CT per kWh)**, for actual use at the holder's own meter. Consequences:

- CT has a value floor: it always buys electricity at par.
- No run is possible: redemption can go no faster than the city consumes electricity; there is no stock to drain.
- The power coverage needed is the city's normal load profile, not a redemption peak.

## 6.3 Limits and defaults

- Credit limits per member, set by turnover and history; reviewed each cycle.
- Blocking: a member with unsettled debt from an earlier cycle cannot draw new credit or receive new delivery issuance (as EnergyMint already does for energy debt).
- **Default fund**: a small share of each settlement (parameter `f_default`) funds losses from members who fail; a loss is written off against the fund by an explicit transition (TR-033), never hidden.
- Concentration limits: no member's credit above a share of total credit.

## 6.4 Money quantity

Outstanding CT = outstanding delivery debts + drawn credit lines − default-fund holdings. The credit-line total is the policy lever; its rule is an experiment dimension (E-16): fixed multiple of turnover, target velocity, or target CT price of the reference basket.

## 6.5 Settlement cycle and circulation

- Cycle length `cycle_CT` (the test city uses 24 hours; a real system is more likely a month).
- Grace period `grace_CT` before blocking (OPEN; the test-city finding of §3.3 argues for one).
- Programmes that give CT away must pay it out within the cycle (rule or incentive; OPEN).

## 6.6 Relation to the built system

EnergyMint already implements delivery issuance, debt per cycle, blocking and settlement; the test city added buying from any producer. Credit lines, the default fund and par acceptance at the meter are new.

---

# 7. CANDIDATE — the Agent Ring (AT)

## 7.1 Why a separate ring

Agent payments bring threats that the Consumer Ring is not built for:

| Threat | Example |
|---|---|
| Machine speed | Thousands of tiny payments per second, against a few a day for a person |
| Runaway agents | A faulty or hijacked agent spends in seconds what a person spends in a month |
| Spam | Zero transaction fees cannot stop it |
| Contagion | A failure among agents must not freeze people's payments |

A separate ring gives agents their own limits, circuit breakers and crisis states.

## 7.2 One unit, not a basket

A basket token (1 AT = x kWh + y GPU-seconds + z model tokens, like the IMF's SDR) is **rejected**, for four reasons:

1. The parts lose value at very different speeds (model tokens ≈ 10× cheaper a year, computation per kWh doubling every two to three years, energy roughly level, *approximate*). Within a few years the basket's value would be mostly energy, and it would need constant rebalancing, which invites gaming.
2. The parts are not standard: chip generations and models differ.
3. The parts cannot all be verified: energy is metered; compute and inference are mostly reported by the seller.
4. Several resource tokens would create markets between them, and with markets the speculation the rings exist to prevent.

Several separate resource tokens are rejected for reason 4.

## 7.3 Definition

**Unit:** 1 AT = 1 kWh-equivalent.

**Holders:**

- **agent accounts**, each bound to one principal who signs its limits (built for AVER agents);
- **provider settlement accounts** for energy, compute, inference, storage and bandwidth providers.

No person or firm holds AT. An agent never holds its principal's savings.

## 7.4 The published resource schedule

Every resource class has a published, versioned price in AT. The price is anchored to **measured energy**:

```
p_r  =  e_r × (1 + w_r)                  (E-082, proposed)

  p_r : price of one unit of resource r, in AT
  e_r : measured kWh per unit of r on that provider's equipment (meter evidence, §13)
  w_r : hardware-wear factor for r — hardware cost per unit, expressed in kWh-equivalents
        at the reference kWh price, divided by e_r

  Constraint:  p_r ≤ (1 + m_cap) × e_r × (1 + w_r^ref)        (E-083, proposed)
  m_cap  : maximum provider margin over the basis
  w_r^ref: the published reference wear factor for r's class
```

| Resource | Unit | Price basis | Proof of delivery |
|---|---|---|---|
| Electricity | kWh | 1 AT by definition | Signed meter readings (built) |
| Compute | GPU-hour, by chip class | Measured kWh per GPU-hour × (1 + wear) | Node meter plus provider's signed usage receipt |
| Model inference | 1 million tokens, by model | Measured kWh per million tokens on that model × (1 + wear) | Provider's signed receipt; spot checks by re-running samples |
| Storage | GB-month | Measured kWh × (1 + wear) | Provider receipt; audit challenges |
| Bandwidth | GB | Measured kWh × (1 + wear) | Provider receipt |
| Data and agent services | Per call or per task | Set freely by the seller | Escrow until the buyer accepts (as MarketEscrow does) |

As chips become more efficient, measured `e_r` falls, so prices fall: AT buys more work each year while staying stable in energy terms. The wear factor carries the one external price channel (hardware bought abroad), which the Gate measures as v0.0.2 requires.

## 7.5 Issuance and destruction

- **Issuance:** AT is created only when a provider delivers metered resources to an agent (TR-037). The agent's principal then owes the same amount in the Consumer Ring.
- **Destruction:** when the principal settles that debt in CT (TR-038), the AT is destroyed.
- **Between agents:** an agent may pay another agent for a service from what it holds, within its limits (TR-039). AT moves; supply does not change.

This mirrors delivery issuance in the Consumer Ring (§6.1), so the Agent Ring needs no stored reserve.

## 7.6 The bridge between CT and AT — stated explicitly

Agents work for people, so people's CT must ultimately pay for their agents' resources. **Full separation is impossible.** The two rings meet at settlement: a principal settles their own agent's resource debt in CT. Because both rings use the same unit, the bridge is 1:1 at fixed terms, and it is limited:

- it runs only from a principal to **their own** agent's debt;
- it is capped by the limits the principal signed;
- AT earned by an agent from other agents can be used only inside the Agent Ring, or credited against its own principal's future agent debts; it can never be withdrawn to an outsider's CT;
- the bridge has its own rate limit (`bridge_AT_max` per principal per period).

In model v0.2.0's terms this is a **P2-type restricted bridge** and must be reported as such, never as strict separation (model v0.2.0 §0.8).

## 7.7 Very frequent payments: state channels

æternity has state channels: two parties pay each other off the chain as often as they like and settle the net result on the chain. An agent and its inference provider open a channel (TR-040), pay per call inside it, and settle periodically (TR-041). Very frequent payments then cost the chain almost nothing, which also answers spam.

## 7.8 Protection

- **Limits** per payment, per day and per period, signed by the principal (built).
- **Spending-speed breaker:** an agent spending faster than `velocity_AT_max` is frozen until its principal confirms (TR-042).
- **Provider bonds:** a provider caught over-reporting usage loses its bond (TR-043).
- **Agent Ring crisis states** (NORMAL, WATCH, STRESS, EMERGENCY, as in v0.0.2 §8.2): during a compute or energy shortage, essential agents (health, safety, infrastructure) are served first, by a published priority list.
- **No bailout:** an Agent Ring crisis is never fixed by creating AT or by drawing on CT reserves or the CT default fund.

## 7.9 Savings

Agents keep only working balances, capped at `cap_AT_balance` (for example a few days of the agent's typical spending). Long-term value for the principal sits in capacity shares (§8). Balances stay small anyway, because the resources AT buys keep getting cheaper.

---

# 8. CANDIDATE — Investment Tokens as capacity shares

## 8.1 Idea

1 IT = a share of **1 MWh of the future output of a specific, named asset** — a solar park, a battery, a wind turbine, or a data centre (output measured in MWh of energy delivered, or in compute delivered, converted to MWh-equivalent by the published schedule of §7.4).

The backing is the **asset itself**, which produces while the share is held. No idle reserve is needed, so v0.0.2's problem of reserve immobilised for years (v0.0.2 §5.10) disappears.

## 8.2 Payout in kind

As the asset produces, each IT holder receives its share:

- for an energy asset: electricity credited at the holder's own meter (as community energy cooperatives do — Dutch "zon-aandelen", German "Bürgerenergie");
- for a compute asset: compute or inference credited to the holder's agents in the Agent Ring, at the schedule.

An IT unit is **fulfilled** when the asset has delivered its 1 MWh share, and is then burned (TR-046). Rings stay separate: IT never becomes CT; it turns into physical output.

## 8.3 Funding and procurement (answers v0.0.2 §10.7 for this candidate)

1. Investors bring **euros** to the project company through the Gate (§5.4). The euros buy imported equipment directly.
2. The project company issues IT for the asset's expected lifetime output, to the investors, in proportion to their contribution (TR-044). IT is issued **for a share of output**, not for the euros.
3. Local work and materials are paid in **CT** by the project company, from its own CT account — model v0.2.0's **P1**.
4. The finished asset becomes a licensed producer or compute provider; its output inside the city creates CT or AT under §6 and §7; its exports earn euros.

## 8.4 Risk and returns

- Output can fall short (weather, failure, obsolescence): IT holders bear that risk; shares are fulfilled later or partly (explicit write-down transition, TR-047).
- No interest: the return is the output itself (model v0.2.0 §7.8).
- Transfer of IT between investors is allowed inside the Investment Ring; no secondary market with outsiders.

## 8.5 Relation to the built system

AVERi (1 AVERi = 1,000,000 kWh at the current euro price, bought for euros, retired when shares are entered) would change: denomination (OPEN §15), issuance for output share rather than euros, payout in kind, fulfilment instead of retirement on entry.

---

# 9. Accounting identities (proposed additions)

To be added to model v0.2.0 §2 and §4, with equation IDs continuing from E-081.

```
E-084  CT supply (Candidate B)
       M_CT,t = D_deliv,t + L_drawn,t − F_def,t
       D_deliv : outstanding delivery debts (energy used, not yet settled)
       L_drawn : drawn credit lines
       F_def   : CT held in the default fund

E-085  CT default fund
       F_def,t+1 = F_def,t + f_default × Settled_CT,t − WriteOff_CT,t ,   F_def ≥ 0

E-086  AT supply
       M_AT,t = Σ_principals DebtAT_p,t
       (every AT outstanding is matched by a principal's unsettled resource debt)

E-087  AT issuance by delivery
       Mint_AT,t = Σ_r Σ_deliveries p_r × q_r          (q_r: metered units of resource r delivered)

E-088  Bridge flow (CT → AT settlement)
       Burn_AT,t = Settle_CT→AT,t ,   Settle_CT→AT,p,t ≤ bridge_AT_max

E-089  IT per asset
       M_IT,a,t = M_IT,a,0 − Fulfilled_IT,a,t − WrittenDown_IT,a,t
       Fulfilled_IT,a,t = Output_a,t / 1 MWh-equivalent    (delivered share of output)

E-090  Ring separation (strengthened)
       No account holds more than one token type, except provider settlement accounts
       with typed sub-ledgers; the only CT↔AT movement is E-088.
```

New invariants (to add to model v0.2.0 §17):

- every AT is matched by exactly one principal's debt (E-086);
- AT is never created except by metered delivery at the published schedule;
- the bridge never exceeds its limits and never pays a third party;
- IT for an asset never exceeds its declared lifetime output;
- no euro amount appears in any token ledger.

---

# 10. New transitions (proposed TR-028 to TR-047)

To be added to `averato_transition_catalogue` as version 0.3.0.

| ID | Name | Initiator | Preconditions | Postings and state updates | Failure codes |
|---|---|---|---|---|---|
| TR-028 | MeterDelivery | Producer meter + attestor | Producer and consumer meters registered; hour complete; signatures valid | Records matched kWh for the hour | BAD_SIGNATURE, HOUR_REPORTED, OVER_CAPACITY |
| TR-029 | MintCTOnDelivery | Protocol (on TR-028) | Consumer not blocked | Mint CT to producer; record consumer delivery debt | UNSETTLED_DEBT |
| TR-030 | SettleDeliveryDebt | Consumer | Balance ≥ amount | Burn CT; reduce debt; `f_default` share to fund | INSUFFICIENT_BALANCE |
| TR-031 | OpenCreditLine | Policy rule | Member verified; turnover evidence | Set limit | NOT_ELIGIBLE |
| TR-032 | DrawCredit / RepayCredit | Member | Within limit / balance ≥ amount | Mint CT and record debt / burn CT and reduce debt | OVER_LIMIT |
| TR-033 | DefaultWriteOff | Policy rule | Debt overdue beyond `default_after` | Burn fund CT equal to loss; close debt; record loss | FUND_INSUFFICIENT → crisis state |
| TR-034 | RedeemCTForElectricity | Consumer + producer meter | Metered use at holder's meter | Burn CT at par for delivered kWh | NOT_END_USE |
| TR-035 | PublishResourceSchedule | Provider + attestor | Meter evidence for `e_r`; within `m_cap` | New schedule version | OVER_CAP, NO_EVIDENCE |
| TR-036 | RegisterAgent | Principal | Principal verified; limits signed | Agent account bound to principal | NOT_VERIFIED |
| TR-037 | DeliverResourceToAgent (MintAT) | Provider | Agent within limits; schedule in force; metered | Mint AT to provider; record principal's debt | OVER_LIMIT, AGENT_FROZEN |
| TR-038 | SettleAgentDebt (bridge) | Principal | Own agent; within `bridge_AT_max` | Burn principal's CT; burn equal AT from provider settlement | NOT_OWN_AGENT, OVER_BRIDGE |
| TR-039 | TransferAT | Agent | Within limits; not frozen | Move AT agent → agent or provider | OVER_LIMIT |
| TR-040 | OpenStateChannel | Agent + provider | Both accounts valid | Lock AT in channel | — |
| TR-041 | SettleStateChannel | Either party | Co-signed final state, or dispute period over | Net transfer; unlock | BAD_STATE |
| TR-042 | FreezeAgent | Protocol | Spending speed > `velocity_AT_max` | Agent frozen until principal confirms | — |
| TR-043 | SlashProviderBond | Attestor | Proven over-reporting | Bond forfeited to affected principals | NO_PROOF |
| TR-044 | IssueCapacityShares | Project company + attestor | Asset registered; expected output attested; investors' euros received outside the token ledgers | Mint IT for the asset's output to investors | NO_ATTESTATION |
| TR-045 | DeliverShareOutput | Asset meter | Output metered | Credit holders' meters (energy) or agents (compute) pro rata | — |
| TR-046 | FulfilShares | Protocol | Share's MWh delivered | Burn fulfilled IT | — |
| TR-047 | WriteDownShares | Policy rule + attestor | Asset output permanently below expectation | Burn written-down IT; record loss | — |

Gate transitions (records only; no token postings): **GateEnergyExport**, **GateEquipmentPurchase**, **PayElectricityInEuro**. They are recorded so the isolation metrics of model v0.2.0 §9.7 can be computed.

---

# 11. New parameters (proposed)

To be added to `averato_parameter_registry`. All values TBD unless stated.

| ID | Symbol | Meaning | Unit | Status |
|---|---|---|---|---|
| P-083 | `cycle_CT` | Consumer Ring settlement cycle | days | TBD (test city: 1) |
| P-084 | `grace_CT` | Grace before blocking | days | OPEN |
| P-085 | `f_default` | Default-fund share of each settlement | dimensionless | TBD/calibrate |
| P-086 | `credit_rule` | Credit-line sizing rule (turnover multiple, velocity target, price target) | rule | Experiment E-16 |
| P-087 | `credit_max_share` | Maximum credit of one member, share of total | dimensionless | TBD |
| P-088 | `default_after` | Overdue period before write-off | days | TBD |
| P-089 | `e_r` | Measured kWh per unit of resource r | kWh/unit | **Measured** (§13) |
| P-090 | `w_r^ref` | Reference hardware-wear factor per resource class | dimensionless | Measured/calculated |
| P-091 | `m_cap` | Maximum provider margin over basis | dimensionless | TBD |
| P-092 | `bridge_AT_max` | Bridge limit per principal per period | AT/period | TBD |
| P-093 | `velocity_AT_max` | Spending-speed breaker | AT/minute | TBD |
| P-094 | `cap_AT_balance` | Maximum agent working balance | AT, or days of spending | TBD |
| P-095 | `bond_provider` | Provider bond | AT | TBD |
| P-096 | `IT_unit` | Output per IT | MWh-equivalent | OPEN: 1 MWh (spec) vs 1,000 MWh (built) |
| P-097 | `buffer_essential` | Crisis buffer for essential services | kWh, kW | Derived from E-15 |
| P-098 | `share_energy_cost` | Energy share of total economic cost | dimensionless | Scenario input (human vs agent economy) |

---

# 12. New experiments (proposed E-15 to E-21)

To be added to `averato_experiment_registry`. Each must be pre-registered with numeric pass/fail thresholds before it runs.

| ID | Name | Hypothesis | Changed | Primary metrics | Falsified if |
|---|---|---|---|---|---|
| E-15 | Reserve cost sizing across candidates | Only a commodity reserve or a targeted buffer is affordable | Reserve class and size; population | Reserve cost / real output; per person | A full electricity reserve costs < threshold share of output |
| E-16 | Money-quantity sufficiency | Delivery issuance alone is too small; credit lines close the gap without inflation | `credit_rule`, `share_energy_cost` | Velocity needed; CT price index; default rate | Delivery issuance alone clears transactions at stable prices |
| E-17 | Agent Ring under compute deflation | Energy-anchored schedule keeps agent budgets stable in energy terms while compute gets cheaper | `e_r` decline rate, `m_cap` | Work bought per AT over time; provider margins | Agent purchasing power in energy terms drifts beyond threshold |
| E-18 | Runaway agent and spam | Breakers and channels contain a runaway agent without affecting CT | `velocity_AT_max`, channel use | Loss per incident; CT settlement interruption | Any CT settlement interruption |
| E-19 | Capacity shares versus energy-backed IT | Capacity shares fund projects without immobilised reserve | IT design | Projects funded; reserve immobilised; investor losses | Capacity shares fund fewer viable projects at equal risk |
| E-20 | Gate variants | Removing euro-to-token conversion raises isolation without starving liquidity | Gate rules | Model v0.2.0 §9.7 isolation vector; CT liquidity | Liquidity shortfall beyond threshold |
| E-21 | Circulation of given-away money | Without payout-within-cycle or grace, programmes stall settlement | Programme rules, `grace_CT` | Blocked consumers; issuance lost | No stall without the rules |

The agent economy needs a new agent type in the simulator (model v0.2.0 §13.2): **Agent** (bound to a principal), plus **Compute Provider**; and a compute sector in the real-economy ledger.

---

# 13. Measurement programme on Averato's own computers

The resource schedule (§7.4) must rest on measured numbers, not assumptions. Averato already runs AI models on its own DGX nodes and has a metering service that signs hourly readings.

**To measure, per DGX node, hourly, for at least four weeks:**

| Quantity | How |
|---|---|
| Electricity drawn (kWh), total and per GPU | Signed meter readings (metering service), plus the GPU's own power telemetry |
| GPU-hours delivered, by load level | Scheduler records |
| Tokens generated, per model | Inference server counters |
| kWh per GPU-hour, by load | Derived |
| kWh per million tokens, per model and batch size | Derived |
| Idle draw | Derived |
| Cooling overhead (PUE) where measurable | Room or rack meter |

**Then one paid pilot flow:** an external agent (for example FVLLMP's agent) buys inference from a DGX node, paying per call in test units through a state channel, settled through its principal — exercising TR-035 to TR-041 end to end on the test city.

---

# 14. Migration notes for the built system (only if candidates are adopted)

| Built | Change if adopted |
|---|---|
| Exchange: citizens buy AVER for euros; sell back through AverEscrow | Removed; electricity bills may still be paid in euros (no tokens) |
| EnergyMint | Kept as CT delivery issuance; add credit lines, default fund, par acceptance at the meter |
| Agent accounts with own keys and signed limits | Become Agent Ring accounts; add speed breaker, balance cap, bridge |
| MarketEscrow | Used for agent services in AT and goods in CT |
| AVERi | Becomes capacity shares (denomination OPEN) |
| Producer dashboard | Add resource schedule, credit lines, default fund, exports |
| Metering service | Add DGX nodes (§13) |

No live change is proposed before the simulator comparison and the legal review.

---

# 15. Open questions for offline discussion

**Money and backing**

1. Which candidate(s) should be built first as simulator configurations: A, B, C, or all three beside R1–R4?
2. Is a fossil-fuel or hydrogen commodity reserve acceptable at all (Candidate A), given Averato's energy goals?
3. For Candidate B: what credit-line rule — turnover multiple, velocity target, or price target? Who sets limits?
4. Settlement cycle and grace period for the Consumer Ring (test city: 1 day, no grace).
5. Must programmes pay out given-away money within the cycle?

**Agent Ring**

6. Should the Agent Ring exist as a separate ring, or as restricted agent accounts inside the Consumer Ring?
7. Who may be a compute provider, and who attests its measurements?
8. How to verify that compute or inference was actually delivered beyond the provider's receipt (spot re-runs, trusted hardware, reputation)?
9. Values for the margin cap, bridge limit, speed breaker and balance cap.
10. Who legally owns what an agent holds? (The principal, under this proposal — to confirm with lawyers.)

**Investment Ring**

11. IT denomination: 1 MWh (spec) or 1,000 MWh (built AVERi)?
12. Is each project company itself the producer whose plant it builds, or does an existing producer receive investors' euros on its behalf?
13. For compute assets: is output measured in energy delivered or in compute at the schedule?
14. Transfer rules for IT between investors.

**Gate and law**

15. Confirm: no euro-to-token conversion in any ring.
16. MiCA, payment and crowdfunding classification of CT, AT and IT — the legal review.
17. Taxes on in-kind payouts (electricity, compute) to investors.

**Process**

18. Should this proposal become v0.0.3 of the specification, or stay a separate annex until the simulator has results?

---

# 16. Next steps (proposed)

1. Offline discussion of §15; decisions recorded as configuration choices, not code defaults.
2. E-15 (reserve cost) and E-16 (money quantity) as quick calculations over the parameter registry — days, not weeks.
3. DGX measurement programme (§13), four weeks.
4. Simulator prototype MM-1/MM-2 (model v0.2.0 §23) with RC-1 as the baseline and Candidates A, B, C and the Agent Ring as additional configurations.
5. Specification v0.0.4 with the results.

---

## Appendix A — Arithmetic behind §2

**A.1 Stored reserve (v0.0.2 example).** CT stock = P × S / v_CT = 10,000 × 1,500 / 0.15 = 100,000,000 CT. Reserve = 100,000,000 kWh = 100 GWh. CAPEX = 100,000,000 × €200 = €20,000,000,000. Annual spending = 10,000 × 1,500 × 12 = €180,000,000. CAPEX / annual spending ≈ 111. Straight-line recovery = €20 billion / 15 ≈ €1.33 billion a year ≈ 7.4 × annual spending.

**A.2 Delivery issuance.** Electricity share 4 % (*approximate*) of €15 million a month = €0.6 million a month = 4,000,000 kWh at €0.15. CT from one monthly cycle ≈ 4,000,000 CT against ≈ 100,000,000 CT needed: ratio ≈ 25.

**A.3 GPU energy share.** 700 W × 24 h × 365 × 4 years ≈ 24.5 MWh at full load; at ~70 % load and ~1.2 cooling overhead ≈ 20 MWh ≈ €3,000 at €0.15/kWh, against a chip price of €20,000–30,000 (*approximate*): energy ≈ 10–15 % of lifetime cost.

## Appendix B — Glossary

| Term | Meaning |
|---|---|
| CT | Consumer Token, 1 kWh-equivalent |
| AT | Agent Token, 1 kWh-equivalent (new, candidate) |
| IT | Investment Token; in this proposal, a share of 1 MWh of a named asset's output |
| Principal | The person or firm that owns an agent and answers for it |
| Resource schedule | Published, versioned prices of resources in AT, anchored to measured energy |
| Delivery issuance | Creation of tokens when metered resources are delivered, matched by the receiver's debt |
| Mutual credit | Money created as members' credit with matching debts, destroyed on repayment |
| Capacity share | A claim on part of a specific asset's future output, paid in kind |
| State channel | An off-chain payment channel between two parties, settled on the chain |
| Gate | The single boundary between Averato and the euro world |

## Document control

| Item | Value |
|---|---|
| Name | Averato Payment Rings |
| Version | 0.0.3 — proposal for discussion |
| Status | Research design draft; candidates to test |
| Date | 2026-12-11 |
| Previous | 0.0.2 (2026-12-06) |
| Companion | Averato Rings Economic Mathematical Model v0.2.0 |
| Next target | 0.0.4 — with E-15, E-16 and DGX measurement results |
