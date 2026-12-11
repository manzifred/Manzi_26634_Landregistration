# Business Process Explanation
## Land Parcel Registration and Ownership Transfer
### Land Registration System — INSY 8311

**Student:** Manzi Fred | **ID:** 26634
**Process Modeled:** Land Parcel Registration and Ownership Transfer

---

## 1. Process Overview

The land registration process is the core operational workflow of the Land Registration System.
It governs how a land parcel is officially recorded under a verified owner, and how ownership
can be legally transferred from one party to another. The process ensures that every parcel has
one active registration at a time, that all changes are traceable, and that disputed parcels
cannot be transferred until the dispute is resolved.

---

## 2. How the Process Begins

The process begins when a land owner or applicant visits the District Land Office and submits
a registration application together with supporting documents. These documents include proof
of ownership, national identification, and parcel location details such as district, sector,
and size. The application is received by the Land Registration Officer who performs an initial
review to confirm that all required documents are present and valid.

---

## 3. What Each Actor Does

**Applicant / Owner:** Initiates the process by submitting an application with all required
documents. If documents are found incomplete, the applicant is notified and must resubmit.
In the transfer sub-process, the owner submits a transfer request to change ownership to
a new party.

**Land Registration Officer:** Acts as the main coordinator. The officer checks documents,
communicates with the applicant, coordinates the survey, and issues the registration
certificate or transfer certificate upon approval. The officer also rejects applications
when duplicates or disputes are detected.

**Surveyor:** Independently verifies the physical boundaries and size of the parcel on the
ground. If the survey does not match the submitted documents, a re-survey is requested.
The surveyor's approval is required before the District Office can proceed.

**District Land Office:** Provides the final administrative approval for registration. The
District Office only acts after the surveyor confirms the parcel boundaries are correct.

**System / Database:** The Oracle database enforces all business rules automatically. It
checks for duplicate registrations before allowing a new entry. Upon approval, it inserts
records into the PARCEL, REGISTRATION, and OWNER tables. A database trigger fires
automatically and writes an entry into the AUDIT_LOG table, recording the user, operation
type, and timestamp. During transfers, the system queries the DISPUTE table to check for
active conflicts and blocks the transfer if any exist.

---

## 4. How Decisions Are Made

Three key decisions control the flow of the process:

1. **Documents complete?** — Made by the Officer. If NO, the applicant is sent back to
   resubmit. If YES, the system checks for duplicates.

2. **Duplicate found?** — Made by the System. If a parcel with the same ID already has
   an ACTIVE registration, the application is automatically rejected. If NO duplicate,
   the process moves to the surveyor.

3. **Survey approved?** — Made by the Surveyor. If the boundaries are incorrect, a
   re-survey is requested. If approved, the District Office gives final authorisation.

4. **Dispute exists?** (Transfer only) — Made by the System. If an active dispute is
   found on the parcel, the transfer is blocked and the owner is notified. If no dispute,
   the transfer proceeds.

---

## 5. How Information Moves Between Actors

Information flows from the Applicant to the Officer via the application form. The Officer
communicates decisions back to the Applicant verbally or in writing. Survey findings move
from the Surveyor to the District Office as a formal report. The District Office communicates
approval to the Officer, who then instructs the System to record the registration. The System
generates AUDIT_LOG entries that management can query at any time to monitor all activity.

---

## 6. How the Process Supports Operations and Management

Operationally, the process ensures no parcel is registered twice and no disputed parcel
changes hands without resolution. This reduces fraud and land conflicts. At management level,
the AUDIT_LOG and TRANSFER tables provide a complete, queryable history of all registrations
and transfers, enabling land officers to detect anomalies, produce district-level statistics,
and respond to disputes with full documentary evidence. The Oracle APEX dashboard visualises
this data in real time for non-technical land management staff.
