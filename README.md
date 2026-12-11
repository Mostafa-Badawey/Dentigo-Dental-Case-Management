# Dentigo — Dental Case Management System

Dentigo is a dental case-management application intended to coordinate work across the clinic, doctor, radiology, and dental laboratory.

## Repository contents

- `Documentation/` — MVP and Software Requirements Specification PDFs.
- `Database-Design/` — database design PDF.
- `Diagrams/` — system diagrams PDF.
- `Presentation/` — project notes, state, and work-order material.
- `Project-Planning/` — planning material.
- `Source-Code/` — application source code (the complete solution is not yet present in this repository).
- `Stakeholder-Analysis/` — stakeholder material.
- `UI-UX/` — UI/UX design assets.

## Source of truth and scope

Use the approved project documents as the source of truth. Do not treat every feature found in a development snapshot as an approved requirement. In particular, the supplied SRS and Database Guide describe a narrower core scope than some modules present in the supplied application archive. Record unresolved decisions rather than silently choosing an interpretation.

One unresolved requirements conflict concerns whether missing radiology files should block submission of a case to the laboratory. The SRS and Database Guide state different rules; this needs an explicit project decision before changing behavior.

## Implementation snapshot

The separately supplied application archive contains a .NET 8 solution organized into four projects: Domain, Application, Infrastructure, and Presentation. The Presentation project uses ASP.NET Core MVC and Razor views, with EF Core and SQL Server for data access. This implementation snapshot has not yet been committed under `Source-Code/` in this repository.

## Security and test data

- Never commit real patient information, credentials, API keys, or production connection strings.
- Keep local configuration files and runtime uploads out of Git; use sanitized example configuration when needed.
- Demo/test assets may be committed only when they contain no real personal or clinical information.

## Validation status

The supplied archive was inspected structurally, but a .NET build and automated test run were not completed in the review environment. Do not interpret this repository as a verified production deployment.
