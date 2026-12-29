# proof-hunt

An Agent Skill for **formal-verification bug hunting and provably-equivalent optimization discovery** in real-world codebases.

`proof-hunt` unifies five high-signal methodologies into one repeatable, zero-fluff workflow:

1. **Hypothesis & Variant Auditing** *(inspired by Google Project Big Sleep)*: Prioritize high-risk surfaces (parsers, codecs, bitmath, state machines, concurrency), formulate falsifiable hypotheses, and sweep sibling functions for copy-paste variants.
2. **Exhaustive Bitvector & Arithmetic Proving** *(`lean-verify` / Lean 4 `bv_decide` & `omega`)*: Search all $2^{32}$ / $2^{64}$ / $\mathbb{Z}$ inputs for edge-case counterexamples, and **re-prove patches** across 32-bit and 64-bit domains so fixes don't introduce boundary regressions.
3. **Breeze / Hoare-Logic & Equivalence Discipline** *(inspired by Meta's [Code Proof for Everybody](https://research.meta.ai/blog/code-proof-for-everybody))*: Check stateful loop-exit invariants and concurrency interleavings, verify **fast-path vs. slow-path equivalence** (finding both divergence bugs *and* safe optimizations), track approximation ledgers, and difftest Lean models against the real runtime.
4. **Protocol Trace & Refinement Discipline** *(inspired by Google DeepMind's [AlphaProof Code / `code-verification`](https://google-deepmind.github.io/code-verification/))*: Keep trusted specifications tiny and human-auditable (minimal TCB, zero `sorry`), model multi-step adversarial protocol traces (Dolev-Yao style for auth, handshakes, framing, and sessions), and check lowered IR / compiled behavior when UB or optimizer assumptions can break source-level guarantees.
5. **Empirical Reproduction & Upstream PR Hygiene**: Zero unconfirmed leads: reproduce every bug on untouched `origin/main`, deduplicate against upstream issues/PRs, write fail-before/pass-after tests, and pass repo formatters strictly.

---

## Install

Works with **Antigravity**, **Claude Code**, **Cursor**, **Codex**, **Gemini CLI**, **GitHub Copilot**, and any Agent Skills–compatible harness:

```bash
# Via skills CLI
npx skills add erkekin/proof-hunt

# Or via GitHub CLI
gh skill install erkekin/proof-hunt proof-hunt

# Or from a local clone (installs to ~/.agents/skills/proof-hunt and ~/.claude/skills/proof-hunt)
git clone https://github.com/erkekin/proof-hunt.git
cd proof-hunt && bash install.sh
```

---

## Example Prompts

```text
Use the proof-hunt skill to audit Sources/ for fast-path vs. slow-path bugs,
loop-exit invariant bugs, and integer/bitvector boundary bugs.
```

```text
Use the proof-hunt skill to check whether this hot-path function can be
optimized with a Lean 4 equivalence proof.
```

```text
Use the proof-hunt skill to verify this patch across 32-bit and 64-bit domains
before I open a PR.
```

---

## Real-World Track Record

Built and refined while hunting real bugs across major open-source Swift and Python repositories (including Apple's Swift stdlib, SwiftNIO, SwiftProtobuf, Swift System, Swift Foundation, Apple Container, Vapor, Airbnb Lottie, and pytest):

| Repository | PR | Bug Class | Status |
| :--- | :--- | :--- | :--- |
| `getsentry/sentry-cocoa` | [#10189](https://github.com/getsentry/sentry-cocoa/pull/10189) | `HttpDateParser` non-POSIX locale & non-Gregorian calendar parsing bug | **Merged** |
| `apple/swift-nio` | [#3821](https://github.com/apple/swift-nio/pull/3821) | `UInt32.nextPowerOf2ClampedToMax()` 32-bit arithmetic overflow & precondition (Lean-proved) | **Merged** |
| `apple/swift-nio` | [#3828](https://github.com/apple/swift-nio/pull/3828) | Swapped `(version.major, version.minor)` tuple in `HTTPEncoder.write(version:)` | **Merged** |
| `pytest-dev/pytest` | [#15653](https://github.com/pytest-dev/pytest/pull/15653) | `ApproxScalar.__eq__` treating `bool` actual values as equal to numeric `0`/`1` | **Merged** |
| `airbnb/lottie-ios` | [#2722](https://github.com/airbnb/lottie-ios/pull/2722) | `String.equalsKeypath` overlapping prefix/suffix wildcard match | **Merged** |
| `apple/swift-nio-http2` | [#584](https://github.com/apple/swift-nio-http2/pull/584) | HPACK `decodeInteger` 32-bit shift bound & 64-bit sign bit | **Merged** |
| `apple/swift-protobuf` | [#2376](https://github.com/apple/swift-protobuf/pull/2376) | `Google_Protobuf_Duration(rounding:rule:)` `.toNearestOrEven` odd-halfway bug (Lean-proved) | **Merged** |
| `apple/swift-protobuf` | [#2377](https://github.com/apple/swift-protobuf/pull/2377) | `TextFormatScanner.tryParseFloatString()` missing cursor rewind | **Merged** |
| `vapor/vapor` | [#3661](https://github.com/vapor/vapor/pull/3661) | Base64 `> 512`-byte fast-path vs. slow-path RFC 4648 divergence | **Merged** |
| `vapor/vapor` | [#3660](https://github.com/vapor/vapor/pull/3660) | `Base32.relaxed` case-insensitivity & pure-padding BaseN inputs | **Merged** |
| `danger/swift` | [#679](https://github.com/danger/swift/pull/679) | Unified diff parser omitted `,1` single-line hunk spans | **Merged** |
| `swiftlang/swift` | [#95588](https://github.com/swiftlang/swift/pull/95588) | `UTF8Span.unicodeScalarsEqual` / `charactersEqual` post-loop exhaustion bug | Open |
| `apple/swift-system` | [#449](https://github.com/apple/swift-system/pull/449), [#450](https://github.com/apple/swift-system/pull/450) | POSIX `_recursiveRemove` subdirectories & `IORing` `UInt32` wraparound | Open |
| `swiftlang/swift-foundation` | [#2527](https://github.com/swiftlang/swift-foundation/pull/2527) | `_CalendarUtility.floorDiv` zero-numerator & wraparound | Open |
| `apple/container` | [#2652](https://github.com/apple/container/pull/2652), [#2653](https://github.com/apple/container/pull/2653) | Memory parser bounds & unsigned underflow / `Int64` speed overflow | Open |

---

## Layout

```text
skills/proof-hunt/
├── SKILL.md                         # Core 6-phase workflow & optimization mode
└── references/
    ├── hunting-patterns.md          # High-yield bug & optimization pattern catalog
    ├── lean-verification.md         # Lean 4 bv_decide / omega / difftest playbook
    └── pr-hygiene.md                # Deduplication, testing, linting, and PR checklist
```

## License

MIT License — see [LICENSE](LICENSE).
