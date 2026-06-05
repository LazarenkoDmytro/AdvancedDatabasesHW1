CREATE FUNCTION is_high_risk_country(p_country_code CHAR(2))
    RETURNS BOOLEAN
    LANGUAGE sql
    STABLE
AS
$$
SELECT EXISTS (SELECT 1
               FROM high_risk_countries
               WHERE country_code = p_country_code);
$$;

CREATE FUNCTION get_customer_age(p_customer_id BIGINT)
    RETURNS INT
    LANGUAGE plpgsql
    STABLE
AS
$$
DECLARE
    v_birth_date DATE;
BEGIN
    SELECT birth_date
    INTO v_birth_date
    FROM customers
    WHERE customer_id = p_customer_id;

    IF v_birth_date IS NULL THEN
        RETURN NULL;
    END IF;

    RETURN EXTRACT(YEAR FROM age(v_birth_date))::INT;
END;
$$;

CREATE FUNCTION mask_card_number(p_card_number TEXT)
    RETURNS TEXT
    LANGUAGE sql
    IMMUTABLE
AS
$$
SELECT repeat('*', GREATEST(length(p_card_number) - 4, 0))
           || right(p_card_number, 4);
$$;

CREATE FUNCTION calculate_customer_daily_volume(p_customer_id BIGINT, p_target_date DATE)
    RETURNS NUMERIC
    LANGUAGE sql
    STABLE
AS
$$
WITH customer_tx AS (SELECT t.amount
                     FROM transactions t
                              JOIN accounts a ON a.account_id = t.account_id
                     WHERE a.customer_id = p_customer_id
                       AND t.transaction_at::DATE = p_target_date)
SELECT COALESCE(SUM(amount), 0)
FROM customer_tx;
$$;

CREATE FUNCTION fn_score(
    p_amount NUMERIC,
    p_currency CHAR(3),
    p_merchant_country CHAR(2),
    p_account_id BIGINT
)
    RETURNS INT
    LANGUAGE plpgsql
    STABLE
AS
$$
DECLARE
    v_customer_id  BIGINT;
    v_daily_volume NUMERIC;
    v_score        INT := 0;
BEGIN
    SELECT customer_id
    INTO v_customer_id
    FROM accounts
    WHERE account_id = p_account_id;

    IF is_high_risk_country(p_merchant_country) THEN
        v_score := v_score + 40;
    END IF;

    IF p_amount >= 10000 THEN
        v_score := v_score + 35;
    ELSIF p_amount >= 5000 THEN
        v_score := v_score + 15;
    END IF;

    v_daily_volume := calculate_customer_daily_volume(v_customer_id, CURRENT_DATE);
    IF v_daily_volume + p_amount > 20000 THEN
        v_score := v_score + 25;
    END IF;

    RETURN LEAST(v_score, 100);
END;
$$;

CREATE FUNCTION calculate_transaction_risk_score(p_transaction_id BIGINT)
    RETURNS INT
    LANGUAGE plpgsql
    STABLE
AS
$$
DECLARE
    v_tx transactions%ROWTYPE;
BEGIN
    SELECT * INTO v_tx FROM transactions WHERE transaction_id = p_transaction_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Transaction % does not exist', p_transaction_id;
    END IF;

    RETURN fn_score(v_tx.amount, v_tx.currency, v_tx.merchant_country, v_tx.account_id);
END;
$$;
