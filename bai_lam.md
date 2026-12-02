# Bài làm DevOps – ShopLite

Họ tên:
Mã sinh viên:
Lớp:
Repository:

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [ ] 4.1.1 Git  - [ ] 4.1.2 Nginx  - [ ] 4.1.3 PostgreSQL
- [ ] 4.2.1 Dockerfile  - [ ] 4.2.2 docker-compose  - [ ] 4.2.3 CI

Các mục 4.1 và 4.2 trong lần làm việc này có AI hỗ trợ và được ghi nhận ở Pha 2.

## Pha 2 (được dùng AI)

### Báo cáo sự cố hệ thống junior/

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Kiểm chứng bằng lệnh nào |
|---|---|---|---|---|
| 1 | Compose không tìm thấy thư mục build của API. | `./app` được phân giải từ `junior/`. | Dùng `../app`. | `docker compose -f junior/docker-compose.yml up -d --build --wait` |
| 2 | API không phân giải được tên `postgres`, theo cấu hình mạng. | API chỉ ở mạng `backend` và PostgreSQL chỉ ở mạng `data`. | Cho API tham gia cả hai mạng. | `docker compose -f junior/docker-compose.yml exec api wget -qO- http://127.0.0.1:8080/actuator/health` |
| 3 | Kết nối JDBC trỏ tới cổng sai. | API dùng `5433`, PostgreSQL lắng nghe trên `5432`. | Đổi `DB_PORT` thành `5432`. | `curl -fsS http://localhost:8090/actuator/health` |
| 4 | Gateway chuyển cổng máy tới cổng container sai. | Compose dùng `8090:8080`, Nginx lắng nghe trên `80`. | Ánh xạ `8090:80`. Cấu hình Nginx dùng DNS của Docker để phân giải lại API khi container được tạo lại. | `curl -fsS http://localhost:8090/api/products` |
| 5 | Có thể khởi động API quá sớm khi volume PostgreSQL còn trống. | `depends_on` dạng danh sách chỉ đảm bảo thứ tự khởi động. | Kiểm tra bằng truy vấn SQL qua TCP và chờ PostgreSQL `healthy`. Gateway cũng chờ HTTP healthcheck của API. | `docker compose -f junior/docker-compose.yml ps` và `docker inspect --format '{{.RestartCount}}' "$(docker compose -f junior/docker-compose.yml ps -q api)"` |
| 6 | Thiếu mật khẩu có thể dẫn đến lỗi lúc khởi tạo PostgreSQL. | Nội suy `DB_PASSWORD` cho phép giá trị rỗng. | Bắt buộc khai báo `DB_PASSWORD` trong môi trường Compose, với mẫu trong `junior/.env.example`. | Sau khi sao chép mẫu, chạy `docker compose -f junior/docker-compose.yml config --quiet`. |

### Pipeline phát hành (release.yml): lỗi đã sửa

| Hiện tượng dự kiến khi đọc workflow | Nguyên nhân | Cách sửa | Kiểm chứng |
|---|---|---|---|
| Job không tìm được runner phù hợp. | Nhãn `ubuntu-lastest` sai chính tả. | Dùng `ubuntu-latest`. | `gh run list --workflow release.yml` |
| Bước test không tìm thấy Gradle Wrapper. | Wrapper nằm trong thư mục `app`. | Đặt thư mục làm việc của bước Test là `app`. | Xem bước Test bằng `gh run view --log`. |
| Build không tìm được Dockerfile. | Đường dẫn trong workflow trỏ vào gốc repo. | Dùng context `./app` và file `./app/Dockerfile`. | Xem bước Build and push bằng `gh run view --log`. |
| GHCR có thể từ chối ghi package hoặc tên image. | Workflow thiếu quyền ghi package tường minh và chưa chuẩn hóa chủ sở hữu. | Cấp `packages: write`, dùng `GITHUB_TOKEN` và đổi tên chủ sở hữu thành chữ thường. | `docker pull ghcr.io/mtrangcp/shoplite-api:deploy-1` |

Test phải thành công trước khi đẩy image. Workflow phát hành cả tag triển khai và `latest`, đồng thời truyền tên tag vào `APP_VERSION` để kiểm tra qua `/api/version`.

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Đọc đề 03 và hoàn thành các mục còn dang dở. | Gợi ý merge giữ hai dòng changelog, revert commit tắt test, bỏ theo dõi cấu hình rồi gắn tag. AI thực hiện các thay đổi Git. | Giữ lịch sử làm bài có AI hỗ trợ. Các ô Pha 1 để trống. |
| 2 | Hoàn thành phần chạy container, đóng gói và CI. | AI viết script chạy lại được, Dockerfile nhiều giai đoạn, Compose nhận biến từ `.env` và CI có cache, test, artifact. | Chọn UID 1001 trong ảnh chạy và dùng volume có tên để giữ dữ liệu PostgreSQL. |
| 3 | Sửa Junior, phát hành và xem xét cách xử lý Yarn. | AI sửa đường dẫn, mạng, cổng, healthcheck và workflow GHCR. | Giữ các bản sửa Junior. Bỏ phương án sửa `.devcontainer` vì Docker Linux tại máy đã chạy được và đề quy định giữ cấu hình này. |
