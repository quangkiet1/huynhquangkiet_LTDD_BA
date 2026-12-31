using System.Text.Json.Serialization;

namespace _23DTHB5_HuynhQuangKiet.Models
{
    public class ProductImage
    {
        public int Id { get; set; }
        public string Url { get; set; } = string.Empty;
        public string MediaType { get; set; } = "image"; // "image" hoặc "video"

        // Khóa ngoại trỏ về Product
        public int ProductId { get; set; }

        [JsonIgnore] // Tránh lỗi vòng lặp vô hạn khi trả về JSON
        public Product? Product { get; set; }
    }
}