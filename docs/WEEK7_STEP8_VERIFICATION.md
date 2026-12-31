# Báo cáo backend Tuần 7 — căn chỉnh theo Bước 8

Ngày kiểm thử: **31/12/2026**, Asia/Saigon. Báo cáo này mô tả bản hiện tại; `WEEK7_VERIFICATION.md` được giữ làm lịch sử, không sửa các kết quả kiểm thử cũ thành kết quả mới.

## Phạm vi và căn cứ

- Sửa trực tiếp checkout có origin `https://github.com/quangkiet1/huynhquangkiet_LTDD_BA.git`, HEAD ban đầu `66283ec4507d1f123b402b391eae85921d98bd18`.
- Đã đọc tài liệu trong repo `LTDD Tuan7 V2.docx`, đặc biệt cấu hình cuối Bước 8; đọc phần backend trong `C:/videoDatLat/sournce2/prompt-sua-code-ltdd-tuan7-theo-docx.md`.
- Chỉ backend, cấu hình, script kiểm thử/khởi chạy và tài liệu liên quan. Không sửa repo Flutter, không commit/push.
- Giữ net10.0, gói Identity/JWT/EF Core 10.0.16, Swashbuckle 11.0.1. SDK thực tế 10.0.403, ASP.NET Core runtime 10.0.14; build và chạy request thật chứng minh cấu hình tương thích.

## Đã căn chỉnh

1. `Models/User.cs` vẫn là User kế thừa IdentityUser, có Initials. Đã kiểm tra và giữ model này để không thay metadata entity ngoài phạm vi cần thiết.
2. Đổi tên đúng `Models/ApplicationDbContext.cs`, class/constructor/ApplicationDbContext options; giữ IdentityDbContext<User>, Products, ProductImages, base.OnModelCreating, schema identity và Initials tối đa 5 ký tự.
3. Chuyển RegistrationModel/LoginModel trực tiếp vào Models. RegistrationModel có Username, Email, Password, Initials, Role tùy chọn; chỉ nhận Admin/User nếu role không rỗng.
4. AuthenticateController có các field _userManager, _roleManager, _configuration, luồng register/login và hàm GenerateToken riêng; gán role theo request, kiểm tra kết quả tạo tài khoản/tạo role/gán role. Register trả status/message; login trả status/message/token.
5. authClaims dùng ClaimTypes.Name, jti và ClaimTypes.Role; GenerateToken tạo JwtSecurityToken trực tiếp, dùng JWTKey:Secret/Issuer/Audience/Expiry. Hợp đồng Flutter ghi đúng tên claim URI và kiểu string/array.
6. Program dùng AddIdentity<User, IdentityRole>, EF store, AddDefaultTokenProviders; Bearer là scheme mặc định authenticate/challenge/scheme/forbid; SaveToken=true, RequireHttpsMetadata=false ở Development; xác minh chữ ký/thuật toán/issuer/audience/thời hạn và claim mapping khớp payload.
7. Seed Admin/User ngay trong Program bằng RoleManager, kiểm tra kết quả; giữ repository sản phẩm, Swagger Bearer, CORS MyAllowOrigins. Authentication đứng trước Authorization; MapControllers, không bật MapIdentityApi.
8. Đã kiểm tra các tham chiếu trước khi bỏ me/admin: chỉ test/docs trong repo đang dùng, không có consumer backend khác. Đã cập nhật chúng; hai route cũ thực tế trả404. Bỏ IdentitySeeder, JwtSettings và script tạo Admin phía server; script hiện chỉ chuẩn bị bí mật phát triển/khởi chạy. API không tạo khóa ngẫu nhiên lúc khởi động.
9. API sản phẩm cho Admin/User đọc/tìm kiếm; chỉ Admin thêm/sửa/xóa. JSON, tìm kiếm/sắp xếp, ProductImages và chức năng repository giữ nguyên, ngoài thay tên DbContext.

## Những điểm khác ví dụ trong tài liệu và lý do

| Điểm | Bản thực hiện và lý do |
| --- | --- |
| .NET/package | Giữ net10.0/10.0.16 theo SDK, migration và yêu cầu; không hạ net8.0/8.0.3 minh họa |
| Tên namespace/repository | Giữ namespace và IproductRepository của project; không chép namespace Sang6_WebAPI của giảng viên |
| SQL/URL | Giữ localhost\\SQLEXPRESS/database của người dùng, HTTP5132/HTTPS7029; test riêng5187 vì Debug apphost có tiến trình giữ khóa |
| Tên khóa cấu hình | Dùng Issuer/Audience/Expiry như prompt bổ sung và yêu cầu mới; thay ValidIssuer/ValidAudience/TokenExpiryTimeInHour của ví dụ DOCX |
| Tạo token | Theo prompt bổ sung: tạo JwtSecurityToken trực tiếp, thay SecurityTokenDescriptor trong ví dụ; vì thế payload giữ URI đầy đủ của ClaimTypes.Name/Role |
| Khóa ký | .NET User Secrets bền vững ngoài repo; không chép khóa mẫu, không hardcode hoặc sinh lại khóa trong API |
| Role | Cho chọn Admin/User trong request local; giới hạn đúng hai giá trị và chỉ cho tự đăng ký Admin ở Development+tùy chọn bật+loopback, theo yêu cầu không mở trên triển khai công khai |
| Lỗi/tính toàn vẹn | DTO validation; lỗi password client trả400 thay vì500; kiểm tra kết quả role; transaction giữ tạo user/gán role nguyên tử. Constructor nhận thêm DbContext/environment để phục vụ hai yêu cầu này |
| Xác thực API | Chỉ định thêm DefaultForbidScheme=Bearer để thiếu quyền trả403, tránh Identity cookie redirect; mapping claim URI rõ ràng, clock skew0 |
| Swagger | Giữ nút Authorize HTTP Bearer để kiểm thử; không thêm route riêng để minh chứng quyền |

Role bỏ trống vẫn tạo tài khoản không role như luồng tùy chọn trong bài, không tự ép thành User; tài khoản này không dùng được API sản phẩm cho đến khi có vai trò phù hợp. Đây là hành vi được ghi trong hợp đồng Flutter.

## Kết quả build và request thật

Baseline trước sửa: regression test mới dừng sau khi đăng ký/đăng nhập Admin vì payload không đúng claim/role/cấu hình yêu cầu mới. Sau sửa:

**28 kiểm tra HTTP local đạt**, chạy trên backend Release thật + SQL Server thật:

| Nhóm/tình huống | Kết quả thực tế |
| --- | --- |
| Chưa đăng nhập lấy sản phẩm |401|
| Đăng ký Admin bằng trường role trong API local; đăng nhập |200/200; JWT role URI=Admin, name URI=username, exp hợp lệ, issuer/audience đúng|
| Swagger JSON có Bearer, không còn me/admin |200; hai route cũ404|
| Đăng ký User và đăng nhập |200/200; JWT role URI=User với kiểu string|
| Username trùng, role ngoài danh sách, DTO không hợp lệ, password thiếu độ phức tạp |400; password lỗi có PasswordRequiresDigit từ UserManager|
| Sai mật khẩu, tài khoản không tồn tại, token sai định dạng |401|
| User xem danh sách, tìm kiếm/sắp xếp, xem theo id |200|
| User POST/PUT/DELETE sản phẩm |403/403/403|
| Admin xem danh sách |200|
| Admin POST sản phẩm thử |201, có id|
| Admin PUT sản phẩm thử và đọc lại |204/200, name/price thực sự được lưu|
| Admin DELETE sản phẩm thử và đọc lại |204/404|
| Danh sách sản phẩm gốc trước/sau |200 và JSON so sánh chính xác bằng nhau|

**9 kiểm tra Swagger UI đạt** bằng Playwright/Chromium headless: anonymous sản phẩm401; đăng ký User200; login sai401; login User200; Authorize User đọc sản phẩm200; User thêm403; đăng ký Admin qua API200; login Admin200; đổi Bearer Admin đọc sản phẩm200. Đã thao tác Try it out/Execute/Authorize thật, không chỉ đọc OpenAPI JSON.

**6 kiểm tra đạt trong Development khi tắt tùy chọn Admin**, và **6 kiểm tra đạt trong Production dù tùy chọn bật**: anonymous401; đăng ký Admin403; đăng nhập tên Admin bị từ chối401 (không tạo tài khoản); đăng ký User200; login User200, claims đúng; User đọc sản phẩm200. Tổng số kiểm tra HTTP: **40**, cộng **9** kiểm tra UI. Không in password/token/key thật.

Lệnh đã chạy:

```powershell
dotnet build .\23DTHB5_HuynhQuangKiet\23DTHB5_HuynhQuangKiet.csproj -c Release --no-restore
powershell -NoProfile -File .\scripts\Run-Week7Checks.ps1 -Swagger
powershell -NoProfile -File .\scripts\Run-Week7Checks.ps1 -DisableLocalAdminRegistration
powershell -NoProfile -File .\scripts\Run-Week7Checks.ps1 -Environment Production
powershell -NoProfile -File .\scripts\Start-Week7Development.ps1 -InitializeOnly
dotnet ef migrations has-pending-model-changes --project .\23DTHB5_HuynhQuangKiet\23DTHB5_HuynhQuangKiet.csproj -c Release --no-build -- --environment Development
dotnet ef database update --project .\23DTHB5_HuynhQuangKiet\23DTHB5_HuynhQuangKiet.csproj -c Release --no-build -- --environment Development
dotnet list .\23DTHB5_HuynhQuangKiet\23DTHB5_HuynhQuangKiet.csproj package --include-transitive --vulnerable --no-restore
```

Build Release: **0 lỗi**, còn **7 cảnh báo có sẵn** (CS0168 biến ex không dùng và CS8603 nullable trong repository). Build Debug ban đầu bị MSB3027/MSB3021 do executable đang được tiến trình khác dùng, nên không dừng tiến trình đó mà chuyển Release. EF còn cảnh báo Price chưa khai báo precision tường minh; không đổi cột trong bài này. NuGet audit báo **no vulnerable packages given the current sources**.

Script khởi tạo secret được kiểm tra thật; CLI user-secrets qua stdin của môi trường này lỗi BOM, nên script ghi UTF-8 không BOM vào đúng kho User Secrets chuẩn, giữ các thiết lập có sẵn. Không phải provider/cơ chế ký tùy biến. EF sau đó đọc cấu hình Development thành công.

Đã có review code độc lập theo requirements/prompt bổ sung: không có phát hiện Critical, Important hoặc Minor cần sửa; git diff --check HEAD đạt. Review chỉ đọc, các kết quả request/database ở trên do phiên triển khai chạy trực tiếp.

## Migration và bảo toàn dữ liệu

Connection string **không đổi**: server localhost\\SQLEXPRESS, database23DTHB5_HuynhQuangKiet, Windows authentication, TrustServerCertificate như repo.

Đã có bốn migration:

1. 20261224065339_khoiTaoModels
2. 20261224065520_InitialModel
3. 20261224091025_AddProductImage
4. **20261231060800_themIdentityUser**

Chỉ đổi tham chiếu kiểu trong các Designer và tên snapshot theo DbContext mới; không sửa Up/Down, không tạo migration trùng. EF báo **No changes have been made to the model since the last migration** và **The database is already up to date**. Không xóa/tạo lại database.

| Dữ liệu | Trước | Sau |
| --- | --- | --- |
| Products |3 dòng, checksum246052377|3 dòng, checksum246052377|
| ProductImages |0 dòng, checksumNULL|0 dòng, checksumNULL|
| Migration history |4|4|

Checksum tính trên toàn bộ trường sản phẩm/ảnh hiện có bằng CHECKSUM_AGG(BINARY_CHECKSUM(...)); bộ HTTP còn so sánh toàn bộ JSON sản phẩm trước/sau. Test đã xóa đúng sản phẩm tạm nó tạo. Identity có thêm tài khoản thử với tiền tố week7_/swagger_/public_user_; mật khẩu sinh trong process, không ghi ra báo cáo. Không can thiệp tài khoản cũ.

## File và diff

| Loại | File/nhóm |
| --- | --- |
| Đổi tên | Models/ApplicationDbcontext.cs → Models/ApplicationDbContext.cs; Migrations/ApplicationDbcontextModelSnapshot.cs → ApplicationDbContextModelSnapshot.cs |
| Chuyển DTO | Models/Authenticate/RegistrationModel.cs → Models/RegistrationModel.cs (thêm Role); Models/Authenticate/LoginModel.cs → Models/LoginModel.cs |
| Sửa backend | Program.cs; Controllers/AuthenticateController.cs; Controllers/ProductApiController.cs; Repositories/ProductRepository.cs; csproj (chỉ thêm UserSecretsId); appsettings.json; appsettings.Development.json |
| Metadata migration |4 file *.Designer.cs, chỉ cập nhật typeof(ApplicationDbContext); snapshot cập nhật tên type/class|
| Bỏ phần không dùng | Authentication/IdentitySeeder.cs; Models/Authenticate/JwtSettings.cs |
| Script cập nhật | Start-Week7Development.ps1; Run-Week7Checks.ps1; Test-Week7.ps1; Test-Week7Swagger.cjs |
| Tài liệu | README.md (chuyển UTF-16 sang UTF-8 để cập nhật); FLUTTER_API_CONTRACT.md mới; báo cáo này; nhãn lịch sử cho báo cáo/kế hoạch cũ; kế hoạch căn chỉnh mới |

[Diff backend/script đầy đủ](WEEK7_BACKEND_DIFF.patch) bao gồm cả DTO mới. Các báo cáo/hợp đồng là file Markdown riêng, không nhúng vào patch để tránh vòng lặp. Hai rename chỉ khác chữ hoa/thường được git mv ghi nhận trong index; những thay đổi khác giữ ở working tree. Tất cả **chưa commit/push**.

[Hợp đồng API cho Flutter](FLUTTER_API_CONTRACT.md) là tài liệu giao tiếp hiện tại: BASE_URL có /api/, endpoint, JSON mẫu, token, role URI/string hoặc array và mã lỗi.
