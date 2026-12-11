# Dentigo — Dental Case Management System

Dentigo is a web application for organizing dental treatment cases and coordinating work between clinic staff, radiology users, and dental laboratories. The project requirements describe a case lifecycle with patient and clinical records, radiology files, laboratory design versions, doctor review, revision requests, case history, appointments, and clinic payment records.

## Implementation notes

- The supplied source code targets **.NET 8** and implements an **ASP.NET Core MVC** application with Razor views, EF Core 8, and SQL Server.
- The SRS v1.4 describes a REST API and includes a Patient user role. The current implementation uses conventional MVC routes and defines five staff roles: Doctor, Secretary, Lab Technician, Radiology User, and Administrator. There is no Patient login role in the source code.
- No dedicated REST/JSON API or OpenAPI/Swagger specification was found. See the API Documentation folder for the routes and responses that are implemented.
- The file named MVP.pdf is the supplied chronological change register; the requirements are in Documentation/Dentigo_SRS_.pdf.

## Repository layout

- Source-Code/ — full .NET solution: Domain, Application, Infrastructure, and Presentation projects.
- Database-Design/ — database design PDF, ERD source, and safe incremental SQL scripts.
- Diagrams/ — supplied project diagrams PDF.
- Documentation/ — project overview PDF, supplied SRS and MVP change register.
- API Documentation/ — MVC route reference.
- Presentation/ — one-slide infographic, supplied bilingual HTML presentation, and reviewer-ready PPTX deck.

## Technology

- ASP.NET Core MVC, C#, .NET 8
- Entity Framework Core 8 and SQL Server
- Razor, HTML, CSS, and JavaScript
- Cookie authentication and role-based authorization
- SignalR notifications
- BCrypt password hashing
- Optional integrations: Stripe, Google OAuth, SMTP email, and transfer-payment details

## Requirements

- .NET 8 SDK
- SQL Server (LocalDB, SQL Server Express, or SQL Server Developer)
- Windows, macOS, or Linux environment supported by the .NET SDK

## Configure locally

The application requires a SQL Server connection and an initial administrator account for a new, empty database. Keep these values in .NET User Secrets during local development; do not put them in source files.

From the repository root, run:

    $project = "Source-Code/Dentigo.Presentation/Dentigo.Presentation.csproj"
    dotnet user-secrets set "ConnectionStrings:DefaultConnection" "<your local SQL Server connection string>" --project $project
    dotnet user-secrets set "InitialAdmin:Email" "<your administrator email>" --project $project
    dotnet user-secrets set "InitialAdmin:Password" "<your private administrator password>" --project $project

The project already has a UserSecretsId. The first startup creates an administrator only when the database has no users and both InitialAdmin values are present. Existing accounts are not changed. Additional staff accounts can then be managed by an administrator.

Optional credentials should also be supplied through User Secrets or deployment environment configuration. The code reads Stripe:SecretKey, Stripe:WebhookSecret, Authentication:Google:ClientId, Authentication:Google:ClientSecret, and the Email settings. Integrations that require credentials remain unavailable until configured.

## Build and run

Run these commands from the repository root after configuring SQL Server and local secrets:

    dotnet restore Source-Code/Dentigo.sln
    dotnet build Source-Code/Dentigo.sln --configuration Release
    dotnet run --project Source-Code/Dentigo.Presentation/Dentigo.Presentation.csproj --no-launch-profile

The application initializes a missing database with EF Core EnsureCreated and applies idempotent SQL upgrades at startup. Review the initializer and back up an existing database before connecting this application to it. The repository has no EF Core Migrations directory.

Uploaded patient files are stored outside the repository by the application. Do not add patient uploads, exports, or sample records to Git.

## Database files

- Database-Design/DataBaseDesign.pdf — supplied database design.
- Database-Design/ERD.mmd — editable Mermaid ERD derived from the source entity model.
- Database-Design/Scripts/ — incremental update scripts from the source archive. These are not a clean-install migration sequence; the application initializer also performs database upgrades.

## Verification

The sanitized solution builds in Release with .NET 8. It currently emits one nullable-value warning in PaymentService.cs. Runtime startup requires a reachable SQL Server and locally configured credentials; a runtime check could not complete in the audit environment because no SQL Server listener was available on localhost.

## Security

.gitignore excludes build outputs, appsettings files, local database files, uploaded files, and local secrets. The submitted copy contains no demo passwords, connection-string values, .env files, or patient uploads.
