# CUKTECH 10 ULTRA — App UI (mẫu 2)

App điều khiển củ sạc CUKTECH 10 ULTRA (120W GaN) dựng bằng HTML/CSS/JS thuần (không thư viện) kèm một máy chủ Node nhỏ để đăng nhập Xiaomi.

## Tính năng

- Tổng công suất, vòng tải thực (màu chạy quanh vòng theo mức tải), thanh tiến trình, hiệu suất và nhiệt độ mô phỏng.
- 4 cổng sạc C1/C2/C3/A1 mỗi cổng một màu viền: bật/tắt, hiển thị W, V/A, giao thức và thiết bị; tự nhận diện giao thức theo bảng hồ sơ củ sạc × thiết bị cắm thử.
- Dải **Màn hình TFT củ sạc**: cột tải từng cổng; khi kết nối thật sẽ hiện giao thức + công suất thoả thuận của củ sạc.
- Chế độ **Tự động / Hiệu năng / Qua đêm**:
  - Hiệu năng có công tắc BOOST (khi kết nối thật sẽ đặt MAX PORT, tắt thì về AI AUTO).
  - Qua đêm chia giai đoạn Sạc → Ổn định → Nhỏ giọt → Ngắt theo giờ thức dậy, tự tắt cổng khi tới giờ, có nút Bắt đầu lại; khi kết nối thật sẽ gửi hẹn tắt (PIID 9–12), chế độ sạc và sạc nhỏ giọt cổng A xuống củ sạc.
- Hẹn giờ bật/tắt từng cổng (lưu qua bộ nhớ trình duyệt, áp dụng bù các mốc bị lỡ khi mở lại).
- Kết nối **Bluetooth thật (Web Bluetooth)** tới củ sạc qua dịch vụ MiOT FE95, xem `HUONG_DAN_KET_NOI_BLUETOOTH.md`. Chưa kết nối (hoặc trình duyệt không hỗ trợ, ví dụ Safari trên iPhone) thì app chạy mô phỏng.
- **Đăng nhập Xiaomi bằng mã QR** để tự lấy mã token của củ sạc: `server.js` đứng ra gọi API Xiaomi (trình duyệt không gọi chéo được), `app.js` chỉ gọi các đường `/api/xiaomi/*`.
- **Lịch sử công suất**: mỗi giây đồng hồ app ghi lại tổng công suất (1 mẫu = 1 phút mô phỏng, giữ 360 mẫu), nút **60 giây / Lịch sử** trên biểu đồ màn Hiệu năng chuyển qua xem lại lịch sử đã lưu.
- **Thông báo**: bật trong bảng Cài đặt củ sạc — hiện toast và gửi Notification trình duyệt khi tới hẹn tắt/bật cổng, khi Qua đêm chuyển giai đoạn hoặc tự ngắt, khi xác thực MiOT xong.
- **Chọn nhanh chế độ sạc** (AI AUTO / APPLE FOCUS / MAX PORT / BALANCED) ngay trong tab Hiệu năng.
- **Xuất log chẩn đoán**: nút "Tải log chẩn đoán (.txt)" trong bảng Kết nối Bluetooth — gồm thông tin thiết bị, cài đặt, số đo, hẹn tắt và nhật ký sự kiện.
- **Cài đặt củ sạc** (nút bánh răng cạnh dòng trạng thái BLE): 4 chế độ sạc (AI AUTO / APPLE FOCUS / MAX PORT / BALANCED), tự tắt màn hình (1/5/10/30 phút / luôn bật), tắt khi rảnh, khóa xoay màn hình, sạc nhỏ giọt cổng A — ghi thẳng xuống củ sạc (PIID 5, 6, 0x13, 0x14, 0x0F) khi đã xác thực MiOT, chưa kết nối thì đổi trên giao diện mô phỏng.
- Hẹn giờ tắt cổng ở bảng chi tiết cổng khi đang kết nối thật cũng gửi hẹn xuống củ sạc (PIID 9–12) và hiện "Hẹn tắt trên củ sạc: … phút".
- Icon củ sạc: `favicon.png`, `apple-touch-icon.png`, `.freemilk/icon.png`.

## Chạy

- Trong FreeMilk: bấm **Run** để dựng máy chủ và mở preview (lần đầu mất khoảng 30 giây), **Publish** để đưa lên link công khai.
- Ngoài máy: `node server.js` rồi mở `http://localhost:8080`.

Web Bluetooth chỉ chạy trên Chrome/Edge (Android và máy tính); trên iPhone phải dùng app iOS `Cukteck-10Ultra`.
