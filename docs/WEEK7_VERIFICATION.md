# Kết quả thực hiện backend Tuần 7

> **Báo cáo lịch sử — đã thay thế về cấu hình hiện tại.** Các kết quả dưới đây thuộc lần triển khai trước, được giữ nguyên. Xem [báo cáo hiện tại](WEEK7_STEP8_VERIFICATION.md) và [hợp đồng Flutter hiện tại](FLUTTER_API_CONTRACT.md).

Ngày kiểm tra: **31/12/2026** (Asia/Saigon).

## Trạng thái ban đầu và thay đổi

Đã đọc `C:/Users/new pc/Downloads/LTDD Tuan7 V2.docx` và kiểm tra project hiện có. Target là **net10.0**, không đổi xuống net8.0 theo số phiên bản ví dụ trong tài liệu. `Models/User.cs` đã kế thừa `IdentityUser`, có `Initials`; `Models/ApplicationDbcontext.cs` đã kế thừa `IdentityDbContext<User>`, giới hạn Initials 5 ký tự, gọi `base.OnModelCreating` và dùng schema `identity`. Giữ nguyên hai file này và các migration.

Build ban đầu thành công nhưng backend không khởi động: `MapIdentityApi<User>()` báo thiếu dịch vụ `System.TimeProvider`. Đã thay endpoint mặc định này bằng `AuthenticateController`, đăng ký Identity managers, JWT Bearer và middleware đúng thứ tự.

Đã đồng bộ các gói Identity/JWT/EF lên **10.0.16**, giữ Swashbuckle **11.0.1**, cập nhật Pkcs và ghim Bcl.Cryptography **10.0.16** để xử lý xung đột downgrade và cảnh báo advisory. Bản vá Identity phù hợp với [nhánh .NET 10 trên NuGet](https://www.nuget.org/packages/Microsoft.AspNetCore.Identity.EntityFrameworkCore/10.0.16). Có manifest dotnet-ef cục bộ **10.0.16**, không thay đổi công cụ toàn máy.

## Migration và dữ liệu

SQL Server giữ nguyên connection string: `localhost\SQLEXPRESS`, database `23DTHB5_HuynhQuangKiet`, Windows authentication. Lịch sử migration thực tế:

1. `20261224065339_khoiTaoModels`
2. `20261224065520_InitialModel`
3. `20261224091025_AddProductImage`
4. **`20261231060800_themIdentityUser`**

Migration Identity đã có và đã áp dụng trước khi sửa. Migration này chuyển bảng sản phẩm/ảnh sang schema `identity` bằng `RenameTable` và thêm bảng Identity; không tạo lại bảng sản phẩm.

Đã chạy:

```powershell
dotnet ef migrations has-pending-model-changes --project .\23DTHB5_HuynhQuangKiet\23DTHB5_HuynhQuangKiet.csproj --no-build -- --environment Development
dotnet ef database update --project .\23DTHB5_HuynhQuangKiet\23DTHB5_HuynhQuangKiet.csproj --no-build -- --environment Development
```

Kết quả: **No changes have been made to the model since the last migration**; **No migrations were applied. The database is already up to date**. Không tạo migration trùng, không drop/reset database.

| Bảng | Trước | Sau | CHECKSUM_AGG(BINARY_CHECKSUM(...)) trước/sau |
| --- | ---: | ---: | --- |
| `identity.Products` | 3 | 3 | `246052377` / `246052377` |
| `identity.ProductImages` | 0 | 0 | `NULL` / `NULL` |

Checksum sản phẩm gồm Id, Name, Price, Image, Description; checksum ảnh gồm Id, Url, MediaType, ProductId. Đây là phép đối chiếu số dòng và checksum, không phải bản sao lưu dữ liệu. Kiểm thử chỉ tạo tài khoản và vai trò Identity; không thêm/sửa/xóa sản phẩm. Các tài khoản thử có tiền tố `week7_`, `week7_admin_`, `swagger_`; mật khẩu sinh trong bộ nhớ, không ghi lại. Dùng script tạo Admin trong hợp đồng API để chuẩn bị tài khoản với mật khẩu do bạn tự nhập.

## Kiểm thử thực tế

Môi trường: Windows, SDK **10.0.403**, ASP.NET Core runtime **10.0.14**, SQL Server Express đang chạy. Bộ kiểm thử khởi động backend thật, dùng Identity/SQL Server thật, không mock xác thực hoặc vai trò. SQL cần chạy trong phiên có quyền Windows authentication; kết nối từ process hạn chế ban đầu không thành công, đã chạy thành công qua phiên được cấp quyền.

**18 kiểm tra HTTP đạt** qua `scripts/Run-Week7Checks.ps1` và `scripts/Test-Week7.ps1`:

| Tình huống | Kết quả |
| --- | --- |
| Swagger JSON có scheme HTTP Bearer | 200, PASS |
| Không token gọi `/api/Authenticate/me` | 401, PASS |
| Không token lấy sản phẩm | 401, PASS |
| Đăng ký có gửi thêm `role: Admin` | 200, tài khoản/token chỉ có User, PASS |
| Đăng ký trùng username/email | 400, PASS |
| Email/password/initials không hợp lệ | 400, PASS |
| Mật khẩu đủ dài nhưng thiếu độ phức tạp | 400, có lỗi `PasswordRequiresDigit` từ UserManager, PASS |
| Sai mật khẩu | 401, PASS |
| Tài khoản không tồn tại | 401, PASS |
| Đăng nhập User đúng | 200, nhận JWT ba phần, PASS |
| User gọi `/api/Authenticate/me` | 200, id khớp claim sub, PASS |
| User đọc sản phẩm | 200, PASS |
| User gọi `/api/Authenticate/admin` | 403, PASS |
| User thêm sản phẩm | 403, PASS |
| Token sai định dạng | 401, PASS |
| Đăng nhập Admin được tạo phía server | 200, PASS |
| Admin gọi `/api/Authenticate/admin` | 200, PASS |
| Admin đọc sản phẩm | 200, PASS |

Script cũng giải mã token trong bộ nhớ và xác nhận `sub`, `unique_name`, `role=User`, không có `Admin`, `exp` nằm trong tương lai. Không in token.

**9 kiểm tra giao diện Swagger đạt** bằng Playwright/Chromium headless, thao tác mở endpoint → Try it out → nhập JSON → Execute; thao tác nút Authorize nhập JWT và thực thi request:

| Thao tác Swagger UI | HTTP thực tế |
| --- | ---: |
| Không token gọi endpoint bảo vệ | 401 |
| Đăng ký | 200 |
| Đăng nhập sai mật khẩu | 401 |
| Đăng nhập User nhận JWT | 200 |
| Authorize bằng JWT User rồi gọi me | 200 |
| User lấy danh sách sản phẩm | 200 |
| User gọi API Admin | 403 |
| Đăng nhập Admin | 200 |
| Đổi Bearer sang Admin và gọi API Admin | 200 |

Lệnh chạy thêm `-Swagger`, với module Playwright và Chromium có sẵn trong môi trường. Kết quả cuối: `ALL 9 SWAGGER UI CHECKS PASSED`. Không xuất ảnh/log chứa mật khẩu, token hay khóa ký.

Build thành công, không có lỗi. Build đầy đủ còn 7 cảnh báo có sẵn trong controller/repository sản phẩm (`CS0168` biến ex không dùng; `CS8603` nullable), EF còn cảnh báo cấu hình độ chính xác Price mặc định. Không đổi kiểu cột Price trong bài xác thực này. Audit `dotnet list ... package --include-transitive --vulnerable --no-restore` báo **no vulnerable packages given the current sources** (nuget.org và nguồn SDK local).

Đã có lượt code review độc lập: không tìm thấy lỗi Critical/Important; đã sửa mô tả casing JSON và bổ sung test chính sách mật khẩu theo góp ý.

## File thay đổi

| File | Nội dung |
| --- | --- |
| `23DTHB5_HuynhQuangKiet/23DTHB5_HuynhQuangKiet.csproj` | Gói Microsoft 10.0.16 tương thích net10.0 |
| `23DTHB5_HuynhQuangKiet/Program.cs` | Identity, JWT, Swagger Bearer, seed role, middleware |
| `23DTHB5_HuynhQuangKiet/Controllers/AuthenticateController.cs` | Thêm register/login/me/admin |
| `23DTHB5_HuynhQuangKiet/Models/Authenticate/RegistrationModel.cs` | DTO đăng ký, không có role |
| `23DTHB5_HuynhQuangKiet/Models/Authenticate/LoginModel.cs` | DTO đăng nhập |
| `23DTHB5_HuynhQuangKiet/Models/Authenticate/JwtSettings.cs` | Cấu hình issuer/audience/expiry/secret |
| `23DTHB5_HuynhQuangKiet/Authentication/IdentitySeeder.cs` | Tạo Admin/User và bootstrap Admin Development |
| `23DTHB5_HuynhQuangKiet/Controllers/ProductApiController.cs` | Authenticated đọc, Admin thêm/sửa/xóa |
| `23DTHB5_HuynhQuangKiet/appsettings.json` | JWTKey không chứa secret |
| `23DTHB5_HuynhQuangKiet/appsettings.Development.json` | Bootstrap Admin mặc định tắt |
| `.config/dotnet-tools.json` | dotnet-ef cục bộ 10.0.16 |
| `.gitignore` | Bỏ qua build, file user và artifacts kiểm thử |
| `scripts/Start-Week7Development.ps1` | Chạy backend, nhập kín mật khẩu Admin nếu cần |
| `scripts/Run-Week7Checks.ps1` | Chạy server Development, sinh credentials thử trong bộ nhớ |
| `scripts/Test-Week7.ps1` | 18 kiểm tra HTTP và kiểm tra claim |
| `scripts/Test-Week7Swagger.cjs` | 9 kiểm tra Swagger UI |
| `docs/FLUTTER_API_CONTRACT.md` | Hợp đồng API và hướng dẫn cấu hình/khởi chạy |
| `docs/WEEK7_VERIFICATION.md` | Báo cáo này |
| `docs/superpowers/plans/2026-12-31-identity-jwt.md` | Kế hoạch và quyết định triển khai |

Không sửa Flutter/frontend, không triển khai phần danh mục/2FA ngoài phạm vi 5 yêu cầu backend của lượt này. Workspace hiện không có `.git`, nên không tạo commit hoặc branch.
