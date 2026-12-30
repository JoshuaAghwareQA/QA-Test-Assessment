-- 1. Accounts where stored balance != calculated balance from SUCCESS transactions
WITH calc AS (
    SELECT
        a.account_id,
        a.account_number,
        a.status,
        a.balance AS stored_balance,
        COALESCE(SUM(CASE WHEN t.status = 'SUCCESS' AND t.txn_type = 'CREDIT' THEN t.amount ELSE 0 END), 0)
          - COALESCE(SUM(CASE WHEN t.status = 'SUCCESS' AND t.txn_type = 'DEBIT'  THEN t.amount ELSE 0 END), 0)
          AS calculated_balance
    FROM accounts a
    LEFT JOIN transactions t ON t.account_id = a.account_id
    GROUP BY a.account_id, a.account_number, a.status, a.balance
)
SELECT
    account_id,
    account_number,
    status,
    stored_balance,
    calculated_balance,
    ROUND(stored_balance - calculated_balance, 2) AS diff_stored_minus_calc
FROM calc
WHERE ROUND(stored_balance - calculated_balance, 2) != 0;

-- 2. SUCCESS transfers that do not have exactly one DEBIT and one CREDIT in transactions
SELECT
    tr.transfer_id,
    tr.reference,
    tr.from_account_id,
    tr.to_account_id,
    tr.amount,
    tr.fee,
    COALESCE(d.debit_cnt, 0)  AS success_debits,
    COALESCE(c.credit_cnt, 0) AS success_credits
FROM transfers tr
LEFT JOIN (
    SELECT reference, COUNT(*) AS debit_cnt
    FROM transactions
    WHERE status = 'SUCCESS' AND txn_type = 'DEBIT'
    GROUP BY reference
) d ON d.reference = tr.reference
LEFT JOIN (
    SELECT reference, COUNT(*) AS credit_cnt
    FROM transactions
    WHERE status = 'SUCCESS' AND txn_type = 'CREDIT'
    GROUP BY reference
) c ON c.reference = tr.reference
WHERE tr.status = 'SUCCESS'
  AND (COALESCE(d.debit_cnt, 0) != 1 OR COALESCE(c.credit_cnt, 0) != 1);

-- 3. References debited more than once on the same account
SELECT
    reference,
    account_id,
    COUNT(*) AS debit_count,
    SUM(amount) AS total_debited
FROM transactions
WHERE txn_type = 'DEBIT'
GROUP BY reference, account_id
HAVING COUNT(*) > 1;

-- 4. Transactions whose reference does not exist in transfers (ignore FND- references)
SELECT
    t.txn_id,
    t.reference,
    t.account_id,
    t.txn_type,
    t.amount,
    t.status,
    t.created_at
FROM transactions t
LEFT JOIN transfers tr ON tr.reference = t.reference
WHERE t.reference NOT LIKE 'FND-%'
  AND tr.reference IS NULL;

-- 5. FAILED transfers that still have a SUCCESS debit
SELECT
    tr.transfer_id,
    tr.reference,
    tr.from_account_id,
    tr.amount AS transfer_amount,
    tr.fee,
    t.txn_id,
    t.amount AS debit_amount,
    t.status AS debit_status
FROM transfers tr
JOIN transactions t
  ON t.reference = tr.reference
 AND t.account_id = tr.from_account_id
WHERE tr.status = 'FAILED'
  AND t.txn_type = 'DEBIT'
  AND t.status = 'SUCCESS';

-- 6. Customers who sent more than their daily limit in one day (amount only, excluding fee)
SELECT
    c.customer_id,
    c.full_name,
    c.kyc_tier,
    DATE(tr.created_at) AS txn_date,
    SUM(tr.amount) AS total_sent_amount,
    CASE c.kyc_tier
        WHEN 1 THEN 50000.00
        WHEN 2 THEN 200000.00
        WHEN 3 THEN 5000000.00
    END AS daily_limit,
    ROUND(
        SUM(tr.amount) - CASE c.kyc_tier
            WHEN 1 THEN 50000.00
            WHEN 2 THEN 200000.00
            WHEN 3 THEN 5000000.00
        END,
        2
    ) AS over_limit_by
FROM transfers tr
JOIN accounts a ON a.account_id = tr.from_account_id
JOIN customers c ON c.customer_id = a.customer_id
WHERE tr.status = 'SUCCESS'
GROUP BY c.customer_id, c.full_name, c.kyc_tier, DATE(tr.created_at)
HAVING SUM(tr.amount) > CASE c.kyc_tier
    WHEN 1 THEN 50000.00
    WHEN 2 THEN 200000.00
    WHEN 3 THEN 5000000.00
END;