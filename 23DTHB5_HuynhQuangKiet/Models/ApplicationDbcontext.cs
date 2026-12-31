using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;

namespace _23DTHB5_HuynhQuangKiet.Models
{
    public class ApplicationDbcontext : IdentityDbContext<User>
    {
        public ApplicationDbcontext(DbContextOptions<ApplicationDbcontext> options) : base(options)
        {
        }

        //khai báo cacs bảng sẽ dùng trong ứng dụng 
        public DbSet<Product> Products { get; set; }
        //khái báo các bảng khác ở đây
        public DbSet<ProductImage> ProductImages { get; set; }
        protected override void OnModelCreating(ModelBuilder builder)
        {
            base.OnModelCreating(builder);
            builder.Entity<User>().Property(u => u.Initials).HasMaxLength(5);
            builder.HasDefaultSchema("identity");
        }
    }
}
