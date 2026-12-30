# Section 1: Business Logic & Edge Cases — Mobile Wallet Transfer (₦)

## 1. Test Scenarios & Edge Cases (Grouped)

### Amounts & Fees
- **Below minimum (₦99):** Rejected with clear validation error; no debit or ledger entry.
- **Exact minimum (₦100 + ₦25 fee = ₦125):** Succeeds; wallet drops by ₦125, beneficiary receives ₦100.
- **Fee boundary (₦5,000 vs ₦5,001):** ₦5,000 charges ₦25 fee; ₦5,001 charges ₦50 fee (check off-by-one `<=` vs `<`).
- **Exact maximum (₦1,000,000 + ₦50 fee):** Succeeds if KYC tier allows and balance covers principal + fee.
- **Above maximum (₦1,000,001) or fractional decimals (₦100.555):** Rejected or rounded safely per spec without silent truncation.

### Balances & KYC Daily Limits
- **Principal covered, fee not covered (e.g., ₦5,020 balance for ₦5,000 transfer):** Rejected; balance never goes below zero.
- **Exact balance match (₦1,050 for ₦1,000 + ₦50):** Succeeds; balance becomes ₦0.00.
- **Daily limit rollover (Tier 1 ₦50,000):** ₦30,000 + ₦25,000 on the same day fails on the second; resets on next allowed day (verify timezone).
- **Tier limits:** Tier 2 (₦200,000/day) and Tier 3 (₦5,000,000/day) enforced alongside per-transaction cap.

### Beneficiary & Self-Transfer
- **Self-transfer:** Sending to own account/wallet ID is blocked before debit.
- **Unconfirmed / changed beneficiary name:** Blocks transfer or forces re-confirmation after lookup changes.

### PIN & Lockout
- **3rd wrong PIN attempt:** Locks transfers for 24 hours; 4th attempt with correct PIN still fails while locked.
- **Lockout expiry:** After 24 hours, valid PIN succeeds and resets failure counter.

### Network, Timeouts & Duplicates
- **Bank timeout (Pending):** Marked `Pending`; reconciliation resolves to `SUCCESS` (no re-debit) or `FAILED` (refunds once).
- **Duplicate retry (same idempotency key):** Second request returns cached outcome or safe no-op; debited once.
- **Concurrent race condition:** Two near-simultaneous transfers near balance/limit ceiling do not both pass.

## 2. Top 3 Riskiest Scenarios
1. **Duplicate debit / missing idempotency on retry:** Direct financial loss, chargebacks/disputes, and immediate loss of user trust.
2. **Fee/balance race allowing negative wallet balance:** Breaks ledger invariants and creates unrecoverable bad debt.
3. **Broken KYC daily limit or timezone reset:** Exposes the business to AML/regulatory breaches and fraud cash-outs.

## 3. Questions for the Product Owner (Before Testing)
1. **Timezone & cut-off:** Which timezone defines "one day" for KYC limits (WAT/UTC+1 vs UTC), and do `Pending` transfers count immediately?
2. **Fee refunds:** If a `Pending` transfer ends `FAILED`, is the fee (₦25/₦50) refunded along with the principal?
3. **PIN lockout scope:** Does the 24-hour lock affect only transfers or also PIN resets/login, and is there an admin unlock?
4. **Idempotency rules:** How long is an idempotency key valid, and what happens if a retry sends a different payload?
5. **Decimal & rounding policy:** Are fractional Naira values rejected (`400`), rounded, or blocked on the client?
6. **Beneficiary mismatch:** If name lookup changes after confirmation, must the user re-approve before debit?