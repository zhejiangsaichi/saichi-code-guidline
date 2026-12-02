# 组织架构唯一延伸铁律（2026-12-02 潘总定，全仓强制）

公司所有系统的部门、小组、岗位、负责人、上下级汇报与审批链、团队数据范围、业务名单，**唯一权威源是 ERP 组织架构**（`mgmt_org_*` / `org_chart`）。任何新建或修改页面、接口、单据、定时任务与权限规则，必须严格遵守以下硬约束。

## 一、唯一权威源与读取路径

| 场景 | 必须使用的权威接口/底座 | 严禁的做法 |
| --- | --- | --- |
| 主站 ERP（`saichi-platform`） | `modules/management_board/org_chart.py`、`org_store.py`、`modules/rbac/org_scope.py`、`modules/rbac/positions.py` | 自建人员分组表、读旧账号 `department`/`job_title` 当组织依据 |
| 统一网关（`saichi-gateway`） | `gateway_read.*` 组织席位视图与快照、`/api/v1/company-directory` | 用环境变量写死管理员员工 ID 列表 |
| 人事行政工作台（`saichi-manager-ops`） | `internal/orgseat`（对齐 `org_chart.model` 的 `user_id`）、`hr_employees`（`org_locked=1` 跟随组织架构） | 只读钉钉头衔猜岗位、调岗后静默沿用旧薪酬/考勤岗位 |
| 管理工作台与其他业务工作台 | Gateway 签发的席位/团队范围凭证、`GET /api/v1/company-directory`、受控组织 RPC | 在代码、JSON 规则、单据模板里写死员工姓名或部门数量 |

## 二、四条硬禁令（CI 自动门禁直接拦截）

1. **严禁写死真人员工姓名或固定工号**：生产代码、SQL、HTML/React 模板、错误提示文案、异常派单规则、单据签字栏中，严禁写死真人员工姓名（如负责人、审批人、复核人姓名）或写死员工 `user_id`。单据签字与默认责任人一律按组织架构席位键（如 `boss`、`vp`、`supply`、`tech`、`sales_manager_trial`、`sales_manager`、`hr_admin`、`finance_ops`、`warehouse`、`acquire`）动态读取；测试夹具统一使用 `测试老板`、`测试主管`、`测试甲` 等明显假名。
2. **严禁新增环境变量人名/工号白名单**：禁止新增 `*_MANAGERS`、`*_EDITORS`、`*_APPROVERS`、`*_USERS` 类环境变量名单，一律走统一权限中心岗位授权或组织架构席位判断。
3. **严禁新建以姓名为主键或外键的业务表**：所有新表与新接口必须绑定稳定整数 `user_id`（`website_user_id` / `employee_id`），`name` 仅作展示冗余；解析同名账号时，若存在唯一启用账号（忽略历史已停用旧账号），必须准确绑定该启用账号的 `user_id`，严禁因历史停用同名记录把在职员工 `user_id` 置空。
4. **严禁写死部门数、小组数或岗位方案数**：任何看板、考核、报表严禁编写 `len(Departments) != 9`、`len(Items) != 19` 等固定数量校验或静态枚举拦截，组织架构增减部门、拆分小组、新增岗位方案后下游页面必须自动兼容。

## 三、组织变动联动与交接期契约

1. **调岗必联动、有参必提醒**：
   - 能直接跟随的字段（员工台账部门/岗位、工资档案岗位展示、汇报上级、工作台负责人权限、团队数据范围、晚间值班默认池）在组织架构保存后自动同步。
   - 确需人工核定金额、班次或单据前缀的模块（**薪酬定岗定档 `comp_person_levels`、考勤排班 `attendance_employee_assignment_versions`、ERP 录单业务归属、合同经办人**），后端必须实时对比员工当前组织架构部门/岗位与已绑定记录；一旦不一致，必须在对应页面顶部显式展示**「调岗待确认」**提醒并给出新岗位建议，绝不允许静默按旧岗位算薪、排班或派单。
2. **支持交接期协同与兼任一致授权**：
   - 主管或组长调任新部门负责人期间，可通过组织架构「交接期协同」（`mgmt_org_handovers`）保留原部门协同与团队数据范围，不影响原部门安排新主管到岗；人事台账主岗位与主考核席位按新落位实岗计算，不重复计人头。
   - 兼任负责人（`concurrent=True`）与交接期协同人员在主站 RBAC、网关准入与子系统 `orgseat` 中统一享有对应部门的岗位权限与下属数据范围，跨系统口径必须一致。

## 四、提交与发版前必跑自动检查

修改任何业务仓库后、提 PR 或发版前，除运行本仓单测外，必须运行组织架构权威源守卫检查（各仓单测已内置，也可直接调用本规范自带脚本检查本次改动）：

```bash
python3 ~/.agents/skills/saichi-development/scripts/check_org_authority.py --repo .
```
