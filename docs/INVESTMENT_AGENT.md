# The Investment eAgent: the only investor inside the rings

**Date:** 13 December 2026 · **Status:** design draft for the owner, from the owner's decision OD-9
**Owner's decision (OD-9, 13 Dec 2026):** investment inside the rings is restricted. A separate, specific type of eagent,
the **Investment eAgent**, executes every investment action inside the rings, under the rules of the FVLLMP Charter. It
represents one real investor: a physical person, a company or another legal entity, or an agent representing a legal
entity or a person. **It is the only possible type of investor inside the rings.** Its purpose is to regulate investment
actions and to protect the rings.
**Answers:** spec §11.3 "Investor eligibility — OPEN".

## 1. What it is

| | |
|---|---|
| **Kind** | An eagent of its own type, `investment`. It is distinct from the citizen's agents (AT ring, shopping, services) and from machine and service agents. An agent of another type can never hold, buy or transfer IT |
| **Represents** | Exactly one principal: a natural person, a company or other legal entity, or an authorised representative of one (with a signed power of attorney). One principal may have only one Investment eAgent, so caps per principal can't be split across agents |
| **Membership** | Like every agent of the network (AGENT_NETWORK_FORMATS v0.2): an FVLLMP Charter acceptance by the agent and by its operator, in a membership bundle any verifier checks; revocable through the revocation feeds |
| **Mandate** | Signed by the principal's own key: what the agent may do, its limits (§3), its expiry. The agent acts only within it; anything above the approval threshold goes back to the principal as a proposal (POL-005: `{action, parameters, target, rationale, impact, expires_at}`), and the agent acts only on a decision whose hash matches |
| **Where it runs** | Wherever the principal chooses (strict decentralization). The rules are enforced twice: by the agent's own software, and by the Ledger, which refuses an investment transition that breaks them. The agent's honesty isn't trusted |
| **Its actions** | Every action of the Investment Ring and nothing else: subscribe to a capacity series (TR-046), receive IT issuance (TR-047), receive fulfilment in kind (TR-048), transfer IT at the formula price to another Investment eAgent (TR-052), take part in write-downs and succession (TR-051) |

## 2. Why: what it protects

Each risk is one the rings must not import from financial markets:
- **Speculation:** IT may move only at the formula price (E-096), and only between Investment eAgents. So there is no
  market price to bid up or dump (OD-2, FI-05, FI-08, FI-11).
- **Concentration:** no principal can control a series or a ring's investment, through caps that can't be split.
- **Flight in a crisis:** holdings can't be dumped to drain a ring in trouble (§4).
- **Citizens over-investing:** a household invests only what is left after its essential bills and its own credit; it
  never invests money it borrowed.
- **Leverage:** nothing borrowed inside the rings funds an investment. IT is never collateral.
- **Hidden parties:** every holding traces to a real, verified principal. External capital comes only through the Gate.
- **Harmful projects:** investment in a project that breaks the Charter is refused (§5).

## 3. The rules (investment clauses), with their parameters

| # | Rule | Parameter | Initial value (to be set by simulation) |
|---|---|---|---|
| I-1 | One principal, one Investment eAgent; the principal is verified (identity; for an entity, its register entry and representative) | — | — |
| I-2 | Only Investment eAgents may hold IT or act in the Investment Ring; any other holder is refused by the Ledger | — | — |
| I-3 | Primary subscription only at the series' issuance price (E-094); secondary transfer only at the formula price (E-096), only to another Investment eAgent | — | — |
| I-4 | Concentration cap per principal: of one series, and of all IT of a ring | `it_cap_series_pct`, `it_cap_ring_pct` | 10 %, 2 % |
| I-5 | No leverage: a subscription paid in CT is paid only from the principal's own balance, never from a credit line, and only after essential first (§8.8). IT is never collateral | — | — |
| I-6 | A household's investment limit: at most a share of its balance above its essential cover, per period | `it_household_pct` | 20 % |
| I-7 | Minimum holding period before a transfer (except succession or dissolution) | `it_min_hold_days` | 365 |
| I-8 | Approval: an action above the threshold needs the principal's signed decision | `it_approval_threshold` | per mandate |
| I-9 | Crisis state (ring impaired, spec §13): no transfers out of an impaired series; write-downs pro rata, never first-come; new issuance only within the P90 cap | — | — |
| I-10 | Charter screen: a series is open to Investment eAgents only with an attestation that the project breaks none of the Charter's principles (§5) | — | — |
| I-11 | External investors: euros only through the Gate (§11.2), recorded in the subscription register. The principal is verified like any other; IT confers output claims, not control | — | — |
| I-12 | Evidence: every action is a signed request and receipt, kept by both parties and the Ledger | — | — |

## 3a. Who enforces each rule (so the phone states as fact only what is refused)

Nothing is built yet. This is what the Ledger must enforce once it is built. **Until a rule is enforced, the phone
presents it as advice, not as a guarantee.**

| Rule | Enforced by | How |
|---|---|---|
| I-1 one principal, one agent | Ledger service | Registration refuses a second Investment eAgent for the same verified principal |
| I-2 only Investment eAgents | Chain | The IT contract refuses any holder or caller that isn't a registered Investment eAgent |
| I-3 prices | Chain | The contract computes the issuance and formula prices; an operation carries no price |
| I-4 caps | Chain | The contract tracks holdings per principal (not per agent) and refuses above the cap |
| I-5 no leverage | Ledger service, then chain | The service refuses a CT subscription the balance can't cover without credit. Once the credit contract exists, the chain also checks the balance minus credit drawn |
| I-6 household limit | Ledger service | It computes the headroom below and refuses above it (`INVESTMENT_HEADROOM`) |
| I-7 holding period | Chain | Each lot carries its acquisition time; a transfer before the period ends is refused |
| I-8 approval | Agent and phone only | The principal's signed decision, hash-matched (POL-005). The Ledger doesn't see it, so the phone must not claim the Ledger enforces it |
| I-9 crisis state | Chain | A series marked impaired refuses transfers out; write-downs are pro rata by contract |
| I-10 Charter screen | Chain | A series accepts subscriptions only after its attestation is recorded |
| I-11 external capital | Ledger service | Euros only through the Gate, recorded in the subscription register |
| I-12 evidence | Parties | Signed requests and receipts, kept by both sides and the Ledger |

## 3b. A household's investment headroom (I-6), in numbers

The same figures as essential first. The Ledger returns them, as it does for agent top-ups, so the phone never guesses.

`GET /v1/investment/headroom` (citizen scope, µAVER strings):

```
{ "balance": ..., "essential_cover": ..., "credit_drawn": ..., "investable_pct": 20,
  "period": "2026-12", "used_this_period": ..., "headroom": ... }
```

- `essential_cover` = electricity owed now + expected for the rest of the cycle (the essential-first figure).
  **One source:** the Ledger computes it in one function, used for the investment headroom, the agent top-up cap
  (`ESSENTIAL_FIRST_CAP`) and the settlement preview. Every API that returns it names it `essential_cover`, with the same
  value at the same moment, so the phone never shows two different "electricity comes first" figures.
- headroom = max(0, (balance − essential_cover − credit_drawn) × investable_pct / 100 − used_this_period).
- Refusal: `INVESTMENT_HEADROOM`, with `detail.headroom`.
  - EN: "You can invest at most {headroom} AVER now: your electricity and any credit you owe come first."
  - BG: "Можете да инвестирате най-много {headroom} AVER сега: сметката за ток и дължимият кредит са с предимство."

## 4. The Charter

Charter version 1 (FVLLMP, the "dgx-federation-charter", hash `9ec14806…`) is based on the UDHR. It binds machines and
agents to twelve principles and the federation's operating rules. It has no investment clauses. Its relevant principles:
- **P11** (property, work and livelihood: no fraud, scams or worker exploitation);
- **P1** (no sabotage of energy, water, food or transport);
- **P6** (no denying credit or services for who someone is);
- **P8** (honesty).

**Proposal:** an **Investment annex** to the Charter, carrying I-1 to I-12 (the parameter values stay in the rings'
governance). Under the Charter's own rule 5, a new version applies between parties only when they have accepted it. So:
- the annex is proposed to FVLLMP as Charter version 2 (or an annex with its own hash, accepted separately by Investment
  eAgents and their operators);
- until it is accepted, Investment eAgents work on the test city under a placeholder ("Charter 1 + investment annex
  0.0-test"), as agreed for the agent network.

## 5. The Charter screen (I-10)

A capacity series opens to subscription only with a signed attestation that the project and its operator break none of
the Charter's principles. In particular:
- no worker exploitation (P11);
- no project that endangers the systems lives depend on (P1);
- no discrimination in who may buy its output (P6);
- honest output figures (P8, the P90 attestation).

Who attests is a governance decision: an independent attester registered with the Ledger, as for the P90.

## 6. What changes, where

| Where | Change |
|---|---|
| **Specification** | OD-9; §11.3 answered; new §10.11 (the Investment eAgent); parameters P-123 to P-127 |
| **Agent formats** | A new agent type `investment` in the membership bundle; the principal's mandate as a signed item; the investment annex's acceptance |
| **Averato Ledger** | AveriToken's "verified investor" becomes "an Investment eAgent with a verified principal". Every Investment Ring operation checks: the holder's type, the principal's caps (I-4, I-6), the holding period (I-7), no credit as the source (I-5), the series' attestation (I-10) and the ring's state (I-9). AVERi's own decision (does it become IT, or stay equity beside it) is still open (LEDGER_MAPPING) |
| **Messenger** | A person creates and supervises their Investment eAgent (mandate, limits, approvals), and sees its holdings. It is separate from the AT agents |
| **Simulation (arsim)** | Investors become Investment eAgents with I-4 to I-9. A study compares them with unrestricted investors: concentration, leverage and flight in crises (C-A, C-B, C-D), measured with the crisis score |

## 7. Owner's decisions (13 Dec 2026)

| # | Question | Decision |
|---|---|---|
| ID-1 | Initial values of I-4, I-6, I-7 | **The proposed values:** 10 % of a series and 2 % of a ring per principal; a household at most 20 % of its balance above its essential cover per period; 365 days' holding. The simulation tests them, and may propose a change |
| ID-2 | Who attests the Charter screen (I-10) | **The FVLLMP Charter authority** (its threshold key), which also signs Charter releases. It attests by signing a statement per series, and runs no service (strict decentralization) |
| ID-3 | Charter version 2 or an annex | **A separate investment annex** with its own hash, accepted only by Investment eAgents and their operators. Other members accept nothing new |
| ID-4 | Existing AVERi holders | **They move to Investment eAgents** before any IT issuance, so there is one kind of investor |

Consequences:
- **For FVLLMP (ID-2, ID-3):** a request to draft and sign the investment annex, and to add a series-attestation
  statement (`fvllmp-charter-series-attestation|<charter_hash>|<annex_hash>|<series_id>|<project terms hash>|<attested_at>`,
  in the `|` grammar of the Charter statements) to the Charter authority's duties.
- **For the Ledger (ID-4):** AveriToken's verified investors are re-registered as Investment eAgents with verified
  principals before the first IT series opens.
