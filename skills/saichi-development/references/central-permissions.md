# Gateway 统一权限

## 职责

- **Gateway** 托管子系统权限登记、统一配置入口和权限下发。门户的「权限中心」打开 ERP IAM 管理界面。Gateway 校验应用准入，然后按当前员工和目标应用查询有效授权，随身份签发给对应子系统。
- **ERP IAM** 保存应用权限目录、角色、岗位和个人授权及审计。访问配置界面继续用 ERP 的管理权限。子系统的登记凭据只能提交本应用的权限清单。
- **子系统** 在权限配置侧只负责登记权限。业务后端验签并执行 Gateway 下发的权限和数据范围，检查实际记录归属及业务状态。迁移中的功能按各自切换状态走对应授权来源。

## 入口权限和数据范围

- 工作台根权限（例如 `#product_ops`）和工作台委派入口只控制准入。它们使用单独的授权复选框，入口清单不声明数据范围，权限中心不显示范围选择。授权入口时，功能权限仍逐项配置。
- 只有具体业务操作确实要区分可访问记录时，才为该权限设计和配置数据范围。例如 `training:records:@read:product_ops` 可限制为指定学员。列表、详情、统计、导出和写操作各自按对应权限约束实际记录。ERP 授权、Gateway 下发和业务后端校验使用同一个权限码。

## 权限树层级与菜单对齐

权限中心展示的权限树必须与目标工作台前端左侧导航（如 `navigation.ts` 与页面注册表）严格对齐，让管理员一眼看清每个功能按钮属于哪个分组板块、哪个具体菜单页面。

### 标准树层级

- **侧边栏含分组板块的工作台（四层）**：`工作台根节点（#<name>_ops）` → `导航分组节点（#<分组>:<name>_ops）` → `菜单页面节点（#<菜单>:<name>_ops）` → `功能动作节点（<资源路径>:@<动作>:<name>_ops）`。
- **侧边栏无分组板块的工作台（三层）**：`工作台根节点（#<name>_ops）` → `菜单页面节点（#<菜单>:<name>_ops）` → `功能动作节点（<资源路径>:@<动作>:<name>_ops）`。

### 注册红线

1. **禁止跳级平铺动作权限**：所有 `:@` 业务动作节点（含查看、新建、编辑、审批、导出、敏感字段明文查看、员工本人自助提交等）的 `parent` **必须**指向具体的「菜单页面节点」，严禁直接挂在工作台根节点（如 `#manager_ops`、`#finance_ops`）或导航分组节点（如 `#hr:manager_ops`）下。即使某个菜单页面当前只有 1 项受控动作（如「员工采购处理」「薪资发放看板」），也必须先声明菜单页面节点，再将动作挂在其下。
2. **禁止自造分组或错挂板块**：分组节点和菜单节点的层级归属、展示名称须与工作台左侧导航一致（`description` 写明对应的前端菜单名与路由路径）。严禁编造侧边栏不存在的分组，严禁将 A 分组下的菜单或动作挂到 B 分组下。
3. **禁止注册空壳菜单节点或拆分第四层页签目录**：无独立 RBAC 动作的公共首页、系统信息页、已废弃的本地权限页，或完全复用 ERP 主站鉴权且本应用内无受控子动作的页面（如人事工作台的「组织架构」「我的面试」），不注册空菜单节点；同一菜单页面内的多个 Tab（如考勤月报、异常、排班规则）统一挂在该菜单页面节点下，在动作 `name` / `description` 中区分页签，不再向下拆 `#` 目录（ERP 单应用目录上限为 `64` 条，含历史 `retired` 条目）。
4. **跨菜单页面动作归属**：新增独立菜单页须设计各自归属的菜单节点与动作码，不得把多个菜单页的写操作绑死在同一权限码上；迁移期确需跨两个页面复用的存量动作码（如人事台账与电子合同共用的 `hr:ledger:@edit:manager_ops`），挂在主归属菜单节点下，并在 `name` 和 `description` 中注明联动生效的关联页面，不得因此退回挂在分组节点下。

### 编码约束、鉴权语义与存量迁移

- **编码格式约束**：Gateway 与 ERP 按统一正则校验编码主体。导航分组节点与菜单页面节点统一使用 `#<标识>:<name>_ops`（小写字母开头，仅含小写字母、数字、`_`、`-`，**中间禁止写 `:#`**，层级关系完全通过 `parent` 字段表达，且 `#` 节点禁止声明 `scoped: true`）；菜单节点推荐带分组前缀（如 `#hr_attendance:manager_ops`、`#hr_recruit:manager_ops`）避免重名。动作节点使用 `<资源路径>:@<动作>:<name>_ops`（资源路径 1～4 段）。
- **前端联动与后端校验边界**：`#分组` 与 `#菜单` 节点用于 ERP 权限中心的目录折叠归类、角色/岗位视图按菜单批量全选，以及个人视图勾选动作时自动向上补齐上级入口（`ensureAncestors`）。**子系统后端 API 始终校验具体的 `:@` 动作权限码**，前端侧边栏按页面对应的有效动作权限（或页面准入接口）控制显隐；严禁仅凭 `#分组` / `#菜单` 节点放行受控接口，也严禁在存量目录补齐菜单节点升级时因历史授权尚未补勾中间 `#菜单` 节点而阻断已有动作权限。
- **存量平铺目录整改**：递增清单 `version`，新增 `#<菜单>:<name>_ops` 节点并将既有 `:@` 动作的 `parent` 改为对应菜单节点。保持动作 `code` 不变即可无损保留全部既有角色、岗位和个人授权；清空子节点引用后的冗余旧分组节点按生命周期依次登记 `deprecated` → `retired`。

### 正反例对照（以人事行政工作台 `saichi-manager-ops` 为例）

- **错误做法（禁止）**：在 `#hr:manager_ops`（「人事」）下未声明任何菜单页面节点，直接平铺员工台账、离职审核、考勤管理、招聘面试及本人考勤提交等 17 个按钮/动作，导致权限树中完全无法分辨权限归属哪个菜单页；同时凭空自造侧边栏不存在的 `#comp:manager_ops`（「薪酬」）顶层分组，并将前端位于「人事」分组下的「员工之家」（`/hr/staff-home`）权限 `admin:staffhome:@*` 错挂到 `#admin:manager_ops`（「行政」）下。
- **标准结构（对照 `frontend/src/components/layout/navigation.ts` 与 `frontend/src/pages/*/index.tsx`）**：

```text
#manager_ops（人事行政工作台）
├─ #hr:manager_ops（人事）
│  ├─ #hr_ledger:manager_ops（人事员工总台账 · /hr/ledger）
│  │  ├─ hr:ledger:@view:manager_ops（看员工台账（证件卡号打码））
│  │  ├─ hr:ledger:@edit:manager_ops（改员工台账、办入离职、电子合同）
│  │  ├─ hr:ledger:@deleted_view:manager_ops（看已停用员工档案）
│  │  └─ hr:ledger:@sensitive:manager_ops（看身份证、银行卡、手机号、住址明文）
│  ├─ #hr_staff_home:manager_ops（员工之家 · /hr/staff-home）
│  │  ├─ admin:staffhome:@manage:manager_ops（管员工之家）
│  │  └─ admin:staffhome:@seat_edit:manager_ops（调员工之家座位）
│  ├─ #hr_depart:manager_ops（离职审核 · /hr/depart）
│  │  ├─ hr:depart:@hr_approve:manager_ops（人事审核离职单）
│  │  ├─ hr:depart:@review:manager_ops（副总复核离职单）
│  │  └─ hr:depart:@approve:manager_ops（办理离职（停登录、移出组织架构、转微信号））
│  ├─ #hr_recruit:manager_ops（招聘面试 · /hr/recruit）
│  │  ├─ hr:recruit:@view:manager_ops（看招聘的人，scoped: true）
│  │  ├─ hr:recruit:@manage:manager_ops（招聘建档、约面、记结果）
│  │  ├─ hr:recruit:@private:manager_ops（看期望工资、谈薪原文、简历原件）
│  │  └─ hr:recruit:@decide:manager_ops（招人拍板，scoped: true）
│  └─ #hr_attendance:manager_ops（考勤管理 · /attendance）
│     ├─ hr:attendance:@view:manager_ops（看全员考勤）
│     ├─ hr:attendance:@rule:manager_ops（改考勤规则）
│     ├─ hr:attendance:@review:manager_ops（复核考勤异常）
│     ├─ hr:attendance:@settings:manager_ops（考勤设置（排班、节假日、请假））
│     ├─ attendance:exceptions:@submit:manager_ops（提交本人考勤异常）
│     └─ attendance:leave:@submit:manager_ops（提交本人请假申请）
├─ #admin:manager_ops（行政）
│  ├─ #admin_duty:manager_ops（值班管理 · /duty） → admin:duty:@*
│  ├─ #admin_purchase:manager_ops（员工采购处理 · /purchase/handle） → admin:purchase:@handle:manager_ops
│  └─ #admin_library:manager_ops（公司资料库 · /library） → admin:library:@*
└─ #payroll:manager_ops（工资）
   ├─ #payroll_sheet:manager_ops（薪资核算 · /payroll/sheet） → payroll:sheet:@*、payroll:gate:@manage:manager_ops
   ├─ #payroll_payout:manager_ops（薪资发放看板 · /payroll/payout） → payroll:payout:@view:manager_ops
   └─ #payroll_comp:manager_ops（薪酬方案与激励 · /payroll/compensation） → comp:plan:@edit:manager_ops、comp:bonus:@approve:manager_ops
```

## 开发与上线验收

- 为本次变更逐项列出权限码、所属工作台、导航分组、菜单页面（前端路由）、后端路由、数据范围和授权来源。列表、详情、统计、下载和写入按各自的动作检查。前端依据服务端结果显示入口和按钮。
- 修改对应工作台的版本化清单与后端权限检查，核对前端左侧导航层级、Gateway 的应用后缀校验、签名受众和 ERP 权限项的父节点链（确认动作节点挂在具体菜单页面节点下，而非直接挂在根节点或分组节点下）。首次接入时检查启动登记和重试、未授权请求及撤权后的同会话访问。
- 发布后打开 ERP 权限中心核对登记结果及树状菜单归属。迁移既有功能时先核对有效授权及现有访问范围，再启用 Gateway 下发和工作台校验。验收记录分别写明已登记的权限、已生效的权限和仍使用原校验的功能。
- 切换前逐项核对现有角色、岗位、个人授权、委派入口和历史默认放行。按员工及操作比较实际范围，明确记录计划改变的访问。验证 ERP 授权和撤权在同一登录会话生效后，关闭子系统的本地授权入口和写接口。
- 生产切换验收和回滚窗口结束后，移除子系统本地权限配置页面、写入与读取实现、旧权限码映射和开关，并归档历史授权和审计。业务后端继续验证 Gateway 签名、业务记录归属及处理状态。

## 新增和变更

1. 在子系统代码声明稳定权限码、中文名称、说明、父节点和当前状态。动作码使用 `<资源路径>:@<动作>:<name>_ops`，分组码与菜单码均使用 `#<标识>:<name>_ops`，例如 `quotes:@read:product_ops`、`#pricing:product_ops` 和 `#quotes:product_ops`。资源、动作和标识使用小写英文字母开头，可包含小写字母、数字、下划线和短横线。动作沿用已有的 `read`、`create` 等词。中文显示名用于权限中心展示。按「工作台根 → 导航分组（如有）→ 菜单页面 → 功能动作」逐级设置 `parent`，禁止将动作码直接挂在工作台根节点或分组节点下。
2. 程序启动时用独立服务凭据向 Gateway 发送带整数版本的清单，遇到暂时性故障在后台重试。Gateway 根据请求域名和登记凭据确定应用及其固定后缀，注册、更新、弃用和停用均校验编码格式与归属。产品只可登记以 `:product_ops` 结尾的编码。ERP 复核并在同一事务写入目录及审计。完全相同的版本可重复提交，版本冲突或过期返回 `409`。
3. 新权限注册后出现在 ERP 权限中心。管理员可以按角色、岗位或个人授权。全局超管和已接入的现任部门负责人按当前身份和所属应用获得授权。
4. 改名称、说明或同应用内的父节点可沿用权限码。操作含义或范围发生变化时登记新权限码，由管理员审查授权变更。
5. 退役时显式登记 `deprecated`。已有授权继续执行，ERP 拒绝在角色、岗位或个人授权配置中新增该权限项。旧实例和调用方退出后，由子系统显式提交 `retired`，ERP 停止签发该权限并保留历史授权与审计。省略的条目保持当前状态。恢复停用能力时用新的权限码重新授权。

## 注册接口

产品工作台使用产品域名下的 `POST /internal/v1/permission-catalog/register`，请求头为 `Content-Type: application/json` 和 `Authorization: Bearer <应用登记凭据>`。其他子系统迁移时，在 Gateway 和 ERP 登记各自的应用、唯一的 `<name>_ops` 后缀、权限树入口及专用凭据。相同的资源和动作在不同子系统有各自的权限码，例如 `reports:@read:product_ops` 与 `reports:@read:finance_ops`。

财务、人事行政、运营、销售和经营看板在各自的 Gateway 域名下使用同一接口。授权管理员在 **ERP 主站 → 权限中心**（`/permission`）按工作台配置角色、岗位和个人的授权与撤权。ERP 保存业务权限的有效授权，子系统只登记目录并在业务接口执行鉴权。

```json
{
  "version": 8,
  "entries": [
    {
      "code": "#pricing:product_ops",
      "name": "产品与定价",
      "description": "产品工作台左侧导航「产品与定价」分组板块。",
      "parent": "#product_ops",
      "state": "active"
    },
    {
      "code": "#quotes:product_ops",
      "name": "报价中心",
      "description": "进入「报价中心」菜单页（/quotes），承载报价查看与新建权限。",
      "parent": "#pricing:product_ops",
      "state": "active"
    },
    {
      "code": "quotes:@read:product_ops",
      "name": "查看报价记录",
      "description": "查看产品工作台的全部报价记录。",
      "parent": "#quotes:product_ops",
      "state": "active"
    },
    {
      "code": "quotes:@create:product_ops",
      "name": "新建报价记录",
      "description": "在产品工作台新建报价记录。",
      "parent": "#quotes:product_ops",
      "state": "active"
    }
  ]
}
```

成功返回 `200` 和 `{"version": 8, "changed": true}`。同版本同内容重试返回 `changed: false`。应用应核对确认版本。凭据无效返回 `401`，版本冲突返回 `409`，清单格式或条目校验不通过返回 `400` 或 `422`。权限码格式或后缀错误时，Gateway 返回 `422` 与 `invalid_permission_code`，响应的 `required_suffix` 给出本应用后缀。权限服务暂时不可用返回 `503`。

> 下方各节为早期分批接入的历史版本记录（当时曾将动作临时直挂在工作台根或分组节点下）；新增权限或整理目录时一律按上文「权限树层级与菜单对齐」执行，不得再沿用早期平铺挂法。

## 下发和验收

- 产品试点的「查看报价记录」和「新建报价记录」作为独立操作挂在权限中心的「产品工作台」节点（`#product_ops`）下。管理员可以分别授权。产品工作台的入口权限负责应用准入。
- Gateway 在查询会话、读取报价、新建报价和读取工作台总览时，按当前员工查询 ERP 并签发 `product_permissions`。产品后端按 Gateway 的 Ed25519 签名、`aud=product`、员工 ID 和有效期验证凭证。浏览器会话接口只返回渲染所需的可见性结果。
- 签名载荷中的 `product_permissions` 示例为 `{"quotes:@read:product_ops":["all"]}`。空对象表示本次已核验且没有有效授权。试点的报价权限只接受 `all`。其他业务接入时先定义对象范围及查询方式，再增加支持的范围。
- 每次读取或创建报价重新确认对应权限。目录未登记或依赖异常返回 `503`，已核权且缺权限返回 `403`，无效登录凭证返回 `401`。总览仅向有读取权限的账号展示报价统计。授权和撤权由 ERP 管理，管理员变更后无需重新登录。
- 验收至少覆盖注册重试、旧版本提交、弃用与停用、已授权和未授权账号、停用账号、跨应用凭证、撤权后同会话重试、鉴权依赖故障和直接访问后端。
- 报价试点上线先发布 ERP，再发布支持新编码的 Gateway 和产品工作台。确认版本 3 的权限清单已登记，在 ERP 权限中心核对读取和创建的访问人并分别授权，再开启两端试点开关。已有试点报价授权在版本 3 登记时随权限码迁移，权限 ID 保持原值。产品本地权限页在开关启用后隐藏两项报价权限。生产操作参数见 `saichi-gateway/docs/architecture/subsystem-rbac.md`。

## 其他工作台首批接入

| ERP 权限树 | 权限码 | 受保护接口 |
| --- | --- | --- |
| 财务工作台 | `vouchers:@read:finance_ops` | `GET /api/v1/vouchers`、`GET /api/v1/dashboard/overview` |
| 人事行政工作台 | `attendance:exceptions:@submit:manager_ops` | `POST /api/v1/attendance/my-exceptions`、`POST /api/v1/attendance/my-exceptions-with-attachments` |
| 运营工作台 | `acquisition:dashboard:@read:operation_ops` | `GET /api/v1/dashboards/acquisition/shops`、`GET /api/v1/dashboards/acquisition/view` |
| 销售工作台 | `worklist:@read:sales_ops` | `GET /api/customers/worklist` |
| 经营看板 | `sales:dashboard:@read:dashboard_ops` | `GET /api/v1/sales` |

Gateway 对启用的工作台在转发业务 API 时将 ERP 授权签入 `workbench_business_permissions`，例如 `{"worklist:@read:sales_ops":["all"]}`。子系统继续执行员工身份、业务状态、本人或团队范围检查。财务入口委派仍要求 ERP 凭证权限，人事考勤只允许员工为本人提交，经营看板保留账号限制。ERP 未授予本动作返回 `403`，有效权限表缺失时受控接口返回 `503`。

配置顺序和开关见 `saichi-gateway/docs/architecture/subsystem-rbac.md`。高管工作台沿用 ERP 身份与岗位授权，待生产入口完成交接后，按管理业务的动作与范围接入统一登记。基础工具仓库提供部署脚本，新增面向员工的业务服务时再登记该服务的权限。

## 版本 2 新增权限

财务、人事行政、运营和销售的程序用版本 2 登记清单。原权限码和授权继续有效，新增权限可在 ERP 对应工作台节点下分别授权。权限覆盖下表中的工作台接口。

| ERP 权限树 | 权限码 | 受保护接口 |
| --- | --- | --- |
| 财务工作台 | `vouchers:@create:finance_ops` | `POST /api/v1/vouchers/create` |
| 财务工作台 | `vouchers:@update_status:finance_ops` | `POST /api/v1/vouchers/status` |
| 人事行政工作台 | `attendance:leave:@submit:manager_ops` | `POST /api/v1/attendance/my-leave-requests` |
| 运营工作台 | `product:dashboard:@read:operation_ops` | `GET /api/v1/dashboards/product/table` |
| 运营工作台 | `sales:dashboard:@read:operation_ops` | `GET /api/v1/dashboards/sales/table`、`GET /api/v1/dashboards/sales/overview` |
| 销售工作台 | `worklist:@tick:sales_ops` | `POST /api/customers/worklist/tick` |
| 销售工作台 | `worklist:@manage:sales_ops` | `GET /api/customers/worklist/items`、`POST /api/customers/worklist/item` |

- 财务凭证查看、录入和状态变更可分别授予。工作台入口委派仍为凭证只读。处理台账上已有的凭证时，为该员工同时配置查看和状态变更。
- 请假和清单勾选继续由工作台使用当前员工身份写入。运营看板仍使用 ERP 判定数据和金额范围。销售清单维护启用统一权限后由 ERP 配置，切换上线前须把确认继续拥有维护权限的员工或角色录入 ERP。同一清单页面仍按原规则限制代理视角、他人和团队数据。
- 验收版本 2 注册结果和各项授权后再启用相应工作台的校验。Gateway 沿用已有下发字段，新增动作时由子系统发布自己的清单及后端鉴权规则。

## 产品型号和财务费用权限

产品工作台使用版本 4 登记型号权限，财务工作台使用版本 3 登记费用权限。管理员在 **ERP 主站 → 权限中心**（`/permission`）进入对应工作台，分别为角色、岗位或个人授权。清单继续包含已登记的报价和凭证权限。

| ERP 权限树 | 权限码 | 受保护接口 |
| --- | --- | --- |
| 产品工作台 | `models:@read:product_ops` | `GET /api/v1/catalog/models`、`GET /api/v1/catalog/series`、`GET /api/v1/catalog/series/:id` |
| 产品工作台 | `models:@create:product_ops` | `POST /api/v1/catalog/models/create` |
| 产品工作台 | `models:@update:product_ops` | `POST /api/v1/catalog/models/update` |
| 产品工作台 | `models:@delete:product_ops` | `POST /api/v1/catalog/models/delete` |
| 财务工作台 | `expenses:@read:finance_ops` | `GET /api/v1/expenses` |
| 财务工作台 | `expenses:@create:finance_ops` | `POST /api/v1/expenses/create` |
| 财务工作台 | `expenses:@update_status:finance_ops` | `POST /api/v1/expenses/status` |

- 产品总览仅向有型号读取权限的账号返回 `modelCount` 和 `seriesCount`。供应商原始价格和系列维护继续由产品工作台的本地权限控制，系列详情仍执行原有的价格脱敏。
- 财务总览沿用凭证读取条件，其中 `pendingExpenseCount` 还要求费用读取权限。费用状态权限控制审批及确认付款状态的更新。财务入口委派沿用现有范围。
- 产品型号开关独立于报价。财务费用沿用财务统一权限开关。登记后先在 ERP 核对目录并完成授权，再按 Gateway 协作契约启用鉴权。财务统一权限已启用的环境，可先启动版本 3 实例完成登记，待 ERP 完成费用授权后再将业务流量切到新版。

## 产品工作台总览、出图和素材

版本 5 保留报价和型号权限，新增下列操作。ERP 授权以原业务范围为准，工作台继续核验实际记录。

| 权限码 | 工作台接口 |
| --- | --- |
| `overview:@read:product_ops` | `GET /api/v1/dashboard/overview` |
| `cad:jobs:@read:product_ops` | 出图任务、历史和成品，选型参数及只读选型查询 |
| `cad:jobs:@manage:product_ops` | 建任务、重试、维护客户与发送状态 |
| `assets:@read:product_ops` | 素材列表、查询、预览和下载 |
| `assets:@manage:product_ops` | 素材导入和删除 |

上线前核对原角色和员工的有效授权。启用后在 ERP 配置这五项，产品本地权限页隐藏对应操作。全员出图和图纸入口继续执行原有员工和记录范围规则。产品学习中的学员范围须按学员 ID 迁移并验证访问名单。

## 产品工作台完整迁移

版本 6 的设计覆盖供应商价格、RV 计算、系列维护、知识发布、培养命题、学员管理和模拟销售考场配置。完整准入仍使用 `#product_ops`，原有限委派使用 `#delegated_entry:product_ops`。委派账号只能执行其已获授权的产品业务动作。

完整切换后，ERP 管理员在「权限中心 → 人员 → 产品学员范围」逐项选择指定学员。培养派发、结业阅卷、总评和答题记录使用独立权限码。Gateway 在 `product_permissions` 中用 `learner:<员工 ID>` 下发指定范围，用 `all` 表示全部可处理学员。工作台按操作读取范围，并继续验证在培状态、现有师徒关系和数据归属。角色或岗位的全部学员授权覆盖同一操作的指定学员授权。

切换前用产品仓库的 `cmd/product-permission-export` 获取只读快照，与 ERP 中拟生效的入口及操作授权对照。核对差异后启用两端开关。产品旧权限页保留 ERP 入口供旧链接使用。本地角色和个人授权配置、委派写接口以及旧权限运行代码按上述验收与清理步骤处理。
