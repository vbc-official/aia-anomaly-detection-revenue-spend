#!/usr/bin/env node
"use strict";

const fs = require("fs");
const path = require("path");

const SKILL_SPEC = {
  "id": "469",
  "slug": "aia-anomaly-detection-revenue-spend",
  "title": "Phát hiện bất thường doanh thu, chi phí quảng cáo và gian lận đơn hàng",
  "description": "Thiết kế hệ thống giám sát tự động phát hiện sớm các điểm bất thường về doanh thu sụt giảm đột ngột, chi phí quảng cáo tăng vọt bất thường (Ad Spend Spike) hoặc dấu hiệu gian lận đơn hàng/hoàn tiền bằng phương pháp thống kê kết hợp quy tắc nghiệp vụ.",
  "category": "AI Agent, Tự động hóa & BI Dữ liệu",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Chuỗi dữ liệu lịch sử theo giờ/ngày",
      "detail": "Dữ liệu ít nhất 30-90 ngày về doanh thu, số đơn, tỷ lệ chuyển đổi, chi phí Ads và tỷ lệ hủy/hoàn."
    },
    {
      "field": "Lịch sự kiện đặc biệt (Calendar Flags)",
      "detail": "Các ngày Mega Sale (11.11, 12.12, Lương về, Tết) để mô hình không coi ngày tăng trưởng dự kiến là lỗi."
    },
    {
      "field": "Các dấu hiệu gian lận đã từng gặp",
      "detail": "Ví dụ: > 5 đơn cùng SĐT/địa chỉ trong 1 giờ, đơn COD giá trị cao bất thường từ tài khoản mới."
    },
    {
      "field": "Kênh nhận cảnh báo khẩn cấp",
      "detail": "Slack/Telegram/SMS cho bộ phận Performance Marketing, Vận hành và Tài chính."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Xây dựng đường cơ sở (Baseline) có xét tính chu kỳ ngày/giờ",
      "actions": [
        "So sánh chỉ số hiện tại với cùng khung giờ của cùng ngày trong tuần (ví dụ 14h Thứ Ba tuần này vs trung vị 4 Thứ Ba gần nhất) thay vì so với trung bình cả tuần.",
        "Gắn cờ loại trừ các ngày Mega Sale khỏi tập tính Baseline bình thường để không làm méo ngưỡng cảnh báo."
      ]
    },
    {
      "stepTitle": "Áp dụng thuật toán thống kê bền vững (Robust Z-score / MAD)",
      "actions": [
        "Tính Median và MAD (Median Absolute Deviation) thay vì Mean/StdDev để tránh các ngày đột biến cũ làm sai lệch ngưỡng.",
        "Đặt ngưỡng cảnh báo đa tầng: Cảnh báo Vàng khi lệch > 2.5 MAD, Cảnh báo Đỏ khi lệch > 3.5 MAD liên tiếp 2 chu kỳ."
      ]
    },
    {
      "stepTitle": "Thiết lập bộ luật phát hiện gian lận đơn hàng và lỗi thanh toán",
      "actions": [
        "Velocity Check: phát hiện cùng 1 IP, thiết bị, SĐT hoặc địa chỉ đặt > N đơn sử dụng mã khuyến mãi trong 1 giờ.",
        "Zero-Conversion Check: cảnh báo ngay nếu có lưu lượng truy cập (Traffic/Spend) bình thường nhưng số đơn hàng bằng 0 liên tục trong 2 giờ."
      ]
    },
    {
      "stepTitle": "Khử nhiễu cảnh báo (Alert Deduplication & Cooldown)",
      "actions": [
        "Thiết lập thời gian nghỉ (Cooldown 60-120 phút) cho cùng một loại cảnh báo đang xử lý để tránh spam tin nhắn liên tục.",
        "Yêu cầu mẫu số tối thiểu (Minimum Volume Gate, ví dụ chỉ tính tỷ lệ hủy khi có >= 10 đơn) để tránh báo động giả lúc sáng sớm ít đơn."
      ]
    },
    {
      "stepTitle": "Gửi cảnh báo kèm nguyên nhân gợi ý và tự động tạm khóa nếu cần",
      "actions": [
        "Gửi alert ghi rõ: Chỉ số nào bất thường, Giá trị thực tế vs Kỳ vọng, Mức độ lệch (%) và Top 3 chiến dịch/SKU đóng góp vào sự bất thường đó.",
        "Với các ca gian lận đơn hàng rõ ràng, tự động đưa đơn vào trạng thái 'Chờ xác minh' (Hold) trước khi đẩy xuống kho đóng gói."
      ]
    }
  ],
  "rules": [
    "Robust Z-score = 0.6745 * (X_current - Median(X_baseline)) / MAD; Bất thường khi |Robust Z-score| > 3.5.",
    "Minimum Volume Gate: Không kích hoạt cảnh báo tỷ lệ (%) nếu tổng số lượt/đơn trong cửa sổ kiểm tra < 10 (trừ lỗi hệ thống 0 đơn khi traffic cao).",
    "Quy tắc phân tách ngày lễ/Mega Sale: So sánh Mega Sale năm nay với ngày Mega Sale gần nhất, không so với ngày thường."
  ],
  "pitfalls": [
    "Dùng ngưỡng cố định (Static Threshold) như 'chi phí > 10 triệu/ngày là báo' khiến hệ thống báo sai liên tục khi công ty tăng trưởng quy mô.",
    "Báo động giả lúc 1-3 giờ sáng vì tỷ lệ chuyển đổi dao động mạnh khi chỉ có vài lượt truy cập.",
    "Không tách biệt cảnh báo lỗi kỹ thuật (cổng thanh toán chết) với biến động kinh doanh thông thường."
  ],
  "checklist": [
    "Script tính Baseline theo cùng khung giờ/ngày trong tuần bằng Robust Z-score (MAD).",
    "Bộ luật Velocity Check và Zero-Conversion Check phát hiện gian lận/lỗi thanh toán.",
    "Cơ chế Minimum Volume Gate và Cooldown chống spam cảnh báo.",
    "Mẫu tin nhắn Alert kèm Top 3 nguyên nhân đóng góp (Root-cause breakdown)."
  ]
};

function buildTemplate() {
  const tpl = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    tpl[item.field] = "";
  }
  return tpl;
}

function validateInput(payload) {
  const present = [];
  const missing = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const val = payload[item.field];
    if (val === undefined || val === null || String(val).trim() === "") missing.push(item.field);
    else present.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const score = total > 0 ? Math.round((present.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missing.length === 0, readinessPercent: score, presentFields: present, missingFields: missing };
}

function main() {
  const args = process.argv.slice(2);
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const target = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(target, JSON.stringify(buildTemplate(), null, 2) + "\n", "utf8");
    console.log("Created template:", target);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const result = validateInput(JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")));
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  if (args.includes("--checklist")) {
    SKILL_SPEC.checklist.forEach((item, i) => console.log(`${i + 1}. [ ] ${item}`));
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    requiredFields: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (require.main === module) {
  main();
}

module.exports = { SKILL_SPEC, buildTemplate, validateInput };
