-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : plsql/triggers/02_fn_check_restriction.sql
-- Purpose      : Task 2 - Check weekday (Mon-Fri) or upcoming-month holiday
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

-- Context package allowing deterministic date simulation during testing
-- In normal production operation, g_test_date remains NULL and SYSDATE is used.
CREATE OR REPLACE PACKAGE pkg_audit_ctx AS
    g_test_date DATE := NULL;
    FUNCTION get_effective_date RETURN DATE;
END pkg_audit_ctx;
/

CREATE OR REPLACE PACKAGE BODY pkg_audit_ctx AS
    FUNCTION get_effective_date RETURN DATE IS
    BEGIN
        RETURN NVL(g_test_date, SYSDATE);
    END get_effective_date;
END pkg_audit_ctx;
/

-- Function returning 'ALLOWED' or 'DENIED: <reason>'
CREATE OR REPLACE FUNCTION fn_check_dml_restriction (
    p_check_date IN DATE DEFAULT NULL
) RETURN VARCHAR2
IS
    v_target_date     DATE := TRUNC(NVL(p_check_date, pkg_audit_ctx.get_effective_date));
    v_day_abbr        VARCHAR2(3);
    v_next_month_start DATE;
    v_next_month_end   DATE;
    v_holiday_name    holidays.holiday_name%TYPE;
BEGIN
    -- 1. Check Weekday (Monday through Friday, independent of NLS settings)
    v_day_abbr := TO_CHAR(v_target_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH');
    IF v_day_abbr IN ('MON', 'TUE', 'WED', 'THU', 'FRI') THEN
        RETURN 'DENIED: DML operations are blocked on weekdays (' || v_day_abbr || ' ' || TO_CHAR(v_target_date, 'YYYY-MM-DD') || ').';
    END IF;

    -- 2. Check Public Holidays of the Upcoming Month (handles month/year boundaries)
    v_next_month_start := ADD_MONTHS(TRUNC(v_target_date, 'MM'), 1);
    v_next_month_end   := LAST_DAY(v_next_month_start);

    BEGIN
        SELECT holiday_name
          INTO v_holiday_name
          FROM holidays
         WHERE is_active = 'Y'
           AND TRUNC(holiday_date) = v_target_date
           AND TRUNC(holiday_date) BETWEEN v_next_month_start AND v_next_month_end
           AND ROWNUM = 1;

        RETURN 'DENIED: DML blocked on upcoming-month public holiday (' || v_holiday_name || ').';
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            NULL;
    END;

    -- Also block if the date itself is registered as an active holiday in HOLIDAYS
    BEGIN
        SELECT holiday_name
          INTO v_holiday_name
          FROM holidays
         WHERE is_active = 'Y'
           AND TRUNC(holiday_date) = v_target_date
           AND ROWNUM = 1;

        RETURN 'DENIED: DML blocked on registered public holiday (' || v_holiday_name || ').';
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            NULL;
    END;

    RETURN 'ALLOWED';

EXCEPTION
    WHEN OTHERS THEN
        RETURN 'DENIED: Security check error - ' || SQLERRM;
END fn_check_dml_restriction;
/

SHOW ERRORS PACKAGE pkg_audit_ctx;
SHOW ERRORS PACKAGE BODY pkg_audit_ctx;
SHOW ERRORS FUNCTION fn_check_dml_restriction;
