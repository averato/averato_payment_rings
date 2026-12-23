# External technical review of Payment Rings v0.0.3 — issue register and tracking

**Review received:** 11 December 2026 (pasted by the owner; full text kept by the owner).
**Verdict of the review:** keep v0.0.3 as an architectural research proposal, not yet an implementation specification. Do not change production contracts on its basis. Compare architectures M-A, M-B, M-C in the simulator.

## Issue register (from the review) with our status

| ID | Section | Problem (review) | Severity | Our status |
|---|---|---|---|---|
| R01 | §2.1 | Reserve-cost conclusion too absolute | Medium | **Accepted.** Reworded: infeasible *under the reference assumptions*. E-15 now counts full lifecycle cost (sizing/results.md) |
| R02 | §2.2 | Money shortage computed without velocity | Critical | **Accepted.** E-16 now sweeps velocity and circulating share; finding restated (sizing/results.md) |
| R03 | §2.3 | Three-link incompatibility stated without its assumptions | High | Accepted; to restate with explicit assumptions |
| R04 | §4 | AI-dominated economy assumed, not tested | High | **Accepted.** Becomes a scenario; parameters `ai_economic_activity_share`, `compute_energy_intensity`, `ai_agent_transaction_share` |
| R05 | §5 | Three rings change the original architecture | Critical | **Accepted.** Compare M-A (two rings, agents in restricted CT accounts), M-B (mutual credit, agents in CT), M-C (mutual credit + AT) |
| R06 | §5.1–5.2 | CT, AT, IT units not economically equivalent | High | Accepted; IT to become asset-specific series |
| R07 | §5.4 | "No euro-token conversion" conflicts with IT for project capital | Critical | **Accepted.** Distinguish currency conversion (prohibited) / project capital subscription / capacity-share issuance |
| R08 | §6.2 | "No run is possible" too strong | High | **Accepted.** Reworded per review |
| R09 | §6.4 | Default-fund holdings wrongly deducted from total money | Critical | **Accepted.** M_total = D_delivery + D_credit; M_circulating = M_total − B_locked − B_escrow |
| R10 | §6.3–6.5 | Credit approval, default and settlement incomplete | Critical | Open — needs a credit-risk model (exposure, concentration, PD, LGD, recovery, new members) |
| R11 | §7.5–7.6 | AT circulation and debt settlement not reconciled | Critical | **Accepted (real gap).** Compare: locked issuance / central clearing / prefunded agent accounts |
| R12 | §7.4 | Resource-price measurement boundary incomplete | High | Accepted; resource units defined by technical characteristics and service level |
| R13 | §7.7 | State channels do not solve resource spam | Medium | Accepted; model resource consumption apart from transaction counts |
| R14 | §7.8 | Agent crisis can reach principals' CT | High | Accepted; hard principal liability ceiling, aggregate limits across a principal's agents, provider exposure limits |
| R15 | §8.1–8.2 | Capacity-share output definitions insufficient | Critical | Accepted; net distributable output; expected vs guaranteed output |
| R16 | §8.3 | CT source for local project procurement missing | Critical | **Open** (sponsor CT, credit line, company allocation, separate account) |
| R17 | §8.3 | IT issuance price and allocation rules missing | Critical | Open |
| R18 | §8.4 | Write-down and investor-loss procedures incomplete | High | Open |
| R19 | §9 | AT and capacity-share accounting need reconciliation identities | Critical | Open — needs claims/liabilities ledgers (review §9.1) |
| R20 | §10 | Transition postings and preconditions incomplete | High | Open — no implementation status until postings are complete |
| R21 | §11 | Parameter units ambiguous | Medium | Open |
| R22 | §12 | Experiments lack numerical acceptance criteria | High | Open — ten-field registration per experiment |
| R23 | §13 | Measurement boundary and attribution | Medium | Accepted; measure whole node and attributable facility energy |
| R24 | §13 | External-agent pilot vs external-token ban | Medium | Accepted; pilot agent must be registered under an internal principal |
| R25 | §14 | Migration needs explicit double-entry accounting | High | Open |
| R26 | §16 | Roadmap depends on undefined mechanisms | High | Open |

## Corrections to our own record

- **§3.3 of v0.0.3 overstated one cause.** The test-city settlement stall of 6–10 Dec 2026 had three causes:
  1. a Ledger update (producer confirms euros arrived) committed on 5 Dec but not deployed to the test city until 10 Dec — our error;
  2. the producer's sales account had run empty;
  3. 6 of 55.38 AVER given to a prize programme were never spent, so full settlement was impossible.
  The finding about given-away money (3) stands as a structural point; it was not the sole cause.

## New invariant proposed by the review (accepted)

**No double counting of physical output:** every metered delivery has exactly one economic disposition, or is split into recorded portions summing to the verified total — CT creation, AT creation, IT fulfilment, reserve deposit, export.

## Work packages (review §14) — order

1. WP1 correct the economic findings — *in progress (E-15, E-16 done)*
2. WP2 monetary accounting with complete double-entry postings
3. WP3 comparative models M-A / M-B / M-C (+ Candidates A and C as comparators)
4. WP4 capacity shares (incl. CT procurement source)
5. WP5 Gate accounting (all external flows)
6. WP6 experiments with numerical criteria
