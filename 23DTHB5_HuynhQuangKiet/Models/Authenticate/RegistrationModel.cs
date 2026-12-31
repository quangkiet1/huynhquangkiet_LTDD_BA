using System.ComponentModel.DataAnnotations;

namespace _23DTHB5_HuynhQuangKiet.Models.Authenticate;

public sealed class RegistrationModel
{
    [Required, StringLength(256)]
    public string Username { get; set; } = string.Empty;

    [Required, EmailAddress, StringLength(256)]
    public string Email { get; set; } = string.Empty;

    [Required, MinLength(6)]
    public string Password { get; set; } = string.Empty;

    [StringLength(5)]
    public string? Initials { get; set; }
}
