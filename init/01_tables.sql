CREATE TABLE high_risk_countries
(
    country_code CHAR(2) PRIMARY KEY,
    country_name TEXT NOT NULL
);

CREATE TABLE customers
(
    customer_id  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name   TEXT        NOT NULL,
    last_name    TEXT        NOT NULL,
    email        TEXT        NOT NULL,
    birth_date   DATE        NOT NULL,
    country_code CHAR(2)     NOT NULL,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
    is_active    BOOLEAN     NOT NULL DEFAULT TRUE
);

CREATE TABLE accounts
(
    account_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id    BIGINT         NOT NULL,
    account_number TEXT           NOT NULL,
    currency       CHAR(3)        NOT NULL,
    balance        NUMERIC(15, 2) NOT NULL DEFAULT 0,
    status         TEXT           NOT NULL DEFAULT 'ACTIVE',
    opened_at      TIMESTAMPTZ    NOT NULL DEFAULT now()
);

CREATE TABLE cards
(
    card_id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    account_id       BIGINT NOT NULL,
    card_number_hash TEXT   NOT NULL,
    card_type        TEXT   NOT NULL,
    status           TEXT   NOT NULL DEFAULT 'ACTIVE',
    expiration_date  DATE   NOT NULL
);

CREATE TABLE transactions
(
    transaction_id    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    account_id        BIGINT         NOT NULL,
    card_id           BIGINT,
    amount            NUMERIC(15, 2) NOT NULL,
    currency          CHAR(3)        NOT NULL,
    merchant_category TEXT,
    merchant_country  CHAR(2)        NOT NULL,
    status            TEXT           NOT NULL DEFAULT 'PENDING',
    risk_score        INT            NOT NULL DEFAULT 0,
    transaction_at    TIMESTAMPTZ    NOT NULL DEFAULT now(),
    created_at        TIMESTAMPTZ    NOT NULL DEFAULT now()
);

CREATE TABLE transaction_status_history
(
    history_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    transaction_id BIGINT      NOT NULL,
    old_status     TEXT,
    new_status     TEXT        NOT NULL,
    changed_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    changed_by     TEXT        NOT NULL DEFAULT current_user
);

CREATE TABLE fraud_rules
(
    rule_id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    rule_name       TEXT    NOT NULL,
    rule_type       TEXT    NOT NULL,
    threshold_value INT     NOT NULL,
    is_active       BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE fraud_alerts
(
    alert_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    transaction_id BIGINT      NOT NULL,
    rule_id        BIGINT,
    reason         TEXT        NOT NULL,
    risk_score     INT         NOT NULL,
    alert_status   TEXT        NOT NULL DEFAULT 'OPEN',
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE audit_log
(
    audit_id    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id BIGINT,
    table_name  TEXT        NOT NULL,
    operation   TEXT        NOT NULL,
    old_value   JSONB,
    new_value   JSONB,
    changed_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);