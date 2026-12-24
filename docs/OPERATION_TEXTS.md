# Operation texts and refusal codes, English and Bulgarian

**Date:** 12 December 2026
**For:** Averato Messenger, the Averato Ledger and the Payment Rings specification (v0.0.6, transitions TR-007, TR-028–TR-030,
TR-033–TR-035, TR-040–TR-042, escrow)
**Why:** the messenger shows the person the exact text of every operation they sign. These words are part of the protocol.

## 1. How a text relates to what is signed

- **On the chain,** a company wallet signs `Averato AVER / Transaction: <hash> / Network: aver` (`CompanyAuth.message`): it
  signs the transaction's hash.
- **So the readable text must come from the transaction itself:** the phone decodes the prepared transaction (contract,
  function, arguments), builds the text below from it, and checks that the hash it signs is that transaction's. A text
  supplied by a server could differ from what is signed. This is already done for agents (protocol 2.3 §9: "the agent decodes
  the transaction and checks it first").
- **CLOSED on the phone for contract calls (messenger df02b57, 13 Dec 2026, test city only, live nowhere):**
  - `lib/txcheck.js` unpacks the prepared transaction and decodes its call data against pinned ACIs (AverToken,
    MarketEscrow, AverEscrow, EnergyMint).
  - It builds the words from the contract, function and arguments, and checks that the signature belongs to that
    transaction. For a person's wallet, the CompanyAuth text must name blake2b(tx); for an agent, the sign bytes must be
    networkId ‖ blake2b(tx).
  - A mismatch is refused in `signOp`, before the person is asked.
  - Verified with the whole marketplace flow in real browsers.
  - Measured cost: +41 KB gzipped (426 → 467 KB), including a browser Buffer shim. A re-encoded `cb_` string needs
    æternity's checksum (the first 4 bytes of sha256(sha256(payload))).
  - **Three outcomes (messenger d59d2f5):** the binding is checked first.
    - Bound and readable: the words come from the transaction.
    - Bound but unreadable (a contract whose ACI isn't pinned yet): "the signature belongs to this transaction, and to no
      other", and only the Ledger's text says what it does. The person decides.
    - Not bound: refused.
    Before this fix, an unpinned contract (the coming credit and bridge contracts) would have been refused outright.
  - **Remaining limit:** a text that isn't a chain operation (a sign-in) has nothing to decode. It returns "cannot be
    checked" rather than refusing; that is the only path where the server's words stand alone.
  - The ACIs of the coming credit and bridge contracts must be added to `lib/aci` when they exist.
- **Before that, it was a gap (messenger session, 12 Dec 2026):**
  - a person's payment shows exactly the text it signs, but that text is the hash (`CompanyAuth`), not words;
  - an own-key agent signs `networkId || blake2b(tx)` beside a readable text that the gateway composes;
  - the words on the messenger's own screens come from the app's state (for example the signed purchase statement), not
    from the transaction.

  **Residual risk:** a compromised Ledger or gateway could prepare a different transaction, give its hash to the phone, and
  get a valid signature while the app shows correct-looking words. The only check today comes after signing (the market's
  `dealMatches`).
- **Requirement (for the rings' operations, before amounts are signed):** the phone decodes the prepared transaction,
  rebuilds the words from contract, function and arguments, recomputes the hash (`networkId || blake2b(tx)`, or the
  `CompanyAuth` text for a person's wallet), and refuses to sign unless the words it rebuilt and the hash it signs agree.
  This needs an æternity transaction decoder in the messenger's frontend. **Sized by the messenger session (13 Dec
  2026), with a working prototype on a real test-city transaction:**
  - unpacking is about 31 lines of its own code (base64check + RLP), checked field by field against the SDK;
  - calldata is decoded with `@aeternity/aepp-calldata` and the contract's ACI (about 34 KB gzipped, +8 % of the app);
    the ACIs are bundled, so a compromised compiler can't change the words;
  - `networkId || blake2b(tx)` reproduced the Ledger's sign bytes byte for byte;
  - the work is a `lib/txcheck.js` of about 150 lines in `signOp`, so nothing is signed without passing it, plus shared
    test vectors with the agent side. About a day's work.
  - This isn't a new requirement: the agent protocol already demands it of software agents. Today a person's phone
    checks less than an agent's node.
- **Placeholders** in `{braces}` are filled from the decoded arguments; amounts are shown with up to 6 decimals.
- **Wording rules** (FI-04, OD-2):
  - never "fee", "charge", "penalty" or "late";
  - credit always says "interest-free";
  - lateness is described only as "no new credit until it is settled" (and no moving AVER to agents).

## 2. Texts

### Electricity (Consumer Ring)

**Settle the electricity bill (TR-030)**
- EN: `Pay my electricity bill for {cycle}: {amount} AVER from my money. Settled to {producer}. No interest is charged.`
- BG: `Плащам сметката си за ток за {cycle}: {amount} AVER от моите пари. Разплащане към {producer}. Не се начислява лихва.`

**Settle with a draw from the essential credit line (TR-030 with TR-034)**
- EN: `Pay my electricity bill for {cycle}: {from_balance} AVER from my money and {from_credit} AVER from my essential credit line (interest-free, used only for electricity). I will owe {from_credit} AVER on that line. No interest is charged.`
- BG: `Плащам сметката си за ток за {cycle}: {from_balance} AVER от моите пари и {from_credit} AVER от кредитната ми линия за основни нужди (безлихвена, само за ток). Ще дължа {from_credit} AVER по тази линия. Не се начислява лихва.`

**Standing permission for the essential credit line** (not adopted: owner's decision C4, 13 Dec 2026, is that the household signs each draw; kept for reference)
- EN: `If my money does not cover my electricity bill at the end of a cycle, the Averato Ledger may pay the rest from my essential credit line, up to {limit} AVER (interest-free, used only for electricity). I can withdraw this permission at any time.`
- BG: `Ако парите ми не покриват сметката за ток в края на цикъла, Averato Ledger може да плати остатъка от кредитната ми линия за основни нужди, до {limit} AVER (безлихвена, само за ток). Мога да оттегля това разрешение по всяко време.`

### Credit (Consumer Ring, mutual credit)

**Open a credit line (TR-033), signed by the business**
- EN: `Open an interest-free credit line for {business} up to {limit} AVER. Drawn money is repaid from sales; no interest, no charge.`
- BG: `Откривам безлихвена кредитна линия за {business} до {limit} AVER. Изтеглените пари се връщат от продажбите; без лихва, без такси.`

**Draw (TR-034)**
- EN: `Draw {amount} AVER from my interest-free credit line. I will owe {owed_after} AVER on it, of {limit}.`
- BG: `Тегля {amount} AVER от безлихвената си кредитна линия. Ще дължа {owed_after} AVER от {limit}.`

**Repay (TR-035)**
- EN: `Repay {amount} AVER on my interest-free credit line. I will owe {owed_after} AVER.`
- BG: `Връщам {amount} AVER по безлихвената си кредитна линия. Ще дължа {owed_after} AVER.`

### Payments and escrow

**Payment (TR-007)**
- EN: `Pay {amount} AVER to {payee}{for: purpose}.`
- BG: `Плащам {amount} AVER на {payee}{за: purpose}.`

**Escrow: pay in / release / refund (TR-K06 / TR-K07 / TR-K10)**
- EN: `Put {amount} {ring} into escrow for the deal with {other}. It is released when the deal completes, or returned to me.` · `Release the escrow of the deal with {other}: {amount} {ring} goes to {payee}.` · `Return the escrow of the deal with {other}: {amount} {ring} comes back to {payer}.`
- BG: `Внасям {amount} {ring} в ескроу за сделката с {other}. Освобождава се при завършване на сделката или ми се връща.` · `Освобождавам ескроуто по сделката с {other}: {amount} {ring} отиват при {payee}.` · `Връщам ескроуто по сделката с {other}: {amount} {ring} се връщат при {payer}.`

### Agents (Agent Ring)

**Top up my agent (bridge-in, TR-040)**
- EN: `Move {amount} AVER from my money into the wallet of my agent {agent}, as {amount} AT. My agents' total is limited to {ceiling} AT; my electricity bill comes first.`
- BG: `Прехвърлям {amount} AVER от моите пари в портфейла на агента си {agent}, като {amount} AT. Общата сума за агентите ми е ограничена до {ceiling} AT; сметката ми за ток е с предимство.`

**Bring AT back (bridge-out, TR-042)**
- EN: `Bring {amount} AT back from {holder} as {amount} AVER to {to}.`
- BG: `Връщам {amount} AT от {holder} като {amount} AVER към {to}.`

**Set my agent's limits**
- EN: `Limits for my agent {agent}: at most {per_tx} AT per payment, {per_day} AT per day, {per_period} AT per period.`
- BG: `Ограничения за агента ми {agent}: най-много {per_tx} AT на плащане, {per_day} AT на ден, {per_period} AT на период.`

## 3. Refusal codes

One table for the Ledger (`al_activity`, extending `UNSETTLED_DEBT`) and the messenger. The code is machine-readable;
the words are shown to the person.

| Code | EN | BG |
|---|---|---|
| `BLOCKED_UNSETTLED_DEBT` (C8: for households this is the whole effect; their supply is never stopped) | Your electricity bill for {cycle} is not settled. Until it is, no new credit and no moving AVER to your agents. Settle it to continue. | Сметката ви за ток за {cycle} не е платена. Докато не бъде, няма нов кредит и прехвърляне на AVER към агентите ви. Платете я, за да продължите. |
| `ESSENTIAL_FIRST_CAP` | Your electricity bill comes first: you can move at most {headroom} AVER to your agents now. | Сметката за ток е с предимство: сега можете да прехвърлите най-много {headroom} AVER към агентите си. |
| `CEILING_EXCEEDED` | This would take your agents above your limit of {ceiling} AT. | Това ще надхвърли ограничението ви за агентите от {ceiling} AT. |
| `OVER_PERIOD_CAP` | Your agents have used their limit for this period ({ceiling} AT). | Агентите ви са изчерпали ограничението си за този период ({ceiling} AT). |
| `AGENT_MIN_PAYMENT` | Agent payments must be at least {min} AT. Small payments can be grouped into a session. | Плащанията на агенти трябва да са поне {min} AT. Малките плащания могат да се групират в сесия. |
| `AGENT_DAILY_LIMIT` | Your agent has reached today's number of payments ({limit}). | Агентът ви достигна броя плащания за днес ({limit}). |
| `OVER_LIMIT_PER_TX` / `_PER_DAY` / `_PER_PERIOD` | Above your agent's limit per payment / per day / per period. | Над ограничението на агента ви на плащане / на ден / на период. |
| `CREDIT_LIMIT` | This would take your interest-free credit above {limit} AVER. | Това ще надхвърли безлихвения ви кредит от {limit} AVER. |
| `PROVIDER_DOWN` | This provider is not working right now. Your money has not moved. | Този доставчик не работи в момента. Парите ви не са преместени. |
| `RING_IMPAIRED` | The ring is in a protected state: new issuance is paused; payments continue. | Пръстенът е в защитен режим: новото издаване е спряно; плащанията продължават. |
| `INSUFFICIENT_BALANCE` | You do not have enough {ring} for this. | Нямате достатъчно {ring} за това. |
