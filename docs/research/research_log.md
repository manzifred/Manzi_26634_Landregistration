# Research Log — Land Registration System

**Student:** Manzi Fred | **ID:** 26634
**Project:** Land Registration System
**Course:** INSY 8311 – Database Development with PL/SQL

---

| # | Source (APA) | Type | Link | Key Finding | Gap It Shows |
|---|--------------|------|------|-------------|--------------|
| 1 | Deininger, K., & Feder, G. (2009). Land registration, governance, and development. *World Bank Research Observer*, 24(2), 233–266. | Research Paper | https://doi.org/10.1093/wbro/lkp007 | Secure land rights through formal registration significantly reduce disputes and increase agricultural investment; digitised land records improve transparency and reduce corruption in developing countries. | Most existing land registry systems in developing nations are fragmented and not backed by a relational database with enforced business rules. |
| 2 | Enemark, S., Bell, K. C., Lemmen, C., & McLaren, R. (2014). *Fit-for-purpose land administration*. FIG/World Bank Joint Publication. | Research Paper | https://www.fig.net/resources/publications/figpub/pub60/Figpub60.pdf | A fit-for-purpose land administration approach prioritises complete, affordable and updatable coverage over technically perfect but expensive systems; Rwanda is cited as a model country. | Existing systems focus on spatial coverage but lack structured relational databases for ownership transfer history and audit trails. |
| 3 | Rwanda Natural Resources Authority (RNRA). (2023). *Annual report on land registration statistics in Rwanda*. Ministry of Environment. | Report / Statistic | https://www.rnra.rw | Rwanda has registered over 10.4 million land parcels; however, land disputes remain high due to unclear transfer documentation and inadequate digital record linkage. | No centralised PL/SQL-enforced system tracks ownership transfers with automated validation and conflict detection. |
| 4 | Land Portal Foundation. (2022). *Rwanda land governance country profile*. Land Portal. | Existing System | https://landportal.org/country/rwanda | Rwanda's Land Administration Information System (LAIS) manages parcel registration but lacks automated business rule enforcement, audit logging, and open APIs for integration. | LAIS does not expose PL/SQL-level automation; a custom Oracle database can fill this gap for smaller administrative units. |
| 5 | Kaggle. (2024). *Land records and property registration dataset* [Dataset]. | Dataset | https://www.kaggle.com/datasets | Dataset contains 500+ records of land parcels including owner names (anonymised), parcel size, district, land type, registration date, and valuation. Licence: CC0 Public Domain (educational use allowed). | Raw data contains duplicates, missing valuation dates, and inconsistent district spellings — requiring normalisation and cleaning in Phase II and IV. |
| 6 | Oracle Corporation. (2024). *Oracle Database PL/SQL language reference, release 19c*. Oracle Documentation. | Technical Source | https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/ | Oracle 19c PL/SQL supports stored procedures, functions, packages, cursors, triggers, exception handling, and DBMS_SCHEDULER — all required features for automating land registration business rules. | Generic land systems use basic SQL only; a PL/SQL-based solution adds enforced business logic, error handling, and scheduled automation at the database level. |

---

## Summary of Research Gaps

The literature and existing systems reveal the following gaps that this project addresses:

1. **No automated transfer validation** — existing systems allow transfers without checking ownership conflicts or legal holds.
2. **No audit trail at database level** — changes to land records are not logged automatically; fraud is difficult to detect.
3. **No PL/SQL-enforced business rules** — registration constraints (e.g., blocking double registration, underage ownership) are handled at application level only, which is bypassable.
4. **Poor data quality** — raw land data contains duplicates, missing fields, and type inconsistencies that must be cleaned and normalised before loading.
5. **No interactive dashboard for land officers** — data is accessible only to database administrators, not operational staff.
