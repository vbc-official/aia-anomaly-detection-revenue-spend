#!/usr/bin/env python3
"""Python runner and input validator for aia-anomaly-detection-revenue-spend."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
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
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
