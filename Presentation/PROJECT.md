# DENTIGO — Project Reference (PROJECT.md)

> Single source of truth for building Dentigo — an **ASP.NET Core MVC** application on Clean Architecture, built by a **team of five**. Read this first, then `WORK_ORDER.md` (what to build, in dependency order), then `STATE.md` (where we are now). Team and Git rules are in §14.
> If you use an AI coding agent, you can rename this file to `CLAUDE.md`.

---

## 0. How the three files work together

| File | Purpose | Who edits it |
|---|---|---|
| `PROJECT.md` | Rules, model, permissions, workflow. Stable. | Only when the SRS or an agreed decision changes (log it in STATE.md §Decisions; via a PR the integrator approves) |
| `WORK_ORDER.md` | Ordered tasks with acceptance criteria | Rarely; tick progress in STATE.md instead |
| `STATE.md` | Live progress, decisions, blockers | After every finished task |

---

## 1. What Dentigo is

A web-based **Dental Case Quality & Treatment Management System**. A **Doctor** creates a Dental Case (one patient + one tooth), optionally requires **Radiology**, submits it to a **Lab** that uploads dental designs; the Doctor reviews/approves/requests revision; the case ends Completed or Cancelled. A **Secretary** manages patients, appointments and payment records received at the clinic. An **Administrator** manages staff accounts and monitors cases (read-only).

- Stack: **ASP.NET Core MVC** (Razor views, project `Dentigo.Presentation`, .NET 10), **EF Core + SQL Server**, **Clean Architecture**, cookie authentication. (SRS §1.5 says "Web API"; the repository is MVC — see R12.)
- UI follows the Figma designs and SRS Appendix C. Every feature ships with its controller actions, view models and Razor views.
- **No AI, no online payments, no email/SMS, no patient login.**

---

## 2. Source priority and reconciliations (IMPORTANT)

Sources: (1) `Dentigo_SRS_Shahd.pdf` v1.4 — behavior and rules; (2) `Dentigo_Diagrams_Shahad.pdf` v1.3 — logical model; (3) `DataBaseDesign.pdf` — EF Core baseline.
When they disagree, the newest SRS wins. The DB guide was written **before** Secretary/Appointment/Payment were added, so it is extended here.

| # | Conflict found in the documents | Resolution used in this project |
|---|---|---|
| R1 | DB guide has 11 entities and 4 roles; SRS v1.4 adds Secretary, Appointment, Payment | **Use 16 entities and 5 roles** (see §6) |
| R2 | Diagrams say Secretary "prepares" case summaries; SRS v1.4 says the system generates them automatically | **Auto-generated, computed on demand, never stored, Secretary never writes it** |
| R3 | Appointment.DoctorId nullable in ERD; FR-APT-07 says every appointment has an assigned Doctor | **DoctorId required** |
| R4 | SRS §7.1 lists 4 roles, §2.3/USER-01 list 5 | **5 roles** (Secretary included) |
| R5 | Appendix A says only Doctor edits basic patient details; PAT-02 lets Secretary update name/phone | **Doctor and Secretary may edit patient basic info; clinical findings Doctor-only** |
| R6 | SRS requires traceability (FR-APT-06, FR-PAY-06/08, PAT-10) but the ERD has no history tables for appointments, payments or clinical-finding updates | **Add `AppointmentHistoryEvent`, `PaymentHistoryEvent`, `ClinicalFindingRevision`** |
| R7 | "Required radiology files" quantity is undefined | **Radiology complete = ≥1 `RadiologyImage` AND ≥1 `RadiologyReport`** |
| R8 | Re-entering the radiology queue needs state | **Add `DentalCase.RadiologyStatus` (NotRequired / Required / Submitted)** as suggested in Diagrams §8 |
| R9 | SRS footer says v1.2, cover says v1.4 | Treat v1.4 as current |
| R10 | Appointment slot length undefined | **30-minute slots, configurable** (`Appointments:SlotMinutes`) |
| R11 | Tooth numbering system undefined | **FDI two-digit notation (11–18, 21–28, 31–38, 41–48)**, validated; stored as string |
| R12 | SRS §1.5 and DB guide §7 say ASP.NET Core **Web API** (`Dentigo.API`); the repository is an **MVC** app (`Dentigo.Presentation`) | **MVC + cookie auth** (§3). Confirmed as D15; the supervisor still has to accept the SRS wording change (STATE §3 Q5); the layering rules do not change |
| R13 | Diagrams §6.1 and §7.1 treat missing radiology files as a validation error / put radiology before the Quality Gate | **SRS v1.4 wins**: radiology never blocks lab submission (CASE-06/08) |
| R14 | DB guide §2 says payments are out of MVP scope; DB guide §8 splits work for two developers | **Superseded**: payments are in scope (SRS §8.1); work is split across five workstreams (§14) |
| R15 | SRS Appendix A has no Secretary column; SRS §7.1 lists 4 roles | **§4 below is the authoritative 5-role matrix** |
| R16 | A Cancelled case could stay in the Radiology queue, or be visible to the Lab although it never reached the lab | **Queue and Lab visibility exclude them** (§4, §7.5) |
| R17 | Summary scope ("relevant to the appointment") undefined | **Linked case if set, otherwise the patient's non-terminal cases** (§9) |
| R18 | Dates are stored UTC but slots, "future date" and overdue are clinic-local concepts | **Clinic time zone from configuration** (§3) |

If any resolution is wrong for your supervisor, change it here **and** log it in `STATE.md` before touching code.

---

## 3. Architecture

```
Dentigo.slnx   (net10.0)
├─ Dentigo.Domain          Entities/, Enums/, domain exceptions. No EF/SQL dependency.
├─ Dentigo.Application     Use cases/services, DTOs, interfaces, validators, workflow + permission rules.
├─ Dentigo.Infrastructure  DbContexts/ (ApplicationDbContext), Configurations/, Migrations/, BusinessLogic/ (service implementations), file storage, password hashing.
└─ Dentigo.Presentation    ASP.NET Core MVC: Controllers/, Models/<Module>/ (view models), Views/<Module>/, wwwroot/, Program.cs (auth wiring, DI composition, middleware).
```

These folder names already exist in the repository — keep them. Dependency direction: Presentation → Application → Domain; Infrastructure → Application → Domain. Presentation references Infrastructure only to register DI.

Conventions:
- Singular PascalCase entities; FK = `<Principal>Id`; collections plural. `int` identity PKs. `DateTime` stored as UTC. The clinic's local time zone (`Clinic:TimeZoneId`) drives the 30-minute slot grid, "future / not in the future" checks and overdue evaluation; convert only at the edges through `IClock`.
- Fluent API only, one `IEntityTypeConfiguration<T>` per entity in `Infrastructure/Configurations`. No EF attributes in Domain.
- Enums stored as strings via `HasConversion<string>()` with max length.
- **All FKs `DeleteBehavior.Restrict`.** No hard deletes of users, patients, cases, files, history, appointments, payments.
- Authentication: **cookie authentication** with claims `NameIdentifier`, `Role`, `Email`; passwords hashed with `PasswordHasher` (PBKDF2) or BCrypt — never plaintext; no ASP.NET Identity UI/tables. Fallback authorization policy = authenticated user; `AutoValidateAntiforgeryToken` on every POST; the cookie is re-validated against `IsActive` on each request (W1.1).
- **All business rules and authorization are enforced in the Application layer.** Controllers stay thin. View models validate form shape only (DataAnnotations / custom attributes such as `DateOnOrAfterAttribute`) and are never the only check; hiding a button by role is a convenience, not security.
- Errors: form posts redisplay the view with **every** missing/invalid field listed (SRS CASE-07); unexpected errors show an error page without stack trace; JSON/AJAX actions return RFC 7807 `ProblemDetails`.
- Connection string via user-secrets/env vars. Never commit credentials.
- One integrator owns `ApplicationDbContext` + migrations (§14.4). Nobody else runs `Add-Migration`.

---

## 4. Roles and permissions (backend-enforced)

Roles: `Doctor`, `Secretary`, `LabTechnician`, `RadiologyUser`, `Administrator`. No custom roles. Patient is **not** a user.

| Function | Doctor | Secretary | Lab Tech | Radiology | Admin |
|---|---|---|---|---|---|
| Login | ✔ | ✔ | ✔ | ✔ | ✔ |
| View patients | ✔ | ✔ | only case-necessary info | only case-necessary info | read-only (monitoring) |
| Register patient | ✔ | ✔ | ✘ | ✘ | ✘ |
| Edit patient name/phone | ✔ | ✔ | ✘ | ✘ | ✘ |
| Clinical findings / teeth | ✔ | ✘ | ✘ | ✘ | ✘ |
| Treatment plans / procedures | ✔ | ✘ | ✘ | ✘ | ✘ |
| Create Dental Case | ✔ | ✘ | ✘ | ✘ | ✘ |
| Mark radiology required / additional | ✔ | ✘ | ✘ | ✘ | ✘ |
| Submit case to Lab | ✔ | ✘ | ✘ | ✘ | ✘ |
| Upload clinical files | ✔ | ✘ | ✘ | ✘ | ✘ |
| View radiology images/reports | ✔ | ✘ | **✘ never** | ✔ queue cases | ✘ (no file access) |
| Upload radiology | ✘ | ✘ | ✘ | ✔ queue cases | ✘ |
| View lab instructions/case info | ✔ | ✘ | ✔ | only what identifies the case | read-only |
| Upload / submit / resubmit design | ✘ | ✘ | ✔ | ✘ | ✘ |
| View design versions | ✔ | ✘ | ✔ | ✘ | read-only |
| Approve / revise / reject design | ✔ | ✘ | ✘ | ✘ | ✘ |
| Complete case | ✔ | ✘ | ✘ | ✘ | ✘ |
| Cancel case (reason required) | ✔ | ✘ | ✘ | ✘ | ✘ |
| Case history | full (accessible cases) | ✘ | lab-related only | radiology-related only | full, read-only |
| Appointments (create/confirm/reschedule/cancel) | view own schedule | ✔ | ✘ | ✘ | ✘ |
| Case-progress summary | ✔ generated for them | ✔ view | ✘ | ✘ | ✘ |
| Record / view payments | ✘ (view only if authorized) | ✔ | ✘ | ✘ | ✘ |
| Manage users / roles / activate | ✘ | ✘ | ✘ | ✘ | ✔ |
| Search | cases + patients | patients | permitted cases | queue cases | all cases |

Case visibility for non-Doctor roles:
- **Lab**: cases with status ≠ Draft **that were submitted to the lab at least once** (a `CaseSubmittedToLab` history event exists): Submitted, InProgress, DesignSubmitted, RevisionRequested, Approved, Completed, and Cancelled-after-submission. Completed/Cancelled are read-only. A case cancelled while still Draft is never visible to the Lab.
- **Radiology**: only cases with `RadiologyStatus = Required` **and** `Status` ∉ {Cancelled, Completed} (the active queue).
- **Secretary**: no case access; only the generated summary and appointment/payment links.
- **Admin**: all cases, read-only, no file download of radiology (view metadata only).

Admin rules: cannot create/edit clinical data, approve, request revision, change status, cancel, delete history. **Protect last active Administrator** (cannot deactivate or change role if it leaves zero active admins). Accounts are never deleted. Deactivated users cannot log in.

---

## 5. Enums

```
UserRole              Doctor, Secretary, LabTechnician, RadiologyUser, Administrator
DentalCaseStatus      Draft, Submitted, InProgress, DesignSubmitted, RevisionRequested, Approved, Completed, Cancelled
RadiologyStatus       NotRequired, Required, Submitted
FileCategory          Clinical, RadiologyImage, RadiologyReport, DentalDesign, OtherPermittedFile
DesignReviewStatus    PendingReview, Approved, RevisionRequested, Rejected
CancellationReasonType CreatedByMistake, WrongPatient, DuplicateCase, TreatmentNoLongerRequired, Other   (form input only, not stored as an entity)
AppointmentStatus     Scheduled, Confirmed, Completed, Cancelled, NoShow
PaymentMethod         Cash, Card, Other
PaymentStatus         Paid, Refunded, Voided
```

---

## 6. Data model (16 entities)

`*` = required, `?` = nullable. Strings are `nvarchar`.

**User** — UserId PK; FullName(150)*; Email(254)* **unique**; PasswordHash*; Role*; IsActive*; CreatedAt*.

**Patient** — PatientId PK; FullName(150)*; PhoneNumber(30)?; CreatedAt*; UpdatedAt?.

**Tooth** — ToothId PK; PatientId FK*; ToothNumber(10)*; Notes(max)?. Unique(PatientId, ToothNumber).

**ClinicalFinding** — ClinicalFindingId PK; PatientId*; ToothId*; DentalCaseId?; Description(max)*; CreatedByUserId*; CreatedAt*; UpdatedAt?. (Updates are traceable through `ClinicalFindingRevision`.)

**ClinicalFindingRevision** — ClinicalFindingRevisionId PK; ClinicalFindingId*; PreviousDescription(max)*; ChangedByUserId*; ChangedAt*. Append-only.

**TreatmentPlan** — TreatmentPlanId PK; PatientId*; Name(150)*; Description?; CreatedByUserId*; CreatedAt*.

**Procedure** — ProcedureId PK; TreatmentPlanId*; Name(150)*; Description?; SequenceNumber*; DentalCaseId? (the link lives **here only**, not on DentalCase).

**DentalCase** — DentalCaseId PK; PatientId*; ToothId*; CreatedByUserId*; TreatmentName(150)*; Description?; DoctorInstructions?; Status*; RequiresRadiology*; RadiologyStatus*; ExpectedDueDate?; CreatedAt*; UpdatedAt?; CancellationReason(max)? (stored as the reason name, or `Other: <text>`).

**CaseFile** — CaseFileId PK; PatientId*; DentalCaseId*; ToothId?; UploadedByUserId*; FileName(255)*; FileType(20)*; FileSize bigint*; StoragePath*; FileCategory*; UploadedAt*. Bytes live in file storage, metadata in SQL.

**DesignVersion** — DesignVersionId PK; DentalCaseId*; CaseFileId* (unique); SubmittedByUserId*; VersionNumber*; ReviewStatus*; SubmittedAt*; ReviewReason?. Unique(DentalCaseId, VersionNumber).

**CaseHistoryEvent** — CaseHistoryEventId PK; DentalCaseId*; ActorUserId?; EventType(100)*; Description*; PreviousStatus(50)?; NewStatus(50)?; RelatedFileId?; RelatedDesignVersionId?; Reason?; CreatedAt*. Append-only.

**Notification** — NotificationId PK; RecipientUserId*; DentalCaseId?; NotificationType(100)*; Message*; CreatedAt*; IsRead*.

**Appointment** — AppointmentId PK; PatientId*; DoctorId* (User with role Doctor); CreatedByUserId*; AppointmentDate datetime*; Status*; DentalCaseId?; Notes?; CancellationReason?; CreatedAt*; UpdatedAt?; UpdatedByUserId?.
Conflict rule: no two appointments for the same DoctorId and AppointmentDate with Status ∈ {Scheduled, Confirmed} (filtered unique index + service check).

**AppointmentHistoryEvent** — AppointmentHistoryEventId PK; AppointmentId*; ActorUserId*; EventType(100)* (Created, Confirmed, Rescheduled, Cancelled, StatusChanged); PreviousStatus?; NewStatus?; PreviousDate?; NewDate?; Note?; CreatedAt*.

**Payment** — PaymentId PK; PatientId*; DentalCaseId?; RecordedByUserId*; Amount decimal(18,2)* (> 0); PaymentDate*; Method*; Status*; Notes?; CreatedAt*; UpdatedAt?; UpdatedByUserId?.

**PaymentHistoryEvent** — PaymentHistoryEventId PK; PaymentId*; ActorUserId*; EventType(100)* (Recorded, Refunded, Voided, Corrected); PreviousStatus?; NewStatus?; PreviousAmount?; NewAmount?; Note*; CreatedAt*.

### Relationships (all Restrict)
ClinicalFinding 1—* ClinicalFindingRevision · Patient 1—* Tooth, DentalCase, ClinicalFinding, TreatmentPlan, Appointment, Payment · Tooth 1—* DentalCase, ClinicalFinding · TreatmentPlan 1—* Procedure · Procedure *—0..1 DentalCase · DentalCase 1—* CaseFile, DesignVersion, CaseHistoryEvent, Notification, ClinicalFinding(optional) · DentalCase 0..1—* Appointment, Payment · CaseFile 1—0..1 DesignVersion · User 1—* (created/uploaded/submitted/recorded/actor/recipient relations above) · Appointment 1—* AppointmentHistoryEvent · Payment 1—* PaymentHistoryEvent.

### Integrity rules the DB cannot enforce alone (validate in backend)
1. `DentalCase.ToothId` must belong to `DentalCase.PatientId` (optionally also composite FK Tooth(ToothId, PatientId)).
2. `ClinicalFinding` patient/tooth/case must be consistent.
3. `CaseFile.PatientId/ToothId` must match its DentalCase.
4. `Appointment.DoctorId` user must have role Doctor and be active.
5. Procedure's DentalCase must belong to the same patient as the TreatmentPlan.

---

## 7. Dental Case workflow

### 7.1 Status transitions (backend validates actor + current status every time)

| From | To | Who | Condition |
|---|---|---|---|
| (new) | Draft | Doctor | Valid patient+tooth+required fields |
| Draft | Submitted | Doctor | **Quality Gate passes** (radiology files NOT required) |
| Submitted | InProgress | LabTech | Lab starts work |
| InProgress | DesignSubmitted | LabTech | ≥1 uploaded design version submitted for review |
| DesignSubmitted | Approved | Doctor | Reviewed version is the **latest** |
| DesignSubmitted | RevisionRequested | Doctor | Reason required; latest version |
| DesignSubmitted | DesignSubmitted | LabTech | Lab submits a newer design version; older version can no longer be decided |
| DesignSubmitted | InProgress | Doctor (Reject) | Reason required; latest version; returns to lab |
| RevisionRequested | InProgress | LabTech | Lab starts rework |
| Approved | Completed | Doctor | Completion conditions met (see 7.3) |
| Draft/Submitted/InProgress/DesignSubmitted/RevisionRequested/Approved | Cancelled | Doctor | Reason required; `Other` needs text |

Completed and Cancelled are terminal. **Approved ≠ Completed.** Submitting a design ≠ completing the case.

### 7.2 Quality Gate (on Draft → Submitted)
The gate passes only when ALL of these hold: patient exists; tooth exists and belongs to that patient; `TreatmentName` is present; `DoctorInstructions` is present; at least one case file of category `Clinical` or `OtherPermittedFile` is attached (this is the interpretation of "laboratory-required files" — the SRS does not define it further). Return **all** failures at once. Missing radiology files **never** fail the gate (may add a non-blocking warning).

### 7.3 Completion conditions
Status is Approved; the latest DesignVersion has `ReviewStatus = Approved`; and radiology is not outstanding (`RadiologyStatus` ≠ `Required`). If radiology is still `Required`, reject completion with a clear message.

### 7.4 Cancellation
Doctor only. Reason ∈ {CreatedByMistake, WrongPatient, DuplicateCase, TreatmentNoLongerRequired, Other}; `Other` requires non-empty text. Nothing is deleted. Record reason, user, timestamp in history. Allowed from any non-terminal status.

### 7.5 Radiology (independent of case status)
- `RequiresRadiology=true` at creation → `RadiologyStatus=Required` (case is in queue even while Draft or already in the lab).
- Radiology User uploads images and report. When ≥1 `RadiologyImage` **and** ≥1 `RadiologyReport` exist for the current request → `RadiologyStatus=Submitted`, case leaves queue, history event, notify doctor. **Case status does not change.**
- Doctor may request additional radiology later → `RadiologyStatus=Required` again (re-enter queue); older files are kept; "current request" counts only files uploaded after the request timestamp.
- Lab never sees radiology files/reports/history.
- Cancelling a case takes it out of the queue (the `RadiologyStatus` value is kept for history). A Completed case can never still be `Required` (§7.3).

### 7.6 Design versions and review
- Each lab upload creates a new `DesignVersion` (VersionNumber = max+1 per case), never overwriting.
- Decisions apply only to the latest version; backend rejects decisions on outdated versions (409 Conflict).
- Revision/reject requires a reason; recorded in `DesignVersion.ReviewReason`/`ReviewStatus` and history.
- Revision/reject returns case to the lab; new upload creates a new version.

### 7.7 Overdue
Overdue = `ExpectedDueDate` exists AND date passed AND case not in {Completed, Cancelled} (and, for the Lab view, no design pending/approved yet). No separate review deadline.

### 7.8 History events (append-only, no edit/delete API)
CaseCreated, CaseUpdated, FileUploaded, RadiologyRequired, RadiologyFilesSubmitted, AdditionalRadiologyRequested, CaseSubmittedToLab, LabStarted, DesignUploaded, DesignSubmitted, DesignApproved, RevisionRequested, DesignRejected, CaseCompleted, CaseCancelled. Each with actor, timestamp, status change, related file/version, reason where applicable.
Visibility: Doctor/Admin = all; Lab = lab-related (lab/design/status events, no radiology events); Radiology = radiology events only.

### 7.9 Notifications (in-app only)
| Event | Recipient |
|---|---|
| Design submitted for review / new version | The case's Doctor (CreatedByUserId) |
| Revision requested / rejected | Lab Technicians |
| Radiology required | Radiology Users |
| Radiology files submitted | The case's Doctor |
| Case completed | Case Doctor (+ Lab Technicians who worked on it) |
| Case overdue | Case Doctor; Admins |
Each case-related notification carries `DentalCaseId`; opening it re-checks permission.

---

## 8. Dashboards and search

- **Doctor**: Active Cases = Draft + Submitted + InProgress + Approved (**excludes** DesignSubmitted and RevisionRequested); DoctorReview = DesignSubmitted; RevisionRequested; Completed (all-time); recent cases. Counts are separate.
- **Lab**: In-progress, **Designs Submitted** (not "Completed"), revision requests with reasons, overdue. No Materials section.
- **Radiology**: queue (RadiologyStatus=Required) with upload status.
- **Admin**: system-wide counts, overdue monitoring, read-only.
- **Secretary**: today's/upcoming appointments, recent payments.
- **Search**: by DentalCaseId and patient name; results filtered by role visibility.

---

## 9. Appointments, summaries, payments

- Secretary creates/confirms/reschedules/cancels appointments for registered patients with an active Doctor. Slot validation (30-min grid, in the future), conflict check. Every change → `AppointmentHistoryEvent`.
- Doctor and Secretary can view permitted schedules (Doctor: own appointments).
- **Case-progress summary** (`GET /appointments/{id}/summary`): computed from the appointment's linked case if `DentalCaseId` is set, otherwise from all of the patient's cases whose status is not Completed/Cancelled — per case: case id, tooth number, treatment name, status, radiology status, latest design review status, due date/overdue flag, last status-change date. **No clinical finding text, no files.** Doctor and Secretary can read it. Nothing is stored or manually authored.
- **Payments**: record only after money received at the clinic. Amount > 0, date not in the future, method, status `Paid` at creation. Corrections: only Secretary/authorized staff via status change to `Refunded`/`Voided` or amount correction with mandatory note; each creates `PaymentHistoryEvent`. Booking an appointment never creates a payment. No gateway.

---

## 10. Files

- Allowed: PDF, JPG, PNG, STL, OBJ. Max **25 MB** per file. Validate extension **and** content signature where possible, size, and category-by-role (Lab → DentalDesign only; Radiology → RadiologyImage/Report only; Doctor → Clinical/OtherPermittedFile).
- Save to storage first, register `CaseFile` row only after success; failed upload leaves no valid record (clean up orphan bytes).
- Never overwrite: store as `{caseId}/{category}/{guid}{ext}`.
- Download/preview endpoints re-check role and case visibility on every request. Lab: never radiology categories.
- MVC upload plumbing: bind with `IFormFile`; raise the default request limits explicitly to just above 25 MB (`RequestSizeLimit` / `RequestFormLimits` and Kestrel `MaxRequestBodySize`) so our validator enforces the 25 MB rule with a friendly message instead of the server failing; stream to storage; never trust the client file name or content type.

---

## 11. Route / action outline (MVC controllers)

Each line is a controller action: GET actions return Razor views; writes are form POSTs followed by a redirect (`PATCH`/`PUT` below express intent — HTML forms post with `POST` and a named action). `GET /dashboard`, `/search`, `/notifications` may also expose JSON for AJAX. Paths are relative to the site root (no `/api` prefix); "endpoint" in other files means controller action.

```
POST   /auth/login               POST /auth/logout        GET /auth/me
GET/POST/PUT   /users            PATCH /users/{id}/role   PATCH /users/{id}/active           (Admin)
GET/POST/PUT   /patients         GET /patients?search=
GET/POST/PUT   /patients/{id}/teeth
GET/POST/PUT   /patients/{id}/findings
GET/POST/PUT   /treatment-plans  + /{id}/procedures
POST   /cases                    GET /cases  GET /cases/{id}   PUT /cases/{id}
POST   /cases/{id}/submit        POST /cases/{id}/complete     POST /cases/{id}/cancel
POST   /cases/{id}/radiology/request-additional
GET    /cases/{id}/history       GET /cases/{id}/files   POST /cases/{id}/files
GET    /files/{id}/download
GET    /radiology/queue          POST /cases/{id}/radiology/files
GET    /lab/cases                POST /cases/{id}/lab/start
POST   /cases/{id}/designs       POST /cases/{id}/designs/{versionId}/submit   GET /cases/{id}/designs
POST   /cases/{id}/designs/{versionId}/approve | request-revision | reject
GET    /dashboard                GET /search?q=
GET    /notifications            PATCH /notifications/{id}/read
GET/POST /appointments           PATCH /appointments/{id}/confirm | reschedule | cancel
GET    /appointments/{id}/summary
GET/POST /payments               PATCH /payments/{id}/status | correct
```

Outcomes (HTTP status for JSON/AJAX calls; the equivalent behaviour for page actions): 400 validation → form redisplayed with every error listed; 401 → redirect to login; 403 → Access Denied page; 404 not found **or not visible** (don't leak existence) → Not Found page; 409 workflow/version conflict → clear error message and **no state change**.

---

## 12. Out of scope (do not build)
AI features, patient accounts/self-registration, custom roles, online payments/gateway, invoices/accounting, cost estimates, patient consent, email/SMS, physical delivery tracking, hard delete of cases/history, complex radiology state machine, advanced analytics, pixel-perfect polish beyond SRS Appendix C.

---

## 13. Definition of done (every task)
1. Builds with zero warnings you introduced; no unused code.
2. Backend authorization + validation present and tested (at least one allowed and one denied case per action).
3. History/notification side effects implemented where §7.8–7.9 require them.
4. Screens: controller + view model + Razor view with server-side **and** client-side validation (`_ValidationScriptsPartial`), anti-forgery on POST, loading/empty/success/error states (SRS §3.1).
5. No rule in this file violated; if a rule must change, update PROJECT.md + log in STATE.md first.
6. PR opened per §14, reviewed by one teammate, build green, no shared file touched without the integrator.
7. STATE.md updated (your workstream's rows only).

---

## 14. Team workflow (five people)

### 14.1 Workstreams (proposal P2 in STATE.md — confirm owners there)
| WS | Scope | Tasks (WORK_ORDER) | Branch |
|---|---|---|---|
| WS1 Platform & Admin (integrator) | solution, entities/config audit, DbContext, migrations, auth, users, seed, shared layouts, security review | W0.x, W1.x, W8.1, W8.3 | `feature/platform-module` |
| WS2 Patients & Clinical | patients, teeth, findings, treatment plans, case history reads, notifications, search | W2.x, W3.6, W6.1, W6.4 | `feature/patients-module` (exists) |
| WS3 Case core & Doctor | create/update case, Quality Gate, workflow engine, doctor review, complete, cancel, additional radiology, doctor screens | W3.2, W3.4, W3.5, W4.2, W5.3, W5.4 | `feature/doctor-module` (exists) |
| WS4 Files, Radiology & Lab | file storage, case files, radiology queue/upload, lab work, design upload | W3.1, W3.3, W4.1, W5.1, W5.2 | `feature/lab-radiology-module` |
| WS5 Secretary & Monitoring | appointments, auto summary, payments, overdue, dashboards | W6.2, W6.3, W7.x | `feature/secretary-module` |

Each workstream builds the screens for its own role (Doctor dashboard → WS3, Lab/Radiology dashboards → WS4, Secretary → WS5, Admin → WS1); WS5 owns the shared counting queries.

### 14.2 Git rules
- Repo: `farouk-yasser/Dentigoo`. It currently has **no `main`** (default branch is `feature/patients-module`). Create `main` from the agreed baseline, make it the default and protect it: PR required, 1 approval, green build (P1).
- One branch per workstream; add short-lived `feature/<ws>-<task>` branches for big tasks. Merge `main` into your branch before every push (`git pull origin main`). Never push to someone else's branch; never force-push shared branches.
- PR title starts with the task id (`W3.4 Quality Gate`). Reviewer = a teammate from another workstream.
- Add only files you own. Never copy a whole project folder over the repo; never commit `bin/`, `obj/`, `.vs/`, `*.user`.

### 14.3 Shared files (change only through the integrator)
`Program.cs`, `appsettings*.json`, every `*.csproj`, `Dentigo.slnx`, `Infrastructure/DbContexts/*`, `Infrastructure/Migrations/*`, `Views/_ViewImports.cshtml`, `Views/_ViewStart.cshtml`, `Views/Shared/*` (layouts, `_ValidationScriptsPartial`, `Error`), `HomeController`, `Models/ErrorViewModel.cs`.
To keep `Program.cs` conflict-free, each module registers itself with one extension method (`services.Add<Module>Module()`); `Program.cs` gets one line per module.

### 14.4 Database change protocol
1. Entities and configurations follow PROJECT §6 exactly; the workstream that owns the feature changes them in its own branch/PR.
2. **Nobody runs `migrations add` in a feature branch.** After the PR is merged to `main`, the integrator creates one migration with a PascalCase name (e.g. `AddAppointmentTables`), reviews the generated code for cascades, and pushes it.
3. Never delete, rename or edit a migration that has been merged.
4. After pulling a migration: `dotnet ef database update` against your own local SQL Server database (connection string in user-secrets).

### 14.5 Interface first
Before feature work, WS1/WS3/WS4 publish compiling interface stubs in `Dentigo.Application`: `ICurrentUser`, `IClock`, `ICaseAccessService`, `ICaseWorkflowService`, `IFileStorage`, `INotificationService`, `ICaseHistoryWriter`. Other workstreams code against them. Nobody sets `DentalCase.Status` directly — only `ICaseWorkflowService` does.

### 14.6 Folder conventions per module
`Controllers/<Module>Controller.cs` · `Models/<Module>/` (view models — the repo has a `Models` folder and no `ViewModels` folder) · `Views/<Module>/` · `Application/<Module>/` · `Infrastructure/BusinessLogic/<Module>/`. Namespaces mirror folders.

### 14.7 STATE.md etiquette
Edit only your workstream's rows; add decisions/questions at the bottom of their tables; a PR that rewrites other people's rows is rejected.
