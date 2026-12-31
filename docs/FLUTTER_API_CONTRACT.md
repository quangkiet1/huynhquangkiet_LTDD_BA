# Hợp đồng API cho Flutter — Tuần 7

Backend ASP.NET Core `net10.0`; giữ SQL Server và dữ liệu sản phẩm của tuần trước. Phản hồi JSON dùng camelCase; khi đọc Map trong Flutter, dùng đúng tên trường bên dưới. Backend dùng mặc định ASP.NET Core, không phân biệt hoa/thường khi nhận tên thuộc tính JSON.

## BASE_URL

```dotenv
# Android Emulator truy cập backend đang chạy trên máy Windows:
BASE_URL=http://10.0.2.2:5132
```

Trên chính máy chạy backend: `http://localhost:5132`. Swagger: `http://localhost:5132/swagger/index.html`. Profile HTTPS: `https://localhost:7029`; thiết bị phải tin cậy chứng chỉ nếu dùng HTTPS. Điện thoại thật dùng IP LAN của máy Windows, cho backend lắng nghe trên địa chỉ LAN và mở cổng tương ứng. HTTP chỉ dùng cho phát triển; triển khai thực tế dùng HTTPS. Không thêm `/api` vào BASE_URL nếu nối nguyên route dưới đây.

## Đăng ký

`POST /api/Authenticate/register` — không cần Bearer.

```json
{
  "username": "flutter_user",
  "email": "flutter_user@example.com",
  "password": "<mat-khau-do-nguoi-dung-nhap>",
  "initials": "HQK"
}
```

`username`, `email`, `password` bắt buộc. Email hợp lệ; username/email tối đa 256 ký tự; `initials` tùy chọn, tối đa 5 ký tự. Mật khẩu theo Identity mặc định: ít nhất 6 ký tự, có chữ hoa, chữ thường, chữ số, ký tự đặc biệt.

Thành công **200**:

```json
{
  "status": true,
  "message": "User created successfully."
}
```

Tài khoản công khai luôn có role `User`. DTO không có trường `role`; nếu client gửi thêm `role`, trường đó bị bỏ qua và không cấp Admin. Trùng username/email, mật khẩu không đạt hoặc dữ liệu không hợp lệ trả **400**. Lỗi validation từ `[ApiController]` có dạng ProblemDetails với `errors`; lỗi Identity có `status`, `message`, `errors`. Đăng ký không trả token; gọi đăng nhập tiếp theo.

## Đăng nhập

`POST /api/Authenticate/login` — không cần Bearer.

```json
{
  "username": "flutter_user",
  "password": "<mat-khau-do-nguoi-dung-nhap>"
}
```

Thành công **200**:

```json
{
  "status": true,
  "message": "Logged in successfully.",
  "token": "<JWT_KHONG_PHAI_TOKEN_THAT>",
  "expiration": "<thoi-diem-het-han-UTC-dang-ISO-8601>"
}
```

Đọc chính xác `response['token']` và `response['status']` (không phải `Token`, `accessToken` hoặc `success`). Sai mật khẩu hoặc tài khoản không tồn tại trả **401**:

```json
{
  "status": false,
  "message": "Invalid username or password."
}
```

Thiếu trường bắt buộc trả **400**.

## Claim JWT chính xác

| Claim | Ý nghĩa | Kiểu |
| --- | --- | --- |
| `sub` | `AspNetUsers.Id`, định danh người dùng ổn định | string |
| `unique_name` | username; backend đọc qua `User.Identity.Name` | string |
| `role` | `User` hoặc `Admin`; có thể là mảng nếu sau này gán nhiều vai trò | string hoặc array of strings |
| `exp` | thời điểm hết hạn, Unix timestamp tính bằng **giây**, UTC | number |
| `nbf` | thời điểm bắt đầu có hiệu lực, Unix seconds | number |
| `jti` | ID riêng của token | string |
| `iss` | `Week7ProductApi` | string |
| `aud` | `Week7Flutter` | string |

Thời hạn mặc định 1 giờ. Backend tắt đổi tên claim (`MapInboundClaims = false`), dùng `NameClaimType = unique_name`, `RoleClaimType = role`; không dùng URI claim dài của `ClaimTypes.Role`. Flutter chuẩn hóa `role` thành danh sách trước khi kiểm tra có `Admin`. Decode JWT chỉ để hiển thị/điều hướng; backend xác minh chữ ký, issuer, audience và hạn dùng ở mỗi request. Tham khảo [hướng dẫn claim mapping của Microsoft](https://learn.microsoft.com/en-us/aspnet/core/security/authentication/claims).

## Gửi Bearer và quyền truy cập

```http
Authorization: Bearer <gia-tri-response-token>
Content-Type: application/json
```

Không thêm dấu ngoặc kép quanh token, không gửi `Bearer Bearer ...` và không đưa token vào URL. Trong Swagger, nút **Authorize** chỉ nhập giá trị token; Swagger tự thêm tiền tố Bearer.

| Method | Route | Quyền |
| --- | --- | --- |
| GET | `/api/Authenticate/me` | Đã đăng nhập |
| GET | `/api/Authenticate/admin` | Admin |
| GET | `/api/ProductApi` | Đã đăng nhập |
| GET | `/api/ProductApi/{id}` | Đã đăng nhập |
| GET | `/api/ProductApi/search?keyword=...&sortBy=asc` | Đã đăng nhập |
| POST | `/api/ProductApi` | Admin |
| PUT | `/api/ProductApi/{id}` | Admin |
| DELETE | `/api/ProductApi/{id}` | Admin |

`GET /api/Authenticate/me` trả `{ "id": "<sub>", "username": "<unique_name>", "roles": ["User"] }`. API Admin trả `{ "message": "Admin access granted." }`.

**401**: chưa có token, token không hợp lệ hoặc đã hết hạn; Flutter đưa về đăng nhập. **403**: đã xác thực nhưng thiếu quyền; hiển thị không có quyền. Đề yêu cầu phân quyền lấy danh sách sản phẩm nhưng không chỉ rõ ma trận quyền: bản này cho người đăng nhập đọc, Admin thêm/sửa/xóa. Các route và JSON sản phẩm giữ nguyên.

## Khởi chạy và tạo Admin thử phía server

Từ thư mục solution:

```powershell
dotnet tool restore
dotnet restore .\23DTHB5_HuynhQuangKiet\23DTHB5_HuynhQuangKiet.csproj
dotnet ef database update --project .\23DTHB5_HuynhQuangKiet\23DTHB5_HuynhQuangKiet.csproj -- --environment Development
powershell -NoProfile -File .\scripts\Start-Week7Development.ps1 -CreateAdmin
```

Script hỏi mật khẩu bằng nhập kín; username mặc định `week7_admin`, email `week7_admin@example.invalid`. Có thể truyền `-AdminUsername` và `-AdminEmail`. Sau đó đăng nhập bằng tài khoản này qua cùng route login. Script chỉ truyền mật khẩu cho process backend, không ghi vào source hoặc in ra màn hình. Chạy lần sau không tạo mới: bỏ `-CreateAdmin`.

Seeder chỉ bật khi môi trường **Development** và `DevelopmentAdmin:Enabled=true`; dùng `UserManager`/`RoleManager`. Các biến cấu hình tương ứng: `DevelopmentAdmin__Enabled`, `DevelopmentAdmin__Username`, `DevelopmentAdmin__Email`, `DevelopmentAdmin__Password`. Nếu username đã là tài khoản User, seeder từ chối nâng quyền; chọn username Admin mới. Nếu đã là Admin, seeder giữ mật khẩu cũ, không reset.

Trong Development, nếu không cung cấp `JWTKey__Secret`, backend tạo khóa ngẫu nhiên trong bộ nhớ; khởi động lại sẽ vô hiệu token cũ. Muốn giữ hiệu lực qua lần khởi động, cung cấp khóa riêng ít nhất 32 byte bằng cấu hình bí mật phía server. Ngoài Development bắt buộc cấu hình khóa này; không lưu khóa vào ứng dụng Flutter hoặc commit vào appsettings. Issuer, audience và hạn dùng đặt ở `JWTKey` trong `appsettings.json`.

## Chạy lại kiểm thử

Build trước, sau đó chạy `powershell -NoProfile -File .\scripts\Run-Week7Checks.ps1`. Script tạo tài khoản thử User/Admin với thông tin sinh trong bộ nhớ và dừng server sau khi kiểm tra. Không chạy đồng thời một backend khác trên cổng 5132.

Thêm `-Swagger` để kiểm tra cả UI, cần Node.js và Playwright/Chromium đã cài. Có thể chỉ định module qua `WEEK7_PLAYWRIGHT_MODULE` và đường dẫn trình duyệt qua `WEEK7_CHROMIUM_EXECUTABLE`; không cần các thành phần này để chạy backend hoặc bộ kiểm tra HTTP.
