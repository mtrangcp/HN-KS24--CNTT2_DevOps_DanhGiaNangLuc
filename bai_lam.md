# Bài làm DevOps – ShopLite

Họ tên:
Mã sinh viên:
Lớp:
Repository: https://github.com/mtrangcp/HN-KS24--CNTT2_DevOps_DanhGiaNangLuc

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
| `deploy-1` báo HTTP 403 khi Buildx lấy token. `deploy-2` báo `error from registry: denied` khi chạy `docker push`. | Cả hai lượt đã qua test, build và đăng nhập. GHCR từ chối quyền ghi image trong bước push. | Thử Docker CLI và bổ sung secret tùy chọn `GHCR_TOKEN` để chủ repo có thể dùng PAT classic có quyền `write:packages`. Workflow dùng `GITHUB_TOKEN` nếu chưa cấu hình secret. | `gh run view 46793623406 --log-failed` và `gh run view 46793967552 --log-failed` |

Test phải thành công trước khi đẩy image. Workflow phát hành cả tag triển khai và `latest`, đồng thời truyền tên tag vào `APP_VERSION` để kiểm tra qua `/api/version`.

Các lượt `deploy-3` và `deploy-4` vẫn gặp lỗi khi đẩy bằng Docker CLI dù GitHub xác nhận PAT thuộc tài khoản `mtrangcp` và có quyền `write:packages`. Lượt `deploy-5` đã tạo package và đẩy được tag triển khai bằng Skopeo. Bước gắn `latest` sau đó bị từ chối vì đọc image từ package riêng tư mà thiếu thông tin đăng nhập nguồn. Workflow được sửa để đẩy cả hai tag từ image vừa build. Kiểm tra qua `gh run view 46796648790 --log`.

[Lượt phát hành deploy-6](https://github.com/mtrangcp/HN-KS24--CNTT2_DevOps_DanhGiaNangLuc/actions/runs/46796923848) đã chạy xanh và đẩy hai tag `deploy-6` và `latest` lên `ghcr.io/mtrangcp/shoplite-api`.

### Kết quả kiểm chứng

- Hai script Intern đều chạy thành công hai lần liên tiếp. Nginx trả nội dung ShopLite ở cổng 8083 và mount ở chế độ chỉ đọc. PostgreSQL truy vấn được bằng cơ sở dữ liệu và user `baocao`.
- Gradle chạy 3 test thành công. CI trên commit `a804d08` tạo artifact `shoplite-build`.
- Dockerfile nhiều giai đoạn build thành công trên GitHub Actions và Docker Desktop. Docker báo kích thước image khoảng 118 MB qua `docker image inspect`. Container chạy với UID 1001, health `UP` với H2 và `/api/version` trả `deploy-4` khi build với giá trị này.
- Compose ở thư mục gốc được kiểm chứng bằng image runtime với tên cơ sở dữ liệu, user, mật khẩu và cổng khác giá trị mẫu. Health báo PostgreSQL `UP`, tạo sản phẩm trả 201 và sản phẩm vẫn còn sau `docker compose down` rồi `up`.
- Junior khởi động từ volume mới bằng image kiểm chứng. PostgreSQL và API đều `healthy`. Qua cổng 8090, `/api/products` trả 200 và health báo cả ứng dụng lẫn PostgreSQL `UP`. API có 0 lần khởi động lại và giới hạn 512 MiB.

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Đọc đề 03 và hoàn thành các mục còn dang dở. | Gợi ý merge giữ hai dòng changelog, revert commit tắt test, bỏ theo dõi cấu hình rồi gắn tag. AI thực hiện các thay đổi Git. | Giữ lịch sử làm bài có AI hỗ trợ. Các ô Pha 1 để trống. |
| 2 | Hoàn thành phần chạy container, đóng gói và CI. | AI viết script chạy lại được, Dockerfile nhiều giai đoạn, Compose nhận biến từ `.env` và CI có cache, test, artifact. | Chọn UID 1001 trong ảnh chạy và dùng volume có tên để giữ dữ liệu PostgreSQL. |
| 3 | Sửa Junior, phát hành và xem xét cách xử lý Yarn. | AI sửa đường dẫn, mạng, cổng, healthcheck và workflow GHCR. | Giữ các bản sửa Junior. Bỏ phương án sửa `.devcontainer` vì Docker Linux tại máy đã chạy được và đề quy định giữ cấu hình này. |
| 4 | Kiểm chứng bài trên Windows và GitHub Actions. | AI sửa cách truyền đường dẫn volume trong Git Bash, kiểm tra CI và thử lại bước push GHCR bằng Docker CLI. | Giữ cách truyền đường dẫn đã được kiểm chứng. Ghi lại hai lượt release bị từ chối thay vì đánh dấu phát hành thành công. |
| 5 | Chạy lại pipeline sau khi cấu hình secret. | AI xác minh tài khoản và scope trong Actions, thử Skopeo và sửa nguồn của bước gắn `latest`. | Giữ Skopeo vì đã đẩy được cả hai tag trong lượt `deploy-6`. |
