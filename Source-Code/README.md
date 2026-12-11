# Source Code

The current supplied application snapshot is a .NET 8 solution with four projects:

- `Dentigo.Domain`
- `Dentigo.Application`
- `Dentigo.Infrastructure`
- `Dentigo.Presentation`

The Presentation project is an ASP.NET Core MVC application using Razor views. Data access is implemented with Entity Framework Core and SQL Server.

> The complete solution archive has been reviewed locally but has not yet been added to this repository. This folder will contain the reviewed source tree when the upload is completed.

Before committing the solution, exclude build output, local IDE files, local configuration containing secrets, and runtime uploads. Keep only sanitized example settings.

The supplied implementation contains modules beyond the core scope described by the SRS and Database Guide (for example, appointment and online-payment related code). Treat these as implementation features requiring scope confirmation, not as automatically approved requirements.
