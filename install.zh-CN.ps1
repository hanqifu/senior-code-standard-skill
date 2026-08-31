# install-template.ps1 —— 跨平台技能安装脚本（Windows）
# 本文件是模板。生成技能包时，模板中的 senior-code-standard-skill 会被替换为
# 实际技能名，生成的 install.ps1 随每个技能包一同发布。
# 
#
# 支持 PowerShell 5.1+ 与 PowerShell Core 7+。
# 退出码：
#   0 —— 成功
#   1 —— 校验失败（SKILL.md 缺失或格式不对）
#   2 —— 未探测到平台
#   3 —— 权限不足

param(
    [string]$Platform = "",
    [switch]$Project,
    [string]$Path = "",
    [switch]$All,
    [switch]$DryRun,
    [switch]$Help
)

$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------------------
# 常量
# ---------------------------------------------------------------------------
$SkillName = "senior-code-standard-skill"
$Version = "1.0.0"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$HomeDir = $env:USERPROFILE

# ---------------------------------------------------------------------------
# 日志辅助函数
# ---------------------------------------------------------------------------
function Write-Info    { param($msg) Write-Host "[INFO]  $msg" -ForegroundColor Blue }
function Write-Ok      { param($msg) Write-Host "[OK]    $msg" -ForegroundColor Green }
function Write-Warn    { param($msg) Write-Host "[WARN]  $msg" -ForegroundColor Yellow }
function Write-Err     { param($msg) Write-Host "[ERROR] $msg" -ForegroundColor Red }

# ---------------------------------------------------------------------------
# 帮助
# ---------------------------------------------------------------------------
if ($Help) {
    Write-Host @"
install.ps1 —— 安装 $SkillName 技能（v$Version）

用法
    .\install.ps1 [选项]

选项
    -Platform <name>   显式指定平台，可选：
                       claude-code, copilot, cursor, windsurf,
                       cline, codex, gemini, kiro, trae, goose,
                       opencode, roo-code, kilo-code, factory,
                       junie, antigravity, universal
    -Project           安装到项目级（当前目录）
    -Path <path>       自定义安装路径（优先于自动探测）
    -All               一次安装到所有已探测的工具路径
    -DryRun            试运行：只展示将发生什么，不做更改
    -Help              显示本帮助

示例
    .\install.ps1                          # 自动探测平台，用户级
    .\install.ps1 -Project                 # 自动探测平台，项目级
    .\install.ps1 -Platform cursor         # 指定 Cursor，用户级
    .\install.ps1 -Path ~\my-skills\       # 自定义目标路径
    .\install.ps1 -All                     # 安装到所有已探测工具
    .\install.ps1 -DryRun                  # 预览，不实际安装
"@
    exit 0
}

# ---------------------------------------------------------------------------
# SKILL.md 校验
# ---------------------------------------------------------------------------
function Test-SkillMd {
    $skillMd = Join-Path $ScriptDir "SKILL.md"

    if (-not (Test-Path $skillMd)) {
        Write-Err "在 $ScriptDir 中未找到 SKILL.md"
        Write-Err "每个技能包必须包含有效的 SKILL.md 文件。"
        exit 1
    }

    $lines = Get-Content $skillMd -TotalCount 50 -Encoding UTF8
    if ($lines.Count -eq 0 -or $lines[0] -ne "---") {
        Write-Err "SKILL.md 必须以 YAML frontmatter（---）开头"
        exit 1
    }

    $foundName = $false
    $foundDesc = $false
    $inFrontmatter = $false

    foreach ($line in $lines) {
        if (-not $inFrontmatter -and $line -eq "---") {
            $inFrontmatter = $true
            continue
        }
        if ($inFrontmatter -and $line -eq "---") { break }
        if ($inFrontmatter) {
            if ($line -match "^name:") { $foundName = $true }
            if ($line -match "^description:") { $foundDesc = $true }
        }
    }

    if (-not $foundName) {
        Write-Err "SKILL.md frontmatter 缺少必需字段：name"
        exit 1
    }
    if (-not $foundDesc) {
        Write-Err "SKILL.md frontmatter 缺少必需字段：description"
        exit 1
    }

    Write-Ok "SKILL.md 校验通过（name 与 description 齐全）"
}

# ---------------------------------------------------------------------------
# 支持的平台
# ---------------------------------------------------------------------------
$SupportedPlatforms = @(
    "claude-code", "copilot", "cursor", "windsurf", "cline", "codex",
    "gemini", "kiro", "trae", "goose", "opencode", "roo-code",
    "kilo-code", "factory", "junie", "antigravity", "universal"
)

# ---------------------------------------------------------------------------
# 平台探测
# ---------------------------------------------------------------------------
function Find-Platform {
    if ($Platform) {
        if ($Platform -notin $SupportedPlatforms) {
            Write-Err "未知平台：$Platform"
            Write-Err "支持的平台：$($SupportedPlatforms -join ', ')"
            exit 2
        }
        Write-Info "已显式指定平台：$Platform"
        return $Platform
    }

    $checks = @(
        @{ Dir = ".claude";           Name = "claude-code" },
        @{ Dir = ".copilot";          Name = "copilot" },
        @{ Dir = ".cursor";           Name = "cursor" },
        @{ Dir = ".codeium\windsurf"; Name = "windsurf" },
        @{ Dir = ".cline";            Name = "cline" },
        @{ Dir = ".gemini";           Name = "gemini" },
        @{ Dir = ".kiro";             Name = "kiro" },
        @{ Dir = ".roo";              Name = "roo-code" },
        @{ Dir = ".kilocode";         Name = "kilo-code" },
        @{ Dir = ".factory";          Name = "factory" },
        @{ Dir = ".config\goose";     Name = "goose" },
        @{ Dir = ".config\opencode";  Name = "opencode" },
        @{ Dir = ".agents";           Name = "universal" }
    )

    # 同时检查项目级目录
    $projectChecks = @(
        @{ Dir = ".github";    Name = "copilot" },
        @{ Dir = ".cursor";    Name = "cursor" },
        @{ Dir = ".windsurf";  Name = "windsurf" },
        @{ Dir = ".clinerules"; Name = "cline" },
        @{ Dir = ".kiro";      Name = "kiro" },
        @{ Dir = ".trae";      Name = "trae" },
        @{ Dir = ".roo";       Name = "roo-code" },
        @{ Dir = ".kilocode";  Name = "kilo-code" },
        @{ Dir = ".factory";   Name = "factory" },
        @{ Dir = ".junie";     Name = "junie" }
    )

    foreach ($check in $checks) {
        $testPath = Join-Path $HomeDir $check.Dir
        if (Test-Path $testPath) {
            Write-Info "自动探测到平台：$($check.Name)"
            return $check.Name
        }
    }

    foreach ($check in $projectChecks) {
        if (Test-Path $check.Dir) {
            Write-Info "自动探测到平台：$($check.Name)（项目级）"
            return $check.Name
        }
    }

    Write-Err "未能自动探测到任何受支持的 AI 编码平台。"
    Write-Err "请用 -Platform <name> 显式指定。"
    Write-Err "支持的平台：$($SupportedPlatforms -join ', ')"
    exit 2
}

# ---------------------------------------------------------------------------
# 探测所有已安装平台（用于 -All）
# ---------------------------------------------------------------------------
function Find-AllPlatforms {
    $found = @()

    $globalChecks = @(
        @{ Dir = ".claude";           Name = "claude-code" },
        @{ Dir = ".copilot";          Name = "copilot" },
        @{ Dir = ".cursor";           Name = "cursor" },
        @{ Dir = ".codeium\windsurf"; Name = "windsurf" },
        @{ Dir = ".cline";            Name = "cline" },
        @{ Dir = ".gemini";           Name = "gemini" },
        @{ Dir = ".kiro";             Name = "kiro" },
        @{ Dir = ".roo";              Name = "roo-code" },
        @{ Dir = ".kilocode";         Name = "kilo-code" },
        @{ Dir = ".factory";          Name = "factory" },
        @{ Dir = ".config\goose";     Name = "goose" },
        @{ Dir = ".config\opencode";  Name = "opencode" }
    )

    $projectChecks = @(
        @{ Dir = ".github";    Name = "copilot" },
        @{ Dir = ".cursor";    Name = "cursor" },
        @{ Dir = ".windsurf";  Name = "windsurf" },
        @{ Dir = ".clinerules"; Name = "cline" },
        @{ Dir = ".kiro";      Name = "kiro" },
        @{ Dir = ".trae";      Name = "trae" },
        @{ Dir = ".roo";       Name = "roo-code" },
        @{ Dir = ".kilocode";  Name = "kilo-code" },
        @{ Dir = ".factory";   Name = "factory" },
        @{ Dir = ".junie";     Name = "junie" }
    )

    foreach ($check in $globalChecks) {
        $testPath = Join-Path $HomeDir $check.Dir
        if ((Test-Path $testPath) -and ($check.Name -notin $found)) {
            $found += $check.Name
        }
    }

    foreach ($check in $projectChecks) {
        if ((Test-Path $check.Dir) -and ($check.Name -notin $found)) {
            $found += $check.Name
        }
    }

    # 始终包含 universal
    if ("universal" -notin $found) {
        $found += "universal"
    }

    return $found
}

# ---------------------------------------------------------------------------
# 安装路径解析
# ---------------------------------------------------------------------------
function Resolve-InstallPath {
    param([string]$Plat)

    if ($Path) {
        return $Path
    }

    if ($Project) {
        $base = switch ($Plat) {
            "claude-code"   { ".claude\skills" }
            "copilot"       { ".github\skills" }
            "cursor"        { ".cursor\rules" }
            "windsurf"      { ".windsurf\rules" }
            "cline"         { ".clinerules\skills" }
            "codex"         { ".agents\skills" }
            "gemini"        { ".gemini\skills" }
            "kiro"          { ".kiro\skills" }
            "trae"          { ".trae\rules" }
            "goose"         { ".goose\skills" }
            "opencode"      { ".opencode\skills" }
            "roo-code"      { ".roo\skills" }
            "kilo-code"     { ".kilocode\skills" }
            "factory"       { ".factory\skills" }
            "junie"         { ".junie\skills" }
            "antigravity"   { ".agent\skills" }
            "universal"     { ".agents\skills" }
        }
        return Join-Path (Join-Path (Get-Location) $base) $SkillName
    } else {
        $base = switch ($Plat) {
            "claude-code"   { Join-Path $HomeDir ".claude\skills" }
            "copilot"       { Join-Path $HomeDir ".copilot\skills" }
            "cursor"        { Join-Path $HomeDir ".cursor\rules" }
            "windsurf"      { Join-Path $HomeDir ".codeium\windsurf\skills" }
            "cline"         { Join-Path $HomeDir ".cline\skills" }
            "codex"         { Join-Path $HomeDir ".agents\skills" }
            "gemini"        { Join-Path $HomeDir ".gemini\skills" }
            "kiro"          { Join-Path $HomeDir ".kiro\skills" }
            "trae"          { Join-Path $HomeDir ".trae\rules" }
            "goose"         { Join-Path $HomeDir ".config\goose\skills" }
            "opencode"      { Join-Path $HomeDir ".config\opencode\skills" }
            "roo-code"      { Join-Path $HomeDir ".roo\skills" }
            "kilo-code"     { Join-Path $HomeDir ".kilocode\skills" }
            "factory"       { Join-Path $HomeDir ".factory\skills" }
            "junie"         { Join-Path $HomeDir ".junie\skills" }
            "antigravity"   { Join-Path $HomeDir ".gemini\antigravity\skills" }
            "universal"     { Join-Path $HomeDir ".agents\skills" }
        }
        return Join-Path $base $SkillName
    }
}

# ---------------------------------------------------------------------------
# 平台显示名
# ---------------------------------------------------------------------------
function Get-PlatformDisplay {
    param([string]$Plat)
    switch ($Plat) {
        "claude-code"   { "Claude Code" }
        "copilot"       { "GitHub Copilot" }
        "cursor"        { "Cursor" }
        "windsurf"      { "Windsurf" }
        "cline"         { "Cline" }
        "codex"         { "Codex CLI" }
        "gemini"        { "Gemini CLI" }
        "kiro"          { "Kiro" }
        "trae"          { "Trae" }
        "goose"         { "Goose" }
        "opencode"      { "OpenCode" }
        "roo-code"      { "Roo Code" }
        "kilo-code"     { "Kilo Code" }
        "factory"       { "Factory Droid" }
        "junie"         { "Junie" }
        "antigravity"   { "Antigravity" }
        "universal"     { "Universal" }
        default         { $Plat }
    }
}

# ---------------------------------------------------------------------------
# 创建目录联接（无需管理员权限）
# ---------------------------------------------------------------------------
function New-SkillLink {
    param([string]$Target, [string]$LinkPath)

    if ($Target -eq $LinkPath) { return }

    $parentDir = Split-Path $LinkPath -Parent
    if (-not (Test-Path $parentDir)) {
        New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
    }

    if (Test-Path $LinkPath) {
        Remove-Item $LinkPath -Recurse -Force
    }

    # 先试联接（无需管理员），再试符号链接，最后复制
    try {
        cmd /c mklink /J "`"$LinkPath`"" "`"$Target`"" 2>$null | Out-Null
        if (Test-Path $LinkPath) { return }
    } catch {}

    try {
        New-Item -ItemType SymbolicLink -Path $LinkPath -Target $Target -Force | Out-Null
        if (Test-Path $LinkPath) { return }
    } catch {}

    Write-Warn "$LinkPath 创建联接/符号链接失败 —— 回退为复制"
    Copy-Item -Path $Target -Destination $LinkPath -Recurse -Force
}

# ---------------------------------------------------------------------------
# 提取 SKILL.md 正文（第二个 --- 之后的内容）
# ---------------------------------------------------------------------------
function Get-SkillBody {
    $skillMd = Join-Path $ScriptDir "SKILL.md"
    $lines = Get-Content $skillMd -Encoding UTF8
    $delimCount = 0
    $bodyLines = @()

    foreach ($line in $lines) {
        if ($line -eq "---") {
            $delimCount++
            continue
        }
        if ($delimCount -ge 2) {
            $bodyLines += $line
        }
    }
    return ($bodyLines -join "`n")
}

# ---------------------------------------------------------------------------
# 从 SKILL.md frontmatter 提取 description
# ---------------------------------------------------------------------------
function Get-SkillDescription {
    $skillMd = Join-Path $ScriptDir "SKILL.md"
    $lines = Get-Content $skillMd -TotalCount 30 -Encoding UTF8
    $inFm = $false

    foreach ($line in $lines) {
        if (-not $inFm -and $line -eq "---") { $inFm = $true; continue }
        if ($inFm -and $line -eq "---") { break }
        if ($inFm -and $line -match "^description:\s*(.+)") {
            return $Matches[1]
        }
    }
    return ""
}

# ---------------------------------------------------------------------------
# 格式适配器
# ---------------------------------------------------------------------------
function New-CursorMdc {
    param([string]$TargetDir)

    $desc = Get-SkillDescription
    $body = Get-SkillBody
    $mdcFile = Join-Path $TargetDir "$SkillName.mdc"

    if ($DryRun) {
        Write-Info "[试运行] 将生成 Cursor .mdc：$mdcFile"
        return
    }

    if (-not (Test-Path $TargetDir)) {
        New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
    }

    @"
---
description: $desc
globs:
alwaysApply: true
---
$body
"@ | Set-Content -Path $mdcFile -Encoding UTF8
    Write-Ok "已生成 Cursor .mdc：$mdcFile"
}

function New-WindsurfRule {
    param([string]$TargetDir, [bool]$IsGlobal)

    $body = Get-SkillBody

    if ($IsGlobal) {
        $globalFile = Join-Path $HomeDir ".codeium\windsurf\memories\global_rules.md"

        if ($DryRun) {
            Write-Info "[试运行] 将追加到 Windsurf global_rules.md：$globalFile"
            return
        }

        $parentDir = Split-Path $globalFile -Parent
        if (-not (Test-Path $parentDir)) {
            New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
        }

        # 若已存在旧块则先移除
        if (Test-Path $globalFile) {
            $existing = Get-Content $globalFile -Raw
            $pattern = "(?s)<!-- BEGIN $SkillName -->.*?<!-- END $SkillName -->\r?\n?"
            $existing = $existing -replace $pattern, ""
            Set-Content -Path $globalFile -Value $existing -Encoding UTF8
        }

        # 追加新块
        @"

<!-- BEGIN $SkillName -->
$body
<!-- END $SkillName -->
"@ | Add-Content -Path $globalFile -Encoding UTF8
        Write-Ok "已追加到 Windsurf global_rules.md"
    } else {
        $ruleFile = Join-Path $TargetDir "$SkillName.md"
        if ($DryRun) {
            Write-Info "[试运行] 将生成 Windsurf 规则：$ruleFile"
            return
        }
        if (-not (Test-Path $TargetDir)) {
            New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
        }
        Set-Content -Path $ruleFile -Value $body -Encoding UTF8
        Write-Ok "已生成 Windsurf 规则：$ruleFile"
    }
}

function New-PlainRule {
    param([string]$TargetDir, [string]$FileName)

    $body = Get-SkillBody
    $plainFile = Join-Path $TargetDir $FileName

    if ($DryRun) {
        Write-Info "[试运行] 将生成纯文本规则：$plainFile"
        return
    }

    if (-not (Test-Path $TargetDir)) {
        New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
    }
    Set-Content -Path $plainFile -Value $body -Encoding UTF8
    Write-Ok "已生成纯文本规则：$plainFile"
}

function New-JunieGuideline {
    param([string]$TargetDir)

    $body = Get-SkillBody
    $guidelineFile = Join-Path $TargetDir "guidelines.md"

    if ($DryRun) {
        Write-Info "[试运行] 将生成 Junie 指南：$guidelineFile"
        return
    }

    if (-not (Test-Path $TargetDir)) {
        New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
    }
    Set-Content -Path $guidelineFile -Value $body -Encoding UTF8
    Write-Ok "已生成 Junie 指南：$guidelineFile"
}

function Invoke-Adapters {
    param([string]$Plat, [string]$InstallDir)

    switch ($Plat) {
        "cursor"    { New-CursorMdc (Split-Path $InstallDir -Parent) } # .mdc 生成到 rules 目录本身（.cursor/rules/<name>.mdc），与 README 一致
        "windsurf"  {
            if ($Project) {
                New-WindsurfRule (Join-Path (Get-Location) ".windsurf\rules") $false
            } else {
                New-WindsurfRule "" $true
            }
        }
        { $_ -in "cline", "roo-code", "kilo-code", "trae" } {
            New-PlainRule $InstallDir "$SkillName.md"
        }
        "junie" { New-JunieGuideline $InstallDir }
    }
}

# ---------------------------------------------------------------------------
# AGENTS.md 伴生文件
# ---------------------------------------------------------------------------
function New-AgentsMd {
    param([string]$InstallDir)

    if (Test-Path (Join-Path $ScriptDir "AGENTS.md")) { return }
    if ($DryRun) {
        Write-Info "[试运行] 将生成伴生 AGENTS.md"
        return
    }

    $desc = Get-SkillDescription
    $agentsMd = Join-Path $InstallDir "AGENTS.md"

    @"
# $SkillName

$desc

## Usage

Invoke this skill with ``/$SkillName`` or by describing a task that matches its description.

## Details

See [SKILL.md](./SKILL.md) for full implementation details, triggers, and configuration.
"@ | Set-Content -Path $agentsMd -Encoding UTF8
    Write-Ok "已生成伴生 AGENTS.md"
}

# ---------------------------------------------------------------------------
# 通用路径二次安装
# ---------------------------------------------------------------------------
function Install-UniversalSecondary {
    param([string]$Plat, [string]$InstallDir)

    if ($Plat -in "codex", "universal") { return }

    $universalDir = Join-Path (Join-Path $HomeDir ".agents\skills") $SkillName

    if ($DryRun) {
        Write-Info "[试运行] 将创建通用链接：$universalDir -> $InstallDir"
        return
    }

    $parentDir = Split-Path $universalDir -Parent
    if (-not (Test-Path $parentDir)) {
        New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
    }

    New-SkillLink -Target $InstallDir -LinkPath $universalDir
    Write-Ok "已创建通用链接：$universalDir -> $InstallDir"
}

# ---------------------------------------------------------------------------
# 文件安装
# ---------------------------------------------------------------------------
function Install-Files {
    param([string]$InstallDir)

    $installScriptName = Split-Path $MyInvocation.ScriptName -Leaf
    $files = Get-ChildItem $ScriptDir -Force | Where-Object {
        $_.Name -ne $installScriptName -and
        $_.Name -ne "install.sh" -and
        $_.Name -ne "install.ps1" -and
        $_.Name -ne "install.zh-CN.sh" -and
        $_.Name -ne "install.zh-CN.ps1" -and
        $_.Name -ne ".gitignore" -and
        $_.Name -ne ".gitattributes" -and
        $_.Name -ne "." -and
        $_.Name -ne ".."
    }

    if ($DryRun) {
        Write-Host ""
        Write-Host "试运行模式 —— 不会复制任何文件。" -ForegroundColor White
        Write-Host ""
        Write-Info "将创建目录：$InstallDir"
        foreach ($file in $files) {
            Write-Info "将复制：$($file.Name)"
        }
        Write-Host ""
        Write-Info "文件总数：$($files.Count)"
        return
    }

    # 清理旧安装（幂等）
    if (Test-Path $InstallDir) {
        Remove-Item $InstallDir -Recurse -Force
    }

    try {
        New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    } catch {
        Write-Err "无法创建目录：$InstallDir"
        Write-Err "请检查文件权限或以管理员身份运行。"
        exit 3
    }

    $count = 0
    foreach ($file in $files) {
        try {
            Copy-Item -Path $file.FullName -Destination $InstallDir -Recurse -Force
            $count++
        } catch {
            Write-Err "复制 $($file.Name) 到 $InstallDir 失败"
            Write-Err "请检查文件权限。"
            exit 3
        }
    }

    Write-Ok "已复制 $count 个文件到 $InstallDir"
}

# ---------------------------------------------------------------------------
# 安装到单个平台
# ---------------------------------------------------------------------------
function Install-Single {
    $detectedPlatform = Find-Platform
    $installDir = Resolve-InstallPath $detectedPlatform
    Write-Info "安装目录：$installDir"

    Install-Files $installDir
    Invoke-Adapters $detectedPlatform $installDir
    New-AgentsMd $installDir
    Install-UniversalSecondary $detectedPlatform $installDir

    if (-not $DryRun) {
        $display = Get-PlatformDisplay $detectedPlatform
        Write-Host ""
        Write-Host "安装完成！" -ForegroundColor Green
        Write-Host ""
        Write-Host "  安装目标：$display"
        Write-Host "  安装位置：$installDir"
        Write-Host "  调用方式：/$SkillName"
        Write-Host ""
    } else {
        Write-Info "试运行完成，未做任何更改。"
    }
}

# ---------------------------------------------------------------------------
# 安装到所有已探测平台（-All）
# ---------------------------------------------------------------------------
function Install-All {
    $platforms = Find-AllPlatforms
    Write-Info "正在安装到所有已探测平台：$($platforms -join ', ')"
    Write-Host "----------------------------------------"

    $count = 0
    $firstNonAgentsDir = ""

    foreach ($plat in $platforms) {
        Write-Host ""
        Write-Info "--- 正在安装：$plat ---"
        $installDir = Resolve-InstallPath $plat
        Write-Info "安装目录：$installDir"

        Install-Files $installDir
        Invoke-Adapters $plat $installDir
        New-AgentsMd $installDir
        $count++

        if (-not $firstNonAgentsDir -and $plat -notin "codex", "universal") {
            $firstNonAgentsDir = $installDir
        }
    }

    # 从第一个非 .agents/ 安装创建通用链接
    if ($firstNonAgentsDir) {
        Install-UniversalSecondary "placeholder" $firstNonAgentsDir
    }

    Write-Host ""
    if ($DryRun) {
        Write-Info "试运行完成，未做任何更改。"
    } else {
        Write-Ok "技能 "$SkillName" 已安装到 $count 个平台。"
    }
}

# ---------------------------------------------------------------------------
# 主流程
# ---------------------------------------------------------------------------
Write-Host "正在安装技能：$SkillName" -ForegroundColor White
Write-Host "----------------------------------------"

Test-SkillMd

if ($All) {
    Install-All
} else {
    Install-Single
}

exit 0
