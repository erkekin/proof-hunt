# Lean 4 Verification Playbook (`bv_decide`, `omega`, & Equivalence)

Use Lean 4 to turn hunches into mathematical certainty—both to **discover counterexamples** and to **prove fixes & optimizations** across the entire input domain.

---

## 1. Choosing the Right Lean 4 Tactic

| Domain | Lean Type | Primary Tactic | Best For |
| :--- | :--- | :--- | :--- |
| Fixed-width bitmath, shifts, masks, ring wraparound | `BitVec 32`, `BitVec 64`, `BitVec 8` | `bv_decide` | Overflow, shift bounds, sign extension, wrapping `-` vs `&-`, bit-packing |
| Unbounded integer math, division, rounding, intervals | `Int`, `Nat` | `omega` | `floorDiv`, `tdiv`/`tmod` rounding rules, range/index bounds |
| Stateful loops & protocols | Inductive state / `LHL` Hoare triples | `simp`, `omega`, induction / `WpD` | Loop invariants, cursor bounds, state machines, concurrency interleavings |
| Concrete counterexample check | Concrete constants | `decide` / `#eval` | Fast sanity checks & difftests against native code |

---

## 2. Practical `bv_decide` Rules (Avoid SAT Timeouts!)

1. **Inline helper expressions with `let`** rather than opaque `def`s returning tuples—`bv_decide` bit-blasts inline expressions cleanly and fast.
2. **Avoid symbolic wide multiplication** (e.g., `BitVec 64 * BitVec 64` with two symbolic operands) inside `bv_decide`; use concrete constants or switch to `omega` on `Int`.
3. **Always verify BOTH 32-bit and 64-bit widths** when auditing `Int` / `UInt` code (`BitVec 32` and `BitVec 64`).
4. **Test your theorem with a mutant!** Temporarily weaken a guard by 1 (e.g., `shift >= 64` instead of `shift >= 63`) and confirm `bv_decide` *fails* and prints a counterexample. This catches vacuous preconditions!

### Template: Bitvector Wraparound Proof
```lean
import Std.Tactic.BVDecide

theorem ring_count_wrap (head tail : BitVec 32) (cap : BitVec 32)
    (hcap : cap = 16#32)
    (hvalid : (tail - head).toNat ≤ cap.toNat) :
    -- Wrapping subtraction stays exact even when `tail < head` after UInt32 wrap
    (tail - head).toNat ≤ 16 := by
  bv_decide
```

---

## 3. Practical `omega` Rules for `tdiv` / `tmod` (Truncating Division)

Swift, C, Rust, and Go use **truncating division toward zero** (`Int.tdiv` / `Int.tmod` in Lean 4, *not* Euclidean `/` / `%`). Supply this reusable 10-line helper lemma so `omega` knows the exact relationship:

```lean
private theorem tdiv_tmod_props (x : Int) (d : Int) (hd : 0 < d) :
    x = x.tdiv d * d + x.tmod d ∧
    (x ≥ 0 → 0 ≤ x.tmod d ∧ x.tmod d < d) ∧
    (x ≤ 0 → -d < x.tmod d ∧ x.tmod d ≤ 0) := by
  have h1 : x.tmod d + d * x.tdiv d = x := Int.tmod_add_mul_tdiv x d
  refine ⟨by rw [Int.mul_comm] at h1; omega, ?_, ?_⟩
  · intro hx
    exact ⟨Int.tmod_nonneg d hx, Int.tmod_lt_of_pos x hd⟩
  · intro hx
    have hle : x.tmod d ≤ 0 := by
      have hge : 0 ≤ (-x).tmod d := Int.tmod_nonneg d (by omega)
      rw [Int.neg_tmod] at hge; omega
    have hgt : -d < x.tmod d := by
      have hneg : (-x).tmod d < d := Int.tmod_lt_of_pos (-x) hd
      rw [Int.neg_tmod] at hneg; omega
    exact ⟨hgt, hle⟩
```

---

## 4. Model Approximation Ledger & Difftesting (Meta Breeze Discipline)

A Lean proof only speaks for the **Lean model**—never claim "100% bug-free" without stating model boundaries:
- Tag every simplification relative to the real source:
  - `exact`: 1-to-1 semantics match.
  - `over`: model permits more behaviors than real code (good for proving absence; counterexamples must be replayed natively).
  - `under`: model restricts inputs/behaviors (good for finding bugs; proofs only cover the restricted domain).
  - `divergent`: known semantic difference (must be documented).
- **Difftest before trusting**: Run `#eval` on edge cases in Lean and compare outputs against the real language runtime (`swift -e`, `python3`, etc.) to confirm the model matches reality before claiming a bug.

---

## 5. Re-Proving the Patch & Optimization Equivalence

- **Patch verification**: After drafting a fix, write a theorem stating the patched function satisfies the full specification for all legal inputs, not just the single counterexample.
- **Optimization verification**: Prove `∀ x, valid x → optimized x = reference x` in Lean 4 before benchmarking. Keep the proof artifact in your scratch folder and summarize the proved domain/assumptions honestly in the PR description.

---

## 6. AlphaProof-Inspired Search & Soundness Discipline

Inspired by Google DeepMind's *Nature* AlphaProof paper (Hubert et al., 2026):

1. **Fast Refutation-First Screening**: When triaging multiple leads, run a low-cost refutation check first (`BitVec 8`/`BitVec 16` or explicit `∃ x, buggy x ≠ spec x`) to kill false positives quickly before investing in full 64-bit proofs.
2. **Precondition Vacuity Check**: Always include a concrete satisfiability witness (`theorem precond_sat : ∃ x, precond x := by exact ⟨..., by decide⟩`) so an impossible precondition cannot make a theorem vacuously true.
3. **Hardest-Subgoal-First (AND-Node Priority)**: When a proof splits into multiple branches (32-bit vs. 64-bit, overflow, `Int.min`, empty/adversarial frames), prove the riskiest branch first so flawed patches fail immediately.
4. **Polya Variant Ladder for Stuck Proofs**: If a 64-bit or general proof times out, (a) downscale to `BitVec 8`/`BitVec 16`, (b) split into intermediate `have`/`suffices` lemmas, (c) reformulate algebraically (`Int` vs. `Nat`, `floor`/`ceil` duality), then (d) lift the proved lemmas back to the full target.
5. **Resource Caps & Mandatory `#print axioms` Audit**: Run Lean under a shell `timeout` (e.g. `timeout 30 lean file.lean`, with `set_option maxHeartbeats` when needed) and append `#print axioms <theorem>` at the bottom of every proof file to verify zero `sorryAx` and no unintended axioms beyond Lean's standard axioms (`propext`, `Classical.choice`, `Quot.sound`, plus `bv_decide`'s reflection axiom when using `bv_decide`).
