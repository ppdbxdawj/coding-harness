# Stage 8: 监控与埋点看板建设及需求 One-Pager 收口 | Observability Dashboards & Feature One-Pager Wrap-up

`[疆疆 added 2026-11-30]`

当功能代码、Tracking Platform 埋点对账与 Staging 联调/合码前走查（Stage 4 ~ Stage 7）收敛后，疆疆要求建设监控与埋点看板（如「根据这分支更新的内容看下怎么建设埋点看板和监控」、「帮我直接创建 APM Platform 和 Analytics Platform 看板」、「Analytics Platform 看板的排布宽高很奇怪」）或总结需求整体文档并回挂技术方案（如「总结一个这个需求整体的文档」、「把 One Pager 链接更新到前端技术方案文档」）时，严格按本文件执行。  
Follow this file strictly when 疆疆 asks to set up APM Platform & Analytics Platform observability dashboards, fix Analytics Platform dashboard layout issues, or write a lean Feature One-Pager and cross-link it back to the FE Technical Design.

---

## 1. 看板选型与既有落点核验（先查团队惯例，勿盲建孤岛看板） | Platform Selection & Placement Check

前端上线前的可观测性固定由 **APM Platform Web**（容器性能、JS Error、接口稳定性）+ **Analytics Platform / `Analytics Platform`**（`livesdk_*` 业务漏斗与送礼转化）双平台组成，不擅自用通用 BI 平台替代。**创建任何看板前，必须先查清团队同类需求放在哪里：**

1. **检索团队既有 One-Pager 与仓库文档**：
   - 用 `doc-cli docs +search --query "<业务名> One Pager"` 及涉及包的 `README.md` 查出各业务现有的 APM Platform `bid` 核心看板与 Analytics Platform 业务看板链接；
   - 用 `AskQuestion` 请疆疆确认「在现有看板上追加 vs 在主力 `bid` 下新建专项看板」，不擅自拍脑袋乱挂。
2. **APM Platform 真实线上流量 `bid` 核验（防止挂在低流量旧 `bid`）**：
   - **为什么容易挂错**：从旧 Bundle Registry 包迁移到 ReactLynx 3 / Release Platform 的新包（如 `main-package`、`minor-package`）常为兼容历史统计在 `initReport({ pid })` 中保留旧前缀 `pid`（如 `app_live_revenue_..._pages_pin`），但当容器打开 URL 未带 `bdhm_bid` 时，实际上报落在编译期注入的 `APM Platform_BID`（如 `app_live_tt_live_lynx_...`）。
   - **核验动作**：用 `platform-cli APM Platform-web js-error-list` 或 `data trend`（`--origin https://apm.example.com --site-type hybrid --region us`）实测候选 `bid` 的线上事件量，确保看板建在真实承载 `template.js` 流量的 `bid` 下（中触子包若已由客户端 `middle_touch` 底座统一托管告警则无需重复建空看板）。
3. **Analytics Platform `project_id` 与海外迁移域名核验（优先挂载到既有业务看板）**：
   - **区分应用 ID 与项目 ID**：Tracking Platform 的 `app_id`（如 `1233`）不是 Analytics Platform 的 `project_id`（如海外主端 `trill` 为 `project_id = 55`）。
   - **识别域名迁移**：历史文档里的 `analytics.example.com/analytics/app/55/dashboard/<id>` 已迁移至 `analytics.example.com`（CLI 必须传 `--site i18n-tt --analytics-site sg --auth-mode titan`；误传 `--analytics-site va` 会报 `jump` 或 `<APP_ID_1> invalid resources`）。
   - **归口挂载**：新增埋点报表统一加 `[<Feature>]` 前缀，按业务归属挂载到**既有 Analytics Platform 业务看板**（如展馆看板、Live Goal 看板），避免散落无人维护的单次看板。

---

## 2. CLI 自动建图、授权避坑与 Analytics Platform 60 列网格修复 | Automated Provisioning & 60-Col Grid Fix

1. **APM Platform 看板与个人专属报警创建（`platform-cli APM Platform-web` / `apm-cli`）**：
   - **看板建图**：先调 `platform-cli APM Platform-web dashboard get --id <preset_kanban_id> --include-raw --json` 获取同 `bid` 预设核心看板（`[Quality-Perf]core-indicators`）的真实 `measure_list` 结构，再调 `dashboard create` + `dashboard item add` 注入本次新增页面 `pid`（PV、JS Error、容器报错、`actual_fmp` 分位值）与新增后端接口异常事件（如 `LIVE_GIFT_GALLERY_API_ERROR`、`tt-live-lynx-api-e2e-log`）；
   - **个人功能级报警默认「仅发本人、严禁升级到领导或打扰公共群」** `[疆疆 added 2026-11-30]`：
     - **不动存量公共基线**：各工程包上原有的架构组/团队 V7 公共规则（如 `JS Error Rate-V7`、`Container Error Rate-V7` 及挂了 `alarm-ring` 的 `P0` SLI 规则）一律保持原样，**严禁修改或覆盖**；
     - **零升级通知锁死配置**：为本次新功能/新页面（如新建 `pages/pin` 或新接口）补专属报警时，默认固定使用以下非升级配置——
       - `alarm_level: "P2"`（最低优先级，不触发 P0/P1 SLI Incident 治理与未响应升级）；
       - `methods: ["Doc Platform"]`、`receivers: ["<owner_username>"]`（仅协作文档机器人私聊发给本人）；
       - `chats: []`、`chat_info: { "chat_list": [], "doc_tenant": "<tenant>" }`（不推任何公共报警群）；
       - **严禁配置 `callback_url`**（避免命中 `alarm-ring` 电话外呼与 Oncall 逐级上升到 leader），保持 `origin_oid: ""`、`origin_org_template_id: 0`、`workflow_id: 0`、`is_downgrade: true`；
       - 配齐防抖聚合（`extra_event_string` 含 `window_detection: {"windows": 3, "min_trigger": 2}` 与 `agg_notif: {"duration": 3600, "max_aggregate": 99}`）及最小流量门槛（如 `alarm_user_threshold: 10~20`、`alarm_sample_threshold: 30~50`、`exclude_null: true`），防止放量前零星测试流量误报；
     - **过滤口径先验真再回读**：容器错误排除正常关闭码 `204 / 205`；`tt-live-lynx-api-e2e-log` 的 `api_url` 过滤值必须先核对请求中间件实际拼装的完整 `prefix + url`（切勿只写相对路径），执行 `alarm-rule-create`（未获明确授权前先走默认 dry-run）后，必跑 `apm-cli alarm detail --id <id> --bid <bid> --region i18n` 回读核验级别、接收人、通知方式与过滤条件。
2. **Analytics Platform 报表批量生成与协作文档二次授权避坑（`platform-cli analytics`）**：
   - 用 `platform-cli analytics analysis event --project-id <pid> --event <event> --indicator count --group <dim:event,...> --last 7d --print-dsl` 生成标准 Analytics Platform v3 DSL。**所有 DSL 与批处理脚本一律写入持久化 Agent Store 或 `/tmp`，严禁落入 Git 工作区**；
   - 调用 `platform-cli --site i18n-tt --json analytics report create --project-id <pid> --dashboard-id <did> --name "[<Feature>] ..." --dsl-file <path> --analytics-site sg --auth-mode titan` 创建报表，再用 `analytics dashboard subscribe-reports` 批量挂载；
   - **授权排障**：若接口报 `<APP_ID_3> PROJECT_ACCESS_DENIED` 或 `<APP_ID_4> doc_token_expired`（`/datafinder/api/v1/users/current` 返回 `need_auth: true`），注意直接打开部分迁移项目页（如 `project/55`）会因 `/v1/project` 返回 400 导致前端未初始化 `docAppId$` 而弹不出协作文档绑定框——引导疆疆先打开 `https://analytics.example.com` 首页或默认已授权项目完成协作文档二次授权及 `/Analytics Platform/project/<pid>/apply` 权限续期，完成后立即续跑脚本；
   - 汇报时明确说明：存量已上线事件打开即有数据；本分支新增未上线事件在上线产生上报并在 Analytics Platform 元数据启用后自动出数。
3. **【必检暗坑】修复 `subscribe-reports` 导致的 12 列 vs 60 列排版挤压**：
   - **为什么必检**：老版 Analytics Platform 看板（初始 `page_config == null`）在 `dashboard.layout` 中存的是 **12 列坐标**（`w = 3 / 4 / 6, h = 6 / 8`），而新版 Analytics Platform（`page_config.props.layout`）使用 **60 列网格**（`minW: 12, maxW: 60, minH: 2, maxH: 8`，双列标准卡为 `w: 30, h: 4`，三列 `w: 20`，四列 `w: 15`）。`platform-cli analytics dashboard subscribe-reports` 会将老卡片的 `w = 3/4/6` 未经缩放原样拷进 60 列 `page_config`，把所有老卡片压成左侧 5%–10% 宽的细长竖条。
   - **标准修复动作**：挂载完报表后（或当疆疆反馈看板宽高排布异常时），立即运行内置脚本归一化并做回读校验（支持 `--dry-run` 预览）：
     ```bash
     node ~/.cursor/skills/jiangjiang-project-dev/scripts/fix-analytics-dashboard-layout.cjs \
       --project-id <pid> --dashboard-id <did1,did2>
     ```

---

## 3. 需求总览 One-Pager（薄索引）与技术方案双向挂载 | Lean Feature One-Pager & Cross-Linking

1. **保持 ~60 行「薄索引」结构，不重复铺陈实现细节**：
   - 当 PRD、服务端/前端技术方案、FE Plan 与埋点表均已齐备时，需求总览 One-Pager 的职责是**跨角色一页通览 + 全链路入口导航**，严禁把差额公式、频控边界、状态机细节再抄一遍。固定收敛为 6 个模块：
     1. **`基本介绍`**：两短段（第一段简述触发条件、核心玩法机制与有效送礼计值入口；第二段写最低支持客户端版本、Staging 泳道、计划上线与开实验日期）；
     2. **`POC & 文档`**：表格汇总 `issue-tracker`、`PRD`（中英文 + DS 测算）、`Figma & 文案`（设计稿 + Content Tracker + i18n Platform）、`Server`（技术方案 + `api_idl MR` + Release Flow）、`FE`（技术方案 + FE Plan + Monorepo MR）、`Client`、`Data / DW`（埋点表 + 数仓文档 + Tracking Platform 计划）、`QA`；
     3. **`前端包与入口`**：表格列出涉及工程包、Build Artifact / 部署方式（Release Platform vs Bundle Registry）、页面与 ReleasePlatform 短链链接、一句话改动摘要；
     4. **`送礼入口与埋点`**：有效 `gift_enter_from` 列表、本期新增埋点事件名，以及 DS 埋点表与 Tracking Platform 测试计划直达链接；
     5. **`看板与监控`**：Analytics Platform 业务看板链接 + APM Platform 专项看板、本次新增专属报警规则直链与各包核心指标看板链接；
     6. **`测试与发布`**：CI/CD Platform 开发任务、上线前需发布到线上的新建/改参 ReleasePlatform 短链与 Roma 投放集合、测试重置工具与 MIS 白名单、Experiment Platform 实验 Flight。
2. **书面工程语态、术语保真与排版克制（反 AI 腔 & 少用 `<code>`）**：
   - 严格执行 [`communication-and-docs.md`](../../jiangjiang-coding/references/communication-and-docs.md) 的文风与排版规则：不用口语黑话，剔除生硬翻译腔与四字电报词（如避免“已新增挂载联动报表 / 全量真机上报验证 / 单发 / 针对…的主播”），业务术语沿用团队真实叫法（如说“普通礼物”而非生硬回译“经典礼物”）；**协作文档 One-Pager 中严禁滥用 `<code>` 标签**（日期、版本号、单号/报警 ID、UI 文案、链接文字、工程包/短链列及数据汇总里的状态枚举一律用普通文本与自然中文，不刷满屏灰底胶囊框）。
3. **落盘与双向互链收口**：
   - 用 `doc-cli docs +create --as user --parent-position my_Experiment Platformry` 创建协作文档文档（并在个人 Agent Store 留存一份 `.md` 备份，不写入仓库根目录以免污染 Git）；
   - 创建后，若疆疆要求或进入收口阶段，用 `doc-cli docs +update --as user --command block_replace` 将 `<cite type="doc" doc-id="<one_pager_token>" file-type="docx"></cite>` 同步补入**协作文档前端技术方案**的英文 `Reference` → `FE` 行与中文 `参考` → `FE` 行（严禁全量 `overwrite` 破坏评论锚点），并 `docs +fetch` 回读确认。
4. **上线后首日数据、查询链接与增量单据回填 One-Pager** `[疆疆 added 2026-12-04]`：
   - 当功能上线放量后疆疆要求「把链接和数据也都总结到 One-Pager 文档里」时：
     1. 先用 `doc-cli docs +fetch --as user --doc <token> --detail with-ids` 拉取现有块 ID（若登录态过期走 split-flow `doc-cli auth login --domain docs --no-wait --json` + `doc-cli auth qrcode`）；
     2. 用定点 `block_replace` 在既有表格补齐后续增量链接（如 `POC & 文档` 补修复 MR 与关联 issue-tracker 单、`看板与监控` 补中触 overview 与存量关键报警直链、`测试与发布` 补增量 CI/CD Platform 开发任务），**严禁整表覆盖破坏原有的 `<cite type="user">`（@人）标签**；
     3. 用 `append` 在文档末尾新增 `上线首日数据与埋点验证（YYYY-MM-DD）` 章节：先用一段话给出放量时间、专属报警 0 触发与新页面 0 报错结论，再用一张「模块｜验证范围｜首日数据快照｜Analytics Platform 查询链接」表汇总各模块真实数据与 Analytics Platform 查询结果直链（`result/zada...`），最后附 1~2 条待跟进观察项（同步更新个人 Agent Store 中的 `.md` 备份）；
     4. **回读校验 0 `<code>` 噪音**：更新后用 `docs +fetch` 校验全篇 `<code>` 数量为 0——埋点状态枚举（如 `normal`、`team_up_start`、`timeout_close`、`manual_close`、`update_type=3`）一律转化为“常规态 / 开启放大态 / 超时关闭 / 手动关闭 / 更新已有 Goal”等自然中文描述。

---

## 4. 本阶段禁区（Non-goals of Stage 8）

- ❌ 不把临时 Analytics Platform DSL JSON、挂载脚本或 One-Pager 草稿写进 Git 仓库工作区。
- ❌ 不在未查清存量项目看板位置与真实流量 `bid` 前盲目新建孤立看板。
- ❌ 不把 Feature One-Pager 写成几百行的第二份技术方案，也不用全量 `overwrite` 更新已有技术方案文档。
- ❌ 新建个人功能级 APM Platform 报警时不配 `P0/P1`、不挂 `callback_url`（`alarm-ring` 电话/逐级上升回调）或公共报警群，也不改动包上原有的公共基线报警。
