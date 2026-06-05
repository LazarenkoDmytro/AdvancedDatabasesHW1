SELECT *
FROM vw_customer_accounts
ORDER BY customer_id;

SELECT *
FROM vw_recent_transactions
ORDER BY transaction_at DESC;

SELECT *
FROM vw_flagged_transactions
ORDER BY risk_score DESC;

SELECT *
FROM vw_customer_risk_profile
ORDER BY avg_risk_score DESC;

SELECT *
FROM mv_daily_fraud_summary
ORDER BY transaction_date DESC;

SELECT customer_id,
       get_customer_age(customer_id)                              AS age,
       calculate_customer_daily_volume(customer_id, CURRENT_DATE) AS today_volume
FROM customers
ORDER BY customer_id;

SELECT mask_card_number('1234567812345678') AS masked_card;
SELECT is_high_risk_country('NG') AS ng_is_risky,
       is_high_risk_country('UA') AS ua_is_risky;

INSERT INTO transactions (account_id, card_id, amount, currency, merchant_category, merchant_country)
VALUES (3, 3, 13000.00, 'USD', 'CRYPTO', 'IR')
RETURNING transaction_id, status, risk_score;

SELECT *
FROM fraud_alerts
ORDER BY alert_id DESC
LIMIT 1;

SELECT *
FROM transaction_status_history
ORDER BY changed_at DESC
LIMIT 10;

SELECT audit_id, table_name, operation, changed_at
FROM audit_log
ORDER BY audit_id DESC
LIMIT 15;

-- DELETE FROM customers WHERE customer_id = 1;

CALL freeze_account(2);
SELECT account_id, status
FROM accounts
WHERE account_id = 2;

CALL refresh_fraud_dashboard();

SELECT jobid, schedule, command, active
FROM cron.job;
SELECT jobid, status, return_message, start_time, end_time
FROM cron.job_run_details
ORDER BY start_time DESC
LIMIT 10;
