#!/bin/sh
# install-template.sh —— 跨平台技能安装脚本
# 本文件是模板。生成技能包时，模板中的 senior-code-standard-skill 会被替换为
# 实际技能名，生成的 install.sh 随每个技能包一同发布。
# 
#
# 兼容 POSIX（可在 bash、dash、zsh、ash 等 shell 下运行）
# 退出码：
#   0 —— 成功
#   1 —— 校验失败（SKILL.md 缺失或格式不对）
#   2 —— 未探测到平台
#   3 —— 权限不足

set -eu

# ---------------------------------------------------------------------------
# 常量
# ---------------------------------------------------------------------------
SKILL_NAME="senior-code-standard-skill"
VERSION="1.0.0"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# ---------------------------------------------------------------------------
# 颜色（stdout 非终端时自动禁用）
# ---------------------------------------------------------------------------
if [ -t 1 ]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    BLUE='\033[0;34m'
    BOLD='\033[1m'
    NC='\033[0m'
else
    RED=''
    GREEN=''
    YELLOW=''
    BLUE=''
    BOLD=''
    NC=''
fi

# ---------------------------------------------------------------------------
# 日志辅助函数
# ---------------------------------------------------------------------------
info()    { printf "${BLUE}[INFO]${NC}  %s\n" "$1"; }
success() { printf "${GREEN}[OK]${NC}    %s\n" "$1"; }
warn()    { printf "${YELLOW}[WARN]${NC}  %s\n" "$1"; }
error()   { printf "${RED}[ERROR]${NC} %s\n" "$1" >&2; }

# ---------------------------------------------------------------------------
# 用法 / 帮助
# ---------------------------------------------------------------------------
show_help() {
    cat <<EOF
${BOLD}install.sh${NC} —— 安装 ${BOLD}${SKILL_NAME}${NC} 技能（v${VERSION}）

用法
    ./install.sh [选项]

选项
    --platform PLATFORM   显式指定平台，可选：
                          claude-code, copilot, cursor, windsurf,
                          cline, codex, gemini, kiro, trae, goose,
                          opencode, roo-code, kilo-code, factory,
                          junie, antigravity, universal
    --project             安装到项目级（当前目录）
    --path PATH           自定义安装路径（优先于自动探测）
    --all                 一次安装到所有已探测的工具路径
    --dry-run             试运行：只展示将发生什么，不做更改
    -h, --help            显示本帮助

示例
    ./install.sh                          # 自动探测平台，用户级
    ./install.sh --project                # 自动探测平台，项目级
    ./install.sh --platform cursor        # 指定 Cursor，用户级
    ./install.sh --path ~/my-skills/      # 自定义目标路径
    ./install.sh --all                    # 安装到所有已探测工具
    ./install.sh --dry-run                # 预览，不实际安装
EOF
}

# ---------------------------------------------------------------------------
# 参数解析
# ---------------------------------------------------------------------------
PLATFORM=""
PROJECT_LEVEL=false
CUSTOM_PATH=""
DRY_RUN=false
INSTALL_ALL=false

parse_args() {
    while [ $# -gt 0 ]; do
        case "$1" in
            --platform)
                [ $# -ge 2 ] || { error "--platform 缺少取值"; exit 1; }
                PLATFORM="$2"
                shift 2
                ;;
            --project)
                PROJECT_LEVEL=true
                shift
                ;;
            --path)
                [ $# -ge 2 ] || { error "--path 缺少取值"; exit 1; }
                CUSTOM_PATH="$2"
                shift 2
                ;;
            --all)
                INSTALL_ALL=true
                shift
                ;;
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            -h|--help)
                show_help
                exit 0
                ;;
            *)
                error "未知选项：$1"
                show_help
                exit 1
                ;;
        esac
    done
}

# ---------------------------------------------------------------------------
# SKILL.md 校验
# ---------------------------------------------------------------------------
validate_skill_md() {
    skill_md="${SCRIPT_DIR}/SKILL.md"

    if [ ! -f "$skill_md" ]; then
        error "在 ${SCRIPT_DIR} 中未找到 SKILL.md"
        error "每个技能包必须包含有效的 SKILL.md 文件。"
        exit 1
    fi

    # 检查文件以 YAML frontmatter 分隔符开头
    first_line="$(head -n 1 "$skill_md")"
    if [ "$first_line" != "---" ]; then
        error "SKILL.md 必须以 YAML frontmatter（---）开头"
        exit 1
    fi

    # 校验 frontmatter 必需字段：name 与 description
    in_frontmatter=false
    found_name=false
    found_description=false
    line_num=0

    while IFS= read -r line; do
        line_num=$((line_num + 1))

        if [ "$line_num" -eq 1 ]; then
            in_frontmatter=true
            continue
        fi

        if $in_frontmatter && [ "$line" = "---" ]; then
            break
        fi

        if $in_frontmatter; then
            case "$line" in
                name:*) found_name=true ;;
                description:*) found_description=true ;;
            esac
        fi
    done < "$skill_md"

    if ! $found_name; then
        error "SKILL.md frontmatter 缺少必需字段：name"
        exit 1
    fi

    if ! $found_description; then
        error "SKILL.md frontmatter 缺少必需字段：description"
        exit 1
    fi

    success "SKILL.md 校验通过（name 与 description 齐全）"
}

# ---------------------------------------------------------------------------
# 平台探测
# ---------------------------------------------------------------------------
SUPPORTED_PLATFORMS="claude-code, copilot, cursor, windsurf, cline, codex, gemini, kiro, trae, goose, opencode, roo-code, kilo-code, factory, junie, antigravity, universal"

detect_platform() {
    # 显式指定时：校验后直接采用。
    if [ -n "$PLATFORM" ]; then
        case "$PLATFORM" in
            claude-code|copilot|cursor|windsurf|cline|codex|gemini|\
            kiro|trae|goose|opencode|roo-code|kilo-code|factory|\
            junie|antigravity|universal)
                info "已显式指定平台：${PLATFORM}"
                return 0
                ;;
            *)
                error "未知平台：${PLATFORM}"
                error "支持的平台：${SUPPORTED_PLATFORMS}"
                exit 2
                ;;
        esac
    fi

    # 自动探测：依次检查用户级配置目录。
    # 顺序很重要 —— 先查最具体、歧义最小的。
    if [ -d "${HOME}/.claude" ]; then
        PLATFORM="claude-code"
    elif [ -d "${HOME}/.copilot" ] || [ -d ".github" ]; then
        PLATFORM="copilot"
    elif [ -d "${HOME}/.cursor" ] || [ -d ".cursor" ]; then
        PLATFORM="cursor"
    elif [ -d "${HOME}/.codeium/windsurf" ] || [ -d ".windsurf" ]; then
        PLATFORM="windsurf"
    elif [ -d "${HOME}/.cline" ] || [ -d ".clinerules" ]; then
        PLATFORM="cline"
    elif [ -d "${HOME}/.gemini" ]; then
        PLATFORM="gemini"
    elif [ -d "${HOME}/.kiro" ] || [ -d ".kiro" ]; then
        PLATFORM="kiro"
    elif [ -d ".trae" ]; then
        PLATFORM="trae"
    elif [ -d "${HOME}/.roo" ] || [ -d ".roo" ]; then
        PLATFORM="roo-code"
    elif [ -d "${HOME}/.kilocode" ] || [ -d ".kilocode" ]; then
        PLATFORM="kilo-code"
    elif [ -d "${HOME}/.factory" ] || [ -d ".factory" ]; then
        PLATFORM="factory"
    elif [ -d ".junie" ]; then
        PLATFORM="junie"
    elif [ -d "${HOME}/.config/goose" ]; then
        PLATFORM="goose"
    elif [ -d "${HOME}/.config/opencode" ]; then
        PLATFORM="opencode"
    elif [ -d "${HOME}/.agents" ]; then
        PLATFORM="universal"
    else
        error "未能自动探测到任何受支持的 AI 编码平台。"
        error "请用 --platform PLATFORM 显式指定。"
        error "支持的平台：${SUPPORTED_PLATFORMS}"
        exit 2
    fi

    info "自动探测到平台：${PLATFORM}"
}

# ---------------------------------------------------------------------------
# 探测所有已安装平台（用于 --all）
# ---------------------------------------------------------------------------
detect_all_platforms() {
    ALL_PLATFORMS=""
    if [ -d "${HOME}/.claude" ]; then
        ALL_PLATFORMS="${ALL_PLATFORMS} claude-code"
    fi
    if [ -d "${HOME}/.copilot" ] || [ -d ".github" ]; then
        ALL_PLATFORMS="${ALL_PLATFORMS} copilot"
    fi
    if [ -d "${HOME}/.cursor" ] || [ -d ".cursor" ]; then
        ALL_PLATFORMS="${ALL_PLATFORMS} cursor"
    fi
    if [ -d "${HOME}/.codeium/windsurf" ] || [ -d ".windsurf" ]; then
        ALL_PLATFORMS="${ALL_PLATFORMS} windsurf"
    fi
    if [ -d "${HOME}/.cline" ] || [ -d ".clinerules" ]; then
        ALL_PLATFORMS="${ALL_PLATFORMS} cline"
    fi
    if [ -d "${HOME}/.gemini" ]; then
        ALL_PLATFORMS="${ALL_PLATFORMS} gemini"
    fi
    if [ -d "${HOME}/.kiro" ] || [ -d ".kiro" ]; then
        ALL_PLATFORMS="${ALL_PLATFORMS} kiro"
    fi
    if [ -d ".trae" ]; then
        ALL_PLATFORMS="${ALL_PLATFORMS} trae"
    fi
    if [ -d "${HOME}/.roo" ] || [ -d ".roo" ]; then
        ALL_PLATFORMS="${ALL_PLATFORMS} roo-code"
    fi
    if [ -d "${HOME}/.kilocode" ] || [ -d ".kilocode" ]; then
        ALL_PLATFORMS="${ALL_PLATFORMS} kilo-code"
    fi
    if [ -d "${HOME}/.factory" ] || [ -d ".factory" ]; then
        ALL_PLATFORMS="${ALL_PLATFORMS} factory"
    fi
    if [ -d ".junie" ]; then
        ALL_PLATFORMS="${ALL_PLATFORMS} junie"
    fi
    if [ -d "${HOME}/.config/goose" ]; then
        ALL_PLATFORMS="${ALL_PLATFORMS} goose"
    fi
    if [ -d "${HOME}/.config/opencode" ]; then
        ALL_PLATFORMS="${ALL_PLATFORMS} opencode"
    fi
    # 始终包含 universal
    ALL_PLATFORMS="${ALL_PLATFORMS} universal"

    # 去掉开头的空格
    ALL_PLATFORMS="$(printf '%s' "$ALL_PLATFORMS" | sed 's/^ //')"

    if [ -z "$ALL_PLATFORMS" ]; then
        ALL_PLATFORMS="universal"
    fi
}

# ---------------------------------------------------------------------------
# 安装路径解析
# ---------------------------------------------------------------------------
# 依据平台、项目级开关或自定义路径确定 INSTALL_DIR。
resolve_install_path() {
    # 自定义路径优先于一切。
    if [ -n "$CUSTOM_PATH" ]; then
        INSTALL_DIR="${CUSTOM_PATH}"
        info "使用自定义安装路径：${INSTALL_DIR}"
        return 0
    fi

    base=""

    if $PROJECT_LEVEL; then
        # 项目级：路径相对于当前工作目录。
        case "$PLATFORM" in
            claude-code)   base=".claude/skills" ;;
            copilot)       base=".github/skills" ;;
            cursor)        base=".cursor/rules" ;;
            windsurf)      base=".windsurf/rules" ;;
            cline)         base=".clinerules/skills" ;;
            codex)         base=".agents/skills" ;;
            gemini)        base=".gemini/skills" ;;
            kiro)          base=".kiro/skills" ;;
            trae)          base=".trae/rules" ;;
            goose)         base=".goose/skills" ;;
            opencode)      base=".opencode/skills" ;;
            roo-code)      base=".roo/skills" ;;
            kilo-code)     base=".kilocode/skills" ;;
            factory)       base=".factory/skills" ;;
            junie)         base=".junie/skills" ;;
            antigravity)   base=".agent/skills" ;;
            universal)     base=".agents/skills" ;;
        esac
        INSTALL_DIR="$(pwd)/${base}/${SKILL_NAME}"
    else
        # 用户级：路径基于用户主目录。
        case "$PLATFORM" in
            claude-code)   base="${HOME}/.claude/skills" ;;
            copilot)       base="${HOME}/.copilot/skills" ;;
            cursor)        base="${HOME}/.cursor/rules" ;;
            windsurf)      base="${HOME}/.codeium/windsurf/skills" ;;
            cline)         base="${HOME}/.cline/skills" ;;
            codex)         base="${HOME}/.agents/skills" ;;
            gemini)        base="${HOME}/.gemini/skills" ;;
            kiro)          base="${HOME}/.kiro/skills" ;;
            trae)          base="${HOME}/.trae/rules" ;;
            goose)         base="${HOME}/.config/goose/skills" ;;
            opencode)      base="${HOME}/.config/opencode/skills" ;;
            roo-code)      base="${HOME}/.roo/skills" ;;
            kilo-code)     base="${HOME}/.kilocode/skills" ;;
            factory)       base="${HOME}/.factory/skills" ;;
            junie)         base="${HOME}/.junie/skills" ;;
            antigravity)   base="${HOME}/.gemini/antigravity/skills" ;;
            universal)     base="${HOME}/.agents/skills" ;;
        esac
        INSTALL_DIR="${base}/${SKILL_NAME}"
    fi

    info "安装目录：${INSTALL_DIR}"
}

# ---------------------------------------------------------------------------
# 格式适配器 —— 将 SKILL.md 转换为平台原生格式
# ---------------------------------------------------------------------------

# 从 SKILL.md 生成 Cursor 的 .mdc 文件
generate_cursor_mdc() {
    target_dir="$1"
    skill_md="${SCRIPT_DIR}/SKILL.md"

    # 从 frontmatter 提取 description
    desc=""
    in_fm=false
    lnum=0
    while IFS= read -r line; do
        lnum=$((lnum + 1))
        if [ "$lnum" -eq 1 ]; then in_fm=true; continue; fi
        if $in_fm && [ "$line" = "---" ]; then break; fi
        if $in_fm; then
            case "$line" in
                description:*) desc="$(echo "$line" | sed 's/^description:[[:space:]]*//')" ;;
            esac
        fi
    done < "$skill_md"

    mdc_file="${target_dir}/${SKILL_NAME}.mdc"

    if $DRY_RUN; then
        info "将生成 Cursor .mdc：${mdc_file}"
        return 0
    fi

    # 提取正文（第二个 --- 之后的内容）
    body="$(awk 'BEGIN{c=0} /^---$/{c++;next} c>=2{print}' "$skill_md")"

    cat > "$mdc_file" <<MDCEOF
---
description: ${desc}
globs:
alwaysApply: true
---
${body}
MDCEOF
    success "已生成 Cursor .mdc：${mdc_file}"
}

# 为 Windsurf 生成 .md 规则文件（.windsurf/rules/ 或 global_rules.md）
generate_windsurf_rule() {
    target_dir="$1"
    is_global="$2"  # "true" or "false"
    skill_md="${SCRIPT_DIR}/SKILL.md"

    # 提取正文（第二个 --- 之后的内容）
    body="$(awk 'BEGIN{c=0} /^---$/{c++;next} c>=2{print}' "$skill_md")"

    if [ "$is_global" = "true" ]; then
        # 用幂等标记追加到 global_rules.md
        global_file="${HOME}/.codeium/windsurf/memories/global_rules.md"

        if $DRY_RUN; then
            info "将追加到 Windsurf global_rules.md：${global_file}"
            return 0
        fi

        mkdir -p "$(dirname "$global_file")"

        # 若已存在旧块则先移除（幂等，精确匹配）
        if [ -f "$global_file" ]; then
            awk -v begin_marker="<!-- BEGIN ${SKILL_NAME} -->" \
                -v end_marker="<!-- END ${SKILL_NAME} -->" '
                BEGIN { skip=0 }
                $0 == begin_marker { skip=1; next }
                $0 == end_marker   { skip=0; next }
                !skip { print }
            ' "$global_file" > "${global_file}.tmp"
            mv "${global_file}.tmp" "$global_file"
        fi

        # 追加新块
        cat >> "$global_file" <<WSEOF

<!-- BEGIN ${SKILL_NAME} -->
${body}
<!-- END ${SKILL_NAME} -->
WSEOF
        success "已追加到 Windsurf global_rules.md"
    else
        # 项目级：创建 .md 规则文件
        rule_file="${target_dir}/${SKILL_NAME}.md"

        if $DRY_RUN; then
            info "将生成 Windsurf 规则：${rule_file}"
            return 0
        fi

        mkdir -p "$target_dir"
        printf '%s\n' "$body" > "$rule_file"
        success "已生成 Windsurf 规则：${rule_file}"
    fi
}

# 为 Cline/Roo/Trae/Kilo 生成纯 Markdown（去除 YAML frontmatter）
generate_plain_rule() {
    target_dir="$1"
    filename="$2"
    skill_md="${SCRIPT_DIR}/SKILL.md"

    plain_file="${target_dir}/${filename}"

    if $DRY_RUN; then
        info "将生成纯文本规则：${plain_file}"
        return 0
    fi

    mkdir -p "$target_dir"
    awk 'BEGIN{c=0} /^---$/{c++;next} c>=2{print}' "$skill_md" > "$plain_file"
    success "已生成纯文本规则：${plain_file}"
}

# 生成 Junie 的 guidelines.md（纯正文，无 frontmatter）
generate_junie_guideline() {
    target_dir="$1"
    skill_md="${SCRIPT_DIR}/SKILL.md"

    guideline_file="${target_dir}/guidelines.md"

    if $DRY_RUN; then
        info "将生成 Junie 指南：${guideline_file}"
        return 0
    fi

    mkdir -p "$target_dir"
    awk 'BEGIN{c=0} /^---$/{c++;next} c>=2{print}' "$skill_md" > "$guideline_file"
    success "已生成 Junie 指南：${guideline_file}"
}

# ---------------------------------------------------------------------------
# AGENTS.md 伴生文件 —— 源目录没有时才生成
# ---------------------------------------------------------------------------
generate_agents_md() {
    agents_md="${INSTALL_DIR}/AGENTS.md"

    # 技能包已自带 AGENTS.md 时跳过生成
    if [ -f "${SCRIPT_DIR}/AGENTS.md" ]; then
        return 0
    fi

    if $DRY_RUN; then
        info "将生成伴生 AGENTS.md"
        return 0
    fi

    # 从 SKILL.md frontmatter 提取 description
    skill_md="${SCRIPT_DIR}/SKILL.md"
    desc=""
    in_fm=false
    lnum=0
    while IFS= read -r line; do
        lnum=$((lnum + 1))
        if [ "$lnum" -eq 1 ]; then in_fm=true; continue; fi
        if $in_fm && [ "$line" = "---" ]; then break; fi
        if $in_fm; then
            case "$line" in
                description:*) desc="$(echo "$line" | sed 's/^description:[[:space:]]*//')" ;;
            esac
        fi
    done < "$skill_md"

    cat > "$agents_md" <<AGENTSEOF
# ${SKILL_NAME}

${desc}

## Usage

Invoke this skill with \`/${SKILL_NAME}\` or by describing a task that matches its description.

## Details

See [SKILL.md](./SKILL.md) for full implementation details, triggers, and configuration.
AGENTSEOF
    success "已生成伴生 AGENTS.md"
}

# ---------------------------------------------------------------------------
# 通用 .agents/skills/ 二次安装（符号链接或复制）
# ---------------------------------------------------------------------------
install_universal_secondary() {
    # 主目标已是 .agents/ 时跳过
    case "$PLATFORM" in
        codex|universal) return 0 ;;
    esac

    universal_dir="${HOME}/.agents/skills/${SKILL_NAME}"

    if $DRY_RUN; then
        info "将创建通用符号链接：${universal_dir} -> ${INSTALL_DIR}"
        return 0
    fi

    mkdir -p "${HOME}/.agents/skills"

    # 已存在则先移除
    if [ -e "$universal_dir" ] || [ -L "$universal_dir" ]; then
        rm -rf "$universal_dir"
    fi

    # 先尝试符号链接，失败则回退为复制
    if ln -s "$INSTALL_DIR" "$universal_dir" 2>/dev/null; then
        success "已创建通用符号链接：${universal_dir} -> ${INSTALL_DIR}"
    elif cp -R "$INSTALL_DIR" "$universal_dir" 2>/dev/null; then
        success "已创建通用副本：${universal_dir}"
    else
        warn "无法在 ${universal_dir} 创建通用路径"
    fi
}

# ---------------------------------------------------------------------------
# 文件安装
# ---------------------------------------------------------------------------
install_files() {
    # 收集待安装文件清单。
    # 复制 SCRIPT_DIR 下除安装脚本自身以外的所有文件。
    file_count=0
    install_script_name="$(basename "$0")"

    if $DRY_RUN; then
        printf "\n${BOLD}试运行模式 —— 不会复制任何文件。${NC}\n\n"
        info "将创建目录：${INSTALL_DIR}"
        for file in "${SCRIPT_DIR}"/*; do
            [ -e "$file" ] || continue
            fname="$(basename "$file")"
            # 跳过安装脚本自身
            [ "$fname" = "$install_script_name" ] && continue
            [ "$fname" = "install.ps1" ] && continue
            [ "$fname" = "install.zh-CN.sh" ] && continue
            [ "$fname" = "install.zh-CN.ps1" ] && continue
            info "将复制：${fname}"
            file_count=$((file_count + 1))
        done
        # 处理点文件
        for file in "${SCRIPT_DIR}"/.*; do
            [ -e "$file" ] || continue
            fname="$(basename "$file")"
            if [ "$fname" = "." ] || [ "$fname" = ".." ] || [ "$fname" = ".gitignore" ] || [ "$fname" = ".gitattributes" ]; then continue; fi
            info "将复制：${fname}"
            file_count=$((file_count + 1))
        done
        printf "\n"
        info "文件总数：${file_count}"
        return 0
    fi

    # 幂等清理：删除旧安装的残留文件。
    if [ -d "$INSTALL_DIR" ]; then
        rm -rf "$INSTALL_DIR"
    fi

    # 创建目标目录。
    if ! mkdir -p "$INSTALL_DIR" 2>/dev/null; then
        error "无法创建目录：${INSTALL_DIR}"
        error "请检查文件权限或使用适当权限运行。"
        exit 3
    fi

    # 复制文件。
    for file in "${SCRIPT_DIR}"/*; do
        [ -e "$file" ] || continue
        fname="$(basename "$file")"
        [ "$fname" = "$install_script_name" ] && continue
        [ "$fname" = "install.ps1" ] && continue
        [ "$fname" = "install.zh-CN.sh" ] && continue
        [ "$fname" = "install.zh-CN.ps1" ] && continue

        if ! cp -R "$file" "${INSTALL_DIR}/" 2>/dev/null; then
            error "复制 ${fname} 到 ${INSTALL_DIR}/ 失败"
            error "请检查文件权限。"
            exit 3
        fi
        file_count=$((file_count + 1))
    done

    # 复制点文件（如有）。
    for file in "${SCRIPT_DIR}"/.*; do
        [ -e "$file" ] || continue
        fname="$(basename "$file")"
        [ "$fname" = "." ] || [ "$fname" = ".." ] && continue
        [ "$fname" = ".gitignore" ] && continue
        [ "$fname" = ".gitattributes" ] && continue

        if ! cp -R "$file" "${INSTALL_DIR}/" 2>/dev/null; then
            error "复制 ${fname} 到 ${INSTALL_DIR}/ 失败"
            error "请检查文件权限。"
            exit 3
        fi
        file_count=$((file_count + 1))
    done

    success "已复制 ${file_count} 个文件到 ${INSTALL_DIR}"
}

# ---------------------------------------------------------------------------
# 按平台运行格式适配器
# ---------------------------------------------------------------------------
run_adapters() {
    case "$PLATFORM" in
        cursor)
            # .mdc lands in the rules dir itself (e.g. .cursor/rules/<name>.mdc), not in the skill subdir
            generate_cursor_mdc "$(dirname "$INSTALL_DIR")"
            ;;
        windsurf)
            if $PROJECT_LEVEL; then
                generate_windsurf_rule "$(pwd)/.windsurf/rules" "false"
            else
                generate_windsurf_rule "" "true"
            fi
            ;;
        cline)
            generate_plain_rule "$INSTALL_DIR" "${SKILL_NAME}.md"
            ;;
        roo-code)
            generate_plain_rule "$INSTALL_DIR" "${SKILL_NAME}.md"
            ;;
        kilo-code)
            generate_plain_rule "$INSTALL_DIR" "${SKILL_NAME}.md"
            ;;
        trae)
            generate_plain_rule "$INSTALL_DIR" "${SKILL_NAME}.md"
            ;;
        junie)
            generate_junie_guideline "$INSTALL_DIR"
            ;;
    esac
}

# ---------------------------------------------------------------------------
# 激活说明
# ---------------------------------------------------------------------------
print_activation_instructions() {
    if $DRY_RUN; then
        return 0
    fi

    printf "\n${GREEN}${BOLD}安装完成！${NC}\n\n"

    case "$PLATFORM" in
        claude-code)
            printf "在 Claude Code 中激活该技能：\n"
            printf "  1. 启动一个新的 Claude Code 会话。\n"
            printf "  2. 技能会从以下路径自动加载：\n"
            printf "     ${BOLD}${INSTALL_DIR}/SKILL.md${NC}\n"
            printf "  3. 用 /${SKILL_NAME} 调用，或使用触发语句。\n"
            ;;
        copilot)
            printf "在 GitHub Copilot 中激活该技能：\n"
            printf "  1. 在 VS Code 或 GitHub CLI 中打开你的项目。\n"
            printf "  2. 技能位于：\n"
            printf "     ${BOLD}${INSTALL_DIR}/SKILL.md${NC}\n"
            printf "  3. 用 /${SKILL_NAME} 调用，或在指令中引用。\n"
            ;;
        cursor)
            printf "在 Cursor 中激活该技能：\n"
            printf "  1. 在 Cursor 中打开你的项目。\n"
            printf "  2. 规则会从以下路径自动加载：\n"
            printf "     ${BOLD}${INSTALL_DIR}/${SKILL_NAME}.mdc${NC}\n"
            printf "  3. 用触发语句或斜杠菜单调用。\n"
            ;;
        windsurf)
            printf "在 Windsurf 中激活该技能：\n"
            if $PROJECT_LEVEL; then
                printf "  1. 在 Windsurf 中打开你的项目。\n"
                printf "  2. 规则从 .windsurf/rules/ 加载\n"
            else
                printf "  1. 打开 Windsurf。\n"
                printf "  2. 技能已写入 global_rules.md。\n"
            fi
            printf "  3. 用触发语句调用该技能。\n"
            ;;
        cline)
            printf "在 Cline 中激活该技能：\n"
            printf "  1. 在装了 Cline 的 VS Code 中打开项目。\n"
            printf "  2. 规则从以下路径加载：\n"
            printf "     ${BOLD}${INSTALL_DIR}/${SKILL_NAME}.md${NC}\n"
            printf "  3. Cline 会自动识别该规则。\n"
            ;;
        codex)
            printf "在 OpenAI Codex CLI 中激活该技能：\n"
            printf "  1. 启动一个新的 Codex CLI 会话。\n"
            printf "  2. 技能位于：\n"
            printf "     ${BOLD}${INSTALL_DIR}/SKILL.md${NC}\n"
            printf "  3. 用 /skills 或 \$${SKILL_NAME} 调用。\n"
            ;;
        gemini)
            printf "在 Gemini CLI 中激活该技能：\n"
            printf "  1. 启动一个新的 Gemini CLI 会话。\n"
            printf "  2. 技能位于：\n"
            printf "     ${BOLD}${INSTALL_DIR}/SKILL.md${NC}\n"
            printf "  3. 技能会自动加载。\n"
            ;;
        kiro)
            printf "在 Kiro 中激活该技能：\n"
            printf "  1. 在 Kiro 中打开你的项目。\n"
            printf "  2. 技能位于：\n"
            printf "     ${BOLD}${INSTALL_DIR}/SKILL.md${NC}\n"
            printf "  3. 用 / 调用或使用触发语句。\n"
            ;;
        trae)
            printf "在 Trae 中激活该技能：\n"
            printf "  1. 在 Trae 中打开你的项目。\n"
            printf "  2. 规则从以下路径加载：\n"
            printf "     ${BOLD}${INSTALL_DIR}/${SKILL_NAME}.md${NC}\n"
            printf "  3. 用触发语句或智能模式调用。\n"
            ;;
        goose)
            printf "在 Goose 中激活该技能：\n"
            printf "  1. 启动一个新的 Goose 会话。\n"
            printf "  2. 技能位于：\n"
            printf "     ${BOLD}${INSTALL_DIR}/SKILL.md${NC}\n"
            printf "  3. 说 「Use the ${SKILL_NAME} skill」 或使用触发语句。\n"
            ;;
        opencode)
            printf "在 OpenCode 中激活该技能：\n"
            printf "  1. 启动一个新的 OpenCode 会话。\n"
            printf "  2. 技能位于：\n"
            printf "     ${BOLD}${INSTALL_DIR}/SKILL.md${NC}\n"
            printf "  3. OpenCode 会自动读取 ~/.config/opencode/skills/。\n"
            ;;
        roo-code)
            printf "在 Roo Code 中激活该技能：\n"
            printf "  1. 在装了 Roo Code 的 VS Code 中打开项目。\n"
            printf "  2. 规则从以下路径加载：\n"
            printf "     ${BOLD}${INSTALL_DIR}/${SKILL_NAME}.md${NC}\n"
            printf "  3. 用 /orchestrator、/code 或触发语句。\n"
            ;;
        kilo-code)
            printf "在 Kilo Code 中激活该技能：\n"
            printf "  1. 在装了 Kilo Code 的 VS Code/JetBrains 中打开项目。\n"
            printf "  2. 规则从以下路径加载：\n"
            printf "     ${BOLD}${INSTALL_DIR}/${SKILL_NAME}.md${NC}\n"
            printf "  3. Kilo Code 会自动识别该规则。\n"
            ;;
        factory)
            printf "在 Factory Droid 中激活该技能：\n"
            printf "  1. 启动一个新的 Factory Droid 会话。\n"
            printf "  2. 技能位于：\n"
            printf "     ${BOLD}${INSTALL_DIR}/SKILL.md${NC}\n"
            printf "  3. 用 /${SKILL_NAME} 或 /droids 菜单调用。\n"
            ;;
        junie)
            printf "在 Junie 中激活该技能：\n"
            printf "  1. 在装了 Junie 的 JetBrains 中打开项目。\n"
            printf "  2. 指南从以下路径加载：\n"
            printf "     ${BOLD}${INSTALL_DIR}/guidelines.md${NC}\n"
            printf "  3. Junie 会自动加载指南。\n"
            ;;
        antigravity)
            printf "在 Antigravity 中激活该技能：\n"
            printf "  1. 打开你的项目。\n"
            printf "  2. 技能位于：\n"
            printf "     ${BOLD}${INSTALL_DIR}/SKILL.md${NC}\n"
            printf "  3. Antigravity 会自动读取 .agent/skills/。\n"
            printf "  注意：是 .agent/（单数），不是 .agents/（复数）。\n"
            ;;
        universal)
            printf "技能已安装到通用路径：\n"
            printf "  ${BOLD}${INSTALL_DIR}/SKILL.md${NC}\n\n"
            printf "读取 ~/.agents/skills/ 的工具（Codex CLI、Gemini CLI、\n"
            printf "OpenCode、Goose、Cline、Roo Code、Kilo Code）会自动发现它。\n"
            ;;
    esac

    printf "\n"
}

# ---------------------------------------------------------------------------
# 安装到单个平台
# ---------------------------------------------------------------------------
install_single() {
    detect_platform
    resolve_install_path
    install_files
    run_adapters
    generate_agents_md
    install_universal_secondary
    print_activation_instructions

    if $DRY_RUN; then
        info "试运行完成，未做任何更改。"
    else
        success "技能 "${SKILL_NAME}" 已成功安装到 ${PLATFORM}。"
    fi
}

# ---------------------------------------------------------------------------
# 安装到所有已探测平台（--all）
# ---------------------------------------------------------------------------
install_all() {
    detect_all_platforms
    info "正在安装到所有已探测平台：${ALL_PLATFORMS}"
    printf "%-40s\n" "----------------------------------------"

    installed_count=0
    first_non_agents_dir=""
    for plat in $ALL_PLATFORMS; do
        printf "\n"
        info "--- 正在安装：${plat} ---"
        PLATFORM="$plat"
        resolve_install_path
        install_files
        run_adapters
        generate_agents_md
        installed_count=$((installed_count + 1))
        # 记住第一个非 .agents/ 的安装目录，供创建通用符号链接
        if [ -z "$first_non_agents_dir" ]; then
            case "$plat" in
                codex|universal) ;;
                *) first_non_agents_dir="$INSTALL_DIR" ;;
            esac
        fi
    done

    # 从第一个非 .agents/ 安装创建通用符号链接
    if [ -n "$first_non_agents_dir" ]; then
        INSTALL_DIR="$first_non_agents_dir"
        install_universal_secondary
    fi

    printf "\n"
    if $DRY_RUN; then
        info "试运行完成，未做任何更改。"
    else
        success "技能 "${SKILL_NAME}" 已安装到 ${installed_count} 个平台。"
    fi
}

# ---------------------------------------------------------------------------
# 主流程
# ---------------------------------------------------------------------------
main() {
    printf "${BOLD}正在安装技能：${SKILL_NAME}${NC}\n"
    printf "%-40s\n" "----------------------------------------"

    parse_args "$@"
    validate_skill_md

    if $INSTALL_ALL; then
        install_all
    else
        install_single
    fi

    exit 0
}

main "$@"
