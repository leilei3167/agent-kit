# AGENTS.md

> [!CAUTION]
> **公开仓库警示：`leilei3167/agent-kit` 为公开仓库（Public Repository），任何提交都对互联网完全可见。**
> 严禁包含任何敏感、私密或机密信息。任何 AI Agent 在编辑、重构或提交本仓库前，必须先阅读并严格遵守以下操作规范。

---

## 一、仓库结构与职责边界

| 路径 | 职责定位 | 维护规范 |
|---|---|---|
| `skills/<skill-name>/` | 生产级可复用 Agent Skills（兼容 `npx skills` 与 Antigravity） | 必须包含 `SKILL.md`（YAML frontmatter `name`、`description`），自动化脚本放入 `scripts/`，长篇文档与脱敏模板放入 `references/`。 |
| `playbooks/infrastructure/` | 云基础设施、网络调优、Linux 运维、容器与部署实战手册 | 仅记录可复用的通用架构、排障模式与脱敏命令。 |
| `playbooks/ai-engineering/` | AI Agent 编排、RAG、评测体系与 Prompt 工程实践 | 仅沉淀通用技术方案与学习笔记，严禁写入公司内部业务代码或个人 API Key。 |
| `playbooks/distributed-systems/` | Go 后端、高并发治理、微服务与存储中间件架构沉淀 | 保持结构化，使用通用示例配置与基准方法。 |
| `tooling/` | 跨平台安装与安全检查工具链 | `.ps1`（Windows）与 `.sh`（macOS/Linux，必须保持纯 LF `\n`）同步维护。 |
| `.githooks/` & `.github/workflows/` | 本地 `pre-commit` 与 GitHub Actions `Secret Guard` 门禁 | 严禁使用 `--no-verify` 跳过检查或削弱扫描规则。 |

---

## 二、Skill 设计与可移植性规范

1. **命名规范**：Skill 目录名与 `SKILL.md` frontmatter 中的 `name` 保持一致，采用小写 `kebab-case`（如 `vps-proxy-deploy`）。
2. **云厂商与环境解耦**：运维类 Skill 不得绑定单一云厂商或本机硬编码路径，应以通用 Debian/Ubuntu SSH 流程为主干，云平台差异拆入 `references/`。
3. **渐进式披露**：`SKILL.md` 保持精简可执行；复杂执行脚本放 `scripts/`，长文档与脱敏配置模板放 `references/`，使用相对路径引用。
4. **换行符策略**：所有 `.sh` 脚本与 `.githooks/pre-commit` 必须保持纯 **LF (`\n`)**（仓库根目录 `.gitattributes` 已强制约束）。

---

## 三、强制公开仓库安全红线（Zero-Secret Policy）

1. **绝对禁止入库的内容**：
   - **真实公网 IPv4 / IPv6**：文档示例统一使用 RFC 5737 保留网段（如 `203.0.113.10`）或 `<SERVER_IP>` 占位符。
   - **任何密钥与鉴权凭据**：UUID、REALITY 公私钥 / ShortID、Hysteria2 / SSH 密码、私钥文件（`.key` / `.pem` / `.ppk`）、GitHub Token（`ghp_` / `gho_` / `github_pat_`）、各类 API Key（`sk-` / `AIza` / `AKIA`）。
   - **个人私密标识**：GitHub Secret Gist ID、真实订阅 URL、云平台 Project ID / Billing Account ID、个人邮箱、真实账号密码。
   - **真实环境配置文件与公司私有资产**：任何已填充凭据的 Clash / sing-box 配置文件（只允许提交带 `<PLACEHOLDER>` 的模板），以及工作单位私有代码或客户数据。
2. **每次提交前必跑检查清单**：
   - [ ] 确认本地 Hook 已激活：`git config core.hooksPath .githooks`
   - [ ] 运行扫描脚本并确认退出码为 `0`：
     - Windows：`powershell -ExecutionPolicy Bypass -File tooling/check-secrets.ps1`
     - macOS/Linux：`bash tooling/check-secrets.sh`
   - [ ] 执行 `git diff --cached` 人工逐行复核后再 `git commit` 与 `git push`。
