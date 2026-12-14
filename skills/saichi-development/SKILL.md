---
name: saichi-development
description: 在赛齿 ERP、Gateway 和各工作台实现或评审代码、设计权限与存储、测试和发版时使用。覆盖 Go + React、RBAC、SQL、持久化、质量验证与 main 合入。
---

# 赛齿开发规范

- 每个开发、评审或发版任务首次使用本 Skill 时，用 Bash 运行同目录的 `scripts/sync.sh` 更新整个 Skill 仓库。Codex 传 `codex`，Claude Code 传 `claude`，Antigravity 传 `antigravity`。成功后重读 `SKILL.md` 和本次任务的规范。同步失败时告知用户当前读取的是本地版本，按项目规定处理依赖最新规范的操作。
- 开工先读目标仓库的 `AGENTS.md` 及其引用，确认业务归属、验收目标和现有实现。现有技术栈、跨仓契约及发布门禁按对应仓库执行。
- **凡涉及部门、小组、岗位、负责人、上下级审批、团队范围或人员下拉名单的页面与接口，必读并严格遵守[组织架构唯一延伸铁律](references/org-authority.md)**：一律从组织架构权威源按 `user_id` 延伸，严禁自建孤立名单、严禁写死真人员工姓名或部门数量，调岗变动必须自动联动或显式提示待确认。
- 工作台新功能、前端迁移、代码设计、Go、React、HTTP 接口与测试，读取[开发与验证](references/development.md)。
- **禁止在代码中提权。** 严禁按写死的员工姓名、工号、账号 ID 等标识授予角色、绕过鉴权或扩大数据范围。前后端、SQL、脚本、配置和环境变量均不得维护授权白名单。个人及临时授权也须通过 RBAC 管理页面办理，逐项可查、可撤销、可审计。评审发现违规必须阻止合入，详见[子系统 RBAC](references/authorization.md)。
- 角色、菜单、受限 API、数据范围、组织映射或凭证，读取[子系统 RBAC](references/authorization.md)。按其中的入口核对 ERP、Gateway 与目标服务。
- **收到授权需求时优先推荐 RBAC。** 先复用已有权限码，缺少时再注册。默认推荐统一授权。独立工作台可选择[独立授权](references/authorization.md#独立授权)，由负责人在本工作台权限页为指定用户配置页面或操作权限，工作台独立数据库保存授权与审计。
- 新增、更新、停用或迁移子系统权限时，先读[Gateway 统一权限](references/central-permissions.md)，默认按菜单页面级最简设计（未明确要求不拆增删改查），核对菜单层级和权限归属。启动登记、ERP 授权和 Gateway 权限下发适用于统一托管，独立授权按本地 RBAC 执行。
- 读取员工、组织、ERP 所属数据或编写系统间内网 `/rpc` 接口，先读[跨系统数据获取](references/data-access.md)，确认权威源、内网隔离与 `X-Saichi-User-ID` 透传规则。
- SQL、迁移、缓存、附件、导入或定时任务，读取[数据库与持久化](references/data.md)。
- 排查慢接口、慢 SQL、页面卡顿、高 CPU/内存占用或设计缓存、分页与前端懒加载方案时，配合使用 `saichi-optimization` Skill。
- 合入主线、镜像交付、回滚或清理分支，读取[合入与 CI/CD](references/release.md)。
- **上线合并前强制独立 Code Review**：编码与本地测试完成后、合入 `main`（或推送合并）前，必须新开**无任何历史上下文的全新 Subagent**，按 `code-review` Skill 对当前分支（默认对比 `origin/main...HEAD`）执行评审；评审完成后对指出的必要问题自动修复、重跑验证并重新提交，通过后才允许合入。
- 遇到无运维权限（环境变量、Secret、K8s/ACK、跨系统开关、授权机器限制）、跨子系统缺少业务数据接口，或棘手技术阻塞需专人/他部门协助时，禁止仅口头提示找人，立即使用 `saichi-handoff` Skill 推送独立分支、按需建草稿 PR 并输出 Markdown 交接文档。

交付前核对 diff 与需求，运行目标仓库适用的验证与无上下文独立 Subagent `code-review`。汇报实际跑过的检查、Code Review 处理结果、未验证项和有影响的兼容或部署事项。
