# API and Route Reference

## Important scope note

The SRS v1.4 describes ASP.NET Core Web API and REST endpoints. The supplied implementation is an ASP.NET Core MVC application: Program.cs maps the conventional route /{controller=Home}/{action=Index}/{id?} and controllers generally return Razor views or redirects. No standalone REST API, OpenAPI document, or Swagger configuration was found in the source.

This reference documents the implemented MVC routes. Requests use normal query parameters for GET actions and form fields for MVC POST actions, except for the Stripe webhook, which consumes a raw request body.

## Authentication and authorization

- Main sign-in uses an ASP.NET Core cookie. The cookie lifetime is eight hours with sliding expiration.
- Protected actions use [Authorize] and/or role attributes. The implemented roles are Doctor, Secretary, LabTechnician, RadiologyUser, and Administrator.
- Login, password recovery/reset, email confirmation, two-factor pages, and the optional external-login callback are anonymous actions.
- POST /stripe/webhook is anonymous to browser users; the Stripe gateway validates the Stripe-Signature header.
- Authenticated file access is served through /Files/Open/{id}. Uploaded files are not exposed as public static files.
- MVC form posts should use the antiforgery token rendered by their view. The login post is explicitly exempted in the current controller.

## Route convention

Unless an action has an explicit route attribute, its URL is:

    /{Controller}/{Action}/{id?}

For an action with [HttpGet], use GET. For [HttpPost], use POST. Actions with no explicit HTTP attribute are conventional MVC GET actions. MVC actions return HTML views, redirects, JSON, or status codes as described below.

## Main route inventory

| Area | Implemented actions | Access |
|---|---|---|
| Account | GET/POST /Account/Login; forgot/reset password; email confirmation; two-factor; external login/callback; POST /Account/Logout; access denied | Login-related routes are anonymous; logout requires sign-in |
| Patients | Index, Create, Details, Edit, Delete | Authenticated; create is Secretary-only; edit is Doctor or Secretary |
| Dental cases | Index, Details, Create, History, Edit, RequestXray, ReassignXray, EditXray, CancelXray, ChangeStatus, Cancel | Authenticated; case creation and case actions are Doctor-only |
| Radiology files | CaseFile Index and Upload; RequestRetake and Delete | Doctor/Radiology access, with action-specific restrictions |
| Lab designs | DesignVersion Index, RequestDesign, EditRequest, CancelRequest, Upload, Approve, RequestRevision | Authenticated; lab upload and doctor review actions are role-restricted |
| Appointments | Index, Book, Create, LookupPatient, Details, SetVisitFee, Edit, CheckIn, MarkCompleted, CancelAppointment | Secretary |
| Treatment plans and procedures | TreatmentPlan Index, Details, Create, Edit, SetOpen, LinkToCase, Delete, UpdateCost; Procedure Index, Create, ApplyTemplate, Complete, SetStatus, Reschedule, Edit, CreateOrtho, Delete | Authenticated; write actions are Doctor-only |
| Payments | Index, Create, Edit, Cancel, AuditLog, StripeReturn, StripeCancel, SendDailySummary | Authenticated; role restrictions are enforced by controller/action attributes |
| Administration | Users Index, Details, Create, Edit, Deactivate, Activate, ResetPassword; Roles Change; Statistics and Reports | Administrator |
| Notifications | Index, MarkRead, MarkAllRead, UnreadCount | Authenticated |
| Files and teeth | GET /Files/Open/{id}; Tooth Index, Ensure, Create, Delete; ClinicalFinding Index, Create, Delete | Authenticated; writes are role-restricted |
| Live notifications | GET /hubs/notifications (SignalR hub) | Login cookie |
| Payment webhook | POST /stripe/webhook | Stripe signature validation |

This is an action inventory, not an assertion that the application exposes a versioned REST contract.

## Request and response examples

### Login

    POST /Account/Login
    Content-Type: application/x-www-form-urlencoded

    Email=<operator-provided-email>&Password=<operator-entered-password>

On valid credentials, the action issues the authentication cookie and redirects to the user's role destination (or a validated return URL). Invalid credentials return the login view with a model error. No actual account or password is included in this example.

### Patient lookup for appointment booking

    GET /Appointment/LookupPatient?phone=<phone>

The action returns JSON with a names array. If the phone parameter is empty, the array is empty.

    {"names":["<matching patient name>"]}

### Stripe checkout webhook

    POST /stripe/webhook
    Stripe-Signature: <signature supplied by Stripe>
    Content-Type: application/json

    <raw Stripe event payload>

The body is passed unchanged to the Stripe gateway for signature verification. A valid event returns HTTP 200 with an empty body; an invalid signature returns 400; an unexpected processing error returns 500 so the provider can retry.

## Known documentation gap

The requirements document specifies REST API endpoints, but the current application has MVC actions and no OpenAPI/Swagger contract. If a REST API is required for the final discussion, that is an implementation decision for the project team; this reference does not invent one.
