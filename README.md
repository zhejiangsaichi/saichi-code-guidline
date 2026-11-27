# 赛齿开发规范

赛齿项目统一维护编码、权限、数据、测试与发版规范。Codex 和 Claude Code 使用同一个 [`saichi-development` Skill](skills/saichi-development/SKILL.md)。项目的业务归属、技术栈例外、环境、接口契约和发布门禁由各自仓库维护。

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

命令会克隆最新的 `main`，自动安装两份 Skill，并清理临时克隆。更新时重复执行即可。同名的独立安装会被保留，脚本会报告需要检查的路径。

已配置 GitHub SSH 的成员可以将上述三行 `git` 命令替换为 `git clone --depth 1 --branch main git@github.com:zhejiangsaichi/saichi-code-guidline.git "$saichi_skill_tmp/guidelines"`。

| 工具 | 默认安装路径 | 在会话中调用 |
| --- | --- | --- |
| Codex | `~/.agents/skills/saichi-development/SKILL.md` | `$saichi-development` |
| Claude Code | `~/.claude/skills/saichi-development/SKILL.md` | `/saichi-development` |

Claude Code 设置了 `CLAUDE_CONFIG_DIR` 时，脚本使用该目录下的 `skills/`。安装后可在新会话验证，Codex 未显示时重启客户端。安装仅作用于运行命令的电脑或执行环境。团队成员需要各自在所用环境安装。参见 [Codex Skill 文档](https://learn.chatgpt.com/docs/build-skills)和 [Claude Code Skill 文档](https://code.claude.com/docs/en/skills)。

已有克隆时，可先将本地检出更新到需要的版本，再从仓库根目录运行 `bash scripts/install-skills.sh`。只装其中一个时使用 `bash scripts/install-skills.sh codex` 或 `bash scripts/install-skills.sh claude`。

## 按任务查规范

| 任务 | 对应规范 |
| --- | --- |
| 写 Go 或 React、改接口、补测试 | [开发与验证](skills/saichi-development/references/development.md) |
| 加菜单、改角色、配置审批人或设置例外权限 | [身份与授权](skills/saichi-development/references/authorization.md) |
| 写 SQL、迁移、缓存、上传或调度 | [数据库与持久化](skills/saichi-development/references/data.md) |
| 合入 main、发布、回滚或清理任务分支 | [合入与发版](skills/saichi-development/references/release.md) |

交给 Agent 开发时写明业务场景、操作人和期望结果。验收时沿实际入口操作一次，核对结果保存、权限边界及失败反馈，同时查看 Agent 报告中实际运行的检查。子系统常规改动满足合入条件时可快进合入 `main`。合入已有 PR 后清理已合并且无人使用的任务分支。

## 给项目接入

在项目根 `AGENTS.md` 增加下列段落。Claude Code 用 `CLAUDE.md` 中的 `@AGENTS.md` 加载同一入口。保留已有的项目规则和 Claude 专用内容。

> ## 赛齿共享开发规范
>
> 进行开发、评审或发版前，检查当前工具是否已发现 `saichi-development`，或检查个人技能目录中的 `saichi-development/SKILL.md`。Codex 使用 `~/.agents/skills/`，Claude Code 使用 `${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills/`。缺失时执行 [saichi-code-guidline 的 README 安装命令](https://github.com/zhejiangsaichi/saichi-code-guidline#一键安装或更新)。随后读取 Skill 和当前任务对应的规范，同时执行本仓库的业务约束与发布门禁。

规范正文和 Skill 引用同一套 Markdown 文件。公共规则在此仓库更新，具体业务和部署口径由所属项目维护。
