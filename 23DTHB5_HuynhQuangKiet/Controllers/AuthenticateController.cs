using System.IdentityModel.Tokens.Jwt;
using System.Net;
using System.Security.Claims;
using System.Text;
using _23DTHB5_HuynhQuangKiet.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.IdentityModel.Tokens;

namespace _23DTHB5_HuynhQuangKiet.Controllers;

[ApiController]
[Route("api/[controller]")]
public class AuthenticateController : ControllerBase
{
    private readonly UserManager<User> _userManager;
    private readonly RoleManager<IdentityRole> _roleManager;
    private readonly IConfiguration _configuration;
    private readonly ApplicationDbContext _context;
    private readonly IWebHostEnvironment _environment;

    public AuthenticateController(
        UserManager<User> userManager,
        RoleManager<IdentityRole> roleManager,
        IConfiguration configuration,
        ApplicationDbContext context,
        IWebHostEnvironment environment)
    {
        _userManager = userManager;
        _roleManager = roleManager;
        _configuration = configuration;
        _context = context;
        _environment = environment;
    }

    [AllowAnonymous]
    [HttpPost("register")]
    public async Task<IActionResult> Register([FromBody] RegistrationModel model)
    {
        if (!ModelState.IsValid) return BadRequest(ModelState);

        if (await _userManager.FindByNameAsync(model.Username) is not null)
            return BadRequest(new { Status = false, Message = "User already exists" });
        if (await _userManager.FindByEmailAsync(model.Email) is not null)
            return BadRequest(new { Status = false, Message = "Email already exists" });

        // Role selection is a local classroom feature, never a public Admin enrollment path.
        if (model.Role == "Admin" &&
            !(_environment.IsDevelopment() &&
              _configuration.GetValue<bool>("Authentication:AllowLocalAdminRegistration") &&
              HttpContext.Connection.RemoteIpAddress is { } address &&
              IPAddress.IsLoopback(address.IsIPv4MappedToIPv6 ? address.MapToIPv4() : address)))
            return StatusCode(StatusCodes.Status403Forbidden,
                new { Status = false, Message = "Admin registration is available only in local Development practice" });

        await using var transaction = await _context.Database.BeginTransactionAsync();
        var user = new User
        {
            UserName = model.Username,
            Email = model.Email,
            Initials = model.Initials
        };
        var result = await _userManager.CreateAsync(user, model.Password);
        if (!result.Succeeded)
            return BadRequest(new
            {
                Status = false,
                Message = "User creation failed",
                Errors = result.Errors.Select(error => new { error.Code, error.Description })
            });

        if (!string.IsNullOrEmpty(model.Role))
        {
            if (!await _roleManager.RoleExistsAsync(model.Role))
            {
                var roleResult = await _roleManager.CreateAsync(new IdentityRole(model.Role));
                if (!roleResult.Succeeded)
                    return StatusCode(500, new { Status = false, Message = "Role creation failed" });
            }

            var assignmentResult = await _userManager.AddToRoleAsync(user, model.Role);
            if (!assignmentResult.Succeeded)
                return StatusCode(500, new { Status = false, Message = "Role assignment failed" });
        }

        await transaction.CommitAsync();
        return Ok(new { Status = true, Message = "User created successfully" });
    }

    [AllowAnonymous]
    [HttpPost("login")]
    public async Task<IActionResult> Login([FromBody] LoginModel model)
    {
        if (!ModelState.IsValid) return BadRequest(ModelState);

        var user = await _userManager.FindByNameAsync(model.Username);
        if (user is null || !await _userManager.CheckPasswordAsync(user, model.Password))
            return Unauthorized(new { Status = false, Message = "Invalid username or password" });

        var userRoles = await _userManager.GetRolesAsync(user);
        var authClaims = new List<Claim>
        {
            new(ClaimTypes.Name, user.UserName!),
            new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString())
        };
        foreach (var userRole in userRoles)
            authClaims.Add(new Claim(ClaimTypes.Role, userRole));

        var token = GenerateToken(authClaims);
        return Ok(new { Status = true, Message = "Logged in successfully", Token = token });
    }

    private string GenerateToken(IEnumerable<Claim> claims)
    {
        var jwtSettings = _configuration.GetSection("JWTKey");
        var authSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSettings["Secret"]!));
        var token = new JwtSecurityToken(
            issuer: jwtSettings["Issuer"],
            audience: jwtSettings["Audience"],
            claims: claims,
            notBefore: DateTime.UtcNow,
            expires: DateTime.UtcNow.AddHours(jwtSettings.GetValue<double>("Expiry")),
            signingCredentials: new SigningCredentials(authSigningKey, SecurityAlgorithms.HmacSha256));
        return new JwtSecurityTokenHandler().WriteToken(token);
    }
}
