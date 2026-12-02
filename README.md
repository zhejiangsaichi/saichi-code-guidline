# 赛齿开发规范

赛齿项目统一维护编码、权限、数据、性能优化、代码评审、测试、发版与协同交接规范。Codex、Claude Code 和 Antigravity 共用本仓库的 [`saichi-development` Skill](skills/saichi-development/SKILL.md)（开发与发版规范）、[`code-review` Skill](skills/code-review/SKILL.md)（无上下文独立 Subagent 双轴代码评审）、[`saichi-optimization` Skill](skills/saichi-optimization/SKILL.md)（网站与后端性能优化）和 [`saichi-handoff` Skill](skills/saichi-handoff/SKILL.md)（无运维权限、跨部门接口或疑难卡点协同交接）。项目的业务归属、技术栈例外、环境、接口契约和发布门禁由各自仓库维护。

## 一键安装或更新

准备 Git、GitHub CLI 和对此私有仓库有读取权限的 GitHub 账号。首次使用先运行 `gh auth login`。在 macOS / Linux 的终端或 Windows 的 **Git Bash** 中整段执行。

```bash
(
  set -e
  saichi_skill_tmp="$(mktemp -d)"
  trap 'rm -rf -- "$saichi_skill_tmp"' EXIT
  git -c 'credential.https://github.com.helper=' \
    -c 'credential.https://github.com.helper=!gh auth git-credential' \
    clone --depth 1 --branch main https://github.com/zhejiangsaichi/saichi-code-guidline.git "$saichi_skill_tmp/guidelines"
  bash "$saichi_skill_tmp/guidelines/scripts/install-skills.sh"
)
```

命令会克隆最新的 `main`，自动安装三份 Skill，并清理临时克隆。更新时重复执行即可。同名的独立安装会被保留，脚本会报告需要检查的路径。

已配置 GitHub SSH 的成员可以将上述三行 `git` 命令替换为 `git clone --depth 1 --branch main git@github.com:zhejiangsaichi/saichi-code-guidline.git "$saichi_skill_tmp/guidelines"`。

| 工具 | 默认安装目录 | 在会话中调用 |
| --- | --- | --- |
| Codex | `~/.agents/skills/<skill-name>/SKILL.md` | `$saichi-development` / `$code-review` / `$saichi-optimization` / `$saichi-handoff` |
| Claude Code | `~/.claude/skills/<skill-name>/SKILL.md` | `/saichi-development` / `/code-review` / `/saichi-optimization` / `/saichi-handoff` |
| Antigravity | `~/.gemini/config/skills/<skill-name>/SKILL.md` | `/saichi-development` / `/code-review` / `/saichi-optimization` / `/saichi-handoff` |

Claude Code 设置了 `CLAUDE_CONFIG_DIR` 时，脚本使用该目录下的 `skills/`。安装后可在新会话验证，Codex 未显示时重启客户端。安装仅作用于运行命令的电脑或执行环境。团队成员需要各自在所用环境安装。参见 [Codex Skill 文档](https://learn.chatgpt.com/docs/build-skills)、[Claude Code Skill 文档](https://code.claude.com/docs/en/skills)和 [Antigravity Skill 文档](https://antigravity.google/docs/skills)。

已有克隆时，可先将本地检出更新到需要的版本，再从仓库根目录运行 `bash scripts/install-skills.sh`。只装其中一个时使用 `bash scripts/install-skills.sh codex`、`bash scripts/install-skills.sh claude` 或 `bash scripts/install-skills.sh antigravity`。

## 协同开发时同步规范

已有旧版 Skill 的同事先重新执行一次上面的安装命令。之后各工具在每个开发、评审或发版任务首次使用 Skill 时，会运行相应的同步命令，读取共享仓库最新 `main`。有更新时刷新当前工具的副本，内容一致时直接使用已安装版本。可以根据末尾输出的 Git 提交号核对版本。

手动同步也可以使用下面的命令。私有仓库使用现有的 GitHub CLI 登录或 SSH 权限。连接或认证失败时，脚本返回失败并保留本地规范。

```bash
bash "$HOME/.agents/skills/saichi-development/scripts/sync.sh" codex
bash "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills/saichi-development/scripts/sync.sh" claude
bash "$HOME/.gemini/config/skills/saichi-development/scripts/sync.sh" antigravity
```

## 按任务查规范

| 任务 | 对应规范 |
| --- | --- |
| 写 Go 或 React、改接口、补测试 | [开发与验证](skills/saichi-development/references/development.md) |
| 加菜单、改角色、配置审批人或设置例外权限 | [子系统 RBAC](skills/saichi-development/references/authorization.md) |
| 读取跨系统数据或编写内网 `/rpc` 接口 | [跨系统数据获取](skills/saichi-development/references/data-access.md) |
| 写 SQL、迁移、缓存、上传或调度 | [数据库与持久化](skills/saichi-development/references/data.md) |
| 排查慢接口/慢 SQL、治理卡顿、优化缓存与前端懒加载 | [赛齿网站性能优化](skills/saichi-optimization/SKILL.md) |
| 合入前双轴代码评审（规范 + 需求） | [Code Review](skills/code-review/SKILL.md) |
| 合入 main、GitHub Actions 自动交付、回滚或清理分支 | [合入与 CI/CD](skills/saichi-development/references/release.md) |
| 缺运维权限、跨部门缺数据接口或遇技术卡点需协同 | [赛齿协同交接](skills/saichi-handoff/SKILL.md) |

交给 Agent 开发时写明业务场景、操作人和期望结果。验收时沿实际入口操作一次，核对结果保存、权限边界及失败反馈，同时查看 Agent 报告中实际运行的检查。子系统常规改动满足合入条件时可快进合入 `main`。合入已有 PR 后清理已合并且无人使用的任务分支。

## 给项目接入

在项目根 `AGENTS.md` 增加下列段落。Claude Code 用 `CLAUDE.md` 中的 `@AGENTS.md` 加载同一入口。保留已有的项目规则和 Claude 专用内容。

> 开发、评审或发版前检查并使用 `saichi-development` Skill，缺失时按 [saichi-code-guidline 的 README.md](https://github.com/zhejiangsaichi/saichi-code-guidline#一键安装或更新) 安装。

规范正文和 Skill 引用同一套 Markdown 文件。公共规则在此仓库更新，具体业务和部署口径由所属项目维护。
