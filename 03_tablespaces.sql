-- ============================================================================
-- Student Name : Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : database/setup/03_tablespaces.sql
-- Purpose      : Task 3 - Create data, index, and temp tablespaces & assign defaults
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

-- 1. Data tablespace: 100M initial, autoextend 10M, maxsize 1G
CREATE TABLESPACE sstore_data
  DATAFILE SIZE 100M
  AUTOEXTEND ON NEXT 10M MAXSIZE 1G
  EXTENT MANAGEMENT LOCAL
  SEGMENT SPACE MANAGEMENT AUTO;

-- 2. Index tablespace: 50M initial, autoextend 10M, maxsize 500M
CREATE TABLESPACE sstore_idx
  DATAFILE SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M
  EXTENT MANAGEMENT LOCAL
  SEGMENT SPACE MANAGEMENT AUTO;

-- 3. Temporary tablespace: 50M initial, autoextend 10M, maxsize 500M
CREATE TEMPORARY TABLESPACE sstore_temp
  TEMPFILE SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M
  EXTENT MANAGEMENT LOCAL;

-- 4. Assign default and temporary tablespaces to fabrice_admin with unlimited quotas
ALTER USER fabrice_admin
  DEFAULT TABLESPACE sstore_data
  TEMPORARY TABLESPACE sstore_temp
  QUOTA UNLIMITED ON sstore_data
  QUOTA UNLIMITED ON sstore_idx;
