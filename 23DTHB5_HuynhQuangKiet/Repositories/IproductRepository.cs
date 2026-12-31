using _23DTHB5_HuynhQuangKiet.Models;

namespace _23DTHB5_HuynhQuangKiet.Repositories
{
    public interface IproductRepository
    {
        Task<IEnumerable<Product>> GetProductsAsync();
        Task<Product> GetProductByIdAsync(int id);
        Task AddProductAsync(Product product);
        Task UpdateProductAsync(Product product);
        Task DeleteProductAsync(int id);
    }
}
