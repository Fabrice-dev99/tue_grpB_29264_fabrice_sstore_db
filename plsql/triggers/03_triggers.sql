-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : plsql/triggers/03_triggers.sql
-- Purpose      : Task 3 & 4 - Simple triggers & Compound trigger with auditing
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

-- ============================================================================
-- 1. SIMPLE TRIGGER #1: Protect CUSTOMER table
-- ============================================================================
CREATE OR REPLACE TRIGGER trg_customer_restrict_dml
BEFORE INSERT OR UPDATE OR DELETE ON customer
DECLARE
    v_op     VARCHAR2(10);
    v_status VARCHAR2(255);
BEGIN
    IF INSERTING THEN
        v_op := 'INSERT';
    ELSIF UPDATING THEN
        v_op := 'UPDATE';
    ELSE
        v_op := 'DELETE';
    END IF;

    v_status := fn_check_dml_restriction();

    IF v_status LIKE 'DENIED%' THEN
        prc_log_audit('CUSTOMER', v_op, 'DENIED', v_status);
        RAISE_APPLICATION_ERROR(-20101, v_status);
    ELSE
        prc_log_audit('CUSTOMER', v_op, 'ALLOWED', 'Weekend/non-holiday DML permitted.');
    END IF;
END;
/

-- ============================================================================
-- 2. SIMPLE TRIGGER #2: Protect PRODUCT table
-- ============================================================================
CREATE OR REPLACE TRIGGER trg_product_restrict_dml
BEFORE INSERT OR UPDATE OR DELETE ON product
DECLARE
    v_op     VARCHAR2(10);
    v_status VARCHAR2(255);
BEGIN
    IF INSERTING THEN
        v_op := 'INSERT';
    ELSIF UPDATING THEN
        v_op := 'UPDATE';
    ELSE
        v_op := 'DELETE';
    END IF;

    v_status := fn_check_dml_restriction();

    IF v_status LIKE 'DENIED%' THEN
        prc_log_audit('PRODUCT', v_op, 'DENIED', v_status);
        RAISE_APPLICATION_ERROR(-20102, v_status);
    ELSE
        prc_log_audit('PRODUCT', v_op, 'ALLOWED', 'Weekend/non-holiday DML permitted.');
    END IF;
END;
/

-- ============================================================================
-- 3. COMPOUND TRIGGER: Protect ORDER_ITEM & Enforce Order-Level Integrity
-- Solves mutating-table error (ORA-04091) when inspecting ORDER_ITEM across
-- multi-row DML and ensures single consolidated audit logging per statement.
-- ============================================================================
CREATE OR REPLACE TRIGGER trg_order_item_compound
FOR INSERT OR UPDATE OR DELETE ON order_item
COMPOUND TRIGGER

    -- Shared state across timing points within a single DML statement
    TYPE t_order_id_tab IS TABLE OF order_header.order_id%TYPE INDEX BY PLS_INTEGER;
    g_affected_orders t_order_id_tab;
    g_row_counter     PLS_INTEGER := 0;
    g_op_type         VARCHAR2(10);
    g_check_result    VARCHAR2(255);

    -- Timing Point 1: Runs once BEFORE the statement starts
    BEFORE STATEMENT IS
    BEGIN
        g_affected_orders.DELETE;
        g_row_counter := 0;

        IF INSERTING THEN
            g_op_type := 'INSERT';
        ELSIF UPDATING THEN
            g_op_type := 'UPDATE';
        ELSE
            g_op_type := 'DELETE';
        END IF;

        g_check_result := fn_check_dml_restriction();

        IF g_check_result LIKE 'DENIED%' THEN
            prc_log_audit('ORDER_ITEM', g_op_type, 'DENIED', g_check_result);
            RAISE_APPLICATION_ERROR(-20103, g_check_result);
        END IF;
    END BEFORE STATEMENT;

    -- Timing Point 2: Runs FOR EACH ROW (collects affected order_ids safely)
    AFTER EACH ROW IS
    BEGIN
        g_row_counter := g_row_counter + 1;
        IF DELETING THEN
            g_affected_orders(g_row_counter) := :OLD.order_id;
        ELSE
            g_affected_orders(g_row_counter) := :NEW.order_id;
        END IF;
    END AFTER EACH ROW;

    -- Timing Point 3: Runs once AFTER the statement finishes (safe to query ORDER_ITEM)
    AFTER STATEMENT IS
        v_item_count NUMBER;
    BEGIN
        -- Example post-statement validation without ORA-04091 mutating table error:
        -- Ensure no modified order exceeds 25 line items
        FOR i IN 1 .. g_affected_orders.COUNT LOOP
            SELECT COUNT(*)
              INTO v_item_count
              FROM order_item
             WHERE order_id = g_affected_orders(i);

            IF v_item_count > 25 THEN
                prc_log_audit('ORDER_ITEM', g_op_type, 'DENIED', 'Order ' || g_affected_orders(i) || ' exceeded max 25 items.');
                RAISE_APPLICATION_ERROR(-20104, 'An order cannot contain more than 25 line items.');
            END IF;
        END LOOP;

        prc_log_audit(
            'ORDER_ITEM',
            g_op_type,
            'ALLOWED',
            'Compound trigger permitted ' || g_row_counter || ' row(s).'
        );
    END AFTER STATEMENT;

END trg_order_item_compound;
/

SHOW ERRORS TRIGGER trg_customer_restrict_dml;
SHOW ERRORS TRIGGER trg_product_restrict_dml;
SHOW ERRORS TRIGGER trg_order_item_compound;
