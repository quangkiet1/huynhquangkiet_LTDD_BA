# Hợp đồng API cho Flutter — Tuần 7, Bước 8

Hợp đồng hiện tại thay thế bản trước. Chỉ backend được sửa; chưa sửa Flutter. Giữ .NET 10 và Identity/JWT/EF Core 10.0.16.

## URL thực tế

Profile repo: HTTP `http://localhost:5132`, HTTPS `https://localhost:7029`. Lần kiểm thử này chạy Release tại **`http://127.0.0.1:5187`**, tránh tiến trình Debug hiện có. Swagger: `/swagger/index.html` trong Development.

```dotenv
# Máy backend / Android USB sau adb reverse tcp:5132 tcp:5132
BASE_URL=http://127.0.0.1:5132/api/
```

**Giữ `/api/` và dấu `/` cuối.** Flutter nối `BASE_URL + 'Authenticate/login'`. Android Emulator dùng `http://10.0.2.2:5132/api/`; muốn gọi đúng server kiểm thử dùng `http://127.0.0.1:5187/api/`. Điện thoại LAN cần IP/binding phù hợp. Đăng ký Admin thực hành chỉ cho request loopback trên máy backend. HTTP chỉ dùng phát triển; triển khai công khai dùng HTTPS và Production.

## Đăng ký

**POST `/api/Authenticate/register`**, không cần Bearer:

```json
{
  "username": "user_demo",
  "email": "user_demo@example.com",
  "password": "<mat-khau-do-nguoi-dung-nhap>",
  "initials": "US",
  "role": "User"
}
```

Thử Admin: đổi username/email và gửi `"role": "Admin"`. Người dùng được chọn role qua request; không phải tạo Admin bằng script.

- Username/Email/Password bắt buộc; username/email tối đa 256 ký tự, email hợp lệ.
- Initials tùy chọn, tối đa 5 ký tự. Mật khẩu tối thiểu 6 ký tự, có chữ hoa, chữ thường, chữ số, ký tự đặc biệt theo Identity mặc định.
- Role không rỗng chỉ chấp nhận chính xác **Admin** hoặc **User**. Role bỏ/null/rỗng vẫn tạo tài khoản nhưng không gán role, đúng luồng tùy chọn của bài; tài khoản đó không vào được API sản phẩm (403).
- Đăng ký Admin chỉ khi đồng thời **Development**, `Authentication:AllowLocalAdminRegistration=true` và request loopback. appsettings.Development bật tùy chọn thực hành. Ngoài điều kiện này trả **403** trước khi tạo tài khoản; Production luôn chặn dù tùy chọn đặt true.

Thành công **200**:

```json
{"status": true, "message": "User created successfully"}
```

Trùng username/email hoặc mật khẩu không đạt: **400**, có `status: false`, `message`, có thể thêm `errors`. DTO/role sai: **400** ProblemDetails có `errors`. Lỗi tạo/gán role: **500**, `status: false`, `message`; tài khoản rollback. Đăng ký không trả token.

## Đăng nhập

**POST `/api/Authenticate/login`**, không cần Bearer:

```json
{"username": "user_demo", "password": "<mat-khau-do-nguoi-dung-nhap>"}
```

Thành công **200**:

```json
{"status": true, "message": "Logged in successfully", "token": "<JWT_DA_AN_KHONG_PHAI_TOKEN_THAT>"}
```

Đọc chính xác **`data['token']`**, kiểm tra **`data['status'] == true`**; không dùng `Token`, `accessToken` hoặc `success`. Phản hồi dùng camelCase; backend nhận tên thuộc tính JSON không phân biệt hoa/thường. Không có trường expiration riêng; đọc exp từ JWT.

Sai mật khẩu hoặc tài khoản không tồn tại: **401**:

```json
{"status": false, "message": "Invalid username or password"}
```

Thiếu trường bắt buộc: **400**, ProblemDetails.

## Claim JWT chính xác

Theo prompt bổ sung, authClaims dùng ClaimTypes.Name/Role và GenerateToken tạo JwtSecurityToken trực tiếp. Do đó payload dùng **URI đầy đủ**, không phải role/unique_name:

| Claim | Ý nghĩa | Kiểu |
| --- | --- | --- |
| `http://schemas.xmlsoap.org/ws/2005/05/identity/claims/name` | Username | string |
| **`http://schemas.microsoft.com/ws/2008/06/identity/claims/role`** | Quyền | **string** khi một role; **array of strings** nếu nhiều role; không có claim nếu không có role |
| `jti` | ID token | string |
| `nbf` | Bắt đầu hiệu lực, UTC Unix seconds | number |
| `exp` | Hết hạn, UTC Unix seconds | number |
| `iss` | `https://localhost:7029` | string |
| `aud` | `https://localhost:7029` | string |

Không có sub trong bản theo mẫu này. Hạn mặc định **1 giờ**, từ `JWTKey:Expiry`. Issuer/Audience là định danh xác thực, không phải BASE_URL gọi API. Flutter đọc đúng URI role và chuẩn hóa string thành danh sách trước khi xét Admin/User. Decode phục vụ giao diện; backend xác minh chữ ký/thuật toán/issuer/audience/thời hạn. Token của cấu hình cũ có thể không dùng được; đăng nhập lại.

## Bearer và API sản phẩm

```http
Authorization: Bearer <gia-tri-data-token>
Content-Type: application/json
```

Không thêm dấu ngoặc kép, không đặt token vào URL. Trong Swagger, Authorize chỉ nhập JWT; Swagger tự thêm Bearer.

| Method | Endpoint nối sau BASE_URL | Quyền | Thành công |
| --- | --- | --- | --- |
| GET | `ProductApi` | Admin hoặc User | 200, danh sách |
| GET | `ProductApi/{id}` | Admin hoặc User | 200 hoặc 404 |
| GET | `ProductApi/search?keyword=...&sortBy=asc` | Admin hoặc User | 200, danh sách |
| POST | `ProductApi` | Admin | 201, sản phẩm và Location |
| PUT | `ProductApi/{id}` | Admin | 204 |
| DELETE | `ProductApi/{id}` | Admin | 204 |

POST giữ JSON sản phẩm `{ "name": "San pham thu", "price": 17.25, "description": "Mo ta", "image": null, "images": [] }`. PUT thêm id khớp route. Giữ cấu trúc Product/ProductImages, tìm kiếm và sắp xếp.

| HTTP lỗi | Cách xử lý |
| --- | --- |
| 400 | Validation/trùng tài khoản; PUT kiểm tra id khớp route |
| 401 | Chưa đăng nhập, token sai/hết hạn, sai mật khẩu: đăng nhập lại |
| 403 | Thiếu role; hoặc đăng ký Admin ngoài local practice |
| 404 | Không có sản phẩm/route |
| 500 | Lỗi server/tạo/gán role; không coi là thành công |

401/403 từ middleware có thể không có JSON body; xử lý theo HTTP status. Hai route tự bổ sung `/api/Authenticate/me` và `/api/Authenticate/admin` đã bỏ; không còn dùng để kiểm tra quyền.

## Khởi chạy và cấu hình bí mật

```powershell
dotnet tool restore
dotnet restore .\23DTHB5_HuynhQuangKiet\23DTHB5_HuynhQuangKiet.csproj
powershell -NoProfile -File .\scripts\Start-Week7Development.ps1 -InitializeOnly
dotnet ef database update --project .\23DTHB5_HuynhQuangKiet\23DTHB5_HuynhQuangKiet.csproj --configuration Release -- --environment Development
powershell -NoProfile -File .\scripts\Start-Week7Development.ps1
```

Script khởi tạo **JWTKey:Secret** một lần vào file .NET User Secrets ngoài repo, giữ lại khóa qua lần chạy sau, không tạo tài khoản Admin. Backend dùng IConfiguration chuẩn; đã bỏ IdentitySeeder/JwtSettings và việc tạo khóa ngẫu nhiên trong API. Có thể cấu hình bằng User Secrets hoặc biến môi trường **JWTKey__Secret**. Khóa tối thiểu 32 byte, không đưa vào Flutter/appsettings/repo; thiếu khóa thì backend từ chối khởi động.

Cấu hình hiện tại dùng `JWTKey:Secret`, **`JWTKey:Issuer`**, **`JWTKey:Audience`**, **`JWTKey:Expiry`** (giờ), không còn ValidIssuer/ValidAudience/TokenExpiryTimeInHour. Nếu 5132 có server cũ, khởi động lại server của bạn để dùng code mới, hoặc chạy script với `-Url http://127.0.0.1:5187`.

## Chạy lại kiểm thử

```powershell
dotnet build .\23DTHB5_HuynhQuangKiet\23DTHB5_HuynhQuangKiet.csproj -c Release
powershell -NoProfile -File .\scripts\Run-Week7Checks.ps1
powershell -NoProfile -File .\scripts\Run-Week7Checks.ps1 -DisableLocalAdminRegistration
powershell -NoProfile -File .\scripts\Run-Week7Checks.ps1 -Environment Production
```

Thêm `-Swagger` cho bộ local nếu có Node.js, Playwright, Chromium; hỗ trợ `WEEK7_PLAYWRIGHT_MODULE`, `WEEK7_CHROMIUM_EXECUTABLE`. HTTP test không cần Playwright. Server kiểm thử riêng dùng cổng 5187 và tự dừng, không dừng server của bạn. Test tạo tài khoản thử, CRUD đúng sản phẩm do test tạo rồi xóa, xác nhận dữ liệu sản phẩm gốc không đổi; không in bí mật.
