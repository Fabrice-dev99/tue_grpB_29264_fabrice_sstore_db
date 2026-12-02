-- Name: Fabrice | Student ID: 29264 | Group: Tue (GrpB) | Project: sstore

-- Why archive logging cannot be enabled for a single PDB:
-- In Oracle multitenant architecture, all PDBs share the same redo log files
-- and control files belonging to the root container (CDB$ROOT).
-- Therefore, ARCHIVELOG mode applies to the whole CDB and can only be
-- changed by SYSDBA at the CDB level, not for one individual PDB.

ALTER SESSION SET CONTAINER = CDB$ROOT;

-- Check current archive log mode
SELECT log_mode FROM v$database;
ARCHIVE LOG LIST;

-- Steps to enable ARCHIVELOG mode on a local database (do not run on lab server):
-- SHUTDOWN IMMEDIATE;
-- STARTUP MOUNT;
-- ALTER DATABASE ARCHIVELOG;
-- ALTER DATABASE OPEN;
-- ALTER PLUGGABLE DATABASE ALL OPEN;
