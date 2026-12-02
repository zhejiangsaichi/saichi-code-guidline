---
name: saichi-development
description: 在赛齿 ERP、Gateway 和各工作台实现或评审代码、设计权限与存储、测试和发版时使用。覆盖 Go + React、RBAC、SQL、持久化、质量验证与 main 合入。
---

# 赛齿开发规范

- 每个开发、评审或发版任务首次使用本 Skill 时，先用 Bash 运行与本文件同目录下的 `scripts/sync.sh`，Codex 传 `codex`，Claude Code 传 `claude`。成功后重新读取已安装的 `SKILL.md` 和该任务的规范。同步失败时明确告知用户当前读取的是本地版本，按项目规定处理依赖最新规范的操作。
- 开工先读目标仓库的 `AGENTS.md` 及其引用，确认业务归属、验收目标和现有实现。现有技术栈、跨仓契约及发布门禁按对应仓库执行。
- 代码设计、Go、React、HTTP 接口与测试，读取[开发与验证](references/development.md)。
- 角色、菜单、受限 API、数据范围、组织映射或凭证，读取[子系统 RBAC](references/authorization.md)。按其中的入口核对 ERP、Gateway 与目标服务。
- 新增、更新、停用或迁移子系统权限时，先读[Gateway 统一权限](references/central-permissions.md)，核对前端导航菜单层级（工作台 → 分组板块 → 菜单页面 → 功能动作）、权限码归属、启动登记、ERP 授权和后端验签。
- 读取员工、组织或 ERP 所属数据，先读[跨系统数据获取](references/data-access.md)，确认权威源和调用方式。
- SQL、迁移、缓存、附件、导入或定时任务，读取[数据库与持久化](references/data.md)。
- 合入主线、镜像交付、回滚或清理分支，读取[合入与 CI/CD](references/release.md)。

交付前核对 diff 与需求，运行目标仓库适用的验证。汇报实际跑过的检查、未验证项和有影响的兼容或部署事项。
