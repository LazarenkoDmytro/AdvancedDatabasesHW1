INSERT INTO high_risk_countries (country_code, country_name)
VALUES ('NG', 'Nigeria'),
       ('RU', 'Russia'),
       ('IR', 'Iran'),
       ('KP', 'North Korea'),
       ('VE', 'Venezuela');

INSERT INTO fraud_rules (rule_name, rule_type, threshold_value, is_active)
VALUES ('High risk score', 'RISK_SCORE', 70, TRUE),
       ('Large single amount', 'AMOUNT', 10000, TRUE),
       ('High daily volume', 'DAILY_VOLUME', 20000, TRUE),
       ('High risk country', 'COUNTRY', 1, TRUE);

INSERT INTO customers (first_name, last_name, email, birth_date, country_code)
VALUES ('Olha', 'Koval', 'olha.koval@example.com', '1990-04-12', 'UA'),
       ('Ivan', 'Petrenko', 'ivan.petrenko@example.com', '1985-11-03', 'UA'),
       ('John', 'Smith', 'john.smith@example.com', '1978-07-22', 'US'),
       ('Maria', 'Garcia', 'maria.garcia@example.com', '1995-01-30', 'ES'),
       ('Tunde', 'Bello', 'tunde.bello@example.com', '1982-09-09', 'NG');

INSERT INTO accounts (customer_id, account_number, currency, balance)
VALUES (1, 'UA000000000001', 'UAH', 50000.00),
       (2, 'UA000000000002', 'UAH', 30000.00),
       (3, 'US000000000003', 'USD', 40000.00),
       (4, 'ES000000000004', 'EUR', 25000.00),
       (5, 'US000000000005', 'USD', 60000.00);

INSERT INTO cards (account_id, card_number_hash, card_type, expiration_date)
VALUES (1, 'hash_card_0001', 'DEBIT', '2028-05-31'),
       (2, 'hash_card_0002', 'CREDIT', '2027-12-31'),
       (3, 'hash_card_0003', 'DEBIT', '2029-03-31'),
       (4, 'hash_card_0004', 'CREDIT', '2026-10-31'),
       (5, 'hash_card_0005', 'DEBIT', '2028-08-31');

INSERT INTO transactions (account_id, card_id, amount, currency, merchant_category, merchant_country)
VALUES (1, 1, 250.00, 'UAH', 'GROCERY', 'UA'),
       (1, 1, 8000.00, 'UAH', 'ELECTRONICS', 'UA'),
       (3, 3, 12000.00, 'USD', 'TRAVEL', 'US'),
       (5, 5, 15000.00, 'USD', 'JEWELRY', 'NG'),
       (2, 2, 11000.00, 'UAH', 'CRYPTO', 'RU'),
       (4, 4, 300.00, 'EUR', 'RESTAURANT', 'ES'),
       (1, 1, 9000.00, 'UAH', 'TRANSFER', 'UA'),
       (1, 1, 6000.00, 'UAH', 'TRANSFER', 'UA');

CALL approve_pending_transactions();

REFRESH MATERIALIZED VIEW mv_daily_fraud_summary;
