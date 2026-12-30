# Section 8: Database Validation — Findings Note

## Findings (One Sentence Per Problem)
- **Balance mismatch (accounts 1002 & 1003):** Accounts `1002` and `1003` show mismatches between stored balances and calculated ledger balances, so I would run a full ledger reconciliation and enforce atomic balance updates inside database transactions.
- **Duplicate debit (`TRF-0004`):** Reference `TRF-0004` was debited twice on account `1002` (totaling `4050`), so I would refund the duplicate charge and add idempotency keys plus a unique constraint on debit references.
- **Orphan transaction (`TRF-0099`):** Transaction `15` (`TRF-0099`, `DEBIT` of `1000` on account `1003`) has no matching transfer record, so I would investigate whether it came from a partial write or external settlement and quarantine/reconcile it.
- **FAILED transfer with SUCCESS debit (`TRF-0005`):** Transfer `5` (`TRF-0005`) is marked `FAILED` yet still recorded a `SUCCESS` debit of `8050` (`txn_id 12`) on account `1001`, so I would issue a reversal/refund and wrap transfer status changes and debit postings in a single atomic rollback.
- **Daily KYC limit breach (Tunde Bello):** Customer `102` (Tier 1, `50000.0` daily limit) sent `60000` on `2026-10-07` (`10000.0` over limit), so I would enforce server-side daily limit checks before debiting and flag the account for compliance review.