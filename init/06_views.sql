CREATE VIEW vw_customer_accounts AS
SELECT c.customer_id,
       c.first_name,
       c.last_name,
       c.email,
       a.account_id,
       a.account_number,
       a.currency,
       a.balance,
       a.status AS account_status
FROM customers c
         JOIN accounts a ON a.customer_id = c.customer_id;

CREATE VIEW vw_recent_transactions AS
SELECT t.transaction_id,
       t.account_id,
       t.amount,
       t.currency,
       t.merchant_category,
       t.merchant_country,
       t.status,
       t.risk_score,
       t.transaction_at
FROM transactions t
WHERE t.transaction_at >= now() - INTERVAL '30 days';

CREATE VIEW vw_flagged_transactions AS
SELECT t.transaction_id,
       t.account_id,
       c.customer_id,
       c.first_name,
       c.last_name,
       t.amount,
       t.currency,
       t.merchant_country,
       t.risk_score,
       t.transaction_at,
       fa.alert_id,
       fa.reason,
       fa.alert_status
FROM transactions t
         JOIN accounts a ON a.account_id = t.account_id
         JOIN customers c ON c.customer_id = a.customer_id
         LEFT JOIN fraud_alerts fa ON fa.transaction_id = t.transaction_id
WHERE t.status = 'FLAGGED';

CREATE VIEW vw_customer_risk_profile AS
SELECT c.customer_id,
       c.first_name,
       c.last_name,
       c.country_code,
       COUNT(t.transaction_id)                      AS total_transactions,
       COALESCE(SUM(t.amount), 0)                   AS total_amount,
       COUNT(*) FILTER (WHERE t.status = 'FLAGGED') AS flagged_transactions,
       COALESCE(ROUND(AVG(t.risk_score), 2), 0)     AS avg_risk_score,
       COALESCE(MAX(t.risk_score), 0)               AS max_risk_score,
       COUNT(DISTINCT fa.alert_id)                  AS total_alerts
FROM customers c
         LEFT JOIN accounts a ON a.customer_id = c.customer_id
         LEFT JOIN transactions t ON t.account_id = a.account_id
         LEFT JOIN fraud_alerts fa ON fa.transaction_id = t.transaction_id
GROUP BY c.customer_id, c.first_name, c.last_name, c.country_code;
