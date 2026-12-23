# The Agent Ring on the Averato Ledger: design and the messenger's API

**Date:** 14 December 2026 · **Status:** built in the Ledger (averato_city_platform 56bfd5f and later) and running on the test city since
13 December 2026; not on the live chain, which needs the owner's go-ahead.
**Owner:** "The integration with the messenger is the most important at the moment; start the agent ring." Order of
work OD-6: after electricity and essential first, the three rings in the wallet and agents in AT.
**Spec:** v0.0.6 §9 (Agent Ring), TR-039 to TR-042, essential first (S-10), AT-3 (prefunded), rate limits (S-8);
docs/LEDGER_MAPPING.md (Agent Ring rows); docs/OPERATION_TEXTS.md (texts and refusals).

## 1. What it is

| | |
|---|---|
| **AT** | The Agent Ring's own token, 1 AT = 1 CT at the bridge, 6 decimals. It is held only by agents (an agent with a principal) and by providers and producers, who accept AT at par. A person or a company never holds AT directly |
| **Contract** | `AgentToken`: balances, transfers between AT holders, each agent's limits (per payment, per day, per period, set by its principal), and the registry of agents with their principals. Its only minter is EnergyMint |
| **The bridge** | In EnergyMint, which is already AVER's only minter: |
| | **in (TR-040):** a principal tops up its own agent. CT is burned from the principal; the same AT is minted to the agent |
| | **out (TR-042):** an agent (or its principal) brings AT back. AT is burned; the same CT is minted to the principal. A provider or producer brings its own AT out to its own CT |
| **Supply** | CT supply = minted − settled, as now. AT supply = bridged in − bridged out. Nothing is created by the bridge: it moves value between rings 1 : 1 |
| **Essential first (S-10)** | A top-up never takes what the principal needs for electricity. The Ledger service caps it at `balance − essential_cover` (the one figure, `al_rings:essential_cover/1`). The chain also refuses it while the principal is restricted (overdue debt) |
| **Ceiling (TR-039)** | Each principal has one ceiling over all its agents: the AT it has bridged in and not yet brought back. The chain refuses a top-up above it |
| **Rate limits (S-8)** | Agent-to-agent payments of at least `agent_min_payment` and at most `agent_daily_limit` a day, checked by the Ledger service before it prepares a payment. Fee-free; a refusal is not a charge |
| **AVER already held by agents (D-3)** | It stays CT. The principal can move it back with an ordinary transfer. New agent spending is in AT |
| **Marketplace** | A second MarketEscrow instance for AT (no contract change; messenger C5). A deal is in one ring only |

## 2. The messenger's API (citizen scope: the signed-in person and their own agents)

Amounts are µ-units (CT = AVER, AT) as decimal strings, as everywhere. Every operation is prepared by the Ledger and
signed by the person's wallet, with the exact text of docs/OPERATION_TEXTS.md. A refusal is the code plus `detail`.

| Call | Answer |
|---|---|
| `GET /v1/rings/balances` | `{ct, at, it}`. `ct` = the person's AVER; `at` = the total AT of the person's agents; `it` = their IT units (0 until IT exists) |
| `GET /v1/agents/mine` | `{ceiling, outstanding, ceiling_room, above_essential, topup_headroom, topup_reason, agents: [{participant_id, name, account, ct, at, limits: {per_tx, per_day, per_period}, own_key, dormant_since}]}`. All amounts in µ-units: `ceiling` and `outstanding` are AT; `ceiling_room` = ceiling − outstanding; `above_essential` = balance − essential_cover (never negative); `topup_headroom` = the smallest of ceiling_room, above_essential and the balance; `topup_reason` = what limits it (`essential_first`, `ceiling` or `balance`), so the phone explains a small top-up before the person taps. Each agent's `ct` is the AVER it still holds (D-3) |
| `POST /v1/agents/ceiling {ceiling}` | An operation: set the person's ceiling over all their agents |
| `POST /v1/agents/topup {agent_id, amount}` | An operation (bridge in): the person's CT burned, the agent's AT minted. Refusals: `ESSENTIAL_FIRST_CAP` {headroom}, `CEILING_EXCEEDED` {ceiling}, `BLOCKED_UNSETTLED_DEBT` {cycle} |
| `POST /v1/agents/bring-back {agent_id, amount}` | An operation (bridge out): the agent's AT burned, the person's CT minted. Refusal: `INSUFFICIENT_BALANCE` {ring: "AT"}. **Who signs:** for an agent whose key the Ledger holds, the person. For an own-key agent, **the agent** (prepared with `sign_bytes` and `tx`, as for its market steps, and signed over the paired channel). Its principal may sign instead only once the agent has been dormant for 90 days (`dormant_since`), so a lost agent's AT is never stuck. AgentToken enforces this (`may_bring_back`) |
| `POST /v1/limits {participant_id, per_tx, per_day, per_period}` | As now (the agent's limits), now applied to the agent's AT |
| `GET /v1/accounts/:id/activity` | As now, each item with `ring` (`ct` / `at` / `bridge`) |

Paths for `apm_relay`'s allow-list and router: `GET /rings/balances`, `GET /agents/mine`, `POST /agents/ceiling`,
`POST /agents/topup`, `POST /agents/bring-back`.

**Signed texts** (docs/OPERATION_TEXTS.md "Agents"): "Top up my agent (bridge-in, TR-040)", "Bring AT back (bridge-out,
TR-042)", "Set my agent's limits". A new one for the ceiling:
- EN: `Limit what all my agents may hold together to {ceiling} AT.`
- BG: `Ограничавам общата сума, която агентите ми могат да държат, до {ceiling} AT.`

**Contracts whose ACIs the phone pins:** AgentToken (new), EnergyMint (bridge entrypoints `bridge_in`, `bridge_out`,
`set_ceiling`), and the AT instance of MarketEscrow (same ACI as today's MarketEscrow).

**Why own-key agents are different:** the agent peer protocol 2.3 §9.3 promises that nobody else can spend what an own-key
agent holds. Letting its principal pull the agent's AT back at any time would break that, so the principal can do so only
after 90 days without a move by the agent.

## 3. What the messenger builds (its items 3–4)

1. **Wallet:** three rings side by side: AVER (CT), AT and IT. IT shows 0 and "not available yet" until the Investment
   eAgent exists.
2. **Agents tab:**
   - each agent's AT balance and limits;
   - the person's ceiling and headroom;
   - top up and bring back.
   "Your electricity bill comes first" is shown whenever a top-up is capped.
3. **Agents paying in AT:** the agent side (protocol 2.3) pays providers and other agents in AT, within its limits and the
   rate limits. Refusals `AGENT_MIN_PAYMENT` and `AGENT_DAILY_LIMIT` are explained in the agent's log, not as fees.
4. **Market:** offers between agents in AT go to the AT MarketEscrow, and a deal never mixes rings. The offer's ring
   (`ct` or `at`) is part of the **signed** offer terms, so a relay can't pass an offer on as the other ring. A purchase's
   ring must equal its offer's. That is market formats v0.4, drafted by the messenger session and agreed with FVLLMP, as
   v0.3 was.

## 4. Order on our side

1. Contracts: AgentToken; EnergyMint bridge (`bridge_in`, `bridge_out`, `set_ceiling`, agent registry). Chain tests,
   including both supplies and the ceiling.
2. Gateway operations and the Ledger service endpoints of §2, with service tests.
3. Test city:
   - EnergyMint redeploy with the migration tool;
   - AgentToken and the AT MarketEscrow deployed;
   - existing agents registered with their principals.
4. Tell the messenger session the addresses and ACIs, so it can pin them.
