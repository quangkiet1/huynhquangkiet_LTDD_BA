# Week 7 Step 8 alignment plan

**Goal:** Align only the backend of quangkiet1/huynhquangkiet_LTDD_BA with the final lesson configuration and the backend section of `C:/videoDatLat/sournce2/prompt-sua-code-ltdd-tuan7-theo-docx.md`.

**Constraints:** No commit/push. Keep net10.0, compatible10.0.16 packages, connection string, migrations and existing product data. User's six requirements authorize direct implementation. Preserve the previous verification report as historical, publish a new report for this run.

- [x] Inspect remote/local repository, lesson Step 8, supplementary prompt, framework and SQL baseline. HEAD: 66283ec4507d1f123b402b391eae85921d98bd18. Three products checksum246052377; zero images; four applied migrations including themIdentityUser.
- [x] Write/run regression checks against the old implementation to capture failure of requested local Admin registration and new claim/config contract.
- [x] Rename ApplicationDbContext and update every code/migration metadata reference, without schema operations; relocate RegistrationModel/LoginModel, add optional Role limited to Admin/User.
- [x] Use UserManager, RoleManager and IConfiguration; GenerateToken with ClaimTypes.Name/Role in JwtSecurityToken; remove me/admin after updating scripts/docs. Preserve atomic create+role assignment using scoped DbContext.
- [x] AddIdentity+EF store+default token providers; Bearer default authenticate/challenge/scheme/forbid, explicit claim mapping and full token validation; inline checked role seed; remove unused IdentitySeeder/JwtSettings/bootstrap dependency.
- [x] Use JWTKey Secret/Issuer/Audience/Expiry; UserSecretsId, persistent development user secret outside repo. Admin self-registration only Development+explicit local option+loopback request; outside that condition reject Admin with403. Keep role optional (omission creates no role, as lesson); product reads explicitly require Admin/User.
- [x] Build Release because existing Debug apphost is locked. Run real HTTP and Swagger on separate loopback port5187; verify User/Admin registrations, password failure, claims,401/403, Admin CRUD on disposable product, User search, cleanup and baseline comparison. Test Admin-registration rejection with local option disabled and in Production even when option istrue.
- [x] Verify no pending model changes and database already up to date; export actual Flutter API contract, new verification report and reviewable diff. Verify HEAD unchanged and no commit/push.

**JWT contract decision:** Follow supplementary prompt's explicit `new JwtSecurityToken` and `ClaimTypes` claims. Raw JWT claim names are the full Name/Role URIs (string for one role; array for multiple); do not assume shortened `role`/`unique_name`. Lifetime in hours, from JWTKey:Expiry.

**History:** Previous docs/WEEK7_VERIFICATION.md records the earlier implementation; label superseded without replacing its recorded test results. No frontend changes in this task.

**Results:** Build Release0errors/7preexistingwarnings;28localHTTP+6flag-offHTTP+6ProductionHTTP+9SwaggerUIchecks passed. EFmodel unchanged, database up-to-date; SQLbaseline unchanged. Independent read-only review found no issues requiring changes. User-secret initialized successfully outside repo; CLIstdin BOM workaround uses the standard JSONstore, not a custom provider. HEAD unchanged; no commits/pushes.
