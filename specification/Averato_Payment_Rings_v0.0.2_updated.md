# Averato Payment Rings
## Functional and Simulation Specification

**Version:** 0.0.2  
**Status:** Research design draft  
**Date:** 2026-12-06  
**Previous version:** 0.0.1  
**Primary objective hierarchy:** (1) isolate the internal monetary system from external monetary and financial contagion while keeping CT and IT strictly separated; (2) protect the integrity and continuity of both rings during crises; (3) stimulate R&D and productive investment that raise productivity, reduce the real cost of goods and services, and support sustainable long-term growth of the real economy.

---

## Document purpose and status

This document defines the first coherent basis for an executable simulation of Averato Payment Rings. It retains the two-ring architecture and strict separation between Consumer Tokens (CT) and Investment Tokens (IT), while specifying the eligible energy-reserve concept, candidate reserve/redemption regimes, the isolation boundary, crisis-protection rules, accounting ledgers, investment lifecycle, and a staged model of R&D-led productivity improvement. Its objective hierarchy is: first, monetary and financial isolation from external systems; second, protection of both rings during crises; and third, long-term productive development through R&D and investment that can lower quality-adjusted real costs and support sustainable real growth.

This is a research specification, not a legal opinion, production deployment design, or proof that the proposed monetary architecture will be economically successful. Parameters marked **TBD** or **experimental** must be tested rather than treated as established facts.

The version number is intentionally **0.0.2**, as requested. The document is a substantive redesign of the working specification, not a claim that all open economic questions have been solved.

## 0. Change summary

The main changes in v0.0.2 are:

1. **An eligible stored-energy reserve replaces cumulative energy production as the backing basis.** The candidate reserve may include stored electricity and other physically stored energy carriers only where a verified conversion path can deliver electricity. Historical production, nameplate generation capacity and unfulfilled future contracts are not reserve assets. The asset mix and redemption semantics remain subject to the feasibility Design Gate.
2. **Reserve is allocated separately to CT and IT.** The same energy lot cannot back both rings or be pledged more than once.
3. **Crisis resilience becomes a primary design goal.** The model introduces ring-specific buffers, crisis states, issuance controls, orderly redemption, and explicit reserve-impairment procedures.
4. **Money, energy and goods use separate accounting ledgers.** The previous requirement that total CT always equal the value of goods inventory is removed as a hard invariant. Goods coverage becomes an observed economic indicator.
5. **Production, consumption, investment projects, storage losses, redemption and external energy acquisition receive explicit transition rules.**
6. **Formal verification is separated from economic validation.** Lean proves accounting and transition properties; simulation tests whether the resulting economy is resilient and productive.
7. **Blockchain implementation is treated as an execution layer.** The intended Proof-of-Stake fork and zero transaction fees are recorded as implementation context, not as substitutes for economic rules.
8. **External monetary and financial isolation remains the first design objective**, but the specification now distinguishes a financial firewall from insulation against external real-energy prices. The Gate is a structural market channel, not merely an occasional shock scenario.
9. **Crisis protection remains the second design objective.** The rings must contain shocks and preserve continuity where physical resources permit; both energy quantity and delivery power are binding constraints.
10. **Productive development remains the long-term growth objective.** The Investment Ring is intended to support R&D, innovation, technology deployment and development projects that can raise productivity and lower quality-adjusted real unit costs over time. Early experiments must not assume that R&D funding automatically creates innovation.
11. **Reserve feasibility is a design gate.** The economic and operational cost of backing, including storage capital, maintenance, degradation, delivery capability, custody and audit, must be compared with the scale of the economy before a reserve architecture is selected.
12. **A layered simulation sequence is adopted.** Begin with a stock-flow-consistent aggregate model and accounting tests; add time-resolved energy and redemption dynamics; build an agent-based model only after the aggregate mechanisms are understood.
13. **Governance and physical attestation are explicit model components.** Blockchain consensus does not independently verify physical energy, meter truth, ownership or custody.

---

# 1. Purpose, goals and system boundaries

## 1.1 Purpose

Averato is a two-ring monetary and economic system in which issuance of CT and IT is constrained by a dedicated, physically stored energy reserve. The system is intended to support everyday exchange and long-term investment while keeping its internal monetary rules, reserves and settlement separate from external monetary and financial systems.

The first objective is **isolation**: Averato should operate as a self-contained monetary circuit, with a narrow and auditable boundary to the outside world. External fiat, debt, credit and speculative financial claims must not directly create, back, convert or control CT or IT. The two internal rings must also remain strictly separated from each other.

The second objective is **crisis resilience**. Isolation is intended to reduce the transmission of external financial crises into the internal monetary system, while ring-specific reserves, buffers and transparent emergency rules address shocks that still reach the real economy.

The long-term development objective is to use the Investment Ring to support research, development, innovation and productive investment that can improve productivity, lower quality-adjusted real unit costs, and expand the real availability and quality of goods and services.

## 1.2 Primary objective hierarchy

### Goal 1 — Monetary and financial isolation

The internal monetary system should be insulated from external monetary and financial systems. In the baseline model:

- CT and IT are not directly convertible into external fiat currencies.
- External fiat is not itself eligible reserve backing and cannot be deposited into a token wallet as if it were energy.
- External loans, bonds, derivatives, margin claims or other financial assets do not count as backing for CT or IT.
- External debt or credit cannot be used to create, leverage or multiply token issuance.
- No external financial institution or market may unilaterally determine CT/IT issuance, redemption or reserve policy.
- External financial flows cannot bypass the Gate defined in §2.7 and the transition rules in §7.2.
- CT and IT remain separate from each other: no direct conversion, cross-ring netting or mixed ordinary wallets.

The intended result is a monetary firewall: a crisis in an external banking, fiat or capital market should not automatically create a run on Averato tokens, alter their reserve accounting, or force the system to expand or contract its supply.

### What isolation does and does not mean

The specification uses **isolation** in two distinct senses. **Internal ring separation** means CT and IT cannot mix or convert into one another. **External monetary isolation** means the Averato monetary system is insulated from outside fiat, debt and financial markets. Both are required; external monetary isolation is ranked as the first overall objective.

For v0.0.2, **isolation means monetary and financial insulation, not total autarky**. It does not by itself prohibit scientific collaboration, information exchange, imports, exports or the purchase of real goods and services from outside Averato. However, any external real-economy interaction must use an explicitly authorised gateway and must not create an unrecorded financial bridge into CT or IT.

The only specified external monetary gateway in this version is the energy Gate: external fiat may be used to acquire a real, eligible energy reserve asset, but the asset becomes eligible only after its physical existence, ownership/custody, conversion path (where applicable), net deliverable quantity, location and delivery power are verified. The fiat payment itself never backs tokens. However, the Gate creates a structural connection to external energy markets: acquisition costs, external energy prices, the value of alternative uses and possible resale/arbitrage can influence internal reserve economics. Therefore, the specification does **not** claim that monetary isolation eliminates external energy-price transmission. This channel must be modelled in every baseline economy that permits external reserve acquisition or redemption.

The mechanics for non-energy imports and exports remain a design issue and must not be improvised by the simulator.

Isolation cannot protect the system from every physical shock. A disruption to imported components, food, medicines, fuel, energy equipment, logistics or external demand may still affect real production and availability. Such exposure must be measured and stress-tested separately from financial contagion.

### Isolation dimensions

The simulator and later implementation must distinguish:

1. **Monetary isolation:** no direct fiat/CT/IT convertibility and no external fiat denomination of token supply.
2. **Financial isolation:** no external borrowing, leverage, derivative exposure or rehypothecated claims used to support token issuance or ring liquidity in the baseline design.
3. **Reserve isolation:** only eligible physical energy under approved custody and audit counts as backing; external financial assets and promises do not.
4. **Settlement isolation:** external interactions occur only through declared, auditable gateway accounts and transitions.
5. **Internal ring separation:** CT and IT remain distinct in accounts, transfers, backing and settlement.
6. **Operational dependency transparency:** reliance on external infrastructure, custodians, suppliers, equipment and validators is measured; it is not misrepresented as monetary isolation.
7. **External real-price exposure:** external energy prices, conversion costs, import restrictions and resale opportunities are measured as a structural channel wherever the Gate is used.

These are design assumptions for the baseline model. Later experiments may relax individual assumptions one at a time to measure the consequences, but they must not silently change the baseline. Isolation means the external financial system cannot directly create, redeem, leverage or control Averato tokens; it does not mean that real goods, energy, technology or supply-chain costs are independent of external markets.

### Goal 2 — Crisis resilience and continuity

Averato should protect the integrity and continuity of each ring during economic and physical crises. It should absorb shocks where possible, stop unsafe issuance before reserve backing is compromised, preserve ring separation, and provide predictable rules for stress and recovery.

The model must distinguish a crisis that originates outside the financial perimeter from a physical or economic shock that affects the real economy inside the perimeter. The first should be contained by isolation rules; the second requires reserve, supply, liquidity and continuity measures.

### Goal 3 — Long-term productive development

The Investment Ring should channel capital into research, development, innovation and deployment projects that improve productive capabilities. Successful projects should be capable of reducing the real resource cost of producing goods and services, improving quality, expanding supply, and increasing the economy's capacity to sustain a growing Consumer Ring.

### Supporting system goals

The model must:

- Back every outstanding CT and IT unit with a separately allocated quantity of eligible energy reserve.
- Prevent double allocation, double pledge, or undisclosed reuse of the same reserve energy.
- Keep Consumer and Investment Rings separate in issuance, balances, transfers and settlement.
- Maintain transparent, auditable accounting during normal operation and crises.
- Support ordinary transactions without requiring the money stock to equal the value of current goods inventory.
- Model production, consumption, investment, storage and project lifecycles sufficiently to test economic outcomes.
- Make parameters explicit so the model can be scaled from a small community to a large economy.
- Support machine-checked verification of core accounting properties and reproducible simulation experiments.
- Measure whether successful innovation reduces quality-adjusted real unit costs, improves energy/material/labour productivity, raises quality or resilience, and expands real output.
- Encourage sustainable growth in the real scale and usefulness of the Consumer Ring without treating unlimited growth of token supply as a goal.

## 1.3 Crisis-resilience goals

The system should seek to:

1. Preserve full reserve backing under normal operation.
2. Maintain essential settlement and access to essential goods and services during stress, subject to actual physical availability.
3. Avoid panic-driven or discretionary issuance of unbacked tokens.
4. Prevent a crisis in one ring from automatically contaminating the other ring.
5. Use pre-defined, transparent rules for issuance pauses, reserve drawdown, redemption queues and recovery.
6. Avoid forced liquidation of long-term projects solely to meet short-term liquidity demand, where this can be done without violating reserve or contract rules.
7. Make any reserve impairment visible immediately rather than concealing it through accounting changes.
8. Preserve the continuity of critical, already-committed R&D and development projects where feasible, especially projects that improve energy efficiency, storage, essential-goods resilience or critical infrastructure. Crisis protection must not override reserve backing, physical resource limits or valid project contracts.

**Important limitation:** Energy backing cannot guarantee stable purchasing power, full employment, continuous electricity supply, or the survival of every firm or project. Those outcomes depend on productive capacity, logistics, market behaviour, governance and the severity of shocks. The model must measure these outcomes rather than promise them.

## 1.3.1 Meaning of sustainable ring growth

In this specification, **growth of the Consumer Ring** does not mean increasing CT supply without limit. CT issuance remains constrained by eligible, physically stored reserve energy and the ring's coverage policy. The primary growth objective is growth in the Ring's real economic capacity and usefulness, measured through: (a) quality-adjusted goods and services available; (b) real output and value added; (c) productive capacity and productivity; (d) real purchasing power and affordability; (e) reliable transaction activity and participation; and (f) the ability to maintain essential supply during shocks.

The Investment Ring is intended to help create this growth by financing productive knowledge, technology, infrastructure and capital. A successful productivity improvement may allow more or better goods and services to be produced from the same or fewer real inputs. It does **not** automatically justify additional CT issuance: monetary issuance remains governed exclusively by the energy-reserve rules. Nor does a reduction in production cost guarantee that market prices will fall; the simulator must model competition, markups, market power, scarcity and the extent to which cost savings are passed to consumers.

The target is a **positive long-run trend**, not uninterrupted growth in every period. Temporary contractions, failed research projects and crisis periods are possible and must be represented honestly.

## 1.4 Non-goals for v0.0.2

- Full legal, regulatory, tax or accounting treatment.
- Production smart contracts or a live monetary deployment.
- Derivatives, leveraged trading or complex secondary markets.
- A final governance constitution or dispute-resolution system.
- A fully detailed national electricity-grid simulator.
- A complete answer to every CT/IT investment-settlement question (see §10.7).

## 1.5 Model boundary

The initial simulator represents an economy with Consumers, Firms, Investors, Energy Providers, energy reserve assets, a Reserve Custodian, independent meter/asset attestors, a Monetary Policy Authority, investment projects and an external sector. The external sector must include energy suppliers and market participants whose behaviour can create price transmission or arbitrage incentives.

The economic model uses monthly periods initially, but the reserve and delivery model must be time-resolved from the first crisis/redemption prototype. The recommended architecture is an hourly energy and power module coupled to a monthly stock-flow-consistent economic model. A monthly average alone is insufficient to model peak discharge constraints, redemption runs, location mismatch or short-duration reserve liquidity shocks.

---

# 2. Units, definitions and core concepts

## 2.1 Tokens and denominations

| Token | Symbol | Energy denomination | Primary role |
|---|---:|---:|---|
| Consumer Token | CT | 1 CT = 1 kWh-equivalent of allocated eligible reserve | Everyday exchange in the Consumer Ring |
| Investment Token | IT | 1 IT = 1 MWh = 1,000 kWh-equivalent of allocated eligible reserve | Long-term investment allocation in the Investment Ring |

The conversion constant is:

\[
\kappa = 1000
\]

The energy denomination is a reserve-accounting reference. It does **not** make CT and IT directly convertible. One IT is not exchangeable for 1,000 CT unless a future version explicitly changes the ring-separation rule.

For the simulator, quantities should use exact integer subunits (for example Wh-based reserve units and token micro-units) or rational arithmetic. Floating-point rounding must not create reserve or tokens.

## 2.2 The Consumer Ring

- CT is the medium of exchange for ordinary goods and services.
- Consumers and Firms may hold CT.
- CT may be transferred between eligible Consumer Ring wallets and approved CT settlement accounts.
- CT issuance is limited by the amount of energy reserve allocated to the Consumer Ring and its reserve policy.
- Whether CT carries a par redemption right, a rate-limited/end-use redemption right, or no unconditional redemption right is determined by the selected reserve regime (§2.8). Any enabled physical redemption follows explicit delivery, power, location and queue rules; the token denomination alone does not create an immediate delivery promise.

## 2.3 The Investment Ring

- IT is used for long-term investment allocation and project lifecycle accounting.
- Investors may hold IT.
- Project escrow and project registry accounts may hold IT as restricted system accounts; they are not ordinary mixed-token agent wallets.
- IT cannot be directly converted into CT and cannot be used to make an ordinary CT payment.
- The full operational route by which IT-backed investment commitments procure goods and services from CT-only Firms remains an explicit design issue (§10.7). The simulator must not invent an undisclosed conversion mechanism.

## 2.4 Energy reserve: normative definition and unresolved architecture

The **Energy Reserve** is a verified stock of energy that is physically present, legally controlled, independently measured, operationally available and capable of being converted into electricity and delivered at a specified meter boundary, location, power level and time window. It is not the same as cumulative historical energy production, installed generation capacity or a forecast of future generation.

An eligible reserve lot must satisfy all of the following:

1. Its physical quantity and quality are independently measurable.
2. The system or an approved custodian has enforceable control, title or an equivalent non-duplicated right to use it for the reserve purpose.
3. It is not consumed, sold, exported, pledged, assigned to another claim or otherwise unavailable.
4. There is an identified and operable conversion path to deliver electricity (where the stored form is not already electricity).
5. Net electric output, conversion losses, parasitic loads, delivery losses, outages, location and discharge-power limits are conservatively assessed.
6. It is allocated to exactly one reserve lot/compartment, with an auditable history.

### Eligible reserve classes to evaluate

The reserve feasibility study must compare, rather than assume equivalence between, at least:

- **Stored electrical energy:** batteries and other electrochemical or electrical storage.
- **Pumped-hydro or other gravitational storage:** only the measured stored potential energy that can be converted by available generation equipment, after water, head, turbine, generator, environmental and transmission constraints.
- **Hydrogen and other stored chemical energy carriers:** only the net electricity deliverable through identified, available conversion equipment, with conversion and auxiliary-energy losses applied.
- **Fuel inventories:** only physically held and unencumbered fuel with a verified conversion plant, operating permissions, fuel quality and deliverable power; gross thermal energy is not counted as electric reserve.
- **Other stored energy forms:** only after a documented conversion, custody, measurement and deliverability assessment.

Each class requires its own conservative haircut and availability model. The same stored energy cannot be counted once as a fuel/hydrogen/water inventory and again as the electricity it may later generate. Sustainability, emissions, safety and environmental constraints should be reported as separate asset attributes and may be used as eligibility filters by policy.

The following do **not** count as reserve in the base model: cumulative historical electricity generation; installed generation capacity; future wind/solar output; forecasts; unfulfilled power-purchase agreements; uncollateralised supply promises; energy already delivered or consumed; or energy already pledged to another monetary or contractual claim.

### Denomination is not, by itself, a redemption promise

`1 CT = 1 kWh-equivalent` and `1 IT = 1 MWh-equivalent` are reserve-accounting denominations in the current design. They do not, on their own, specify whether a holder has an unconditional right to receive electricity at par, whether redemption is rate-limited, or whether the reserve operates as an issuance cap without a holder redemption claim. Those are distinct monetary contracts and must be selected through the Design Gate in §14 and the open decisions in §16.

The specification therefore does not yet declare full, immediate, universal par redemption to be the only acceptable architecture. It requires the simulation to compare the candidate backing/redemption regimes in §2.8 before the first prototype is treated as economically representative.

## 2.5 Reserve deliverability, location and power

The reserve is measured as **net deliverable electrical output** at the specified delivery boundary, not simply gross state-of-charge, gross thermal content or theoretical stored potential energy.

For each reserve asset, the simulator must record at least:

- gross stored energy or inventory, with the correct physical unit;
- minimum operational quantity that cannot be pledged;
- conversion efficiency and auxiliary-energy requirement;
- delivery/transmission losses to the agreed meter boundary;
- self-discharge, leakage, degradation and inventory shrinkage;
- maximum continuous and peak discharge power (kW);
- ramp rate, start-up time and minimum run time where relevant;
- location, grid node and transmission constraints;
- availability, planned/unplanned outage and forced-outage probability;
- asset owner, custodian, title, lien/encumbrance and audit status;
- reserve class, applied haircut and valuation timestamp.

A simplified class-specific eligible-energy calculation is:

\[
E_{eligible,a}=\max(0,E_{gross,a}-E_{unpledgeable,a})
\times\eta_{conversion,a}\times\eta_{delivery,a}\times(1-h_a)
\]

For an already-electrical store, `η_conversion` may be 1 before discharge loss. For a fuel or hydrogen store, it must include the complete conversion path into delivered electricity. The haircut `h_a` must reflect class-specific uncertainty and cannot be selected merely to make a target coverage ratio pass.

Energy quantity and delivery power are separate constraints. A reserve may contain enough kWh but lack the kW capacity, grid access or ramp capability to meet a redemption request. A reserve asset at the wrong node or available outside the requested delivery window may not be liquid for that request.

The simulator must therefore calculate both energy coverage and power/delivery coverage, at least by ring and delivery node. The efficiency factor is a conservative technical adjustment, not a mechanism for creating more energy-backed tokens than the verified reserve supports.

## 2.6 Reserve compartments

The reserve ledger must distinguish at least:

- `R_CT`: net eligible energy assigned to the Consumer Ring;
- `R_IT`: net eligible energy assigned to the Investment Ring;
- `R_emergency_CT`: additional, unencumbered energy earmarked for Consumer Ring crisis response;
- `R_emergency_IT`: additional, unencumbered energy earmarked for Investment Ring crisis response;
- `R_unallocated`: eligible energy not yet assigned to either ring;
- `R_quarantined`: energy temporarily excluded pending audit, technical inspection, title or custody resolution.

Each reserve lot must also carry its asset class, owner, custodian, location/node, discharge-power profile, delivery window, haircut, meter evidence, audit status and concentration group (site, technology, custodian and counterparty).

Energy in one compartment cannot simultaneously be counted in another. Emergency and unallocated reserve do not back outstanding tokens until formally assigned to a ring. Any reassignment must be logged, approved under the applicable policy and reflected in both ledgers. Emergency assets are not an unencumbered second copy of already-pledged backing.

The model must support hard or policy-set concentration limits by site, technology, custodian and geographic node. Initial numerical limits are TBD and must be stress-tested rather than invented.

## 2.7 The external Gate and isolation boundary

The Gate is the sole authorised monetary interface between Averato and the external financial world in the v0.0.2 baseline. Its purpose is not to convert fiat into tokens directly. It permits a real-world energy acquisition to be recorded, verified, stored and then considered for reserve allocation.

The Gate must enforce the following sequence:

1. Record the external fiat payment separately from all internal token ledgers.
2. Verify that the transaction acquires a real eligible energy asset and establishes valid title, custody or an enforceable and non-duplicated control right.
3. Verify physical receipt into approved storage or an approved stored-energy inventory and verify the conversion equipment/path where the asset is not already electricity.
4. Measure net deliverable electricity after operational minimums, conversion losses, auxiliary loads, delivery constraints, location, power limits and reserve haircuts.
5. Assign the eligible reserve lot to `R_unallocated` or another permitted reserve compartment exactly once.
6. Permit a separate mint transition only if all ring-specific reserve, delivery-power, concentration and crisis conditions are satisfied.
7. Apply a recorded distribution policy to minted tokens; the identity of the minting actor does not automatically determine beneficial ownership (see §5.8).

The Gate must not accept fiat balances, financial securities, loan receivables, derivatives, future generation forecasts or uncollateralised promises of energy as reserve. A fiat payment without verified physical delivery/receipt of an eligible reserve asset creates no right to mint CT or IT.

The Gate is also a potential external price/arbitrage channel. A first-pass arbitrage calculation should compare any external resale proceeds with the cost of acquiring reserve energy, Gate fees, conversion, delivery, compliance, delay and risk; only routes permitted by the scenario may be exercised. External suppliers, providers, energy traders and eligible end-users must be represented as agents or market processes. The model must capture acquisition prices, fees, delays, internal/external price differences, redemption restrictions, resale possibilities and changes in external energy-market conditions. Gate fees and delays are candidate controls to test, not proof that arbitrage is eliminated.

External imports/exports of non-energy goods and services require a separate gateway specification. Until that is defined, the simulation may model physical import dependence and supply shocks, but must not assume a token/fiat conversion or invent an external settlement route.

## 2.8 Reserve architecture candidates and feasibility sizing

The design must not assume that a 100% reserve of idle electrical energy is economically feasible merely because it is conceptually simple. Storage capital, annualised capital recovery, maintenance, degradation, replacement, custody, conversion equipment, grid connection, insurance, audit and the opportunity cost of immobilised energy are part of the monetary system's real operating cost.

The Design Gate must compare at least these candidate regimes:

| Regime | Reserve/claim semantics | Main question |
|---|---|---|
| `R1_FULL_PAR_REDEMPTION` | Every outstanding unit has full ring-specific net deliverable energy backing and a defined right to redeem at the stated energy parity, subject to explicitly stated place, time and power conditions. | Can the asset base and delivery system economically support the promise? |
| `R2_FULL_RESERVE_RATE_LIMITED` | Full ring-specific energy backing is maintained, but redemption is restricted by registered end-use, delivery windows, per-account limits, queues or other published rules. | Can redemption restrictions reduce runs/arbitrage without making the claim misleading or unusable? |
| `R3_ENERGY_ISSUANCE_CAP` | Eligible reserve imposes a hard issuance ceiling, but token holders do not have an unconditional par claim to receive electricity. | Does this provide a credible energy-constrained monetary rule, and what anchors token demand/value if there is no redemption right? |
| `R4_HYBRID_RESERVE` | A defined portion is held for redemption/liquidity and additional eligible stored-energy capacity constrains issuance or supports a secondary buffer. | Does the hybrid reduce carrying cost while preserving a credible minimum claim? |

These are economic alternatives, not cosmetic parameter changes. The specification does not select one as final in v0.0.2. The prototype must make the chosen regime explicit in configuration, and results from different regimes must not be presented as if they were the same monetary promise. A system that uses reserve only as an issuance cap must not describe every token as unconditionally redeemable for one kWh.

### Required first-pass sizing calculation

For a proposed population `P`, monthly CT expenditure per person `S`, reference CT value `v_CT` in external currency per CT, reserve requirement `u_CT` in kWh per CT, and installed storage/conversion cost `c_R` per kWh of reserve capacity:

\[
CT_{stock}=\frac{P\times S}{v_{CT}}
\]

\[
E_{reserve}=CT_{stock}\times u_{CT}
\]

\[
CAPEX_{reserve}=E_{reserve}\times c_R
\]

If straight-line capital recovery over `L` years is used as a simple first approximation:

\[
AnnualisedCAPEX=\frac{CAPEX_{reserve}}{L}
\]

This excludes financing cost, maintenance, degradation, replacement, land, power electronics, grid connection, reserve loss, insurance, custody, audit and operating costs; those must be added separately. Where different reserve classes are used, calculate their costs and deliverable kWh separately rather than applying one blended cost without justification.

**Illustrative sizing only (assumptions supplied in the sceptical review; not a current market quotation):** `P = 10,000`, `S = €1,500/month`, `v_CT = €0.15/CT`, `u_CT = 1 kWh/CT`, `c_R = €200/kWh`, `L = 15 years`. This gives monthly nominal CT expenditure of €15 million, an illustrative CT stock of 100 million CT, a 100 GWh reserve requirement, and approximately €20 billion of reserve CAPEX. Straight-line capital recovery alone is about €1.33 billion per year (about €13.33 per kWh of installed reserve capacity per year), before the omitted costs. These assumptions are not validated benchmarks; the purpose is to expose the sensitivity and scale of the reserve obligation.

The study must sweep population, CT stock relative to monthly expenditure, redemption assumptions, CT denomination/value, reserve asset mix, asset cost, useful life, efficiency, power rating, degradation, outages, top-up lag and concentration. It must report reserve CAPEX and annual reserve cost as a share of real output, CT transaction volume and total investment. A reserve model that consumes a disproportionate share of productive resources fails the economic-feasibility gate even if its accounting is internally consistent.

### Reserve operation and possible revenue offsets

The feasibility study must also test whether some reserve assets can provide grid or system services (for example, controlled charging/discharging or ancillary services) within a published operating band. Any revenue offset must be net of efficiency losses, degradation, transaction/operating costs, replacement cost and the risk that the energy will not be available when needed. Energy discharged or committed to a service that makes it unavailable cannot continue to count as reserve during that interval. Cycling may only use an explicitly unencumbered portion or operate under a verified schedule that preserves the required reserve and power coverage at every relevant time. Revenue from reserve operation is an experiment, not an assumed source of free carrying-cost recovery.

---

# 3. System participants and accounts

## 3.1 Agent types

| Agent | Permitted holdings | Main responsibilities |
|---|---|---|
| Consumer | CT only | Earn income, purchase goods/services, save or redeem CT under the rules |
| Firm | CT only, plus goods/inventory and productive assets | Employ labour, produce and sell goods/services, manage inventory and costs |
| Investor | IT only, plus investment positions | Allocate IT to eligible projects and bear project risk under defined contracts |
| Energy Provider | Separate, ring-restricted settlement accounts; no mixed ordinary wallet | Generate or acquire electricity, operate storage, submit meter evidence and request issuance |
| Project Escrow / Registry | Restricted IT account; separate CT account only if a future procurement design authorises it | Hold project commitments, record funding milestones and enforce project conditions |
| Reserve Custodian | No beneficial ownership of reserve merely by custody | Safeguard, meter, report and discharge reserve assets under approved rules |
| Independent Attestor / Auditor | No beneficial ownership of reserve or issuance authority by virtue of attestation | Verify meter evidence, asset existence, title/custody, conversion path, reserve eligibility and audit trail |
| Monetary Policy Authority | Ring-specific policy/administrative accounts only where required; no discretionary ability to bypass backing | Apply published issuance, allocation, crisis and recovery rules; record policy decisions and accountable overrides |
| External Energy Supplier / Trader | External fiat and physical energy assets; no ordinary CT/IT wallet in the baseline | Supply or acquire energy through the Gate and respond to external prices, fees, delays and arbitrage incentives |
| External End-use Participant | External fiat and energy access; no ordinary CT/IT wallet in the baseline | Represent demand for energy across the boundary and any resale/arbitrage opportunity explicitly permitted by scenario |

The system may contain many agents of each type, with heterogeneous parameters.

## 3.2 Wallet separation

The following are hard constraints:

- Consumers cannot hold IT.
- Firms cannot hold IT.
- Investors cannot hold CT.
- Ordinary wallets cannot hold both CT and IT.
- A Provider's operational settlement must use distinct CT and IT sub-accounts; temporary operational custody is not permission to mix ring balances.
- Smart-contract escrow accounts must maintain separate CT and IT sub-ledgers. An escrow account must never net, swap or silently convert one token type into the other.
- External participants do not hold CT or IT in the baseline model. Any future external token access or conversion requires a separately approved gateway design.
- Issuance authority, reserve custody, physical attestation and beneficial receipt of newly minted tokens are separate roles. A Provider's permission to request or execute a mint does not automatically entitle that Provider to receive all minted tokens.

## 3.3 Complete supply accounting

The total supply of each token must equal the sum of all balances, including restricted system accounts and escrow balances:

\[
CT_{total}=\sum_{a\in CT\ accounts}CT_a
\]

\[
IT_{total}=\sum_{a\in IT\ accounts}IT_a
\]

Escrowed or locked tokens remain outstanding unless explicitly burned. Moving tokens into escrow does not destroy them.

---

# 4. The three accounting ledgers

The simulation must maintain three distinct but connected accounting systems. They must not be collapsed into a single energy-value equation.

## 4.1 Physical energy ledger

The energy ledger records generation, imports, storage, direct supply, exports, consumption, losses and curtailment.

At each time step, measured energy must reconcile. At the system bus, a simplified balance is:

\[
E_{generation}+E_{imports}+E_{storage\_discharge,delivered}
=E_{direct\_consumption}+E_{exports}+E_{storage\_charge,input}
+E_{network\_losses}+E_{curtailment}
\]

Storage state is reconciled separately at the asset level. Do not add both storage charge/discharge flows and the change in state-of-charge to the same bus balance; that would double-count internal energy flows. The implementation must define meter boundaries consistently and produce both an asset-level storage reconciliation and a system-level energy reconciliation.

For an asset, a simple state update is:

\[
SOC_{t+1}=SOC_t+\eta_{charge}E_{charge,input}
-E_{withdrawn,from\_storage}-E_{self\_discharge}
\]

\[
E_{delivered}=\eta_{discharge}E_{withdrawn,from\_storage}
\]

Power limits, minimum state-of-charge, degradation and outages must be enforced.

## 4.2 Monetary ledger

Token supply changes only through authorised mint and burn transitions:

\[
CT_t=CT_{t-1}+CT_{minted,t}-CT_{burned,t}
\]

\[
IT_t=IT_{t-1}+IT_{minted,t}-IT_{burned,t}
\]

Transfers, purchases, sales, escrow deposits and escrow releases do not change total supply.

The simulator must reconcile every token balance after every atomic transition and at the end of every period.

## 4.3 Real-economy ledger

The real-economy ledger records production and use of goods and services, labour, inventory, productive capital, imports, exports and project outputs.

A basic inventory balance is:

\[
Inventory_t=Inventory_{t-1}+Production_t+Imports_t
-Sales_t-Consumption_t-Spoilage_t-Exports_t
\]

Where sales transfer ownership, sales and final consumption must be recorded separately. Services are measured as output flows rather than stored inventory.

## 4.4 No forced money-to-inventory equality

The previous condition that total CT must always equal the current valuation of available goods is **not a hard invariant** in v0.0.2.

Money supply is a stock; production, sales and services are flows; inventory is a separate stock. Requiring them to be equal at every instant would cause legitimate purchases and consumption to appear as accounting failures.

The simulator may report:

\[
GoodsCoverage_t=\frac{ReferenceValue(available\ goods\ inventory)}{CT_{total}}
\]

This is an economic indicator, not a solvency invariant. Its reference prices and treatment of services must be stated when the metric is reported.

---

# 5. Monetary issuance and reserve backing

## 5.1 Ring-specific backing rules

Let:

- `CT_total` be all outstanding CT;
- `IT_total` be all outstanding IT;
- `R_CT` be net eligible energy assigned to CT;
- `R_IT` be net eligible energy assigned to IT;
- `u_CT = 1 kWh` be the reserve requirement per CT;
- `u_IT = 1,000 kWh` be the reserve requirement per IT.

For a full-reserve regime (`R1_FULL_PAR_REDEMPTION` or `R2_FULL_RESERVE_RATE_LIMITED`), the core backing conditions are:

\[
R_{CT}\geq u_{CT}\times CT_{total}
\]

\[
R_{IT}\geq u_{IT}\times IT_{total}
\]

For other candidate regimes, define `q_CT = reserve_requirement_ratio_CT` and `q_IT = reserve_requirement_ratio_IT`, and calculate `RequiredReserve_CT = q_CT × u_CT × CT_total` and `RequiredReserve_IT = q_IT × u_IT × IT_total`. The token contract must state whether holders have a redemption claim or whether reserve is solely an issuance constraint. A ratio below 1.00 must never be labelled 100% backing.

Aggregate backing may also be reported:

\[
R_{CT}+R_{IT}\geq RequiredReserve_{CT}+RequiredReserve_{IT}
\]

However, the aggregate condition is not sufficient by itself. The two ring-specific conditions must both hold under the selected regime. Surplus reserve in one ring cannot silently cover a deficit in the other. The regime and claim semantics must be included in every simulation configuration and report.

## 5.2 Coverage ratios

\[
Coverage_{CT}=\frac{R_{CT}}{RequiredReserve_{CT}}
\]

\[
Coverage_{IT}=\frac{R_{IT}}{RequiredReserve_{IT}}
\]

If a ring has no tokens outstanding, its ratio is reported as `N/A`, not infinity.

Coverage is calculated against the required reserve amount under the selected regime: `Coverage_CT = R_CT / RequiredReserve_CT` and `Coverage_IT = R_IT / RequiredReserve_IT`. For a full-reserve regime, `q_CT = q_IT = 1.00`; a partial/hybrid regime must declare its own ratios and cannot be described as fully backed. The hard coverage floor is 1.00 in all regimes. The target coverage must be derived from expected reserve loss over the time required to detect, verify and replace a lost or degraded asset, plus a separately stated tail-risk margin. It must not be selected arbitrarily.

If `d` is a deterministic per-period reserve decay rate and `L` is the maximum top-up lag in periods, a simple lower-bound derivation is:

\[
coverage\_target \geq \frac{1}{(1-d)^L}
\]

For stochastic degradation, outage and loss, use a pre-selected quantile of cumulative reserve loss over the top-up horizon and add an explicit model-risk margin. Correlated site/custodian/technology failures must be considered; independent asset assumptions alone are insufficient.

Parameters:

- `coverage_target_CT` and `coverage_target_IT`, derived from asset-specific loss distributions and top-up lag (TBD);
- ring-specific emergency reserve targets;
- minimum operational energy that may never be pledged;
- asset-specific degradation, outage, verification and replenishment distributions;
- concentration limits by site, technology, custodian and node.

A 1.00 coverage ratio is a minimum backing condition in a full-reserve regime, not a desirable normal operating target. A target coverage buffer does not itself solve a power/delivery shortfall; that is measured separately in §5.9.

## 5.3 Issuance limit

A mint transition is permitted only after:

1. an eligible energy reserve asset is physically present and under verified control;
2. independent metering/attestation, title and custody are verified;
3. the conversion path, net deliverable energy, location and discharge-power profile are calculated conservatively;
4. the reserve lot is assigned to exactly one reserve compartment;
5. the post-issuance reserve coverage remains within the selected regime's published target, and any power-coverage threshold required by that regime or its redemption service level is satisfied;
6. site, technology, custodian and node concentration limits are satisfied; and
7. the ring is not in a state that disables issuance.

The permitted supply increment depends on the selected reserve regime and is not an entitlement of the Provider, the custodian or the attestor.

For the baseline model, issuance must not reduce coverage below its target:

\[
R_{CT}^{post}\geq coverage\_target_{CT}\times RequiredReserve_{CT}^{post}
\]

\[
R_{IT}^{post}\geq coverage\_target_{IT}\times RequiredReserve_{IT}^{post}
\]

Any rounding remainder stays unallocated; it must not be rounded up into issuance.

## 5.4 Split and allocation policy

The allocation of newly eligible reserve between CT, IT and unallocated/emergency compartments is a policy parameter, not an automatic right to mint.

Candidate policies for experiments:

- fixed split ratio;
- target-based allocation, favouring the ring furthest below its target coverage or target stock;
- rule-based allocation using economic indicators;
- governance-approved allocation within hard reserve constraints.

No policy may transfer tokens between rings or use one ring's committed reserve to issue the other ring's tokens.

`N_C` and `N_I` are target ring sizes, not permission to mint. Actual issuance is always constrained by verified reserve and coverage rules.

## 5.5 Token burning

Tokens may be burned only through defined transitions, such as completed energy redemption, an explicit project closure rule, or another approved protocol action.

- Burning CT reduces CT supply and releases the exactly corresponding CT reserve allocation only when the associated energy is delivered or otherwise validly removed from the backing obligation.
- Burning IT reduces IT supply and releases the exactly corresponding IT reserve allocation only under a defined IT redemption, project maturity or cancellation rule.
- Transfers or moving tokens into escrow do not burn tokens.
- Tokens must never be burned merely to make a coverage report look healthier while the underlying holder's claim remains unresolved.

## 5.6 Energy redemption

Redemption is conditional on the selected regime in §2.8. `R1_FULL_PAR_REDEMPTION` and `R2_FULL_RESERVE_RATE_LIMITED` include defined holder redemption rights; `R3_ENERGY_ISSUANCE_CAP` does not create an unconditional par redemption claim; `R4_HYBRID_RESERVE` must state which portion and which holders have redemption rights. The model must not apply a redemption transition to a regime that does not grant that right. Commercial and legal terms remain to be selected.

Where the selected reserve regime grants CT redemption rights, a CT redemption proceeds as follows:

1. The holder submits CT for redemption.
2. The system validates the holder's CT balance and the applicable delivery conditions.
3. The corresponding reserve energy is earmarked for delivery.
4. The energy is delivered at the defined meter boundary, subject to power, location and time-window constraints.
5. CT is burned atomically with successful delivery settlement.
6. Reserve energy is removed from the CT reserve ledger.

A failed delivery must not burn the holder's CT. The system may place requests in a transparent queue where immediate delivery is not possible.

For IT, any redemption rule must respect investment lock-up and project contracts. v0.0.2 does not assume that IT is redeemable on demand like CT. IT redemption may occur only under a defined maturity, project cancellation, exit or liquidation rule and the selected reserve regime.

## 5.7 Reserve loss and impairment

Storage failure, theft, metering error, force majeure or other external events may reduce the physical reserve. Such events must be represented explicitly; the simulator must not silently retain the old reserve balance.

Loss waterfall:

1. Mark affected storage lots unavailable and quarantine disputed measurements.
2. Stop new issuance in the affected ring immediately if its coverage target is no longer met.
3. Use only that ring's pre-designated emergency reserve and surplus, according to the pre-agreed policy.
4. Continue ordinary ring transfers where technically possible; do not freeze all payments merely because new issuance has stopped.
5. If coverage falls below 1.00, mark the ring as `IMPAIRED`, stop new issuance, publish the deficit and activate the documented redemption/claims-resolution procedure.
6. Do not use the other ring's committed backing to conceal or automatically repair the shortfall.

A reserve impairment is an exceptional state in which the selected regime's required backing has been lost due to an external or operational failure. The specification must make it visible. The formal model should prove that ordinary protocol transitions cannot cause an underbacked state and that an environmental reserve-loss event triggers the required protective state.

## 5.8 Governance, attestation and issuance distribution

The physical evidence path is part of the monetary base. A blockchain can preserve and order submitted evidence, but it cannot independently prove that a meter is truthful, that an asset exists, that energy is deliverable, or that title/custody is valid. These responsibilities must be separated.

Minimum functional roles:

- **Provider / Asset Operator:** reports physical energy and operating data; cannot self-certify all evidence used for issuance.
- **Reserve Custodian:** safeguards the physical asset and reports state-of-charge/inventory and availability; custody does not confer beneficial ownership or issuance authority.
- **Independent Meter Attestor / Auditor:** verifies meter calibration, evidence integrity, asset existence, ownership/control, conversion path, and reserve eligibility.
- **Monetary Policy Authority:** maintains published parameters and applies issuance, allocation, crisis and recovery rules; cannot bypass backing requirements.
- **Protocol / Validators:** enforce on-chain authorization and state-transition rules; consensus validates transaction ordering and protocol execution, not off-chain physical truth.

No single role should be able to create a reserve lot, attest it, approve a mint and receive all resulting tokens without independent controls. The model must include collusion, compromised meters, custodian failure, false attestations, delayed audits and validator/contract outages.

### Policy authority models

Compare at least:

1. **Rule-based authority:** crisis states and routine allocation are determined automatically from pre-published metrics and thresholds.
2. **Discretionary-within-limits authority:** an accountable authority may tighten controls, pause a Gate or restrict issuance within constitutional limits, but may not lower reserve floors, reclassify ineligible assets or use one ring's committed backing for the other.

A discretionary action must be signed by the required independent roles, reason-coded, time-limited, publicly logged and subject to review. Discretion may tighten safety controls; it cannot override an automatic `IMPAIRED` condition or authorise unbacked issuance. The simulator must compare responsiveness, manipulation risk, governance capture and crisis outcomes under both models.

Crisis state classification should be automatic from verified metrics wherever possible. An authority may escalate controls in response to credible but not-yet-final evidence; it may not declare a ring `NORMAL` when the formal impairment condition holds.

### Initial distribution of minted tokens

Provider-only mint authority does not imply provider-only beneficial receipt. The protocol mint operation should create tokens in a restricted ring-specific issuance/distribution account, followed by a separately recorded distribution according to a declared policy. Such accounts remain ring-specific and cannot be used to hold mixed CT/IT balances. Candidate policies include provider compensation, consumer distribution, firm/productive-use allocation, public/commons allocation, or a transparent auction/earned allocation. These are not selected in v0.0.2.

Every policy must be tested for initial distribution effects, concentration, price changes, access to essential goods, provider market power and potential Cantillon effects. The mint recipient and the ultimate recipient must be separately recorded. No distribution method may create an unbacked entitlement or cross-ring wallet.

## 5.9 Energy coverage versus power and delivery coverage

Energy coverage alone is insufficient to assess redemption liquidity. For each ring and relevant delivery node/time window, calculate:

\[
PowerCoverage_{r,n,t}=\frac{AvailableFirmDischargePower_{r,n,t}}{RequiredPeakDeliveryPower_{r,n,t}}
\]

Where there is no redemption promise in a selected issuance-cap regime, report this as an operational energy-delivery capacity metric rather than implying a holder's power entitlement. For a redemption regime, a request is serviceable only if both the available energy quantity and power/delivery constraints can be met under the stated service level.

The simulator must record unmet delivery requests, ramp constraints, location mismatch, outage duration, queue size, wait time and energy actually delivered. A reserve with sufficient kWh but insufficient kW, or at the wrong node, is not fully liquid for the requested redemption.

## 5.10 IT backing duration and project lock-up

IT may be committed to projects whose construction and operating lifecycles last years. If each IT remains backed by an equivalent quantity of stored energy for the entire project term, the reserve can be immobilised for a long period and incur significant storage, degradation and opportunity costs. The model must not assume this is economically optimal.

Compare at least:

- dedicated full reserve held for the full IT maturity/claim period;
- a reserve design with maturity-matched or staged project commitments, while preserving the promised backing and exit terms;
- an energy-constrained IT issuance cap without unconditional on-demand energy redemption;
- a restricted project-settlement mechanism that does not alter ring-specific reserve coverage;
- a counterfactual, rate-limited energy-parity bridge with explicit accounting and no cross-ring reserve netting.

The bridge is a **counterfactual to test**, not an approved feature. The purpose of ring separation must be stated as the threat it prevents (speculative contagion, leverage, cross-ring runs, or reserve leakage), and every candidate bridge must be tested against those threats. Its procurement route and reserve treatment must be explicit.

---

# 6. Economic model

## 6.1 Consumers

Consumers should have configurable:

- population and demographic group;
- labour participation and skills;
- employment status and income;
- CT balance and savings preference;
- consumption preferences and budget allocation;
- essential versus discretionary consumption needs;
- response to prices, shortages and crisis conditions.

A simple first consumption model may be:

\[
DesiredConsumption_{i,t}=f(Income_{i,t},Prices_t,Preferences_i,Expectations_{i,t})
\]

Actual consumption is constrained by available goods, services, CT balances and any crisis rationing rules.

## 6.2 Firms

Firms should have configurable:

- sector and product mix;
- productive capital;
- labour demand and productivity;
- energy intensity;
- material/input requirements;
- production capacity;
- inventory and spoilage;
- operating costs and CT balances;
- pricing rule and demand expectations;
- failure/default threshold.

A simple production function for experimentation is:

\[
Q_{i,t}=A_i K_{i,t}^{\alpha}L_{i,t}^{\beta}E_{i,t}^{\gamma}M_{i,t}^{\delta}
\]

A simpler fixed-coefficient production model may be used for the first deterministic prototype. The chosen function and parameter interpretation must be reported for every experiment.

## 6.3 Labour and income

A minimal labour market should exist because wages connect production to consumer income.

The first implementation may use fixed wages and labour demand derived from production plans. Later versions can test wage adjustment, unemployment, bargaining and skill mismatch.

The model must state how CT wages are funded and transferred. Wage payments are CT transfers, not token issuance.

## 6.4 Goods and services market

The baseline simulator should use a transparent price-formation method, such as a simple market-clearing process or a supply-and-demand adjustment rule.

Energy cost may be an input into production cost, but a product's CT price is not automatically equal to its energy content. Prices may reflect labour, materials, capital, scarcity, productivity, markups and demand.

At minimum, record:

- posted and transaction prices;
- quantities offered and sold;
- unmet demand;
- inventory levels;
- production cost;
- essential/discretionary classification.

## 6.5 Investment projects

Projects must record:

- project identifier, sector and owner/sponsor;
- IT committed and locked;
- project stage;
- capital and resource requirements;
- expected and realised construction duration;
- milestone schedule;
- probability of delay, failure or cost overrun;
- productive capacity created;
- energy production, storage or consumption impact;
- operating costs and maintenance;
- expected asset life and depreciation;
- project output and return/distribution rules;
- final closure, maturity or liquidation outcome.

Suggested lifecycle:

`PROPOSED → DUE_DILIGENCE → FUNDING → FUNDED → UNDER_CONSTRUCTION → OPERATIONAL → DEPRECIATING → CLOSED`

Exceptional states:

`REJECTED`, `CANCELLED`, `FAILED`, `RESTRUCTURING`, `DEFAULTED`.

IT remains locked or otherwise accounted for according to the project contract. Completion must not create free IT, free CT or unrecorded real assets.

## 6.6 R&D, innovation and productivity engine

R&D and development are not incidental categories of investment. They are a central intended use of the Investment Ring and a principal mechanism through which Averato is expected to support long-term improvement in the real economy.

The purpose of this engine is to test whether investment in research, engineering, process improvement, new products, energy efficiency, materials efficiency, automation, logistics, software, storage and other development activities can produce measurable improvements in productive capability and lower quality-adjusted real unit costs.

### 6.6.1 Project classes

Each R&D/development project must be classified as one or more of:

- **Basic research:** creates new knowledge without requiring an immediate commercial application.
- **Applied research:** investigates a defined practical use of knowledge.
- **Experimental development:** builds and tests prototypes, processes or demonstrators.
- **Process innovation:** improves the way goods or services are produced or delivered.
- **Product/service innovation:** creates a new or materially improved good or service.
- **Energy and resource efficiency:** reduces energy, material, water or other resource input per quality-adjusted unit of output.
- **Infrastructure and enabling technology:** improves networks, storage, measurement, communications, tools or shared productive systems.
- **Deployment and scale-up:** moves validated innovation from pilot use into broad productive adoption.

A project may be research-intensive, deployment-intensive, or a staged combination. The simulator must not assume that every project is commercially successful or that all research produces immediate measurable output.

### 6.6.2 Innovation lifecycle

Use a lifecycle that distinguishes research uncertainty from commercial deployment:

`PROPOSED → REVIEWED → RESEARCH → PROTOTYPE → PILOT → VALIDATED → SCALE_UP → ADOPTED → DIFFUSING → MATURE`

Exceptional states include `REJECTED`, `PAUSED`, `FAILED`, `RESTRUCTURING` and `CANCELLED`.

Funding may be released in milestone-based tranches. Each project records expected duration, actual duration, stage-gate criteria, cost overruns, probability of technical success, probability of adoption, and the resources required for deployment. Research completion is not the same as adoption: an innovation only affects economy-wide productivity as firms and service providers adopt it.

### 6.6.3 Knowledge, adoption and spillovers

The model should distinguish:

- knowledge created by a project;
- knowledge that is protectable or privately controlled;
- knowledge made available through licensing, publication or shared standards;
- adoption by individual firms/sectors;
- spillover benefits to other firms and sectors.

Knowledge may create benefits beyond the original investor or project sponsor. This is an important reason to test portfolios containing shared infrastructure, open research, common standards and widely diffused technologies, alongside projects with private commercial returns.

A simple aggregate knowledge-stock model may be used initially:

\[
K_{t+1}=(1-\delta_K)K_t+K_{new,t}+K_{spillover,t}
\]

where `K` is a defined knowledge or capability index, `δ_K` is obsolescence, and the added terms represent validated and adopted knowledge rather than every research expenditure. The simulator must document how these quantities are measured and avoid adding incomparable knowledge outputs as if they were identical physical units.

### 6.6.4 Productivity transmission

A successful project may affect one or more productivity channels:

- labour productivity: more quality-adjusted output per labour hour;
- energy productivity: more output per kWh consumed;
- material productivity: more output per unit of material input;
- capital productivity: more output from productive assets;
- yield and reliability: fewer defects, failures, spoilage or downtime;
- logistics productivity: lower time, inventory and delivery requirements;
- product quality or durability: higher service or product value over its useful life.

A firm's productivity parameter may change only when a defined productivity shock or project outcome has been validated and adopted. Effects should normally phase in over time, differ by firm and sector, and be subject to adoption costs, learning curves and compatibility constraints.

**Non-circular modelling rule:** in the first productivity-transmission experiments, the innovation path and validated gain `g_p` are exogenous inputs drawn from a declared scenario distribution or supplied dataset. They must be independent of Averato's IT allocation, project funding or governance decisions. This isolates the question: given an innovation that occurs, does Averato transmit its benefit into lower quality-adjusted costs, lower consumer prices or increased output? Only in the later endogenous R&D phase may funding, project selection and institutional incentives affect the probability, size, timing or adoption of innovation.

A simple experimental update is:

\[
A_{i,t+1}=A_{i,t}\left(1+\lambda_{i,p,t}g_{p}\right)
\]

where `g_p` is a validated productivity gain (exogenous in the initial transmission experiments, and potentially project-linked only in the later endogenous R&D phase), and `λ` is the adoption fraction for firm `i` in period `t`. The implementation must prevent double-counting the same innovation across multiple overlapping projects. The equation represents the transmission of a specified gain; it is not evidence that Averato investment caused the innovation.

### 6.6.5 Measuring real cost reduction and consumer benefit

The simulator must distinguish **production cost**, **market price** and **real/quality-adjusted price**.

For each product or service, track a unit production-cost decomposition, for example:

\[
UC_{j,t}=\frac{C_{labour}+C_{energy}+C_{materials}+C_{capital}+C_{logistics}+C_{other}}{Q^{quality-adjusted}_{j,t}}
\]

Use consistent units and a stated base period. Track physical input intensities separately (kWh, labour hours, material quantities and capital services per quality-adjusted unit). Where a cost is expressed in CT, also report a constant-purchasing-power or reference-basket-adjusted measure so that nominal CT movements are not mistaken for real efficiency gains.

The project may reduce unit production cost without reducing the selling price by the same amount. The price effect depends on competition, market concentration, pricing strategy, consumer demand, supply constraints, taxes/fees if modelled, and whether quality or durability changes. Therefore record:

- unit production cost at constant prices;
- quality-adjusted transaction price;
- price relative to the reference consumer basket;
- cost-saving pass-through to consumers;
- output, quality, durability and availability changes;
- distribution of benefits between consumers, workers, firms and investors.

A fall in nominal CT prices alone is not sufficient evidence of innovation-led progress. Conversely, a higher nominal CT price may coexist with a lower real unit cost if the overall price level changes. The model must use quality-adjusted, constant-price measures.

### 6.6.6 R&D portfolio policy

Candidate policies to compare include:

- fixed minimum or target share of IT commitments for R&D and development;
- portfolio allocation across basic research, applied research, pilot projects and deployment;
- stage-gated funding with milestone reviews;
- diversified portfolios across sectors, project sizes and risk levels;
- priority for projects with large expected system-wide productivity, resilience or essential-service benefits;
- co-funding or matched commitments where permitted by the final project-settlement design.

No numerical R&D allocation share is fixed in v0.0.2. It must be treated as an experimental parameter. A rigid quota could fund weak projects or crowd out other essential investment; a purely short-term return rule could underfund basic research and projects with large spillovers. The simulator should compare these alternatives.

### 6.6.7 R&D during crises

The crisis engine should distinguish new discretionary research from already-committed and strategically important projects. During stress, new project approvals and uncommitted tranches may be slowed or paused according to transparent rules. Critical projects that improve energy efficiency, storage, essential production, medical/food resilience or core infrastructure may receive priority for continued review and, where resources permit, continuation.

This is not an exemption from ring-specific reserve backing, project contracts or real resource constraints. The model must not create IT, transfer reserve backing from CT, or assume that a project can continue when its required physical inputs are unavailable. It should test whether a diversified R&D portfolio improves crisis recovery compared with indiscriminate project cancellation.

### 6.6.8 Key hypotheses to test

The simulator should test, not assume, that:

1. In the later endogenous phase, R&D and development investment increases the probability or expected value of productivity improvements after realistic delays. In the initial phase, innovation is exogenous and tests only the transmission of gains.
2. Knowledge spillovers and adoption support improvements beyond the original project sponsor.
3. Productivity gains reduce quality-adjusted real unit costs in at least some sectors.
4. Competition and diffusion determine how much of the cost reduction reaches consumers.
5. A balanced portfolio can support long-term output and affordability without weakening the energy reserve or crisis buffers.
6. Investment-led growth in real output and transaction activity can occur without automatic or unbacked expansion of CT supply.

**Important:** R&D is uncertain, slow and sometimes unsuccessful. The model must allow negative returns, obsolescence, adoption failure, cost overruns and projects that produce social benefits without a directly captured financial return.

## 6.7 Project returns and no-interest principle

The model must distinguish interest on a monetary loan from a return arising from productive activity, ownership, risk-sharing or distribution of actual project output.

The v0.0.2 simulator should not assume that all project returns are zero simply because interest is prohibited. It should represent the chosen contractual return mechanism explicitly and test its effects on project selection, risk, investor incentives and distribution.

## 6.8 Aggregate stock-flow consistency and macroeconomic anchor

Before adding heterogeneous agents, the first economic prototype must be a small stock-flow-consistent aggregate model. Every sector's monetary receipts and payments must reconcile with the corresponding sector's balances. Production, wages, firm income, household income, consumption, saving, investment commitments, token transfers and project escrow movements must be recorded without unexplained residuals.

The model must distinguish:

- **Money stock:** outstanding CT and IT, with balances by sector and restricted account.
- **Money flows:** CT/IT transactions, wages, sales, project contributions, distributions, burns and redemptions.
- **Money demand/liquidity preference:** desired transaction balances and precautionary holdings by sector/agent class.
- **Velocity:** measured from nominal CT expenditure over average CT stock using an explicitly stated transaction perimeter; velocity is an outcome, not assumed constant.
- **Real output:** quality-adjusted production and services at constant reference prices.
- **Price level:** an index built from a defined consumer basket and/or sectoral deflators; nominal CT prices must be separated from real unit costs.
- **Distribution:** holdings, income and access to liquidity across consumers, firms, investors and providers.

The identity `M × V = P × Y` may be reported as an accounting relationship under a stated definition of `M`, `V`, `P` and `Y`; it must not be treated as a behavioural law that automatically determines prices. Price formation must come from the specified goods/services market mechanism, supply constraints, money-demand behaviour, competition, market power, wages, input costs and expectations.

The simulator must test whether productivity growth under a reserve-constrained CT supply results in lower real prices, nominal price changes, higher velocity, liquidity shortages, greater savings, expanded output or some combination. No single outcome is assumed. The model must report whether productivity gains are passed through to consumers or retained as margins, and whether the reserve and money-demand mechanisms allow transactions to clear.

### Reserve system cost as a macroeconomic variable

Track at least:

\[
ReserveCostRatio_{output}=\frac{AnnualisedReserveCAPEX+AnnualOPEX+Replacement+Audit+Custody}{RealGrossValueAdded}
\]

Also report reserve costs as a share of total real investment, CT transaction volume and the reference value of outstanding CT. Separate capital recovery from cash operating cost and financing cost. A reserve design that meets accounting rules but absorbs an unsustainable share of productive output or investment must be treated as economically infeasible under the selected scenario.

---

# 7. Operational transitions

All state changes must occur through atomic, auditable transitions. Each transition must specify preconditions, state updates, postconditions and emitted events.

## 7.1 Recommended time structure and period sequence

Use two coupled clocks:

- **Energy/reserve clock:** hourly in the first crisis/redemption model (or finer only if a later use case requires it). It captures storage state, conversion, power, ramping, delivery nodes, outages, queues, self-discharge and reserve asset availability.
- **Economic clock:** monthly in the first macro model. It captures production, wages, household income, consumption, goods/service markets, investment commitments, project milestones and aggregate accounts.

Daily summaries may be used for reporting, but they must not replace the hourly power and delivery constraints in a redemption-run experiment. The hourly engine passes available energy, power, losses and reserve status into the monthly model; monthly decisions schedule or update longer-term dispatch, procurement and project demand.

Recommended monthly sequence:

1. Import verified hourly energy/reserve outcomes and asset availability for the period.
2. Update storage state, degradation, outages, conversion capability and location-specific power availability.
3. Verify attestation, custody and reserve eligibility; quarantine uncertain assets.
4. Apply the selected reserve regime, allocation, crisis and issuance policy.
5. Firms plan and execute production subject to labour, input and energy constraints.
6. Labour and income payments occur.
7. Consumers and firms trade goods/services using CT under the selected price-formation rule.
8. Consumers consume goods/services; inventory and service flows reconcile.
9. Investors commit IT to eligible projects under the chosen project/settlement design.
10. Projects advance through construction, operation, adoption or failure events.
11. Process energy redemption requests at the hourly delivery layer and apply matched token burns only after successful delivery, where redemption is part of the selected regime.
12. Apply environmental reserve-loss events and automatic crisis-state updates.
13. Reconcile energy, monetary, project and real-economy ledgers; record metrics and audit events.

## 7.2 Core transitions

### `DepositReserve(provider, storage_asset, energy, evidence)`

- Requires a verified eligible stored-energy asset received into an approved reserve asset/inventory, with a conversion path if it is not already electrical energy.
- Updates the energy, asset, title/custody and evidence ledgers.
- Does not mint tokens automatically.
- Energy remains unallocated or is assigned through a separate allocation transition.

### `AllocateReserve(energy_lot, ring, amount)`

- Assigns eligible energy to `R_CT`, `R_IT`, a ring-specific emergency compartment, or leaves it unallocated.
- Requires that the energy is not already assigned or pledged.
- Records asset, lot, owner, measurement, haircut, time and authorisation.

### `MintCT(provider, reserve_lot, amount)`

- Provider-originated issuance request; mint execution requires independent attestation, policy permission and protocol authorization.
- Requires sufficient CT-allocated reserve and target energy/power conditions after minting.
- Credits only permitted CT accounts.
- Updates CT supply and issuance history.

### `MintIT(provider, reserve_lot, amount)`

- Provider-originated issuance request; mint execution requires independent attestation, policy permission and protocol authorization.
- Requires sufficient IT-allocated reserve and target energy/power conditions after minting.
- Credits only permitted IT accounts or restricted IT project accounts.
- Updates IT supply and issuance history.

### `TransferCT(from, to, amount)` / `TransferIT(from, to, amount)`

- Requires a sufficient source balance and an eligible destination account.
- Changes balances but not total supply or reserve allocation.
- Cannot cross ring boundaries.

### `Produce(firm, production_plan)`

- Consumes the specified labour, energy and materials.
- Creates goods/services and updates inventory, capital use and cost records.
- Does not mint tokens.

### `TradeCT(buyer, seller, goods, price)`

- Settles a permitted goods/service transaction in CT.
- Transfers ownership and CT balances.
- Does not change total CT supply.

### `Consume(consumer, goods)`

- Removes consumed goods from inventory/ownership records.
- Does not change CT supply.

### `Invest(investor, project, amount_IT)`

- Locks or transfers IT within the Investment Ring according to the project contract.
- Checks project eligibility, investor balance, concentration limits if enabled, and project capacity.
- Does not create CT or exchange IT for CT.

### `AdvanceProject(project, event)`

- Advances the project lifecycle based on milestones, elapsed time, cost, risk and verified output.
- Records changes in productive assets and project status.
- Does not create token balances without an explicit issuance transition.

### `RedeemCT(holder, amount, delivery_request)`

- Enabled only when the selected reserve regime grants CT redemption rights; follows §5.6.
- CT is burned only after successful delivery settlement.
- The exact amount of CT burned must match eligible reserve energy removed, at the denomination and precision defined by the protocol.

### `ReserveLoss(asset, amount, cause)`

- Records the loss and recalculates net reserve and coverage.
- Invokes ring-specific crisis rules.
- Cannot be represented as a negative energy balance or hidden adjustment.

### `Sanitize(external_fiat, provider, energy_delivery)`

- External fiat may purchase an eligible physically stored energy asset or energy carrier from an external provider.
- The asset counts as reserve only once its physical existence/receipt, title or control, custody, conversion path and net electric deliverability are verified.
- Fiat payment alone never authorises token minting.
- Energy sold or delivered directly outside the reserve does not back newly issued tokens.
- The external fiat transaction and internal reserve/mint transaction must be separately recorded.
- Acquisition prices, external-market alternatives, Gate fees/delays and potential resale arbitrage are recorded as structural market variables.

### `AttestReserve(asset, evidence, attestor)`

- The attestor verifies meter evidence, asset existence, custody/title, conversion path, reserve encumbrance, node and power data.
- The attestor cannot mint tokens or receive the reserve merely by attesting it.
- Disputed or stale evidence moves the lot to `R_quarantined` pending resolution.

### `ReserveDecayOrLoss(asset, amount, cause)`

- Applies measured self-discharge, leakage, degradation, damage, theft, outage or correction as an environmental event.
- Recalculates net eligible reserve and coverage immediately.
- It may trigger `IMPAIRED`; it is not treated as an ordinary protocol transition that may silently spend reserve.

### `ApplyPolicy(policy_authority, decision, evidence)`

- Applies only published policy permissions.
- May tighten issuance, pause the Gate, increase monitoring or escalate crisis controls.
- Cannot lower the backing floor, reclassify ineligible assets or permit cross-ring backing substitution.
- Discretionary actions are logged, time-limited and independently reviewable.

---

# 8. Crisis protection and ring resilience

This section is a core design component, not an optional extension.

## 8.1 Crisis types to model

At minimum:

1. **Energy supply shock:** reduced generation or interruption of imports.
2. **Storage shock:** battery, pumped-storage or other reserve asset outage, damage or degradation.
3. **Reserve liquidity shock:** energy exists but cannot be delivered at the required location, power or time.
4. **Internal redemption/run shock:** a sudden surge in CT or IT redemption requests, hoarding or loss of confidence inside Averato, even without an external financial crisis.
5. **Consumer demand shock:** sudden fall or surge in demand for essential or discretionary goods.
6. **Production shock:** firm closures, input shortages or productivity collapse.
7. **Investment shock:** project failure, delays, cost overruns or loss of investor confidence.
8. **External shock:** fiat-market disruption, energy export/import restriction or external counterparty failure.
9. **Infrastructure shock:** ledger, validator, communications, custody or metering outage.
10. **External financial contagion:** external bank failure, fiat instability, capital-market crash, external credit freeze, payment-rail outage or attempted speculative flow into the system.
11. **External real-supply shock:** loss of imported components, food, medicines, energy equipment or other critical inputs. This is not prevented by monetary isolation.

The model must distinguish a reserve solvency problem from a delivery/liquidity problem and from a broader economic downturn.

## 8.2 Crisis state machine

Each ring has its own operational state. A system-level infrastructure state may also apply.

| State | Meaning | Minimum response |
|---|---|---|
| `NORMAL` | Reserve and operations meet target conditions | Ordinary issuance, transfers, redemption and project rules |
| `WATCH` | Buffer or key operating metrics deteriorate | Increase monitoring; restrict issuance so target buffer is not breached; publish alerts |
| `STRESS` | Target buffer is exhausted or serious physical/economic shock is active | Pause or sharply restrict new issuance in affected ring; continue valid internal transfers; prioritise essential delivery under published rules |
| `EMERGENCY` | Critical infrastructure or reserve event threatens orderly operation | Activate ring-specific emergency plan; use only pre-designated emergency assets; queue constrained redemptions transparently |
| `IMPAIRED` | The ring's verified net eligible reserve is below the required backing amount under its selected reserve regime | Stop new issuance; disclose shortfall; invoke claims-resolution and recovery process |
| `RECOVERY` | The required backing floor has been restored, but the target buffer or operating conditions have not yet been sustained | Rebuild buffers; restore activity only after measurable exit conditions are met |

For the formal model, `IMPAIRED` is defined exactly by the coverage test: when `RequiredReserve > 0`, `IMPAIRED` holds if and only if ring coverage is below 1.00 (equivalently, verified eligible reserve is below the required reserve for outstanding claims under the selected regime). When no tokens/claims are outstanding and `RequiredReserve = 0`, coverage is reported as `N/A` and the ring is not `IMPAIRED`. Unverified or quarantined assets are excluded from eligible reserve. A power/delivery shortfall with sufficient energy quantity may trigger `STRESS` or `EMERGENCY` without necessarily triggering `IMPAIRED`; energy solvency and delivery liquidity must not be conflated.

Thresholds must be parameterised, derived where possible from asset loss distributions and replenishment lag, published and versioned. They must not be silently changed during a crisis to disguise a shortfall. Automatic metric-based triggers are the default; discretionary governance may escalate protection but cannot override an `IMPAIRED` condition.

## 8.3 Automatic stabilisers

The initial model should test these protective mechanisms:

- **Issuance brake:** minting stops or slows when post-mint coverage would fall below target.
- **Ring-specific buffer:** each ring maintains its own excess reserve and emergency reserve.
- **No cross-ring bailout by default:** CT and IT backing cannot be merged during stress.
- **Redemption queue:** when delivery capacity is constrained, valid requests are timestamped, visible and processed under pre-published allocation rules.
- **Essential-energy priority:** during physical shortages, an explicitly defined share of unencumbered emergency energy or current supply may be reserved for essential services. Energy already assigned as CT/IT backing can leave the reserve only through its matched redemption/burn or an explicitly recorded ring-local reserve reclassification. Priority rules must be based on transparent categories and cannot secretly alter token balances.
- **Project pacing:** new discretionary projects may be delayed during stress; existing project obligations and any priority projects follow their documented contracts.
- **Critical R&D continuity:** identify pre-approved R&D/development projects that improve energy efficiency, storage, essential production or critical infrastructure. Where feasible, preserve validated project milestones and essential operating capability instead of applying an indiscriminate cancellation rule. This priority remains subject to IT-ring backing, contractual commitments and physical resource availability.
- **Recovery gate:** normal issuance resumes only after coverage, power/delivery capability, attestation quality and operational metrics meet published recovery thresholds for a specified number of periods.
- **Power-liquidity trigger:** if available discharge power or location-specific delivery capability falls below the required redemption service level, constrain new redemption promises, enter the appropriate stress state and publish the shortfall even if total reserve kWh remains adequate.
- **Automatic impairment classification:** a ring is `IMPAIRED` exactly when verified eligible reserve falls below the required backing amount; governance cannot relabel it as normal.

The baseline should continue to permit CT and IT transfers between eligible accounts during a crisis unless a separate security or legal restriction applies. Stopping issuance is not the same as stopping circulation.

## 8.4 Crisis resource allocation

Physical energy rationing and monetary settlement are different processes.

The model must separately define:

- which loads are essential;
- who determines priority classifications;
- maximum energy delivery per period;
- treatment of households, critical public services and productive firms;
- how shortfalls are allocated within a priority class;
- whether unserved energy requests remain queued or expire;
- how the costs and distributional impacts are measured.

Do not assume that a token's existence guarantees immediate physical delivery when power, grid or storage capacity is unavailable.

## 8.5 Ring-specific protection

The Consumer Ring and Investment Ring require different crisis controls.

**Consumer Ring:** protect essential payments, household access to essential goods, CT reserve coverage and predictable redemption. Monitor affordability, shortages, payment continuity and concentration of CT holdings.

**Investment Ring:** protect transparent project accounting, avoid arbitrary confiscation of locked IT, preserve project records and stage-gate commitments, and distinguish viable long-term projects from projects that should be paused, restructured or closed. Protect the option to continue strategically important R&D where feasible, while applying the same reserve, contract and resource constraints as other projects.

A crisis response must not automatically liquidate all IT projects to create short-term CT liquidity.

## 8.6 Isolation firewall under external crisis

When an external financial crisis occurs, the baseline policy is containment rather than transmission:

- No emergency CT/IT issuance is permitted merely because an external bank, currency, exchange or payment network is failing.
- No external fiat liability or financial asset is accepted as replacement reserve.
- No automatic peg, swap line, bailout or cross-ring conversion is activated.
- External counterparties may not obtain control over internal issuance or reserve policy through debt covenants or collateral claims.
- The Gate may be paused if ownership, delivery, custody or audit cannot be verified; pausing the Gate does not by itself freeze valid internal CT/IT transfers.
- Internal payments continue under ordinary rules unless the internal chain, account security or physical delivery system is itself impaired.
- Any exceptional action must be logged, scoped, time-limited and visible to both rings.

Isolation is not a guarantee against price changes or shortages caused by external physical supply dependencies. Such events are handled as real-economy shocks under §8.4 and must be reported separately from financial contagion.

## 8.7 Crisis-resolution waterfall

For each ring, the simulator should apply this order:

1. Stop or limit new issuance according to the coverage and crisis state.
2. Use that ring's designated emergency reserve, if available and authorised.
3. Use that ring's surplus above the backing requirement.
4. Apply transparent physical-energy rationing and redemption queues where delivery capacity is constrained.
5. If backing is impaired, publish the shortfall and apply the documented claims-resolution policy; do not hide the loss, create unbacked tokens or draw on the other ring's committed backing.
6. Restore buffers before returning to normal issuance.

The precise loss-sharing rule in an actual insolvency is a governance and legal question. The simulator must compare candidate rules (for example, pro-rata treatment within a ring) rather than silently selecting one as a factual entitlement.

## 8.8 Crisis success criteria

A scenario is not considered resilient merely because token accounting remains balanced. Numeric pass/fail thresholds must be pre-registered under §10.9 before the scenario is run. Report at least:

- maximum reserve drawdown;
- minimum ring-specific coverage ratio;
- duration in each crisis state;
- essential-energy unmet demand;
- essential-goods unmet demand;
- payment interruption rate;
- redemption queue size and waiting time;
- firm survival and employment;
- project delays/failures;
- interruption and survival rates for critical R&D projects;
- recovery time to target buffers;
- distributional impact across households and firms;
- whether ring separation was preserved;
- whether the external financial firewall held (no unauthorised fiat/credit/financial claims entered);
- dependence on external suppliers, infrastructure and payment rails;
- whether financial shocks were contained while physical supply shocks were correctly reported;
- hourly/daily power coverage, location mismatch and peak delivery shortfall;
- reserve CAPEX, annualised carrying cost and operating cost as shares of real output and investment;
- asset concentration and correlated failure losses;
- time to independently verify and replace lost reserve;
- whether governance/attestation failures or false meter evidence altered issuance;
- external energy-price pass-through and arbitrage profit/loss under the Gate rules.

---

# 9. Parametric simulation model

## 9.0 Layered build sequence

Build and validate the model in this order:

1. **Aggregate stock-flow-consistent model:** a small number of sectors and equations that reconcile reserve, money, production, income, consumption, saving and investment. Use this layer to test reserve feasibility, money demand, velocity, pricing and Gate arbitrage quickly.
2. **Hourly energy/reserve module:** storage and energy-carrier state, conversion, kWh/kW, location, outage, degradation, delivery queues and environmental reserve losses. Couple this module to the aggregate model before making redemption-liquidity or crisis-resilience claims.
3. **Agent-based extension:** introduce heterogeneous Consumers, Firms, Investors, Providers and external participants only after aggregate mechanisms are understood. Increase the parameter count incrementally and justify each additional behavioural rule.
4. **R&D/innovation extension:** initially use exogenous validated innovation paths to test transmission into real prices and affordability; only later make innovation outcomes endogenous to IT funding, project selection, governance and adoption.

This is a research model, not a calibrated forecast of an existing Averato economy. There is no operating Averato economy from which to estimate all behavioural parameters. Every parameter must be labelled as measured, sourced, assumed, scenario-defined or unknown.

## 9.1 Scale parameters

- `N_C`: target CT ring size, expressed in kWh-equivalent.
- `N_I`: target IT ring size, expressed in kWh-equivalent.
- `N_agents`: counts of Consumers, Firms, Investors and Providers.
- `T`: number of periods.
- `period_length`: one month for the economic model in the baseline simulation.
- `energy_time_step`: one hour for reserve, power and redemption modelling in the first crisis-capable prototype.
- storage portfolio size, capacity and discharge-power profile.

Ring targets are planning parameters, not automatic mint entitlements.

## 9.2 Parameter groups

**Reserve and energy**

- selected reserve regime (`R1`/`R2`/`R3`/`R4`) and ring-specific reserve requirement ratios;
- asset mix, capacity, initial stored quantity/inventory and conversion equipment;
- class-specific conversion efficiency, auxiliary load, delivery loss and reserve haircut;
- installed CAPEX, useful life, maintenance, replacement, custody and audit cost;
- operational minimum, degradation, leakage, outage and replenishment-lag distributions;
- maximum discharge power, ramp rate, start-up time, delivery node and service window;
- reserve allocation by ring, emergency reserve policy and concentration limits;
- energy generation, imports, exports, demand and external energy-price process.

**Monetary policy and governance**

- issuance split/allocation policy and permitted recipients;
- ring target sizes and any hard caps;
- CT/IT redemption semantics, limits, fees, queues and burn rules;
- money-demand/liquidity-preference functions and savings behaviour;
- crisis thresholds, recovery conditions and authority mode;
- meter-attestation threshold, audit latency, custodian controls and evidence-failure assumptions;
- governance role separation and override permissions.

**Economic behaviour**

- population and agent heterogeneity;
- productivity and production functions;
- labour supply, wages and employment;
- consumption preferences and propensities;
- inventory targets and pricing rules;
- project cost, duration, risk, procurement route and returns;
- exogenous validated innovation paths for initial transmission experiments;
- later-stage R&D portfolio share, technical success, adoption probability and time-to-adoption;
- knowledge spillover, diffusion, learning-curve and obsolescence rates;
- cost-saving pass-through, competition and market concentration;
- firm entry, failure and default.

**External sector and Gate**

- external energy prices and price volatility;
- external fiat/inflation and counterparty conditions;
- Gate fees, delays, provider registration and import/export limits;
- end-use restrictions, resale possibilities and arbitrage behaviour;
- reserve acquisition and settlement policy;
- external supplier concentration and physical import dependence.

**Experiment controls**

- random seed;
- number of Monte Carlo replications;
- parameter sweep ranges;
- simulation horizon and warm-up period;
- hourly energy resolution and monthly economic period;
- scenario identifiers and pre-registered acceptance thresholds.

## 9.3 Scale-normalised metrics

Record absolute values and normalised values:

- CT per consumer;
- IT per investor;
- energy reserve per capita;
- energy consumption per capita;
- investment allocation as a share of total energy-denominated token stock;
- reserve coverage per ring;
- goods and services output per capita;
- employment and real output per capita;
- transaction volume divided by ring size;
- energy productivity.

A scale-invariance claim must be tested. It must not be assumed merely because variables are expressed per capita.

---

# 10. Required metrics, experiments and validation

## 10.1 Monetary and isolation metrics

- total CT and IT outstanding;
- ring-specific issuance and burn rates;
- transfers and transaction volumes;
- CT and IT velocity (with a stated formula);
- balances per capita and distribution/concentration;
- reserve coverage and excess buffer by ring;
- queued redemption requests and waiting time;
- issuance rejected due to reserve or crisis limits;
- external fiat/financial claims accepted (baseline target: zero as reserve or direct token backing);
- external financial liabilities and leverage (baseline target: zero);
- proportion of reserve under approved custody and independently verifiable;
- share of real-economy inputs sourced externally, reported separately from financial exposure;
- number and value of attempted Gate bypasses or unauthorised external flows;
- external energy price correlation and pass-through into reserve acquisition costs and internal price indices;
- estimated arbitrage band, potential arbitrage profit and realised arbitrage under each Gate rule;
- distribution of newly minted CT/IT by initial recipient and resulting concentration/Cantillon effects;
- governance actions, override frequency and attestation exceptions.

## 10.2 Energy metrics

- generation, imports and exports;
- gross stored energy and net eligible reserve;
- reserve allocation by ring;
- reserve utilisation, discharge power and duration;
- charge/discharge losses;
- energy consumption by sector;
- unserved demand and curtailment;
- storage outages, degradation and asset concentration;
- energy coverage and power coverage by ring, asset class, location/node and time window;
- peak discharge power, ramp capability, delivery duration and unserved redemption requests;
- reserve CAPEX, annualised capital recovery, OPEX, replacement cost, custody and audit cost;
- reserve cost ratios relative to real output, real investment and CT transaction volume;
- reserve replenishment lead time and expected cumulative loss during the top-up horizon.

## 10.3 Real-economy metrics

- real output and output per capita;
- production, inventory, sales and final consumption;
- price indices and price dispersion;
- employment, unemployment and wages;
- firm survival and failure rates;
- unmet demand for essential and discretionary goods;
- productivity and energy intensity;
- unit production cost by input category;
- quality-adjusted real prices and reference-basket affordability;
- cost-saving pass-through to consumers;
- real output and quality-adjusted output per unit of labour, energy, materials and capital.

## 10.4 Investment and R&D metrics

- IT committed, locked, released and burned;
- project pipeline and stage distribution;
- completion, failure and delay rates;
- productive capital created and depreciated;
- project output and realised returns;
- additional generation, storage or grid capacity created;
- concentration of investment by project, sector and investor;
- R&D/development commitments as a share of IT allocated to projects;
- project outcomes by research, pilot, validation, scale-up and adoption stage;
- technical success, adoption and diffusion rates;
- time from research start to validated deployment;
- productivity gains by sector and input type;
- knowledge spillovers and reuse;
- cost per validated innovation and cost per unit of productivity improvement;
- consumer benefit and cost-saving pass-through;
- critical R&D project continuation, suspension and recovery during crises;
- share of real output/investment absorbed by reserve maintenance and replacement;
- exogenous innovation pass-through to productivity, costs, prices, output and consumer affordability.

## 10.5 Required initial experiments

**A. Baseline operation** — stable generation, demand and productivity; verify that accounting balances and the economy operates without crisis.

**B. Energy supply shock** — reduce generation/imports by 10%, 20% and 40%, with different durations. Observe reserve depletion, issuance brakes, essential service continuity and recovery.

**C. Storage failure** — make a significant reserve asset unavailable or destroy a portion of stored energy. Verify immediate recalculation and ring-specific impairment handling.

**D. Demand surge** — increase essential and discretionary demand separately. Measure physical rationing, price response, redemption queues and distributional outcomes.

**E. Production downturn** — reduce productivity or make key inputs unavailable. Observe goods shortages even when monetary backing remains intact.

**F. CT/IT allocation comparison** — test multiple reserve allocations, including consumer-heavy, investment-heavy and target-based approaches.

**G. Investment delay and failure** — vary construction times, overrun probabilities and failure rates; measure the effect on productive capacity and IT lock-up.

**H. External shock** — restrict energy imports, exports or external fiat settlement. Test whether the external gate transmits instability into either ring.

**I. Scale sweep** — run comparable parameter sets at small, medium and large agent counts. Compare per-capita and ratio metrics.

**J. Compound crisis** — combine an energy shock, storage outage, production decline and project failures. Evaluate whether the crisis protocol preserves accounting integrity and essential activity.

**K. R&D portfolio comparison (later endogenous phase)** — only after the project-funding-to-innovation mechanism is explicitly specified, compare low, medium and high experimental shares of IT project commitments allocated to basic research, applied research, experimental development and deployment. Use uncertain project outcomes, delays, failures and adoption costs. Measure long-run productivity, real unit costs, consumer affordability and the effect on other investment categories. Do not select a preferred share in advance. This experiment must not be used to claim that funding automatically creates successful innovation.

**L. Innovation diffusion and pass-through** — hold the successful innovation pipeline constant while varying adoption speed, knowledge spillovers, market concentration and competitive pricing. Measure how much of each validated cost reduction reaches consumers, how much is retained by firms, and whether output/quality expands.

**M. R&D under crisis** — compare indiscriminate project pauses with a transparent policy that protects selected critical R&D milestones where feasible. Apply the same reserve backing and resource constraints in every scenario. Measure recovery time, essential-sector productivity and project survival.

**N. Innovation-led real growth** — test whether repeated productivity improvements raise quality-adjusted real output, lower real unit costs and expand reliable goods/services availability over a multi-year horizon, without assuming that CT issuance increases unless eligible energy reserve also increases. Report both long-run trend and downturns; do not score nominal token-supply growth as economic success.

**O. External financial isolation** — simulate external banking failures, fiat devaluation/inflation, credit freezes, exchange closures and payment-rail outages. Verify that no external financial claim enters reserve backing, no unauthorised CT/IT conversion occurs, and ordinary internal transfers continue where the internal infrastructure is available.

**P. Internal redemption/run shock** — generate sudden, correlated CT and IT redemption or exit requests, including hoarding and confidence shocks. Test queues, liquidity limits, ring-specific reserve drawdown, fair processing rules and recovery. Confirm that protecting one ring does not require using the other ring's committed reserve.

**Q. Isolation versus real-world interdependence** — separately shock external suppliers of critical goods, components, medicines, food, energy equipment and storage parts. Measure which effects pass through physical supply chains despite the monetary firewall. Compare alternative levels of import dependence without confusing financial insulation with autarky.

**R. Reserve architecture and feasibility sizing** — compare `R1_FULL_PAR_REDEMPTION`, `R2_FULL_RESERVE_RATE_LIMITED`, `R3_ENERGY_ISSUANCE_CAP` and `R4_HYBRID_RESERVE`. Sweep population, CT stock relative to monthly spending, reserve denomination, asset mix, capex, useful life, degradation, conversion efficiency, power rating, outage, top-up lag and custody/audit cost. Report required GWh/MWh, kW/MW, CAPEX, annualised cost and reserve cost ratios. Include the illustrative 10,000-person sizing case in §2.8 but do not treat it as a benchmark. Identify the parameter regions in which each regime is technically or economically infeasible.

**S. Structural Gate price transmission and arbitrage** — include external energy suppliers, providers, end-users and traders as standing model participants/processes, not merely one-off shocks. Vary external energy prices, fiat conditions, Gate fees, delays, registered-provider rules, end-use-only redemption, resale restrictions and power/location constraints. Estimate the internal/external energy price band and measure which external price changes pass into reserve costs, CT purchasing power and internal goods prices. Explicitly model direct and indirect arbitrage routes.

**T. Reserve liquidity and power shock** — keep total eligible reserve kWh constant while reducing discharge power, changing delivery location, imposing ramp constraints or causing node outages. Test whether a reserve with adequate energy coverage can still fail redemption service levels. Run hourly events and monthly economic aggregation.

**T2. Reserve cycling and service revenue** — compare static reserve storage with controlled cycling or grid-service participation. Track revenue, degradation, availability, power coverage, rebound charging requirements and any time interval in which the asset cannot count as backing. Reject strategies that create double counting or violate the selected reserve coverage/service level.

**U. Governance and attestation failure** — simulate false meter data, collusion between provider and custodian, compromised attestors, delayed verification, disputed ownership, policy capture and validator outages. Compare role separation, multi-party attestation, rule-based authority and discretionary-within-limits authority. Record wrongful issuance and time to detect/correct.

**V. Comparative monetary architecture** — under identical population, production, energy and shock assumptions, compare Averato variants with (a) fiat plus central-bank intervention, (b) a non-redeemable energy-capped token, (c) a conventional commodity-reserve model, and (d) the Averato ring-separation variants. State the comparator rules and limitations; do not assume any comparator is automatically superior or equivalent.

**W. IT reserve duration and procurement counterfactuals** — compare full reserve held for the entire project term, maturity/stage-matched reserve designs, non-redeemable issuance-cap semantics and a controlled rate-limited project settlement bridge. Measure storage costs, reserve liquidity, project procurement success, cross-ring contagion, ring separation and project output. Treat the bridge as a counterfactual, not a selected design.

**X. Exogenous innovation transmission** — hold the innovation path independent of Averato funding in the initial experiment. Introduce validated productivity shocks by sector and vary adoption speed, competition, market concentration and pass-through. Test whether the monetary and goods-market structure transmits an externally generated productivity improvement into lower quality-adjusted real prices, increased affordability or expanded output without assuming that R&D funding caused the innovation.

## 10.6 Reproducibility

Every experiment must record:

- full configuration and parameter values;
- software and specification version;
- random seed;
- initial state;
- number of periods and replications;
- scenario description;
- output data and metric definitions;
- warnings, failed invariants and crisis-state events.

Stochastic experiments should report distributions, percentiles and confidence intervals, not only mean outcomes.

## 10.7 Critical unresolved design issue: IT-to-project procurement

The strict ring rules create an important operational question:

- Investors hold IT only.
- Firms hold CT only.
- IT cannot be converted into CT.
- Projects nevertheless need to acquire labour, materials, equipment and services from the real economy.

The specification must define how an IT-funded project obtains those real inputs without silently introducing CT/IT conversion or permitting ordinary firms to hold IT.

This is not a minor implementation detail. It determines whether the Investment Ring is a real project-financing mechanism or only a project-allocation/participation registry.

The design must also justify why the IT itself is energy-backed, what holder claim the backing represents, whether that claim is redeemable during the full project term, and whether tying reserve up for multi-year projects is economically sustainable. These issues connect directly to §5.10.

Candidate designs to evaluate explicitly include:

1. IT as a ring-2 project commitment or participation unit, while project procurement is separately funded through a CT budget whose source is transparently identified.
2. A restricted project contract with separate CT and IT sub-ledgers, where CT procurement funds must be obtained independently and no cross-ring netting or conversion is allowed.
3. A restricted, reserve-neutral, rate-limited project settlement bridge at energy parity, tested only as a counterfactual. It must specify who can use it, eligible projects, rate/volume limits, settlement timing, pricing, redemption rights, and how both ring-specific reserve ratios remain intact.
4. A project procurement model in which the project sponsor or a separately funded procurement agent holds CT independently of the Investor's IT position; no automatic conversion or entitlement is implied.

Until one design is selected, the first simulator may model IT project commitments and project output abstractly or parameterise procurement as an explicit external input. It must label this limitation and must not claim to have fully simulated real-world investment finance.

## 10.8 Design Gate dependencies and implementation blockers

The following decisions must be resolved or deliberately parameterised before the corresponding implementation phase:

| Decision | Required before | Reason |
|---|---|---|
| Reserve asset classes, backing regime and reserve feasibility envelope | 0.0.3 prototype is treated as representative | Determines what counts as backing and whether the target scale is feasible |
| Redemption contract, meter boundary, service window and power requirement | 0.0.3 redemption implementation | Determines whether CT/IT is a redeemable claim or issuance cap and what constitutes successful settlement |
| External energy market, Gate price formation and resale/arbitrage assumptions | 0.0.4 Gate simulation | The Gate is a standing channel for external price transmission |
| IT backing semantics, maturity and project procurement route | 0.0.6 investment implementation | Determines whether the Investment Ring can actually procure real inputs and whether backing is immobilised for years |
| Attestation, custodian, issuance authority and minted-token distribution | Any issuance prototype; must be represented in 0.0.3 | The off-chain evidence/governance path controls the monetary base |
| Crisis triggers, power coverage and top-up lag | 0.0.4 crisis/redemption experiments | Needed to define `STRESS`, `EMERGENCY`, `IMPAIRED` and recovery |
| Money demand, price formation and real-account closure | 0.0.5 macro model | Needed to interpret inflation, deflation, velocity and affordability |
| Innovation funding causality and adoption parameters | Endogenous R&D phase only | Early innovation transmission tests must keep innovation exogenous |

A small design sprint must precede the full 0.0.3 implementation. It may leave choices open, but each must be explicitly represented as a model variant with an identified blocker, not silently fixed in code.

## 10.9 Pre-registered pass/fail criteria and comparators

Before running a crisis or performance experiment, record the acceptance thresholds, measurement window, population affected, comparator configurations and confidence/statistical treatment. Criteria must be set before observing the results; they must not be changed after a run merely to classify an unfavourable result as successful.

At minimum, the validation suite must include a compound benchmark with a **40% reduction in deliverable energy availability sustained for six months**, plus an independent reserve asset/power outage variant. Before running it, the project must specify numeric limits for:

- maximum unmet demand for essential goods and services;
- maximum interruption rate for internal CT settlement;
- maximum redemption queue duration and unserved valid claims (where redemption rights exist);
- minimum reserve energy and power coverage;
- maximum time in `STRESS`/`EMERGENCY` and maximum recovery time;
- acceptable firm survival/employment and critical project interruption;
- maximum reserve-system cost as a share of real gross value added and real investment.

The numeric values remain TBD until the design authority selects them and documents the rationale. The simulator must report pass, fail or inconclusive for each criterion, rather than a single opaque resilience score.

Every major experiment must include relevant comparators under the same shocks and physical-resource assumptions: fiat with central-bank intervention, a non-redeemable energy-capped token, a commodity-reserve model, and the alternative Averato reserve/ring-separation variants. Differences in legal claims, monetary policy and redemption rights must be documented so that unlike models are not presented as identical.

---

# 11. Formal verification approach

## 11.1 State-transition model

The formal model should represent:

- token balances and total supplies;
- reserve lots and their unique allocation;
- storage asset states and reserve eligibility;
- agent/account types;
- project escrow and lifecycle state;
- crisis state per ring;
- event history or sufficient accounting evidence.

Use exact arithmetic. For Lean proofs, rational numbers or scaled integers are preferred over floating point. The executable simulator should use compatible fixed-point or integer subunits.

## 11.2 Core invariants

**I1 — Protocol-transition backing safety**

For the selected reserve regime, every authorised protocol transition (mint, transfer, escrow, burn, redemption settlement, reserve allocation or project settlement) must preserve the required backing floor for each ring, provided the pre-state is not already `IMPAIRED`. In a full-reserve regime this means:

\[
R_{CT}\geq CT_{total}\times 1\text{ kWh}
\]

\[
R_{IT}\geq IT_{total}\times 1000\text{ kWh}
\]

A regime with a different required reserve ratio must state that ratio explicitly; it must not be described as full backing. Physical degradation, theft, outage remeasurement, damage or another external reserve-loss event is an environment transition, not an ordinary protocol transition. It may reduce coverage, but it must trigger the impairment rule immediately and cannot be hidden by retaining a stale reserve value.

**I2 — No double allocation**  
Every reserve lot or energy sub-quantity is assigned to at most one compartment at a time.

**I3 — Ring separation**  
Consumer/Firm accounts hold no IT; Investor accounts hold no CT; ordinary accounts never mix token types.

**I4 — Non-negative balances and reserve**  
All token balances, storage states and reserve allocations are non-negative.

**I5 — Authorised issuance only**  
Only the authorised mint transition can increase CT or IT supply, and it must satisfy the ring-specific reserve and crisis preconditions.

**I6 — Token conservation under transfer**  
Transfers and escrow movements preserve total supply of the relevant token.

**I7 — Energy accounting conservation**  
Storage, generation, imports, consumption, exports and losses reconcile within explicitly stated measurement tolerances.

**I8 — Redemption consistency**  
A completed redemption burns only the token amount corresponding to successfully delivered reserve energy. Failed delivery does not burn tokens.

**I9 — Project accounting**  
Locked, released, spent or returned IT reconciles with project contract state. Project completion cannot create tokens by itself.

**I10 — Inventory conservation**  
Production, imports, sales, consumption, spoilage and exports reconcile.

**I11 — Crisis guardrails**  
When a ring enters a state that disables issuance, no mint transition for that ring is reachable until the recovery conditions are satisfied.

**I12 — Innovation is not issuance**  
Research success, knowledge creation, productivity improvement, project completion or growth in real output cannot by themselves increase CT or IT supply or release reserve. Any token-supply change must still pass through the authorised mint/burn transitions and satisfy the ring-specific reserve rules.

**I13 — External reserve isolation**  
External fiat balances, debt claims, securities, derivatives, forecasts and unverified promises of energy cannot be counted as eligible reserve or used to authorise token issuance. Only a verified eligible stored-energy lot (including any approved energy carrier with a validated conversion path) that has passed through the Gate and has been assigned exactly once to an eligible reserve compartment may support a later mint transition.

**I14 — No unauthorised external or cross-ring conversion**  
No ordinary transition directly converts CT or IT into external fiat, converts external fiat into CT/IT, or converts CT into IT or IT into CT. Any later authorised real-trade gateway must be separately specified and proved not to violate ring separation, reserve backing or the external isolation boundary.

**I15 — Exact impairment classification**

For each ring with `RequiredReserve > 0`, `IMPAIRED` holds if and only if its coverage ratio is below 1.00, equivalently verified net eligible reserve is below the required reserve amount for outstanding tokens/claims under the selected regime. If `RequiredReserve = 0`, coverage is `N/A` and the ring is not `IMPAIRED`. Quarantined or unverified reserve is excluded. Power/delivery shortfall alone is handled by the relevant stress/emergency state unless it also causes the energy backing requirement to fail.

**I16 — Attestation and role separation**  
No single actor or account may unilaterally create a reserve lot, independently attest all evidence for that lot, authorise issuance and receive the entire resulting token allocation. The exact multi-party threshold is a governance parameter, but the execution model must enforce distinct permissions and an auditable evidence path.

**I17 — Power/delivery claim consistency**  
A completed redemption must satisfy both the required energy quantity and the selected service-level power/location/time constraints. A request that cannot be delivered must remain queued, be rejected or be handled under the published failure rule; it must not be recorded as delivered or trigger a token burn.

## 11.3 Proof strategy

- Prove each transition's preconditions and postconditions.
- Prove reserve allocation uniqueness and no-double-pledge.
- Prove mint transitions preserve the ring-specific backing invariant.
- Prove transfers preserve total supply and wallet separation.
- Prove that external fiat and financial claims cannot alter reserve eligibility or token supply.
- Prove that no transition permits unauthorised fiat/CT/IT conversion or cross-ring netting.
- Prove successful redemption reduces tokens and reserve by matching amounts.
- Prove that environmental reserve-loss/degradation events recalculate eligible reserve, and that `IMPAIRED` holds exactly when the selected backing requirement is not met.
- Prove reserve-loss events cannot mint additional tokens and trigger the published crisis controls.
- Prove attestation, custody, policy and issuance permissions are separated according to the selected governance configuration.
- Prove that redemption settlement checks both kWh and kW/location/time constraints before burning tokens.
- Prove recovery transitions require the published coverage and operational thresholds.
- Prove that innovation validation, adoption, productivity changes and real-output changes do not alter token supply or reserve allocation.
- Strengthen invariants where aggregate totals are insufficient; use reserve-lot-level accounting for I2.

## 11.4 Formal scope limitation

Formal verification demonstrates that the coded transition rules preserve specified properties. It does not prove that the rules create a prosperous, fair or stable economy. Those are matters for simulation, scenario analysis, empirical calibration and governance review.

---

# 12. Software and experiment architecture

Suggested project structure:

```text
AveratoPaymentRings/
├── spec/
│   ├── Averato_Payment_Rings_v0.0.2.md
│   └── lean/
│       ├── Types.lean
│       ├── ReserveAssets.lean
│       ├── EnergyLedger.lean
│       ├── MonetaryLedger.lean
│       ├── Transitions.lean
│       ├── Invariants.lean
│       ├── Governance.lean
│       ├── Crisis.lean
│       └── Reachability.lean
├── sim/
│   ├── core/                 # State, event engine and deterministic scheduling
│   ├── aggregate/             # First stock-flow-consistent macro model
│   ├── energy_hourly/         # Reserve assets, kWh/kW, conversion, nodes and queues
│   ├── ledgers/               # Energy, money, project and real-economy ledgers
│   ├── governance/            # Attestation, custody, policy and audit roles
│   ├── markets/               # External energy, goods, labour and investment markets
│   ├── agents/                # Agent-based extension after aggregate validation
│   ├── projects/              # Project lifecycle and risk
│   ├── innovation/            # Exogenous shocks first; endogenous R&D in later phase
│   ├── crisis/                # Crisis states, buffers and recovery rules
│   └── validation/            # Reconciliation, property-based and invariant checks
├── experiments/
│   ├── reserve_feasibility.py
│   ├── gate_arbitrage.py
│   ├── energy_power_liquidity.py
│   ├── baseline_aggregate.py
│   ├── governance_failure.py
│   ├── crisis_comparators.py
│   └── scale_sweep.py
├── analysis/
├── configs/
└── README.md
```

The simulator must:

- implement the aggregate stock-flow-consistent model before a large agent-based model;
- couple an hourly energy/reserve model to the monthly economic model before making redemption-liquidity claims;
- load all parameters and reserve/redemption/governance regimes from explicit configuration files;
- use deterministic event ordering for a fixed seed;
- check accounting, properties and invariants after every atomic transition in debug/test mode;
- include property-based tests and adversarial reserve/attestation cases from the first prototype;
- support Monte Carlo and sensitivity analysis after deterministic baseline tests pass;
- save initial and period-end states, audit evidence and parameter provenance;
- distinguish model errors from expected crisis/impairment states;
- emit absolute, scale-normalised, reserve-cost and distributional metrics.

---

# 13. Ledger and blockchain implementation boundary

The intended deployment environment is the project's own fork of the æternity blockchain, using Proof of Stake, zero transaction cost by design, and the project's smart-contract capabilities.

This information is recorded for architectural planning, but **the blockchain is not part of the economic definition in v0.0.2**. The simulator should first define and test the economic state transitions independently of the chain.

Implementation principles for a later phase:

- Smart contracts should enforce wallet separation, authorised issuance, reserve allocation uniqueness, escrow restrictions and auditable state transitions.
- The chain's zero user-facing transaction fee must not be interpreted as zero operating cost. Storage, metering, custody, validators, computation, communications and physical energy delivery still have costs.
- A zero-fee design requires explicit anti-spam and resource controls that do not rely solely on per-transaction fees (for example, execution limits, quotas, permissions or rate limits).
- Proof-of-Stake security, validator availability, finality, governance, contract upgrade authority and recovery from chain outages require a separate technical specification.
- The economic simulator must include infrastructure outage scenarios even if the chain is designed for high availability.
- A later refinement phase must demonstrate that the deployed contracts implement the same transitions and constraints as the reference model.

No assumptions about the fork's precise consensus parameters, throughput or contract language are made in this document.

---

# 14. Development roadmap

A short **Design Gate** must precede treating the first executable model as a representative Averato simulation. This is a risk-reduction activity within v0.0.2, not a version-number change.

| Phase | Objective | Deliverable / exit condition |
|---|---|---|
| Design Gate (within 0.0.2) | Resolve or explicitly parameterise existential design choices | Reserve feasibility sheet and architecture comparison; redemption semantics and meter boundary; external Gate/arbitrage model; IT backing and procurement alternatives; governance/attestation and issuance distribution; pre-registered crisis success criteria |
| 0.0.3 | Aggregate stock-flow-consistent accounting prototype | Energy reserve classes, CT/IT ledgers, mint/transfer/burn, reserve allocation, governance permissions, property-based tests and a small Lean kernel developed in parallel; no large agent population |
| 0.0.4 | Time-resolved reserve and Gate model | Hourly reserve asset model, conversion, kWh/kW, location, degradation, outage, external energy prices, Gate rules and redemption queues |
| 0.0.5 | Aggregate macroeconomic model | Production, labour, income, goods/services, money demand, velocity, price formation, saving and stock-flow closure |
| 0.0.6 | Investment architecture | IT backing/maturity semantics, project lifecycle, procurement interface, bridge counterfactual and project risk |
| 0.0.7 | Exogenous innovation transmission | Productivity improvements supplied independently of Averato funding; test cost reduction, price pass-through, affordability and output |
| 0.0.8 | Agent-based and endogenous R&D extension | Heterogeneous agents, project-selection incentives, R&D success/failure, adoption and diffusion; parameter count increases only where justified |
| 0.0.9 | Comparative crisis and validation suite | Stress tests, benchmarks/comparators, sensitivity analysis, calibration where data exists, reproducible results and pre-registered pass/fail evaluation |
| 1.0.0 | Validated reference model | Stable specification, executable simulator, formal evidence, economic validation and documented limitations |

The roadmap is dependency-ordered. Redemption semantics and the meter boundary block a meaningful redemption prototype; the Gate price/arbitrage mechanism blocks a credible external-isolation simulation; IT backing/maturity/procurement blocks a complete Investment Ring simulation; and money demand/price formation block claims about affordability or macroeconomic stability. Lean ledger proofs and property-based tests begin alongside 0.0.3, not at the end.

A phase should not be declared complete merely because code exists; its exit criteria and tests must pass.

---

# 15. Acceptance criteria for v0.0.2

The specification is ready to guide the first prototype when the following are understood and testable:

- [x] CT and IT denominations are defined.
- [x] Monetary/financial isolation is stated as the first objective, distinct from total autarky.
- [x] The external Gate is defined as a verified physical-energy interface, not a direct fiat-to-token converter.
- [x] External energy acquisition and redemption are treated as structural price/arbitrage channels, not only isolated shocks.
- [x] Historical cumulative production and future generation are excluded as reserve backing.
- [x] Multiple stored-energy reserve classes and conversion/deliverability criteria are identified for evaluation; the final mix is not selected.
- [x] Full par redemption, rate-limited redemption, issuance-cap and hybrid reserve semantics are separated as distinct candidate regimes.
- [x] An illustrative reserve-feasibility sizing calculation and cost model are included; numerical inputs are scenario assumptions, not validated benchmarks.
- [x] Reserve eligibility, ring allocation and no-double-pledge rules are defined.
- [x] Ring-specific backing equations and coverage ratios are defined.
- [x] Energy, monetary and real-economy ledgers are separated.
- [x] The previous money-equals-goods-inventory condition is removed as a hard invariant.
- [x] Crisis states, issuance brakes, reserve-loss handling and recovery principles are specified.
- [x] Energy coverage and power/delivery coverage are distinguished.
- [x] `IMPAIRED` is defined by a precise reserve-backing test; protocol-safety and environmental-loss properties are separated.
- [x] External financial contagion and internal redemption/run shocks are treated as distinct scenarios.
- [x] The Investment Ring lifecycle is defined at a conceptual level.
- [x] R&D, innovation, adoption and productivity growth are identified as a primary purpose of Investment Ring activity.
- [x] Real unit costs, quality-adjusted prices, productivity gains and cost pass-through are identified as distinct simulation outcomes.
- [x] The CT/IT project-procurement interface and IT reserve-duration problem are explicitly identified as unresolved rather than hidden.
- [x] Governance, meter attestation, custody and token distribution are explicit model components.
- [x] A stock-flow-consistent aggregate model is the first economic simulator layer.
- [x] Early productivity-transmission experiments use exogenous innovation paths rather than assuming R&D funding causes success.
- [x] The roadmap brings the Design Gate, early formal kernel and property-based tests forward.
- [x] Comparative architectures and pre-registered crisis success criteria are required.
- [x] Lean verification properties and simulator boundaries are identified.
- [ ] Reserve architecture and redemption semantics are selected after feasibility and arbitrage analysis.
- [ ] Reserve asset cost and performance assumptions are sourced/calibrated for the target scale.
- [ ] Numerical defaults for energy/power coverage targets, buffers and crisis thresholds are calibrated.
- [ ] CT redemption delivery terms, meter boundary, service level and rate limits are selected.
- [ ] The boundary and settlement rules for non-energy external trade are defined.
- [ ] Governance and audit controls, attestation thresholds and role separation for the external Gate are selected.
- [ ] Initial token distribution/recipient policy is selected and its distributional effects tested.
- [ ] External energy price formation, Gate fees/delays and end-use/resale restrictions are modelled.
- [ ] IT backing/maturity/redemption and project-return rules are selected.
- [ ] The IT-to-project procurement interface is resolved.
- [ ] A deterministic prototype passes ledger and transition tests.

---

# 16. Open design decisions

The following decisions should be settled through explicit design review and experiments. Their dependencies are part of the roadmap; unresolved items must remain visible as configuration variants or blockers, not silent implementation assumptions.

### 16.1 Design Gate: must resolve or parameterise before 0.0.3 is treated as representative

1. Which reserve regime is intended: full par redemption, full reserve with rate-limited/end-use redemption, energy issuance cap without unconditional redemption, or hybrid?
2. What exactly does a CT or IT holder have a right to receive, at what meter boundary, delivery node, time window, power level, queue priority and service level?
3. Which reserve asset classes qualify, including batteries, pumped hydro, hydrogen and fuel inventories; what conversion path, haircuts, custody and environmental criteria apply?
4. What target population, CT stock relative to monthly expenditure, reserve denomination/value and geography define the first feasibility sizing case?
5. Which Gate interactions are allowed, and how are external acquisition price, Gate fee/delay, registered-provider rules, end-use-only redemption and external resale/arbitrage represented?
6. Who attests physical meter evidence, who holds custody, who authorises minting, who applies policy, and who receives newly minted tokens?
7. What minimum role separation and multi-party evidence threshold are required to prevent a provider/custodian/attestor from unilaterally manufacturing eligible reserve?

### 16.2 Must resolve before investment/R&D implementation

8. Why is IT energy-backed, what claim does its backing represent, and how long must the reserve remain allocated while a project is funded or operational?
9. What happens to IT on project completion, maturity, failure, cancellation, exit or liquidation?
10. How does an IT-funded project procure labour, materials, equipment and services from CT-only Firms?
11. Should a restricted, rate-limited, reserve-neutral energy-parity settlement bridge be tested or rejected? What specific threat does strict ring separation prevent, and does each bridge design reintroduce that threat?
12. What project returns, output-sharing and loss-sharing rules are compatible with the no-interest principle and the chosen ring architecture?

### 16.3 Must resolve before macro and crisis claims

13. What money-demand, savings, velocity, price-formation and wage-adjustment mechanisms are used in the aggregate model?
14. What hourly power, location, ramp, outage and top-up-lag assumptions define redemption liquidity and crisis states?
15. What target coverage margin follows from expected reserve decay/loss over the replenishment horizon and a selected tail-risk tolerance?
16. What site, technology, custodian and node concentration limits apply?
17. What measurable pass/fail criteria define resilience, including essential unmet demand under a specified compound shock, payment continuity, maximum queue time and recovery time?
18. Which comparator models and common assumptions are required to assess whether Averato performs better or worse than alternatives?
19. What share of real output and investment may reasonably be absorbed by reserve capex, operations, custody, audit and replacement before the reserve design is judged uneconomic?

### 16.4 Later governance, R&D and external-economy questions

20. How should rule-based and discretionary-within-limits policy authorities be compared, and what decisions require public notice, multi-party approval or review?
21. How should false meter evidence, collusion, custodian failure, audit delay and validator/contract outages be penalised and remediated?
22. Which R&D and development areas should receive priority, and how should priorities be determined without hard-coding political or sectoral assumptions into the model?
23. What portfolio share, if any, should be targeted for basic research, applied research, experimental development and deployment?
24. What rules govern knowledge ownership, licensing, publication, shared standards and spillovers?
25. How should the simulator measure quality-adjusted output and real unit cost across heterogeneous goods and services?
26. What competitive conditions and pricing mechanisms determine whether productivity-driven cost savings reach consumers?
27. How should critical R&D continuity be balanced against crisis-time resource constraints and the need to rebuild ring reserves?
28. Does isolation prohibit all external financial liabilities, or may tightly limited and fully disclosed non-monetary operating obligations be permitted? The baseline assumes no external financial leverage or backing claims.
29. Which external real-economy transactions are permitted, and how are they settled without a direct fiat/CT/IT bridge?
30. What dependency threshold should trigger diversification or localisation of critical external suppliers and infrastructure?



---

# 17. Final design principle

Averato must not define resilience as the mere preservation of token balances or the absence of mathematical errors. Its first defence is a clearly enforced monetary and financial perimeter: internal money and reserve rules must not be directly controlled by, backed by, or exposed to external fiat and credit systems. This is monetary isolation, not a claim that the real economy can avoid every external supply, energy-price or infrastructure shock. The Gate's real-market links must be measured, and the reserve's full economic cost must be proportionate to the benefit it provides.

The objective is to create a system that is **isolated at its monetary boundary, defensively resilient during crises, and dynamically productive over the long term**, in which:

- external monetary and financial contagion is contained by a narrow, auditable Gate;
- monetary claims or issuance limits have precisely stated, transparently measured energy-reserve semantics;
- the reserve architecture is technically deliverable and economically feasible at the intended scale, including its capital, power, custody and replacement costs;
- each ring has its own reserve, rules and crisis protections;
- CT and IT are isolated from each other and from external monetary systems;
- physical energy, money and goods remain separately accounted for;
- economic activity can continue through ordinary shocks where actual resources permit;
- unbacked issuance and hidden cross-ring support are prevented;
- crises trigger predictable, auditable and proportionate responses, with energy solvency distinguished from power and delivery liquidity;
- the energy Gate's structural price transmission and arbitrage channels are explicitly understood and controlled rather than assumed away;
- physical attestation, custody, governance and token distribution are separated and auditable;
- Investment Ring activity can support research, development, innovation and diffusion that improve productivity and reduce quality-adjusted real unit costs;
- cost savings, quality improvements and expanded productive capacity are measured rather than assumed;
- sustainable growth is evaluated through real output, affordability, resilience and useful economic activity—not merely through growth in token supply; and
- the model can be tested, challenged and improved through reproducible experiments.

**Averato's resilience must come from explicit reserves, sound accounting, credible rules and productive capacity—not from an assumption that a crisis will not happen. Its long-term growth must come from successful development and productivity improvements—not from issuing more tokens without additional eligible reserve.**

---

## Document control

| Item | Value |
|---|---|
| Name | Averato Payment Rings |
| Version | 0.0.2 |
| Status | Research design draft |
| Date | 2026-12-06 |
| Previous | 0.0.1 |
| Next target | 0.0.3 – Design-gated aggregate accounting prototype |

**End of Functional and Simulation Specification – Averato Payment Rings v0.0.2**
