-- ============================================================================
-- Student Name : Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : database/setup/01_create_pdb.sql
-- Purpose      : Task 1 - Create, open, and save state of the Capstone PDB
-- ============================================================================

ALTER SESSION SET CONTAINER = CDB$ROOT;

-- Enable Oracle Managed Files (OMF) on your local FREE instance so Oracle
-- automatically creates the PDB directory and datafiles without path errors
ALTER SYSTEM SET db_create_file_dest = 'C:\APP\ORADATA\FREE' SCOPE = BOTH;

CREATE PLUGGABLE DATABASE tue_29264_fabrice_sstore_db
  ADMIN USER pdb_seed_admin IDENTIFIED BY fabrice
  ROLES = (DBA);

ALTER PLUGGABLE DATABASE tue_29264_fabrice_sstore_db OPEN;

ALTER PLUGGABLE DATABASE tue_29264_fabrice_sstore_db SAVE STATE;

SELECT name, open_mode FROM v$pdbs WHERE name = 'TUE_29264_FABRICE_SSTORE_DB';
