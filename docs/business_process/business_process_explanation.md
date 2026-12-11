# Business Process Explanation
## Land Parcel Registration and Ownership Transfer

**Student:** Manzi Fred | **ID:** 26634
**Course:** INSY 8311 – Database Development with PL/SQL
**Process modelled:** Land Parcel Registration and Ownership Transfer

---

## 1. Overview

The land registration process is the main operational workflow of this system. It controls how a parcel is officially recorded under a verified owner, and how ownership can be legally transferred from one party to another. The key rules are: only one active registration exists per parcel at any time, all changes are traceable, and no disputed parcel can be transferred until the dispute is resolved.

---

## 2. How the process starts

The process begins when an owner or applicant visits the District Land Office with a registration application and supporting documents. These include proof of ownership, a national ID and the parcel location details (district, sector, size). The Land Registration Officer reviews the submission to confirm all required documents are present before anything else happens.

---

## 3. What each actor does

**Applicant / Owner:** Submits the initial application. If documents are missing, the applicant is sent back to complete the submission. For transfers, the owner submits a transfer request naming the new owner.

**Land Registration Officer:** Coordinates the whole process. Checks documents, contacts the applicant when anything is missing, coordinates the survey, and issues the registration or transfer certificate once approval is given. The officer also rejects applications when the system finds duplicates or existing disputes.

**Surveyor:** Physically verifies the parcel boundaries and size on the ground. If the survey result does not match what was submitted, a re-survey is requested before the process can move forward.

**District Land Office:** Gives the final administrative approval. The District Office only acts after the surveyor has confirmed the boundaries are correct.

**Database (Oracle):** Enforces all business rules automatically. It checks for duplicate active registrations before accepting a new one. On approval, it inserts rows into PARCEL, REGISTRATION and OWNER. A trigger fires immediately and writes a record into AUDIT_LOG with the user, operation type and timestamp. During transfers, the system queries the DISPUTE table and blocks the request if any open dispute is found on that parcel.

---

## 4. The key decisions

**Documents complete?** — The Officer checks this. If incomplete, the application comes back to the applicant. If complete, the system checks for duplicates.

**Duplicate registration found?** — The database checks this. If a parcel already has an ACTIVE registration, the application is rejected automatically. If not, it moves to the surveyor.

**Survey approved?** — The Surveyor decides. If the boundaries are wrong, a re-survey is requested. If correct, the District Office gives final sign-off.

**Active dispute exists?** (transfers only) — The database checks this. If an open dispute is found on the parcel, the transfer is blocked and the owner is notified. If no dispute, the transfer goes through.

---

## 5. How information moves between actors

The applicant brings documents to the Officer. The Officer communicates decisions back to the applicant verbally or in writing. The Surveyor sends a formal survey report to the District Office. The District Office notifies the Officer of approval, and the Officer then instructs the system to record the registration. The system writes audit log entries that can be queried at any time by management.

---

## 6. How the process supports operations and management

At the operational level, the process makes sure no parcel is registered twice and no disputed parcel changes hands without resolution. This reduces fraud and land conflicts directly. At the management level, the AUDIT_LOG and TRANSFER tables give a full, queryable history of every registration and transfer. Land officers can spot unusual activity, produce district-level statistics and respond to disputes with documentary evidence. The Oracle APEX dashboard shows this data in real time for staff who do not have direct database access.
