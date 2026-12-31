using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using _23DTHB5_HuynhQuangKiet.Models;
using _23DTHB5_HuynhQuangKiet.Models.Authenticate;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.IdentityModel.Tokens;

namespace _23DTHB5_HuynhQuangKiet.Controllers;

[ApiController]
[Route("api/[controller]")]
public sealed class AuthenticateController(
    UserManager<User> userManager,
    ApplicationDbcontext db,
    JwtSettings jwtSettings) : ControllerBase
{
    [AllowAnonymous]
    [HttpPost("register")]
    public async Task<IActionResult> Register(RegistrationModel model)
    {
        if (await userManager.FindByNameAsync(model.Username) is not null ||
            await userManager.FindByEmailAsync(model.Email) is not null)
            return BadRequest(new { status = false, message = "Username or email already exists." });

        // Account creation and role assignment succeed or roll back together.
        await using var transaction = await db.Database.BeginTransactionAsync();
        var user = new User { UserName = model.Username, Email = model.Email, Initials = model.Initials };
        var result = await userManager.CreateAsync(user, model.Password);
        if (!result.Succeeded)
            return BadRequest(new { status = false, message = "User creation failed.", errors = result.Errors.Select(e => new { e.Code, e.Description }) });

        var roleResult = await userManager.AddToRoleAsync(user, "User");
        if (!roleResult.Succeeded)
            return StatusCode(500, new { status = false, message = "User role assignment failed." });

        await transaction.CommitAsync();
        return Ok(new { status = true, message = "User created successfully." });
    }

    [AllowAnonymous]
    [HttpPost("login")]
    public async Task<IActionResult> Login(LoginModel model)
    {
        var user = await userManager.FindByNameAsync(model.Username);
        if (user is null || !await userManager.CheckPasswordAsync(user, model.Password))
            return Unauthorized(new { status = false, message = "Invalid username or password." });

        var roles = await userManager.GetRolesAsync(user);
        var claims = new List<Claim>
        {
            new(JwtRegisteredClaimNames.Sub, user.Id),
            new(JwtRegisteredClaimNames.UniqueName, user.UserName!),
            new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString())
        };
        claims.AddRange(roles.Select(role => new Claim("role", role)));
        var now = DateTime.UtcNow;
        var expires = now.AddHours(jwtSettings.TokenExpiryTimeInHour);
        var jwt = new JwtSecurityToken(
            issuer: jwtSettings.ValidIssuer,
            audience: jwtSettings.ValidAudience,
            claims: claims,
            notBefore: now,
            expires: expires,
            signingCredentials: new SigningCredentials(
                new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSettings.Secret)),
                SecurityAlgorithms.HmacSha256));

        return Ok(new
        {
            status = true,
            message = "Logged in successfully.",
            token = new JwtSecurityTokenHandler().WriteToken(jwt),
            expiration = expires
        });
    }

    [Authorize]
    [HttpGet("me")]
    public IActionResult Me() => Ok(new
    {
        id = User.FindFirstValue(JwtRegisteredClaimNames.Sub),
        username = User.Identity!.Name,
        roles = User.FindAll("role").Select(c => c.Value)
    });

    [Authorize(Roles = "Admin")]
    [HttpGet("admin")]
    public IActionResult Admin() => Ok(new { message = "Admin access granted." });
}
