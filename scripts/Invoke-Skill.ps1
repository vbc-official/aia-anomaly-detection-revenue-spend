<#
.SYNOPSIS
PowerShell runner for standalone skill repository aia-anomaly-detection-revenue-spend.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/aia-anomaly-detection-revenue-spend'
)

$ErrorActionPreference = 'Stop'
$SkillId = '469'
$SkillSlug = 'aia-anomaly-detection-revenue-spend'
$RepoUrl = 'https://github.com/vbc-official/aia-anomaly-detection-revenue-spend.git'

$RequiredInputs = @(
    @{ Field = 'Chuỗi dữ liệu lịch sử theo giờ/ngày'; Detail = 'Dữ liệu ít nhất 30-90 ngày về doanh thu, số đơn, tỷ lệ chuyển đổi, chi phí Ads và tỷ lệ hủy/hoàn.' },
    @{ Field = 'Lịch sự kiện đặc biệt (Calendar Flags)'; Detail = 'Các ngày Mega Sale (11.11, 12.12, Lương về, Tết) để mô hình không coi ngày tăng trưởng dự kiến là lỗi.' },
    @{ Field = 'Các dấu hiệu gian lận đã từng gặp'; Detail = 'Ví dụ: > 5 đơn cùng SĐT/địa chỉ trong 1 giờ, đơn COD giá trị cao bất thường từ tài khoản mới.' },
    @{ Field = 'Kênh nhận cảnh báo khẩn cấp'; Detail = 'Slack/Telegram/SMS cho bộ phận Performance Marketing, Vận hành và Tài chính.' }
)
$Checklist = @(
    'Script tính Baseline theo cùng khung giờ/ngày trong tuần bằng Robust Z-score (MAD).',
    'Bộ luật Velocity Check và Zero-Conversion Check phát hiện gian lận/lỗi thanh toán.',
    'Cơ chế Minimum Volume Gate và Cooldown chống spam cảnh báo.',
    'Mẫu tin nhắn Alert kèm Top 3 nguyên nhân đóng góp (Root-cause breakdown).'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Phát hiện bất thường doanh thu, chi phí quảng cáo và gian lận đơn hàng'
            Category = 'AI Agent, Tự động hóa & BI Dữ liệu'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
