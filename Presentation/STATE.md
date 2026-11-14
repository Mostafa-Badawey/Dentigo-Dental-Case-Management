# DENTIGO — Project State (STATE.md)

> Live tracker for a **team of five**. Update only **your own workstream's rows** (PROJECT §14.7). Rules are in `PROJECT.md`, tasks in `WORK_ORDER.md`.

**Last updated:** 2026-11-14
**Current phase:** Phase 0 mostly present in the repo (not yet audited against PROJECT §6); Patients and Doctor modules started on their own branches
**Next task:** per workstream — see §0 and WORK_ORDER "Where each workstream starts"
**Blockers:** repo has no `main` branch (P1); workstream owners not yet confirmed (P2); SRS wording still says Web API (Q5)

Status symbols: `[ ]` not started · `[~]` in progress · `[x]` done and verified against its AC

---

## 0. Team and branches (proposal P2 — fill in / confirm names)

| WS | Scope | Owner | Branch | Branch state |
|---|---|---|---|---|
| WS1 Platform & Admin (integrator) | foundation, auth, users, migrations | Farouk Yasser (proposed — repo owner) | `feature/platform-module` | not created |
| WS2 Patients & Clinical | patients, teeth, findings, plans, history, notifications, search | _name_ | `feature/patients-module` | exists |
| WS3 Case core & Doctor | case lifecycle, workflow engine, doctor review | Mariam | `feature/doctor-module` | pushed 2026-11-14 |
| WS4 Files, Radiology & Lab | files, radiology, lab | _name_ | `feature/lab-radiology-module` | not created |
| WS5 Secretary & Monitoring | appointments, summary, payments, overdue, dashboards | _name_ | `feature/secretary-module` | not created |

---

## 1. Task progress

(`[~]` items below were observed in the repo on 2026-11-14 but **not** verified against their AC.)

### Phase 0 — Foundation (WS1)
- [~] W0.1 Solution and projects — `Dentigo.slnx` + 4 projects exist and build; missing `Dentigo.Tests`, preview package to review (K2, K3)
- [~] W0.2 Enums and entities — folders exist; audit against 16 entities pending
- [~] W0.3 Fluent configurations — `Configurations/` exists; audit pending
- [~] W0.4 DbContext + `InitialCreate` migration — `DbContexts/` and six migrations exist (K1)
- [ ] W0.5 Cross-cutting infrastructure

### Phase 1 — Authentication and users (WS1)
- [ ] W1.1 Auth
- [ ] W1.2 Authorization policies
- [ ] W1.3 User management
- [ ] W1.4 Seed data

### Phase 2 — Patients, teeth, findings, plans (WS2)
- [~] W2.1 Patients — `PatientsController` + `Models/Patient` on `feature/patients-module`
- [ ] W2.2 Teeth
- [ ] W2.3 Clinical findings (+ revisions)
- [ ] W2.4 Treatment plans and procedures

### Phase 3 — Dental cases core
- [ ] W3.1 File storage service (WS4)
- [ ] W3.2 Create and update case (WS3)
- [ ] W3.3 Case files (WS4)
- [ ] W3.4 Quality Gate + submit to lab (WS3)
- [ ] W3.5 Workflow engine (WS3)
- [ ] W3.6 History and case read endpoints (WS2)

### Phase 4 — Radiology
- [ ] W4.1 Radiology queue and upload (WS4)
- [ ] W4.2 Additional radiology (WS3)

### Phase 5 — Lab and review
- [ ] W5.1 Lab work (WS4)
- [ ] W5.2 Design upload and submit (WS4)
- [~] W5.3 Doctor review (WS3) — Doctor screens/view models (`DoctorController`, `Views/Doctor`, decision/review/list view models, `DateOnOrAfterAttribute`) pushed on `feature/doctor-module`; builds; not yet run against the shared database or the workflow engine (K9)
- [ ] W5.4 Complete and cancel (WS3)

### Phase 6 — Dashboards, search, notifications
- [ ] W6.1 Notifications (WS2)
- [ ] W6.2 Overdue (WS5)
- [ ] W6.3 Dashboards (WS5 + each WS for its role's screen)
- [ ] W6.4 Search (WS2)

### Phase 7 — Secretary (WS5)
- [ ] W7.1 Appointments
- [ ] W7.2 Auto case-progress summary
- [ ] W7.3 Payments

### Phase 8 — Hardening
- [ ] W8.1 Security review (WS1)
- [ ] W8.2 End-to-end scenarios (ALL — one scenario per workstream)
- [ ] W8.3 Documentation (WS1)

---

## 2. Decisions log (agreed resolutions)

| ID | Decision | Source / reason | Date |
|---|---|---|---|
| D1 | 5 roles incl. Secretary; 16 entities | SRS v1.4 supersedes DB guide (11 entities / 4 roles) | 2026-11-06 |
| D2 | Case-progress summary auto-generated, computed on demand, never stored | SRS FR-APT-08 vs Diagrams §1.2 conflict | 2026-11-06 |
| D3 | `Appointment.DoctorId` required | FR-APT-07 vs ERD nullable | 2026-11-06 |
| D4 | Doctor and Secretary can edit patient name/phone | PAT-02 vs Appendix A | 2026-11-06 |
| D5 | Added `AppointmentHistoryEvent`, `PaymentHistoryEvent`, `ClinicalFindingRevision` | FR-APT-06, FR-PAY-06/08, PAT-10 need traceability | 2026-11-06 |
| D6 | Radiology complete = ≥1 image + ≥1 report in current request | "Required images" undefined | 2026-11-06 |
| D7 | `DentalCase.RadiologyStatus` (NotRequired/Required/Submitted) added | Diagrams §8; needed for queue re-entry | 2026-11-06 |
| D8 | 30-minute appointment slots (configurable) | Slot length undefined | 2026-11-06 |
| D9 | FDI tooth numbering (11–48) | Numbering system undefined | 2026-11-06 |
| D10 | Quality Gate = patient + tooth + treatment + instructions + ≥1 clinical/other file; radiology never blocks | SRS CASE-05/06/08, DB guide §6 | 2026-11-06 |
| D11 | Doctor "Active Cases" = Draft + Submitted + InProgress + Approved | SRS §3.2 only defines exclusions | 2026-11-06 |
| D12 | Lab may submit a newer design version while case is DesignSubmitted; only latest can be decided | REV-09/10 need a way for outdated versions to exist | 2026-11-06 |
| D13 | Cancellation reason stored in one column (`Other: <text>` for Other) | Keeps DB baseline column | 2026-11-06 |
| D14 | Procedure owns the Procedure→DentalCase link; no `DentalCase.ProcedureId` | DB guide §10 | 2026-11-06 |
| D15 | The application is **ASP.NET Core MVC** (`Dentigo.Presentation`), not a Web API (confirmed by Mariam) | The repo is MVC; SRS §1.5 still says Web API, so that wording must be aligned (Q5) | 2026-11-14 |

### Proposed — need team confirmation before they become decisions

| ID | Proposal | Reason |
|---|---|---|
| P1 | Create `main` as the protected integration branch and make it the default | The repo has no `main`; the default is `feature/patients-module` |
| P2 | Five workstreams WS1–WS5 (PROJECT §14.1); Farouk as integrator / migration owner | Parallel work without touching each other's files |
| P3 | Cookie authentication (instead of JWT) for the MVC app | JWT fits a Web API; MVC uses cookies + anti-forgery |
| P4 | Replace the six dev migrations with one `InitialCreate` once the 16-entity model is merged | Lowercase names/CS8981 warnings, repeated "drop" migrations; dev data only |
| P5 | View models live in `Presentation/Models/<Module>/`; move the Doctor view models from `Models/` root into `Models/Doctor/` and fix namespaces | The repo has `Models/Patient/` and no `ViewModels` folder |
| P6 | Lab never sees cases cancelled before submission; radiology queue excludes Cancelled/Completed (R16) | A cancelled case must not stay in a queue |
| P7 | Summary = linked case, else the patient's non-terminal cases (R17) | "Relevant to the appointment" was undefined |
| P8 | Clinic time zone in `Clinic:TimeZoneId` (e.g. `Egypt Standard Time`) used for slots, future-date and overdue checks (R18) | Dates are stored UTC |

Add new decisions as `D16, D17…` once a proposal is accepted. Any change to PROJECT.md rules must appear here first.

---

## 3. Open questions for supervisor (ask once, then record answer as a decision)
1. Is D6 (≥1 image + ≥1 report) acceptable, or is a fixed number of images expected?
2. Is FDI numbering acceptable or does the clinic use Universal (1–32)?
3. Should Radiology users keep read access to a case's radiology history after it leaves the queue? (Current: no, per RAD-02/HIST-05.)
4. Does the Lab see Cancelled cases (read-only)? (Current: yes, only if they were submitted first — P6.)
5. SRS §1.5 specifies an ASP.NET Core Web API; the team is building ASP.NET Core MVC (D15). Does the supervisor accept this, or must the SRS/other docs be aligned?
6. FR-PAY-01 allows "another specifically authorized staff user" to record payments. Is it Secretary only (current) or is another role intended?
7. SRS Appendix A has no Secretary column and §7.1 lists 4 roles — document owner to update (PROJECT §4 is authoritative meanwhile).

---

## 4. Known issues / technical debt
- K1 Six migrations with lowercase names (`drop-database`, `databasecreated`, `editedondatabasecreation`, `addagindatabaseafteredited`, `dropppppp`, `dropthirdtime`) → CS8981 warnings; see P4.
- K2 `Dentigo.Presentation.csproj` references `System.Security.Cryptography.Pkcs 10.0.0-preview.1.25080.5` (preview) in a net10.0 project — remove or use a stable version.
- K3 No test project yet (`Dentigo.Tests`).
- K4 Doctor view models sit in `Presentation/Models/` root instead of `Models/Doctor/` (P5).
- K5 `Infrastructure/BusinessLogic` shows a missing/excluded marker in Visual Studio — check whether the folder is empty or excluded from the project.
- K6 No `main` branch (P1).
- K7 `appsettings.json` is committed — confirm it holds no real credentials.
- K8 The SRS, Diagrams and DataBaseDesign PDFs still contain the contradictions listed in PROJECT §2 (R12–R18); their owners should update them.
- K9 The Doctor module (`DoctorController`, ~27 KB) has not been run end-to-end against the shared entities/database; verify after the entity audit (W0.2) and keep business rules in Application services, not in the controller.

---

## 5. Environment notes
- DB: SQL Server (local), **one local database per developer**. Connection string in user-secrets key `ConnectionStrings:DefaultConnection`. After pulling a new migration run `dotnet ef database update`.
- Migration owner (integrator): Farouk Yasser (proposed — confirm in P2)
- File storage root: _configure path in `appsettings.Development.json` (`FileStorage:RootPath`)_

---

## 6. Update protocol
1. Finish a task → verify every AC and test in WORK_ORDER → mark `[x]` (your workstream's rows only).
2. Update **Last updated**, **Current phase**, **Next task**.
3. Add any decision/issue discovered.
4. Never mark `[x]` if an AC is unmet; use `[~]` and write the gap under Known issues.
