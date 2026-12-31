namespace _23DTHB5_HuynhQuangKiet.Models.Authenticate;

public sealed class JwtSettings
{
    public string Secret { get; set; } = string.Empty;
    public string ValidIssuer { get; set; } = string.Empty;
    public string ValidAudience { get; set; } = string.Empty;
    public double TokenExpiryTimeInHour { get; set; } = 1;
}
