# PR, Commit, Issue & Diff Anti-Slop Audit Reference

Use this reference when auditing GitHub PR descriptions, commit messages, issue reports, code review replies, or code diffs before submission.

The goal is not hiding legitimate tool assistance—it is eliminating the **low-effort, over-polished, unaccountable patterns ("AI slop")** that trigger instant rejection labels like `extractive` (LLVM) or `closed-as-slop` (vLLM).

---

## 1. PR Description & Review Reply Tells

### 1.1 The "Corporate Template" Giveaway
- **Signal**: Multi-section essay (`## Summary`, `## Motivation`, `## Key Changes`, `## Impact`, `## Testing Strategy`, `## Checklist`) with emojis (`🚀`, `✅`, `🔧`) for a small or medium patch.
- **Why maintainers hate it**: Humans write proportional descriptions. A 20-line fix with a 40-line formatted brochure screams machine-generated text.
- **Fix**: Replace with 1–2 short paragraphs (3–6 sentences total): **what broke / why**, **what this changes**, and **exact command run to verify**.

### 1.2 Diff-Recap-Only Description
- **Signal**: Bullet list narrating every touched file (`Updated foo.go to add check; Updated foo_test.go to add unit test`).
- **Why it fails**: Maintainers can read the diff themselves. Recapping *what* changed while omitting *why* signals the author does not understand the trade-off.
- **Fix**: Delete file-by-file narration. State the root cause, why this fix beats the obvious alternative, and any deliberate scope boundary.

### 1.3 Uncanny Confidence & Puffery
- **Signal**: Over-eager self-praise (*"cleanly resolves"*, *"elegantly handles"*, *"comprehensive fix"*, *"ensures robustness"*, *"production-ready"*) and zero acknowledgment of edge cases or design trade-offs.
- **Human target**: Matter-of-fact tone. Where a choice is genuinely debatable, natural human phrasing (*"Put this in `X` rather than `Y` to avoid touching the hot path; happy to move it if preferred"*) builds trust.

### 1.4 Chatbot & Review-Loop Residue
- **Signal**: *"Thank you for the insightful review! You're absolutely right!"*, *"Great catch! I have updated the PR to address your valuable feedback:"* followed by a numbered breakdown of every typo fix.
- **Fix**: Reply like a peer engineer: *"Good catch, fixed in `<short-sha>`."* or *"Done—moved the check into `validate()`."*

---

## 2. Commit Metadata & Upstream Policy Checks

Inspect `git log` and the target repository's `AGENTS.md`, `AI_POLICY.md`, or `.github/PULL_REQUEST_TEMPLATE.md`:

1. **Trailer hygiene**:
   - Check for auto-injected `Co-authored-by:` lines naming an AI tool or `<noreply@example.com>`-style bot address.
   - **LLVM (`llvm/llvm-project`)**: forbids AI-generated PR descriptions, forbids using AI on `good first issue`, and forbids `Co-authored-by:` for AI tools (use `Assisted-by:` when disclosing).
   - **QEMU**: forbids AI-generated text in commit messages, cover letters, and maintainer replies; uses `AI-used-for:` when appropriate.
   - **vLLM / PyTorch / Volcano / Argo**: follow the repository's PR template disclosure checkboxes honestly—never lie about tool usage, and never submit unverified output.
2. **Commit message style**:
   - Match the repo's recent 10 commits (`git log -n 10 --oneline`) in prefix format, capitalization, and brevity.
   - Cut multi-paragraph AI commit bodies that merely restate the diff.

---

## 3. Code Diff Slop Checks (Deletion-First Audit)

When `git diff` is available, audit the actual code changes with a **deletion-first** mindset:

### 3.1 Scope Creep ("Fixing the Thing Next to the Thing")
- Flag unrelated formatting tweaks, import re-sorting, docstring rewrites, or refactors in lines untouched by the actual bug/feature.
- **Fix**: Revert every hunk not strictly needed for the PR's stated goal.

### 3.2 Speculative Fallbacks & Defensive Bloat
- Flag impossible null/nil checks, broad `try/except Exception` swallowers, redundant fallback branches, or compatibility shims added "just in case" without a reachable failure path.
- **Fix**: Delete speculative code; handle only real failure modes matching the codebase's existing error convention.

### 3.3 Narrating Comments
- Flag comments that paraphrase the next line (`// Check if user is nil`, `# Iterate over items and process them`) or announce section banners (`// === Helper Functions ===`).
- **Fix**: Delete literal comments. Keep comments only for non-obvious invariants, protocol quirks, or workarounds (explaining *why*).

### 3.4 Verification Theater & Test Bloat
- Flag tests that over-mock the unit under test, assert only trivial invariants (e.g., `assert result is not None` when a specific value matters), duplicate existing test coverage across 6 nearly identical cases, or claim unchecked test runs in the PR body.
- **Fix**: Trim to the minimal deterministic test that fails before the fix and passes after it. Report only commands actually executed locally.

---

## 4. Before / After PR Example

**AI-sounding draft (High Risk):**
> ## Summary
> This PR provides a comprehensive and robust fix for a critical race condition in the queue manager.
> ## Key Changes
> - Updated `pkg/scheduler/queue.go` to properly acquire the mutex lock before modifying the active map.
> - Added defensive nil checks to ensure stability under all edge cases.
> - Added comprehensive unit tests in `pkg/scheduler/queue_test.go`.
> ## Verification
> - All unit tests pass.

**Humanized rewrite (Low Risk):**
> Fixes a data race when `CreateQueue` and `DeleteQueue` access `activeQueues` concurrently (caught under `go test -race`).
>
> `DeleteQueue` was deleting from `activeQueues` outside `q.mu`. This moves the map deletion under the existing lock and adds a concurrent create/delete regression test in `pkg/scheduler/queue_test.go`.
>
> Tested locally with `go test -race ./pkg/scheduler/...`.
