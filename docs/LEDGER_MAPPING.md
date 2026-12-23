# The Payment Rings on the Averato Ledger: what exists, what changes, what is new

**Date:** 12 December 2026
**Owner's decision OD-8:** the rings are implemented on the Averato Ledger the messenger uses, on Averato's fork of the
æternity blockchain. No separate ledger.
**Read:** `averato_city_platform/averato_ledger` (README; contracts `AverToken.aes`, `EnergyMint.aes`, `AveriToken.aes`,
`AverEscrow.aes`, `MarketEscrow.aes`; the service `apps/al`), against the simulator arsim's kernel (transition catalogue
of spec v0.6) and its tested mechanisms.
**Status:** analysis for planning. Nothing in the Ledger is changed by this document; Ledger changes follow the usual
rules (test city first, live deploys only with the owner's go-ahead).

## 1. Summary

| | |
|---|---|
| **Already there** | The Consumer Ring's core: AVER = CT, 1 kWh, 6 decimals (the kernel's micro-units); creation from matched hourly producer and consumer meter readings (EnergyMint); consumers' electricity debt per cycle; settlement by the consumer's own signature (burn); blocking until settled, with no penalty; transfers; the double-entry journal written only at finality; agents' limits per payment, day and period (set by the owner, enforced on the chain); escrow (AverEscrow for the exchange, MarketEscrow for the marketplace); full-name participants; signed exact texts |
| **To change** | Who can be a consumer (households: a household meter class, C2); privacy of debt and consumption (the person's own, C3); citizen-scope settlement with partial amounts; network fees (sponsored today; the rings need zero, C-3); AverToken's single minter role (credit needs a second); the "non-money" wording of AVER, which conflicts with CT as the Consumer Ring's money |
| **New** | Interest-free credit lines (firms' credit and households' essential credit) — the main crisis levers (S-13, S-15); the Agent Ring as its own token with the bridge; essential first; the F4 loss fund with its target and write-offs; debt classes; fee-free admission rules; crisis states; capacity shares fulfilled in kind (IT) |

## 2. Transition by transition

Status: **E** exists, **P** partly (change needed), **N** new.

### Consumer Ring (CT = AVER)

| Kernel | What | Ledger today | Status | Change |
|---|---|---|---|---|
| TR-K01 | Register participant | `POST /v1/participants` (company, person, agent, machine, service, pool) | E | Household as a consumer type (C2) |
| TR-028 | Metered delivery | `POST /v1/meter-readings` (service.meters); EnergyMint `report_production` / `report_consumption`, hourly matching | E | Household meters; the person proves the meter is theirs (C2) |
| TR-029 | Issuance on delivery (F4 share to the loss fund) | EnergyMint → AverToken `mint_energy` to the producer | P | F4: a share of each mint to a locked loss fund, only below its target size (`loss_fund_cap`, S-3) |
| TR-030 | Settlement of electricity debt (oldest first) | `POST /v1/settlements`; EnergyMint `settle` (the consumer signs) → AverToken `settle_burn` | P | Citizen scope; partial amounts confirmed; the essential credit draw named in the same signed text (C4) |
| TR-031 | Electricity paid directly in CT | — (a transfer to the producer is not linked to a delivery) | N | Optional: pay a delivery directly instead of by debt |
| TR-007 | Payment | `POST /v1/transfers`; AverToken `transfer` | E | Zero network fee (C-3) |
| TR-033 / TR-034 / TR-035 | Interest-free credit line: open, draw (mint against debt), repay (burn) | **Built (platform 68a4126, not deployed):** EnergyMint `set_line`, `settle_with_credit` (essential: debt becomes credit debt, no AVER created; the household signs the split, C4), `draw` (firm: new AVER), `repay` (burned); `POST /v1/credit/lines`, `/credit/draw`, `/credit/repay` | E (devnet) | A credit contract with a minter role on AverToken; firms' lines sized from money demand (40–80 days of the wage bill tested, S-15); households' essential line drawn only for electricity (S-13) |
| TR-036 | Debt classes (performing, delinquent, bad); blocking | EnergyMint `blocked(c)`: blocked while the previous cycle is unsettled | P | Delinquent and bad classes; unblock when no non-performing debt remains (invariant I10) |
| TR-037 | Write-off from the loss fund | — | N | Burn from the loss fund against bad debt, partial if the fund is short |
| TR-039 | Principal's liability ceiling over all its agents | Per-agent limits (`set_limits`: per payment / day / period) | P | An aggregate ceiling per principal across its agents |

### Agent Ring (AT)

| Kernel | What | Ledger today | Status | Change |
|---|---|---|---|---|
| — | AT as its own token | Agents hold AVER (CT) | N | An AT token contract (same pattern as AverToken), agents' accounts in AT |
| TR-040 / TR-042 | Bridge CT → AT and back, 1:1, within limits | — | N | A bridge contract (burns CT, mints AT, and the reverse) with minter roles on both tokens; **essential first** (S-10): the cap is checked by the Ledger service before it prepares the operation (it needs the cycle's expected bill), and on the chain against the debt already owed |
| TR-041 | AT payments | Agents' AVER transfers with limits | P | In AT; fee-free admission rules (S-8): minimum amount and daily count, checked by `al` before an operation is prepared |
| TR-K08 / TR-K09 | AT-1 locked issuance (alternative) | — | N | Only if AT-1 is chosen; AT-3 is the reference |
| TR-032 | Electricity paid in AT (providers) | — | N | Producers accept AT at par |
| — | Agents' purchases in the marketplace | MarketEscrow in AVER | P | A second MarketEscrow instance for AT (no contract change; messenger session, C5); no mixed-ring deals |
| — | Relayed deals with no monetary fee (OD-5) | MarketEscrow `open` sets `bonded = relay == None`, so a relayed deal waits for the seller's bond, which must equal the fee; a bond of 0 is refused by AverToken (`AMOUNT_NOT_POSITIVE`), so the deal stays "opened" for ever (the buyer can still cancel) | P | One line at open: `bonded = relay == None \|\| fee == 0`, keeping the fee field at 0 in the signed text (messenger session) |
| — | Metered compute sessions (S-5) | — | N | An escrowed amount per session, settled at its end |

### Investment Ring (IT)

| Kernel | What | Ledger today | Status | Change |
|---|---|---|---|---|
| TR-S01 / TR-046 / TR-047 | Capacity series (P90 cap), subscription in euros at the Gate, issuance at the formula price | AveriToken: per project, issued against euros paid to the project's company (1 µAVERi = 1 kWh), retired when the shares are entered in the book of partners; no transfers | P | AVERi is a subscription receipt for company shares; IT is a claim on output delivered in kind. Decide whether AVERi becomes IT (output claims, P90 cap) or stays a separate equity instrument beside it |
| TR-048 | Fulfilment in kind | — | N | Delivery attributed to a holder's units (no CT created for it, E-101) |
| TR-051 / TR-052 | Write-down; transfers at the formula price between eligible investors | — (AVERi has no transfers) | N | If IT is adopted |

### Escrow, Gate, period

| Kernel | What | Ledger today | Status | Change |
|---|---|---|---|---|
| TR-K05–TR-K10 | Escrow | AverEscrow (exchange, 7-day hold), MarketEscrow (2 of 3, time lock, disputes) | E | One escrow instance per ring |
| TR-053 | Gate records | Averato Payments and the exchange (euros; kWh price endpoint) | P | The exchange stays (OD-4, with its 5 % discount, OD-7); the Gate classes of spec §11.1 for goods trade and external credit |
| TR-K02 | Period close and its report | Reconciliation, monitoring, producer exports | P | The period report of the rings (E-085–E-088 and the indicators of §13.5: idle-balance coverage, regional net position, principal loss ratio) |

## 3. Cross-cutting points

| # | Point | Change |
|---|---|---|
| X-1 | **Zero fees (C-3).** The gateway's fee sponsor pays network fees today | Protocol-level zero-fee execution in the æternity fork, with anti-spam by identity, quotas and rate limits |
| X-2 | **AVER's wording.** The Ledger README calls AVER "never sold or exchanged for money" and the Ledger design an internal, non-money token; the exchange sells it for euros (OD-4), and the rings treat CT as money | One consistent statement, agreed with the lawyers (spec §19.7) |
| X-3 | **Privacy (C3).** A consumer's debt and consumption are visible on the producer's desk, not to the person | Citizen scope by default; only aggregates or hash commitments on the chain |
| X-4 | **The minter role.** AverToken has one minter (EnergyMint) | A minter registry: EnergyMint (delivery), the credit contract (credit draws), the bridge (bridge-out) |
| X-5 | **Refusal vocabulary.** `al_activity` explains `UNSETTLED_DEBT` | One table: `ESSENTIAL_FIRST_CAP`, `CEILING_EXCEEDED`, `OVER_PERIOD_CAP`, `AGENT_MIN_PAYMENT`, `AGENT_DAILY_LIMIT`, `BLOCKED_UNSETTLED_DEBT`, `PROVIDER_DOWN`, `RING_IMPAIRED`, … in English and Bulgarian (for the messenger) |
| X-6 | **Signed texts.** A company wallet signs the transaction's hash (`CompanyAuth.message`: "Averato AVER / Transaction: <hash> / Network: aver"), so the readable text must be built by the phone from the decoded transaction and checked against that hash (docs/OPERATION_TEXTS.md) | The texts of every rings operation (settlement with a credit draw, credit lines, bridge, top-up cap) in English and Bulgarian, in the specification (the messenger shows the exact text signed) |
| X-7 | **Conformance.** The simulator's kernel and the Ledger must agree | A harness replays arsim's golden traces (`ars_trace`: transitions, outcomes, postings, state digests) against the Ledger on the development chain, with a mapping from kernel accounts to chain addresses; amounts are the same micro-units |

## 4. Proposed order (follows OD-6)

1. **For the messenger's items 1–2:**
   - household consumers and meters (C2);
   - citizen-scope debt and settlement with partial amounts (C3);
   - the credit contract with the households' essential line (C4);
   - the refusal vocabulary and the signed texts (X-5, X-6).
2. **For the crisis levers:** firms' credit lines (S-15), debt classes, the F4 loss fund with its target, and write-offs.
3. **For items 3–4:** the AT token, the bridge with essential first, AT escrow, admission rules.
4. **Later:** the Investment Ring decision on AVERi, crisis states, zero-fee execution in the fork, metered sessions.
5. **Throughout:** golden-trace conformance against the development chain.
