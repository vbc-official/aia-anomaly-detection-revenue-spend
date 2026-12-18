#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="469"
SKILL_SLUG="aia-anomaly-detection-revenue-spend"
REPO_URL="https://github.com/vbc-official/aia-anomaly-detection-revenue-spend.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Chuỗi dữ liệu lịch sử theo giờ/ngày" "Dữ liệu ít nhất 30-90 ngày về doanh thu, số đơn, tỷ lệ chuyển đổi, chi phí Ads và tỷ lệ hủy/hoàn."
  printf '  - %s: %s\n' "Lịch sự kiện đặc biệt (Calendar Flags)" "Các ngày Mega Sale (11.11, 12.12, Lương về, Tết) để mô hình không coi ngày tăng trưởng dự kiến là lỗi."
  printf '  - %s: %s\n' "Các dấu hiệu gian lận đã từng gặp" "Ví dụ: > 5 đơn cùng SĐT/địa chỉ trong 1 giờ, đơn COD giá trị cao bất thường từ tài khoản mới."
  printf '  - %s: %s\n' "Kênh nhận cảnh báo khẩn cấp" "Slack/Telegram/SMS cho bộ phận Performance Marketing, Vận hành và Tài chính."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Script tính Baseline theo cùng khung giờ/ngày trong tuần bằng Robust Z-score (MAD)."
  printf '%s\n' "2. [ ] Bộ luật Velocity Check và Zero-Conversion Check phát hiện gian lận/lỗi thanh toán."
  printf '%s\n' "3. [ ] Cơ chế Minimum Volume Gate và Cooldown chống spam cảnh báo."
  printf '%s\n' "4. [ ] Mẫu tin nhắn Alert kèm Top 3 nguyên nhân đóng góp (Root-cause breakdown)."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --playbook)
    printf 'Workflow Playbook for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. Xây dựng đường cơ sở (Baseline) có xét tính chu kỳ ngày/giờ"
  printf '   - %s\n' "So sánh chỉ số hiện tại với cùng khung giờ của cùng ngày trong tuần (ví dụ 14h Thứ Ba tuần này vs trung vị 4 Thứ Ba gần nhất) thay vì so với trung bình cả tuần."
  printf '   - %s\n' "Gắn cờ loại trừ các ngày Mega Sale khỏi tập tính Baseline bình thường để không làm méo ngưỡng cảnh báo."
  printf '%s\n' "2. Áp dụng thuật toán thống kê bền vững (Robust Z-score / MAD)"
  printf '   - %s\n' "Tính Median và MAD (Median Absolute Deviation) thay vì Mean/StdDev để tránh các ngày đột biến cũ làm sai lệch ngưỡng."
  printf '   - %s\n' "Đặt ngưỡng cảnh báo đa tầng: Cảnh báo Vàng khi lệch > 2.5 MAD, Cảnh báo Đỏ khi lệch > 3.5 MAD liên tiếp 2 chu kỳ."
  printf '%s\n' "3. Thiết lập bộ luật phát hiện gian lận đơn hàng và lỗi thanh toán"
  printf '   - %s\n' "Velocity Check: phát hiện cùng 1 IP, thiết bị, SĐT hoặc địa chỉ đặt > N đơn sử dụng mã khuyến mãi trong 1 giờ."
  printf '   - %s\n' "Zero-Conversion Check: cảnh báo ngay nếu có lưu lượng truy cập (Traffic/Spend) bình thường nhưng số đơn hàng bằng 0 liên tục trong 2 giờ."
  printf '%s\n' "4. Khử nhiễu cảnh báo (Alert Deduplication & Cooldown)"
  printf '   - %s\n' "Thiết lập thời gian nghỉ (Cooldown 60-120 phút) cho cùng một loại cảnh báo đang xử lý để tránh spam tin nhắn liên tục."
  printf '   - %s\n' "Yêu cầu mẫu số tối thiểu (Minimum Volume Gate, ví dụ chỉ tính tỷ lệ hủy khi có >= 10 đơn) để tránh báo động giả lúc sáng sớm ít đơn."
  printf '%s\n' "5. Gửi cảnh báo kèm nguyên nhân gợi ý và tự động tạm khóa nếu cần"
  printf '   - %s\n' "Gửi alert ghi rõ: Chỉ số nào bất thường, Giá trị thực tế vs Kỳ vọng, Mức độ lệch (%) và Top 3 chiến dịch/SKU đóng góp vào sự bất thường đó."
  printf '   - %s\n' "Với các ca gian lận đơn hàng rõ ràng, tự động đưa đơn vào trạng thái 'Chờ xác minh' (Hold) trước khi đẩy xuống kho đóng gói."
    printf '\nRules & Guardrails:\n'
  printf '  * %s\n' "Robust Z-score = 0.6745 * (X_current - Median(X_baseline)) / MAD; Bất thường khi |Robust Z-score| > 3.5."
  printf '  * %s\n' "Minimum Volume Gate: Không kích hoạt cảnh báo tỷ lệ (%) nếu tổng số lượt/đơn trong cửa sổ kiểm tra < 10 (trừ lỗi hệ thống 0 đơn khi traffic cao)."
  printf '  * %s\n' "Quy tắc phân tách ngày lễ/Mega Sale: So sánh Mega Sale năm nay với ngày Mega Sale gần nhất, không so với ngày thường."
    ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
