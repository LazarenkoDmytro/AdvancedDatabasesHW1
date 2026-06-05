CREATE MATERIALIZED VIEW mv_daily_fraud_summary AS
WITH daily AS (SELECT t.transaction_at::DATE AS transaction_date,
                      a.customer_id,
                      t.transaction_id,
                      t.amount,
                      t.status,
                      t.risk_score
               FROM transactions t
                        JOIN accounts a ON a.account_id = t.account_id),
     per_customer AS (SELECT transaction_date,
                             customer_id,
                             SUM(risk_score) AS customer_risk,
                             ROW_NUMBER() OVER (
                                 PARTITION BY transaction_date
                                 ORDER BY SUM(risk_score) DESC
                                 )           AS rn
                      FROM daily
                      GROUP BY transaction_date, customer_id),
     top_customers AS (SELECT transaction_date,
                              array_agg(customer_id ORDER BY customer_risk DESC) AS top_risky_customers
                       FROM per_customer
                       WHERE rn <= 3
                       GROUP BY transaction_date),
     alerts AS (SELECT t.transaction_at::DATE AS transaction_date,
                       COUNT(fa.alert_id)     AS total_fraud_alerts
                FROM fraud_alerts fa
                         JOIN transactions t ON t.transaction_id = fa.transaction_id
                GROUP BY t.transaction_at::DATE)
SELECT d.transaction_date,
       COUNT(*)                                                       AS total_transactions,
       SUM(d.amount)                                                  AS total_amount,
       COUNT(*) FILTER (WHERE d.status = 'FLAGGED')                   AS flagged_transactions,
       COALESCE(SUM(d.amount) FILTER (WHERE d.status = 'FLAGGED'), 0) AS suspicious_amount,
       ROUND(AVG(d.risk_score), 2)                                    AS avg_risk_score,
       tc.top_risky_customers,
       COALESCE(al.total_fraud_alerts, 0)                             AS total_fraud_alerts
FROM daily d
         LEFT JOIN top_customers tc ON tc.transaction_date = d.transaction_date
         LEFT JOIN alerts al ON al.transaction_date = d.transaction_date
GROUP BY d.transaction_date, tc.top_risky_customers, al.total_fraud_alerts;

CREATE UNIQUE INDEX uq_mv_daily_fraud_summary
    ON mv_daily_fraud_summary (transaction_date);
