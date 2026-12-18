# Phát hiện bất thường doanh thu, chi phí quảng cáo và gian lận đơn hàng

> **Nhóm chuyên môn:** AI Agent, Tự động hóa & BI Dữ liệu | **Kho độc lập:** `vbc-official/aia-anomaly-detection-revenue-spend` | **Giấy phép:** MIT

Thiết kế hệ thống giám sát tự động phát hiện sớm các điểm bất thường về doanh thu sụt giảm đột ngột, chi phí quảng cáo tăng vọt bất thường (Ad Spend Spike) hoặc dấu hiệu gian lận đơn hàng/hoàn tiền bằng phương pháp thống kê kết hợp quy tắc nghiệp vụ.

---

## 1. Chức năng cốt lõi của Skill

Skill này giúp AI Agent và người dùng thực hiện trọn vẹn nghiệp vụ **Phát hiện bất thường doanh thu, chi phí quảng cáo và gian lận đơn hàng** theo quy trình chuẩn hóa:
1. **Kiểm tra & thu thập đủ đầu vào bắt buộc:** Tự động rà soát 4 trường dữ liệu đầu vào trước khi xử lý.
2. **Thực thi theo quy trình 5 bước chuẩn:** Dẫn dắt từng bước từ phân tích điều kiện, áp dụng căn cứ pháp lý đến hoàn thiện hồ sơ/kết quả đầu ra.
3. **Kiểm soát rủi ro & nghiệm thu:** Áp dụng các quy tắc kiểm soát bắt buộc, cảnh báo lỗi thường gặp và xuất checklist nghiệm thu 4 điểm.

## 2. Khi nào kích hoạt & Câu lệnh gọi mẫu

- Chiến dịch quảng cáo bị cấu hình nhầm ngân sách (gõ thừa một số 0) hoặc bị cắn tiền bất thường lúc nửa đêm nhưng đến sáng hôm sau mới phát hiện.
- Website/App bất ngờ gặp lỗi cổng thanh toán khiến doanh thu tụt về 0 trong vài giờ mà không ai hay biết.
- Xuất hiện tình trạng đặt đơn ảo (bom hàng), lạm dụng mã giảm giá hàng loạt từ cùng một nhóm thiết bị/SĐT hoặc nhân viên tạo đơn hoàn tiền bất thường.

**Ví dụ câu lệnh gọi AI Agent (Prompt mẫu):**
- *"Áp dụng skill `aia-anomaly-detection-revenue-spend` để thực hiện: Phát hiện bất thường doanh thu, chi phí quảng cáo và gian lận đơn hàng."*
- *"Kiểm tra dữ liệu đầu vào và lập checklist nghiệm thu cho nghiệp vụ Phát hiện bất thường doanh thu, chi phí quảng cáo và gian lận đơn hàng."*
- *"Hướng dẫn chi tiết từng bước và cảnh báo lỗi thường gặp khi làm Phát hiện bất thường doanh thu, chi phí quảng cáo và gian lận đơn hàng."*

## 3. Căn cứ pháp lý & Chuẩn nghiệp vụ

- Phương pháp phát hiện bất thường chuỗi thời gian có tính mùa vụ (Seasonal Z-score / Robust MAD - Median Absolute Deviation / IQR) để tránh báo động giả vào cuối tuần hoặc ngày sale đôi.
- Nguyên tắc kiểm soát rủi ro tài chính và phòng chống gian lận (Fraud Rules): phát hiện theo vận tốc giao dịch (Velocity Check) và liên kết thực thể.
- Quy trình phản ứng sự cố (Alert-to-Action): mỗi cảnh báo phải kèm mức độ nghiêm trọng và hành động khuyến nghị cụ thể.

## 4. Dữ liệu đầu vào cần chuẩn bị

| Trường dữ liệu | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Chuỗi dữ liệu lịch sử theo giờ/ngày** | Dữ liệu ít nhất 30-90 ngày về doanh thu, số đơn, tỷ lệ chuyển đổi, chi phí Ads và tỷ lệ hủy/hoàn. |
| **Lịch sự kiện đặc biệt (Calendar Flags)** | Các ngày Mega Sale (11.11, 12.12, Lương về, Tết) để mô hình không coi ngày tăng trưởng dự kiến là lỗi. |
| **Các dấu hiệu gian lận đã từng gặp** | Ví dụ: > 5 đơn cùng SĐT/địa chỉ trong 1 giờ, đơn COD giá trị cao bất thường từ tài khoản mới. |
| **Kênh nhận cảnh báo khẩn cấp** | Slack/Telegram/SMS cho bộ phận Performance Marketing, Vận hành và Tài chính. |

**Mẫu JSON đầu vào (`input.json`):**
```json
{
  "Chuỗi dữ liệu lịch sử theo giờ/ngày": "<Dữ liệu ít nhất 30-90 ngày về doanh thu, số đơn,>",
  "Lịch sự kiện đặc biệt (Calendar Flags)": "<Các ngày Mega Sale (11.11, 12.12, Lương về, Tết)>",
  "Các dấu hiệu gian lận đã từng gặp": "<Ví dụ: > 5 đơn cùng SĐT/địa chỉ trong 1 giờ, đơn>",
  "Kênh nhận cảnh báo khẩn cấp": "<Slack/Telegram/SMS cho bộ phận Performance Marke>"
}
```

## 5. Quy trình thực hiện chi tiết từng bước

### Bước 1: Xây dựng đường cơ sở (Baseline) có xét tính chu kỳ ngày/giờ
  - So sánh chỉ số hiện tại với cùng khung giờ của cùng ngày trong tuần (ví dụ 14h Thứ Ba tuần này vs trung vị 4 Thứ Ba gần nhất) thay vì so với trung bình cả tuần.
  - Gắn cờ loại trừ các ngày Mega Sale khỏi tập tính Baseline bình thường để không làm méo ngưỡng cảnh báo.

### Bước 2: Áp dụng thuật toán thống kê bền vững (Robust Z-score / MAD)
  - Tính Median và MAD (Median Absolute Deviation) thay vì Mean/StdDev để tránh các ngày đột biến cũ làm sai lệch ngưỡng.
  - Đặt ngưỡng cảnh báo đa tầng: Cảnh báo Vàng khi lệch > 2.5 MAD, Cảnh báo Đỏ khi lệch > 3.5 MAD liên tiếp 2 chu kỳ.

### Bước 3: Thiết lập bộ luật phát hiện gian lận đơn hàng và lỗi thanh toán
  - Velocity Check: phát hiện cùng 1 IP, thiết bị, SĐT hoặc địa chỉ đặt > N đơn sử dụng mã khuyến mãi trong 1 giờ.
  - Zero-Conversion Check: cảnh báo ngay nếu có lưu lượng truy cập (Traffic/Spend) bình thường nhưng số đơn hàng bằng 0 liên tục trong 2 giờ.

### Bước 4: Khử nhiễu cảnh báo (Alert Deduplication & Cooldown)
  - Thiết lập thời gian nghỉ (Cooldown 60-120 phút) cho cùng một loại cảnh báo đang xử lý để tránh spam tin nhắn liên tục.
  - Yêu cầu mẫu số tối thiểu (Minimum Volume Gate, ví dụ chỉ tính tỷ lệ hủy khi có >= 10 đơn) để tránh báo động giả lúc sáng sớm ít đơn.

### Bước 5: Gửi cảnh báo kèm nguyên nhân gợi ý và tự động tạm khóa nếu cần
  - Gửi alert ghi rõ: Chỉ số nào bất thường, Giá trị thực tế vs Kỳ vọng, Mức độ lệch (%) và Top 3 chiến dịch/SKU đóng góp vào sự bất thường đó.
  - Với các ca gian lận đơn hàng rõ ràng, tự động đưa đơn vào trạng thái 'Chờ xác minh' (Hold) trước khi đẩy xuống kho đóng gói.

## 6. Công thức, Định mức & Quy tắc kiểm soát

- Robust Z-score = 0.6745 * (X_current - Median(X_baseline)) / MAD; Bất thường khi |Robust Z-score| > 3.5.
- Minimum Volume Gate: Không kích hoạt cảnh báo tỷ lệ (%) nếu tổng số lượt/đơn trong cửa sổ kiểm tra < 10 (trừ lỗi hệ thống 0 đơn khi traffic cao).
- Quy tắc phân tách ngày lễ/Mega Sale: So sánh Mega Sale năm nay với ngày Mega Sale gần nhất, không so với ngày thường.

## 7. Lỗi thường gặp & Checklist nghiệm thu

### Lỗi thực tế cần tránh
- [!] Dùng ngưỡng cố định (Static Threshold) như 'chi phí > 10 triệu/ngày là báo' khiến hệ thống báo sai liên tục khi công ty tăng trưởng quy mô.
- [!] Báo động giả lúc 1-3 giờ sáng vì tỷ lệ chuyển đổi dao động mạnh khi chỉ có vài lượt truy cập.
- [!] Không tách biệt cảnh báo lỗi kỹ thuật (cổng thanh toán chết) với biến động kinh doanh thông thường.

### Checklist đầu ra bắt buộc
- [ ] Script tính Baseline theo cùng khung giờ/ngày trong tuần bằng Robust Z-score (MAD).
- [ ] Bộ luật Velocity Check và Zero-Conversion Check phát hiện gian lận/lỗi thanh toán.
- [ ] Cơ chế Minimum Volume Gate và Cooldown chống spam cảnh báo.
- [ ] Mẫu tin nhắn Alert kèm Top 3 nguyên nhân đóng góp (Root-cause breakdown).

## 8. Hướng dẫn Cài đặt & Cấu trúc Kho

### Cài đặt trực tiếp vào dự án / công cụ AI
```bash
git clone https://github.com/vbc-official/aia-anomaly-detection-revenue-spend.git
```

- **Antigravity Plugin:** chép thư mục này vào `%USERPROFILE%\.gemini\config\plugins\aia-anomaly-detection-revenue-spend` (Windows) hoặc `~/.gemini/config/plugins/aia-anomaly-detection-revenue-spend` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** chép `skills/aia-anomaly-detection-revenue-spend/` vào `.agents/skills/aia-anomaly-detection-revenue-spend` hoặc `.claude/skills/aia-anomaly-detection-revenue-spend`.

### Cấu trúc tệp trong Repository
```text
aia-anomaly-detection-revenue-spend/
├── SKILL.md                              # Hướng dẫn chuẩn cho AI Agent (YAML + 6 mục)
├── skills/aia-anomaly-detection-revenue-spend/SKILL.md         # Bản tương thích Plugin/Agents
├── plugin.json                           # Metadata Antigravity Plugin
├── README.md                             # Tài liệu hướng dẫn đầy đủ
└── assets/icon.svg
```

## Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
