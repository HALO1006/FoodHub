# FoodHub

FoodHub là hệ thống đặt và giao đồ ăn trực tuyến. Khách hàng tìm nhà hàng, chọn món và đặt hàng; nhà hàng nhận và chuẩn bị đơn; shipper giao món; quản trị viên vận hành toàn bộ hệ thống.

Dự án gồm hai phần:

- **`foodhub-backend`**: REST API viết bằng Spring Boot, dùng PostgreSQL và Redis. Đã có luồng đặt hàng đầy đủ, từ đăng ký tài khoản đến giao hàng thành công.
- **`foodhub_mobile`**: ứng dụng Flutter. Đã có đầy đủ phần tài khoản (đăng ký, đăng nhập bằng email/số điện thoại, Google hoặc GitHub, quên mật khẩu bằng mã OTP, điều hướng theo vai trò); các chức năng khác đang phát triển.

> Muốn chạy chương trình ngay? Xem [Hướng dẫn cài đặt và chạy](#hướng-dẫn-cài-đặt-và-chạy) ở cuối trang.

## Chức năng

### Khách hàng (`CUSTOMER`)

- Đăng ký, đăng nhập, quản lý hồ sơ và nhiều địa chỉ nhận hàng
- Tìm nhà hàng theo tên, danh mục, đánh giá hoặc khoảng cách; tìm món không cần gõ dấu
- Giỏ hàng có tùy chọn món như size, topping
- Đặt hàng, áp dụng mã giảm giá, hủy đơn, xem lịch sử và vị trí shipper
- Đánh giá đơn hàng, lưu nhà hàng yêu thích, nhận thông báo trong hệ thống

### Nhà hàng (`RESTAURANT`)

- Đăng ký nhà hàng, cập nhật thông tin, giờ mở cửa, mở hoặc đóng nhận đơn
- Quản lý món ăn, giá khuyến mãi, tùy chọn và tình trạng còn/hết món
- Xác nhận, từ chối, chuẩn bị đơn và báo món sẵn sàng

### Shipper (`SHIPPER`)

- Xem đơn đang chờ và nhận đơn
- Xác nhận lấy món, cập nhật vị trí, báo giao thành công hoặc thất bại

### Quản trị (`ADMIN`)

- Xem thống kê, khóa hoặc mở tài khoản, duyệt nhà hàng
- Quản lý danh mục, mã giảm giá và xem toàn bộ đơn hàng

## Trạng thái dự án

| Thành phần | Trạng thái |
|---|---|
| Backend REST API | Hoạt động |
| Thanh toán COD | Hoạt động |
| Thanh toán VNPAY | Đã tạo link thanh toán và xác minh IPN; chưa kiểm thử với sandbox thật |
| Thanh toán MoMo | Đã xác minh IPN; chưa tạo link thanh toán |
| Đặt lại mật khẩu | Mã OTP 6 số gửi qua email (cần cấu hình SMTP); chưa gửi qua SMS |
| Đăng nhập Google | Hoạt động khi đã cấu hình OAuth Client ID (xem [Cấu hình đăng nhập Google](#cấu-hình-đăng-nhập-google)) |
| Đăng nhập GitHub | Hoạt động khi đã cấu hình OAuth App (xem [Cấu hình đăng nhập GitHub](#cấu-hình-đăng-nhập-github)) |
| Hoàn tiền | Thông báo để quản trị viên hoàn thủ công |
| Thông báo | Lưu trong hệ thống; chưa đẩy về điện thoại |
| Ảnh | Lưu đường dẫn ảnh; chưa có chức năng upload |
| Ứng dụng Flutter | Đã có màn chào mừng, đăng nhập (email, số điện thoại, Google, GitHub), đăng ký, quên mật khẩu bằng OTP, đăng xuất, tự làm mới token và khung giao diện cho 4 vai trò; giao diện quản trị và Shipper dùng dữ liệu thật; Shipper có thông báo tức thời và gửi vị trí GPS; màn hình nghiệp vụ của khách hàng và nhà hàng chưa có |

## Công nghệ

- **Backend:** Java 21, Spring Boot 4.2, Spring Web MVC, Spring Data JPA, Spring Security (JWT), Bean Validation, Lombok
- **Cơ sở dữ liệu:** PostgreSQL 16, quản lý phiên bản bằng Flyway
- **Cache:** Redis 7
- **Tài liệu API:** SpringDoc OpenAPI (Swagger UI)
- **Kiểm thử:** JUnit 5, Testcontainers
- **Mobile:** Flutter (Dart SDK `^3.14.0`)
- **Hạ tầng cục bộ:** Docker Compose (PostgreSQL 16, Redis 7)

## Cấu trúc dự án

### Tổng quan và backend

```text
FoodHub/
├── docker-compose.yml            # PostgreSQL, Redis và backend (tùy chọn)
├── foodhub-backend/
│   ├── Dockerfile
│   └── src/main/
│       ├── java/com/foodhub/
│       │   ├── auth/             # Đăng ký, đăng nhập, token
│       │   ├── user/             # Hồ sơ, địa chỉ
│       │   ├── restaurant/       # Nhà hàng
│       │   ├── category/         # Danh mục
│       │   ├── product/          # Món ăn và tùy chọn
│       │   ├── cart/             # Giỏ hàng
│       │   ├── order/            # Đơn hàng và luồng trạng thái
│       │   ├── payment/          # COD, VNPAY, MoMo
│       │   ├── delivery/         # Giao hàng, theo dõi vị trí
│       │   ├── voucher/          # Mã giảm giá
│       │   ├── review/           # Đánh giá
│       │   ├── favorite/         # Nhà hàng yêu thích
│       │   ├── notification/     # Thông báo
│       │   ├── admin/            # Quản trị
│       │   ├── security/         # JWT, thông tin người dùng đăng nhập
│       │   ├── config/           # Phân quyền, CORS, OpenAPI, cache, dữ liệu khởi tạo
│       │   └── common/           # Response, exception, tiện ích
│       └── resources/
│           ├── application.yaml
│           └── db/migration/     # Script Flyway
└── foodhub_mobile/               # Ứng dụng Flutter, xem bên dưới
```

Backend là một modular monolith: một ứng dụng Spring Boot chia thành các module nghiệp vụ. Mỗi module được chia theo lớp `controller`, `service`, `repository`, `entity`, `dto`.

### Mobile (`foodhub_mobile`)

Cấu trúc chia theo tính năng (feature-first). Phần lớn thư mục mới được tạo sẵn và còn trống; các file `.gitkeep` chỉ để Git giữ thư mục, hãy xóa khi thêm file thật.

```text
foodhub_mobile/
├── lib/
│   ├── main.dart                 # Điểm khởi chạy
│   ├── app/
│   │   ├── app.dart              # MaterialApp
│   │   ├── router.dart           # Khai báo đường dẫn màn hình
│   │   ├── theme.dart            # Màu sắc, kiểu chữ
│   │   └── shells/               # Khung màn hình và thanh điều hướng của từng vai trò
│   ├── core/                     # Nền tảng kỹ thuật, không chứa nghiệp vụ
│   │   ├── config/               # Base URL và cấu hình môi trường
│   │   ├── constants/            # Hằng số, danh sách endpoint
│   │   ├── exceptions/           # Lỗi API, chuyển errorCode thành thông báo
│   │   ├── network/
│   │   │   └── interceptors/     # Gắn JWT, tự làm mới token
│   │   ├── storage/              # Lưu token và dữ liệu cục bộ
│   │   └── utils/                # Định dạng tiền, ngày giờ, kiểm tra dữ liệu
│   ├── shared/                   # Dùng chung giữa các tính năng
│   │   ├── enums/                # Vai trò, trạng thái đơn, trạng thái thanh toán
│   │   ├── models/               # ApiResponse, PageResponse
│   │   ├── state/                # Tải dữ liệu cho màn hình, giữ trạng thái tải/lỗi
│   │   └── widgets/              # Nút, ô nhập, trạng thái tải/lỗi/rỗng
│   └── features/
│       ├── auth/                 # Chào mừng, đăng nhập (cả Google, GitHub), đăng ký, quên mật khẩu bằng OTP
│       ├── home/                 # Trang chủ
│       ├── profile/              # Hồ sơ, đổi mật khẩu
│       ├── address/              # Địa chỉ nhận hàng
│       ├── restaurant/           # Danh sách, chi tiết nhà hàng
│       ├── category/             # Danh mục
│       ├── product/              # Tìm kiếm, chi tiết món
│       ├── cart/                 # Giỏ hàng
│       ├── order/                # Đặt hàng, lịch sử, chi tiết đơn
│       ├── payment/              # COD, VNPAY, MoMo
│       ├── delivery/             # Khách theo dõi giao hàng
│       ├── voucher/              # Mã giảm giá
│       ├── review/               # Đánh giá
│       ├── favorite/             # Nhà hàng yêu thích
│       ├── notification/         # Thông báo
│       ├── restaurant_owner/     # Nhà hàng: quản lý món và đơn hàng
│       ├── shipper/              # Shipper: nhận đơn, giao hàng, gửi vị trí
│       └── admin/                # Quản trị hệ thống
├── assets/
│   ├── images/
│   ├── icons/
│   └── fonts/
├── test/
│   ├── core/                     # Test cho lib/core
│   └── features/                 # Test cho từng tính năng
└── integration_test/             # Test luồng hoàn chỉnh trên thiết bị
```

Mỗi tính năng có cùng cấu trúc:

```text
features/<tên_tính_năng>/
├── data/
│   ├── models/                   # Dữ liệu request/response của API
│   └── repositories/             # Gọi API và trả về model
└── presentation/
    ├── pages/                    # Màn hình
    ├── state/                    # Quản lý trạng thái màn hình
    └── widgets/                  # Widget chỉ dùng trong tính năng này
```

Quy ước:

- Luồng phụ thuộc: `pages`/`widgets` → `state` → `repositories` → `core/network`. Màn hình không gọi API trực tiếp.
- Thành phần dùng ở nhiều tính năng thì chuyển sang `shared/`; `core/` và `shared/` không phụ thuộc vào `features/`.
- Tên file viết dạng `snake_case`, ví dụ `login_page.dart`, `order_repository.dart`, `order_model.dart`.
- Mỗi nhóm API của backend ứng với một tính năng. API quản lý nhà hàng (`/restaurant/me/**`) nằm trong `restaurant_owner`, API `/shipper/**` trong `shipper`, API `/admin/**` trong `admin`.
- Trước khi dùng ảnh, icon hoặc font, khai báo thư mục `assets` tương ứng trong `pubspec.yaml`.

Thứ tự phát triển đề xuất: `core` và `shared` → `auth` → `home`, `restaurant`, `product` → `cart` → `address`, `order` → `restaurant_owner` → `shipper`, `delivery` → các tính năng còn lại.

### Thay đổi cấu trúc database

Không sửa bảng thủ công và không sửa file migration đã chạy. Hãy thêm file mới vào `src/main/resources/db/migration`, ví dụ `V3__them_cot_xyz.sql`, rồi cập nhật entity tương ứng. Nếu entity không khớp database, backend sẽ báo lỗi ngay khi khởi động.

## REST API

Base URL: `http://localhost:8080/api/v1`

API cần đăng nhập nhận JWT qua header:

```http
Authorization: Bearer <accessToken>
```

Ví dụ đăng nhập:

```bash
curl -X POST http://localhost:8080/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"identifier": "admin@example.com", "password": "mat-khau-cua-ban"}'
```

`identifier` nhận email hoặc số điện thoại (tên trường cũ `email` vẫn dùng được).

### API tài khoản

| Endpoint | Body | Kết quả |
|---|---|---|
| `POST /auth/register` | `email`, `password`, `fullName`, `phone`, `role` | Tạo tài khoản. Mật khẩu 8–100 ký tự, có cả chữ và số. `SHIPPER` chưa có token và chưa đăng nhập được cho đến khi admin duyệt |
| `POST /auth/login` | `identifier`, `password` | `accessToken`, `refreshToken`, `user` |
| `POST /auth/google` | `idToken` (Google ID token lấy trên app) | Như đăng nhập. Lần đầu tự tạo tài khoản `CUSTOMER`; email trùng tài khoản có sẵn thì liên kết vào tài khoản đó; nếu email đó chưa xác minh thì mật khẩu cũ bị vô hiệu |
| `POST /auth/github` | `code` (mã GitHub cấp cho app), `codeVerifier` (PKCE) | Như đăng nhập. Tạo hoặc liên kết tài khoản giống Google, theo email chính đã xác minh trên GitHub |
| `POST /auth/refresh` | `refreshToken` | Cặp token mới; refresh token cũ hết hiệu lực |
| `POST /auth/logout` | `refreshToken` | Thu hồi refresh token (cần access token) |
| `POST /auth/forgot-password` | `identifier` | Gửi mã 6 số đến email của tài khoản. Hiệu lực 10 phút, mỗi phút gửi tối đa 1 lần |
| `POST /auth/verify-reset-code` | `identifier`, `code` | `resetToken` (hiệu lực 15 phút). Sai 5 lần thì mã bị hủy |
| `POST /auth/reset-password` | `token`, `newPassword` | Đổi mật khẩu và đăng xuất mọi thiết bị |

Mã lỗi riêng của tài khoản: `INVALID_CREDENTIALS` (401, sai tài khoản hoặc mật khẩu), `TOO_MANY_LOGIN_ATTEMPTS` (429, sai quá 5 lần trong 15 phút), `ACCOUNT_LOCKED` và `ACCOUNT_INACTIVE` (403, chỉ báo khi mật khẩu đúng), `EMAIL_EXISTS` và `PHONE_EXISTS` (409), `GOOGLE_TOKEN_INVALID`, `GOOGLE_EMAIL_UNVERIFIED` (401), `GOOGLE_LOGIN_DISABLED` (503, máy chủ chưa cấu hình Google), `GITHUB_CODE_INVALID`, `GITHUB_EMAIL_UNVERIFIED` (401), `GITHUB_ACCOUNT_CONFLICT` (409), `GITHUB_LOGIN_DISABLED`, `GITHUB_LOGIN_MISCONFIGURED`, `GITHUB_UNAVAILABLE` (503), `RESET_CODE_INVALID`, `RESET_CODE_EXPIRED`, `RESET_CODE_LOCKED`, `RESET_TOKEN_INVALID`, `RESET_TOKEN_EXPIRED` (400).

Phần lớn API trả về cùng một cấu trúc. Riêng webhook thanh toán trả lời theo định dạng của từng cổng.

```json
{
  "success": true,
  "message": "Thành công",
  "data": {},
  "timestamp": "2026-12-01T09:00:00Z"
}
```

Khi có lỗi:

```json
{
  "success": false,
  "message": "Không tìm thấy sản phẩm",
  "errorCode": "PRODUCT_NOT_FOUND",
  "timestamp": "2026-12-01T09:00:00Z"
}
```

Lỗi `VALIDATION_ERROR` có thêm `data` chứa thông báo theo từng trường. Với danh sách phân trang (tham số `page`, `size`; tối đa 100 mục), `data` gồm `content`, `page`, `size`, `totalElements`, `totalPages`.

| Status | Ý nghĩa |
|---|---|
| 200 / 201 | Thành công / Tạo thành công |
| 400 | Dữ liệu không hợp lệ |
| 401 | Chưa đăng nhập |
| 403 | Không có quyền |
| 404 | Không tìm thấy, hoặc không được phép xem |
| 409 | Xung đột dữ liệu hoặc sai trạng thái |
| 500 | Lỗi hệ thống |

### Các nhóm API

| Nhóm | Endpoint | Quyền |
|---|---|---|
| Tài khoản | `/auth/*` | Công khai, trừ `/auth/logout` |
| Hồ sơ, địa chỉ | `/users/me`, `/users/me/addresses` | Đã đăng nhập |
| Nhà hàng | `/restaurants`, `/restaurant/me` | Xem: công khai; quản lý: `RESTAURANT` |
| Danh mục | `/categories` | Xem: công khai; thay đổi: `ADMIN` |
| Món ăn | `/products`, `/restaurant/me/products` | Xem: công khai; quản lý: `RESTAURANT` |
| Giỏ hàng | `/cart`, `/cart/items` | `CUSTOMER` |
| Đơn hàng | `/orders`, `/restaurant/me/orders` | Theo vai trò và quyền trên từng đơn |
| Thanh toán | `/orders/{id}/payments`, `/payments/{id}` | Khởi tạo, thử lại: `CUSTOMER`; xem: người liên quan đến đơn |
| Webhook thanh toán | `/payments/webhook/{provider}` | Công khai, xác minh bằng chữ ký |
| Hồ sơ Shipper | `/shipper-profile` | Đã đăng nhập: khách gửi hồ sơ tại đây |
| Giao hàng | `/shipper/**`, `/orders/{id}/tracking` | `SHIPPER` có hồ sơ đã duyệt; theo dõi: người liên quan đến đơn |
| Thông báo tức thời | WebSocket `/ws` | Gửi access token trong tin nhắn đầu tiên |
| Mã giảm giá | `/vouchers`, `/vouchers/validate` | Xem: công khai; kiểm tra: đã đăng nhập |
| Đánh giá | `/reviews`, `/restaurants/{id}/reviews` | Xem: công khai; viết, sửa: `CUSTOMER`; xóa: người viết hoặc `ADMIN` |
| Yêu thích | `/favorites` | `CUSTOMER` |
| Thông báo | `/notifications` | Đã đăng nhập |
| Quản trị | `/admin/**`, xem bảng dưới | `ADMIN` |

Các API quản trị (`ADMIN`). Danh sách nào cũng lọc, tìm theo `keyword` và phân trang cùng lúc được:

| Endpoint | Chức năng |
|---|---|
| `GET /admin/dashboard` | Số liệu tổng quan, 5 đơn và 5 nhà hàng mới nhất |
| `GET /admin/report?from=&to=&group=DAY` | Thống kê theo `DAY`, `MONTH`, `YEAR` (giờ Việt Nam) của các đơn đặt từ `from` đến trước `to` |
| `GET /admin/users?role=&status=&keyword=` | Tìm theo tên, email, số điện thoại |
| `PATCH /admin/users/{id}/status` | Khóa (`BANNED`) hoặc mở (`ACTIVE`); tài khoản bị khóa mất quyền truy cập ngay |
| `GET /admin/restaurants?status=&keyword=` | Kèm thông tin chủ quán |
| `POST /admin/restaurants/{id}/approve`, `/reject`, `/lock`, `/unlock` | `/reject` và `/lock` phải có `reason` |
| `GET /admin/shippers?status=&keyword=` | `status` là `PENDING`, `ACTIVE` hoặc `LOCKED` |
| `POST /admin/shippers/{userId}/approve`, `/reject`, `/lock`, `/unlock` | Không khóa được Shipper đang giữ đơn |
| `GET /admin/orders?keyword=&status=&from=&to=&needsRefund=` | `keyword` là mã đơn |
| `GET /admin/orders/{id}`, `POST /admin/orders/{id}/refund` | Chi tiết và lịch sử; đánh dấu đã hoàn tiền thủ công |
| `GET /admin/categories` | Gồm cả danh mục đang ẩn; thêm, sửa, xóa qua `/categories` |
| `/admin/vouchers`, `PATCH /admin/vouchers/{id}/active` | Lọc theo `state`; voucher đã có khách dùng thì chỉ tắt được, không xóa được |

Ví dụ tìm kiếm (không phân biệt dấu tiếng Việt):

```http
GET /restaurants?keyword=pho&page=0&size=10
GET /restaurants?categoryId=<id>&sort=rating
GET /restaurants?latitude=10.77&longitude=106.69
GET /products?restaurantId=<id>&available=true
```

`sort` của `/restaurants` nhận `rating`, `newest`, `name`, `distance` (`distance` cần có tọa độ).

### Ví dụ: tạo đơn hàng

```http
POST /api/v1/orders
Authorization: Bearer <accessToken>
Idempotency-Key: <chuỗi duy nhất cho mỗi lần đặt>
Content-Type: application/json

{
  "addressId": "<id địa chỉ>",
  "voucherCode": "FOODHUB10",
  "paymentMethod": "COD",
  "customerNote": "Giao hàng gọi trước khi đến"
}
```

Kết quả `201 Created`:

```json
{
  "success": true,
  "message": "Đặt hàng thành công",
  "data": {
    "orderId": "<id đơn hàng>",
    "orderCode": "FH202612010001",
    "status": "PENDING",
    "subtotalAmount": 180000.0,
    "discountAmount": 18000,
    "deliveryFee": 15000,
    "totalAmount": 177000.0,
    "paymentMethod": "COD",
    "paymentStatus": "UNPAID"
  },
  "timestamp": "2026-12-01T09:00:00Z"
}
```

Các món lấy từ giỏ hàng trên server. Backend tự tính giá món, tùy chọn, phí giao và giảm giá; mọi số tiền do client gửi đều bị bỏ qua. Toàn bộ thao tác nằm trong một transaction: nếu một bước lỗi thì không có đơn nào được tạo và giỏ hàng giữ nguyên.

`Idempotency-Key` không bắt buộc nhưng nên dùng: tạo một UUID cho mỗi lần khách bấm đặt và gửi lại đúng giá trị đó khi thử lại. Backend trả về đơn đã tạo thay vì tạo thêm đơn mới.

Số tiền có thể ở dạng số nguyên hoặc thập phân, nên phía Flutter hãy đọc bằng kiểu `num`.

## Quy tắc nghiệp vụ

### Luồng đơn hàng

```mermaid
stateDiagram-v2
    [*] --> PENDING: Khách đặt món
    PENDING --> CONFIRMED: Nhà hàng xác nhận
    CONFIRMED --> PREPARING: Bắt đầu chuẩn bị
    PREPARING --> READY_FOR_PICKUP: Món sẵn sàng
    READY_FOR_PICKUP --> PICKED_UP: Shipper lấy món
    PICKED_UP --> DELIVERING: Gửi vị trí lần đầu
    DELIVERING --> DELIVERED: Giao thành công
    PENDING --> REJECTED: Nhà hàng từ chối
    PENDING --> CANCELLED: Khách hủy
    CONFIRMED --> CANCELLED: Khách hủy
    PICKED_UP --> CANCELLED: Giao thất bại
    DELIVERING --> CANCELLED: Giao thất bại
    DELIVERED --> [*]
    REJECTED --> [*]
    CANCELLED --> [*]
```

- Client không tự gán trạng thái đơn. Backend kiểm tra vai trò và trạng thái hiện tại, rồi ghi lại lịch sử mỗi lần chuyển.
- Đơn được đưa vào danh sách chờ shipper ngay khi nhà hàng xác nhận. Shipper báo thất bại trước khi lấy món thì đơn quay lại danh sách này.
- Shipper chỉ xem và nhận được đơn khi hồ sơ đã được duyệt và đang bật nhận đơn. Hai người cùng nhận một đơn thì chỉ người đầu tiên thành công, người sau nhận lỗi `409 DELIVERY_NOT_AVAILABLE`.
- Nếu shipper hoàn tất mà chưa gửi vị trí lần nào, backend tự ghi thêm bước `DELIVERING`.
- Khi đơn bị hủy hoặc từ chối, voucher được hoàn lại cho khách và các giao dịch chưa thanh toán bị hủy.

### Giỏ hàng

Giỏ hàng chỉ chứa món của một nhà hàng. Thêm món từ nhà hàng khác sẽ nhận lỗi `409 CART_RESTAURANT_CONFLICT`; gửi lại với `replaceCart: true` để thay giỏ hàng cũ.

### Thanh toán

- Hỗ trợ `COD`, `VNPAY`, `MOMO`.
- `status` và `paymentStatus` độc lập: nhà hàng có thể xác nhận đơn khi thanh toán online còn chờ kết quả, nhưng chỉ bắt đầu chuẩn bị món khi đã nhận được tiền.
- Đơn online chỉ được ghi nhận đã trả tiền qua webhook có chữ ký hợp lệ và đúng số tiền, không dựa vào thông báo từ ứng dụng. Đơn COD được ghi nhận khi shipper giao thành công.

### Thông báo tức thời

App mở WebSocket `ws://<máy chủ>:8080/api/v1/ws` rồi trao đổi tin nhắn JSON:

| Chiều | Tin nhắn | Ý nghĩa |
|---|---|---|
| App gửi | `{"type":"AUTH","token":"<accessToken>"}` | Phải gửi đầu tiên, máy chủ trả `READY`. Token hết hạn thì máy chủ đóng kết nối với mã `4001` |
| App gửi | `{"type":"FOLLOW","orderId":"..."}` | Theo dõi một đơn mà mình được phép xem (`UNFOLLOW` để dừng) |
| Máy chủ gửi | `LOCATION`, `ORDER_STATUS` | Vị trí shipper và trạng thái của đơn đang theo dõi |
| Máy chủ gửi | `DELIVERY_AVAILABLE`, `DELIVERY_GONE` | Có đơn mới, đơn đã có người nhận; chỉ gửi cho shipper đang bật nhận đơn |
| Máy chủ gửi | `DELIVERY_CHANGED` | Đơn mà shipper đang giữ đã sẵn sàng hoặc bị hủy |

Phía app dùng `RealtimeClient` trong `foodhub_mobile/lib/core/network/`, đã có sẵn tự kết nối lại.

### Nhà hàng

Mỗi tài khoản quản lý một nhà hàng. Nhà hàng mới phải được quản trị viên duyệt trước khi hiển thị công khai và nhận đơn.

## Hướng dẫn cài đặt và chạy

### Bước 1. Cài các phần mềm cần thiết

| Phần mềm | Phiên bản | Dùng để | Tải về |
|---|---|---|---|
| Git | bất kỳ | Tải mã nguồn | [git-scm.com](https://git-scm.com/downloads) |
| JDK | 21 trở lên | Chạy backend | [adoptium.net](https://adoptium.net/) |
| Docker Desktop | bản mới, có Docker Compose | Chạy PostgreSQL, Redis và test backend | [docker.com](https://www.docker.com/products/docker-desktop/) |
| Flutter SDK | bản có Dart 3.14 trở lên | Chạy ứng dụng mobile | [docs.flutter.dev](https://docs.flutter.dev/get-started/install) |
| Android Studio | bản mới | Máy ảo Android; không cần nếu chạy trên Chrome | [developer.android.com](https://developer.android.com/studio) |

Nếu chỉ chạy backend, bạn chỉ cần Git, JDK và Docker. **Không cần** cài Maven, PostgreSQL hay Redis: Maven Wrapper có sẵn trong dự án, PostgreSQL và Redis chạy trong Docker.

Trên Windows có thể cài nhanh bằng PowerShell:

```powershell
winget install --id Git.Git -e
winget install --id EclipseAdoptium.Temurin.21.JDK -e
winget install --id Docker.DockerDesktop -e
winget install --id Google.AndroidStudio -e
```

Flutter SDK cài theo hướng dẫn tại trang chủ. Sau khi cài xong, khởi động lại máy nếu được yêu cầu, mở Docker Desktop và chờ đến khi Docker chạy, rồi kiểm tra trong cửa sổ terminal mới:

```bash
git --version
java -version
docker compose version
flutter doctor
```

### Bước 2. Tải mã nguồn

```bash
git clone -b Backend https://github.com/HALO1006/FoodHub.git
cd FoodHub
```

Code hiện nằm trên nhánh `Backend`. Sau khi nhánh này được gộp vào `main` thì bỏ `-b Backend`.

### Bước 3. Khởi động PostgreSQL và Redis

Tại thư mục gốc `FoodHub`:

```bash
docker compose up -d
docker compose ps
```

| Dịch vụ | Địa chỉ | Thông tin đăng nhập |
|---|---|---|
| PostgreSQL | `localhost:5432` | database `foodhub`, user `foodhub`, mật khẩu `foodhub123` |
| Redis | `localhost:6379` | không có |

Cột `PORTS` của `foodhub-postgres` phải có `0.0.0.0:5432->5432/tcp`. Nếu không có, xem [Xử lý sự cố](#xử-lý-sự-cố).

### Bước 4. Chạy backend

Dấu nhắc bắt đầu bằng `PS` là PowerShell, kết thúc bằng `$` là Bash. Hai loại dùng cú pháp khác nhau, hãy chọn đúng khối lệnh.

**Lần đầu**, tạo luôn tài khoản quản trị (thay email và mật khẩu bằng của bạn):

Windows (PowerShell):

```powershell
cd foodhub-backend
$env:ADMIN_EMAIL = 'admin@example.com'
$env:ADMIN_PASSWORD = 'mat-khau-cua-ban'
.\mvnw.cmd spring-boot:run
```

Git Bash, Linux, macOS:

```bash
cd foodhub-backend
export ADMIN_EMAIL='admin@example.com'
export ADMIN_PASSWORD='mat-khau-cua-ban'
./mvnw spring-boot:run
```

**Các lần sau** chỉ cần vào `foodhub-backend` và chạy `.\mvnw.cmd spring-boot:run` (PowerShell) hoặc `./mvnw spring-boot:run` (Bash).

Lần chạy đầu cần Internet để tải thư viện. Backend sẵn sàng khi terminal hiện `Started FoodhubBackendApplication`. Flyway tự tạo các bảng; tài khoản quản trị được tạo từ `ADMIN_EMAIL` và `ADMIN_PASSWORD` nếu email đó chưa tồn tại; đổi `ADMIN_PASSWORD` về sau không đổi mật khẩu của tài khoản đã có. Giữ terminal này mở, đóng lại là backend dừng.

### Bước 5. Kiểm tra backend

1. Mở Swagger UI: <http://localhost:8080/swagger-ui/index.html>
2. Gọi `POST /api/v1/auth/login` với email và mật khẩu quản trị ở bước 4.
3. Sao chép `accessToken`, bấm **Authorize**, dán token rồi gọi các API cần đăng nhập.

Token hết hạn sau 15 phút; khi gặp lỗi 401 hãy đăng nhập lại. Tài khoản quản trị không tự đăng ký được, còn khách hàng, nhà hàng và shipper đăng ký qua `POST /api/v1/auth/register` với `role` là `CUSTOMER`, `RESTAURANT` hoặc `SHIPPER`. Tài khoản shipper phải được admin duyệt: xem danh sách bằng `GET /api/v1/admin/users?status=INACTIVE`, duyệt bằng `PATCH /api/v1/admin/users/{id}/status` với `{"status":"ACTIVE"}`. Muốn nhận đơn còn phải có hồ sơ Shipper: khách gửi hồ sơ trong app (tab **Tài khoản > Đăng ký làm Shipper**), admin duyệt trong app ở mục **Shipper > Hồ sơ chờ duyệt**.

### Thêm dữ liệu mẫu (không bắt buộc)

Chạy backend bình thường **không** thêm dữ liệu gì ngoài tài khoản quản trị. Muốn có sẵn danh mục, nhà hàng, món và đơn hàng để thử, điền `SEED_PASSWORD` (tối thiểu 8 ký tự) vào `foodhub-backend/.env` rồi gõ:

```powershell
cd foodhub-backend
.\seed
```

Bash: `./mvnw spring-boot:run -Dspring-boot.run.arguments=--seed-demo-data`

Lệnh chạy xong tự thoát, gõ được cả khi backend đang mở. Chạy lại chỉ thêm phần còn thiếu và bù cho đủ 3 đơn đang chờ shipper, không sửa hay xóa dữ liệu có sẵn. Các tài khoản dùng chung mật khẩu `SEED_PASSWORD`:

| Email | Vai trò |
|---|---|
| `khach@foodhub.test` | Khách hàng, có 3 địa chỉ và lịch sử đơn |
| `nhahang@foodhub.test`, `nhahang2@foodhub.test`... `nhahang6@foodhub.test` | Chủ của 6 nhà hàng |
| `shipper@foodhub.test`, `shipper2@foodhub.test` | Shipper đã duyệt |
| `choduyet@foodhub.test` | Khách có hồ sơ Shipper đang chờ duyệt |
| `quanmoi@foodhub.test` | Chủ nhà hàng đang chờ duyệt |

Ngoài ra có 2 mã giảm giá (`CHAOBAN` còn hạn, `HETHAN` đã hết hạn) và 1 đơn cần hoàn tiền để thử phần quản trị.

### Bước 6. Chạy ứng dụng mobile

Giữ backend đang chạy, mở terminal mới tại thư mục gốc:

```bash
cd foodhub_mobile
flutter pub get
flutter run -d chrome
```

Để chạy trên Android, mở máy ảo trong Android Studio hoặc cắm điện thoại đã bật USB debugging, rồi dùng `flutter run`.

Ứng dụng mở vào trang chào mừng. Bấm **Tạo tài khoản mới** để đăng ký, rồi đăng nhập bằng email hoặc số điện thoại. Sau khi đăng nhập, app mở giao diện theo vai trò của tài khoản (khách hàng, nhà hàng, shipper hoặc quản trị); lần sau mở app không phải đăng nhập lại.

Để thử **quên mật khẩu** khi chưa cấu hình email, chạy backend với `EXPOSE_RESET_TOKEN=true`: màn nhập mã sẽ hiện mã thử nghiệm kèm nút **Điền mã**. Nút **Tiếp tục với Google** cần cấu hình thêm, xem mục bên dưới.

Ứng dụng mặc định gọi `http://localhost:8080/api/v1` (máy ảo Android: `http://10.0.2.2:8080/api/v1`). Với điện thoại thật cùng Wi-Fi, truyền địa chỉ IP của máy tính:

```bash
flutter run --dart-define=API_BASE_URL=http://<IP-may-tinh>:8080/api/v1
```

### File cấu hình `.env`

Thay vì đặt biến môi trường mỗi lần mở terminal, ghi chúng vào file `.env`:

- **Backend:** `foodhub-backend/.env`. Backend tự đọc file này khi chạy `.\mvnw.cmd spring-boot:run` từ thư mục `foodhub-backend`. Biến đặt trong terminal vẫn được ưu tiên hơn file.
- **Mobile:** `foodhub_mobile/.env`, đọc khi chạy `flutter run --dart-define-from-file=.env`. Điền `GOOGLE_MAPS_API_KEY` để màn bản đồ của Shipper trên Android dùng Google Maps; thiếu khóa thì app vẽ bản đồ minh họa.

Chưa có file thì chép từ mẫu: `Copy-Item .env.example .env` (chạy trong từng thư mục). Mỗi dòng có dạng `KEY=giá trị`, không dùng dấu nháy. Hai file `.env` đã nằm trong `.gitignore` nên không bị đẩy lên Git; chỉ `.env.example` được commit.

### Cấu hình đăng nhập Google

Project dùng chung khóa ký debug `foodhub_mobile/android/app/debug.keystore` (đã commit), nên mọi máy build ra app có cùng SHA-1. **Máy mới chỉ cần `foodhub-backend/.env`**, không phải lấy hay đăng ký SHA-1. Client ID của app đã có giá trị mặc định trong `foodhub_mobile/lib/core/config/app_config.dart` nên chạy `flutter run` là đủ; `foodhub_mobile/.env` chỉ cần khi muốn dùng giá trị khác. Nếu điện thoại hoặc máy ảo đang có bản FoodHub ký bằng khóa khác thì gỡ app đó trước khi cài. Không dùng khóa này để phát hành app.

Đăng nhập Google chạy trên Android và iOS. Bước 1 và 2 chỉ làm một lần cho cả nhóm trên [Google Cloud Console](https://console.cloud.google.com/apis/credentials):

1. Tạo project (hoặc dùng project có sẵn), vào **APIs & Services > OAuth consent screen** và điền thông tin ứng dụng.
2. Vào **Credentials > Create credentials > OAuth client ID**, tạo 2 client:
   - Loại **Web application**: đây là `GOOGLE_SERVER_CLIENT_ID`. Không cần điền redirect URI.
   - Loại **Android**: package name `com.example.foodhub_mobile`, kèm SHA-1 của khóa debug dùng chung: `53:79:0E:80:0D:30:BE:C2:33:7C:5E:D6:A7:2F:15:78:B2:2C:6B:AD`.
   - Nếu chạy iOS, tạo thêm client loại **iOS** với bundle ID của app, rồi làm theo [hướng dẫn tích hợp iOS](https://pub.dev/packages/google_sign_in_ios#ios-integration) (thêm `GIDClientID` và URL scheme vào `ios/Runner/Info.plist`).
3. Điền Web client ID vào `foodhub-backend/.env`: `GOOGLE_CLIENT_IDS=<Web client ID>` (nhiều ID thì cách nhau bằng dấu phẩy). Backend xác minh chữ ký, người phát hành, client ID và hạn của token.
4. Điền cùng Web client ID vào `foodhub_mobile/.env`: `GOOGLE_SERVER_CLIENT_ID=<Web client ID>` (iOS thêm `GOOGLE_IOS_CLIENT_ID`), rồi chạy app:

```bash
cd foodhub_mobile
flutter run --dart-define-from-file=.env
```

Trong VS Code, chọn cấu hình chạy **FoodHub mobile (.env)** rồi bấm F5 cũng được.

Thiếu `GOOGLE_CLIENT_IDS` thì backend trả `GOOGLE_LOGIN_DISABLED`; thiếu `GOOGLE_SERVER_CLIENT_ID` thì app báo chưa cấu hình. Lỗi "cấu hình chưa đúng" trên Android thường do SHA-1 hoặc package name chưa khớp với client Android.

### Cấu hình đăng nhập GitHub

Đăng nhập GitHub mở trình duyệt nên không cần SHA-1. Bước 1 và 2 chỉ làm một lần cho cả nhóm; máy mới chỉ cần `foodhub-backend/.env`.

1. Vào [GitHub Developer settings > OAuth Apps](https://github.com/settings/developers), chọn **New OAuth App**. **Homepage URL** điền địa chỉ repo, **Authorization callback URL** điền đúng `foodhub://oauth/github`.
2. Chép **Client ID**, rồi bấm **Generate a new client secret** và chép secret.
3. Điền vào `foodhub-backend/.env`: `GITHUB_CLIENT_ID=<Client ID>` và `GITHUB_CLIENT_SECRET=<Client secret>`.
4. Nếu tạo OAuth App mới, đổi Client ID mặc định trong `app_config.dart` hoặc điền `GITHUB_CLIENT_ID=<Client ID>` vào `foodhub_mobile/.env`. **Không** đưa client secret vào app.
5. Khởi động lại backend và chạy lại app.

App nhận mã từ GitHub, backend đổi mã đó (kèm PKCE và client secret) lấy thông tin tài khoản. Token của GitHub chỉ dùng một lần để đọc hồ sơ, không được lưu.

### Cấu hình gửi email (mã đặt lại mật khẩu)

Điền các biến SMTP vào `foodhub-backend/.env`. Ví dụ với Gmail (cần bật xác minh 2 bước và tạo [App Password](https://myaccount.google.com/apppasswords)):

```properties
MAIL_HOST=smtp.gmail.com
MAIL_PORT=587
MAIL_USERNAME=tai-khoan@gmail.com
MAIL_PASSWORD=app-password-16-ky-tu
MAIL_FROM=FoodHub <tai-khoan@gmail.com>
```

Không đặt `MAIL_HOST` thì backend không gửi email, chỉ ghi cảnh báo vào log.

### Dừng chương trình

Nhấn `Ctrl + C` ở terminal đang chạy backend hoặc mobile, rồi tại thư mục gốc:

```bash
docker compose stop
```

Dữ liệu vẫn được giữ lại. Không dùng `docker compose down -v`, trừ khi muốn **xóa toàn bộ dữ liệu**.

### Chạy backend bằng Docker (tùy chọn)

Cách này thay cho bước 3 và 4, không cần cài JDK. `JWT_SECRET` bắt buộc dài ít nhất 32 ký tự, nếu không backend sẽ không khởi động. Tại thư mục gốc:

Windows (PowerShell):

```powershell
$env:JWT_SECRET = 'chuoi-bi-mat-toi-thieu-32-ky-tu-cua-ban'
$env:ADMIN_EMAIL = 'admin@example.com'
$env:ADMIN_PASSWORD = 'mat-khau-cua-ban'
docker compose --profile app up -d --build
```

Git Bash, Linux, macOS:

```bash
export JWT_SECRET=chuoi-bi-mat-toi-thieu-32-ky-tu-cua-ban
export ADMIN_EMAIL=admin@example.com ADMIN_PASSWORD=mat-khau-cua-ban
docker compose --profile app up -d --build
```

Dừng bằng `docker compose --profile app down`.

### Chạy kiểm thử

```bash
# Backend, cần Docker đang chạy; test dùng PostgreSQL tạm, không đụng tới database dev
# Windows PowerShell: .\mvnw.cmd test
cd foodhub-backend
./mvnw test
```

```bash
# Mobile, chạy từ thư mục gốc
cd foodhub_mobile
flutter analyze
flutter test
```

### Biến môi trường

| Biến | Mặc định | Mô tả |
|---|---|---|
| `DB_URL` | `jdbc:postgresql://localhost:5432/foodhub` | Địa chỉ PostgreSQL |
| `DB_USERNAME`, `DB_PASSWORD` | `foodhub`, `foodhub123` | Tài khoản PostgreSQL |
| `REDIS_HOST`, `REDIS_PORT` | `localhost`, `6379` | Địa chỉ Redis |
| `CACHE_TYPE` | `redis` | Đặt `none` để tắt cache |
| `JWT_SECRET` | **bắt buộc** | Khóa ký JWT, tối thiểu 32 byte; thiếu thì backend không khởi động. Tạo bằng `openssl rand -base64 48` |
| `JWT_ACCESS_EXPIRATION_MS` | `900000` (15 phút) | Thời hạn access token |
| `JWT_REFRESH_EXPIRATION_MS` | `604800000` (7 ngày) | Thời hạn refresh token |
| `ADMIN_EMAIL`, `ADMIN_PASSWORD` | trống | Tài khoản quản trị đầu tiên |
| `EXPOSE_RESET_TOKEN` | `false` | Trả mã đặt lại mật khẩu trong response (`devCode`), chỉ dùng khi dev |
| `GOOGLE_CLIENT_IDS` | trống | OAuth client ID (loại Web) được chấp nhận khi đăng nhập Google; trống thì tắt |
| `GITHUB_CLIENT_ID`, `GITHUB_CLIENT_SECRET` | trống | OAuth App của GitHub; thiếu một trong hai thì tắt đăng nhập GitHub |
| `MAIL_HOST`, `MAIL_PORT` | trống, `587` | Máy chủ SMTP gửi mã đặt lại mật khẩu; trống thì không gửi |
| `MAIL_USERNAME`, `MAIL_PASSWORD` | trống | Tài khoản SMTP |
| `MAIL_FROM` | `FoodHub <no-reply@foodhub.local>` | Người gửi email |
| `VNPAY_TMN_CODE` | trống | Mã website VNPAY; để trống thì không tạo link thanh toán |
| `VNPAY_PAY_URL` | URL sandbox | Cổng thanh toán VNPAY |
| `VNPAY_RETURN_URL` | `http://localhost:8080/payment-return` | Trang quay về sau khi thanh toán |
| `VNPAY_WEBHOOK_SECRET` | khóa dùng cho dev | Khóa bí mật VNPAY, dùng để ký link và xác minh IPN |
| `MOMO_ACCESS_KEY` | trống | Access key MoMo |
| `MOMO_WEBHOOK_SECRET` | khóa dùng cho dev | Khóa bí mật MoMo, dùng để xác minh IPN |

Phí giao hàng được cấu hình trong `application.yaml` (`app.delivery`): 15.000đ cho 3 km đầu, 5.000đ cho mỗi km tiếp theo, tối đa 30 km.

> **Trước khi triển khai:** bắt buộc đặt `JWT_SECRET`, `VNPAY_WEBHOOK_SECRET`, `MOMO_WEBHOOK_SECRET` và mật khẩu cơ sở dữ liệu. Giá trị mặc định là công khai, người khác có thể dùng để giả mạo đăng nhập hoặc kết quả thanh toán. Giữ `EXPOSE_RESET_TOKEN=false`.

### Xử lý sự cố

`BUILD FAILURE ... exit code: 1` chỉ cho biết chương trình đã dừng. Nguyên nhân thật nằm phía trên, ở khối `APPLICATION FAILED TO START` hoặc dòng `Caused by:` cuối cùng.

| Hiện tượng | Cách xử lý |
|---|---|
| `bash: :ADMIN_EMAIL: command not found`, `.mvnw.cmd: command not found` | Đang gõ lệnh PowerShell trong Bash; dùng khối lệnh Bash, hoặc mở terminal PowerShell |
| `java` không được nhận diện, hoặc báo thiếu `JAVA_HOME` | Mở terminal mới; nếu vẫn lỗi, đặt `JAVA_HOME` trỏ tới thư mục cài JDK |
| Lỗi kết nối Docker | Mở Docker Desktop và chờ Docker chạy xong |
| `port is already allocated` (5432) | Dự án khác đang dùng cổng này. Tìm bằng `docker ps`, dừng bằng `docker stop <tên-container>`, rồi tạo lại container như dòng dưới |
| `foodhub-postgres` đang chạy nhưng không có `0.0.0.0:5432->5432/tcp` | Giải phóng cổng 5432, rồi chạy `docker compose up -d --force-recreate postgres`; dữ liệu không mất |
| `Connection to localhost:5432 refused` | Làm lại bước 3 và kiểm tra cột `PORTS` |
| `password authentication failed for user "foodhub"`, `database "foodhub" does not exist` | Đang kết nối nhầm PostgreSQL khác trên cổng 5432; dừng chương trình đó |
| `Port 8080 was already in use` | Backend cũ còn chạy: tắt theo hướng dẫn bên dưới |
| `Existing directory ... is not owned by ...` trên Windows | Đổi thư mục session theo hướng dẫn bên dưới |
| `JWT_SECRET must be at least 32 bytes long` | Thêm `JWT_SECRET=<chuỗi>` vào `foodhub-backend/.env`; tạo chuỗi bằng `openssl rand -base64 48` |
| `already exists, skipping` trong log Flyway | Bình thường, không phải lỗi |
| App báo "Không kết nối được máy chủ" | Kiểm tra backend đang chạy; với điện thoại thật, dùng IP máy tính, cùng Wi-Fi và cho phép cổng 8080 qua tường lửa |
| Flutter báo phiên bản Dart không phù hợp | Chạy `flutter upgrade` |

Tắt chương trình đang giữ cổng 8080 trên Windows. Lấy PID ở cuối dòng, kiểm tra đúng là `java.exe` rồi mới tắt:

```powershell
netstat -ano | findstr :8080
tasklist /FI "PID eq <PID>"
taskkill /F /PID <PID>
```

Trong Git Bash, viết các tham số với hai dấu gạch: `tasklist //FI "PID eq <PID>"`, `taskkill //F //PID <PID>`.

Đổi thư mục session, rồi chạy lại backend trong cùng terminal:

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\foodhub-session"
$env:SERVER_SERVLET_SESSION_STOREDIR = "$env:USERPROFILE\foodhub-session"
```

```bash
mkdir -p "$HOME/foodhub-session"
export SERVER_SERVLET_SESSION_STOREDIR="$(cygpath -m "$HOME/foodhub-session")"
```
