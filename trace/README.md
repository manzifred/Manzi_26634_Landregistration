# Trace Files — Phase VI

**Student:** Manzi Fred | **ID:** 26634 | **Group:** A
**Project:** Land Registration System

---

## How to generate these files

1. Run `plsql/phase6/06_sql_trace_tkprof.sql` while connected as fred_admin.
2. The script enables SQL_TRACE with identifiers `LAND_TXN1_LOOKUP` and `LAND_TXN2_COMPLEX`.
3. After both sessions complete, find the trace files in the Oracle `user_dump_dest` directory.
4. Format each file using TKPROF from an OS terminal on the Oracle server:

```bash
tkprof <path>/mon_26634_fred_landregistration_db_ora_<pid>_LAND_TXN1_LOOKUP.trc \
       land_txn1_lookup.txt \
       explain=fred_admin/fred@localhost:1521/mon_26634_fred_landregistration_db

tkprof <path>/mon_26634_fred_landregistration_db_ora_<pid>_LAND_TXN2_COMPLEX.trc \
       land_txn2_complex.txt \
       explain=fred_admin/fred@localhost:1521/mon_26634_fred_landregistration_db
```

5. Copy the two `.txt` output files into this `trace/` folder.
6. Screenshots of the TKPROF output belong in `screenshots/`.

---

## Files in this folder

| File | Description |
|------|-------------|
| `land_txn1_lookup.txt` | TKPROF output for Transaction 1 (simple lookup loop) |
| `land_txn2_complex.txt` | TKPROF output for Transaction 2 (complex GROUP BY join) |

---

## Comparison summary

The full analysis is in `docs/phase6/phase6_report.md` Question 4.

| Metric | Transaction 1 | Transaction 2 |
|--------|--------------|--------------|
| Parse count | 10 (one per loop) | 1 |
| Disk reads | 0 | ~5 |
| Buffer gets | ~50 | ~230 |
| Fix recommended | Use BULK COLLECT to reduce parses | Replace correlated subquery with inline view |
