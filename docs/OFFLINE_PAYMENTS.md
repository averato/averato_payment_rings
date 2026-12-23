# Offline payments: paying while the Ledger is down (F-28, F-30), v0.2

**Date:** 16 December 2026. **Status:** v0.2 — the owner approved the purse (16 Dec: setting AVER aside is acceptable;
14 days and a 3-day release notice); the messenger session's corrections adopted (§6). Being built.

## 1. Why

The Ledger (or the chain behind it) is the rings' single point of failure. The simulator (F-28, F-30, corrected
14 December) shows what an outage costs and what protects against it:

| 14-day outage | Score (lower is better) | Lowest employment |
|---|---|---|
| No offline payments | 201 | 89.9 % |
| Offline payments for firms only, or households only | 212–229 | ~90 % |
| **Households 14 days of their basket + firms 14 days of their own payroll** | **44** | **100 %** |
| Households and firms, 30 days each | 11 | 100 % |

So offline payments help **only when households and firms both have them**, each capped from its own regular
spending. One side alone does nothing or makes it worse.

## 2. The idea: an offline purse and signed payments

1. **Set aside (online).** A person or firm moves an amount of its own AVER into its **offline purse**, held by a
   contract (`OfflinePurse`, no admin). The money stays the owner's; it is only set aside, and earns nothing (OD-2).
   Suggested size: a household 14 days of its basket, a firm 14 days of its own wage bill (F-30); the phone proposes
   the amount from the person's or firm's own recent spending, the owner decides.
2. **Pay (offline).** The payer's phone signs a **payment note** for the payee with its own wallet and hands it over
   directly, peer to peer (the messenger needs no server for this):
   `AVER offline|<purse>|<payer ak_>|<payee ak_>|<amount µAVER>|<seq>|<issued_at>|<network_id>`.
   `seq` counts up per payer; the payer's phone keeps the running total and refuses a note beyond its purse.
3. **Redeem (online again).** When the Ledger is back, the payee (or anyone holding the note) submits it; the purse
   checks the payer's signature, that this `seq` was never redeemed, and that the purse covers it, and pays the payee
   at once. Each note pays once.
4. **Release (online).** The owner can take the purse back to its ordinary balance after a **notice period** (e.g.
   3 days), so notes already handed over can still be redeemed.

## 3. The risk, and who carries it

- **The payer cannot lose more than its purse,** and the payee is never charged a fee or interest.
- **A dishonest payer** (a modified phone signing notes beyond its purse, the same `seq` twice) can make some notes
  fail: notes are paid in the order they are redeemed until the purse is empty. The payee's exposure is bounded by
  the payer's purse; payees should redeem as soon as the Ledger is back. The phone can show the payee the payer's
  purse size as last certified by the Ledger (a signed purse statement the payer shows), not what is left of it.
- **Lost phone:** notes already handed over are still redeemable; the owner releases the rest after the notice period.
- **Nothing changes C8:** electricity keeps flowing during an outage anyway; the purse is for wages, shops and services.

## 4. What would be built

| Part | Who | What |
|---|---|---|
| `OfflinePurse` (Sophia) | platform | `fund` (own AVER in), `redeem(note, signature)` by anyone (verifies the payer's wallet signature — personal_sign for people and companies, as `CompanyAuth` does — and the `seq`), `release_request` / `release` after the notice period; no admin, no fee |
| Ledger API | platform | `POST /v1/offline/purse` (fund / release, the owner's signed transaction), `GET /v1/offline/purse` (size, notes redeemed, release pending), `POST /v1/offline/redeem` (the payee, with the note), a signed purse statement |
| Phone | messenger | the purse screen (set aside, release, the suggested amount), paying offline (note handed over in the chat or by QR), the payer's own running total, the payee's queue of notes to redeem and their results |
| Simulator | rings | already modelled as `offline_cap` / `offline_cap_firm_own_days` (F-30); a purse funded in advance matches it |

## 5. Questions

**For the messenger session:** can a note be handed over peer to peer while the Ledger and the gateway are
unreachable (only the two phones)? Where does the payer's phone keep `seq` and the running total so a reinstall
cannot reuse them? Should the payee see the payer's certified purse size before accepting?

**For the owner:** is setting money aside acceptable (it is still the owner's, but not spendable online until
released)? The default sizes (14 days of basket, 14 days of payroll), the notice period (3 days), and whether firms'
wages may be paid from a purse offline.

## 6. v0.2: decisions and corrections (16 December 2026)

**Owner:** setting AVER aside in a purse is acceptable; defaults 14 days (a household's basket, a firm's own wage bill)
and a 3-day release notice.

**Adopted from the messenger session:**
- **The hand-over is a QR code.** Phone-to-phone links need a server to introduce the two phones, so in an outage with
  no network at all they cannot find each other; a code needs nothing (the messenger already composes and scans
  payment codes). A direct link is a convenience when there is a network but no Ledger.
- **The note names the device.** Every device of an account has the same wallet key (the recovery words), so two
  honest phones of one person would collide on `seq`. The note carries a device id (random per install) and the
  purse tracks `seq` per (payer, device); notes redeem in any order. A freshly recovered or reinstalled phone refuses
  to pay offline until it has been online once (the phone's rule).
- **`issued_at` is for people only.** An offline phone's clock is whatever its owner says; the purse never relies on it.
- **The payee sees a dated certificate, not a number:** a statement signed by the platform's registrar key — "this
  purse held X as of <time>" — carried by the payer's phone, so the payee judges the figure and how stale it is.
- **The screen says it plainly:** a note pays only if the purse still covers it when the payee gets online; accepting
  a note is not being paid.

**The note, final:** `AVER offline|<purse>|<payer ak_>|<device>|<seq>|<payee ak_>|<amount µAVER>|<issued_at>|<network_id>`,
signed with the payer's own wallet (personal_sign, as everything a person or company signs). The purse knows which
wallet: its owner names it when opening the purse, in the owner's own signed transaction.

## 7. Built and proved (17 December 2026)

On the test city, from a phone, on the contract: a purse opened and funded as the owner's own signed operations; a
note signed with the payer's wallet, handed over as a code or as text, redeemed once (the payee's screen: "Paid · 1 AVER
· … This note cannot be used again"); the same note refused the second time. On live the contract and API are deployed
(16 Dec), but no purse can be funded until metered AVER exists there.

**Rules for every client** (each was a real fault found on the way):
- **Amounts are whole µAVER** (1 AVER = 1 000 000), in decimal, in the signed text and in every call alike.
- **`issued_at` is whole milliseconds since 1970**, in decimal (e.g. `1765930338949`), never a date string: the
  contract builds the text with the integer, so a note signed with anything else can never redeem. Refuse to sign it.
- **`seq` from 1 per (owner, device); `device` 1–64 characters, without `|`.**
- **The purse's address in a note is its `ak_` form** (`purse_account` in the purse answer, also in the certificate).
- **Open, fund, release-request and release answer 202 `awaiting_signature`:** nothing has happened until the wallet
  signs the returned text and the operation completes. A 202 is not a success.
- **Refusals:** 400 `bad_note` (the payer's app made the note wrong: asking for the same note again cannot help);
  422 `BAD_SIGNATURE`, `ALREADY_REDEEMED`, `PURSE_SHORT`, `NO_PURSE` (the chain's own answers).
