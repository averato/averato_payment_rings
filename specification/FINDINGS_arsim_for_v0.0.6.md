# arsim findings to carry into specification v0.0.6

Status: simulation results from arsim (decision level D0, illustrative profiles — not calibrated). Each finding
names the run that shows it, so it can be reproduced. Nothing here changes production contracts or the Ledger.

## F-1  E-085 holds for CT + AT together (phase S1)

With prefunded agents (AT-3) or locked issuance (AT-1), CT bridged or issued into AT stays backed by the same debts.
The identity is **CT + AT = outstanding debts**, not CT alone. Kernel invariant I3 checks it after every transition.

**Proposed for v0.0.6:** restate E-085 for both rings.

## F-2  Credit capacity must cover every idle balance (phase S2/S3, E-16)

In mutual credit every unit of money in existence is somebody's debt. Delivery debts clear every month, so between
settlements the only lasting debt is the firms' interest-free credit. Everything held idle — household buffers,
agent wallets (AT-3), the provider's AT float, the loss fund — therefore has to be matched by firms' credit. When it
is not, some firm cannot settle its electricity, becomes delinquent, is cut off for a month, recovers, and the cycle
repeats.

E-16 sweep, agent-heavy profile, 20 households, 5 firms, 8 months; lowest monthly payment continuity (‰) after the
start-up month:

| Household buffer (days) | Credit 5 days | 10 | 15 | 20 |
|---|---|---|---|---|
| **K-0** 3 | 697 | 994 | 999 | 999 |
| 6 | 623 | 892 | 999 | 999 |
| 10 | 528 | 759 | 999 | 999 |
| **K-4** 3 | 606 | 904 | 999 | 999 |
| 6 | 606 | 710 | 999 | 999 |
| 10 | 606 | 708 | 999 | 999 |
| **K-4b** 3 | 719 | 913 | 999 | 999 |
| 6 | 665 | 810 | 999 | 999 |
| 10 | 620 | 768 | 999 | 999 |

- The failure is not specific to agents: K-0 (no Agent Ring) fails the same way with larger buffers or shallow credit.
- Agents raise money demand (wallet top-ups and the provider's float); AT-1 removes the wallets but not the float, so it
  needs less credit than AT-3.

Reproduce: `ars_sweep:e16(["K-0","K-4","K-4b"], agent_heavy, [3,6,10], [5,10,15,20], 8, local)`.

**Proposed for v0.0.6:** size credit lines from measured money demand, not from a fixed rule. A per-period check
that compares idle balances with credit headroom belongs in the period report as an early warning, before payments
fail.

## F-3  The F4 loss fund must have a target size (phase S2/S3)

F4 withholds a share of every delivery issuance (1 % here) into a locked fund. Without losses it only grows, and every
unit it holds must be borrowed by someone (F-2).

K-0, human profile, 20 years:

| Year | Loss fund | Firms' credit owed (cap 12,000) | Lowest continuity |
|---|---|---|---|
| 1 | 936 | 6,694 | 984 |
| 4 | 3,744 | 9,502 | 999 |
| 6 | 5,616 | 11,374 | 999 |
| 8 | 7,488 | 11,998 | 985 |
| 10–20 | 7,550 | 11,998 | 910 |

From about year 8 the fund holds over 60 % of all money and a healthy economy is permanently in the shortfall cycle.

**Proposed for v0.0.6:** a target size for the loss fund (for example a multiple of expected annual write-offs). Above
it, issuance stops feeding the fund, and the surplus returns to circulation. How it returns is still open; it must not
amount to interest or a fee (OD-2).

## F-4  Concentrated compute drains the regions without it (cohort engine, 0.5–100 M households)

With a national compute provider whose data centres sit in the headquarters region, agent spending in every region
pays for electricity and owners' income there; nothing in the Consumer or Agent Ring brings that money back. Regions
without data centres run short and their firms cannot settle. Lowest monthly continuity (‰), 12 months, agent-heavy
profile:

| Households | Regions | K-0 all | K-4 all | K-4 HQ | K-4 other | K-4b all | K-4b HQ | K-4b other |
|---|---|---|---|---|---|---|---|---|
| 0.5 M | 2 | 995 | 867 | 955 | 606 | 835 | 950 | 489 |
| 2 M | 8 | 995 | 708 | 935 | 480 | 702 | 949 | 425 |
| 10 M | 40 | 995 | 708 | 959 | 535 | 717 | 973 | 511 |
| 50 M | 200 | 995 | 735 | 975 | 595 | 713 | 980 | 531 |
| 100 M | 400 | 995 | 734 | 977 | 599 | 705 | 980 | 530 |

- The human-profile economy pays its way at every size and in every configuration (999–1000).
- The overall result worsens with size because a smaller share of people lives in the headquarters region
  (Zipf: 67 % at 0.5 M, about 15 % at 100 M).
- At scale, AT-1 is no better than AT-3: the drain is regional, not about wallet float (contrast F-2).
- This depends on an explicit assumption (all data centres in the largest region); it is the case to design for,
  not a forecast.

**Proposed for v0.0.6:** an explicit regional return path that is neither interest nor a fee — for example data
centres buying electricity in the regions whose agents use them (regional procurement), or provider revenue paid
out regionally — and a regional net-position indicator in the period report.

Reproduce: `ars_sweep:grid(["K-0","K-4","K-4b"], agent_heavy, [#{engine => scale, population => N} || N <- [500000, 2000000, 10000000, 50000000, 100000000]], 12, local)`. Results: `results/2026-12-11/size_sweep.*`.

## F-5  Ledger load is dominated by agent payments

Average payment rate the Ledger would carry (from per-member rates: 2 purchases a day, monthly wages and energy bills,
50 compute payments per agent per day):

| Households | Human profile, no agents (K-0) | Human profile (K-4) | Agent-heavy (K-4) |
|---|---|---|---|
| 0.5 M | 11 tx/s | 40 tx/s | 250 tx/s |
| 10 M | 239 tx/s | 817 tx/s | 5,016 tx/s |
| 100 M | 2,391 tx/s | 8,176 tx/s | 50,162 tx/s |

Peaks are a multiple of the average. At national scale, settling every agent call individually on the Ledger is not
realistic; agent payments need aggregation (for example metered sessions settled periodically through escrow) while
keeping zero fees (OD-2).

## F-6  Cohorts are slightly optimistic; individuals show where shortfalls land (eSE pilot)

The same city run as individual participants on eSE (quanterall/eagent-swarm-engine; each household, firm and AI
agent its own entity, deciding one day behind the Ledger) against the cohort engine, 10,000 households, two regions,
3 months, payment continuity (‰) by month:

| Configuration, profile | Cohorts | Individuals |
|---|---|---|
| K-0, K-4, K-4b human | 982 → 1000 | 965 → 995 |
| K-0 agent-heavy | 991 → 1000 | 984 → 948 |
| K-4 agent-heavy, other region | 962 → 674 | 937 → 620 |
| K-4b agent-heavy, other region | 991 → 610 | 967 → 560 |

Direction and regional pattern agree, so F-2 and F-4 stand. Individuals are consistently lower: a cohort pools all of a
region's firms and hides the single firm that runs short. Cohort results are an upper bound; per-participant
distributions need the individual engine. Runs are identical whatever eSE's partitioning (state digest checked).

## F-7  Under AT-1 the agent ceiling bounds outstanding debt, not losses over time (crisis C-E)

C-E: 10 % of agents compromised for 30 days, draining what they can reach to a rogue provider. Individual
participants on eSE, agent-heavy profile, 2,000 households, ceiling 750 CT per principal:

| Agent model | Worst principal's loss | Principals hit | Total taken |
|---|---|---|---|
| AT-3 prefunded (K-4) | 750 CT, exactly the ceiling | 155 | 112,173 CT |
| AT-1 locked issuance (K-4b) | 2,800 CT, 3.7 × the ceiling | 155 | 321,200 CT |

Under AT-1 the ceiling limits the agent-resource debt outstanding at any moment. The weekly settlement (a standing
order) clears it, and a compromised agent runs it up again, so over a month the loss is a multiple of the ceiling.
Under AT-3 a principal can lose at most what it bridged, and the bridged amount is capped per period.

**Proposed for v0.0.6:** under AT-1, cap the agent-resource debt a principal can incur per period (not only the debt
outstanding). Agent debts are not settled automatically above a threshold without the principal's confirmation, and
anomalies trigger a hold (eSE's safe hold, eagent's approvals).

## F-8  Without fees, the Ledger needs non-fee rate limits (crisis C-E)

The same compromised agents also send 200 tiny payments a day each. Under AT-3 they fail as soon as the wallet is
empty. Under AT-1 each tiny issuance succeeds until the ceiling: the Ledger applied about 78,000 transitions a day
instead of about 20,000, and its slowest day took 9.7 s instead of 0.3 s. Fees are the usual defence against such
floods, and OD-2 forbids them.

**Proposed for v0.0.6:** per-agent and per-principal rate limits and minimum amounts in the Agent Ring, enforced by the
Ledger. They are free of charge (OD-2) and visible to the principal. Combined with F-5, agent micropayments are better
grouped into metered sessions than sent one by one.

## F-9  Under AT-1, automatic settlement lets agent debts crowd out essential bills (crisis matrix)

Under AT-1 the agent spends first and the principal's debt is settled weekly by a standing order, whether or not the
principal's electricity bill is covered. In the region without data centres (F-4), households run out of CT, their
electricity bills become delinquent and they are cut off. Agent-heavy profile, 2,000 households, two regions,
12 months:

| AT-1 settlement | Crisis | Lowest continuity | Lowest essential electricity, other region | Households blocked (max) | Compute served |
|---|---|---|---|---|---|
| automatic | none | 814 | 528 | 314 | 97 % |
| prudent | none | 853 | 1000 | 0 | 91 % |
| automatic | C-C | 477 | 370 | 419 | 92 % |
| prudent | C-C | 489 | 1000 | 0 | 88 % |

Prudent means agent debts are settled only from money not kept for the electricity bill; until then the ceiling
stops the agent. AT-3 protects essentials by construction, because owners top up wallets only from money left after
the bill.

**Proposed for v0.0.6:** a settlement order in the Ledger: essential bills (electricity) before agent debts. Agent
debts are settled only from money not reserved for essential bills; an agent whose principal cannot pay stops at its
ceiling.

## F-10  AI assistants do not reliably put essentials first; the Ledger must (eSE pilot step 3)

50 of 1,627 agent owners in an agent-heavy economy (2,000 households, two regions, K-4, regional data centres at a
10 % premium) had an AI assistant. Once a simulated week, a language model (Qwen3-Coder-Next, local, temperature 0,
through eSE's model gate) decided how much to move into the agent's wallet and which data centre to use. It was given
the household's money, its electricity bill so far and to come, its weekly shopping, the agent's wallet and needs, both
prices, and its region's share of households cut off. The other owners followed the rule: top up to the budget from
money not kept for the bill, cheapest data centre. 750 decisions over 3 months, all answered by the model.

| | AI households | Rule households |
|---|---|---|
| Top-ups beyond what was left after the electricity bill | 151 of 750 decisions (20 %) | never, by construction |
| Top-ups beyond all the household's money (refused by the Ledger) | 63 (8 %), 50 of them on day one when no household had money yet | never |
| Chose the regional data centre (10 % dearer, keeps money in the region) | 444 (59 %) | never |
| Households cut off from electricity | 3 of 50 (6 %) from month 2 | 0 of 1,577 |
| Households' electricity served, month 3 | 940 ‰ | 1000 ‰ |

**The same AI decisions, replayed with the Ledger's essential-first cap** (`essential_first => true`: a top-up is capped
at what the household has left after the electricity it owes and will owe this month): 119 top-ups capped, no AI
household cut off, households' electricity 1000 ‰ in every month. Nothing else changed.

- **AI agents' budgets need a hard rule in the Ledger,** not the agents' prudence. This confirms F-9 from the other side:
  essential bills come first, whoever decides.
- **Told that the regional data centre keeps money in the region,** the AI chose it six times in ten, despite the price.
  Regional procurement (F-4) would find willing buyers. 50 agents are too few to change the regions' outcome.
- **Reproducibility:** every model answer is recorded (`results/2026-12-11/ai_pilot/model.log`). A replay from the
  record reproduced the live run exactly, final state included, in 16 s instead of 25 minutes, without the model.

**Proposed for v0.0.6:** the essential-first cap on every movement of money towards agents (top-ups under AT-3,
settlements under AT-1), enforced by the Ledger.

## F-11  Regional compute removes the regional drain; AI choice of data centre does not follow the economics

600 households, two regions, agent-heavy, K-4, regional data centres at a 10 % premium, essential first on, 3 months;
month 3:

| | All agents national (rule) | All agents regional (rule) | AI-advised owners (see note) |
|---|---|---|---|
| Overall continuity | 859 ‰ | 877 ‰ | 865 ‰ |
| HQ region | 933 ‰ | 882 ‰ | 928 ‰ |
| Other region | 646 ‰ | 867 ‰ | 690 ‰ |

- **Regional compute (R-2) removes most of the regional drain** of F-4: the other region ends at 867 ‰ instead of 646 ‰,
  level with the HQ region.
- **Where the AI chose regional compute** (model answers of the pilot and of this run):

| Household's region | Pilot (750 decisions) | This run (2,455 model answers) |
|---|---|---|
| HQ region (the national data centre is already local) | 70 % | 72 % |
| Other region (where regional compute helps) | 43 % | 45 % |

  The AI pays the premium most where it brings nothing. It follows the word "regional", not the economics.
- **Corrected all-AI run** (300 households, every owner AI-advised, 3,720 decisions, all answered by the model, one-hour
  deadline): the AI chose regional compute in 60 % of decisions. The other region ended month 3 at 789 ‰, between
  all-national (627 ‰) and all-regional (869 ‰) in the same economy: with every owner advised by an AI, about two thirds of
  the regional benefit is captured.
- **Note — the first AI column above is a partial run.** 5,060 of 7,515 weekly decisions (67 %) did not reach the model: about 490
  households ask at once, and the queue (4 calls at a time on the shared model) outlasted the 5-minute deadline, so those
  decisions took the rule (`deadline_passed`, all recorded). The column is therefore about one decision in three by the
  AI. The deadline is now a parameter (`model_deadline_ms`, default 1 hour); a rerun with every decision answered by the
  model is pending.

**Proposed for v0.0.6:** if regional compute (R-2) is chosen, the routing to it should be a rule of the Agent Ring
(regional first), not left to agents' or AI assistants' preferences.

## F-12  C-A and the complete C-D: the crisis reaches production, not essentials or the payment system

The simulator now has an external economy. Every firm has a euro account at the Gate, outside the token rings (nothing
converts): it earns euros by exporting, pays imported inputs in euros, and has an external euro credit line. A firm that
cannot pay for its imported inputs produces less, and its customers can buy only that share. C-A: import prices +50 %
(euro depreciation), export demand −30 %, external credit frozen. C-D: C-A + C-B + C-C + consumption −20 %. 2,000
individual households, two regions, K-4, essential first and prudent settlement on, 2 normal, 6 crisis and 4 recovery
months:

| Scenario | Last normal month | Lowest in crisis | Average after | Imports covered, lowest | Households' electricity | Households blocked |
|---|---|---|---|---|---|---|
| Baseline (external economy, no crisis), human | 995 | 957 | 968 | 100 % | 1000 | 0 |
| C-A, human | 995 | 593 | 984 | 51 % | 1000 | 0 |
| C-A, agent-heavy | 894 | 523 | 854 | 51 % | 1000 | 0 |
| C-D complete, human | 995 | 244 | 961 | 51 % | 1000 | 0 |
| C-D complete, agent-heavy | 894 | 299 | 843 | 51 % | 1000 | 0 |

- **The external collapse reaches the economy through production.** Firms could pay for about half their imported
  inputs (export income × 0.7 against import prices × 1.5, with no external credit), and every firm was blocked at some
  point.
- **It doesn't reach households' electricity or the payment system:** no household was cut off, and payments recovered
  after the crisis (961 ‰ after C-D for the human profile).
- **Caveats:** calibration is illustrative. Import and export shares (20 %, 22 %) and the crisis sizes are assumptions,
  and no prices change inside the rings.

## F-13  With prices and employment, crises spiral; essential credit protects households, nothing in the rings stops the spiral

The economy now has a market (`market => true`). Firms set a price in CT once a month: never below cost (imported
inputs pass through at crisis prices), up to +5 % a month while customers want more than they can supply, otherwise
down 2 % a month towards cost. A firm whose sales fall below 90 % of its wage bill lays off a tenth of its staff, and
re-hires above 105 %. Households want a basket of real goods: the same CT buys less as prices rise. 2,000 households,
K-4, external economy, essential first and prudent settlement on, 12 months (2 normal, 6 crisis, 4 recovery). Figures
are before → lowest → end:

| Run | Continuity (‰) | Prices, highest | Employment (‰) | Real consumption (‰) | Households cut off |
|---|---|---|---|---|---|
| Human, no crisis | 994 → 957 → 984 | 1000 | 991 → 994 | 992 → 993 | 0 |
| Human, C-A | 994 → 609 → 899 | 1401 | 991 → 886 → 996 | 992 → 474 → 817 | 0 |
| Human, C-D | 994 → 251 → 696 | 1401 | 991 → 493 → 587 | 992 → 162 → 553 | 0 |
| Agent-heavy, C-D | 893 → 333 → 834 | 1401 | 899 → 412 → 554 | 984 → 218 → 811 | 351 |
| … + households' essential credit (60 days of electricity) | 893 → 333 → 757 | 1401 | 899 → 412 → 509 | 984 → 217 → 756 | 0 |
| … + no credit cut in the crisis | 893 → 335 → 833 | 1401 | 899 → 412 → 555 | 984 → 219 → 813 | 351 |
| … + both | 893 → 335 → 840 | 1401 | 899 → 412 → 555 | 984 → 218 → 818 | 0 |
| Human, C-D + both | 994 → 289 → 711 | 1401 | 991 → 503 → 648 | 992 → 184 → 571 | 0 |

- **Demand spiral.** In C-D, layoffs cut income, which cuts sales, which cuts more jobs. Employment falls to about half
  and is still under 65 % four months after the crisis; payments recover far less than without the market (696 ‰ against
  961 ‰).
- **Prices stay high after the crisis** (about 1.38 × base) while wages are fixed, so real consumption stays low. The speed
  at which prices fall is a rule chosen for the model (2 % a month), so this part is partly an artefact of it.
- **Unemployment breaks essential protection:** in the agent-heavy C-D, 351 households without wages could not pay their
  electricity. Essential first protects bills from agent spending, not from lost income. **An interest-free essential
  credit line for households**, used by the Ledger only to settle electricity bills, brought that to zero.
- **Keeping firms' credit limits in the crisis changes almost nothing:** firms are short of customers, not of credit.
- **Nothing in the rings stops the spiral.** By design (OD-2) there is no interest rate and no fiscal instrument; a
  counter-cyclical mechanism compatible with OD-2 is an open design question (for example interest-free credit tied to
  keeping employment, or prices returning to cost after a crisis). The depth of the spiral depends on the model's
  layoff and pricing rules: it is a mechanism to study, not a forecast.

**Proposed for v0.0.6:** households' essential credit (interest-free, limited to electricity bills, sized in days of
consumption) as part of the Economic Continuity Framework's protection layer; the counter-cyclical question as OPEN.

## F-14  Producing inside the rings is the decisive lever against an external collapse, and only a partial one in a simultaneous crisis

New parameter `internal_share_pct`: the share of what is consumed that is produced inside the rings. Firms' imported
content is the rest, and their exports are sized to pay for it (1.1 × imports). Only the imported part of a firm's output
depends on imports: output = internal share + imported share × imports it could pay for (`import_output => share`; the
first C-A runs of F-12 and F-13 assumed all output depended on imports, `import_output => full`). Human profile, 2,000
households, K-4, market on, essential first, prudent settlement, households' essential credit (60 days); losses are
average shortfalls over the crisis and recovery months against the last normal month (‰):

| Internal share | C-A continuity loss | C-A real-consumption loss | C-A prices, highest | C-D continuity loss | C-D end continuity | C-D end employment | C-D end real consumption |
|---|---|---|---|---|---|---|---|
| 20 % | 217 | 344 | 1875 | 581 | 620 | 623 | 460 |
| 40 % | 169 | 274 | 1728 | 546 | 652 | 648 | 495 |
| 60 % | 116 | 195 | 1570 | 512 | 693 | 669 | 543 |
| 80 % | 67 | 110 | 1401 | 477 | 729 | 667 | 581 |
| 95 % | 24 | 12 | 1020 | 452 | 761 | 667 | 621 |

- **Against the external collapse (C-A):** from 20 % to 95 % internal production, the continuity loss falls ninefold, the
  loss of real consumption almost disappears (344 → 12), and so does imported inflation (peak prices 1.88 × → 1.02 ×).
  Employment barely moves in C-A at any share.
- **In the simultaneous crisis (C-D)** it helps, but only partly: the continuity loss falls from 581 to 452 and the end level
  rises from 620 to 761 ‰, while employment stays near two thirds. The energy shortage, the credit contraction and the demand
  spiral dominate (F-13).
- **Households' electricity** stayed at 1000 ‰ and no household was cut off in any of these runs.

Reproduce: `ars_policy:run(c_a | c_d, #{internal_share_pct => N})` with the human profile, or `tools/policy_study.sh c_a internal_share_pct`.

## F-15  Which parameters reduce a crisis: firms' credit depth first, then internal production; households' essential credit is indispensable

**Method (new):** `tools/policy_study.sh <crisis>` varies one lever at a time from a baseline and ranks the levers by a crisis
impact score (`ars_policy:impact/1`). The score adds the average shortfalls of continuity, employment and real consumption
over the crisis and recovery months, plus 10 × the shortfall of households' electricity; lower is better. Costs are reported
alongside: write-offs, credit outstanding at the end, bad debt, highest prices. Baseline: agent-heavy, 2,000 households,
K-4, market on, internal production 80 %, households' essential credit 60 days, firm credit 10 days, households' buffer
3 days, prudent settlement. Crisis C-D (complete), 2 + 6 + 4 months. Results: `results/2026-12-12/`.

| Lever, value | Score (baseline 961) | Employment loss (262) | Consumption loss (427) | Households cut off |
|---|---|---|---|---|
| Firm credit 80 days | 620 | 31 | 351 | 0 |
| Firm credit 40 days + internal production 95 % | 780 | 134 | 367 | 0 |
| Firm credit 40 days | 817 | 137 | 387 | 0 |
| Internal production 95 % | 912 | 254 | 403 | 0 |
| Firm credit 20 days | 920 | 189 | 408 | 0 |
| No credit cut in the crisis | 958 | 261 | 426 | 0 |
| Essential credit 30 or 120 days; loss-fund ceiling none or 5 %; essential first off | 961 | 262 | 427 | 0 |
| Households hold 6 / 10 days of shopping | 977 / 988 | 297 / 305 | 435 / 440 | 0 |
| Agents on regional data centres | 998 | 262 | 431 | 0 |
| Internal production 60 % / 40 % | 1056 / 1128 | 292 / 305 | 464 / 497 | 0 |
| Firm credit 5 days | 1129 | 395 | 481 | 0 |
| No essential credit for households | 1631 | 261 | 426 | 393 |

Costs of deep firm credit:

| Run | Score | End employment | Written off over the run | Credit outstanding at the end | Bad debt at the end | Highest prices |
|---|---|---|---|---|---|---|
| C-D, firm credit 10 days | 961 | 679 | 52,563 CT | 0.98 M CT | 0 | 1471 |
| C-D, 40 days | 817 | 810 | 60,482 CT | 1.47 M CT | 0 | 1471 |
| C-D, 80 days | 620 | 926 | 62,182 CT | 2.00 M CT | 0 | 1471 |
| No crisis, 10 days | 205 | 710 | 66,753 CT | 1.08 M CT | 51,977 CT | 1000 |
| No crisis, 80 days | 1 | 959 | 3,609 CT | 2.20 M CT | 0 | 1000 |

- **Firms' interest-free credit depth is the counter-cyclical lever that fits OD-2.** With deep credit, firms keep paying wages
  through the crisis, so household income and sales hold up and the demand spiral of F-13 does not start. At 80 days of their
  wage bill, the employment loss falls from 262 to 31 and the economy ends nearly recovered (continuity 979, employment 926,
  real consumption 977 ‰). It costs no extra inflation in this model and barely more write-offs. The real cost is about double
  the interest-free debt outstanding after the crisis, which this model does not price (debt overhang, repayment discipline:
  governance, OPEN).
- **The agent-heavy economy is short of credit even without a crisis** (S-2): at 10 days it runs at 71 % employment and leaves
  52,000 CT of bad debt; at 80 days it is healthy.
- **Internal production** is the second lever, decisive against an external collapse (F-14).
- **Households' essential credit is indispensable** (393 cut off without it), but its size beyond 30 days does not matter.
- **Households saving more makes the crisis worse** (paradox of thrift).
- **Regional compute is slightly worse in C-D**, because each regional data centre depends on its own producer and the
  energy crisis hits both; in normal times it helps (F-11).
- **No effect in C-D:** the loss-fund ceiling, essential first (prudent settlement already protects the bills), cutting or
  keeping credit limits.
- **Limits:** a one-at-a-time study from one baseline (interactions only partly tested); D0 rules; illustrative calibration.

## F-16  The recommended parametrization: one set protects citizens best in every crisis tested, except energy

Grid studies (`tools/policy_grid.sh`) over the three levers that mattered in F-15: firm credit 20/40/80 days of their
wage bill × internal production 60/80/95 % × households' essential credit 30/60 days, under every crisis type. Baseline as
F-15 (agent-heavy, 2,000 households, K-4, market on, prudent settlement). Score as F-15: lower is better. Results:
`results/2026-12-12/grid_*.jsonl`.

| Crisis | Best combination | Its score | Worst combination's score | End employment (‰) | End real consumption (‰) | Households cut off |
|---|---|---|---|---|---|---|
| C-A external collapse | 80 days, 95 %, 30 days | 21 | 260 | 959 | 992 | 0 |
| C-B credit contraction | 80 days (internal share no effect) | 14 | 222 | 930 | 984 | 0 |
| C-C energy crisis | 80 days (internal share no effect) | **555** | 754 | 942 | 985 | 0 |
| C-D simultaneous | 80 days, 95 %, 30 days | 588 | 1006 | 927 | 979 | 0 |
| C-E agent disruption | 80 days (internal share no effect) | 4 | 130 | 966 | 993 | 0 |

**Recommended parametrization:**

| Parameter | Value | Why |
|---|---|---|
| Firms' interest-free credit depth | 80 days of their wage bill | The best value in every crisis: firms keep paying wages, so the demand spiral never starts |
| Share of consumption produced inside the rings | 95 % (as high as possible) | Decisive against an external collapse and part of the simultaneous one; costs nothing in the others |
| Households' essential credit for electricity | 30 days | Indispensable (F-15); 60 days gave identical results everywhere |
| Settlement | Essential first (prudent) | F-9, F-10 |

- **With this set, no household was cut off from electricity in any crisis,** and employment ended at 93–97 % and real
  consumption at 98–99 % of the pre-crisis level.
- **The energy crisis is the exception.** Even with the best set, real consumption falls by about a third during the crisis
  (consumption loss 325 ‰), because electricity is physically missing and credit cannot replace it. A lever on the energy
  side is needed: the crisis electricity reserve for essential load of E-15 (`reserve_model = essential_crisis_buffer`),
  which the simulator does not have yet.
- **Cost of the set:** about 2 million CT of interest-free debt outstanding at the end of a crisis (against about 1.2
  million at 20 days of credit), with no extra inflation and no more write-offs than with shallower credit. Its governance
  is OPEN.
- **Limits:** one baseline economy, three levers, D0 rules, illustrative calibration. 80 days is the largest value tried,
  so the optimum may lie above it.

## F-17  A crisis electricity reserve covers the energy crisis, but only at a size batteries cannot reach

New lever `energy_reserve_days`: each regional producer keeps a reserve of that many days of its region's normal
electricity demand, full at the start. While generation falls short it fills the gap, households first, then firms; after
the crisis it refills by up to 5 % of a day's demand per day. Energy crisis C-C (generation −40 % for six months), with the
recommended set of F-16 (80 days of firm credit, 95 % internal production, 30 days of essential credit). Agent-heavy, 2,000
households. Results: `results/2026-12-12/energy_reserve_c_c.jsonl`.

| Reserve (days of normal demand) | Score | Real-consumption loss (‰) | Continuity loss (‰) | End employment (‰) | Reserve size | Drawn over the crisis |
|---|---|---|---|---|---|---|
| 0 | 555 | 325 | 213 | 942 | — | — |
| 15 | 480 | 284 | 183 | 940 | 0.39 GWh | all |
| 30 | 396 | 239 | 152 | 947 | 0.78 GWh | all |
| 60 | 240 | 150 | 90 | 970 | 1.56 GWh | all |
| 90 | 141 | 89 | 52 | 970 | 2.34 GWh | 2.18 GWh |

- **The reserve works roughly in proportion to its size.** At 90 days of normal demand the energy crisis falls to about a
  quarter of its impact; at 60 days it halves. Every reserve up to 60 days was used up completely: covering six months at
  −40 % needs about 72 days of the region's normal demand.
- **The size is large:** about 1,100–1,200 kWh per household in this agent-heavy city. By the first-pass sizing of E-15, a
  month of spending held in batteries costs 650–2,500 % of a year's spending, so a battery reserve of this size is not
  feasible. Fuel inventory (about 1 %, environmental criterion not yet applied), hydrogen in salt caverns (6–23 %) or pumped
  hydro (72–356 %) are the candidate classes. **The storage class is part of the choice.**
- **A smaller reserve still helps the first weeks** of an energy crisis, and households' own electricity is protected
  without it (rationing serves them first).

## F-18  Credit beyond 80 days adds little; the energy reserve also halves the simultaneous crisis

With 95 % internal production and 30 days of essential credit. Results: `results/2026-12-12/credit_depth_and_reserve.jsonl`.

| Run | Score | Employment loss (‰) | Real-consumption loss (‰) | Credit outstanding at the end | Highest prices |
|---|---|---|---|---|---|
| C-D, credit 80 days | 588 | 30 | 333 | 2.01 M CT | 1365 |
| C-D, credit 120 days | 565 | 16 | 331 | 2.08 M CT | 1365 |
| C-D, credit 160 days | 555 | 9 | 330 | 2.12 M CT | 1365 |
| C-C, credit 80 / 120 / 160 days | 555 | 17 | 325 | 2.13 M CT | 1337 |
| **C-D, credit 80 days + energy reserve 60 days** | **270** | **0** | 163 | 1.95 M CT | 1182 |

- **The benefit of credit depth is essentially used up at 80 days:** beyond it the simultaneous crisis improves only slightly
  and the energy crisis not at all. Firms do not draw much more, so the debt outstanding hardly grows. 80 days stays the
  recommendation.
- **The crisis electricity reserve also works against the simultaneous crisis:** 60 days of normal demand halves its score,
  removes the employment loss and lowers peak prices from 1.37 × to 1.18 ×.

## F-19  Which goods to produce inside the rings: food first, then health, then transport and fuel

New option `sectors => true`. The household basket is split into sectors, each with its share, the imported content it has
when produced outside the rings, and whether it is essential:

| Sector | Basket share | Imported content | Essential |
|---|---|---|---|
| Food | 25 % | 30 % | yes |
| Housing and utilities | 15 % | 10 % | no |
| Health | 10 % | 60 % | yes |
| Transport and fuel | 10 % | 70 % | no |
| Manufactured goods | 20 % | 80 % | no |
| Local services | 20 % | 5 % | no |

`internal_sectors` names those produced inside the rings (5 % imported content). Local firms belong to sectors in proportion
to the basket; the national firm supplies manufactured goods. The crisis score now also counts the loss of essential goods
(food and health, weighted 3 ×). Agent-heavy, 2,000 households, 80 days of firm credit, 30 days of essential credit; losses
in ‰. Results: `results/2026-12-12/sectors_c_a_c_d.jsonl`.

| Produced inside | C-A score | C-A essential-goods loss | C-A prices, highest | C-D score | C-D essential-goods loss | C-D employment loss |
|---|---|---|---|---|---|---|
| nothing | 496 | 121 | 1373 | 2026 | 399 | 137 |
| food | 102 | 1 | 1228 | 1818 | 335 | 139 |
| food, health | 78 | 0 | 1136 | 1656 | 289 | 133 |
| + housing and utilities | 73 | 0 | 1108 | 1660 | 291 | 133 |
| + local services | 73 | 0 | 1108 | 1660 | 291 | 133 |
| + transport and fuel | 54 | 0 | 1029 | 1698 | 308 | 132 |
| + manufactured goods (all) | 84 | 18 | 1020 | 1679 | 339 | 77 |

- **Food first:** alone, it removes the essential-goods loss of an external collapse (121 → 1) and cuts its score fivefold.
- **Health second:** with food, essential goods are fully protected against an external collapse.
- **Transport and fuel third:** they remove imported inflation (prices stay at 1.03 ×), the best C-A score.
- **Housing and local services change nothing;** they are already almost entirely local.
- **Manufactured goods are a trade-off:** producing them inside halves the C-D employment loss (the national firm is the
  big employer), but here it did slightly worse on essential goods. Not yet explained; to be checked before relying on it.
- **In the simultaneous crisis, essential goods still lose about 29 %** with food and health inside, because the electricity
  shortage hits their producers too; the energy reserve (F-17) is the lever for that.

## F-20  Every citizen's own agent: a new services economy in normal times, and protective in a crisis if its electricity is not essential

New option `owner_agents_pct`: that share of households runs its own eagent on its own computer.
- **Shopping:** the agent shops for its owner (in each sector, the firm with supply and the best price).
- **Producing:** it produces digital services that other owners' agents buy, agent to agent, in AT (10 CT a day each),
  and brings its earnings back to its owner's CT weekly.
- **Electricity:** it adds 2 kWh a day to its owner's electricity and buys no data-centre compute.

Human profile, 1,000 households, sectors with food and health inside, 80 days of firm credit, 30 days of essential credit,
essential first. Results: `results/2026-12-12/owner_agents.jsonl`.

| Households with their own agent | Normal times (6 months): services traded | Goods spending | Electricity | C-D score | C-D employment loss | C-D consumption loss | C-D essential-goods loss |
|---|---|---|---|---|---|---|---|
| 0 % | — | 12.17 M CT | 1.98 GWh | 1698 | 63 | 391 | 317 |
| 25 % | 0.40 M CT | 12.13 M CT | 2.06 GWh | 1753 | 63 | 400 | 329 |
| 50 % | 0.87 M CT | 12.08 M CT | 2.16 GWh | 1833 | 67 | 414 | 346 |
| 75 % | 1.28 M CT | 12.04 M CT | 2.25 GWh | 1927 | 79 | 429 | 364 |
| 100 % | 1.73 M CT | 11.98 M CT | 2.34 GWh | 1988 | 79 | 440 | 377 |
| 50 %, agents' electricity non-essential | | | | 1634 | 59 | 379 | 304 |
| 100 %, agents' electricity non-essential | | | | **1575** | **54** | **369** | **292** |

- **In normal times the agents create a new economy almost for free.** At full adoption they trade 1.73 M CT of services,
  about 14 % of goods spending. Goods spending falls only 1.5 %, and continuity, employment and goods consumption do not
  change. Electricity rises 18 %, the Agent Ring's money in circulation to 79,000 AT, and the Ledger's transactions 11 %.
- **In a crisis, as built at first, more agents make it worse** (score +17 % at full adoption). Their computers count as their
  owners' essential electricity, served first in a shortage, which pushes firms further down the queue.
- **With the agents' electricity non-essential** (`agent_electricity => non_essential`: a separate delivery, served after
  firms), the picture reverses. Full adoption is better in a crisis than no agents at all: 1575 against 1698. The agents'
  computers are the first load cut, which leaves electricity for firms to keep producing.
- **The agents' smart shopping did not help in these crises:** the shortage hits every firm of a sector at once, so there is
  nothing better to switch to.

## F-21  The full recommended set under every crisis: no household cut off, but jobs in the simultaneous crisis stay the weak point

All runs with sectors on (scores include essential goods). "None": 10 days of firm credit, no essential credit, no
essential first, nothing produced inside. "Set": 80 days of firm credit, 30 days of essential credit, essential first, all
sectors except manufactured goods produced inside. "+ reserve": a 60-day energy reserve. "All": manufactured goods inside
too. Results: `results/2026-12-12/full_set.policy.json`.

| Crisis | None | Set | Set + reserve | All + reserve | Households cut off (none → set) | Employment at the end (none → best) |
|---|---|---|---|---|---|---|
| C-A external collapse | 2017 | **54** | 54 | 84 | 352 → 0 | 689 → 930 ‰ |
| C-B credit contraction | 1322 | **141** | 141 | 141 | 613 → 0 | 673 → 853 ‰ |
| C-C energy crisis | 2967 | 1567 | **749** | 749 | 357 → 0 | 681 → 924 ‰ |
| C-D simultaneous | 3336 | 1698 | 920 | **901** | 337 → 0 | 616 → 827 ‰ |
| C-E agent disruption | 1541 | **29** | 29 | 29 | 508 → 0 | 671 → 922 ‰ |

- **The set removes 73 % (C-D) to 98 % (C-E) of the damage,** and no household loses electricity in any crisis (without
  protection, 337–613 households are cut off).
- **The reserve matters only for C-C and C-D,** where it halves what is left. Producing manufactured goods inside matters
  only in C-D, where it raises end employment from 761 to 827 ‰.
- **Correction to S-16:** with sectors modelled, employment at the end of C-D is 76–83 % and of C-B 85 %, not 93–97 %.
  The simultaneous and credit crises remain the weak points for jobs. Firm credit is already saturated (F-18); the next
  levers to test are electricity priority for essential producers and support for the employers that are hit.
- **Cost:** about 1.8–2.7 M CT of interest-free credit still drawn at the end (against 0.9–1.0 M without protection);
  write-offs are lower except in C-B and C-D.

## F-22  Historical check 2000–2026: the model follows austerity crises well, misses the depth of financial crises, and overreacts to energy prices

Ten real crises, fed only their measured shocks from Eurostat, month by month:
- import prices;
- export volumes;
- credit stress (the long-rate spread over Germany);
- public-pay cuts;
- electricity prices;
- the lockdown calendar.

Outcomes are compared, never fed. The model's own drift is divided out with a no-shock run.
Results: `results/2026-12-13/history_check.json`.

| Crisis | Real lowest | Model, today's economy | Path correlation | Model with the rings |
|---|---|---|---|---|
| Dot-com, euro area (no shocks: control) | employment 992 | 1000 | — | 1000 |
| KTB, Bulgaria 2014 (control) | employment 998 | 998 | 0.41 | 998 |
| Debt crisis, Greece: employment / consumption / prices | 798 / 665 / 1084 | 936 / 839 / 1087 | 0.95 / 0.95 | 951 / 930 / 1013 |
| GFC, Bulgaria: employment / consumption | 925 / 845 | 993 / 991 | 0.26 / 0.15 | 994 / 1000 |
| GFC, euro area: employment | 970 | 992 | 0.05 | 991 |
| Bail-in, Cyprus: consumption | 926 | 966 | −0.06 | 954 |
| COVID, Bulgaria: employment / consumption | 982 / 829 | 975 / 930 | | 956 / 942 |
| COVID, euro area: consumption | 877 | 911 | 0.43 | 939 |
| Energy, euro area: consumption / prices | 990 / 1157 | **600 / 1450** | | 909 / 1033 |

- **Model problems the check found and fixed first** (the first attempt is kept in `history_runs_first_attempt.jsonl`):
  - the consumption measure was the share of wants met, not the amount bought;
  - firms laid off only when sales fell below 90 % of their wage bill.

  The fixes are a consumption level and an opt-in hiring rule with the euro area's job elasticity (Okun, 0.4), taken
  from the literature, not fitted to these episodes. A no-shock baseline then removes the hiring rule's own drift.
- **Where the model is credible:**
  - the controls stay flat;
  - Greece's path is followed closely (correlation 0.95) with the right price level, at a third to a half of the real
    depth;
  - COVID employment is close.
- **Where it isn't:**
  - **financial crises (GFC, Cyprus):** too shallow. Their main channels are a domestic bank-credit crunch and
    construction busts, which the model doesn't have;
  - **the energy crisis:** far too deep. Firms in the model can't pay dearer imports; real firms passed costs into
    prices and governments subsidised energy.
- **The rings' counterfactual** is shown only where the check is credible. In Greece, the rings would have held
  consumption at 93 % against 84 % (model) and prices at +1.3 % against +8.7 %.
  - **Explained (13 Dec): the COVID "rings lower employment" is an artifact of the drift adjustment.** In raw levels the
    rings keep more jobs throughout (Bulgaria: lowest 941 against 929; at the deepest month 962–997 against 940–957).
    - The two economies drift differently with no shocks: today's economy falls to about 940 by itself (the hiring rule
      ratchets against its best month), the rings stay at 1000 for seven months, then 985.
    - Dividing hides today's crisis layoffs inside its own drift.
    - So comparisons **between** the two economies use the raw levels (`model_raw`); the adjusted paths are only for
      checking one economy against history.
    - **To fix properly:** a hiring rule that doesn't drift (a reference that isn't the best month so far). The adjusted
      check is then rerun.
- **What to add before relying on depth:**
  - domestic bank credit and construction;
  - price pass-through and energy subsidies;
  - taxes and pensions as fiscal shocks;
  - calibration of the Bulgarian economy.

## F-23  Every bank in the world closed: the rings keep the domestic economy running

With banks closed:
- no euro moves at the Gate;
- in today's economy, deposits are also frozen except 20 % cash, and bank credit pauses;
- the rings keep the Averato Ledger running.

2,000 households, 12 months. Results: `results/2026-12-13/bank_closure.policy.json`.

| Closure | Today's economy: score | Lowest consumption / employment | Rings: score | Lowest consumption / employment |
|---|---|---|---|---|
| 30 days | 1171 | 169 / 893 | 36 | 796 / 977 |
| 90 days | 2179 | 169 / 701 | 137 | 790 / 936 |
| 180 days | 3919 | 169 / 455 | 385 | 766 / 873 |
| 90 days + 6 months of collapsed trade | 3191 | 169 / 701 | 181 | 790 / 936 |
| same, manufactured goods produced inside the rings | | | 68 | 927 / 979 |

- **The rings lose only what crosses the border:** imports.
- **Essential goods stay above 91 % with the rings,** against 17 % without them.
- **Producing manufactured goods inside the rings** cuts what is left by two thirds.
- **Caveat:** these runs use the old hiring rule (jobs fall only when sales fall below the wage bill), so job losses are
  understated in both economies.

## F-24  Historical check, second version: three model fixes bring energy and the 2008 crisis close to history; Greece's jobs now fall too slowly

Fixes, each set from data or a rule fixed in advance:
- export earnings follow export prices (Eurostat export unit values);
- in today's economy, bank credit to firms tightens with credit stress;
- a hiring rule that doesn't drift (a slow moving average of sales, falls under 3 % ignored).

With no shocks, today's economy now stays at 999 ‰ (it fell to about 940 before).
Results: `results/2026-12-13b/history_check.json`.

| Crisis | Real | Second check | First check (F-22) |
|---|---|---|---|
| Energy, euro area: consumption / prices | 990 / 1157 | **884 / 1118** | 600 / 1450 |
| Energy, Bulgaria: consumption | 1000 | 906 | 822 |
| GFC, euro area: consumption | 973 | **980** | 987 |
| GFC, Bulgaria: consumption | 845 | 966 | 991 |
| Greece: consumption / employment | 665 / 798 | 809 / 959 (correlation 0.01) | 839 / 936 (0.95) |
| Cyprus: consumption | 926 | 940 | 966 |
| COVID, Bulgaria / euro area: employment | 982 / 986 | **981 / 991** | 975 / 973 |
| Controls (dot-com, KTB): employment | 992 / 998 | 1000 / 999 | 1000 / 998 |

- **Closer:**
  - the energy crisis, whose prices now nearly match;
  - the euro area in 2008;
  - COVID employment (almost exact);
  - Cyprus.
- **Worse:** Greek employment. Firms that keep staff through small dips shed jobs too slowly for a long, steady decline.
  The labour-hoarding band needs evidence from data before it is tuned.
- **Still missing:** energy subsidies, domestic credit in the euro area as a whole (its spread over Germany stays small),
  taxes and pensions, a construction sector.
- **The rings against today's economy (raw levels, `model_raw`):** in every episode the rings keep more jobs and more
  consumption. Examples:
  - Greece: employment 989 against 959;
  - COVID, Bulgaria: consumption 986 against 925;
  - Cyprus: consumption 1000 against 917.

## F-25  The Investment eAgent's rules protect only where there is no safety net, and modestly

Households invest in their producer's capacity series in CT, returned in kind over ten years. Three behaviours:
- none;
- free: half the balance each month;
- the rules: 20 % of the balance above essential cover, nothing while credit is owed.

Each with 30 or 0 days of essential credit. Results: `results/2026-12-13b/investment_eagent.policy.json`.

| Crisis, essential credit | None | Free | Investment eAgent rules |
|---|---|---|---|
| C-D, 0 days: score / households cut off / essential loss ‰ | 1939 / 537 / 24 | 1970 / 369 / **30** | **1870** / 414 / 18 |
| C-D, 30 days: score / cut off | 1698 / 0 | 1674 / 0 | 1692 / 0 |
| C-B, either: score | 141 | 135 | 142 |

- **With the essential credit line, the rules make no difference,** and neither does free investment. CT invested goes to
  the local producer and comes back as wages and owners' income; the credit line covers anyone short for electricity.
- **Without the safety net:**
  - free investment raises the loss of households' electricity by a quarter (30 against 24 ‰);
  - the rules give the best score and the lowest essential loss (18 ‰).
- **What the simulation can't show yet:** the concentration (I-4), holding (I-7) and Charter (I-10) rules. Their risks
  are about control and honesty, not liquidity, and the model has no investor behaviour for them. So the case for those
  rules rests on the design, not on simulation evidence. Honestly stated.
- **Recommendation stands:** keep the essential credit line; keep I-5 and I-6 as protection for where it is missing or
  used up.

## F-26  Partial adoption in 2027: the rings protect the whole economy from about 60 % adoption; those outside benefit almost as much

A share of households and firms (by a stable draw) is in the rings:
- interest-free credit of 80 days for firms, essential credit of 30 days for households;
- production inside the rings;
- payments that don't depend on banks.

The rest stay in today's economy: 10 days of bank credit, no essential credit, normal imports, deposits frozen in a bank
closure. 2,000 households, 12 months; each crisis starts at the end of February 2027.
Results: `results/2026-12-14/partial_adoption_2027.policy.json`.

| In the rings | External collapse (C-A): score | Simultaneous (C-D): score | 90-day bank closure: score | Bank closure: lowest consumption, in / out of the rings |
|---|---|---|---|---|
| 0 % | 1325 | 2842 | 2131 | — / 166 |
| 20 % | 1038 | 2568 | 1607 | 505 / 386 |
| 40 % | 784 | 2300 | 1285 | 647 / 539 |
| **60 %** | **281** | 1992 | **715** | 902 / 783 |
| 80 % | 116 | 1813 | 378 | 997 / 876 |
| 100 % | 92 | 1757 | 184 | 1057 / — |

- **A threshold around 60 %.** Between 40 % and 60 % adoption, the crisis score falls by almost two thirds in the
  external collapse (784 → 281) and nearly halves in the bank closure (1285 → 715). Below it, the rings help but don't
  hold the economy up.
- **At low adoption, members are held back by everyone else.** At 20 %, members lose almost as much as non-members.
  - In the external collapse their consumption loss is 246 against 257 ‰.
  - In the bank closure it is 218 against 214 ‰: their money works, but most shops and employers are outside the rings,
    with frozen deposits.

  The rings protect through a working economy, not person by person.
- **Those outside benefit almost as much as members** once adoption is high, because they buy from and work for firms
  that keep going.
  - External collapse, 60 %: consumption loss 60 ‰ for both.
  - Bank closure, 60 %: lowest consumption 902 inside, 783 outside, against 166 with no rings at all.
- **The simultaneous crisis improves steadily, without a threshold** (2842 → 1757). It is limited by the energy shortage,
  which adoption can't fix (F-17).
- **The 20 % normal-year score (21 against 57)** shows that even small adoption smooths ordinary months: essential credit
  keeps members' bills paid.
- **Limits:**
  - adoption here is random across sectors and regions;
  - adoption concentrated where it matters (food and health producers and their workers first, or one region at a
    time) may reach the threshold's protection at a lower share;
  - that is the next study.

## F-27  Start with essential producers and their workers: 40 % adoption then protects better than 60 % at random

Adoption chosen in an order instead of at random, until the share is reached:
- **essential first:** firms by sector (food, health, housing and utilities, transport and fuel, services, then the
  national firm), each with all its workers;
- **region first:** region by region, each firm with its workers.

Same economy and settings as F-26. Results: `results/2026-12-14/targeted_adoption_2027.policy.json` (random adoption from
F-26).

| In the rings | C-A: random / essential first / region first | Bank closure 90 days: random / essential first / region first |
|---|---|---|
| 20 % | 1038 / **545** / 1001 | 1607 / 1409 / **1362** |
| 40 % | 784 / **209** / 667 | 1285 / **903** / 1041 |
| 60 % | 281 / **120** / 409 | 715 / **641** / 752 |

- **Essential first is the best order almost everywhere.** At 40 % it protects better against an external collapse than
  60 % at random (209 against 281): producing food and health inside the rings, with the people who make them paid
  through the rings, matters more than the share.
- **Region first** beats random at low shares (one region fully in the rings works as an island), but is worse at 60 % in
  the external collapse: the other region stays fully exposed.
- **For a 2027 roll-out:**
  - start with food and health producers and their workers, then housing, transport and services;
  - about 40 % of the economy chosen this way gives the protection that random adoption reaches only near 60 %.
- **A bug found and fixed during the study:** the first region order took a region's households before its firms, so no
  firm joined at these shares. The published runs use the fixed order.

## F-28  An outage of the Averato Ledger is manageable; offline payments remove its cost

The Ledger itself down for 1–14 days:
- no payment in the rings can be recorded;
- electricity keeps flowing (C8) and meters queue their readings.

With offline payments, payers may pay while the Ledger is down, recorded when it is back, up to a cap.
Results: `results/2026-12-14/ledger_outage.policy.json`.

| Ledger down | No offline payments: score / lowest employment | Offline payments, no cap: score |
|---|---|---|
| 1 day | 0 / 1000 | 0 |
| 3 days | 2 / 1000 | 1 |
| 7 days | ~~34~~ **78** / 956 | 1 |
| 14 days | ~~77~~ **201** / 899 | 1 |

**Corrected 14 Dec** (rings 03acad7): purchases the Ledger refused during the outage had been counted as goods bought,
which hid most of the consumption loss. The 7- and 14-day rows are rerun (`results/2026-12-14/outage_rerun.jsonl`);
the 1- and 3-day rows and the partial-adoption row are not yet rerun and likely understate as well.
| 7 days, 60 % in the rings, no offline | 32 / 990 | — |

- **Up to three days cost little** (to be confirmed by the rerun). Money already in people's hands and firms' credit
  carry the economy.
- **Longer outages cost jobs:** firms can't pay wages, down to 90 % employment for two weeks. Everyone is back by year
  end, and no household loses electricity.
- **Unlimited offline payments remove the damage entirely.** An offline payment mode in the messenger (signed payments
  held and recorded when the Ledger returns) is the protection against the rings' own single point of failure.
- **Not a finding:** a cap of three days of a household's basket did worse than no offline payments. The cap applied to
  firms too, and three days of a household basket is far too little for a payroll. Redone with a cap per kind of
  payer: see F-30.
- **With partial adoption,** those outside pay through their banks; a 7-day outage costs about the same.

## F-29  The recommended set holds on every draw of the economy

Until 13 Dec every result came from one draw of the economy. The swarm's "random" choices (who works where, which
households run agents, who a crisis reaches, which sellers are asked) were fixed hashes of the participants' ids. The
parameter `seed` now changes them (seed 0 gives the earlier draws). F-21's three configurations under the five crises,
on seeds 0–4: 75 runs. Results: `results/2026-12-13/full_set_seeds.policy.json`.

Share of the crisis damage the set removes, against no protection, on each of the 5 draws:

| Crisis | Set | Set + 60-day energy reserve |
|---|---|---|
| C-A external collapse | 97 % on all 5 | 97 % on all 5 |
| C-B credit contraction | 88–94 % | 88–94 % |
| C-C energy crisis | 46–49 % | 74–76 % |
| C-D simultaneous | 48–51 % | 72–75 % |
| C-E | 97–99 % | 97–99 % |

- **No household is cut off in any protected run** (50 of 50); without protection 324–613, depending on the draw.
- **The ranking never changes.** The reserve matters only in the two crises with an energy shock.
- **Jobs in the simultaneous crisis stay the weak point on every draw:** end employment 72–74 % with the set, 76–82 %
  with the reserve.
- **The unprotected damage depends strongly on the draw** (C-E score 795–1541, C-B 949–1369); F-21's draw was at the
  bad end, so its absolute "before" figures overstate a typical case. The share removed barely moves.

Limits: one calibration (D0, illustrative); a seed changes the draws, not the economy's parameters.

## F-30  Offline payments must reach both sides of the circle: households and firms together

F-28 redone with separate offline caps: households in days of their basket, firms in days of their own wage bill
(`offline_cap`, `offline_cap_firm`, `offline_cap_firm_own_days`). Recommended set, 2,000 households. **Corrected
14 Dec** after the fix that stopped refused purchases counting as goods bought (rings 03acad7); results
`results/2026-12-14/outage_rerun.jsonl` (27 runs; the first version's numbers were too low throughout).

| Ledger down | Offline payments | Score | Lowest employment | Consumption in the outage month |
|---|---|---|---|---|
| 7 days | none | 78 | 95.6 % | 87 % |
| 7 days | firms only, 7 days of own payroll | 75 | 100 % | 92 % |
| 7 days | households 3 days + firms 14 days | 64 | 100 % | 91 % |
| 7 days | households 7 days + firms 30 days | 25 | 100 % | 96 % |
| 14 days | none | 201 | 89.9 % | 64 % |
| 14 days | firms only, any cap (even unlimited) | 212–225 | 90.0 % | 69–70 % |
| 14 days | households only, any cap (even unlimited) | 227–229 | 89.9 % | 60 % |
| 14 days | **households 14 days of basket + firms 14 days of own payroll** | **44** | **100 %** | 94 % |
| 14 days | households 30 + firms 30 days of own payroll | 11 | 100 % | 97 % |
| 14 days | everyone, no cap | 1 | 100 % | 99 % |

- **An outage costs more than F-28 first said:** two weeks without offline payments score 201 (not 77), with
  consumption down to 64 % in the outage month.
- **Offline payments work only on both sides of the circle.** Firms need customers paying them to pay wages;
  households need wages to keep buying. Firms alone save the jobs of a short outage but not a long one, and never the
  consumption; households alone make a long one slightly worse (227–229 against 201; why is still open — they spend
  their buffers early and then have nothing).
- **Caps sized to the outage on both sides remove most of it:** 14 days of a household's basket and 14 days of a
  firm's own wage bill take a 14-day outage from 201 to 44 with no job lost; 30 days each to 11.
- **A firm's cap should follow its own payroll**, not one figure for all firms.

**Proposed for v0.0.6:** the messenger's offline mode covers households and firms together, with each payer's cap set
from its own regular flows (a household's basket, a firm's wage bill) for a planned maximum outage of at least 14
days; credit draws are not available offline.

## F-31  Targeted adoption holds on every draw, and is far more predictable than random adoption

F-26 and F-27 (partial adoption in 2027) on draws 1 and 2 as well as the original draw 0. Same economy: recommended
set, human households, today's banks beside the rings. Results: `results/2026-12-13/adoption_seeds.policy.json`.

| Score on draws 0 / 1 / 2 (lower is better) | 40 % adopting | 60 % adopting |
|---|---|---|
| External collapse, random | 784 / 606 / 760 | 281 / 352 / 244 |
| External collapse, essential producers first | **209 / 228 / 218** | **120 / 140 / 141** |
| 90-day bank closure, random | 1285 / 1169 / 1244 | 715 / 875 / 674 |
| 90-day bank closure, essential producers first | **903 / 951 / 943** | **641 / 674 / 674** |

- **F-27 holds on every draw:** in the external collapse, 40 % chosen essential-first protects better than 60 % at
  random (209–228 against 244–352); in the bank closure, essential-first is better or equal at every share.
- **Essential-first is predictable:** its scores move by 20–50 between draws, random adoption's by up to 200. Which
  firms happen to join decides much of a random roll-out's outcome; an essential-first one does not depend on it.
- **The roll-out advice stands:** about 40 % adoption, starting with food and health producers and their workers.
- Rerun after the 14 Dec goods-counting fix (`results/2026-12-14/adoption_rerun.jsonl`): every score within 1 point
  of the table above, so these results did not depend on refused purchases.
- Households cut off at the worst moment: none in the external collapse; about 660–1,070 of 2,000 in the bank closure.
  Measured on draws 0–1 (14 Dec, `results/2026-12-14/cutoff_split.jsonl`): **every one of them is outside the rings**
  (their banks closed); **none inside**, at any share or mode of adoption. The more households join, the fewer are
  exposed: about 1,030–1,070 at 40 %, 660–710 at 60 %.

## F-32  Electricity priority for essential producers and short-time work close the simultaneous crisis's job gap

F-21 and F-29 left one weak point on every draw: in the simultaneous crisis (C-D) employment ends at 72–82 % even with
the full set and the energy reserve. Two protections added to the simulator (rings 43b51e5):
- **`energy_priority`:** when generation falls short, households first (C8), then the named sectors' firms, then the
  others (until now all firms shared what households left equally);
- **`job_retention_pct`:** short-time work inside the rings: when sales fall, a firm keeps that share of the jobs the
  fall alone would cut, and pays them from its interest-free credit (no interest, no fee, OD-2).

On top of the set + 60-day energy reserve, draws 0 / 1 / 2. Results: `results/2026-12-13/job_levers.policy.json`.

| C-D, simultaneous crisis | Score | Employment at the end | Essential goods lost |
|---|---|---|---|
| Set + reserve (F-21's best) | 920 / 915 / 895 | 76–78 % | 15 % |
| + electricity priority (food, health, housing) | 364 / 365 / 351 | 74–75 % | **0** |
| + job retention 80 % | 847 / 822 / 810 | **97 %** | 15 % |
| **+ both** | **279 / 267 / 260** | **97–98 %** | **0** |

- **The two protections do different jobs.** Priority keeps food, health and housing supplied (essential goods lost
  15 % → 0) but saves no jobs; job retention saves the jobs but not the essential goods. Together they remove about
  70 % of what was left of C-D's damage, on every draw. No household is cut off in any run.
- **Which sectors:** food and health are the core; adding housing and utilities helps a little more than transport
  and fuel (C-D, draw 0: 402 → 279 against 290, both with retention).
- **In the energy crisis alone (C-C),** priority takes the score from 749 to 174 (draw 0).
- **In the credit contraction (C-B),** retention of 80 % keeps employment at 100 % on every draw. 50 % raises
  employment too but does not lower the score on every draw (163 against 141 on draw 0), so 80 % is the value to
  recommend, not a range.
- **The cost:** firms' credit outstanding at the end about 10 % higher, write-offs from about 51,000 to 78,000 CT (AVER)
  (draw 0), bad debt about the same. Paid inside the rings, interest-free.

**Proposed for v0.0.6:** (1) in an energy shortage, electricity is rationed households first, then food, health and
housing producers, then other firms; (2) a short-time-work rule: in a declared crisis a firm in the rings keeps 80 % of
the jobs its sales would cut, the wages drawn on its interest-free credit line.

## Fixes tested in simulation (11 Dec 2026)

Each proposed fix was built into the simulator as an option and run against the case that showed the problem.

| Finding | Fix | Option | Without the fix | With the fix |
|---|---|---|---|---|
| F-3 | the loss fund stops receiving issuance at a target share of the CT supply | `loss_fund_cap => {2, 100}` | K-0 human, 20 years: continuity 910 ‰ from year 8; the fund locks 7,550 CT; firms' credit at its 12,000 CT ceiling | 999 ‰ for 20 years; the fund holds 278 CT; firms' credit stable at 6,139 CT |
| F-7 | under AT-1 the ceiling also bounds what a principal's agents incur per period | `at1_period_cap => true` | C-E: worst principal loss 2,800 CT, 3.7 × the 750 CT ceiling; 321,200 CT taken | worst loss 600 CT, within the ceiling; 93,000 CT taken |
| F-8 | free rate limits on agent payments, at admission: a minimum amount, and a maximum count per agent per day | `agent_min_payment => 10000` (0.01 AT), `agent_daily_limit => 20` | C-E flood: 77,700 transitions on the worst day; slowest day 9.0 s | 18,900 transitions, the normal level; slowest day 0.44 s; 930,000 flood payments refused at admission |
| F-9 | agent debts settled only from money not kept for the electricity bill | `agent_settlement => prudent` | households blocked up to 419; essential coverage down to 370 ‰ in the drained region | none blocked; essential coverage 1000 ‰ |

- **F-3 in a crisis:** in the simultaneous crisis (C-D, 12 months) the ceiling never binds. The fund never reaches 2 % or 5 % of the supply, because the crisis's write-offs empty it first. 433,487 CT of debts went bad; the fund covered 46,673 CT, debtors repaid most of the rest once the crisis ended, and 5,780 CT of bad debt remained at the end. The ceiling limits accumulation in good years and costs nothing in a crisis.
- **The rate limits** don't touch normal agents, who make one compute payment a day, well above the minimum.

## Crisis matrix (C-B, C-C, C-D, C-E), individual participants on eSE

2,000 households, two regions, 12 months: two normal months, a six-month crisis, four months of recovery. 26 runs.
Payment continuity (‰): last normal month, lowest during the crisis, average after it.

| Profile | Configuration | None | C-B credit | C-C energy | C-D simultaneous | C-E agents |
|---|---|---|---|---|---|---|
| human | K-0 | 995 / 960 / 969 | 995 / 912 / 952 | 995 / 522 / 989 | 995 / 449 / 960 | — |
| human | K-4 | 995 / 957 / 968 | 995 / 914 / 951 | 995 / 523 / 988 | 995 / 450 / 960 | — |
| human | K-4b | 995 / 957 / 968 | 995 / 914 / 951 | 995 / 524 / 989 | 995 / 451 / 960 | — |
| agent-heavy | K-0 | 949 / 931 / 964 | 949 / 873 / 924 | 949 / 366 / 959 | 949 / 343 / 924 | — |
| agent-heavy | K-4 | 894 / 830 / 869 | 894 / 795 / 847 | 894 / 468 / 860 | 894 / 462 / 844 | 894 / 810 / 853 |
| agent-heavy | K-4b (automatic) | 902 / 819 / 834 | 902 / 781 / 814 | 902 / 477 / 839 | 902 / 466 / 824 | 902 / 789 / 810 |

- **Households' electricity is protected in every crisis** (1000 ‰) where settlement doesn't crowd it out. The
  exception is K-4b with automatic settlement (F-9). Rationing serves households before firms.
- **Energy crises (C-C, C-D) are the most severe:** continuity falls to 340–520 ‰ while generation is down 40 %,
  and almost every firm is blocked at some point. The economy recovers within months of the crisis ending. No
  configuration avoids the fall; the rings keep essentials paid and then recover.
- **Credit contraction (C-B)** costs 40–100 ‰ while it lasts.
- **C-E:** see F-7 and F-8. The Ledger's slowest day under the AT-1 flood took 11 s, against under 1 s otherwise.
- **C-A** (external financial collapse): see F-12.

Results: `results/2026-12-11/crisis_matrix.*`.

## F-33  Short outages: a 1-day outage costs nothing; at 3 days only both sides together protect

Rerun after the 14 December fix (refused purchases no longer counted as bought), the same economy as F-28/F-30,
offline caps in days (households: of their basket; firms: `own` = of their own wage bill). Score: lower is better.

| Outage | No offline | Households 14 d only | Firms own 14 d only | Households 3 d + firms own 14 d | **Both 14 + own 14** | Unlimited |
|---|---|---|---|---|---|---|
| 1 day | 0 | 0 | 0 | 0 | **0** | 0 |
| 3 days | 10 | 14 | 11 | 6 | **1** | 1 |

- **A 1-day outage costs nothing** with or without offline payments: the 3-day buffers of households and firms
  carry it.
- **At 3 days the F-30 pattern already holds:** one side alone does nothing or makes it worse (households only 14 >
  none 10); both sides together (the owner's 14 + own 14 days) match unlimited offline payments (1). Smaller household
  purses (3 days) halve the damage but do not remove it.
- Employment never fell in any short case (lowest 1000 ‰); the loss is consumption only (at most 3 ‰).
- One draw each (D0, deterministic); the 7- and 14-day cases (F-28, F-30) were run on several.

So the purse sizes adopted for offline payments (OFFLINE_PAYMENTS.md v0.2) are right for short outages too; nothing
smaller would do at 3 days.

Results: `results/2026-12-17/outage_short.*`.

## F-34  Offline purses as built: they protect once they are full, cost a little in every other crisis, and need months to fill

Until 17 December the simulator gave an outage's offline payments as a free allowance (a cap, nothing set aside). The
purse as built (`OfflinePurse`) is set aside in advance from the owner's own money and can neither be spent online nor
pay electricity. The simulator now models it so (`offline_purse`): funded from day 1 and topped up at each month's start
from at most half of the owner's balance (`purse_refill_div`), paying the outage's offline payments, never released
otherwise. Households 14 days of their basket, firms 14 days of their own wages, as decided. Without purses every
earlier result is unchanged (the F-30 case still scores 44). Score: lower is better.

**A 14-day Ledger outage:**

| When it strikes | No offline payments | The earlier model (caps) | Purses as built (refill half / a quarter / not after) |
|---|---|---|---|
| Month 2 (purses ~9 % full) | 201 | 44 | 247 / 243 / 219 |
| Month 6 (purses had time to fill) | 247 | 64 | **110** / 173 / **100** |

**Every other crisis, with purses (and without):**

| Crisis | Month 2 | Month 6 |
|---|---|---|
| C-A external collapse | 106 (92) | 81 (78) |
| C-B credit contraction | 26 (7) | 20 (3) |
| C-C energy shortfall | 1792 (1707) | 1608 (1613) |
| C-D all at once | 2003 (1757), lowest employment 846 (891) | 1670 (1624), 840 (887) |
| Bank closure | 219 (184) | 213 (183) |
| No crisis | — | 0 (1) |

- **Full purses halve an outage's damage and keep every job** (110 against 247 with nothing), but less than the earlier
  model promised (64): a purse holds only what its owner could spare.
- **They need months to fill.** At two months they hold a tenth of their target and protect nothing; the money locked
  away even makes it slightly worse. Filling more slowly (a quarter a month) leaves them emptier when it matters.
- **Locked money costs in the crises that are not outages,** most when a crisis strikes while purses are still filling
  (C-D: 1757 → 2003, lowest employment 891 → 846), little once they are full (C-D: 1624 → 1670). In normal times it
  costs nothing.
- **An upper bound:** the simulated owners never take their purse back in a recession, though the real purse lets them
  (3 days' notice). The phone should suggest it when the ring is in STRESS (M-12), and offer the purse's refill only
  from money beyond the household's own buffer.

So: keep 14 + own 14 days as the target, fill purses early and steadily, and let people release them in a crisis that is
not an outage. Results: `results/2026-12-17/purse_*`.

## F-35  C8 never binds in the crises modelled: the other rules already keep every household supplied

With C8 on and off, every crisis (none, C-A…C-D, bank closure) gives identical results, and no household in the rings is
ever cut off, even in C-D with no essential credit line at all. Essential-first billing and the household's own
spending rules already keep electricity paid. C8 stays as decided, insurance for what the simulator does not
reach (a household that truly cannot pay). Results: `results/2026-12-17/c8_*`.

## Open, not yet findings

- K-1 (reserve-backed) was given its reserve, one month of spending, for free. The E-15 sizing shows that acquiring
  the reserve is the hard part, so K-1's results are not a fair comparison yet.
- Investors and capacity series are not yet part of the economy.
- Behaviour is deterministic (D0). Stochastic behaviour (D1) waits for PQCF's public seeded random streams.
