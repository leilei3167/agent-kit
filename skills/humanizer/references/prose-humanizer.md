# Bilingual Prose Humanizer Reference (English & Chinese)

Use this reference when auditing or rewriting articles, technical documentation, resumes, design docs, emails, or messages.

**Reminder**: Patterns below are diagnostic clues, not mechanical word bans. Keep any phrase that carries real meaning, precision, or matches the author's natural voice.

---

## 1. Cross-Language Structural Tells (EN & ZH)

### 1.1 Staging Instead of Stating
- **Not-X-but-Y contrast crutch**: *"It's not just about speed, it's about reliability."* / *"这不仅是技术升级，更是一次范式跃迁。"*
  - **Fix**: State the actual point directly unless the contrast itself is a genuine misconception you are correcting.
- **Throat-clearing openers**: *"In today's fast-paced landscape..."*, *"Here's the thing:"*, *"Let's dive in."* / *"随着人工智能的飞速发展……"*, *"在当今竞争激烈的环境下……"*, *"值得注意的是……"*, *"不难发现……"*
  - **Fix**: Cut the run-up; start on the first sentence that carries information.
- **Punchy one-line closers & fake profundity**: Ending paragraphs with dramatic fragments (*"That changes everything."*, *"Simple as that."*) or hollow wrap-ups (*"未来可期"*, *"让我们共同拭目以待"*).
  - **Fix**: End on the concrete fact, consequence, or next step.
- **Arguing with a strawman**: *"Some might say X is dead. They're wrong."* / *"很多人以为……其实不然。"*
  - **Fix**: Drop the imaginary opponent unless responding to a real claim.

### 1.2 Metronomic Rhythm & Rule-Driven Structure
- **Forced triads (Rule of Three)**: Grouping everything into neat three-adjective or three-clause lists (*"fast, scalable, and resilient"* / *"高效、稳定、可扩展"*).
  - **Fix**: Use two items or one concrete item whenever the third is filler.
- **Uniform sentence length & repeated openings**: Three+ consecutive sentences with identical cadence or starting with the same transition (`Furthermore`, `Moreover`, `Additionally` / `此外`, `同时`, `因此`, `不仅如此`).
  - **Fix**: Vary short and medium sentences; let logical flow replace mechanical linkers.
- **Em-dash overuse**: Using `—` / `——` as a universal connector in every paragraph.
  - **Fix**: Prefer periods, commas, or parentheses where simpler.
- **False agency / missing actor**: Inanimate abstractions performing human actions (*"The architecture empowers teams to..."*, *"The shift highlights..."* / *"该方案赋能业务实现了……"*).
  - **Fix**: Name who actually did what.

### 1.3 Inflation, Buzzwords & Formatting Tricks
- **Inflated significance**: Vague importance claims without concrete evidence (*"plays a pivotal role"*, *"a testament to"*, *"game-changing"* / *"具有重要意义"*, *"里程碑式突破"*, *"深度赋能"*, *"全方位打造"*).
  - **Fix**: Replace with the real mechanism or measurable outcome—or cut if the source has no evidence (do not invent data).
- **Stock English AI words (context-dependent clues)**: `delve`, `tapestry`, `landscape`, `underscore`, `pivotal`, `nuanced`, `foster`, `seamless`, `leverage` (as filler), `robust` (when unsubstantiated), `comprehensive`.
- **Bold as decoration**: Bolding the lead phrase of every bullet (`- **Performance**: ...`, `- **Reliability**: ...`) when plain prose or simpler bullets read cleaner.
- **Heading echoed in first sentence**: A heading followed by a sentence that merely restates the heading word-for-word.
- **Chatbot residue**: *"Sure, here's..."*, *"Hope this helps!"*, *"As an AI..."*, *"Feel free to let me know if..."* / *"当然可以"*, *"希望对你有帮助"*, *"以下是为您整理的……"*.

---

## 2. Chinese-Specific AI Tells (中文专项检查)

1. **层叠的“的”字长定语**：把英文长从句直译成连续三四个“的”（如“一个基于分布式架构的、面向高并发场景的、具备容错能力的调度系统”）。
   - **Fix**：拆成主谓短句，按动作顺序说清楚。
2. **“进行 + 动词”冗余官腔**：如“对数据进行清洗”、“针对接口进行压测”、“进行深入分析”。
   - **Fix**：直接用动词：“清洗数据”、“压测接口”、“分析”。
3. **翻译腔被字句堆叠**：在无需强调被动时频繁出现“被处理”、“被验证”、“被显著提升”。
   - **Fix**：补回主语，改为主动句。
4. **机械四字格排比**：句中堆砌无实际信息增量的四字词（“降本增效、提质扩容、稳健运行、行稳致远”）。
   - **Fix**：删掉空洞四字词，保留真正有事实支撑的那一个。
5. **僵硬三段式连接**：每段机械套用“首先……其次……最后……”或“一方面……另一方面……”。
   - **Fix**：确实有先后顺序时可保留；纯并列观点直接分点或自然分段。
6. **公关腔/总结腔收尾**：“综上所述，……不仅……而且……为未来奠定了坚实基础。”
   - **Fix**：讲完最后一条信息直接收尾，或落到具体行动项。

---

## 3. Genre Calibration (Do Not Over-Humanize)

| Genre | Keep | Trim |
|---|---|---|
| **Technical docs / Architecture specs** | Exact terminology, conditions, versions, structured tables, necessary passive voice | Puffery, throat-clearing intros, vague claims |
| **Resumes** | Concise action-result density, exact metrics, domain keywords | Hollow buzzwords (`赋能`/`深度打造`), inflated ownership |
| **Blogs / Essays / Comments** | First-person stance, humor, hesitation, uneven rhythm, concrete anecdotes | Robotic symmetry, formulaic transitions, moralizing closers |
| **Chat / Slack / WeCom** | Lowercase/casual phrasing, fragments, direct asks | Corporate politeness wrappers, multi-paragraph formatting |

---

## 4. Before / After Examples

**English Technical Note — Before:**
> In today's rapidly evolving cloud-native ecosystem, observability plays a pivotal role. It's not just about collecting logs—it's about empowering engineers with comprehensive, real-time, and actionable insights.

**English Technical Note — After:**
> Logs alone rarely tell you why a service slowed down. Tracing the request across queues and storage lets you find the actual bottleneck in minutes.

**Chinese Technical Summary — Before:**
> 值得注意的是，通过对检索链路进行全面优化，我们不仅显著提升了问答准确率，更为后续的业务拓展奠定了坚实基础，实现了降本增效的双重突破。

**Chinese Technical Summary — After:**
> 把检索服务迁到 Go 并加上双阈值分流后，跨组排查慢的问题解决了，Bad Case 定位也从跨天压到了分钟级。
