-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : queries/12_audit_queries.sql
-- Purpose      : Audit log reporting queries (ALLOWED vs DENIED attempts)
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

-- 1. View all recent audit log entries
SELECT
    audit_id,
    db_user,
    TO_CHAR(attempt_time, 'YYYY-MM-DD HH24:MI:SS') AS attempt_time,
    table_name,
    operation_type,
    result_status,
    reason_msg
FROM audit_log
ORDER BY audit_id DESC;

-- 2. Summary count of ALLOWED vs DENIED attempts by table and operation
SELECT
    table_name,
    operation_type,
    result_status,
    COUNT(*) AS total_attempts
FROM audit_log
GROUP BY
    table_name,
    operation_type,
    result_status
ORDER BY
    table_name,
    result_status;

-- 3. Filter only DENIED security violations
SELECT
    audit_id,
    db_user,
    TO_CHAR(attempt_time, 'YYYY-MM-DD HH24:MI:SS') AS attempt_time,
    table_name,
    operation_type,
    reason_msg
FROM audit_log
WHERE result_status = 'DENIED'
ORDER BY attempt_time DESC;
