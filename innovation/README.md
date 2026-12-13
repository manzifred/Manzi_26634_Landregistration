# Innovation — Oracle APEX Dashboard

**Student:** Manzi Fred | **ID:** 26634
**Tool:** Oracle APEX (Application Express)
**Version:** Oracle APEX 21.2+ (bundled with Oracle 21c)
**Connected to:** man_26634_fred_landregistration_db

---

## What It Does

The APEX application gives land officers a browser-based interface to work with land registration data without needing SQL Developer. It has two parts:

1. **Registration form** — a clerk fills in parcel details and clicks Submit. The form calls the `register_parcel` PL/SQL procedure. If the parcel already exists, the procedure raises an error that APEX displays to the user. No duplicate can pass through.

2. **Live dashboard** — shows registration counts by district and land type, the 10 most recent transfers, and a list of all open disputes. Every number on the dashboard comes directly from the Oracle tables through SQL queries — there is no cached or static data.

All business rules remain in PL/SQL. APEX does not enforce anything itself. If an officer tries to register a parcel on a Sunday, the trigger `trg_restrict_parcel` blocks the INSERT and APEX shows the error message from the trigger.

---

## How to Connect APEX to the PDB

1. Open a browser and go to: `https://localhost:5534/em`
2. Log in as `fred_admin`
3. Navigate to **Workspace** → create a workspace linked to `man_26634_fred_landregistration_db`
4. Inside the workspace, create a **Database Application**
5. Connect using:
   - Hostname: `localhost`
   - Port: `1521`
   - Service: `man_26634_fred_landregistration_db`
   - Username: `fred_admin`
   - Password: `<your_password>`

> Never commit real passwords to GitHub. Use `<your_password>` as a placeholder in all documentation.

---

## How to Run

1. Connect to the PDB as `fred_admin`
2. Run all Phase 4 and Phase 5 scripts to ensure tables and procedures exist
3. Open APEX workspace
4. Import the application from `innovation/apex_app/`
5. Navigate to the dashboard page — it queries live Oracle tables
6. Test the registration form — submit a new parcel and verify it appears in the PARCEL table

---

## Screenshots

Screenshots of the running APEX application are in `innovation/screenshots/`.

---

## Security Notes

- APEX connects using `fred_admin` credentials — never stored in source code
- The `land_officer` role controls what the APEX user can INSERT or UPDATE
- All INSERT and UPDATE operations go through PL/SQL procedures — APEX never writes directly to tables
- Phase 6 triggers still fire when APEX submits data — a Sunday insert is blocked at the database level, not the application level
