-- ============================================================================
-- Student Name : Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : database/setup/02_create_user.sql
-- Purpose      : Task 2 - Create PDB admin user fabrice_admin and grant DBA
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

CREATE USER fabrice_admin IDENTIFIED BY fabrice;

GRANT DBA TO fabrice_admin;

SELECT username, account_status, created
FROM dba_users
WHERE username = 'FABRICE_ADMIN';
