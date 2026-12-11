# Repository Audit — 2026-12-11

## Current remote repository

The default branch is `main`. At the time of this review, the repository contains project documentation, diagrams, presentation notes, planning placeholders, stakeholder-analysis placeholders, and a UI/UX design asset.

## Already present

- `Documentation/MVP.pdf`
- `Documentation/Dentigo_SRS_.pdf`
- `Database-Design/DataBaseDesign.pdf`
- `Diagrams/Dentigo_Diagrams.pdf`
- `Presentation/PROJECT.md`
- `Presentation/STATE.md`
- `Presentation/WORK_ORDER.md`
- `UI-UX/Dentigo-Pages-1`

## Missing from the remote repository

The supplied local archive contains a .NET 8 solution with Domain, Application, Infrastructure, and Presentation projects, but the complete source tree is not present in the remote repository yet. The current `Source-Code/` folder only contains its README.

The supplied archive also does not include EF Core migration files, an ERD source file, or OpenAPI/Swagger documentation. These should be added only if they exist and are approved project deliverables; do not invent them.

## Review findings

1. The source implementation uses ASP.NET Core MVC/Razor, EF Core, and SQL Server across four projects.
2. The supplied implementation includes modules such as appointments and online payments that go beyond the core scope in the supplied SRS/Database Guide.
3. The SRS and Database Guide disagree about whether missing radiology files block submission to the laboratory. This is an unresolved requirements decision.
4. The local archive contains local configuration files and a cleanup SQL script with destructive patient-related statements. These must be reviewed/redacted and excluded from routine public source uploads.
5. Runtime uploads should not be committed by default. Only explicitly approved, verified synthetic assets should be added.
6. A .NET build and automated tests were not run in the review environment.

## Next upload batch

Add the reviewed solution under `Source-Code/` after applying the repository ignore rules and checking the complete file list. Exclude `bin/`, `obj/`, `.vs/`, local settings, secrets, and runtime uploads. Keep the original `main` branch unchanged; review this work through a pull request.
