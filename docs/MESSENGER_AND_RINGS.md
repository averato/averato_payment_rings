# Averato Messenger and the Payment Rings: what each side must change

**Date:** 12 December 2026
**Status:** analysis; the owner decided D-1 to D-4 on 12 December 2026 (§5). Nothing is changed in either system by this document
**Read:**
- Averato Messenger ([averato_payment_messenger](https://github.com/averato/averato_payment_messenger)): README, `docs/ARCHITECTURE.md`,
  `docs/MARKETPLACE.md`, `frontend/src/lib/aver.js`, `frontend/src/components/AverView.jsx`;
- Payment Rings specification v0.0.6 (draft) and the simulator arsim.

The owner has decided that **the messenger will be the only instrument citizens use to pay inside the Averato ecosystem**.
Today citizens buy AVER from electricity producers, and those AVER are in fact the Consumer Ring's tokens (CT). This
document sets out how the messenger and the rings design have to meet.

## 1. What the messenger does today with money

| Function | How it works today | Where |
|---|---|---|
| Wallet and keys | The wallet key comes from the 12 recovery words, on the phone; it signs every payment's exact text. The server never sees a private key | ARCHITECTURE "One set of recovery words" |
| Account | Opened at the Averato Ledger in the person's **full name**, signed by the person's wallet | ARCHITECTURE "AVER" |
| AVER | 1 AVER = 1 kWh of electricity used in the city. It is created by the Ledger's EnergyMint from signed production and consumption meter readings | TEST_CITY |
| **Buying and selling AVER** | Citizens buy AVER from licensed producers for **euros** (bank transfer), and sell it back for euros (escrow until the euros arrive). One price both ways: the price of a kWh less 5 % | `AverView.jsx` "Buy and sell AVER" |
| Payments | Pay and Ask to be paid in chats, with receipts; payment requests by QR or code (shops, vending machines); splitting a bill in a group | `aver.js`, `GroupThread.jsx` |
| Marketplace (test city only) | Offers between contacts, relays for a fee in basis points, escrow (MarketEscrow) released two of three or by time lock | MARKETPLACE |
| Agents | The owner opens an AVER account for a paired AI agent, funds it, and sets limits enforced by the chain: per payment, per day, per period. The owner approves the agent's purchases always, above an amount, or never | MARKETPLACE "Agents", `aver.js` `setLimits` |
| Electricity bills | **Not in the messenger.** In the test city, consumers' electricity debt is settled by the platform (standing-order top-ups) | TEST_CITY, platform |
| Execution | AVER lives on the Averato chain (æternity fork); the Ledger's gateway sponsors the network fees | spec §4 |

## 2. Where they already match

- **AVER is the Consumer Ring's CT.** The unit (1 kWh) matches, and so does the creation of money from metered
  electricity (EnergyMint ≈ delivery issuance, TR-028/TR-029) and the settlement of a consumer's electricity debt (TR-030).
- **Keys on the phone, signed exact texts, full-name accounts** meet the rings' identity requirements (spec §9.2, §12).
- **Escrow** (MarketEscrow) matches the rings' escrow transitions (TR-K05–TR-K10).
- **Agents with an owner, an account funded by the owner, and chain-enforced limits** are the Agent Ring's prefunded model
  (AT-3) in all but name: owner = principal, funding = bridge-in, limits = the principal's ceiling and spending limits.
- **No admin on the money and peer-to-peer messages** are consistent with the rings' principles.

## 3. What the messenger must change

| # | Change | Why (rings) | Priority |
|---|---|---|---|
| M-1 | **Remove buying AVER for euros and selling it back** (the exchange) once delivery issuance is live; until then, keep it only in the test city or as a transition with a published end date | Currency conversion is prohibited (spec §1.2 C-2, FI-10, §11.2). CT enters through electricity delivery and interest-free credit, never for euros | Decision D-1 |
| M-2 | **A "My electricity" screen:** this month's metered consumption, the bill so far and still to come, the due date, the essential credit line (limit, drawn), and blocking status with how to clear it | Electricity is paid in CT from the bill (TR-030); households' essential credit (S-13, S-15) and blocking (TR-036) must be visible to the person | High |
| M-3 | **Settle the electricity bill** from the wallet, with the Ledger applying the settlement order: electricity first, before any other payment towards agents (S-9, S-10) | Essential first (spec §8.8) | High |
| M-4 | **Three rings in the wallet:** CT (my money), AT (my agents' wallets), IT (my capacity shares, if any), shown separately, never added up | OD-1, spec §5 | High |
| M-5 | **Agents' accounts become AT accounts.** Funding an agent is a bridge from the owner's CT, within the owner's liability ceiling. The Ledger caps it at what is left after the electricity bill (S-10), and the agent's spending is limited per period (S-7). The existing per-payment / per-day / per-period limits map onto these | Agent Ring AT-3 (spec §9.4, §9.5); tested fixes | High |
| M-6 | **Agents' compute payments as metered sessions** (one escrowed amount per session, settled at its end), not one payment per call | Ledger load (S-5, spec §9.8) | Medium |
| M-7 | **Credit lines for businesses** using the messenger: interest-free, with limit, drawn, repayment; never any interest or fee | Mutual credit (spec §8); credit depth is the main crisis lever (S-15) | Medium |
| M-8 | **Investment shares (IT):** holdings per series, electricity received in kind, and transfers only at the formula price between eligible investors; euro subscriptions happen at the Gate, not in the wallet | Investment Ring (spec §10) | Later |
| M-9 | **The marketplace relay fee** (basis points of the sale, due whatever the outcome) must be reviewed: as written, it is a charge proportional to a payment's amount | Zero fees (OD-2, FI-12) | Decision D-2 |
| M-10 | **No network fees at all,** not even ones the gateway sponsors; anti-spam by identity, quotas and rate limits | Zero fees (spec §1.2 C-3, §6.4, S-8) | Platform |
| M-11 | **Rate limits shown to the person:** an agent's minimum payment and daily count, free of charge, and why a payment was refused | S-8 | Medium |
| M-12 | **Crisis states visible:** when the ring is in STRESS, what that means for the person (electricity guaranteed, credit available) | Economic Continuity Framework (spec §13) | Later |

## 4. What the rings design must change

| # | Change | Why (messenger) |
|---|---|---|
| R-1 | **A transition from the built system to the rings.** Today AVER enters for euros (a reserve-like configuration, close to K-1/K-2) as well as through EnergyMint. The specification needs a migration path: what happens to AVER already bought for euros, how the exchange ends, and when delivery issuance and credit take over | Citizens hold AVER today; the messenger is their only instrument |
| R-2 | **How a citizen gets CT without buying it.** Under C-2, CT comes from wages, sales, owners' income and essential credit, paid in CT by participants of the rings. That works only if enough income is paid inside the rings: this is the internal share of S-14, and it becomes an adoption question, not only a crisis lever | No euro on-ramp once M-1 is done |
| R-3 | **The messenger's marketplace as a payment pattern:** offers between contacts, relays, escrow with time locks and disputes. The specification has escrow but no marketplace, and no rule for relay compensation | MARKETPLACE |
| R-4 | **Agents' limits as the messenger implements them** (per payment, per day, per period, owner approval always / above an amount / never) are the parameters P-093–P-095 and the AT-1/AT-3 caps (P-111, P-113, P-114, P-116). The owner's approval above an amount is the confirmation that S-10 recommends | MARKETPLACE "Agents" |
| R-5 | **The Ledger behind the messenger is the conformance target** of the simulator's kernel: each kernel transition used by the messenger (TR-007 payment, TR-028–TR-030 metering and settlement, TR-033–TR-035 credit, TR-040–TR-042 bridge, TR-K05–TR-K10 escrow) needs its Ledger API call or contract, checked with golden traces (arsim `ars_trace`) | One instrument, one Ledger |
| R-6 | **Peer-to-peer privacy and the Ledger's records.** The messenger keeps no list of who knows whom; the Ledger must still know debts, credit and blocking per account. The specification should state what the Ledger stores, who sees it (the person only, by default), and that indicators are computed without exposing individuals | ARCHITECTURE "What the server stores" |
| R-7 | **Payment requests and split bills** are everyday patterns of the messenger; they are plain CT transfers (TR-007) and need no new transition, but they belong in the specification's examples | `aver.js`, `GroupThread.jsx` |
| R-8 | **The simulator should model the transition** (euro purchases ending, delivery issuance and credit starting) and the messenger's real limits, so the parameter studies (S-15) apply to the system people will use | — |

## 5. Decisions needed from the owner

| ID | Decision | Options |
|---|---|---|
| **D-1** | The AVER exchange (buy and sell for euros) | **(a)** keep it until delivery issuance and credit are live, with a published end date, then remove it (recommended; it is the conversion channel C-2 prohibits); (b) keep buying only, as prepaid electricity redeemable only for electricity at that producer (a voucher, not money: AVER bought this way could not circulate); (c) keep both (incompatible with OD-2) |
| **D-2** | The marketplace relay fee | (a) remove it; (b) replace it with a fixed price per relayed offer, independent of the sale's amount (a service price, §6.2); (c) keep it as a share of the sale (incompatible with FI-12 as written) |
| **D-3** | AVER already bought for euros | (a) it stays CT and circulates (recommended: holders keep what they paid for); (b) it becomes prepaid electricity only |
| **D-4** | Order of work | (a) M-2 and M-3 first (electricity bills in the messenger, essential first), then M-4 and M-5 (three rings, agents in AT) (recommended); (b) all at once with the Ledger's changes |

### Decided by the owner, 12 December 2026

- **D-1:** the euro exchange stays in the messenger for now; it ends when delivery issuance and credit are live on the
  Ledger, at an end date to be set and published then.
- **D-2 (revised the same day):** **no monetary relay fee.** A relay is compensated with contacts: a seller who wants an
  offer passed to N of a relay's contacts shares N of their own contacts with the relay. The owner asks the messenger for
  this himself. (The first answer, a fixed 1.5 %, is withdrawn: it was still proportional to the sale, C1.)
  **Status (12 Dec, messenger session, with its user's go-ahead):** formats v0.3 and the consent flow are on the test city,
  verified in real browsers (`pay_kind` always `contacts`; a v0.2 statement with a fee in money is refused with
  `a_relay_paid_in_money`; the purchase keeps fee 0; relays paid in introductions, each with the introduced person's
  consent). **MarketEscrow fee-0 fix: in the repository only,** 7/7 escrow tests on a development node. The test city's chain
  still carries the 5 December escrow, so a relayed fee-0 deal cannot complete there until that chain is redeployed.
  A redeploy resets the test chain's AVER, so it is the owner's call. Nothing on averato.com.
  **Earlier open point (now settled in this consent-based shape):** in the messenger, contacts exist only on the two phones that hold them,
  and introductions are anonymous and mutual. Sharing N contacts with a relay would disclose people who are not in the
  deal to someone they never chose. The shape that fits the messenger is consent-based: the seller asks N of their
  contacts, each decides, and the relay receives only an anonymous introduction (the existing meet-ID path) to those who
  said yes. Also, with the fee at 0, MarketEscrow needs a one-line fix, or no relayed deal can complete
  (docs/LEDGER_MAPPING.md).
- **C7:** the 5 % discount stays while the exchange stays.
- **The Ledger:** the rings are implemented on the Averato Ledger the messenger uses, on Averato's æternity fork.
- **D-3:** AVER already held stays CT and keeps circulating.
- **D-4:** electricity bills and essential-first settlement first, then three rings in the wallet and agents in AT; test
  city first.

The messenger session (averato-91) was sent these decisions and the work plan on 12 December 2026.

### The messenger session's answer (12 December 2026)

The messenger session (averato-91) planned items 1–2 but **writes no messenger code until its own user gives the
go-ahead**: it was told, in its session, to change nothing related to the rings for now and only stay informed.

**Already matching (C6), no work needed:**
- per-payment, per-day and per-period agent limits are enforced on the chain today (`AverToken.aes`, `OVER_LIMIT_PER_PERIOD`):
  the Agent Ring's per-period cap (P-111) effectively exists;
- the owner's approval setting (always / above an amount / never) exists;
- blocking for unsettled debt carries no monetary penalty, which already satisfies FI-04;
- `POST /v1/settlements` (settlement operations, signed by the person) and `energy_debt` in the balance already exist on
  the Ledger.

**Ledger endpoints it needs:**
- debt cycle, due date, blocked status and cycle dates for the person's own account;
- settlement by the citizen session, partial amounts accepted;
- the cycle's consumption series;
- the essential credit line (new: today's `al_policy:credit` is programme credit from a funded pool, not an interest-free line);
- blocking reasons;
- an agent's top-up headroom under essential first;
- bridge-in and bridge-out operations;
- balances by ring;
- one refusal vocabulary (`ESSENTIAL_FIRST_CAP`, `CEILING_EXCEEDED`, `AGENT_MIN_PAYMENT`, `AGENT_DAILY_LIMIT`,
  `BLOCKED_UNSETTLED_DEBT`, …).

**Conflicts it raised:**

| # | Conflict | Proposed answer | Who decides |
|---|---|---|---|
| C1 | D-2's fixed 1.5 % is still proportional to the sale (C-3, FI-12); changing it touches the signed purchase format (formats v0.3 with FVLLMP) and MarketEscrow (the seller's bond equals the fee) | A fixed amount per relayed sale, or published size bands, would satisfy FI-12; settle the form once before the format changes | **Owner** |
| C2 | Households are not consumers in the Ledger yet: energy consumers are machine operators; there are no household meters and no link from a citizen to a meter | A household meter class, and a rule for who links a participant to a meter and how the person proves it | **Owner / platform** |
| C3 | Privacy is inverted: a consumer's debt and consumption are visible on the producer's dashboard, not to the person | Debt, consumption and credit are the person's own by default; only aggregates or commitments (hashes) reach the chain, never an hourly per-household series | Specification (agreed) |
| C4 | Who authorises a credit draw? The specification lets the Ledger draw the essential line by itself; the wallet rule is that nothing moves without a signed text | The settlement's signed text names the draw (one signature); for protection when the person does nothing, a standing mandate signed once and shown in the app | **Owner** |
| C5 | Agents' marketplace purchases are in CT today; with agents in AT, either the escrow holds AT or a bridge-out happens at purchase | Escrow in AT (the kernel's escrow works in any ring) | Specification |
| C6 | Already matching (above) | — | — |
| C7 | Does the exchange's 5 % discount stay while the exchange stays (OD-4)? | — | **Owner** |

**Its request:** the specification should give each operation's human-readable signed text in English and Bulgarian,
because the messenger shows the person the exact text they sign.

## 6. Proposed order of work

1. **Ledger and specification:** the transition (R-1, R-2), what the Ledger stores (R-6), the API for the transitions the
   messenger uses (R-5), checked against arsim golden traces.
2. **Messenger, test city first:** "My electricity" and bill settlement with essential first (M-2, M-3); then three rings
   in the wallet and agents in AT (M-4, M-5, M-11).
3. **Owner's decisions D-1 and D-2,** then the exchange's end date and the marketplace's compensation rule.
4. **Simulation:** the transition and the messenger's real limits in arsim (R-8), and the parameter studies rerun with them.

Live systems are changed only with the owner's go-ahead for each deployment, as always.

## 7. Citizen API for the electricity screen (items 1–2), as the messenger coded it (13 Dec 2026)

The messenger session built items 1–2 against stubs. This is the contract the Ledger must serve, with the answers given.
All calls are citizen-scope: the signed-in person only (C3). Amounts are µAVER decimal strings.

| Call | Returns |
|---|---|
| `GET /v1/energy/bill` | `{cycle, cycle_from, cycle_to, due, owed, expected_rest, settled, status: "settled"\|"open"\|"blocked", blocked, household, supply_stop, producer: {name}, meter}` |
| `GET /v1/energy/consumption` | `{days: [{day, kwh, kwh_matched, kwh_unmatched}]}`; `kwh` = `kwh_matched` |
| `GET /v1/credit/essential` | `{limit, drawn, days, only_for: "electricity"}` |
| `POST /v1/settlements {amount}` | an operation in the existing shape (`operation_id`, `message`, …), plus `from_balance` and `from_credit`; then `POST /operations/<id>/signature` |
| Refusals | the code, plus `detail` with the placeholders' values (`cycle`, `headroom`, `ceiling`, `min`, `limit`, `ring`) |
| 404 on a read | this Ledger has no rings yet: the phone shows nothing |

- **`owed` is only the debt:** what EnergyMint holds, a sum of matched hours. It never includes a credit draw. The split
  between balance and credit is decided by the Ledger when it prepares the settlement. It returns `from_balance` and
  `from_credit` so the phone doesn't have to compute it, and the signed text names both (OPERATION_TEXTS.md). The
  phone's own preview is only an expectation.
- **`blocked` and `status` never disagree:** `blocked` is true exactly when `status` is `"blocked"`, which is when debt from
  an earlier cycle is unsettled (EnergyMint `overdue`). The Ledger guarantees this; the phone may treat `blocked` as the flag.
- **Consumption:** `kwh_matched` is what EnergyMint matched with the producer's output in the same hour. Only that becomes
  AVER and debt. `kwh_unmatched` is the rest of the meter's reading, not owed in AVER. The Ledger service can compute it
  from the meter readings it already receives.
- **C8 DECIDED (owner, 13 Dec 2026), Ledger change made (averato_city_platform 3f50d1d, not deployed):**
  - `blocked`/`status: "blocked"` mean *restricted*: debt from an earlier cycle, so no new credit and no moving AVER to agents (a household's consumption still creates AVER for its producer). This is
    EnergyMint's `restricted()`, for every consumer.
  - `supply_stop` is true only for a company that the producer's relay should stop (EnergyMint `blocked()`).
  - `household` is true for a household; for a household `supply_stop` is always false.
  - The phone shows "the producer may stop supplying" only when `supply_stop` is true.
- **Conflict found (now decided as C8 above): blocking stops supply on the chain.** EnergyMint `blocked(c)` is documented as "should the producer's
  supply to this consumer be stopped now?", and a blocked consumer's new deliveries are refused. For households this
  contradicts:
  - the rings' requirement that no household loses electricity (S-13, S-16, S-21);
  - `BLOCKED_UNSETTLED_DEBT`'s words ("no new credit and no moving AVER to your agents").

  Before households are consumers (C2), the owner must decide (**C8**). The proposal: for households, overdue debt is
  first drawn from the essential credit line (C4). If that is exhausted, the household stays supplied and only new credit
  and issuance stop. The supply-stop rule stays for companies only.

## 8. Conformance: the simulator's kernel against the real Ledger (R-5), 14 December 2026

Each kernel transition the messenger relies on, the Ledger call and contract that perform it, and whether they agree.
Read from `arsim/apps/ars_kernel/src/ars_tr.erl` and the Ledger (`averato_ledger`, platform b09d57b): code, not
documents.

| Kernel | What it does | Ledger API → contract | Agrees? |
|---|---|---|---|
| TR-007 | AVER payment | `POST /v1/transfers` → `AverToken.transfer` | Yes |
| TR-028 + TR-029 | Delivery recorded; AVER issued to the producer, the debt to the consumer | `POST /v1/meter-readings` (production, then consumption) → `EnergyMint.report_production/report_consumption` | **Differs** (see 1–3) |
| TR-030 | Consumer settles its electricity debt (AVER burned) | `POST /v1/settlements` → `EnergyMint.settle` | Yes (the kernel reduces the oldest debts first; the contract keeps one debt and its oldest cycle — same totals) |
| TR-033 | Credit line opened / changed | `POST /v1/credit/lines` (admin) → `EnergyMint.set_line` | Yes, but see 5 |
| TR-034 | Draw on a line: new AVER to the member | firms: `POST /v1/credit/draw` → `EnergyMint.draw`; households: inside `settle_with_credit` | **Differs for households** (see 4) |
| TR-035 | Repay a line (AVER burned) | `POST /v1/credit/repay` → `EnergyMint.repay` | Yes |
| TR-039 | Principal's ceiling for its agents | `POST /v1/agents/ceiling` → `EnergyMint.set_ceiling` | Yes |
| TR-040 | Bridge in: principal's AVER → its agent's AVERa | `POST /v1/agents/topup` → `EnergyMint.bridge_in` | Yes; the Ledger also caps it at what is left after the electricity bill (S-10), which the kernel leaves to the swarm |
| TR-041 | AVERa payment | `POST /v1/agents/pay` → `AgentToken.transfer` | Yes; the Ledger adds the fee-free minimum payment and daily count (S-8) |
| TR-042 | Bridge out: AVERa → AVER of the principal (or of a provider / producer) | agents: `POST /v1/agents/bring-back` → `EnergyMint.bridge_out` | Yes for agents; the contract also lets a provider or producer bring its own AVERa out, but **no Ledger API does it yet** |

**Where they differ:**
1. **C8 is not in the simulator.** The kernel refuses delivery to a blocked consumer, households included (TR-029
   `consumer_blocked`), and the swarm counts "households cut off". The Ledger never refuses a household's reading
   (`household(c) || !overdue`): the household stays supplied, its debt grows, and only new credit and issuance stop.
   So every "households cut off" figure in the findings measures what would happen **without** C8. Under the rules as
   decided, those households would be supplied and in arrears instead. The simulator should implement C8 (household
   deliveries never refused; restriction instead of blocking) and the findings that score cut-offs (F-21, F-29,
   F-31, F-32's "no household cut off") be reread with it.
2. **The loss fund (F4) is not in the Ledger.** The kernel sends a share of each issuance to the loss fund (with its
   cap, F-3); `EnergyMint` mints all of it to the producer. Either the Ledger gets the fund or the specification drops it.
3. **Only matched energy is issued in the Ledger.** The contract creates AVER and debt only for consumption matched
   with the producer's output in the same hour; the kernel's TR-028 takes any quantity. The swarm's production model
   decides how close they are; the Ledger's rule is the one the specification should state.
4. **Essential credit is never in the person's hands in the Ledger.** The kernel's TR-034 puts drawn AVER into the
   member's balance, from where it could be spent on anything; the Ledger's `settle_with_credit` draws and settles in
   one step, so essential credit can pay only electricity (S-13). Totals agree (supply unchanged, debt moved from the
   bill to the line); the Ledger's rule is the stricter, intended one, and the kernel should follow it for households.
5. **Who opens a line.** Lines are opened by the platform admin in the Ledger; the specification's rule for who
   decides a household's or firm's limit (and from what data, e.g. days of consumption) is not yet written.

Not covered here: escrow (TR-K05–TR-K10, the marketplace) waits for FVLLMP's answer on the market format; IT (the
investment ring) is not yet live.

## 9. Status of the integration, 14 December 2026

| Item | State | Where |
|---|---|---|
| M-2 My electricity | **Done** on the test city: bill with this cycle and overdue apart, C8, FI-04, consumption (matched / not) | messenger 6019ff8; Ledger b09d57b |
| M-3 Settle, essential first; repay the line | **Done** on the test city: split across money and line verified with a real household; repayment verified | messenger 465869f, 82c6919; Ledger 0d0c2a8 (draw/repay take the citizen's own participant) |
| M-4 Three rings in the wallet | **Done** (AVER / AVERa / AVERi, OD-10) | messenger 6652362, 168080f |
| M-5 Agents in AVERa | **Done**: bridge, ceiling, limits on AgentToken, bring-back, own-key rules | Ledger d1f4d62 … 22ea381 |
| M-9 Relay fee | **Settled** by D-2 (paid in introductions) | — |
| M-11 Rate limits shown | **Done**: refusal reasons, and the rules before a refusal from `rules` in `/v1/agents/mine` (messenger b62ee85) | — |
| Agents paying in AVERa | Ledger **done** (`/v1/agents/pay`, own-key path); the screen waits for the §9.3 step with FVLLMP | messenger + FVLLMP |
| Providers bringing AVERa back (TR-042) | **Done** in the Ledger (`/v1/rings/holders`, `/v1/rings/bring-out`) | Ledger 0d0c2a8 |
| M-7 Business credit lines | Ledger **done** (lines, draw, repay, `GET /v1/credit/line`); the card is built (messenger 229fe08) but the messenger holds only citizen sessions: **owner decision** whether a sole trader may hold a firm line (then the card shows it) or firm lines are companies only (then M-7 needs a business interface with a merchant login) | owner |
| M-6 Metered sessions | **Built** on the test city: SessionEscrow (platform 337d581), Ledger and gateway (0356f7a), `GET /v1/agents/sessions`; proven on a real chain with a company's hosted agent (al_SUITE); the screen shows sessions (messenger 694b357). A person's own-key agent signing open/pay waits on the §9.3 step with FVLLMP | FVLLMP |
| AVERa marketplace | Waiting for FVLLMP's answer on the `ring` field (`"AVER"` / `"AVERa"`) | FVLLMP |
| M-1 Exchange end | Stays for now (D-1) | owner |
| M-8 Investment shares, M-12 crisis states | Later (owner's ID-2, ID-3 for M-8) | — |
| R-5 Conformance | **Written** (§8); C8 now in the simulator (`c8 => true`, rings 0531fe2); the loss fund is not in the Ledger (open) | rings |
| R-6 What the Ledger stores | **Written** (spec v0.0.6 §4.1) | rings |
| Voting in the Consumer Ring | Ledger **built** on the test city (platform 0c633f4: register, proposals, wallet-signed ballots visible only inside the ring, sealed root on VoteAnchor); the messenger's test citizens admitted and a test proposal open; the messenger's screens to connect | messenger |
| Live | Messenger date fix and readable settlements to be released before any live household gets a meter | owner |

## 10. Status of the integration, 17 December 2026 (updates §9)

| Item | State | Where |
|---|---|---|
| M-7 Business credit lines | **Decided** (owner, 16 Dec): firm lines for companies only; the Ledger refuses a sole trader's personal account (`firm_line_for_companies`), **live**; the card removed from the messenger | Ledger 28b87bd; messenger releases live |
| Voting in the Consumer Ring | **Live**: the ring "Averato Consumer Ring" with its creator (an Averato staff member), who admits and verifies members; the creator fixed for the ring's life; wallet-signed ballots; the seal on VoteAnchor shown as final only after chain finality. **No proposal opened yet** (owner's text needed) | platform 28b87bd, 5322e29, 0676c43; messenger bd83963 |
| Offline payments (F-28/F-30/F-33) | **Live** contract and API (no AVER on live yet); **proven end to end on the test city** from the phone: purse funded, note signed as a code or text, paid once, the same note refused | platform 2f6b04d, 3e6887b, 7db3bc9, ead7b61; `docs/OFFLINE_PAYMENTS.md` §7 |
| Agents paying in AVERa | **Replaced by x402 for AVERa** (FVLLMP, no separate §9.3 step): the agent signs a readable authorization, the chain checks it, the gateway settles; FVLLMP's end-to-end run passed on the test city | platform 8d5b61c (JCS final); FVLLMP eagent #129 |
| AVERa marketplace | **Built** on the test city: `ring` in the offer's signed terms (v0.4); `/v1/market/open` takes `ring`; later steps follow the chain; a seller who may not hold AVERa refused; the key process signs both rings' steps by pinned address. **The real two-agent run** (buyer under household 1, seller under household 2) is in progress, waiting on the new agents' membership | platform 8ba7b52, c84a6ba, 988a4c9; FVLLMP #130–#131 |
| Bring-back for own-key agents | **Built**: `bridge_out(holder, amount, ref)`, ref the Ledger's operation id; the phone's frame `market.bring-back {"amount"}` carries no ref; signed by eagent and the key process, both checked against vectors | platform f2e1eba; FVLLMP #130 |
| M-6 Metered sessions for agents (MPP) | **Proposed** to FVLLMP (`PROPOSAL_AVERATO_MPP_SESSIONS_2026-12-17.md`): open as an x402 authorization to the escrow, vouchers, the provider's close, the agent's reclaim; built once they agree | platform + FVLLMP |
| Live Agent Ring, EnergyMint with the operator | Waits for **D6** (option D chosen; key holders and the operator's cap still open) | owner |
| Live AVER at all | Waits for **C2** (meters on live): AVER is created only by metered electricity, so purses, top-ups and purchases stay empty on live until then | owner |
