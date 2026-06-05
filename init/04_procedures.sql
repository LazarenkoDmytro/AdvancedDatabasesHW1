CREATE FUNCTION get_flag_threshold()
    RETURNS INT
    LANGUAGE sql
    STABLE
AS
$$
SELECT COALESCE(
               (SELECT threshold_value
                FROM fraud_rules
                WHERE rule_type = 'RISK_SCORE'
                  AND is_active
                ORDER BY threshold_value
                LIMIT 1),
               70
       );
$$;

CREATE PROCEDURE create_fraud_alert(
    p_transaction_id BIGINT,
    p_reason TEXT,
    p_risk_score INT
)
    LANGUAGE plpgsql
AS
$$
DECLARE
    v_rule_id BIGINT;
BEGIN
    SELECT rule_id
    INTO v_rule_id
    FROM fraud_rules
    WHERE rule_type = 'RISK_SCORE'
      AND is_active
    ORDER BY threshold_value
    LIMIT 1;

    INSERT INTO fraud_alerts (transaction_id, rule_id, reason, risk_score)
    VALUES (p_transaction_id, v_rule_id, p_reason, p_risk_score);
END;
$$;

CREATE PROCEDURE freeze_account(p_account_id BIGINT)
    LANGUAGE plpgsql
AS
$$
BEGIN
    UPDATE accounts
    SET status = 'FROZEN'
    WHERE account_id = p_account_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Account % does not exist', p_account_id;
    END IF;
END;
$$;

CREATE PROCEDURE process_transaction(p_transaction_id BIGINT)
    LANGUAGE plpgsql
AS
$$
DECLARE
    v_score     INT;
    v_threshold INT := get_flag_threshold();
BEGIN
    v_score := calculate_transaction_risk_score(p_transaction_id);

    UPDATE transactions
    SET risk_score = v_score
    WHERE transaction_id = p_transaction_id;

    IF v_score >= v_threshold THEN
        UPDATE transactions
        SET status = 'FLAGGED'
        WHERE transaction_id = p_transaction_id
          AND status <> 'FLAGGED';

        CALL create_fraud_alert(
                p_transaction_id,
                format('Risk score %s reached threshold %s', v_score, v_threshold),
                v_score
             );
    ELSE
        UPDATE transactions
        SET status = 'APPROVED'
        WHERE transaction_id = p_transaction_id
          AND status = 'PENDING';
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'process_transaction failed for %: %', p_transaction_id, SQLERRM;
        RAISE;
END;
$$;

CREATE PROCEDURE approve_pending_transactions()
    LANGUAGE plpgsql
AS
$$
DECLARE
    v_threshold INT := get_flag_threshold();
    v_count     INT;
BEGIN
    UPDATE transactions
    SET status = 'APPROVED'
    WHERE status = 'PENDING'
      AND risk_score < v_threshold;

    GET DIAGNOSTICS v_count = ROW_COUNT;
    RAISE NOTICE 'Approved % pending transactions', v_count;
END;
$$;

CREATE PROCEDURE refresh_fraud_dashboard()
    LANGUAGE plpgsql
AS
$$
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY mv_daily_fraud_summary;
END;
$$;
