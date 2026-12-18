# Upstream PR Hygiene Checklist

Finding a real bug is only half the work—clean PR hygiene is what gets patches reviewed and merged quickly by busy maintainers.

---

## Before Writing Any Code

1. **Fetch latest upstream**:
   ```bash
   git fetch origin
   ```
   Verify the bug still exists on `origin/<default-branch>` (never rely on a stale local clone!).
2. **Check for duplicates** across both open *and* closed issues and PRs:
   ```bash
   gh issue list --repo <owner>/<repo> --state all --search "<symbol OR keyword>"
   gh pr list    --repo <owner>/<repo> --state all --search "<symbol OR keyword>"
   ```
3. **Read `CONTRIBUTING.md` (or `.github/CONTRIBUTING.md` / `CONTRIBUTING.rst`), `AI_TOOL_POLICY.md` / `AGENTS.md`, and `.github/PULL_REQUEST_TEMPLATE.md`**:
   - **Check issue-first / assignment rules**: Some repos (e.g. `pydantic/pydantic`, `getsentry/sentry-cocoa`) require opening/discussing a GitHub issue first and auto-close or ban unsolicited PRs.
   - **Check AI disclosure & human-authorship rules**: Some repos (e.g. `llvm/llvm-project`, `modular/modular`, `pandas-dev/pandas`) require human-written PR descriptions, `Assisted-by:` trailers, or specific AI checklists—always stop and hand off to the human author when required.
   - Check required commit/PR title prefixes (e.g., `[stdlib]` in `swiftlang/swift`, `[ADT]`/`[Support]` in `llvm/llvm-project`).
   - Check required PR body sections (e.g., `Motivation / Modifications / Result` in `apple/swift-nio`) and changelog/whatsnew rules.
   - Check which base branch PRs should target (`main` vs. a release branch).
4. **Check existing tests & comments** around the target function to ensure the behavior isn't a documented, intentional trade-off.

---

## While Implementing the Fix

5. **Branch cleanly from `origin/<target-base>`**:
   ```bash
   git checkout -B fix/<descriptive-name> origin/<target-base>
   ```
6. **Fail-before / pass-after regression tests**:
   - Add minimal, focused regression tests *first*.
   - Run the test target and confirm the new tests **fail** on untouched code.
   - Apply the fix and confirm the full relevant test suite **passes** with 0 failures.
7. **Run the repo's formatter / linter**:
   - Swift: `swift format lint --strict` (using `--configuration .swift-format` if present).
   - Check for zero compiler warnings on both debug and ABI/release builds if relevant.
8. **Verify git cleanliness before pushing**:
   ```bash
   git log --oneline origin/<target-base>..HEAD   # Must contain ONLY your commit(s)
   git diff --stat origin/<target-base>..HEAD    # Must touch ONLY intended files
   ```

---

## Opening & Maintaining the PR

9. **Keep the PR focused**: One bug (or tightly related pair) per PR; never bundle unrelated refactors or formatting churn.
10. **State scope honestly**: Include the concrete reproduction input, root cause, fix summary, and exact tests/lints run. If you used Lean 4 to verify the fix, mention the proved domain clearly without overclaiming.
11. **Watch for maintainer feedback**: Respond promptly and concisely to inline review comments, re-run tests + formatters after every revision, and check CI status before asking for re-review.
