# Screenshots — Phase 3 Database Creation

**Student:** Manzi Fred | **ID:** 26634

## Required Screenshots (take these after running the scripts)

| # | Screenshot | What it must show |
|---|-----------|-------------------|
| 1 | `01_pdb_created.png` | Output of `SELECT name, open_mode FROM v$pdbs` showing PDB open in READ WRITE mode |
| 2 | `02_pdb_open.png` | SQL*Plus or SQL Developer showing PDB name and OPEN status |
| 3 | `03_user_created.png` | Output of `SELECT username, account_status, default_tablespace FROM dba_users WHERE username='FRED_ADMIN'` |
| 4 | `04_user_connected.png` | `SHOW USER` and `SHOW CON_NAME` after connecting as fred_admin — must show FRED_ADMIN and PDB name |
| 5 | `05_tablespaces.png` | Output of tablespace verification query showing all 3 tablespaces with sizes |
| 6 | `06_em_express.png` | Oracle Enterprise Manager Express at https://localhost:5534/em showing PDB name and tablespaces page |
| 7 | `07_archive_log.png` | Output of `ARCHIVE LOG LIST` or `SELECT name, log_mode FROM v$database` |

## EM Express Port
Your student ID ends in **34**, so your EM Express port is: **5534**
URL: https://localhost:5534/em

## Notes
- Every screenshot must clearly show your PDB name: `mon_26634_fred_landregistration_db`
- Screenshots showing another student's PDB will not be accepted
- Include date/time in screenshots where possible (Oracle shows SYSDATE in queries)
