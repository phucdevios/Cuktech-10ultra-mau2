# Cách ghép Bluetooth với củ sạc CUKTECH 10 Ultra (app iOS)

Hướng dẫn theo đúng các nút đang có trong app iOS (`Sources/BLEManager.swift`, `Sources/DashboardView.swift`).

## Trên app web (bản mau2, dùng Web Bluetooth)

Phần này đã được cài trong `bluetooth.js` của app web: dịch vụ FE95, chào `a4` ở `0010`, trao đổi khoá ở `0019`, đăng nhập bằng token 12 byte và khung MiOT mã hoá AES-128-CCM trên `001A`/`001B` — cùng luồng với app iOS.

1. Mở app bằng **Chrome hoặc Edge trên Android / máy tính** (Safari và trình duyệt trong app trên iPhone chưa hỗ trợ Web Bluetooth; app vẫn chạy ở chế độ mô phỏng).
2. Bấm dòng trạng thái **"Chưa kết nối BLE • 220V AC"** ngay dưới tiêu đề để mở bảng **Kết nối Bluetooth**.
3. **Mã token MiOT** 24 ký tự hex là **không bắt buộc** với người tự ghép BLE, nhưng muốn đọc số đo trực tiếp và điều khiển cổng thì cần token. Bấm **"Đăng nhập Xiaomi để tự lấy mã token"** → app hiện mã QR (quét bằng Mi Home trên máy khác cùng tài khoản Xiaomi, hoặc bấm "Mở trang đăng nhập Xiaomi") → app tự tìm củ sạc CUKTECH trong tài khoản, lấy token và điền sẵn vào ô. Ai đã có token thì dán thẳng vào ô. Token chỉ lưu trong bộ nhớ trình duyệt trên máy này. Phần đăng nhập và lấy thiết bị do `server.js` của app làm (gọi thẳng API Xiaomi, vì trình duyệt không gọi chéo được) — vì vậy app chạy dạng máy chủ có `Dockerfile`, bấm Run/Publish trước khi dùng.
4. Bấm **QUÉT THIẾT BỊ CUKTECH** → chọn củ sạc trong hộp thoại của trình duyệt. Không thấy thì bấm **"Không thấy củ sạc? Chọn thiết bị khác"** để hiện mọi thiết bị BLE quanh máy. Hộp thoại của trình duyệt hiện đúng tên quảng bá của thiết bị (có thể là tên ngẫu nhiên kiểu MiBeacon); app nhận diện củ sạc qua tên chứa `cuktech`/`njcuk`/`ad1204`, qua product ID `0x660E` trong gói quảng bá FE95, hoặc qua việc thiết bị có đủ kênh MiOT 0010/0019/001A/001B, rồi luôn hiện tên **CUKTECH 10 Ultra** (tên quảng bá gốc xem ở dòng "Tên quảng bá" trong bảng Kết nối).
5. Khi xác thực xong, số đo trên app chuyển sang **trực tiếp từ củ sạc** (W, V, A, giao thức, bật/tắt cổng), bảng Kết nối hiện **"Trực tiếp từ củ sạc"**; dải **Màn hình TFT củ sạc** cũng chuyển sang trực tiếp: cột từng cổng theo công suất thật và dòng tiêu đề hiện giao thức kèm công suất đã thoả thuận (theo PIID 17/18). Bấm **NGẮT KẾT NỐI** để quay lại chế độ mô phỏng.
6. Hẹn giờ bật/tắt từng cổng vẫn do app giữ; khi đang kết nối thật, tới giờ app gửi lệnh SET PIID 16 xuống củ sạc và đọc lại để xác minh.
7. Chế độ **Qua đêm** khi đang kết nối thật sẽ điều khiển củ sạc theo từng giai đoạn:
   - Gửi hẹn tắt (PIID 9–12, số phút còn lại tới giờ thức dậy) mỗi khi bạn chỉnh giờ thức dậy hoặc bật lại một cổng, để củ sạc tự tắt đúng giờ kể cả khi app đóng.
   - Giai đoạn **Sạc** đặt chế độ sạc **AI AUTO** (PIID 5 = 1); **Ổn định** và **Nhỏ giọt** chuyển sang **BALANCED** (PIID 5 = 4) để chia đều và hạ dòng; **Nhỏ giọt** bật thêm **sạc nhỏ giọt cổng A** (PIID 0x0F = 1). Rời màn Qua đêm thì app trả lại AI AUTO và tắt nhỏ giọt cổng A. Mọi lệnh ghi đều đọc lại để xác minh.
   - Bảng Qua đêm hiện "Củ sạc: chế độ … · nhỏ giọt A … · hẹn tắt C1 …p" để biết máy đã nhận thiết lập. Phần tính công suất theo giai đoạn khi chưa nối BLE vẫn là mô phỏng.
8. Màn **Hiệu năng**: công tắc **BOOST** khi đang kết nối thật sẽ đặt chế độ sạc **MAX PORT** (PIID 5 = 3, dồn công suất cho một cổng); tắt BOOST thì trả về **AI AUTO** (1). Dòng trạng thái cạnh tiêu đề "Phân bổ theo cổng" hiện chế độ thật mà củ sạc đang chạy.
9. Nhiệt độ và biểu đồ đường cong là phần mô phỏng — củ sạc không báo nhiệt độ qua kênh này nên ô nhiệt độ được ẩn (hiện "—") khi đang hiển thị số đo trực tiếp.

## Chuẩn bị

- Bật Bluetooth trên iPhone và cấp quyền Bluetooth cho app.
- Cắm điện củ sạc CUKTECH 10 Ultra.
- Tắt hẳn ứng dụng **Mi Home** trên mọi máy đang mở — củ sạc chỉ nhận một kết nối Bluetooth tại một thời điểm.

## Các bước ghép nối

1. Mở app, bấm nút **☰** góc trên trái (hoặc bấm ô "Chưa kết nối" góc trên phải) để mở bảng **Kết nối Bluetooth**.
2. Nhập **mã token MiOT** (24 ký tự hex) nếu ô "Nhập mã token MiOT" đang hiện:
   - dán token rồi lưu, hoặc
   - bấm **"Đăng nhập Xiaomi bằng mã QR để tự lấy mã token"** → quét mã QR bằng Mi Home (hoặc bấm "Mở trang đăng nhập Xiaomi (ngay trên máy này)") → app tự lấy token 24 ký tự của củ sạc, lưu vào Keychain và tự xác thực.
   - Token chỉ lưu trong Keychain trên iPhone, không gửi đi đâu.
3. Bấm **QUÉT THIẾT BỊ CUKTECH** → chờ trong danh sách thiết bị → chọn **CUKTECH 10 Ultra** (app nhận diện qua dữ liệu MiBeacon product ID `0x660E` hoặc tên chứa `cuktech`/`njcuk`/`ad1204` và xếp lên đầu danh sách).
4. App kết nối, đọc dịch vụ BLE **FE95** rồi xác thực MiOT bằng token. Khi xong, dòng trạng thái hiện **"Đã xác thực CUKTECH · Đang đọc dữ liệu"** và ô góc trên phải chuyển thành **Đã kết nối**.
5. Từ lần sau app **tự kết nối lại** khi mở (đã lưu thiết bị đã ghép).
6. Trong bảng Kết nối Bluetooth có nút **KẾT NỐI LẠI** (ghép lại thiết bị đã lưu) và **NGẮT KẾT NỐI** khi cần.

## Khi không thấy củ sạc trong danh sách

- Tắt hẳn Mi Home, sau đó bấm QUÉT lại.
- Đưa củ sạc lại gần iPhone; củ sạc phải đang cắm điện.
- Nếu danh sách toàn tên lạ kiểu `afạehs004dknf -41dm`: đó là tên quảng bá ngẫu nhiên kiểu MiBeacon — dùng bản app mới đã sửa để củ sạc luôn hiện tên **CUKTECH 10 Ultra** ở đầu danh sách.
- Chưa có token thì app báo "Dữ liệu công suất và điều khiển nâng cao cần xác thực MiOT bằng token thiết bị hợp lệ" — vẫn kết nối BLE được nhưng chưa đọc được số đo và chưa điều khiển được.

## Chi tiết kỹ thuật (tham khảo khi cần dựng lại luồng này)

- Dịch vụ BLE: `FE95` (Xiaomi MiOT). Đặc trưng: `001C` (device info), `0010` (auth control), `0019` (auth data), `001A` (command send), `001B` (command receive), `0004` (firmware).
- Bắt tay: gửi `a4` ở `0010` → trao đổi khoá → đăng nhập bằng token 12 byte (HKDF-SHA256 + HMAC) → dữ liệu MiOT mã hoá AES-128-CCM (tag 4 byte).
- Thuộc tính MiOT dùng SIID 2: PIID 1–4 là C1/C2/C3/A; PIID 16 là bitmask bật/tắt cổng (bit0=C1, bit1=C2, bit2=C3, bit3=A); PIID 9–12 là hẹn giờ tắt (phút) của 4 cổng; PIID 17/18 là chuẩn sạc và công suất thoả thuận.
- Đọc/ghi thuộc tính phải đọc lại để xác minh (lệnh SET chỉ được coi là thành công khi đọc lại đúng giá trị).
