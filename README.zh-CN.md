<div align="center">

# Coding Harness

[English](./README.md) · **简体中文**

> 一套沉淀自真实研发场景的 5+1 层 AI Coding 工程底盘。<br/>
> 人负责业务目标、关键技术拍板与风险控制；Agent 负责按契约执行与可验证交付。

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](./LICENSE)
[![架构分层](https://img.shields.io/badge/架构-5%2B1%20层-blue)](./ARCHITECTURE.md)
[![内置技能](https://img.shields.io/badge/Skills-11-10B981)](#内置技能)
[![开放标准](https://img.shields.io/badge/Agent%20Skills-Standard-8B5CF6)](https://agentskills.io)
[![兼容环境](https://img.shields.io/badge/Cursor%20%7C%20Claude%20Code%20%7C%20Codex-Ready-111827)](#快速上手)

</div>

---

与其把所有要求塞进一段超长提示词祈祷模型听话，**Coding Harness** 将 AI 辅助工程拆成 **L0 复杂度分级分流**、**5 层执行底盘**（上下文护栏、契约与卡点、模块化技能、无损子 Agent 编排、确定性验收门禁）以及 **四维根因归位机制**。完整分层设计见 **[`ARCHITECTURE.md`](./ARCHITECTURE.md)**。

## 目录结构

```text
coding-harness/
├── ARCHITECTURE.md                      # 5+1 层完整设计说明
├── README.md                            # 英文总览与上手指南
├── README.zh-CN.md                      # 简体中文总览与上手指南
├── hooks/                               # [L5] 写前与 Git 确定性硬拦截钩子
│   ├── hooks.json                       #   Cursor preToolUse + beforeShellExecution 配置
│   ├── require-rebase-master.sh         #   改代码前强制校验是否已同步最新 origin/master (或 main)
│   ├── guard-git-hygiene.sh             #   拦截裸 --force、全量盲目暂存、密钥入库与超 100 字符提交行
│   └── guard-dependency-mutation.sh     #   修改依赖或锁文件前弹窗确认
├── rules/                               # [L1] 源码级贴身护栏 (.mdc)
│   ├── pre-commit-lint.mdc              #   显式 Git 闸门、提交前必跑 lint、区分新增与存量报错
│   ├── feature-scope-isolation.mdc      #   公共组件与默认 else 分支零侵入隔离
│   └── defensive-data-and-state.mdc     #   禁静默假数据兜底、Protobuf 零值陷阱、Int64 与重试分支对齐
├── templates/                           # [L1 & L2] 契约、卡点与项目记忆模板
│   ├── spec-kit/
│   │   ├── 01-spec-and-stops.md         #   外部上下文本地快照清单、人工拍板卡点表与验收标准
│   │   └── 02-plan-and-tasks.md         #   允许/禁止修改文件边界、原子任务与运行态举证清单
│   ├── fe-plan.template.md              #   轻量单文件实现方案模板
│   ├── .env.example                     #   只留空值、不写假占位符的环境变量模板
│   └── project-memory/
│       ├── AGENTS.md                    #   百行以内的项目运行手册与本地沙箱启动方式
│       └── agent/memory.md              #   按日期记录的架构与业务决策日志
├── orchestration/                       # [L4] 子 Agent 编排手册
│   └── fresh-reviewer-playbook.md       #   只读并行探路与零历史上下文挑刺提示词
├── skills/                              # [L3] 11 个按需加载工程技能
└── scripts/                             # [L4 & L5] 自动化与质量门禁脚本
    ├── install.sh                       #   幂等全局安装 + 零 git 污染挂载项目护栏
    ├── verify-gate.sh                   #   校验 Spec 修改文件边界 + 自动跑改动包的 lint/typecheck/test
    ├── worktree-task.sh                 #   并行任务 Git Worktree 隔离管理（自动软链护栏）
    └── pre-publish-check.sh             #   开源发布前的敏感词与内部标识扫描审计
```

## 核心设计

### 复杂度分级分流（Fast Track vs. Spec Track）
- **Fast Track（快速通道，≤ 2 个文件的明确小改或修 Bug）**：跳过重型契约文档与子 Agent 编排，直接走 `.mdc` 护栏检查 → 修改代码 → `scripts/verify-gate.sh` 静态与单测验证，不交多余流程税。
- **Spec Track（契约通道，跨包新需求、协议字段变更或多方案取舍）**：先落盘 `spec-kit` 双文件契约并在关键卡点由人拍板，再推进编码、跨家族零上下文盲审与运行态载荷核验。

### 卡点决策协议（Stop-Points Protocol）
- **源码、IDL 或文档里能查到的事实严禁问人**：可自行核实的上下文以及带安全默认值的可逆操作，一律由 Agent 自主查证执行。
- **只在三类卡点停下提问**：① 业务目标与架构分叉取舍；② 对外写操作（发文档评论、发消息、修改远端平台配置）；③ 不可逆覆盖操作。已确认的结论记入 `01-spec-and-stops.md` 跨阶段沿用，绝不重复问第二遍。

### 无损编排与异构陪审团
- **主会话一镜到底**：`Planner → Developer` 留在同一主上下文内推进，避免拆成独立角色窗口后丢失已经建立的代码理解、被迫重读一遍仓库。
- **按需探路 + 跨模型家族盲审**：前期宽泛检索派只读 `Parallel Explorer` 保护主窗口信噪比；合码前通过 [`model-cast`](./skills/model-cast) 执行**写审异构铁律**（绝不用写代码的同一模型家族审自己），剥离主会话聊天历史，同时注入 `.specs/` 与 `.mdc` 契约砍掉缺背景导致的假阳性误报，最后由主会话对照真实源码输出三栏终审裁决表。多需求并行开发通过 `scripts/worktree-task.sh` 做独立工作树隔离。

### 自动验证门禁与运行态举证
- **范围与静态检查自动化**：`scripts/verify-gate.sh` 自动对比 `git diff` 是否越过 `02-plan-and-tasks.md` 声明的允许修改列表或误碰公共组件默认分支，并按改动包执行 `lint / typecheck / test`。
- **页面渲染出来不代表新包或路由已生效**：测试环境与上线验收必须核对实际加载的资源包版本、请求头以及真实上报载荷，不能只看构建绿灯或静态页面截图。

### 四维根因归位
每次返工或人工纠正后，先判断根因再落到对应层，避免把所有教训都写成文字往同一份提示词里堆：

| 根因类型 | 归位落点 |
|---|---|
| **缺业务背景与历史约定** | 写入项目级 `AGENTS.md`（控制在 100 行内）或 `agent/memory.md` 决策日志 |
| **缺工具与外部连接能力** | 封装进 `scripts/`、CLI 桥接脚本或专项 `skills/` |
| **规则写了但模型顺手越界** | 下沉为 `hooks/*.sh` 确定性硬拦截或 `rules/*.mdc` 贴身护栏 |
| **改出问题但交付前没测出来** | 补单测、`scripts/verify-gate.sh` 自动检查项或运行态核验清单 |

## 内置技能

| Skill | 说明 |
|---|---|
| [`jiangjiang-coding`](./skills/jiangjiang-coding) | 跨项目编码与沟通规范、L0 分级分流、卡点协议及四维根因归位路由。 |
| [`jiangjiang-project-dev`](./skills/jiangjiang-project-dev) | 严格按阶段隔离的 9 阶段研发工作流（PRD 评审 → 评审同步 → 技术方案与 FE Plan → 切分支实现 → IDL 对齐 → 埋点三方对账 → 测试环境部署与走查 → 监控看板与汇总索引 → 合码与灰度巡检）。 |
| [`model-cast`](./skills/model-cast) | 模型认知选角与契约驱动异构陪审团：支持原生 `Task(model=...)` 与本机只读 `codex` / `claude` CLI 双通道，执行双盲出方案、带契约合码盲审及三栏源码终审裁决表。 |
| [`ce-doc-review`](./skills/ce-doc-review) | 编码前对需求文档与技术方案做多视角并行挑刺审查。 |
| [`self-adversarial-review`](./skills/self-adversarial-review) | 打破模型自我赞同惯性的分维度审阅与多版本快照归档协议。 |
| [`neat-freak`](./skills/neat-freak) | 阶段收尾时的 `README.md`、`AGENTS.md` 与 `agent/memory.md` 真实代码对账清理。 |
| [`codebase-onboarding`](./skills/codebase-onboarding) | 陌生代码库快速摸底，梳理入口、核心模块与调用关系图。 |
| [`rd-doc-writing`](./skills/rd-doc-writing) | 研发技术方案、SOP、调研对比、复盘与技术分享写作规范。 |
| [`technical-doc-writing`](./skills/technical-doc-writing) | 目标先行、观点化标题的结构化技术与决策文档写作方法。 |
| [`three-key-doc-writing`](./skills/three-key-doc-writing) | 补齐读者信息差、F 型易读结构与朴素直白表达三原则。 |
| [`antislop`](./skills/antislop) | 识别并清除文档与代码注释中的典型 AI 套话与腔调。 |

## 快速上手

```bash
git clone https://github.com/ppdbxdawj/coding-harness.git
cd coding-harness

# 一键安装全局拦截钩子与技能到 ~/.cursor/
./scripts/install.sh

# 将 .mdc 源码护栏软链到目标仓库，并通过 .git/info/exclude 保持 git status 零污染
./scripts/install.sh --init-project /path/to/your/project

# 创建带独立工作目录与自动护栏挂载的并行开发 Worktree
./scripts/worktree-task.sh create feat/my-feature

# 交付前自动校验 Spec 文件修改边界并跑通改动包的 lint / typecheck / test
./scripts/verify-gate.sh --repo /path/to/your/project --plan .specs/my-feature/02-plan-and-tasks.md

# 公开发布前执行敏感信息与内部标识扫描审计
./scripts/pre-publish-check.sh /path/to/your/repo
```

## 许可证

[MIT](./LICENSE)
