# CUKTECH 10 ULTRA — App UI (mẫu 2)

Giao diện mô phỏng app điều khiển củ sạc CUKTECH 10 ULTRA (120W GaN), dựng bằng HTML/CSS/JS thuần, không phụ thuộc thư viện.

## Tính năng

- Tổng công suất, vòng tải thực, thanh tiến trình và chỉ số hiệu suất tự tính từ các cổng đang bật.
- 4 cổng sạc C1/C2/C3/A1: bật/tắt bằng công tắc, hiển thị W, V/A, giao thức và thiết bị.
- Chỉ báo 4 cột trên dải TFT cập nhật theo tải từng cổng.
- Ba chế độ sạc: Tự động, Hiệu năng, Qua đêm (thay đổi công suất mô phỏng).
- Chạm vào ô cổng để mở bảng chi tiết.
- Kết nối Bluetooth thật (Web Bluetooth) tới củ sạc qua dịch vụ MiOT FE95: xem `HUONG_DAN_KET_NOI_BLUETOOTH.md`. Khi chưa kết nối (hoặc trình duyệt không hỗ trợ) app chạy ở chế độ mô phỏng.
- Đăng nhập tài khoản Xiaomi bằng mã QR để app tự lấy mã token của củ sạc (do `server.js` đứng ra gọi API Xiaomi).

## Chạy

Mở `index.html` trong trình duyệt, hoặc bấm Run trong FreeMilk để xem bản preview.
