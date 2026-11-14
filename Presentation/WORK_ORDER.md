# DENTIGO — Work Order (WORK_ORDER.md)

> Build plan for a **team of five**. Tasks run in **dependency order** (`Dep`), not strictly top to bottom: independent tasks run in parallel across workstreams WS1–WS5 (PROJECT §14). A task starts when its dependencies are done, or when the interface it needs is published (PROJECT §14.5).
> Rules, model and permissions live in `PROJECT.md`. Progress lives in `STATE.md` (tick it after each task).
> Section references like §7.1 point to `PROJECT.md`.

Legend: **Dep** = dependencies · **AC** = acceptance criteria (all must pass) · **Test** = tests to write.

**Reading the ACs in an MVC app:** "endpoint" = controller action. HTTP codes in ACs are what JSON/AJAX calls return; for page actions the equivalent is: 400 → form redisplayed with every error; 401 → redirect to login; 403 → Access Denied page; 404 → Not Found page; 409 → clear error message and **no state change**. Tests assert the outcome, not only the status code. Every task that has screens also ships its view models and Razor views (PROJECT §13 item 4).

---

## PHASE 0 — Foundation

### W0.1 Solution and projects — WS1
- **Status in repo**: `Dentigo.slnx` with `Dentigo.Domain`, `Dentigo.Application`, `Dentigo.Infrastructure` and `Dentigo.Presentation` (MVC, net10.0) exists and builds. Remaining: add `Dentigo.Tests` (xUnit + FluentAssertions + `Microsoft.AspNetCore.Mvc.Testing`); remove the preview package `System.Security.Cryptography.Pkcs 10.0.0-preview…` from Presentation unless a feature needs it (then use a stable version); EF Core SqlServer lives in Infrastructure, EF Tools only in the startup project.
- Form-shape validation in Presentation uses DataAnnotations/custom attributes; FluentValidation in Application is optional.
- **AC**: solution builds with no new warnings; Domain has zero package references; Application references only Domain; Presentation references Application and Infrastructure (DI registration only); `dotnet test` runs.

### W0.2 Enums and entities — WS1
- **Dep**: W0.1
- **Status in repo**: `Domain/Entities` and `Domain/Enums` exist. Audit them against PROJECT §6 and add what is missing (expected: Secretary role, `RadiologyStatus`, the three history entities, Appointment/Payment).
- Create all enums (PROJECT §5) in `Domain/Enums` and all 16 entities (PROJECT §6) in `Domain/Entities` with exact names/properties. Collections initialized; navigation names plural.
- **AC**: property names match PROJECT §6 exactly (`ClinicalFindingId`, `CaseFileId`, `StoragePath`, `ReviewStatus`, `RecipientUserId`, `ActorUserId`); `Procedure.DentalCaseId` exists and `DentalCase.ProcedureId` does **not**.

### W0.3 Fluent configurations — WS1
- **Dep**: W0.2
- One `IEntityTypeConfiguration<T>` per entity. Max lengths, required flags, enum `HasConversion<string>()`, unique indexes: `User.Email`; `Tooth(PatientId,ToothNumber)`; `DesignVersion(DentalCaseId,VersionNumber)`; `DesignVersion.CaseFileId`; filtered unique `Appointment(DoctorId,AppointmentDate)` where Status in (Scheduled, Confirmed). `decimal(18,2)` for `Payment.Amount`. **Every FK Restrict.**
- **AC**: no relationship configured twice; model snapshot shows no cascade deletes.

### W0.4 DbContext, connection, first migration — WS1
- **Dep**: W0.3
- `ApplicationDbContext` with all `DbSet`s; connection string from user-secrets; integrator creates **one** migration `InitialCreate` after all config is merged and reviewed; apply to dev DB.
- **Status in repo**: `DbContexts/` and six migrations exist (`drop-database`, `databasecreated`, `editedondatabasecreation`, `addagindatabaseafteredited`, `dropppppp`, `dropthirdtime`) with lowercase type names that raise CS8981 warnings. Proposal P4: once the 16-entity model is merged, drop the dev databases and replace these with a single `InitialCreate`; from then on PascalCase names and PROJECT §14.4.
- **AC**: database created with 16 tables; migration reviewed for cascade behavior.
- **Test**: duplicate email rejected; duplicate tooth number per patient rejected; duplicate (case, version) rejected.

### W0.5 Cross-cutting infrastructure — WS1
- **Dep**: W0.1
- Global exception handling: error page for MVC (no stack trace) and `ProblemDetails` for JSON/AJAX actions, mapping domain exceptions to 400/403/404/409 outcomes; `IClock` (UTC) + clinic time-zone helper (`Clinic:TimeZoneId`); `ICurrentUser` (id, role) read from the cookie principal; cookie auth, fallback `[Authorize]` policy and global `AutoValidateAntiforgeryToken`; upload request limits (see W3.1); shared layouts/partials in `Views/Shared`.
- **AC**: an unhandled exception shows the error page without stack trace (JSON → `ProblemDetails`); a POST without an anti-forgery token is rejected; all dates go through `IClock`.

---

## PHASE 1 — Authentication and users

### W1.1 Auth (AUTH-01…09) — WS1
- **Dep**: W0.4, W0.5
- `AccountController`: login (email + password), logout (POST + `SignOutAsync`), Access Denied page. **Cookie authentication** with claims (`NameIdentifier`, `Role`, `Email`), HttpOnly + Secure + SameSite, sliding expiration with an absolute maximum (AUTH-08). Hash with `PasswordHasher` (PBKDF2) or BCrypt. Deactivated users cannot log in **and** `OnValidatePrincipal` re-checks `IsActive`, existence and role on every request, signing the user out otherwise. Throttle repeated failed logins.
- **AC**: wrong password and unknown email show the same generic message; a deactivated user cannot log in and an already-issued cookie stops working on the next request; a role change takes effect without re-login; expired cookie → redirect to login; return URLs are local-only (no open redirect).
- **Test**: login success/fail/deactivated/expired/role-changed.

### W1.2 Authorization policies — WS1
- **Dep**: W1.1
- Policies per role (`DoctorOnly`, `SecretaryOnly`, `LabOnly`, `RadiologyOnly`, `AdminOnly`, plus combined) and an Application-level `ICaseAccessService` (visibility rules PROJECT §4). Default: all endpoints require auth. Controllers carry `[Authorize(Policy=…)]`; the policy is only the minimum — each action/service still calls `ICaseAccessService` for record-level visibility.
- **AC**: any protected action anonymously → redirect to login (401 for JSON); with the wrong role → 403 Access Denied.

### W1.3 User management (USER-01…07) — WS1
- **Dep**: W1.2
- Admin: create user (any of 5 roles; hash password), edit name/email, change role to an existing role, activate/deactivate, list/search. No delete endpoint. **Last-active-admin protection** on deactivate and role change.
- **AC**: non-admin → 403; duplicate email → 409; cannot remove the last active admin (409); no self-registration endpoint.
- **Test**: last-admin rules with 1 and 2 admins; role change; deactivate then login fails.

### W1.4 Seed data — WS1
- **Dep**: W1.3
- Development seeder: one Admin from configuration (not hardcoded password in repo), optional sample users for each role behind an `IsDevelopment` check.

---

## PHASE 2 — Patients, teeth, findings, treatment plans

### W2.1 Patients (PAT-01…04) — WS2
- **Dep**: W1.2
- Register (Doctor, Secretary), update name/phone (Doctor, Secretary), get, list, search by name. Set `UpdatedAt`. No delete.
- **AC**: Lab/Radiology/Admin cannot register or edit; Admin read-only; Lab/Radiology only see patient info through a case they may access.

### W2.2 Teeth (PAT-05…07) — WS2
- **Dep**: W2.1
- Doctor creates teeth for a patient; validate FDI number; unique per patient.
- **AC**: invalid number → 400; duplicate → 409.

### W2.3 Clinical findings (PAT-08…10) — WS2
- **Dep**: W2.2
- Doctor-only create/update; patient/tooth/case consistency validated. On every update, first insert a `ClinicalFindingRevision` row (previous description, changing user, timestamp), then apply the change and set `UpdatedAt`. If the finding is linked to a case, also write a `CaseUpdated` history event.
- **AC**: previous information is never silently lost; Secretary/Lab/Radiology/Admin cannot touch findings.

### W2.4 Treatment plans and procedures (TP-01…05) — WS2
- **Dep**: W2.1
- Doctor-only CRUD (no delete); procedures with `SequenceNumber`; link/unlink procedure to a case (same patient required).
- **AC**: case can exist without plan; one procedure ↔ at most one case.

---

## PHASE 3 — Dental cases core

### W3.1 File storage service — WS4
- **Dep**: W0.5
- `IFileStorage` (local disk implementation under a configured root, outside wwwroot): save, open, exists. Path `{caseId}/{category}/{guid}{ext}`. Validate extension whitelist (PDF, JPG, PNG, STL, OBJ), max 25 MB, content-signature check for PDF/JPG/PNG.
- **AC**: failed save leaves no file; oversize → 400/413 with clear message.

### W3.2 Create and update case (CASE-01…04, 09…11) — WS3
- **Dep**: W2.2, W3.1 (procedure ↔ case linking is added once W2.4 lands; standalone cases do not need it)
- `POST /cases` (Doctor): patient, tooth (belongs to patient), treatment, instructions, due date, `RequiresRadiology`. Status `Draft`. If `RequiresRadiology` → `RadiologyStatus=Required` else `NotRequired`. History `CaseCreated` (+ `RadiologyRequired`) and radiology notification.
- `PUT /cases/{id}` allowed only in Draft or while Doctor-editable statuses (Submitted…RevisionRequested for instructions/due date); not Completed/Cancelled. Changes recorded in history.
- **AC**: tooth/patient mismatch → 400; non-doctor → 403; case without treatment plan works.

### W3.3 Case files (CASE-03, FILE-01…10) — WS4
- **Dep**: W3.2
- Doctor uploads Clinical/OtherPermittedFile; `GET /files/{id}/download` with per-request permission check; metadata complete; history `FileUploaded`. Register `CaseFile` only after successful save.
- **AC**: Lab cannot download radiology files (403/404); failed upload creates no row; same filename twice creates two records.

### W3.4 Quality Gate + submit to lab (CASE-05…08) — WS3
- **Dep**: W3.3
- `POST /cases/{id}/submit` (Doctor): run gate (PROJECT §7.2), return **all** failures, on pass Draft→Submitted, history, notify nothing to radiology. **Missing radiology files must not block.**
- **AC**: case with `RadiologyStatus=Required` and zero radiology files **submits successfully**; case missing instructions fails with a list of all missing items.
- **Test**: explicit test for the radiology non-blocking rule.

### W3.5 Workflow engine — WS3
- **Dep**: W3.2
- Central `CaseWorkflowService` holding the transition table (PROJECT §7.1). Every status change goes through it (actor role + current status + conditions) and writes the history event. No controller sets `Status` directly.
- **AC**: illegal transition → 409; Admin can never transition.
- **Test**: table-driven test over every (status × action × role) combination.

### W3.6 History and case read endpoints — WS2
- **Dep**: W3.5
- `GET /cases/{id}`, `GET /cases` (filters, paging, role-filtered), `GET /cases/{id}/history` with role-filtered events (PROJECT §7.8). No edit/delete endpoint.
- **AC**: Lab never receives radiology events; Radiology only radiology events; Admin read-only.

---

## PHASE 4 — Radiology

### W4.1 Radiology queue and upload (RAD-01…11) — WS4
- **Dep**: W3.3, W3.5
- `GET /radiology/queue` (cases with `RadiologyStatus=Required`); `POST /cases/{id}/radiology/files` (images and report; category/role validation). After each upload evaluate completeness (≥1 image and ≥1 report in the current request): set `Submitted`, history `RadiologyFilesSubmitted`, notify Doctor. **DentalCase.Status unchanged.**
- **AC**: case leaves queue only when both present; Lab → 403; files never overwritten; case not in queue (including Cancelled/Completed cases) → 404 for Radiology user.

### W4.2 Additional radiology (RAD-09) — WS3
- **Dep**: W4.1
- `POST /cases/{id}/radiology/request-additional` (Doctor): `RadiologyStatus=Required`, `RequiresRadiology=true`, history, notify Radiology Users; counts only files after the request time.
- **AC**: old files remain; case re-enters queue.

---

## PHASE 5 — Lab and review

### W5.1 Lab work (LAB-01…03, DASH-03) — WS4
- **Dep**: W3.4
- `GET /lab/cases` (non-Draft); case detail view without radiology; `POST /cases/{id}/lab/start` (Submitted→InProgress; RevisionRequested→InProgress).
- **AC**: Draft cases (and cases cancelled before ever being submitted) invisible to Lab; radiology files/history never returned.

### W5.2 Design upload and submit (LAB-04…13) — WS4
- **Dep**: W5.1, W3.1
- `POST /cases/{id}/designs` uploads a design file (category `DentalDesign`) and creates a new `DesignVersion` with `ReviewStatus=PendingReview`; allowed when the case is `InProgress` or `DesignSubmitted`. `POST …/designs/{versionId}/submit` submits the latest version: if the case is `InProgress` it moves to `DesignSubmitted`; if already `DesignSubmitted` it stays there (newer version supersedes the older one for review). History `DesignUploaded`/`DesignSubmitted`; notify Doctor. Only the latest version can be submitted. Older versions stay listed and downloadable.
- **AC**: version numbers sequential per case; earlier versions retained and downloadable; metadata (uploader, time, version) stored; case not marked Completed.

### W5.3 Doctor review (REV-01…11) — WS3
- **Dep**: W5.2
- Review queue (cases in DesignSubmitted); approve / request-revision / reject. Reason mandatory for revision and reject. Reject returns case to InProgress; revision to RevisionRequested (notify Lab). **Reject if `versionId` is not the latest → 409.**
- **AC**: outdated version decision → 409; rejected design is never deleted; history has actor + timestamp + reason.
- **Test**: lab submits v1, then submits v2 while case is still DesignSubmitted → Doctor decision on v1 fails with 409, decision on v2 succeeds.

### W5.4 Complete and cancel (REV-12…15, CAN-01…07) — WS3
- **Dep**: W5.3
- `POST /cases/{id}/complete` (Approved only, radiology not outstanding); `POST /cases/{id}/cancel` with reason enum, `Other` requires text; stored per PROJECT §6; history; notify.
- **AC**: Admin cancel → 403; no files/history deleted; Completed/Cancelled are terminal; a cancelled case leaves the radiology queue.

---

## PHASE 6 — Dashboards, search, overdue, notifications

### W6.1 Notifications (NOT-01…05) — WS2
- **Dep**: events above
- Centralized `INotificationService`; list mine, mark read; case link only if still permitted.
- **AC**: each event in PROJECT §7.9 creates notifications for the correct recipients only.

### W6.2 Overdue — WS5
- **Dep**: W3.2
- Overdue computation (PROJECT §7.7) used by dashboards; background job (`IHostedService`, daily) creates one overdue notification per case per day max.
- **AC**: completed/cancelled cases never overdue; no duplicate spam.

### W6.3 Dashboards (DASH-01…05) — WS5
- **Dep**: W6.2
- `GET /dashboard` returns role-specific payload (PROJECT §8). Doctor "Active" excludes DesignSubmitted and RevisionRequested.
- **Test**: counts are disjoint and correct for a seeded data set.

### W6.4 Search (DASH-09…11) — WS2
- **Dep**: W3.6
- `GET /search?q=` by case id or patient name, filtered by role visibility.
- **AC**: Radiology only finds queue cases; Lab finds non-Draft; no leakage in result counts.

---

## PHASE 7 — Secretary: appointments, summaries, payments

### W7.1 Appointments (FR-APT-01…07) — WS5
- **Dep**: W2.1, W1.3
- Create/confirm/reschedule/cancel (Secretary); Doctor sees own schedule; validate patient exists, doctor active with role Doctor, future date and 30-min grid (both in clinic-local time), no conflict; history event per change (`AppointmentHistoryEvent`).
- **AC**: double-booking same doctor+slot → 409 even under concurrent requests (filtered unique index; catch the violation and show a friendly "slot taken" message); cancelled slot becomes free; Secretary cannot touch clinical data.

### W7.2 Auto case-progress summary (FR-APT-08) — WS5
- **Dep**: W7.1, W3.6
- `GET /appointments/{id}/summary` computed on demand per PROJECT §9. Doctor and Secretary only; no clinical text/files.
- **AC**: no write endpoint exists for summaries; Secretary response contains no findings or file info.

### W7.3 Payments (FR-PAY-01…08) — WS5
- **Dep**: W2.1
- Record payment (Secretary): amount > 0, date ≤ now, method, status Paid, optional case (same patient). List/view. Status change to Refunded/Voided and amount correction with mandatory note → `PaymentHistoryEvent`. No delete. No gateway.
- **AC**: creating an appointment never creates a payment; every correction preserved in history; Doctor/Lab/Radiology cannot record.

---

## PHASE 8 — Hardening and delivery

### W8.1 Security review — WS1
- Verify every endpoint against the PROJECT §4 matrix with an automated test that loops roles × actions and asserts success vs 403 (redirect to login when anonymous).
- Verify file endpoints cannot be reached by guessing ids (404 for non-visible).
- Rate-limit login; secure headers; no secrets in repo (check the committed `appsettings*.json` for real connection-string credentials).

### W8.2 Integration test scenarios (end-to-end) — ALL
1. Happy path: Doctor creates case (no radiology) → submit → Lab start → upload design → submit → Doctor approves → complete.
2. Radiology path: case requiring radiology submitted to lab **before** radiology uploads → radiology uploads later → leaves queue → case status unchanged.
3. Revision path: revise → lab uploads v2 → doctor decision on v1 fails with 409 → approve v2.
4. Cancellation: each reason; `Other` without text fails; admin cancel fails.
5. Secretary path: patient → appointment conflict → summary → payment → correction history.
6. Admin: last-admin protection; deactivated user locked out.

### W8.3 Documentation — WS1
- README: how to run, user-secrets, migrations, seed admin; Swagger enabled in dev; export Postman/OpenAPI file.
- Update STATE.md final status.

---

## Where each workstream starts (parallel plan)
- **WS1**: finish the W0.x audit and publish the interface stubs (PROJECT §14.5) → W1.1 → W1.2 → W1.3 → W1.4; integrates and creates migrations; later W8.1/W8.3.
- **WS2**: W2.1 → W2.2 → W2.3 / W2.4; then W3.6, W6.1, W6.4.
- **WS3**: write the transition table, `ICaseWorkflowService` and its table-driven tests (W3.5 needs no database) → W3.2 → W3.4 → W5.3 → W5.4 → W4.2.
- **WS4**: W3.1 → W3.3 → W4.1; meanwhile build and unit-test the design-version logic (W5.2) so it is ready when W3.4 lands; then W5.1 → W5.2.
- **WS5**: W7.3 (needs only W2.1) → W7.1 → W7.2; unit-test the overdue calculation, summary builder and dashboard counts early (pure logic); W6.3 last.
- **Critical path**: W3.2 → W3.3 → W3.4 → W5.1 → W5.2 → W5.3 → W5.4. WS3 and WS4 hand work to each other along it, so they agree on the interfaces first and merge small PRs often.

---

## Task template (copy for new tasks)
```
### Wx.y Title — WSn
- Dep:
- Scope:
- AC:
- Test:
```
