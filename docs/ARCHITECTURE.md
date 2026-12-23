# Averato Payment Rings — architecture, gates, and what production still needs

**Date:** 19 December 2026. **Scope:** the whole system that runs the Payment Rings: the people and agents, the
Averato Messenger, the Averato Ledger and its gateway, the Averato Chain, the meters, the partners' systems, the
simulator, and every place where value, data or authority crosses a boundary (the gates). **Sources:** the code and
deployments as they stand (platform `averato_city_platform`, messenger `averato_payment_messanger`, rings
`averato_payment_rings`), not earlier documents. Section 11 lists what is missing for production.

Status marks: **LIVE** (averato.com, real accounts) · **TEST CITY** (development chain, test money) · **BUILT** (tested,
not deployed) · **PLANNED** · **OPEN** (waits for a decision).

---

## 1. What the system is for

Three rings of money, one family of tokens, each with its own purpose and rules:

| Ring | Token | What it is | How it is created |
|---|---|---|---|
| Consumer Ring | **AVER** (1 AVER = 1 kWh) | People's and firms' money | Only by electricity **delivered and used inside the ecosystem**, matched hour by hour with a ring producer's output; destroyed when the electricity bill is settled |
| Agent Ring | **AVERa** | Agents' money, separate from their owners' | Only by the bridge: a person moves its own AVER to its own agent, 1:1, within a ceiling; brought back the same way |
| Investment Ring | **AVERi** (1 AVERi = 1 MWh) | Investment in named energy projects | Only when euros for a project are confirmed; retired when shares are entered in the book of partners |

**The rules that are not negotiable:** no interest, no speculation, no transaction fees for people, no currency
conversion as money (C-2; the euro exchange is transitional, D-1), electricity first (a household's bill before
anything moved to its agents), and a household is never cut off (C8). Each ring's supply is checked on the chain
after every step: AVER = minted − settled; AVERa = bridged in − brought back.

A **ring** in the governance sense (AR-1, "Averato Developers Ring") is the community of people its creator invites:
its members, its creator and its votes. The three payment rings above are its money.

---

## 2. The big picture

```
  People (phones)           Firms, producers           Agents (eagent, FVLLMP)          Partners
  ───────────────           ────────────────           ───────────────────────          ────────
  Averato Messenger         Messenger / portal         eagent + key process (keyd)      Averato Energy Trading (trader)
   (PWA, wallet keys          (company wallets,          (agent's own keys, signs         TechUpgrade (meter gateway,
    on the phone)              personal_sign)             only what it can read)           simulation tenant)
        │                          │                          │       │                  VClaw (books of partners)
        │ citizen API              │ company API              │ x402  │ market steps            │
        ▼                          ▼                          ▼       ▼                         ▼
 ┌──────────────────────────────────────────────────────────────────────────────────────────────────────┐
 │  Averato Ledger (Erlang/OTP, PostgreSQL)  — accounts, operations, journal, rings register, votes,      │
 │  meter readings, reconciliation, audit log; prepares every transaction, never holds a person's key     │
 └──────────────────────────────────────────────────────────────────────────────────────────────────────┘
        │ gateway token (internal)                                        ▲ signed hourly readings
        ▼                                                                 │ (service.meters)
 ┌──────────────────────────────────────────────┐              TechUpgrade meter gateway  ◄── meters
 │  aver-gateway (Node, aepp-sdk)                │
 │  builds/submits transactions, fast reads,     │   x402 facilitator  /x402/*  (agents' payments)
 │  service keys (registrar, attester, operator, │
 │  fee sponsor), multisig plans                 │
 └──────────────────────────────────────────────┘
        │
        ▼
 ┌──────────────────────────────────────────────┐        ┌───────────────────────────────┐
 │  Averato Chain  (æternity fork, hyperchain)   │ pins → │  Averato Clock (parent chain,  │
 │  validators aver-v1, v2, v3; 3 s blocks;      │        │  private æternity, DGX nodes)  │
 │  end-of-epoch finality voting                 │        └───────────────────────────────┘
 │  contracts: AverToken, EnergyMint, AgentToken,│
 │  MarketEscrow ×2, SessionEscrow, AverEscrow,  │
 │  AveriToken, OfflinePurse, VoteAnchor,        │
 │  MultisigAuth, CompanyAuth                    │
 └──────────────────────────────────────────────┘
```

---

## 3. Components

| Component | Where (repository) | What it does | Status |
|---|---|---|---|
| **Averato Messenger** | `averato_payment_messanger` (Erlang server + React PWA) | The citizen's only payment instrument: wallet keys stay on the phone; reads every transaction it signs and describes it in words; electricity, credit, the three rings, agents, the market, offline purse, voting. Peer-to-peer messaging with post-quantum layer | **LIVE** (signed releases; ledger mode since 17 Dec) |
| **Averato Ledger** (`al`) | platform `averato_ledger` | Accounts and participants, operations prepared for signing, journal and reconciliation against the chain, rings register and voting, meter readings, credit, exchange, offline payments, audit log (hash-chained) | **LIVE** |
| **aver-gateway** | platform `averato_ledger/gateway` (Node, aepp-sdk) | The only component that talks to the chain: builds and submits transactions, fast reads, service keys, multisig plans, the x402 facilitator | **LIVE** |
| **Averato Chain** | `aver-v1..v3` (æternity fork v7.3, hyperchain) | Holds every balance and rule; validators produce 3 s blocks, finality by end-of-epoch voting | **LIVE** (3 validators) |
| **Averato Clock** | `aver-clock-1..3` (private æternity) | The hyperchain's parent: its blocks pin the child chain's epochs | **LIVE** |
| **Key process `averato-pq-keyd`** | platform `averato_pq/keyd` (Rust) | Holds an agent's chain key; signs only a transaction it rebuilds byte for byte (market steps in either ring, bring-back); hybrid post-quantum signatures (Ed25519/P-256 + ML-DSA-65) | **TEST CITY** (with FVLLMP's eagent) |
| **eagent** (FVLLMP) | `fvllmp/eagent` | Agents that sell and buy (x402, MPP, AP2, ACP, UCP), owner approvals in the messenger, membership grants | Partner; **TEST CITY** with us |
| **City portal** | platform `averato_portal` | Company accounts, vending, manufacturer, GeoGame; its citizen relay is no longer the messenger's path | **LIVE** |
| **Investment platform, payments** | platform `investment`, `payments` | Euro orders for projects (AVERi), the payment service provider link | **LIVE** (unused for AVERi) |
| **Feed mirror** | platform `feed-mirror` | Publishes the Ledger's attestations and revocations for agents' witnesses | **LIVE** |
| **Energy demo** | platform `averato_energy` (meter simulator, faucet, dashboard) | Test producer, consumers and households with simulated meters | **TEST CITY** only |
| **arsim** (simulator) | rings `arsim` (Erlang on PQCF, eSE) | Every household, firm, producer and agent as an entity; crises; studies; results for TechUpgrade's tenant | Running; findings F-1…F-35 |
| **TechUpgrade** | their platform | The meter gateway (decided 19 Dec), vending machines, the simulation tenant | Partner |

---

## 4. The chain and its contracts

| Contract | Role | Admin | Status |
|---|---|---|---|
| **AverToken** (AVER) | Balances, transfers, allow-list of holders, per-account limits | admin (multisig), registrar allows accounts, minter = EnergyMint | **LIVE** |
| **EnergyMint** | AVER from matched metered energy; settlement; household flag and C8; interest-free credit lines (essential, firm); the bridge to AVERa; the **operator** (routine registration within a cap) | admin (multisig); operator; attester (meter gateway) | **LIVE: the original version** (no C8, lines, operator, bridge); current version **TEST CITY** |
| **AgentToken** (AVERa) | Agents' balances, limits set by the principal, dormant-agent rule; payments by the agent's signed authorization (x402, JCS) | admin; registrar registers agents; minter = EnergyMint | **TEST CITY** |
| **MarketEscrow** (AVER) / (AVERa) | Deals between contacts: time lock, disputes, no admin; one instance per ring | none | AVER **LIVE**; AVERa **TEST CITY** |
| **SessionEscrow** | Metered compute sessions: one held amount, the agent's signed running total, closed once | none | **TEST CITY** |
| **AverEscrow** | Selling AVER back to producers (D18) | — | **LIVE** |
| **AveriToken** (AVERi) | Investment units, earmarked per project, not transferable | issuer, VClaw retires | **LIVE** (supply 0) |
| **OfflinePurse** | AVER set aside for outages; notes signed offline, redeemed once | none | **LIVE** (no AVER yet) |
| **VoteAnchor** | The Merkle root of a closed vote's ballots | registrar writes | **LIVE** |
| **MultisigAuth** | The admin account: 2 of 3 signer keys | itself | **LIVE** (keys still placeholders; rotation tool ready) |
| **CompanyAuth** | Company accounts signed by the company's own wallet (personal_sign) | — | **LIVE** |

**Keys the platform holds** (in the gateway's key file): registrar, attester, fee sponsor, the operator (test city),
the placeholder admin signers (until D6). **Keys the platform never holds:** people's and companies' wallets, own-key
agents, the admin signers after D6, producers' wallets.

---

## 5. The three rings in operation

**Consumer Ring.** A producer's meter and its consumers' meters sign hourly readings; the meter gateway submits them;
EnergyMint creates AVER for the producer only for the consumption matched with that producer's output in the same
hour, and books the same as the consumer's electricity debt. Settling destroys the debt with the AVER paid (from the
person's own money and, for a household, its essential credit line, in one signed step). A household's overdue debt
restricts new credit and transfers to agents, never its electricity (C8). Firms may hold interest-free credit lines
(companies only). Offline purses carry payments through a Ledger outage.

**Agent Ring.** A person bridges its own AVER into its own agent's AVERa within its ceiling and after its electricity
bill. The agent spends within limits its principal sets, through the market (AVERa escrow), metered sessions, or x402
payments it signs itself; the value comes back by the bridge, signed by the agent (or its principal for a hosted
agent, or after 90 dormant days). First real run with two agents and two phones: 18 December, complete.

**Investment Ring.** Euros for a named project come through the Investment platform; AVERi is issued when payment is
confirmed and retired by VClaw when shares are entered in the book of partners. Only an Investment eAgent may hold it
(OD-9, planned).

---

## 6. The gates

Every place where something crosses a boundary of the system is a gate. They are grouped by what crosses.

### 6.1 Value gates

| Gate | What crosses | How it is controlled | Status |
|---|---|---|---|
| **The Gate** (spec §11) | Every external flow: energy exports and imports, equipment and fuel imports, external services, project capital, electricity paid in euros by residents | One register of external flows (TR-053 GateRecord), no token posting; currency conversion prohibited | **PLANNED** as a Ledger register; the simulator models it |
| **Euro exchange** | Euros → AVER from a producer's sales account (Averato Energy Varna on live) | Transitional (D-1); 5 % discount (C7); the producer's own wallet signs | **LIVE** (code); no producer on live yet |
| **Selling back** | AVER → euros from merchants to producers | AverEscrow, released or refunded | **LIVE** |
| **Project capital** | Euros → AVERi for a named project | Investment platform + payment provider; VClaw retires | **LIVE** (unused) |
| **The bridge** (internal) | AVER ↔ AVERa, 1:1, only between a person and its own agent | Ceiling, electricity first, agent's own signature to bring back | **TEST CITY** |

### 6.2 Data gates

| Gate | What crosses | How it is controlled | Status |
|---|---|---|---|
| **Meter gateway** | Hourly energy readings into AVER | Each meter's key signs `aver-meter-readings/1`; only `service.meters` submits; the attester key countersigns on chain; only matched hours create AVER | Contract and API **LIVE**; TechUpgrade decided 19 Dec; no live meter |
| **Person ↔ meter link** | Who a meter belongs to, and whether they are a household | The regulated trader (Averato Energy Trading, role `service.energy-trader`) registers consumers | **BUILT** (not deployed) |
| **Attestations** | The Ledger's statements about operators and agents' keys | Signed, published to mirrors, revocation feed | **LIVE** |
| **Vote seal** | A closed vote's record | Only the Merkle root on chain; final only after chain finality | **LIVE** |
| **Purse certificate** | An offline purse's balance, for payees offline | Signed by the registrar, dated by chain height | **LIVE** |
| **Simulation results** | Experiments, replays, studies | TechUpgrade's tenant imports the rings repository every 30 minutes | **LIVE** |

### 6.3 Access gates

| Gate | Who | How it is controlled | Status |
|---|---|---|---|
| **Citizen API** | People through the messenger | Sign-in by the person's wallet (challenge, session token); the messenger's allow-list; the Ledger decides whose data it is | **LIVE** |
| **Company and service API** | Companies, business units (`service.<unit>`), VClaw, the trader | JWT with roles from the platform core | **LIVE** |
| **Admin** | The platform owner | The 2-of-3 multisig for rare acts (producers, roles, contracts, keys); the operator key for routine work within its cap | Multisig **LIVE** (placeholders); operator **TEST CITY** |
| **Ring creator** | The person who created a ring | Admits and verifies members; fixed for the ring's life | **LIVE** |
| **x402 facilitator** | Agents paying in AVERa | No token; a payment needs the agent's own signature, checked on chain | **TEST CITY** (local proxy only) |
| **Agent key process** | An agent's chain key | Signs only what it rebuilds; pinned contract addresses | **TEST CITY** |
| **Gateway token** | Only the Ledger | Internal network | **LIVE** |

---

## 7. Governance and keys

- **Admin:** MultisigAuth, 2 of 3. Owner's decision (19 Dec): the owner holds two keys, the recovery key lives on
  dgx-b. Rotation is one signed transaction (`tools/rotate-admin-keys.mjs`, rehearsed); after it, the server cannot
  perform the rare acts.
- **Operator** (D6, option D): routine registration of consumers, households and credit lines up to a cap.
- **Registrar, attester, fee sponsor:** service keys of the gateway (allow-list, meter attestation, network fees).
- **Rings:** each ring has a permanent number (AR-n, ART-n on test chains), a creator fixed for its life, a
  community name; members vote with wallet-signed ballots visible only inside the ring.

---

## 8. Data and privacy

- **On the chain:** balances, debts, credit lines, deals, purses, vote roots. Addresses are pseudonymous, but readable
  by anyone who links an address to a person (open decision).
- **In the Ledger:** participants, names (encrypted in the messenger), operations, journal, ballots (members only),
  audit log. Reconciled with the chain daily.
- **On the phone:** the wallet keys, messages (peer-to-peer).

---

## 9. Environments

| | Live | Test city |
|---|---|---|
| Chain | Averato Chain `aver` (hyperchain, finality voting) | `ae_dev` development node (mines only on a transaction) |
| Admin | multisig (placeholder keys) | key admin |
| AVER | none yet (no meters) | simulated producer, consumers, households; faucet |
| Agent Ring, sessions, AVERa market | not deployed | deployed |
| Ring | AR-1 "Averato Developers Ring" | ART-1 |

---

## 10. Testing and monitoring

Contract tests (chain-tests, 46), gateway tests (15, over HTTP), the Ledger's suite (al_SUITE, 37, against a dev
chain), the key process's vector tests, shared vectors with FVLLMP, the messenger's own suites, and the simulator's
84 tests and studies. Reconciliation of journal and chain daily; `GET /v1/chain` shows finality and the fee sponsor.

---

## 11. What is missing to run the system in production

### 11.1 Blocking: before the first real household is metered

| # | Missing | Who | State |
|---|---|---|---|
| 1 | **The admin keys handed to their holders** (two with the owner, recovery on dgx-b) | owner (three public addresses), platform (rotation) | Tool rehearsed; waiting for the addresses |
| 2 | **The current EnergyMint on live** (C8, credit lines, operator, bridge), replacing the original | platform, signed once by the placeholders, before the rotation | Tool rehearsed on the test city; waiting for the operator's cap |
| 3 | **A meter feed:** TechUpgrade's gateway submitting signed readings; the producer's meter; household meters | TechUpgrade | Asked 19 Dec (#9): meter model, protocol, key option, rehearsal, timeline |
| 4 | **Hardware-protected meter keys:** a meter that signs in hardware, or a gateway with a secure element; today's gateways keep keys in files | TechUpgrade, owner | Raised by TechUpgrade; our preference stated |
| 5 | **Averato Energy Varna on live:** company account with its own wallet, licence, capacity, production meter; registered as producer by the multisig; its euro sales account | owner, producer, platform | Waiting for its details |
| 6 | **Averato Energy Trading's access** (`service.energy-trader`) and its own process for checking a person and their meter (identity, contract, meter) | trader, platform | Role built; token once a contact is named |
| 7 | **The trader role and ring naming in the live Ledger** (role built; ring numbering live) | platform | Deploy with the next live release |
| 8 | **MID-certified meters**, if the law requires them for billing | owner, TechUpgrade | OPEN |

### 11.2 Needed for the Agent Ring on live

| # | Missing | Who |
|---|---|---|
| 9 | AgentToken, the AVERa MarketEscrow and SessionEscrow on live (after 2) | platform |
| 10 | A public, protected address for the x402 facilitator (today a local proxy on this host), with rate limits | platform, owner |
| 11 | Agents' key processes on live with live pins; FVLLMP's production eagent | FVLLMP |
| 12 | Metered sessions for eagent (MPP), once FVLLMP agrees to the proposal | platform, FVLLMP |
| 13 | The messenger's live release with the purse and agent screens | messenger (owner's signature) |

### 11.3 Operations and security

| # | Missing | Why |
|---|---|---|
| 14 | **Validators on separate machines** (today v1–v3 run on one host) and a validator outside Averato's control eventually | One host is a single point of failure; finality stalled twice on 16–17 Dec while one validator was silent |
| 15 | **Alerts:** finality lag, a validator not voting, fee sponsor low, reconciliation differences, gateway errors; Prometheus `/metrics` on the Ledger (promised to TechUpgrade) | Today found by people looking |
| 16 | **Automatic top-up of the fee sponsor**, or the protocol-level zero-fee path (C-3) | It ran dry twice on the test city and looked like other faults |
| 17 | **Service keys in a hardware module** (registrar, attester, operator, fee sponsor), not in a file on the server | A copied file would let someone allow accounts or attest readings |
| 18 | **Backups and restore drills:** scheduled database dumps (today taken by hand before deploys), the chain's data, the key backups | Disaster recovery |
| 19 | **High availability of the Ledger and gateway** (one instance each today) | Offline purses carry an outage, but only partly (F-34) |
| 20 | **An external security audit** of the contracts and the key process, and a penetration test of the public APIs | Nothing has been audited outside the team |
| 21 | **Rate limits and abuse protection** on public endpoints (citizen sign-in, x402) | Public exposure |

### 11.4 Rules, law and economy

| # | Missing | Who |
|---|---|---|
| 22 | **Legal opinion:** AVER's legal nature (the Ledger calls it a non-money token, the rings treat it as money), payment and e-money regulation, the transitional euro exchange against C-2, the investment framework for AVERi, privacy of public balances (GDPR) | owner, lawyers |
| 23 | **The Gate register** (TR-053): one record of every external flow, as the specification requires | platform (planned) |
| 24 | **Credit:** who sets credit-line limits and from what data; the loss fund (in the simulator, not in the Ledger) | owner |
| 25 | **Real identity checks** recorded honestly by ring creators; later, members' proposals and the exclusion safeguards of the governance document | owner, creators |

### 11.5 Product, before or soon after launch

- The ring's id (AR-1) in ballots and the vote seal, **before the first live vote**.
- A business interface with a company login (firm credit lines for companies).
- Crisis states shown to people (M-12), and the suggestion to release purses in a crisis that is not an outage (F-34).
- Investment shares in the wallet (M-8), after the owner's ID-2 and ID-3.

### 11.6 The order we recommend

1 (keys, with 2 first) → 5 and 6 (producer, trader) → 3 and 4 (meters, rehearsed on the test city) → the first metered
hour on live, watched end to end → 9–13 (Agent Ring on live) → 14–21 in parallel, before the system carries real
households' money at scale → 22–25 as the owner decides.

---

## 12. What a complete payment system still needs (beyond §11)

What exists today: transfers, payment requests with QR codes and refunds, rule-based service charges, offline
payments, escrowed deals with disputes, agent payments within limits, bill settlement with interest-free lines,
webhooks, per-account entries, producers' exports, recovery words and encrypted backups.

| # | Missing | Why it matters | State |
|---|---|---|---|
| P-1 | **AVER on live**, and the euro side of the exchange (the payment provider, refunds, reconciliation with the bank) | No money can enter the rings on live | Waits for metering (§11.1) |
| P-2 | **Automatic bill settlement:** a household or firm authorises once, and each cycle's electricity bill is settled from its own AVER (and, for a household, its essential line) | Without it every bill needs a person at the phone; overdue bills restrict households | **TEST CITY** (19 Dec; first settlement 14:40 UTC; phone screens done) |
| P-3 | **Bulk payments and payroll:** two signatures (prepare, fund) for up to 100 payees, paid out all or none (BulkPay) | A firm paying 20 wages signed 20 transfers | **TEST CITY** (19 Dec); recurring payroll (saved once, a monthly run approved by the firm) **TEST CITY** (20 Dec) |
| P-4 | **Statements** for people and firms (monthly, PDF/CSV/JSON, from the journal, with a fingerprint) | Only producers had exports | **TEST CITY** (20 Dec) |
| P-5 | **Receipts and invoices**, and whether AVER sales need fiscal receipts under Bulgarian law | Merchants' bookkeeping | OPEN (legal) |
| P-6 | **Recovery without the recovery words** (trusted contacts, or several signers for firms) | Lost words mean lost money today | PLANNED |
| P-7 | **Fraud monitoring** (unusual patterns, beyond fixed limits) and a process after a mistaken or fraudulent transfer | Transfers are final; only escrowed deals have disputes | **TEST CITY**, first step (20 Dec): flags for review, never blocking; payer reports, receiver returns or declines |
| P-8 | **Customer support:** cases from the Messenger (bg/en by the app's language), answered by a dedicated support eAgent on the DGX model (marked as AI, holds no power over accounts), escalations to the Averato support desk | — | **LIVE** (20 Dec); later a support swarm on eSE (owner) |
| P-9 | **Merchant checkout:** merchant keys, return addresses, the payment page, signed webhooks, the till, the shops' public relay | Payment requests and webhooks existed but were not packaged for merchants | **LIVE** (20 Dec; relay on with the owner's go); first live shop pending |
| P-10 | **A business interface:** company members and roles, 2-of-3 signers (FirmAuth), a person opening its own company from the Messenger | Firms' credit lines are for companies only | **LIVE** (20 Dec); company verification (KYB) rules OPEN (legal) |
| P-11 | **AVER at the vending machines** live | Built and on the test bench | Waits for TechUpgrade (asked on #10, 20 Dec: acceptance cases, edge, live key, first machine) |
| P-12 | **Compliance:** identity checks for every account, AML and sanctions if applicable, the payment licence question (e-money or payment institution, or an exemption), VAT, data protection, terms of service | — | OPEN (legal) |
| P-13 | **A public status page** and a plan for outages longer than offline purses cover | — | **TEST CITY** (20 Dec, test-city.averato.com/status); outage plan docs/OUTAGE_PLAN.md with owner decisions |

**Order:** P-1 → P-2 and P-3 (without them firms and households cannot live in AVER) → P-4, P-5 → P-6, P-7, P-8 →
P-9, P-10, with P-12 alongside.
