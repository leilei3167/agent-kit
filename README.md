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

`agent-kit` 是一个面向多端 AI Agent 的**工程能力工具箱与架构实战手册**：将经过生产环境验证的基础设施自动化流程封装为可跨设备一键分发的 **Agent Skills**，并沉淀系统工程、AI 应用与分布式架构的可复用 **Playbooks**。

> [!CAUTION]
> **Zero-Secret Public Repository Policy**
> 本仓库为公开仓库，严格遵循零敏感信息原则：任何真实 IP、密钥、Token、Gist ID、个人邮箱及私有配置均禁止入库，并受本地 `.githooks/pre-commit` 与 GitHub Actions `Secret Guard` 双重自动拦截（规范详情见 [AGENTS.md](./AGENTS.md)）。

---

## Quick Start

无需 Clone 仓库、无需配置 Git 鉴权，在任意新设备上即可通过 [`npx skills`](https://skills.sh/) 直接拉取并分发至 **Antigravity**、**Claude Code**、**Codex**、**Cursor** 等主流 Agent Harness：

```bash
# 交互式 TUI（推荐：方向键 + 空格自由勾选 Skill、目标 Harness 与安装作用域）
npx skills add leilei3167/agent-kit

# 非交互式一键全局安装全部 Skills
npx skills add leilei3167/agent-kit -g -y

# 仅安装单个 Skill
npx skills add leilei3167/agent-kit@vps-proxy-deploy -g -y

# 后续同步最新版本 / 卸载全局 Skill
npx skills update
npx skills remove -g
```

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

| Skill | Scope | Description | Entrypoint |
| :--- | :--- | :--- | :--- |
| **`vps-proxy-deploy`** | Cloud-Agnostic Linux | 引导式信息采集 + 执行前变更清单强制确认；在任意 Debian/Ubuntu/RHEL 系 VPS（搬瓦工/DMIT/GCP/AWS/Oracle 等）无损部署 `sing-box`（`VLESS-Reality` + `Hysteria2` 独立表端口跳跃），支持 Secret Gist / 局域网临时 URL / 本地分享三模交付。 | [`SKILL.md`](./skills/vps-proxy-deploy/SKILL.md) |

---

## Architecture

```text
agent-kit/
├── AGENTS.md                        # AI Agent 自治协作规范与零泄密红线
├── README.md
├── LICENSE                          # MIT License
├── .gitignore / .gitattributes      # 凭据屏蔽与跨平台 LF 换行强制策略
├── .githooks/pre-commit             # 提交前本地自动敏感信息阻断
├── .github/workflows/secret-check.yml # Push / PR 云端 CI 敏感信息门禁
├── skills/                          # 标准 Agent Skills（npx skills 自动发现目录）
│   └── vps-proxy-deploy/
├── playbooks/                       # 工程实战手册与架构沉淀
│   ├── infrastructure/              # 云原生、网络、Linux 调优与自动化部署
│   ├── ai-engineering/              # AI Agent 编排、RAG、评测与工程实践
│   └── distributed-systems/         # Go 后端、高并发治理与存储架构
└── tooling/                         # 跨平台安装与安全扫描工具链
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
