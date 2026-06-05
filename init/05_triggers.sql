CREATE FUNCTION trg_transaction_score()
    RETURNS TRIGGER
    LANGUAGE plpgsql
AS
$$
BEGIN
    NEW.risk_score := fn_score(NEW.amount, NEW.currency, NEW.merchant_country, NEW.account_id);

    IF NEW.risk_score >= get_flag_threshold() THEN
        NEW.status := 'FLAGGED';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER transactions_score
    BEFORE INSERT
    ON transactions
    FOR EACH ROW
EXECUTE FUNCTION trg_transaction_score();

CREATE FUNCTION trg_transaction_alert()
    RETURNS TRIGGER
    LANGUAGE plpgsql
AS
$$
BEGIN
    IF NEW.status = 'FLAGGED' THEN
        CALL create_fraud_alert(
                NEW.transaction_id,
                format('Automatic flag, risk score %s', NEW.risk_score),
                NEW.risk_score
             );
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER transactions_alert
    AFTER INSERT
    ON transactions
    FOR EACH ROW
EXECUTE FUNCTION trg_transaction_alert();

CREATE FUNCTION trg_status_history()
    RETURNS TRIGGER
    LANGUAGE plpgsql
AS
$$
BEGIN
    IF NEW.status IS DISTINCT FROM OLD.status THEN
        INSERT INTO transaction_status_history (transaction_id, old_status, new_status)
        VALUES (NEW.transaction_id, OLD.status, NEW.status);
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER transactions_status_history
    AFTER UPDATE OF status
    ON transactions
    FOR EACH ROW
EXECUTE FUNCTION trg_status_history();

CREATE FUNCTION trg_balance_on_approve()
    RETURNS TRIGGER
    LANGUAGE plpgsql
AS
$$
BEGIN
    IF NEW.status = 'APPROVED' AND OLD.status IS DISTINCT FROM 'APPROVED' THEN
        UPDATE accounts
        SET balance = balance - NEW.amount
        WHERE account_id = NEW.account_id;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER transactions_balance
    AFTER UPDATE OF status
    ON transactions
    FOR EACH ROW
EXECUTE FUNCTION trg_balance_on_approve();

CREATE FUNCTION trg_audit()
    RETURNS TRIGGER
    LANGUAGE plpgsql
AS
$$
DECLARE
    v_old         JSONB;
    v_new         JSONB;
    v_customer_id BIGINT;
BEGIN
    IF TG_OP <> 'INSERT' THEN
        v_old := to_jsonb(OLD);
    END IF;
    IF TG_OP <> 'DELETE' THEN
        v_new := to_jsonb(NEW);
    END IF;

    v_customer_id := CASE TG_TABLE_NAME
                         WHEN 'customers' THEN COALESCE((v_new ->> 'customer_id')::BIGINT,
                                                        (v_old ->> 'customer_id')::BIGINT)
                         WHEN 'accounts' THEN COALESCE((v_new ->> 'customer_id')::BIGINT,
                                                       (v_old ->> 'customer_id')::BIGINT)
                         WHEN 'transactions' THEN (SELECT customer_id
                                                   FROM accounts
                                                   WHERE account_id = COALESCE((v_new ->> 'account_id')::BIGINT,
                                                                               (v_old ->> 'account_id')::BIGINT))
        END;

    INSERT INTO audit_log (customer_id, table_name, operation, old_value, new_value)
    VALUES (v_customer_id, TG_TABLE_NAME, TG_OP, v_old, v_new);

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER customers_audit
    AFTER INSERT OR UPDATE OR DELETE
    ON customers
    FOR EACH ROW
EXECUTE FUNCTION trg_audit();

CREATE TRIGGER accounts_audit
    AFTER INSERT OR UPDATE OR DELETE
    ON accounts
    FOR EACH ROW
EXECUTE FUNCTION trg_audit();

CREATE TRIGGER transactions_audit
    AFTER INSERT OR UPDATE OR DELETE
    ON transactions
    FOR EACH ROW
EXECUTE FUNCTION trg_audit();

CREATE FUNCTION trg_protect_customer_delete()
    RETURNS TRIGGER
    LANGUAGE plpgsql
AS
$$
BEGIN
    IF EXISTS (SELECT 1
               FROM accounts
               WHERE customer_id = OLD.customer_id
                 AND status = 'ACTIVE') THEN
        RAISE EXCEPTION 'Cannot delete customer % with active accounts', OLD.customer_id;
    END IF;

    RETURN OLD;
END;
$$;

CREATE TRIGGER customers_protect_delete
    BEFORE DELETE
    ON customers
    FOR EACH ROW
EXECUTE FUNCTION trg_protect_customer_delete();
