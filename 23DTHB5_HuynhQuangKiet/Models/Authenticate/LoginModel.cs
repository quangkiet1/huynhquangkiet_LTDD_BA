using System.ComponentModel.DataAnnotations;

namespace _23DTHB5_HuynhQuangKiet.Models.Authenticate;

public sealed class LoginModel
{
    [Required]
    public string Username { get; set; } = string.Empty;

    [Required]
    public string Password { get; set; } = string.Empty;
}
