using _23DTHB5_HuynhQuangKiet.Models;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace _23DTHB5_HuynhQuangKiet.Authentication;

public static class IdentitySeeder
{
    public static async Task SeedAsync(IServiceProvider services, IConfiguration configuration, bool isDevelopment)
    {
        await using var scope = services.CreateAsyncScope();
        var roles = scope.ServiceProvider.GetRequiredService<RoleManager<IdentityRole>>();
        foreach (var role in new[] { "Admin", "User" })
        {
            if (!await roles.RoleExistsAsync(role))
                EnsureSuccess(await roles.CreateAsync(new IdentityRole(role)));
        }

        if (!isDevelopment || !configuration.GetValue<bool>("DevelopmentAdmin:Enabled"))
            return;

        var username = configuration["DevelopmentAdmin:Username"];
        var email = configuration["DevelopmentAdmin:Email"];
        var password = configuration["DevelopmentAdmin:Password"];
        if (string.IsNullOrWhiteSpace(username) || string.IsNullOrWhiteSpace(email) || string.IsNullOrWhiteSpace(password))
            throw new InvalidOperationException("DevelopmentAdmin requires Username, Email and Password from server configuration.");

        var users = scope.ServiceProvider.GetRequiredService<UserManager<User>>();
        var existing = await users.FindByNameAsync(username);
        if (existing is not null)
        {
            // Never elevate an account that could have been created by public registration.
            if (!await users.IsInRoleAsync(existing, "Admin"))
                throw new InvalidOperationException("DevelopmentAdmin username already belongs to a non-admin account. Choose a new username.");
            return;
        }

        var db = scope.ServiceProvider.GetRequiredService<ApplicationDbcontext>();
        await using var transaction = await db.Database.BeginTransactionAsync();
        var admin = new User { UserName = username, Email = email, Initials = "ADMIN" };
        EnsureSuccess(await users.CreateAsync(admin, password));
        EnsureSuccess(await users.AddToRoleAsync(admin, "Admin"));
        await transaction.CommitAsync();
    }

    private static void EnsureSuccess(IdentityResult result)
    {
        if (!result.Succeeded)
            throw new InvalidOperationException("Identity initialization failed: " + string.Join(", ", result.Errors.Select(e => e.Code)));
    }
}
