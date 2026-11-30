# FoodHub

Hệ thống đặt đồ ăn gồm **Backend (Spring Boot)**, **Mobile App (Flutter)** và **Docker Compose** cho cơ sở dữ liệu & cache chạy cục bộ.

## Cấu trúc dự án

```text
FoodHub/
├── docker-compose.yml        # PostgreSQL 16 & Redis 7
├── foodhub-backend/          # Backend API (Java / Spring Boot)
└── foodhub_mobile/           # Ứng dụng di động (Flutter)
```

## Công nghệ sử dụng

- **Backend** ([`foodhub-backend`](foodhub-backend/pom.xml)):
  - Java 21, Spring Boot 4.2.0
  - Spring Web MVC, Spring Data JPA, Spring Security, Bean Validation
  - PostgreSQL Driver, Lombok, Spring Boot DevTools
- **Mobile** ([`foodhub_mobile`](foodhub_mobile/pubspec.yaml)):
  - Flutter (Dart SDK `^3.14.0`), `material_ui`, `cupertino_icons`
- **Hạ tầng cục bộ** ([`docker-compose.yml`](docker-compose.yml)):
  - PostgreSQL 16 (`localhost:5432`)
  - Redis 7 (`localhost:6379`)

## Yêu cầu môi trường

- Docker & Docker Compose
- JDK 21+ (Maven Wrapper đi kèm sẵn trong `foodhub-backend`)
- Flutter SDK (hỗ trợ Dart `^3.14.0`)

## Hướng dẫn chạy cục bộ

### 1. Khởi động PostgreSQL và Redis

Tại thư mục gốc `FoodHub/`:

```bash
docker compose up -d
```

Thông số mặc định trong `docker-compose.yml`:
- **PostgreSQL**: host `localhost`, port `5432`, database `foodhub`, user `foodhub`, password `foodhub123`
- **Redis**: host `localhost`, port `6379`

### 2. Chạy Backend (`foodhub-backend`)

```bash
cd foodhub-backend
```

- Trên **Windows (PowerShell)**:
  ```powershell
  .\mvnw.cmd spring-boot:run
  ```
- Trên **Git Bash / Linux / macOS**:
  ```bash
  ./mvnw spring-boot:run
  ```

Chạy test backend:

```powershell
.\mvnw.cmd test
```

Backend mặc định chạy tại `http://localhost:8080`.

> **Lưu ý**: Dự án có sẵn `TimeZoneInitializer` tự động chuẩn hóa múi giờ `Asia/Saigon` (mặc định trên một số JVM Windows) sang `Asia/Ho_Chi_Minh` để tương thích với PostgreSQL 16.

### 3. Chạy Mobile App (`foodhub_mobile`)

```bash
cd foodhub_mobile
flutter pub get
flutter run
```

Kiểm tra lint và test:

```bash
flutter analyze
flutter test
```
