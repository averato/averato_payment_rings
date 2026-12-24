# Averato Payment Rings — what exists today, and what is planned

**Date:** 14 December 2026; updated 17 December (voting live, offline payments, the operator role, x402 for AVERa, the AVERa marketplace). **Scope:** the rings' design, the platform that runs them (the Averato Ledger on Averato's
æternity fork), the Averato Messenger (the citizens' only payment instrument), metering, and the simulator that
tests the rules. **Sources:** the code and deployments as they stand (rings repository `averato_payment_rings`,
platform `averato_city_platform`, messenger `averato_payment_messanger`), not earlier documents.

**How to read the status marks:**

| Mark | Meaning |
|---|---|
| **LIVE** | Running on averato.com / city.averato.com with real accounts |
| **TEST CITY** | Running on the test city (development chain, test AVER), not on live |
| **BUILT** | Code exists and is tested, not deployed anywhere |
| **PLANNED** | Designed or decided, not built |
| **OPEN** | Waits for a decision |

---

## 1. What the Payment Rings are

The rings are a money system for a city in which money comes from electricity actually delivered and from
interest-free credit, never from buying it for euros (once the transition ends), and never from interest or fees.

### 1.1 Three rings, one family of tokens (owner decision OD-1, OD-10)

| Ring | Token | Unit | Who holds it | What it is for |
|---|---|---|---|---|
| **Consumer Ring** | **AVER** (spec symbol CT) | 1 AVER = 1 kWh | People, firms | Everyday payments, wages, electricity bills |
| **Agent Ring** | **AVERa** (AT) | 1 AVERa = 1 kWh | A person's or firm's AI agents; allowed providers | Machine-to-machine payments: compute, inference, services |
| **Investment Ring** | **AVERi** (IT) | 1 AVERi = 1 MWh of a named asset's output | Verified investors (only through the Investment eAgent, OD-9) | Financing productive capacity |

- In programs (API fields, offers, records) the values are written exactly **"AVER"**, **"AVERa"**, **"AVERi"**, with
  capitals, so they are told apart at a glance.
- Wherever a person reads an amount, the ring is named in words beside the symbol ("5 AVERa, your agents' money"),
  because AVER and AVERa differ by one letter.
- AVER and AVERa meet only through the **bridge**, 1:1, within limits. AVERi is strictly separate from both. Nothing
  converts any of them into euros or other currencies (general convertibility is prohibited).

### 1.2 The rules that are not negotiable

| Rule | Source |
|---|---|
| No interest, no financial speculation, zero transaction fees | OD-2 |
| A household is never cut off from electricity for unsettled debt; it is restricted instead: no new credit and no moving AVER to its agents, while its consumption still creates AVER for its producer | C8 |
| Electricity first: essential bills are settled before payments towards agents | S-9, S-10 |
| Essential credit is interest-free and used only for electricity | S-13, C4 (the household signs each draw) |
| No penalty or interest for a delay ("nothing is added for the delay") | FI-04 |
| The Messenger is the citizens' only payment instrument | OD-3 |
| The rings run on the Averato Ledger the Messenger uses, on Averato's æternity fork | OD-8 |
| Investment inside the rings only through the Investment eAgent | OD-9 |

---

## 2. Current functionality

### 2.1 Consumer Ring (AVER)

| Function | How it works | Status |
|---|---|---|
| Accounts and balances | Every participant (person, company, agent, machine) has a chain account; balances read in ~10 ms (gateway fast reads) | **LIVE** |
| Payments between people and firms | `POST /v1/transfers` → `AverToken.transfer`; a person's wallet signs the exact text | **LIVE** |
| AVER created from electricity | Producer and consumer meters sign hourly readings; only consumption **matched** with a ring producer's output in the same hour becomes AVER (to the producer) and electricity debt (to the consumer) | **LIVE** (contract), producers on test city |
| Electricity bill | `GET /v1/energy/bill`: this cycle's metered part (`this_cycle`), what is left from earlier cycles (`overdue`, with the cycle it comes from), what more is expected this cycle, the due date, household and restriction status | **TEST CITY** (Ledger code live, no live meters) |
| Settling the bill | `POST /v1/settlements`; the debt is destroyed with the AVER paid | **LIVE** (contract); test city with households |
| Household essential credit line | Interest-free, electricity only; a settlement may draw on it in the same signed step (`settle_with_credit`: "0.5 AVER of your own money and 0.81 AVER drawn from your interest-free essential credit line"); repayment `POST /v1/credit/repay`; `GET /v1/credit/essential` shows limit, drawn, room and days of cover (from actually metered hours) | **TEST CITY** |
| C8: a household never cut off | The contract accepts a household's readings even with overdue debt; only new credit and issuance stop; the screen says "your electricity keeps flowing" | **TEST CITY** (live EnergyMint is the earlier version) |
| Firm credit lines | Interest-free, no fee, no term, **companies only** (owner, 16 Dec: a sole trader's personal account is refused, `firm_line_for_companies`): opened by the operator up to its cap or by the admin (`POST /v1/credit/lines`, kind firm), the firm draws (new AVER into its account) and repays (burned); a draw waits while electricity is overdue; `GET /v1/credit/line` | **TEST CITY** (the companies-only rule **LIVE**) |
| Buying AVER for euros from producers (the exchange) | Transitional (D-1): stays until delivery issuance and credit are live; 5 % discount stays (C7) | **LIVE** |
| Selling AVER back through the escrow | `AverEscrow` (D18) | **LIVE** |
| Marketplace between contacts | `MarketEscrow` with time locks and disputes, no admin; relays paid in introductions, never money (D-2); formats v0.3/v0.4 agreed with FVLLMP | **LIVE** (AVER escrow); market screens on test city |
| Offline payments | An offline purse (`OfflinePurse`, no admin): AVER set aside online; the payer's phone signs payment notes (QR code or text) that redeem once each when the Ledger is back, never beyond the purse; released after 3 days' notice; a dated purse certificate with the chain height. Sizes from F-30/F-33: 14 days of a household's basket, 14 days of a firm's own wages | **LIVE** (contract and API; no AVER on live yet), proven end to end on the test city |
| Payment requests, split bills, refunds | Ledger payment requests and refunds | **LIVE** |

### 2.2 Agent Ring (AVERa)

| Function | How it works | Status |
|---|---|---|
| AgentToken (AVERa) | Held only by registered agents (each bound to its principal) and allowed holders (providers, escrows); never by a person | **TEST CITY** |
| Bridge in (top up) | The principal moves its own AVER into its agent's AVERa, 1:1, within its **ceiling** and capped at what is left after its electricity bill (essential first) | **TEST CITY** |
| Bring back | AVERa back to the principal's AVER; an own-key agent's AVERa moves only with the agent's own signature (the principal after 90 dormant days) | **TEST CITY** |
| Agent limits | Per payment, per day, per period, set by the principal on AgentToken (`ring: "AVERa"`); unknown ring values are refused | **TEST CITY** (Ledger live, no Agent Ring contracts on live) |
| Agent payments | `POST /v1/agents/pay`; fee-free rate limits (minimum 0.01 AVERa, 1,000 a day), shown to the person before a refusal (`rules` in `/v1/agents/mine`) | **TEST CITY** |
| Providers paid in AVERa | Admin allows a provider to hold AVERa (`/v1/rings/holders`); the provider brings its AVERa back to its own AVER (`/v1/rings/bring-out`) | **TEST CITY** |
| Metered compute sessions (Ledger) | `SessionEscrow`: the agent holds an amount for a provider, signs running totals off the chain, the provider closes once (total to it, the rest back); abandoned sessions reclaimed in one transaction; `GET /v1/agents/sessions` shows what is held now and per-provider day totals. No admin, no fee | **TEST CITY** |
| Own-key agents | The agent's key stays in its node; the Ledger prepares, the agent signs; account opened with the agent's signature on a text naming owner and agent | **LIVE** (accounts), Agent Ring parts test city |
| Paying by signed authorization (x402 for AVERa) | The agent signs a text it can read (`"averato-x402-v1:"` + JCS of from, to, amount, asset, network, reference, validBefore, nonce); `AgentToken.transfer_with_authorization` checks the signature, each nonce once, the expiry and the agent's limits; the gateway is the x402 facilitator (`/x402/supported`, `/verify`, `/settle`; a lost answer is `settlement_unknown`, never retried). Agreed with FVLLMP (eagent #129); their end-to-end run passed (3 payments, every refusal held) | **TEST CITY** |
| The AVERa marketplace | A deal is in one ring (`ring` "AVER" or "AVERa" in the offer's signed terms, v0.4): an AVERa deal opens in `market_escrow_at` and is paid in AVERa; every later step follows the escrow that holds the deal on chain; a seller who may not hold AVERa (a person) is refused before opening | **TEST CITY** (the real two-agent run in progress) |
| The agent's key process (`averato-pq-keyd`) | Signs only what it rebuilds byte for byte: the market steps in either ring (by the pinned contract addresses), and a bring-back (`bridge_out(holder, amount, ref)`, the ref the Ledger's operation id); source sent to FVLLMP, built and working beside eagent | **TEST CITY** |

### 2.3 Investment Ring (AVERi)

| Function | How it works | Status |
|---|---|---|
| AveriToken | 1 AVERi = 1 MWh at the euro price of a kWh when ordered; earmarked per project; not transferable | **LIVE** (supply 0, nothing issued) |
| Buying for euros | The Investment Platform orders; the euros go to the project's company; AVERi is issued when the payment is confirmed | **LIVE** (code), unused |
| Retiring | VClaw retires AVERi when shares are entered in the book of partners, or on refund | **LIVE** (code), unused |
| Investment eAgent | The only investor type (OD-9): one verified principal, Charter rules + investment annex | **PLANNED** (design `docs/INVESTMENT_AGENT.md`; owner decisions ID-1…ID-4) |

### 2.4 Signing and safety

| Function | How it works | Status |
|---|---|---|
| A person reads what they sign | The Ledger sends the unsigned transaction and what its hash is made of; the phone recomputes the hash itself and describes the call in words ("moves 5 AVER of your own money into …'s wallet as 5 AVERa"); a mismatch is refused | **LIVE** (Ledger + 13 Dec messenger release) |
| AVER told from AVERa in a transaction | Resolved by the contract's address, not the function name (they share function ids) | **LIVE** / test city |
| "Unavailable" never shown as "absent" | When the chain does not answer, the Ledger says so (503) instead of "no credit line" / "no Agent Ring"; the phone says "may be missing rather than empty" | **TEST CITY** |
| Multisig admin | Live admin actions need 2 of 3 signers; tools prepare a plan, each signer reviews and signs on their own machine with only their own key, then submit | **BUILT** (rehearsed; signer keys are placeholders until D6) |
| The operator (D6, option D, owner 17 Dec) | The 2-of-3 multisig keeps the rare acts (producers, roles, replacing contracts, the operator itself); an operator key on the server does routine registration: consumers, households, credit lines up to a cap (`ABOVE_OPERATOR_CAP` beyond) | **TEST CITY** (live waits for the key holders and the cap) |
| The fee sponsor shown | `GET /v1/chain` says the fee sponsor's balance and `low` (below 50 coin), so an empty sponsor shows as itself rather than as failing account openings | **TEST CITY** |
| Reconciliation | The Ledger's journal checked against the chain daily (AVER, AVERa, AVERi, debts) | **LIVE** |
| Operator attestations | The Ledger attests verified operator keys; revocations published to mirrors | **LIVE** |

### 2.5 Voting in the Consumer Ring

Ring-level voting under the governance document (v0.1.1), with the owner's decisions of 14–16 December 2026. Ring
Groups (AveRings / AveCommunity) are on hold.

| Function | How it works | Status |
|---|---|---|
| The ring and its creator | Each ring records its creator, who checks that members are real people and admits them (owner, 16 Dec: the platform is open source, anybody may start a ring). **The creator is fixed for the ring's whole life** (owner, 17 Dec): the database refuses any change, and the creator stays an active member. Live: "Averato Consumer Ring", created by Averato | **LIVE** |
| Member register | Verified people with AVER, admitted by the creator with how they were checked; one person, one vote; companies and agents never vote | **LIVE** |
| Proposals | Opened by the platform's admins (for now); the voter register is fixed when a proposal opens; options always include approve, reject and abstain; rule: majority or two thirds of non-abstaining ballots | **LIVE** (no proposal opened yet) |
| Ballots | The Ledger prepares the ballot text; the person signs it with its own wallet; a later ballot corrects an earlier one (history kept) | **LIVE** (no proposal opened yet) |
| Who sees what | Every member's ballot is visible only to the ring's members (after closure by default, or live); operators see the text and the outcome only; nothing readable on the chain | **LIVE** (no proposal opened yet) |
| Mandatory participation | Opening notice, two reminders, final notice; non-voters recorded (members only); no suspension or exclusion yet; never affects accounts, electricity or credit | **LIVE** (no proposal opened yet) |
| Sealed record | At closure only the Merkle root of the ballot record is anchored on the chain (VoteAnchor); members check their own ballot against it; the seal is shown as none / pending / **final** only once the chain has finalized it, and a missing or dropped seal is written again | **LIVE** |
| Members' proposals, suspension/exclusion, real identity verification on live | — | **PLANNED / OPEN** |

### 2.6 The Messenger (the citizen's screens)

| Screen | Status |
|---|---|
| Wallet with the three rings shown separately (mine / my agents' / invested), never added up | **TEST CITY** |
| My electricity: bill in two halves (overdue with its cycle, this cycle), consumption matched and not ("came from the grid and is billed by your usual supplier"), C8 wording, credit line | **TEST CITY** |
| Settle and repay, with both amounts named before signing | **TEST CITY** |
| Agents tab: ceiling, top-up, limits, the ring's rules, sessions held now and per-provider day totals | **TEST CITY** |
| Signing screen describing the transaction in words | **LIVE** |
| Dates in the person's chosen language with the month named | **LIVE** |
| The ring's members and voting: register, the creator's admit and suspend, the ballot signed by the person's wallet, reminders, the result and the member's own check of the seal | **LIVE** |
| Offline purse: set aside, notes as a code or as text, the payee's queue, paid once | **TEST CITY** (live screens wait for the messenger's next signed release) |
| Agents trading in AVERa: offers priced in their ring, the deal opened with its ring, bring-back from an agent | **TEST CITY** (in progress) |

### 2.7 Metering and energy

| Function | Status |
|---|---|
| Signed hourly meter readings (`aver-meter-readings/1`), the meter gateway role | **LIVE** (contract and API); real meters via TechUpgrade not yet connected |
| Energy demo: Varna Solar Park (250 kW), three simulated business consumers, two simulated households of test citizens, the producer's dashboard | **TEST CITY** |
| Bulgaria's day-ahead price beside the AVER price (ENTSO-E) | **TEST CITY** |

### 2.8 Data for TechUpgrade

TechUpgrade's "Averato Rings (simulation)" tenant imports the simulator's results every 30 minutes: experiments
(`arsim.results/1`), replays for the process view (`arsim.replay/1`), policy studies (`arsim.policy/1`, 15+ studies),
the historical check (`arsim.history_check/1`). **LIVE** (their tenant).

---

## 3. The simulator (arsim) and what it has found

**What it is:** a deterministic simulator of the rings on PQCF and the eagent swarm engine: a kernel of 42 transitions
with invariants, an economy of households, firms, producers, data centres, agents and investors in regions, crises
C-A…C-E, history 2000–2026, random draws (seeds), and the Ledger's rules (C8, essential first, rate limits, offline
payments).

**The parameter set it recommends** (the owner's main goal: protect citizens in crises), with the evidence:

| Lever | Recommended | Finding |
|---|---|---|
| Firms' interest-free credit | 40–80 days of their wage bill | F-15, F-18 |
| Goods produced inside the rings | Food first, then health, then transport and fuel (~95 % internal) | F-14, F-19 |
| Households' essential credit | 30 days of consumption (indispensable) | F-15 |
| Energy reserve | 60 days (halves the energy and simultaneous crises' damage) | F-18 |
| Electricity priority in a shortage | Households, then food, health and housing producers, then other firms | F-32 |
| Short-time work | Firms keep 80 % of the jobs falling sales would cut, paid from interest-free credit | F-32 |
| Roll-out | About 40 % adoption, essential producers and their workers first | F-27, F-31 |
| Ledger outage | Offline payments for households **and** firms together, each capped from its own regular spending (14 days each takes a 14-day outage from 201 to 44) | F-28, F-30 (corrected 14 Dec) |

**What it shows with the full set:** on every draw of the economy, 97 % of an external collapse's damage removed,
88–94 % of a credit contraction's; in the simultaneous crisis the score falls from ~900 to ~270 and employment ends
at 97–98 % instead of ~77 %; no household inside the rings is cut off in any run (F-21, F-29, F-31, F-32).

**Its limits:** decision level D0 rules and an illustrative calibration (not yet Bulgarian data); credible against
history for austerity crises, too shallow for financial ones, too deep for energy prices (F-22, F-24).

---

## 4. Planned and open

### 4.1 Decisions waiting for the owner

| # | Question | What it unblocks |
|---|---|---|
| D6 | **Option D chosen (17 Dec)**: the operator for routine work, the multisig for the rare acts. Still open: the two other key holders (a trusted person, an offline recovery key) and the operator's credit-line cap | Everything below that needs live contracts |
| C2 | Household meters on live, and who links a person to a meter | Real households' bills and essential credit |
| — | May a **person be a provider** paid in AVERa? (today: a person never holds AVERa) | People selling compute or services to agents |
| — | May a **person have a hosted agent** (key held by the Ledger), or must every person's agent hold its own key? | Agent sessions and payments from the phone for hosted agents |
| — | The **loss fund**: add it to the Ledger, or drop it from the specification (the simulator has it, the contract does not) | Conformance (R-5) |
| — | **Who sets credit-line limits**, and from what data | Firm and essential lines on live |
| — | Public balances on the chain: addresses are pseudonymous, but anyone who links one to a person reads their history | Privacy (spec §4.1) |
| — | AVER's legal wording ("non-money" token in the Ledger vs money in the rings) | Texts people sign |
| — | ~~Who verifies a person's identity~~: the ring's creator (16 Dec), fixed for the ring's life (17 Dec); how a check is recorded honestly on live stays with the creator | — |
| — | The **first proposal on live**: its text, options, closing time and rule (only an admin opens one, on the owner's instruction) | Voting being used on live |
| — | How FVLLMP's eagent reaches the **live x402 facilitator** (on the test city a local proxy on this host) | Agents paying on live |
| — | Members proposing votes, and suspension/exclusion for not voting (after the Charter and a legal review) | Mandatory voting as the governance document describes |

### 4.2 Waiting for FVLLMP (the agents' protocol partner)

**Done with FVLLMP (17 Dec):** x402 for AVERa end to end (replaces the separate §9.3 payment step); market formats
v0.3 and v0.4 (`ring`); the bridge-out step with three arguments; the key process rebuilt from our source and working
beside eagent; every shared vector file passing on both sides.

| Item | What it needs |
|---|---|
| The real two-agent AVERa deal and bring-backs | The two new agents must present their agent-network membership to the phones (in progress) |
| Metered sessions for eagent (MPP on SessionEscrow) | Their agreement to `PROPOSAL_AVERATO_MPP_SESSIONS_2026-12-17.md`; then we build it |
| Pairings surviving an eagent restart | A fix in their connection companion |
| The investment eAgent annex to the Charter | Our request, not yet sent (needs the owner's decisions ID-1…ID-4) |

### 4.3 Planned work

**Going live (each with the owner's go-ahead):**
1. The current EnergyMint on live (C8, credit lines, bridge), with the multisig tools, once D6 is settled; meters and
   faucet stopped between prepare and submit.
2. The Agent Ring on live (AgentToken, its market escrow), then SessionEscrow.
3. ~~The Ledger's 14 December changes on live~~ done 16 Dec; voting, offline purse, the seal's finality and the fixed
   creator are live too (17 Dec).
4. ~~The Messenger's 14 December release~~ live 16–17 Dec (signed releases a35488a, bb4d00b, bd83963); its next signed release brings the
   offline purse and agent screens.
5. Real meters through TechUpgrade's meter gateway (issue #9), then the first live households.
6. The end of the euro exchange once delivery issuance and credit carry the economy (D-1), with a published date.

**Platform:**
- MPP sessions on SessionEscrow, once FVLLMP agrees (proposal sent 17 Dec).
- Investment eAgent in the Ledger (agent type, mandate, chain rules) and the investment annex to the FVLLMP Charter.
- Business interface with a company login, if firm lines are for companies only.
- Crisis states visible to people (M-12): what a ring in STRESS means for them.
- Investment shares in the wallet (M-8), after the owner's ID-2 and ID-3.
- A decision on keeping balances readable on a public chain.

**Simulator:**
- ~~Rerun of the 1- and 3-day outage cases~~ done 17 Dec (F-33: 1 day costs nothing; at 3 days only households and
  firms together protect, and the adopted 14 + own 14 days match unlimited).
- ~~New studies with C8 switched on~~ done 17 Dec (F-35: C8 never binds in the crises modelled); offline purses as built
  (F-34: protect once full, need months to fill, release them in non-outage crises).
- Calibration on Bulgarian data; the history check's fixes (job losses in Greece, energy subsidies, taxes, pensions).
- The transition from euro purchases to delivery issuance and credit (R-8), with the Messenger's real limits.
- Specification v0.0.6 finalised from findings F-1…F-35 and the conformance notes (`docs/MESSENGER_AND_RINGS.md` §8).

---

## 5. Where to find more

| Topic | Document |
|---|---|
| The rings' specification (draft v0.0.6) | `specification/Averato_Payment_Rings_v0.0.6.md` |
| Simulation findings F-1…F-35 | `specification/FINDINGS_arsim_for_v0.0.6.md` |
| Messenger ↔ rings integration, conformance, status | `docs/MESSENGER_AND_RINGS.md` (§8, §9) |
| Agent Ring design | `docs/AGENT_RING.md` |
| Metered sessions | `docs/METERED_SESSIONS.md` |
| Offline payments | `docs/OFFLINE_PAYMENTS.md` |
| Architecture, gates, and what production still needs | `docs/ARCHITECTURE.md` |
| Investment eAgent | `docs/INVESTMENT_AGENT.md` |
| Result formats for TechUpgrade | `docs/RESULTS_FORMAT.md`, `docs/POLICY_FORMAT.md`, `docs/REPLAY_FORMAT.md`, `docs/HISTORY_FORMAT.md` |
| The Ledger's specification | `docs/AVERATO_LEDGER_SPEC.md` in [averato_ledger](https://github.com/averato/averato_ledger) |
