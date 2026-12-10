# 子系统如何获取跨系统数据

> 硬性前置约束：任何涉及部门、小组、岗位、负责人、上下级与业务参与人名单的功能，必须遵守 [组织架构唯一延伸铁律](org-authority.md)，严禁新建孤立名单表或在代码中写死员工姓名。

| 需要的数据 | 权威来源 | 子系统接入方式 |
| --- | --- | --- |
| 当前登录员工的账号和应用准入 | ERP 身份数据与当前会话 | 后端读取 Gateway 签发并验证后的身份上下文。界面展示使用项目现有的同源身份接口。 |
| 角色授权时供选择的员工账号与姓名 | ERP 在职员工账号 | 复用该应用经 Gateway 鉴权的员工目录，按应用和用途返回最少字段。新接入按产品工作台模式与 Gateway 约定同源接口。 |
| 公司员工名单和当前组织树 | ERP 员工账号与当前组织架构、人事在职台账 | 子系统页面按需调用本域 `GET /api/v1/company-directory`。 |
| 用于授权的任职和负责人资格 | ERP 当前有效岗位与授权 | ERP 向 Gateway 发布资格，Gateway 写入应用专属的签名凭证。业务数据继续按所属域的权限查询。 |

## 公司人员和组织目录

财务、人事行政、运营、产品、销售和经营看板通过顶部「人员与组织」打开本域 `/company-directory`。该页面使用当前工作台会话调用同域 `GET /api/v1/company-directory`，可搜索人员或浏览组织树。子系统自己的人员选择、部门筛选或组织树组件也可以在进入功能时按需调用同一接口。高管工作台待准入启用后接入。

Gateway 校验会话和可执行的应用准入。产品准入使用强制校验模式。Gateway 用服务凭据和绑定应用、员工及会话的 15 秒签名证明向 ERP 读取目录，ERP 验证证明并复核关联的 ERP 会话。只拥有个人面试、人事员工入口或产品学习入口等受限会话时，目录不可访问。成功返回 `200 application/json`，使用 `Cache-Control: private, no-store`。无有效会话返回 `401`，应用拒绝返回 `403`，ERP 不可用、组织尚未就绪或数据超出读取上限返回 `503`。调用方应区分失败与空名单。

```json
{
  "members": [
    {
      "id": "105",
      "erp_user_id": "105",
      "name": "示例员工",
      "positions": [
        {"id": "group:g-1:member:erp:procurement", "name": "供应链专员", "position_key": "procurement"}
      ]
    },
    {"id": "hr:example-106", "erp_user_id": null, "name": "示例新同事", "positions": []}
  ],
  "org_tree": {
    "id": "company",
    "name": "赛齿",
    "kind": "company",
    "position_ids": [],
    "children": [
      {
        "id": "department:d-1",
        "name": "供应链产品部",
        "kind": "department",
        "position_ids": ["department:d-1:head:d-1"],
        "children": [
          {
            "id": "group:g-1",
            "name": "采购组",
            "kind": "group",
            "position_ids": ["group:g-1:lead", "group:g-1:member:erp:procurement"],
            "children": []
          }
        ]
      }
    ]
  }
}
```

- `members` 汇集 ERP 启用的员工账号、人事的有效在职记录，以及 ERP 已排岗且没有账号或台账记录的人员。账号 ID 通过 `erp_user_id` 提供，无启用账号时为 `null`。目录 `id` 分别使用 ERP 账号 ID、`hr:<档案ID>` 或 `org:<组织成员键>`。最后一种标识只用于当前组织目录展示，组织成员更名时可能变化。要记录登录账号或选择授权对象，使用非空的 `erp_user_id`，并由原业务接口复核目标资格。
- 员工可以有多个 `positions`，涵盖现任岗位、本职、兼任和直接负责的组织节点。`position_key` 是已有 ERP 岗位键，席位和自定义岗位没有此键时为 `null`。`positions[].id` 是组织节点内的岗位 ID，作为不透明字符串使用。同组不同正式岗位有不同 ID。没有正式岗位键的自定义岗位按组织成员记录上的岗位叫法区分。
- `org_tree` 是递归对象。`kind` 取 `company`、`executive`、`department` 或 `group`。`children` 和 `position_ids` 始终为数组。空缺的负责人岗位保留 ID。用 `members[].positions[].id` 与节点的 `position_ids` 关联，可显示岗位上的员工。只展示人员名单时，直接使用 `members`。
- 同名账号的判重包含已停用记录。显式绑定的负责人按 ERP 账号 ID 关联。姓名无法唯一核实时，对应的组织岗位保留为空缺，避免把岗位归给另一位同名员工。
- 目录只提供员工账号 ID、姓名、岗位和组织结构。角色授权、审批、数据范围仍由对应业务守卫按当前权限独立校验。工资、档案、考勤以及历史人员范围使用各自业务接口。页面重开或主动刷新时重新查询当前数据，子系统无需保存一份人员主表。

发布顺序为 ERP 服务接口、Gateway 目录及页面、已启用工作台的导航链接。ERP 读取现有人事台账内部接口。浏览器通过现有同源会话读取目录。

## 产品工作台现行做法

1. 前端请求同源 `GET /api/v1/access/roles?view=employee-directory`，按 `after` 和 `nextAfter` 翻页。兼容地址为 `GET /api/v1/access/employees`。Gateway 在产品应用的路由上鉴权并直接响应目录请求，产品 Go 服务处理该路由的角色管理请求。
2. Gateway 确认当前员工有产品工作台超管资格，通过获准的 ERP 只读连接读取 `public.users`。目录只返回符合资格的在职钉钉账号 ID 和姓名，排除停用账号和访问密钥账号。响应使用 `private, no-store`，读取失败有明确错误。
3. 新增或更新产品委派权限时，Gateway 根据同一 ERP 来源复核目标员工和学员，将请求原文的摘要随受众为 `product` 的签名凭证交给产品后端。产品后端验证凭证和摘要，再按本地权限规范写入角色或个人授权。撤销授权时支持已停用的员工。

产品的现有目录接口限定在产品应用路由及其超管权限内。其他应用接入时使用自己的应用标识、授权条件和契约，优先复用 Gateway 的员工目录能力。新增数据源由 ERP 和 Gateway 确认最小只读接口或读视图。子系统的业务数据库账号只访问本项目数据。

## 内网数据流通与 `/rpc` 接口规范

- **统一路由前缀**。[独立工作台](development.md#独立工作台前端与接口迁移)的业务后端作为提供方时，新建或迁移的内网接口使用 `/rpc/v{version}/`，版本号使用数字，例如 `/rpc/v1/orders/query`。调用方可通过 Kubernetes Service 的 DNS 名定位目标服务。版本号后直接接资源或操作路径。独立工作台调用其他系统时，沿用接口提供方的路径与契约。面向独立工作台前端的业务 API 遵循[后端 API 与迁移](development.md#后端-api-与迁移)的路径规则。
- **存量路径兼容**。迁移已有内网接口时，保留旧路径及契约，等现有调用方完成切换后再移除旧入口。
- **公网隔离与拒绝访问**：无需公网访问的 `/rpc/*` 接口严禁暴露到公网。调用仅走集群内 Service（ClusterIP）或 VPC 私网地址；公网网关/边缘代理不得转发外部 `/rpc/*` 请求，服务端对来自公网入口的非内网请求一律直接拒绝（返回 `403` 或 `404`）。
- **内网默认免验签**：在确保仅限受控内网可达、公网已阻断的前提下，内网 `/rpc` 数据流通默认无需额外签名或独立服务 Token，直接内网调用即可（已有明确安全契约的存量接口按原规则兼容演进）。
- **按触发方式控制用户权限**：
  - **用户操作触发（手动/在线请求）**：若目标数据需按员工权限或数据范围过滤，遵循当前登录用户权限——上游后端在验签确认当前用户身份后，发起 `/rpc` 请求时自动在 Header 显式附加 `X-Saichi-User-ID: <user_id>`（严禁直接透传浏览器请求头，须由后端用已认证 `user_id` 覆盖写入），下游按该 `user_id` 判定角色与数据范围；受用户权限约束的 `/rpc` 接口缺此 Header 时拒绝访问。
  - **非手动触发（定时任务 / 后台同步）**：无用户会话的定时任务或系统级批处理调用内网 `/rpc` 接口时，默认无需用户鉴权，依靠严格的内网访问限制保障安全（可附带 `X-Saichi-Caller` 标识调用方服务用于日志追踪）。

## 业务接口约定

- 从权威源保留稳定账号 ID、岗位 ID 或实体 ID。姓名只用于展示，前端传入的 ID 是待验证的请求参数。需要本地缓存时，写明数据来源、字段、TTL、访问范围和失效规则。授权保存和撤权以当前有效的权威状态为准。
- 跨系统 `/rpc` 调用明确是否需要透传 `X-Saichi-User-ID`、分页上限和响应字段。调用设置超时，区分空结果和依赖失败。读操作可有限重试，可能重复提交的写操作使用幂等键。
- ERP 或其他子系统所属记录通过权威域 `/rpc` 接口访问，严禁跨库直连他方业务库。确需对方系统新增数据接口而当前无法在本仓闭环时，先从拥有该业务的域明确字段、口径、授权和错误码，并使用 `saichi-handoff` Skill 输出跨部门接口协作交接单，待提供方完成接口并回传接口文档后再接入调用端。避免在多个系统维护同一权威记录。

实现依据见 [saichi-gateway 的 `docs/architecture/subsystem-rbac.md`](https://github.com/zhejiangsaichi/saichi-gateway/blob/main/docs/architecture/subsystem-rbac.md)、[saichi-gateway 的 `internal/gateway/product_employee_directory.go`](https://github.com/zhejiangsaichi/saichi-gateway/blob/main/internal/gateway/product_employee_directory.go)、[saichi-product-ops 的 `frontend/src/pages/AccessCenterPage.tsx`](https://github.com/zhejiangsaichi/saichi-product-ops/blob/main/frontend/src/pages/AccessCenterPage.tsx)。
