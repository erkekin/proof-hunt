---
name: proof-hunt
description: >-
  Hybrid formal-verification bug and optimization hunting workflow combining
  Lean 4 (`bv_decide`, `omega`, Hoare-logic invariants), Project Big Sleep–style
  hypothesis & variant auditing, and Meta `code-proof` (Breeze fast-path vs.
  slow-path equivalence, approximation ledgers, differential testing, and
  mandatory untouched-source reproduction). Use when auditing open-source or
  production repositories for high-impact bugs, proving performance
  optimizations equivalent, or preparing verified upstream PRs.
---

# Proof Hunt — Formal Bug & Optimization Discovery

`proof-hunt` is a disciplined, multi-pillar workflow for finding **genuinely unintentional, high-impact bugs** and **provably-equivalent optimizations** in real codebases—without wasting time on false positives, duplicate issues, or style nits.

It combines five battle-tested techniques into one pipeline:
1. **Hypothesis & Variant Auditing** *(Google Project Big Sleep)*: Target high-risk surfaces, form falsifiable failure hypotheses, and sweep sibling functions once a bug class is found.
2. **Exhaustive Bitvector & Arithmetic Proving** *(`lean-verify` / Lean 4 `bv_decide` & `omega`)*: Prove properties across all $2^{32}$ / $2^{64}$ / $\mathbb{Z}$ inputs, extract exact counterexamples, and **re-prove patches** across 32-bit and 64-bit domains.
3. **Breeze / Hoare-Logic & Equivalence Discipline** *(Meta `code-proof`)*: Check stateful loop-exit invariants and concurrency interleavings, verify **fast-path vs. slow-path equivalence** (uncovering both divergence bugs and safe optimizations), track model approximations, and **difftest** models against the real runtime.
4. **Protocol Trace & Refinement Discipline** *(Google DeepMind AlphaProof Code / `code-verification`)*: Keep trusted specifications tiny and human-auditable (minimal TCB, zero `sorry`), model multi-step adversarial message/state traces (Dolev-Yao style for auth, handshakes, framing, and sessions), and inspect lowered IR / compiled behavior where UB or optimizer assumptions can diverge from source intent.
5. **Empirical Reproduction & Upstream PR Hygiene**: Never report an unconfirmed lead; verify on untouched `origin/<base>`, check upstream issues/PRs for duplicates, and require fail-before / pass-after tests plus clean linter runs.

---

## Core Rules (Non-Negotiable)

- **No unconfirmed leads.** A Lean counterexample or static suspicion is only a *lead* until reproduced on untouched source with a legal caller input.
- **No intentional behavior.** Check existing unit tests, docstrings, and comments before calling a trap or edge case a bug.
- **Always check `origin/<default>` and upstream issues/PRs first.** Never duplicate an open/closed PR or report a bug already fixed on `main`.
- **Re-prove the patch.** Fixes frequently introduce new boundary regressions (e.g., 64-bit sign-bit shifts or overflow). Always re-verify the patched code in Lean and via native tests.
- **Time-box scouting.** Spend **5–10 minutes per target** (or launch parallel time-boxed scouts). Drop dead ends fast and record positive coverage.

---

## The 6-Phase Workflow

### Phase 1: Target Triage & Surface Prioritization
Focus on high-impact surfaces where subtle edge cases hide from unit tests:
1. **Fast-path vs. slow-path pairs** (SIMD/chunked vs. scalar, ASCII vs. UTF-8, static-table vs. dynamic fallback, contiguous vs. non-contiguous).
2. **Untrusted-input parsers & codecs** (HTTP, HPACK, Base64/Base32, JSON, Protobuf/TextFormat, ASN.1, ZIP, URL, Date/Calendar).
3. **Bit-level, integer, & rounding arithmetic** (shifts near `bitWidth`, 32-bit vs. 64-bit `Int`/`UInt`, ring-buffer wraparound, `floorDiv`, `toNearestOrEven` rounding).
4. **Stateful loops & cursor/iterator invariants** (post-loop exhaustion checks, cursor rewind on parse failure, recursive filesystem traversal, slice/index math).
5. **Concurrency & shared state** (locks, atomics, ring buffers, channel handlers, actor reentrancy).
6. **Multi-step protocol & auth state machines** (Dolev-Yao adversarial message sequences across HTTP/2 streams, WebSocket/TLS/X.509/JWT verification, session/cookie/redirect handling, and connection pooling) plus **unsafe/UB lowering boundaries** where compiled IR/assembly can violate source-level assumptions.

See [references/hunting-patterns.md](references/hunting-patterns.md) for the full pattern catalog.

### Phase 2: Time-Boxed Scouting & Hypothesis Generation
For each candidate file/function (5–10 min budget):
- Read the implementation alongside its docstring and callers (verify public reachability!).
- Form a concrete, falsifiable hypothesis:
  - *Equivalence*: `fastPath(x) == slowPath(x)` for all valid `x`?
  - *Loop exit*: Does the post-loop guard check the right iterator/cursor/bound?
  - *Error rollback*: When a speculative parse fails, is the cursor rewound before fallback?
  - *Boundary domain*: What happens at `0`, `1`, `-1`, `Int.min`, `Int.max`, `bitWidth - 1`, `bitWidth`, exact halfway ties, or 32-bit targets?
- If a bug is found, **immediately check sibling functions** in the same file/module for copy-paste variants.

### Phase 3: Formal Modeling & Verification (Lean 4)
When the property involves arithmetic, bitmasks, shifts, wraparound, rounding, or fast-path/slow-path equivalence:
1. Write a minimal, self-contained Lean 4 model in a scratch directory (never pollute the target repo). Keep the trusted specification tiny and clearly separated from proof tactics (minimal TCB, zero `sorry`), so you cannot accidentally prove a vacuous spec.
2. Explicitly note any modeling simplifications (`exact` / `over` / `under` / `divergent`).
3. Run `bv_decide` (for fixed-width `BitVec 32` / `BitVec 64` bitmath) or `omega` (for unbounded `Int` arithmetic/rounding) to either:
   - **Refute** and extract a concrete counterexample witness, or
   - **Prove** an optimization/patch holds for *all* inputs in domain.
4. **Difftest** the Lean model (`#eval`) against the real runtime (`swift -e`, `python3`, `cc`, etc.) on boundary inputs to rule out modeling gaps.

See [references/lean-verification.md](references/lean-verification.md) for Lean 4 templates and pitfalls to avoid.

### Phase 4: Untouched-Source Reproduction & Deduplication
Before reporting a bug or drafting a fix:
1. Fetch the latest upstream base branch (`git fetch origin <base>`) and confirm the bug still exists at `origin/<base>`.
2. Search upstream issues and PRs (`gh issue list --state all` and `gh pr list --state all`) for relevant symbols, filenames, and keywords.
3. Reproduce the bug live on **untouched source** via the project's test suite or minimal driver (e.g., `swift -e` / `swift test`), confirming real callers can supply the witness.
4. Inspect existing tests in the target area to confirm the behavior is genuinely unintentional (not a documented trade-off).

### Phase 5: Patch, Re-Prove, Test, and Format
1. Read `CONTRIBUTING.md`, PR templates, and repo formatter configs (`.swift-format`, `rustfmt.toml`, etc.).
2. Cut a clean branch directly from `origin/<target-base>` (verify the repo's active target branch!).
3. Write minimal regression tests **first** and confirm they **fail before the patch**.
4. Apply the minimal, idiomatic fix.
5. **Re-prove the patched logic in Lean 4** (including 32-bit & 64-bit domains and mutant checks) to ensure the fix introduces zero new boundary regressions.
6. Run the project's test suite and strict linter/formatter (`swift format lint --strict`, etc.) until 0 failures and 0 warnings.

### Phase 6: Upstream PR Delivery
- Verify `git log origin/<base>..HEAD` shows only your intended commit(s) and `git diff --stat` touches only the intended files.
- Open the PR with:
  - Root cause and exact triggering witness
  - Concise explanation of the fix (and Lean proof / equivalence claim if applicable, with clear scope boundaries)
  - Verification summary (tests failed before / passed after, formatter clean)
- Optional (when you have write access to the target repo): attach a commit-bound **GitHub Pull Request Artifact** (`PUT /repos/{owner}/{repo}/pulls/{pull_number}/artifacts/{name}` with `body: "<report content>"`, `commit_oid: "<commit SHA>"`, and `type: "generic"` for Markdown or `type: "embedded_html"` for an interactive HTML report) containing the Lean 4 proof transcript, counterexample table, or before/after visual comparison.

See [references/pr-hygiene.md](references/pr-hygiene.md) for the complete pre-PR checklist.

---

## Optimization Discovery Mode (Equivalence Proving)

To hunt **provably-equivalent performance optimizations** instead of (or alongside) bugs:
1. Profile or inspect hot paths (parsers, encoders, string/span comparisons, integer/date math) for redundant allocations, branchy loops, or unnecessary floating-point conversions.
2. Draft a faster implementation (branchless, single-pass, integer-only, zero-copy, or static-table fast path).
3. **Prove `optimized(x) == original(x)` for all valid `x` in Lean 4** (or prove `optimized(x)` satisfies the exact mathematical spec when `original(x)` was also buggy).
4. Benchmark before/after and confirm all existing tests pass before proposing the optimization PR.
