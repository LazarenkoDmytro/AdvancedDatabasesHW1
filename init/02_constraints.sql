ALTER TABLE customers
    ADD CONSTRAINT uq_customers_email UNIQUE (email),
    ADD CONSTRAINT chk_customers_country CHECK (country_code ~ '^[A-Z]{2}$');

ALTER TABLE accounts
    ADD CONSTRAINT fk_accounts_customer
        FOREIGN KEY (customer_id) REFERENCES customers (customer_id),
    ADD CONSTRAINT uq_accounts_number UNIQUE (account_number),
    ADD CONSTRAINT chk_accounts_currency CHECK (currency IN ('UAH', 'USD', 'EUR')),
    ADD CONSTRAINT chk_accounts_balance CHECK (balance >= 0),
    ADD CONSTRAINT chk_accounts_status CHECK (status IN ('ACTIVE', 'FROZEN', 'CLOSED'));

ALTER TABLE cards
    ADD CONSTRAINT fk_cards_account
        FOREIGN KEY (account_id) REFERENCES accounts (account_id),
    ADD CONSTRAINT uq_cards_hash UNIQUE (card_number_hash),
    ADD CONSTRAINT chk_cards_type CHECK (card_type IN ('DEBIT', 'CREDIT')),
    ADD CONSTRAINT chk_cards_status CHECK (status IN ('ACTIVE', 'BLOCKED', 'EXPIRED'));

ALTER TABLE transactions
    ADD CONSTRAINT fk_transactions_account
        FOREIGN KEY (account_id) REFERENCES accounts (account_id),
    ADD CONSTRAINT fk_transactions_card
        FOREIGN KEY (card_id) REFERENCES cards (card_id),
    ADD CONSTRAINT chk_transactions_amount CHECK (amount > 0),
    ADD CONSTRAINT chk_transactions_currency CHECK (currency IN ('UAH', 'USD', 'EUR')),
    ADD CONSTRAINT chk_transactions_status
        CHECK (status IN ('PENDING', 'APPROVED', 'DECLINED', 'FLAGGED')),
    ADD CONSTRAINT chk_transactions_risk CHECK (risk_score BETWEEN 0 AND 100);

ALTER TABLE transaction_status_history
    ADD CONSTRAINT fk_history_transaction
        FOREIGN KEY (transaction_id) REFERENCES transactions (transaction_id);

ALTER TABLE fraud_alerts
    ADD CONSTRAINT fk_alerts_transaction
        FOREIGN KEY (transaction_id) REFERENCES transactions (transaction_id),
    ADD CONSTRAINT fk_alerts_rule
        FOREIGN KEY (rule_id) REFERENCES fraud_rules (rule_id),
    ADD CONSTRAINT chk_alerts_status
        CHECK (alert_status IN ('OPEN', 'INVESTIGATING', 'RESOLVED', 'DISMISSED'));

ALTER TABLE audit_log
    ADD CONSTRAINT fk_audit_customer
        FOREIGN KEY (customer_id) REFERENCES customers (customer_id) ON DELETE SET NULL;

CREATE INDEX idx_accounts_customer ON accounts (customer_id);
CREATE INDEX idx_cards_account ON cards (account_id);
CREATE INDEX idx_transactions_account ON transactions (account_id);
CREATE INDEX idx_transactions_at ON transactions (transaction_at);
CREATE INDEX idx_transactions_status ON transactions (status);
CREATE INDEX idx_transactions_risk ON transactions (risk_score);
CREATE INDEX idx_alerts_transaction ON fraud_alerts (transaction_id);