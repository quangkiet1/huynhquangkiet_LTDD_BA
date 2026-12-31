# Week 7 Identity/JWT Implementation Plan

> Historical plan, superseded by `2026-12-31-week7-step8-alignment.md`. Old routes and claims below describe the previous implementation only.

> **For agentic workers:** Use superpowers:executing-plans to implement this plan task by task.

**Goal:** Complete the backend exercise in LTDD Tuan7 V2.docx and the user's five requirements.

**Architecture:** Keep SQL Server, net10.0 and the existing IdentityDbContext/User/migrations. Add Authenticate DTOs/controller, JWT Bearer validation, server-side role/bootstrap administration and Swagger Bearer support.

**Tech Stack:** ASP.NET Core 10, EF Core SQL Server, ASP.NET Core Identity, JWT, Swashbuckle 11.

**Spec:** User's five requirements; `C:/Users/new pc/Downloads/LTDD Tuan7 V2.docx` (read-only reference).

## Global Constraints

- Backend only; preserve product tables and rows, never reset the database.
- Keep TargetFramework net10.0; use compatible 10.0.x NuGet packages.
- Public registration always creates User. Admin provisioning is server-only and Development-only.
- No passwords, real tokens or signing keys in reports or tracked configuration.
- Existing migration 20261231060800_themIdentityUser already applied; create another only for real model changes.
- Product reads require authentication; product writes require Admin. The document asks to authorize product listing without specifying a role matrix; this is the implementation choice.

## Review Focus

- Registration containing role=Admin cannot elevate privilege.
- Invalid/duplicate registration returns 400, incorrect credentials return 401.
- Missing/invalid tokens return 401; User at Admin endpoint returns 403.
- JWT uses exact sub, unique_name, role and exp claims with explicit role mapping.
- Product/image counts and checksums remain unchanged.

### Task 1: Establish baseline and regression smoke test

- [x] Inspect framework, models, migrations, SQL history and lesson document.
- [x] Record current startup failure and create scripts/Test-Week7.ps1 for live HTTP/Swagger checks, holding secrets only in process memory/environment.

### Task 2: Implement Identity/JWT and roles

- [x] Add Models/Authenticate/{RegistrationModel,LoginModel,JwtSettings}.cs and Controllers/AuthenticateController.cs.
- [x] Configure Identity, JWT Bearer (MapInboundClaims=false, NameClaimType=unique_name, RoleClaimType=role), Swagger HTTP bearer and middleware in Program.cs.
- [x] Seed Admin/User using RoleManager; provision a Development Admin only when explicitly enabled using environment configuration; reject promoting an existing public account.
- [x] Configure JWTKey non-secret values, ephemeral Development signing key when no configured secret, fail fast outside Development without secret.
- [x] Add product authorization and verify build and smoke tests.

### Task 3: Migration, Swagger and Flutter handoff

- [x] Verify pending model changes and migration status; apply only missing migrations.
- [x] Exercise Swagger and HTTP success/401/403 cases and registration validation.
- [x] Confirm unchanged product/image data and publish docs/FLUTTER_API_CONTRACT.md and docs/WEEK7_VERIFICATION.md.

## Progress / rulings

- Workspace has no .git directory; work directly in the requested project, no branches/commits/worktrees available.
- Existing model and migration match the document; avoid regenerating/dropping them.
- SQL Windows authentication works outside the restricted process; run SQL-dependent checks with approved escalation.
- User's detailed implementation request authorizes execution; no separate design approval needed.
- Complete: 18 HTTP checks and 9 real Swagger UI checks passed; rebuild 0 errors/7 preexisting warnings; NuGet vulnerability audit clean.
- Complete: EF reports no pending model changes and database already up to date; product count/checksum remains 3/246052377, image count 0.
- Independent read-only review found no Critical/Important issues. Corrected JSON casing documentation and added isolated Identity password-policy check for the two minor findings.
