# 子系统如何获取跨系统数据

| 需要的数据 | 权威来源 | 子系统接入方式 |
| --- | --- | --- |
| 当前登录员工的账号和应用准入 | ERP 身份数据与当前会话 | 后端读取 Gateway 签发并验证后的身份上下文。界面展示使用项目现有的同源身份接口。 |
| 角色授权时供选择的员工账号与姓名 | ERP 在职员工账号 | 复用该应用经 Gateway 鉴权的员工目录，按应用和用途返回最少字段。新接入按产品工作台模式与 Gateway 约定同源接口。 |
| 员工的部门、岗位、任职和负责人 | ERP 组织主数据 | 一般业务通过 ERP 所属域的接口或受限服务间 RPC 按权限查询。用于签发权限的资格由 ERP 发布给 Gateway，再由 Gateway 写入应用专属的签名凭证。 |
| 薪酬、考勤、订单等业务数据 | 拥有该数据的业务系统 | 通过所属系统的业务接口读写。ERP 所属业务由 ERP 的权限和业务规则裁决。 |

## 产品工作台现行做法

1. 前端请求同源 `GET /api/v1/access/roles?view=employee-directory`，按 `after` 和 `nextAfter` 翻页。兼容地址为 `GET /api/v1/access/employees`。Gateway 在产品应用的路由上鉴权并直接响应目录请求，产品 Go 服务处理该路由的角色管理请求。
2. Gateway 确认当前员工有产品工作台超管资格，通过获准的 ERP 只读连接读取 `public.users`。目录只返回符合资格的在职钉钉账号 ID 和姓名，排除停用账号和访问密钥账号。响应使用 `private, no-store`，读取失败有明确错误。
3. 新增或更新产品委派权限时，Gateway 根据同一 ERP 来源复核目标员工和学员，将请求原文的摘要随受众为 `product` 的签名凭证交给产品后端。产品后端验证凭证和摘要，再按本地权限规范写入角色或个人授权。撤销授权时支持已停用的员工。

产品的现有目录接口限定在产品应用路由及其超管权限内。其他应用接入时使用自己的应用标识、授权条件和契约，优先复用 Gateway 的员工目录能力。新增数据源由 ERP 和 Gateway 确认最小只读接口或读视图。子系统的业务数据库账号只访问本项目数据。

## 业务接口约定

- 从权威源保留稳定账号 ID、岗位 ID 或实体 ID。姓名只用于展示，前端传入的 ID 是待验证的请求参数。需要本地缓存时，写明数据来源、字段、TTL、访问范围和失效规则。授权保存和撤权以当前有效的权威状态为准。
- 跨系统 API 明确服务间认证、用户上下文、操作权限、分页和响应字段。调用设置超时，区分空结果和依赖失败。读操作可有限重试，可能重复提交的写操作使用幂等键。
- ERP 所属记录的业务写入通过 ERP 接口处理。确需新增契约时，先从拥有该业务的域定义字段、授权、错误和兼容期，再联调调用端。避免在多个系统维护同一权威记录。

实现依据见 [saichi-gateway 的 `docs/architecture/subsystem-rbac.md`](https://github.com/zhejiangsaichi/saichi-gateway/blob/main/docs/architecture/subsystem-rbac.md)、[saichi-gateway 的 `internal/gateway/product_employee_directory.go`](https://github.com/zhejiangsaichi/saichi-gateway/blob/main/internal/gateway/product_employee_directory.go)、[saichi-product-ops 的 `frontend/src/pages/AccessCenterPage.tsx`](https://github.com/zhejiangsaichi/saichi-product-ops/blob/main/frontend/src/pages/AccessCenterPage.tsx)。
