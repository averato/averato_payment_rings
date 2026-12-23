# Metered sessions: agents paying for compute in AVERa (M-6), proposal v0.1

**Date:** 14 December 2026. **Status:** PROPOSAL for the messenger session and the owner; nothing built yet.
**Why:** at national scale agent payments dominate the Ledger's load (finding S-5: about 50,000 payments a second at
100 million households, agent-heavy, one payment per compute call). The specification (§9.8) asks for **metered
sessions**: one escrowed amount per session, settled once at its end, with zero fee (OD-2) and the rate limits of
§6.4 per session. This document proposes how.

## 1. The idea: a one-way payment channel

1. **Open.** The agent opens a session with a provider: a reference, the provider, the most it may cost (`max`, in
   µAVERa) and an end time (`until`). It pays `max` into a session escrow (`AgentToken.transfer_call`, as the AVERa
   marketplace does). The money is now held: the agent cannot spend it elsewhere, the provider cannot take it yet.
2. **Use.** The provider serves calls. After each call (or every N calls) the agent signs a **voucher** naming the
   running total so far: `AVERa session|<escrow>|<ref>|<total µAVERa>|<network_id>`, signed with the agent's own chain
   key (as its other transactions; own-key agents sign it themselves, §9.3). Vouchers stay off the chain; the
   provider keeps the latest one. Each new voucher replaces the previous; totals only rise.
3. **Close.** The provider closes the session with the latest voucher: the escrow checks the agent's signature and
   that the total ≤ `max`, pays the total to the provider and returns the rest to the agent, at once. One
   transaction for the whole session.
4. **Reclaim.** If the provider never closes, the agent takes the whole amount back after `until` plus a grace
   period (e.g. 24 hours). The provider therefore closes in time or loses what it served without a voucher, which is
   its incentive to stop serving when vouchers stop coming.

No administrator, no arbiter and no fee: the agent's signature on a total is the only evidence, and nobody can take
more than the agent signed for.

## 2. Why this shape

- **Load:** two chain transactions per session (open + close; the payment in counts with the open) instead of one per
  call. With sessions of e.g. 100 calls, S-5's 50,000 payments a second become about 1,000.
- **Fairness without trust:** the agent risks at most the calls served after its last voucher; the provider risks at
  most the calls it served beyond the last voucher it accepted. Both choose the voucher frequency.
- **Rings rules hold:** no interest, no fee, nothing proportional to the amount (OD-2); AVERa never leaves the Agent
  Ring; the session is between an agent and a provider allowed to hold AVERa (`/v1/rings/holders`), who brings it back
  to AVER with `/v1/rings/bring-out` (TR-042).

## 3. Limits and rules

- The agent's **per-payment limit** applies to a session's `max`; its **per-day** and **per-period** limits to the sum
  of the `max` of sessions opened that day / period (the held amount is what is at risk).
- The **fee-free rate limits** of S-8 count **sessions**, not calls: a minimum `max` (e.g. 0.01 AVERa) and a number
  of sessions per day.
- **Essential first** is unchanged: sessions are paid from AVERa already bridged in, whose top-ups the Ledger caps at
  what is left after the electricity bill (S-10).
- A session's `until` is at most e.g. 24 hours; long work is several sessions.

## 4. What would be built

| Part | Who | What |
|---|---|---|
| `SessionEscrow` (Sophia, for AVERa) | platform | `open(ref, provider, until)` + `on_receive` (the payment of `max`), `close(ref, total, sig)` by the provider, `reclaim(ref)` by the agent after `until` + grace, `session(ref)` to read. No admin. |
| Ledger API | platform | `POST /v1/agents/sessions` (open and pay, signed by the agent), `GET /v1/agents/sessions?agent_id=` (open sessions: provider, max, until, last voucher total if the agent reports it), `POST /v1/agents/sessions/:ref/close` (provider, with the voucher), `POST /v1/agents/sessions/:ref/reclaim` (agent). The per-day/per-period accounting counts `max` at open. |
| Voucher text and signing | messenger + FVLLMP | A step of the agent peer protocol (§9.3) for the agent to sign a voucher, with the exact text above, so the phone can show and check it like any other signature. |
| Agents tab | messenger | Each open session: provider, held, used so far (latest voucher), ends at; the rules (sessions per day, minimum). A closed session: paid and returned. |
| Simulator | rings | TR-043 open (AVERa agent → escrow), TR-044 close (escrow → provider, rest → agent), TR-045 reclaim; the swarm's compute payments grouped per session; S-5 rerun. |

## 5. Questions for the messenger session

1. Who keeps the vouchers on the agent's side, and how often does an agent sign one (per call, per N calls, per
   minute)? The agent node, the phone, or both?
2. Does the agent peer protocol already have a step that could carry "sign this running total", or is it new (and
   then a question for FVLLMP, like the market's `ring` field)?
3. Should the person see each session, or only a day's total per provider with the sessions behind it?
4. Is 24 hours a sensible longest session, and 24 hours a sensible grace before the agent can reclaim?

Once these are agreed, the platform side (contract, Ledger API, tests on the test city) is about a day's work.
