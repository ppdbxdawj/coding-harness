# Coding Harness | AI 研发工程底盘

A battle-tested **5+1 Layer AI Coding Harness** for Cursor and compatible coding agents: complexity tiering, context guardrails, spec-driven stop-points, modular skills, cross-family review orchestration, deterministic verification gates, and root-cause evolution routing.

一套沉淀自真实研发场景的 **5+1 层 AI Coding 工程底盘**：人负责**业务目标、关键技术拍板与风险控制**，Agent 负责**按契约执行与可验证交付**。完整分层设计见 **[`ARCHITECTURE.md`](ARCHITECTURE.md)**。

---

## Repository Layout | 目录结构

```text
coding-harness/
├── ARCHITECTURE.md                      # 5+1 Layer design / 5+1 层架构说明
├── README.md                            # Bilingual overview & quick start / 中英双语总览与上手指南
├── hooks/                               # [L5] Deterministic pre-write & Git gates / 写前与 Git 确定性拦截钩子
│   ├── hooks.json                       #   Cursor preToolUse + beforeShellExecution config
│   ├── require-rebase-master.sh         #   Pre-write rebase check against origin/master (or main)
│   ├── guard-git-hygiene.sh             #   Blocks raw --force, blind git add, secrets & >100-char msg
│   └── guard-dependency-mutation.sh     #   Prompts confirmation before mutating deps or lockfiles
├── rules/                               # [L1] File-scoped code guardrails / 源码级贴身护栏 (.mdc)
│   ├── pre-commit-lint.mdc              #   Explicit Git gate, mandatory lint & new vs pre-existing errors
│   ├── feature-scope-isolation.mdc      #   Zero intrusion into shared components & default else branches
│   └── defensive-data-and-state.mdc     #   No silent fallbacks, Protobuf 0-value trap, Int64 & retry parity
├── templates/                           # [L1 & L2] Specs, Stop-Points & Project Memory / 契约与项目记忆模板
│   ├── spec-kit/
│   │   ├── 01-spec-and-stops.md         #   Snapshot manifest, Stop-Points table & acceptance criteria
│   │   └── 02-plan-and-tasks.md         #   Allowed/Forbidden file scope, atomic tasks & runtime proof
│   ├── fe-plan.template.md              #   Single-file implementation plan template
│   ├── .env.example                     #   Empty-value env template without fake placeholders
│   └── project-memory/
│       ├── AGENTS.md                    #   Concise (<100 lines) operational rulebook & sandbox recipe
│       └── agent/memory.md              #   Chronological architectural & domain decision log
├── orchestration/                       # [L4] Subagent dispatch playbook / 子 Agent 编排手册
│   └── fresh-reviewer-playbook.md       #   Parallel Explorer & zero-context Fresh Reviewer prompts
├── skills/                              # [L3] 11 modular Agent Skills / 11 个按需加载工程技能
└── scripts/                             # [L4 & L5] Automation & quality gates / 自动化与验收脚本
    ├── install.sh                       #   Idempotent global installer + zero-git-pollution rule linker
    ├── verify-gate.sh                   #   Spec file-scope check + modified package lint/typecheck/test
    ├── worktree-task.sh                 #   Git Worktree isolation manager with auto .mdc linking
    └── pre-publish-check.sh             #   Pre-publish secret & internal-identifier audit
```

---

## Core Design | 核心设计

### Complexity Tiering | 复杂度分级分流（Fast Track vs. Spec Track）
- **Fast Track（快速通道，≤ 2 个文件的明确小改 / 修 Bug）**：跳过重型文档与多 Agent 交接，直接走 `.mdc` 护栏检查 → 修改代码 → `scripts/verify-gate.sh` 验证门禁，不交多余流程税。  
  Small, unambiguous fixes skip heavy specs and subagent handoffs: run `.mdc` guardrails → edit inline → pass `scripts/verify-gate.sh`.
- **Spec Track（契约通道，跨包新功能 / 协议变更 / 多方案权衡）**：先落盘 `spec-kit` 契约并在关键卡点由人拍板，再执行编码、异构模型零上下文盲审与运行态证据验收。  
  Cross-package or ambiguous features lock `spec-kit` contracts and human Stop-Point decisions first, followed by implementation, zero-context cross-family review, and runtime proof verification.

### Stop-Points Protocol | 卡点决策协议
- **代码、IDL 或文档里能查到的事实，严禁打断人**；有安全默认值的可逆操作直接执行。  
  Never interrupt the human for facts discoverable from source code, schemas, or docs, or for reversible steps with safe defaults.
- **只在三类卡点停下提问**：① 业务目标与架构分叉取舍；② 对外写操作（发文档评论、发消息、改远端平台配置）；③ 不可逆覆盖操作。已回答的卡点写入 `01-spec-and-stops.md`，后续阶段直接复用，不重复问第二遍。  
  Pause only for: (1) business/architectural trade-offs, (2) external write operations, or (3) irreversible overrides. Persist answered decisions in `01-spec-and-stops.md` so they are never asked twice.

### Lossless Orchestration & Cross-Family Tribunal | 无损编排与异构陪审团
- **主会话一镜到底**：`Planner → Developer` 留在同一主上下文内完成，避免拆成多个角色窗口后丢失代码心智模型。  
  Keep `Planner → Developer` in the same primary session to avoid lossy context handoffs across separate windows.
- **只读探路 + 异构盲审**：前期跨包检索派只读 `Parallel Explorer` 保护主上下文容量；合码前通过 `model-cast` 按**写审异构原则**（不用写代码的同一模型家族审自己）拉起零聊天历史的挑刺官，同时注入 `.specs/` 与 `.mdc` 契约，过滤缺背景导致的假阳性误报，最后由主会话对照源码输出三栏终审裁决表。多任务并行开发通过 `scripts/worktree-task.sh` 在磁盘级隔离。  
  Spawn read-only `Parallel Explorer` agents for broad search, and dispatch a cross-family zero-history reviewer (`model-cast`) fed with `.specs/` + `.mdc` contracts + `git diff` before merge, reconciled against real source code in a 3-bucket verdict table. Isolate concurrent tasks via `scripts/worktree-task.sh`.

### Verification Gate & Runtime Proof | 自动验证门禁与运行态举证
- **边界与静态门禁自动化**：`scripts/verify-gate.sh` 自动比对 `git diff` 是否越过 `02-plan-and-tasks.md` 声明的允许文件范围或误碰公共组件默认分支，并按改动包跑通 `lint / typecheck / test`。  
  `scripts/verify-gate.sh` checks `git diff` against allowed/forbidden file paths in `02-plan-and-tasks.md` and runs package-level `lint / typecheck / test` automatically.
- **页面渲染出来不等于新包或路由生效**：联调与上线验收必须核对实际加载的资源包版本、请求头与真实上报载荷，不接受只看构建绿灯或静态截图。  
  A rendered UI is not proof of routing or rollout: staging and production sign-off require verifying loaded bundle versions, request headers, and actual tracking/log payloads.

### Root-Cause Evolution Router | 四维根因归位
每次返工或纠正 Agent 时，先判断根因再落盘，不把所有规则无脑堆进同一份 Prompt：  
When an agent makes a mistake, route the fix by root cause instead of endlessly appending text to prompts:

| 根因分类 / Root Cause | 归位落点 / Target Layer |
|---|---|
| **缺业务背景与历史约定 / Missing Domain Knowledge** | 项目级 `AGENTS.md`（< 100 行）或 `agent/memory.md` 决策日志 |
| **缺工具与脚本能力 / Missing Tooling** | 封装进 `scripts/`、CLI 桥接器或专项 `skills/` |
| **模型明知故犯越界 / Missing Execution Constraint** | 下沉为 `hooks/*.sh` 确定性硬拦截或 `rules/*.mdc` 贴身护栏 |
| **改动漏测流入下游 / Missing Verification Gate** | 补充单测、`scripts/verify-gate.sh` 断言或运行态核查项 |

---

## Bundled Skills | 内置技能清单

| Skill | 说明 / Description |
|---|---|
| [`jiangjiang-coding`](./skills/jiangjiang-coding) | 跨项目编码与沟通规范、L0 分级分流、卡点协议及四维根因归位路由。<br>Cross-project coding conventions, communication gates, L0 tiering, Stop-Points, and 4-D evolution routing. |
| [`jiangjiang-project-dev`](./skills/jiangjiang-project-dev) | 严格按阶段隔离的 9 阶段研发工作流（PRD 评审 → 评审同步 → 技术方案与 FE Plan → 切分支实现 → IDL 对齐 → 埋点三方对账 → 测试环境部署与走查 → 监控看板与汇总索引 → 合码与灰度巡检）。<br>Stage-gated 9-step R&D workflow from PRD review and dual tech specs through three-way tracking audit, staging verification, observability setup, and production rollout. |
| [`model-cast`](./skills/model-cast) | 模型认知选角与契约驱动异构陪审团：支持原生 `Task(model=...)` 与只读 `codex` / `claude` CLI 双通道，执行异构双盲出方案、带契约合码盲审及三栏源码终审裁决表。<br>Cognitive role casting and spec-bound cross-family tribunal via native subagents or read-only local CLIs (`Blind Dual-Plan`, `Spec-Bound Review`, and `Arbiter Verdict Table`). |
| [`ce-doc-review`](./skills/ce-doc-review) | 编码前对需求文档与技术方案做多视角并行挑刺审查。<br>Multi-persona parallel adversarial review for PRDs and technical plans before coding. |
| [`self-adversarial-review`](./skills/self-adversarial-review) | 打破模型自我赞同惯性的分维度审阅与多版本快照归档协议。<br>Self-adversarial review protocol enforcing independent dissent, dimension matrices, and version snapshots. |
| [`neat-freak`](./skills/neat-freak) | 阶段收尾时的文档、`AGENTS.md` 与 `agent/memory.md` 真实代码对账清理。<br>End-of-session cleanup reconciling `README.md`, `AGENTS.md`, and `agent/memory.md` against actual code. |
| [`codebase-onboarding`](./skills/codebase-onboarding) | 陌生代码库快速摸底，梳理入口、核心模块与调用关系图。<br>Fast architecture mapping and entrypoint discovery for unfamiliar codebases. |
| [`rd-doc-writing`](./skills/rd-doc-writing) | 研发技术方案、SOP、调研对比、复盘与技术分享写作规范。<br>Engineering documentation guide for design docs, SOPs, research write-ups, and postmortems. |
| [`technical-doc-writing`](./skills/technical-doc-writing) | 目标先行、观点化标题的结构化技术与决策文档写作方法。<br>Goal-first, thesis-driven structure for technical, status, and decision documents. |
| [`three-key-doc-writing`](./skills/three-key-doc-writing) | 补齐读者信息差、F 型易读结构与朴素直白表达三原则。<br>Reader-oriented writing focused on closing context gaps, scanable layout, and plain language. |
| [`antislop`](./skills/antislop) | 识别并清除文档与代码注释中的典型 AI 套话与腔调。<br>Detect and remove AI-generated filler patterns and translationese. |

---

## Quick Start | 快速上手

```bash
git clone https://github.com/ppdbxdawj/coding-harness.git
cd coding-harness

# Install global hooks and skills into ~/.cursor/
# 一键安装全局拦截钩子与技能到 ~/.cursor/
./scripts/install.sh

# Link .mdc rules into a target project without polluting git status (.git/info/exclude)
# 将 .mdc 源码护栏软链到目标仓库，并通过 .git/info/exclude 保持 git status 零污染
./scripts/install.sh --init-project /path/to/your/project

# Create an isolated Git Worktree for a parallel feature (auto-links .mdc rules)
# 创建带独立工作目录与自动护栏挂载的并行开发 Worktree
./scripts/worktree-task.sh create feat/my-feature

# Run Spec file-scope check + package lint/typecheck/test before claiming done
# 交付前自动校验 Spec 文件修改边界并跑通改动包的 lint / typecheck / test
./scripts/verify-gate.sh --repo /path/to/your/project --plan .specs/my-feature/02-plan-and-tasks.md

# Run secret & internal-identifier audit before publishing to GitHub
# 公开发布前执行敏感信息与内部标识扫描审计
./scripts/pre-publish-check.sh /path/to/your/repo
```

---

## License | 许可证

[MIT](./LICENSE)
