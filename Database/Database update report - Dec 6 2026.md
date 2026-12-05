# iTracePH database: update of Dec 6, 2026

## What was reviewed
- **Final Paper** (Google Doc: Final Paper tab and the Slot 1, 4, 5 and 6 tabs, as of Dec 6, 2:59 AM).
- **Final team Figma file "Main"**: all six slots on the High Fidelity page, with Slot 4 (4.1 to 4.43) re-checked screen by screen.
- **Team UFD** page in Figma.
- **Team decisions of Dec 6**: Limited Report View, evidence access, the report form, and the Slot 2 owner's approval.
- **Existing database** (PostgreSQL 16.15, 31 tables) and its Data Dictionary.

Not reviewed:
- No Google Drive folder link was given.
- No draw.io UFD newer than Dec 5 was provided.

## 1. Problems found in the existing database
| # | Problem | Source |
|---|---|---|
| 1 | `reports.title` was described as typed on the form and required. The approved form has no title field: the title is generated from the description. | Final Paper 2.3.2; team decision 3 |
| 2 | `reports.incident_platform` was free text. The approved form uses a dropdown: Facebook, Facebook Marketplace, GCash, Telegram, SMS, Other. | Final Paper 2.3.2; team decision 3 |
| 3 | No column for the platform's "Please specify" text, the scammer's link or the amount lost. All three are on the approved form. | Final Paper 2.3.2; team decision 3 |
| 4 | `v_limited_report_view` showed the title and time and was marked "needs confirmation". | Final Paper 2.3.5, 5.3; Slot 5 (5.11) |
| 5 | Evidence switches could be stored for officers of any city, and who may save them was unconfirmed. | Final Paper 2.3.5.8; Slot 5 (5.13, ST13) |
| 6 | Sample data used the platform "Loan app", which is not an allowed platform any more. | Sample data |

## 2. Missing tables and columns
- No tables are missing, and none were added or removed: there are still 31.
- Three columns were added to `reports`:
  - `platform_other_text` VARCHAR(100)
  - `suspect_link` VARCHAR(300)
  - `amount_lost` NUMERIC(12,2)

  All three are optional.
- In total the database now has 211 columns, up from 208.

## 3. Data types and constraints
| Change | Rule |
|---|---|
| ck_reports_platform | The platform is empty or one of Facebook, Facebook Marketplace, GCash, Telegram, SMS, Other. |
| ck_reports_platform_other | The "Please specify" text is allowed only when the platform is Other, and it can't be blank. |
| ck_reports_suspect_link | The link can't be blank. |
| ck_reports_amount_lost | The amount lost is not negative. |
| trg_reports_title (new trigger) | **Generated title:** the first 50 characters of the description, cut at the last whole word, with … when shortened. It is kept up to date while the report is a draft and frozen on submit. |
| fn_reports_before | The three new fields are read-only after submission, like the rest of the report. |
| fn_evidence_access | Switches exist only for officers of the report's city. Only the Admin or an officer of that city can save them. Each save is still written to the Access Log (`audit_logs`). |
| v_limited_report_view | **Shows:** reference number, status, category, description, incident date, place, handling city, suspect name, suspect account (the e-wallet), suspect link, contact number and the evidence count. **Never shows:** the reporter's data, the title, the time or the amount lost. **Applies to:** Verified and Resolved reports only. |

## 4. Slot 4 designs
Slot 4 in the final Figma file (4.1 to 4.43) shows no new data since the last audit:
- **Change Password (4.19):** uses the same 5-minute code and 1-minute resend as Forgot Password, which `verification_codes` already enforces.
- **Personal Information (4.14):** "Changing your city doesn't move reports you already filed." Reports keep their own `city_id`, so the database already supports this.
- **Admin screens (4.23 to 4.43):** use the existing tables (`second_screenings`, `account_status_changes`, `personnel_profiles`, `verification_codes` for officer set-up).

No Slot 4 change was needed. Slots 5 and 6 now link to Slot 4 for the Admin and Personal Information screens, so those screens have a single source.

## 5. Changes from the Final Paper and the UFD
- **2.3.2 report form:** items 1 to 3 above.
- **2.3.5 and 5.3 Limited Report View:** item 4.
- **Evidence access and Access Log:** item 5. Saved settings were already logged; the Access Log page (Slot 6, 6.8) shows them.
- **UFD:** the Limited Report View is reached from Related Incidents, Search and Case Details. It is one view, and the existing queries use it.

## 6. QA-related changes
Nothing new today. The OTP rule (every code lasts 5 minutes; Resend after 1 minute) was applied earlier on Dec 6 and is unchanged.

## 7. Normalization
- **Title:** stored as a derived value because it is shown on cards and searched in four screens. A trigger maintains it and freezes it on submit, so it can't disagree with the description. This is a documented, deliberate 3NF exception.
- **Platform list:** a CHECK rule, like the report statuses. A lookup table for six fixed values would add a join without adding information.
- **Suspect details** (name, account, link, contact number): stay on the report, because each report has exactly one set.

## 8. Migration of the existing data
`10_migration_2026_12_06.sql` was run once on the live database, after a full backup (`pg_dump`, plain and custom format). It kept every row:

| What changed | Detail |
|---|---|
| Row counts | Unchanged (8 reports, 11 users, 4 evidence files, 26 history rows, 7 audit rows, 41 notifications). |
| Last saved dates | Unchanged. |
| 3 sample reports | Platform "Loan app" became Other, with "Loan app" kept as the specified text. |
| 1 draft | Got its generated title. |
| 7 submitted reports | Keep the titles they were submitted with, because a submitted report cannot be edited. |

## 9. Testing
- **80 automatic tests, all passing** (tests 71 to 80 cover these changes) on:
  - the migrated database;
  - a fresh build from scripts 01 to 07;
  - a restore of `itraceph_full_dump.sql`.
- **Schema check:** the migrated and fresh-build schemas are identical (compared with `pg_dump -s`).

## 10. Remaining issues (need the team)
1. **"Please specify" for platform Other:** required or optional? Built as optional.
2. **Priority:** values and who sets it. The paper says "where one applies", and no mockup shows it any more.
3. **Case title and case status:** who writes the title, and whether the status comes from the case's reports.
4. **Scam alerts:** who publishes them, and how the report count is kept.
5. **Officer set-password link:** how long it stays valid.
6. **Mobile numbers:** whether two accounts may share one.
7. **Withdraw or Delete:** confirm the withdrawn record is kept, which history and audit need.
8. **DBMS:** the paper's Technology Stack section is empty. PostgreSQL 16 is used.
9. **Outside the database:**
   - Slot 2 screens still need the approved fields.
   - Slot 1 (1.3.1) needs the Confirm Password field.
   - Sample card titles in the mockups are treated as sample text.

## Setup
See README.md: building from scratch (`run_all.sh` or scripts 01 to 08), updating an older database in place (`10_migration_2026_12_06.sql`), restoring the dump, connecting the backend and verifying (`08_verification_tests.sql`, expect 80 passed).
