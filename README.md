<div align="center">

# agent-kit

**Production-Grade Agent Skills & Systems Engineering Playbooks**

Modular, cloud-agnostic workflows for AI coding agents — zero-secret by design.

[![Agent Skills](https://img.shields.io/badge/Agent%20Skills-skills.sh-111111?style=flat-square)](https://skills.sh/)
[![Secret Guard](https://img.shields.io/github/actions/workflow/status/leilei3167/agent-kit/secret-check.yml?branch=main&label=Secret%20Guard&style=flat-square)](https://github.com/leilei3167/agent-kit/actions/workflows/secret-check.yml)
[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20macOS%20%7C%20Linux-2563eb?style=flat-square)](#quick-start)
[![License: MIT](https://img.shields.io/badge/License-MIT-16a34a?style=flat-square)](./LICENSE)

</div>

---

`agent-kit` 是一个面向多端 AI Agent 的**工程能力工具箱与架构实战手册**：集合原创基础设施自动化 Skill，以及精选自开源社区（[Matt Pocock `skills`](https://github.com/mattpocock/skills) 与 [Lauren Tan / Poteto `pstack`](https://github.com/cursor/plugins/tree/main/pstack)，均基于 MIT 协议收录，详见 [THIRD_PARTY_NOTICES.md](./THIRD_PARTY_NOTICES.md)）的 AI 研发工程工作流 Skills，支持任意设备通过 `npx skills` 一键分发与复用。

> [!CAUTION]
> **Zero-Secret Public Repository Policy**
> 本仓库为公开仓库，严格遵循零敏感信息原则：任何真实 IP、密钥、Token、Gist ID、个人邮箱及私有配置均禁止入库，并受本地 `.githooks/pre-commit` 与 GitHub Actions `Secret Guard` 双重自动拦截（规范详情见 [AGENTS.md](./AGENTS.md)）。

---

## Quick Start

无需 Clone 仓库、无需配置 Git 鉴权，在任意新设备上即可通过 [`npx skills`](https://skills.sh/) 直接拉取并分发至 **Antigravity**、**Claude Code**、**Codex**、**Cursor** 等主流 Agent Harness：

```bash
# 交互式 TUI（推荐：方向键 + 空格自由勾选 Skill、目标 Harness 与安装作用域）
npx skills add leilei3167/agent-kit

# 非交互式一键全局安装全部 Skills（推荐：自动补齐支撑依赖 Skill）
npx skills add leilei3167/agent-kit -g -y

# 仅安装单个或多个指定 Skill
npx skills add leilei3167/agent-kit@vps-proxy-deploy -g -y
npx skills add leilei3167/agent-kit@grill-me leilei3167/agent-kit@grilling -g -y

# 后续同步最新版本 / 卸载全局 Skill
npx skills update
npx skills remove -g
```

> [!TIP]
> 大多数工程工作流 Skill 均开启了 `disable-model-invocation: true`（仅支持手动触发，不触发时不注入完整内容、不污染上下文），可以放心全局安装。

<details>
<summary>离线或无 Node 环境：Clone 后使用内置脚本本地同步</summary>

- **Windows (PowerShell)**:
  ```powershell
  git clone https://github.com/leilei3167/agent-kit.git
  cd agent-kit
  git config core.hooksPath .githooks
  .\tooling\install-skills.ps1
  ```
- **macOS / Linux**:
  ```bash
  git clone https://github.com/leilei3167/agent-kit.git
  cd agent-kit
  git config core.hooksPath .githooks
  chmod +x tooling/install-skills.sh
  ./tooling/install-skills.sh
  ```

</details>

---

## Skills Catalog

本仓库目前共收录 **21 个 Skills**，按 **原创工程与运维自动化**、**AI 研发全生命周期工作流（需求设计 → 任务实施 → 复盘架构）** 及 **支撑依赖** 分类整理。

### 1. 原创工程与运维自动化（Original）

| Skill | 定位 | 核心原理与介绍 | 典型应用场景 | 入口 |
| :--- | :--- | :--- | :--- | :--- |
| **`vps-proxy-deploy`** | Cloud-Agnostic Linux | 引导式信息采集 + 执行前变更清单强制确认；在任意 Debian/Ubuntu/RHEL 系 VPS 无损部署 `sing-box`（`VLESS-Reality` + `Hysteria2` 独立表端口跳跃），支持 Secret Gist / 局域网临时 URL / 本地分享三模交付。 | 拿到新 VPS（搬瓦工/DMIT/GCP/AWS/Oracle 等）快速搭建抗探测双协议代理节点，绕过运营商 UDP QoS 或更新私有 Clash 订阅。 | [`SKILL.md`](./skills/vps-proxy-deploy/SKILL.md) |
| **`humanizer`** | PR & Prose Anti-Slop | 双模去 AI 味审核与改写 Skill（渐进式加载 `pr-slop-audit.md` 与 `prose-humanizer.md`）：PR 模式联审描述、Commit 署名、Diff 膨胀/虚假单测并附 2 题 Maintainer 压力追问；散文模式覆盖中英文 AI 味线索，严守事实与代码零失真。 | 发起 GitHub PR / Commit / Review 回复前自检排雷（防 `extractive` / `closed-as-slop`），或润色中英文技术文档、文章与简历最大化真人感。 | [`SKILL.md`](./skills/humanizer/SKILL.md) |

---

### 2. 需求设计与任务拆解（Planning & Spec）

> **目标**：在写第一行代码前对齐人机认知、补齐专业术语、加深任务标准，再把杂乱讨论沉淀为干净可执行的垂直切片。

| Skill | 来源 | 核心原理与介绍 | 典型应用场景 | 入口 |
| :--- | :--- | :--- | :--- | :--- |
| **`in-your-own-words`** | Poteto (`pstack`) | 极简对齐指令：要求 AI 动手前先用**自己的话复述**用户的目标、要解决的问题及实现方案，把隐含假设与越权/跑偏设计提前暴露出来。 | **你能说清需求时**：写复杂业务或系统改造需求，担心 AI 漏掉边界或选错技术路径，先让它复述一遍再放行。 | [`SKILL.md`](./skills/in-your-own-words/SKILL.md) |
| **`grill-me`** / **`grilling`** | Matt Pocock | 将需求抽象为**决策树**，按前置依赖分轮追问当前前沿问题，每题附推荐默认答案，把高心智负担的“问答题”降维为“选择题”，直到人机彻底对齐。`grill-me` 为快捷入口，底层调用 `grilling`。 | **你只有模糊想法时**：起新项目、写新模块、做技术方案选型或架构评审前，用它倒逼自己把边界条件与取舍一次想透。 | [`grill-me`](./skills/grill-me/SKILL.md) / [`grilling`](./skills/grilling/SKILL.md) |
| **`reframe`** | Poteto (`pstack`) | 针对你的项目提炼 **8~12 个最关键的领域专业术语**（附释义、真实项目/论文案例及跨领域类比），再用专家行话重写你的需求描述（“你只能问出你想象得到的东西”）。 | 跨领域做不熟悉的方向（如后端做前端动效/音视频、非游戏开发者调游戏手感），先补齐行话再给 AI 下指令。 | [`SKILL.md`](./skills/reframe/SKILL.md) |
| **`sharpen`** | Poteto (`pstack`) | **让提示词更深，而不是更大**。从顶级专家视角补齐 4 维度：①高手必做但你漏掉的步骤；②最原始的数据/材料入口；③具体方法与工具；④客观外部验收标准，再重写 Prompt（鼓励用极端目标逼出架构级方案）。 | 性能优化、核心模块重构、调研分析等希望拿到专家级结果、不满足于 AI 表面微调的任务。 | [`SKILL.md`](./skills/sharpen/SKILL.md) |
| **`to-spec`** | Matt Pocock | **隔离讨论与编码上下文**：不继续追问，直接将前面冗长杂乱的对话提炼为结构严密的技术规格文档（背景、术语表、测试接缝、边界与验收标准），并发布到 Issue Tracker。 | 经过多轮讨论（如 `grill-me` / `in-your-own-words`）敲定方案后，准备新开干净会话写代码前沉淀唯一真相源。 | [`SKILL.md`](./skills/to-spec/SKILL.md) |
| **`to-tickets`** | Matt Pocock | 将 Spec 或计划按**垂直切片（Tracer-Bullet Vertical Slices）**拆解为多张端到端闭环小票，显式标注阻塞依赖，每张工作量刚好适配一个独立干净的上下文窗口。 | 中大型需求或迁移项目，避免单个窗口改几十个文件导致上下文污染、后半段失忆。 | [`SKILL.md`](./skills/to-tickets/SKILL.md) |

---

### 3. 任务实施与协作（Execution & Verification）

> **目标**：验证先行，用可自动运行的实证回路和测试契约约束 AI 产出，并支持多模型/人机顺畅交接。

| Skill | 来源 | 核心原理与介绍 | 典型应用场景 | 入口 |
| :--- | :--- | :--- | :--- | :--- |
| **`create-verification-skill`** | Poteto (`pstack`) | **验证先行 / 实证主义**：先分析项目如何启动、自动化驱动（浏览器/模拟器/PTY/HTTP）与采集证据，生成项目专属的验证 Skill 及模块用例索引，让 AI 改完代码自己运行、自查、自修复。 | 新建或接手 Web / 移动端 / CLI / 后端服务项目时，第一时间给项目装上 AI 可重复执行的自动化验收闭环。 | [`SKILL.md`](./skills/create-verification-skill/SKILL.md) |
| **`tdd`** | Matt Pocock | 通用 **红 → 绿 → 重构** 循环（附 `tests.md` 与 `mocking.md` 指南），强调通过公开接口测试**外部行为**而非内部实现，防止 AI 顺着写错的代码反推测试。 | 新功能开发、核心业务逻辑/状态机/算法实现，需要高耐久度且重构不脆的自动化测试护栏。 | [`SKILL.md`](./skills/tdd/SKILL.md) |
| **`tdd-bugfix`** | Poteto (`pstack` `tdd`) | 聚焦 **Bug 修复与回归测试**（原名 `tdd`，本仓库重命名为 `tdd-bugfix` 避免冲突）：先写最小可稳定复现 Bug 的失败测试，再以最小改动修复并跑通；不适合写测试的高成本场景则理性跳过。 | 线上排障与缺陷修复，禁止 AI 盲猜改代码，先用红灯回归用例证明问题真实存在且修复彻底。 | [`SKILL.md`](./skills/tdd-bugfix/SKILL.md) |
| **`handoff`** | Matt Pocock | 将当前会话压缩为标准**交接文档**（写到系统临时目录，带时间戳、已验证状态、待办及推荐调用的下一个 Skill，不重复抄写已有 Spec/Issue），实现零损耗接力。 | 切换更擅长的模型（如规划模型切编码模型）、切换 Agent 工具，或当前会话上下文即将打满时无缝续命。 | [`SKILL.md`](./skills/handoff/SKILL.md) |
| **`bro`** | Poteto (`pstack`) | 剥离一切技术黑话与八股模板，强制 AI 像正常人聊天一样用**简明大白话**重述刚才的结论或进度。 | 让 AI 长时间/通宵跑完任务后快速对齐进展，或 AI 吐出一大段晦涩底层报告需要瞬间看懂重点时。 | [`SKILL.md`](./skills/bro/SKILL.md) |

---

### 4. 复盘、纠偏与架构演进（Review & Harness Evolution）

> **目标**：把每次 AI 犯错转化为工程环境的确定性护栏，持续瘦身文档负债并演进代码架构。

| Skill | 来源 | 核心原理与介绍 | 典型应用场景 | 入口 |
| :--- | :--- | :--- | :--- | :--- |
| **`correct`** | Poteto (`pstack`) | 落地**AI 信任倒金字塔法则**：扫描历史重复犯错类别，按确定性优先级从高到低根治——①架构消除 → ②类型系统拦截 → ③Lint 卡点 → ④自动化测试 → ⑤最后才写规则文档，并用真实历史错误验证护栏生效。 | AI 在同一仓库里反复踩同一个坑时，用工程约束彻底封死犯错路径，而不是无限往 `AGENTS.md` 里贴禁令。 | [`SKILL.md`](./skills/correct/SKILL.md) |
| **`retro`** | Matt Pocock | 对刚结束的编码会话做**工程环境复盘**：排查 AI 是否花大量时间盲找文件、重复无效工具调用、缺少检查护栏，输出改进仓库导航、脚本、Lint 与文档的清单。 | 完成重要功能或经历“AI 反复绕弯”的会话后，借复盘持续升级项目的 AI 工作环境（Harness）。 | [`SKILL.md`](./skills/retro/SKILL.md) |
| **`no-prose`** | Poteto (`pstack`) | **非结构化文本即负债**：审计 `AGENTS.md` / rules / skills 等自然语言文档，删除代码已表达的内容，将可强制约束的规则转为类型/Lint/测试，剩余规则用**盲测消融实验**决定去留。 | 仓库长期迭代后规则文档越来越长、互相冲突、消耗大量上下文且让 AI 变笨时，做一次彻底体检与瘦身。 | [`SKILL.md`](./skills/no-prose/SKILL.md) |
| **`improve-codebase-architecture`** | Matt Pocock | 扫描高频修改区域，识别浅模块与边界耦合问题，生成带**架构对比图与收益评估的 HTML 报告**，选定重构方案后自动衔接 `grilling` 细化落地设计。 | 项目演进数月后改小需求牵一发而动全身、准备还技术债或系统化重构老代码库时。 | [`SKILL.md`](./skills/improve-codebase-architecture/SKILL.md) |

---

### 5. 配套支撑依赖 Skills（Supporting Dependencies）

> 以下 3 个 Skill 被上述主流程 Skill 在内部直接调用；一键安装全库时会自动装好，保证开箱即用不缺依赖。

| Skill | 来源 | 被谁调用 | 作用简介 | 入口 |
| :--- | :--- | :--- | :--- | :--- |
| **`codebase-design`** | Matt Pocock | `improve-codebase-architecture`、`tdd` | 提供深模块设计的统一架构词汇表（module / interface / depth / seam / adapter / leverage / locality）与双方案并行设计范式。 | [`SKILL.md`](./skills/codebase-design/SKILL.md) |
| **`writing-for-agents`** | Matt Pocock | `retro` | 面向 Agent 编写 `AGENTS.md`、Skills 与导航文档的风格指南（控长度、重指针、少废话）。 | [`SKILL.md`](./skills/writing-for-agents/SKILL.md) |
| **`principle-encode-lessons-in-structure`** | Poteto (`pstack`) | `no-prose` | “把教训编码进结构而非散文”的核心工程原则，指导在消融文档前优先用结构与检查替代文字约束。 | [`SKILL.md`](./skills/principle-encode-lessons-in-structure/SKILL.md) |

---

### 推荐组合工作流（Workflow Cheat Sheet）

```text
1. 需求对齐   ──▶ 思路清晰用 in-your-own-words；思路模糊用 grill-me
                 跨领域补行话用 reframe；追求专家深度用 sharpen
2. 规格切片   ──▶ to-spec 沉淀规格文档 ──▶ to-tickets 垂直切片拆票
3. 验证与编码 ──▶ 首次建项目先跑 create-verification-skill
                 开新窗口逐票执行：新功能用 tdd，修缺陷用 tdd-bugfix
                 发起 PR / 写文档前跑 humanizer 去 AI 味与排雷
                 换模型/续窗口用 handoff；看大白话进度用 bro
4. 复盘与演进 ──▶ 会话结束跑 retro；反复犯错跑 correct；文档臃肿跑 no-prose
                 周期性还技术债跑 improve-codebase-architecture
```

---

## Architecture

```text
agent-kit/
├── AGENTS.md                               # AI Agent 自治协作规范与零泄密红线
├── README.md                               # 仓库总览、Skill 目录与应用场景指南
├── LICENSE                                 # MIT License
├── THIRD_PARTY_NOTICES.md                  # 上游开源 Skill 署名与 MIT 许可声明
├── .gitignore / .gitattributes             # 凭据屏蔽与跨平台 LF 换行强制策略
├── .githooks/pre-commit                    # 提交前本地自动敏感信息阻断
├── .github/workflows/secret-check.yml      # Push / PR 云端 CI 敏感信息门禁
├── skills/                                 # 标准 Agent Skills（npx skills 自动发现目录，共 21 个）
│   ├── vps-proxy-deploy/                   # [原创] 双协议抗探测代理节点部署
│   ├── humanizer/                          # [原创] GitHub PR/Diff 与中英文文本去 AI 味审核
│   ├── in-your-own-words/                  # [需求] 复述对齐
│   ├── grill-me/ & grilling/               # [需求] 决策树追问
│   ├── reframe/                            # [需求] 领域术语重构
│   ├── sharpen/                            # [需求] 专家级提示词打磨
│   ├── to-spec/ & to-tickets/              # [需求] 规格沉淀与垂直切片
│   ├── create-verification-skill/          # [实施] 项目实证验收闭环生成
│   ├── tdd/ & tdd-bugfix/                  # [实施] 测试驱动开发与 Bug 回归测试
│   ├── handoff/ & bro/                     # [实施] 跨会话交接与大白话同步
│   ├── correct/ & retro/                   # [复盘] 倒金字塔纠偏与环境复盘
│   ├── no-prose/                           # [复盘] 规则文档工程化与消融瘦身
│   ├── improve-codebase-architecture/      # [架构] 热点扫描与 HTML 重构报告
│   └── codebase-design/                    # [依赖] + writing-for-agents / principle-encode-lessons-in-structure
├── playbooks/                              # 工程实战手册与架构沉淀
│   ├── infrastructure/                     # 云原生、网络、Linux 调优与自动化部署
│   ├── ai-engineering/                     # AI Agent 编排、RAG、评测与工程实践
│   └── distributed-systems/                # Go 后端、高并发治理与存储架构
└── tooling/                                # 跨平台安装与安全扫描工具链
    ├── install-skills.ps1 / .sh
    └── check-secrets.ps1 / .sh
```

---

## Security & Secret Hygiene

1. **规范前置**：[AGENTS.md](./AGENTS.md) 明确界定公开仓库边界与占位符规范（统一使用 RFC 5737 示例 IP `203.0.113.10` 与 `<PLACEHOLDER>`）。
2. **目录隔离**：[.gitignore](./.gitignore) 自动屏蔽 `.env*`、`*.key`、`*.pem`、`*.ppk`、`*secret*`、`*-clash.yaml` 等潜在凭据产物。
3. **本地提交门禁**：激活 `git config core.hooksPath .githooks` 后，每次 `git commit` 自动触发 `tooling/check-secrets.{ps1,sh}` 扫描私钥、Token、UUID、真实公网 IPv4、Secret Gist URL 与邮箱。
4. **云端 CI 兜底**：GitHub Actions `Secret Guard` 工作流在每次 `push` 与 `pull_request` 时独立执行全库复检。

```powershell
# 手动触发脱敏扫描（Windows / macOS / Linux）
powershell -ExecutionPolicy Bypass -File .\tooling\check-secrets.ps1
bash ./tooling/check-secrets.sh
```
